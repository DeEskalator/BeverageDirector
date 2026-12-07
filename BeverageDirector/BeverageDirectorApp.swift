//
//  BeverageDirectorApp.swift
//  BeverageDirector
//
//  Created by Jakob  on 17.11.2026.
//

import os
import ServiceManagement
import Sparkle
import SwiftUI

@main
struct BeverageDirectorApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        // MenuBarExtra can't tell a left from a right click, so the "…" item stays AppKit. Hand it SwiftUI's window opener.
        let _ = appDelegate.openSettings = { [openWindow] in
            NSApp.activate()
            openWindow(id: SettingsView.windowID)
        }

        Window("BeverageDirector", id: SettingsView.windowID) {
            SettingsView()
                .environment(appDelegate.profiles)
                // A regular app (Dock icon + menu bar) only while settings are open; menu bar only otherwise.
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate()
                }
                .onDisappear {
                    NSApp.setActivationPolicy(.accessory)
                }
        }
        .defaultSize(width: 680, height: 620)
        .windowResizability(.contentMinSize)
        .restorationBehavior(.disabled)
        .defaultLaunchBehavior(needsSetup ? .presented : .suppressed)
        .commands {
            ConfigurationCommands()
        }
    }

    /// Show settings whenever a launch finds Control Center's settings unreadable, so the user can grant access.
    private var needsSetup: Bool {
        !MenuBarAllowList.isAccessible
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let profiles: MenuBarProfiles = {
        // Must run before MenuBarProfiles reads its state, or it seeds both states fresh.
        SandboxedDefaultsImport.runIfNeeded()
        return MenuBarProfiles()
    }()
    var openSettings: () -> Void = {}
    private var statusItem: StatusItemController?
    /// Lazy so it can name `self` as its delegate; Sparkle only holds delegates weakly.
    private lazy var updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: self
    )

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = StatusItemController(profiles: profiles, updaterController: updaterController) { [weak self] in
            self?.openSettings()
        }
        profiles.apply()
    }

    /// SwiftUI quits a single-`Window` app when that window closes; we live in the menu bar.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

/// A menu bar app can't let a scheduled update alert steal focus, so Sparkle asks us to point out pending updates ourselves.
extension AppDelegate: SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        Logger.updates.notice("Showing update \(update.displayVersionString, privacy: .public), user initiated: \(state.userInitiated)")
        if !state.userInitiated {
            statusItem?.isUpdateAvailable = true
        }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        statusItem?.isUpdateAvailable = false
    }

    func standardUserDriverWillFinishUpdateSession() {
        statusItem?.isUpdateAvailable = false
    }
}

/// The "…" item: left click toggles the state (option-click skips auto-collapse), right click (or control-click) shows a small menu.
final class StatusItemController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let profiles: MenuBarProfiles
    private let updaterController: SPUStandardUpdaterController
    private let openSettings: () -> Void
    private var observation: Task<Void, Never>?

    /// Set when a background check found an update the user hasn't looked at yet.
    var isUpdateAvailable = false {
        didSet { render(profiles.current) }
    }

    init(profiles: MenuBarProfiles, updaterController: SPUStandardUpdaterController, openSettings: @escaping () -> Void) {
        self.profiles = profiles
        self.updaterController = updaterController
        self.openSettings = openSettings
        super.init()

        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.setAccessibilityCustomActions([
            NSAccessibilityCustomAction(name: "Open Settings") { [weak self] in
                self?.openSettings()
                return true
            },
        ])

        observation = Task { [weak self, profiles] in
            for await mode in Observations({ profiles.current }) {
                self?.render(mode)
            }
        }
    }

    deinit {
        observation?.cancel()
    }

    private func render(_ mode: MenuBarProfiles.Mode) {
        guard let button = statusItem.button else { return }
        button.image = NSImage(systemSymbolName: mode.statusItemSymbol, accessibilityDescription: "BeverageDirector: \(mode.title)")
        button.toolTip = "\(mode.title) — click to switch to \(mode.toggled.title), right-click for options"
            + (isUpdateAvailable ? "\nAn update is available" : "")
    }

    @objc private func clicked() {
        // No event means an accessibility press, which counts as a primary click.
        let event = NSApp.currentEvent
        // MenuBarAgent hosts status items and forwards the click, so also ask the keyboard which modifiers are down.
        let keyboardModifiers = NSEvent.modifierFlags
        let modifiers = (event?.modifierFlags ?? []).union(keyboardModifiers)
        Logger.profiles.notice("Status item clicked: \(Self.describe(event), privacy: .public), event modifiers [\(Self.describe(event?.modifierFlags ?? []), privacy: .public)], keyboard modifiers [\(Self.describe(keyboardModifiers), privacy: .public)]")
        if event?.type == .rightMouseUp || modifiers.contains(.control) {
            showMenu()
        } else if modifiers.contains(.option) {
            Logger.profiles.notice("⌥ held: switching to \(self.profiles.current.toggled.title, privacy: .public) with auto-collapse off")
            profiles.toggle(autoCollapse: false)
        } else {
            profiles.toggle()
        }
    }

    private static func describe(_ event: NSEvent?) -> String {
        guard let event else { return "no event (accessibility press?)" }
        switch event.type {
        case .leftMouseUp: return "leftMouseUp"
        case .rightMouseUp: return "rightMouseUp"
        default: return "event type \(event.type.rawValue)"
        }
    }

    private static func describe(_ flags: NSEvent.ModifierFlags) -> String {
        [(NSEvent.ModifierFlags.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
            .filter { flags.contains($0.0) }
            .map(\.1)
            .joined()
    }

    private func showMenu() {
        let menu = NSMenu()

        let launchAtLogin = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLogin.target = self
        launchAtLogin.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(launchAtLogin)

        let autoCollapse = NSMenuItem(title: "Automatically Collapse", action: nil, keyEquivalent: "")
        let delays = NSMenu()
        for (title, seconds) in Self.autoCollapseDelays {
            let item = NSMenuItem(title: title, action: #selector(autoCollapseDelayChosen), keyEquivalent: "")
            item.target = self
            item.tag = seconds
            item.state = profiles.autoCollapseDelay == seconds ? .on : .off
            delays.addItem(item)
            if seconds == 0 { delays.addItem(.separator()) }
        }
        autoCollapse.submenu = delays
        menu.addItem(autoCollapse)

        let showHiddenItems = NSMenuItem(title: "Show Hidden Items When Expanded", action: #selector(toggleShowHiddenItems), keyEquivalent: "")
        showHiddenItems.target = self
        showHiddenItems.state = profiles.showsHiddenItemsWhenExpanded ? .on : .off
        showHiddenItems.toolTip = "Also opens the » next to the notch, so icons that don’t fit show up"
            + (profiles.showsHiddenItemsWhenExpanded && !MenuBarOverflow.isTrusted ? ". Needs Accessibility access in System Settings." : ".")
        menu.addItem(showHiddenItems)

        let settings = NSMenuItem(title: "Settings…", action: #selector(settingsChosen), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        menu.addItem(.separator())

        let about = NSMenuItem(title: "About BeverageDirector", action: #selector(aboutChosen), keyEquivalent: "")
        about.target = self
        menu.addItem(about)

        // Targeting the controller lets Sparkle disable the item while a check is already running.
        let checkForUpdates = NSMenuItem(
            title: isUpdateAvailable ? "Update Available…" : "Check for Updates…",
            action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
            keyEquivalent: ""
        )
        checkForUpdates.target = updaterController
        menu.addItem(checkForUpdates)

        let automaticChecks = NSMenuItem(title: "Automatically Check for Updates", action: #selector(toggleAutomaticChecks), keyEquivalent: "")
        automaticChecks.target = self
        automaticChecks.state = updaterController.updater.automaticallyChecksForUpdates ? .on : .off
        menu.addItem(automaticChecks)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit BeverageDirector", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        // Attach the menu for this one click only, so a left click keeps toggling.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func settingsChosen() {
        openSettings()
    }

    @objc private func aboutChosen() {
        // We're usually an accessory app, so bring ourselves forward or the panel opens behind other windows.
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    /// Choosing either way here also answers Sparkle's "check automatically?" question, so it won't ask again.
    @objc private func toggleAutomaticChecks() {
        let updater = updaterController.updater
        updater.automaticallyChecksForUpdates.toggle()
        Logger.updates.notice("Automatic checks: \(updater.automaticallyChecksForUpdates)")
    }

    /// Titles and seconds for the "Automatically Collapse" submenu; 0 means never.
    private static let autoCollapseDelays = [
        ("Never", 0),
        ("After 15 Seconds", 15),
        ("After 30 Seconds", 30),
        ("After 1 Minute", 60),
        ("After 2 Minutes", 120),
        ("After 5 Minutes", 300),
        ("After 10 Minutes", 600),
        ("After 30 Minutes", 1800),
    ]

    @objc private func toggleShowHiddenItems() {
        profiles.showsHiddenItemsWhenExpanded.toggle()
    }

    @objc private func autoCollapseDelayChosen(_ sender: NSMenuItem) {
        profiles.autoCollapseDelay = sender.tag
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            Logger.launchAtLogin.error("Changing login item failed: \(String(describing: error), privacy: .public)")
        }
        Logger.launchAtLogin.notice("Status: \(service.status.rawValue)")
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
