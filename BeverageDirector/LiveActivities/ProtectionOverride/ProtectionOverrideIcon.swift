//
//  ProtectionOverrideIcon.swift
//  BeverageDirector
//

import Foundation
import Observation
import os

/// Shows or hides the menu bar icon macOS falls back to when an app's App Protection Override Live Activity is hidden.
///
/// ⚠️ Private behavior of MenuBarAgent, checked on macOS 27.3.1:
/// - The icon has an "Allow in the Menu Bar" switch like any app's, but MenuBarAgent ignores it when the icon is added.
///   It only reacts when the switch changes from on to off afterwards.
/// - So while there is no icon, the switch waits in the on position, and goes off the moment the log says that
///   MenuBarAgent created the icon, before it's drawn. macOS adds the icon anew after every unlock and restart.
/// - An icon that is on screen anyway goes away by turning the switch on, waiting until MenuBarAgent noticed, and
///   turning it off again. MenuBarAgent can miss that while it's busy, so the log is checked and the change repeated.
/// Never restarts MenuBarAgent.
@Observable
final class ProtectionOverrideIcon {
    enum Goal {
        /// macOS decides.
        case unmanaged
        case shown, hidden
    }

    /// The icon should be hidden, but several attempts didn't remove it. Attempts go on, further and further apart.
    private(set) var isStuck = false

    @ObservationIgnored private(set) var goal = Goal.unmanaged
    @ObservationIgnored private let defaults: UserDefaults

    /// Scenes MenuBarAgent has for the drawn icon. Empty when it isn't on screen.
    @ObservationIgnored private var drawnScenes: Set<ProtectionOverrideIconEvent.Scene> = []
    @ObservationIgnored private var iconID: Substring?
    /// The icon's first scene was registered, so the next item MenuBarAgent creates is the icon.
    @ObservationIgnored private var expectsItem = false
    /// False until an attempt has shown what was on screen before the log was attached.
    @ObservationIgnored private var knowsState = false
    /// Without the log there's no telling whether an attempt worked, so none are made.
    @ObservationIgnored private var isLogAttached = false
    /// The switch is on on purpose, waiting for the next icon.
    @ObservationIgnored private var isWaitingForIcon = false
    @ObservationIgnored private var agent: pid_t?
    @ObservationIgnored private var allowListChanges = 0
    @ObservationIgnored private var failures = 0

    @ObservationIgnored private var logTask: Task<Void, Never>?
    @ObservationIgnored private var removalTask: Task<Void, Never>?
    @ObservationIgnored private var waitTask: Task<Void, Never>?
    /// Keeps App Nap from delaying the reaction to a new icon.
    @ObservationIgnored private var activity: (any NSObjectProtocol)?

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// Whether the switch was changed and has to go back on once macOS decides again.
    private var hasChangedSwitch: Bool {
        get { defaults.bool(forKey: "changedProtectionOverrideIcon") }
        set { defaults.set(newValue, forKey: "changedProtectionOverrideIcon") }
    }

    func setGoal(_ newGoal: Goal) {
        guard newGoal != goal else {
            if goal == .unmanaged { restoreSwitch() } else { verify() }
            return
        }
        Logger.liveActivities.notice("App Protection Override icon: \(String(describing: self.goal), privacy: .public) → \(String(describing: newGoal), privacy: .public)")
        goal = newGoal
        cancelAttempts()
        switch newGoal {
        case .unmanaged:
            stopFollowingLog()
            restoreSwitch()
        case .shown:
            followLog()
            hasChangedSwitch = true
            MenuBarAllowList.setProtectionOverrideIconAllowed(true)
        case .hidden:
            followLog()
            hasChangedSwitch = true
            // Turning the switch off removes an icon that's showing because it was on.
            MenuBarAllowList.setProtectionOverrideIconAllowed(false)
            scheduleRemoval(after: .seconds(1))
        }
    }

    /// Repairs the switch if something else changed it, and removes an icon that slipped through.
    func verify() {
        switch goal {
        case .unmanaged:
            break
        case .shown:
            MenuBarAllowList.setProtectionOverrideIconAllowed(true)
        case .hidden:
            guard removalTask == nil else { return }
            if !isWaitingForIcon { MenuBarAllowList.setProtectionOverrideIconAllowed(false) }
            if needsRemoval { scheduleRemoval(after: .zero) }
        }
    }

    /// Leaves the switch in the position that's right without BeverageDirector running.
    func stopForTermination() {
        guard goal != .unmanaged else { return }
        cancelAttempts()
        stopFollowingLog()
        MenuBarAllowList.setProtectionOverrideIconAllowed(goal == .shown)
    }

    private func restoreSwitch() {
        guard hasChangedSwitch, MenuBarAllowList.setProtectionOverrideIconAllowed(true) else { return }
        hasChangedSwitch = false
    }

    private func cancelAttempts() {
        removalTask?.cancel()
        removalTask = nil
        waitTask?.cancel()
        waitTask = nil
        isWaitingForIcon = false
        failures = 0
        isStuck = false
    }

    // MARK: - Following the log

    private func followLog() {
        guard logTask == nil else { return }
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Hiding the App Protection Override icon as it appears")
        logTask = Task { [weak self] in
            for await event in ProtectionOverrideIconLog.events() {
                self?.handle(event)
            }
        }
    }

    private func stopFollowingLog() {
        logTask?.cancel()
        logTask = nil
        drawnScenes = []
        iconID = nil
        knowsState = false
        isLogAttached = false
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
        }
        activity = nil
    }

    private func handle(_ event: ProtectionOverrideIconEvent) {
        switch event {
        case .attached:
            Logger.liveActivities.notice("Following the log for the App Protection Override icon")
            isLogAttached = true
            drawnScenes = []
            iconID = nil
            expectsItem = false
            knowsState = false
            if goal == .hidden {
                stopWaitingForIcon()
                scheduleRemoval(after: .seconds(1))
            }
        case .detached:
            // A new icon would go unnoticed now, so don't leave the switch on for it.
            isLogAttached = false
            stopWaitingForIcon()
        case .sceneRegistered(let scene, let agent):
            if self.agent != agent {
                // A new MenuBarAgent starts without the old one's scenes, which it never reports as gone, and adds
                // the icon anew.
                self.agent = agent
                drawnScenes = []
                iconID = nil
            }
            if scene.iconID != iconID {
                iconID = scene.iconID
                expectsItem = true
                drawnScenes = []
                // Don't turn the switch on for an icon that just went away: it would show this new one.
                waitTask?.cancel()
            }
            if scene.isDrawn {
                drawnScenes.insert(scene)
                scheduleRemoval(after: .milliseconds(800))
            }
        case .sceneUnregistered(let scene):
            drawnScenes.remove(scene)
        case .itemCreated:
            guard expectsItem else { return }
            expectsItem = false
            guard goal == .hidden, isWaitingForIcon else { return }
            stopWaitingForIcon()
            Logger.liveActivities.notice("Caught a new App Protection Override icon")
        case .iconRemoved:
            drawnScenes = []
            iconID = nil
            waitForNextIcon()
        case .allowListChanged:
            allowListChanges += 1
        }
    }

    // MARK: - Catching the next icon

    private func waitForNextIcon() {
        guard goal == .hidden, isLogAttached, removalTask == nil else { return }
        waitTask?.cancel()
        waitTask = Task {
            // AXVisualSupportAgent logs the removal just before MenuBarAgent drops the icon. Turning the switch on
            // in between would bring it back.
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled, goal == .hidden else { return }
            isWaitingForIcon = MenuBarAllowList.setProtectionOverrideIconAllowed(true)
        }
    }

    private func stopWaitingForIcon() {
        waitTask?.cancel()
        guard isWaitingForIcon else { return }
        isWaitingForIcon = false
        MenuBarAllowList.setProtectionOverrideIconAllowed(false)
    }

    // MARK: - Removing an icon that's on screen

    private var needsRemoval: Bool {
        !knowsState || !drawnScenes.isEmpty
    }

    private func scheduleRemoval(after delay: Duration) {
        guard goal == .hidden, removalTask == nil else { return }
        removalTask = Task {
            try? await Task.sleep(for: delay)
            while !Task.isCancelled, isLogAttached, needsRemoval {
                let isRemoved = await removeIcon()
                guard !Task.isCancelled else { return }
                if isRemoved {
                    failures = 0
                    isStuck = false
                } else {
                    failures += 1
                    isStuck = failures >= 3
                    let pause = min(5 * pow(2, Double(failures - 1)), 300)
                    Logger.liveActivities.error("App Protection Override icon still showing, attempt \(self.failures); next in \(pause)s")
                    try? await Task.sleep(for: .seconds(pause))
                }
            }
            guard !Task.isCancelled else { return }
            removalTask = nil
            // No icon exists at all: be ready for the next one.
            if iconID == nil, knowsState { waitForNextIcon() }
        }
    }

    /// Turns the switch on and off again. Returns whether the log says the icon is gone.
    private func removeIcon() async -> Bool {
        isWaitingForIcon = false
        let changesBefore = allowListChanges
        if MenuBarAllowList.isProtectionOverrideIconAllowed == false {
            MenuBarAllowList.setProtectionOverrideIconAllowed(true)
            // Right after login MenuBarAgent can take seconds. Turned off before then, it would miss the change.
            await wait(upTo: .seconds(10)) { self.allowListChanges > changesBefore }
            try? await Task.sleep(for: .milliseconds(failures == 0 ? 100 : 500))
        }
        // Cancelled because the goal changed, which already put the switch where it belongs.
        guard !Task.isCancelled else { return false }
        MenuBarAllowList.setProtectionOverrideIconAllowed(false)
        try? await Task.sleep(for: .milliseconds(500))
        await wait(upTo: .seconds(3)) { self.drawnScenes.isEmpty }
        guard !Task.isCancelled, drawnScenes.isEmpty else { return false }
        knowsState = true
        Logger.liveActivities.notice("App Protection Override icon is hidden")
        return true
    }

    private func wait(upTo timeout: Duration, until condition: () -> Bool) async {
        let deadline = ContinuousClock.now + timeout
        while !condition(), !Task.isCancelled, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
