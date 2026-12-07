//
//  MenuBarOverflow.swift
//  BeverageDirector
//

import AppKit
import ApplicationServices
import os

/// Opens and closes macOS's own overflow chevron (»), which collects the menu bar items that don't fit next to the notch.
///
/// ⚠️ Private, reverse engineered on macOS 27.0.1:
/// - MenuBarAgent draws the chevron (`MenuBarCore.MenuBarOverflowComponent`) and exposes it to Accessibility as an
///   `AXButton` with action `AXPress` inside MenuBarAgent's `AXExtrasMenuBar`.
/// - MenuBarAgent also keeps several off-screen menu bar windows (other Spaces, leftovers) whose chevrons can be in
///   a different state, so only the extras menu bar, which mirrors the visible one, is searched.
/// - `AXIdentifier` names the state: `menu-bar-overflow-indicator` ("Show Hidden Menu Bar Items") while the items
///   are hidden, `menu-bar-overflow-indicator-expanded` ("Hide Menu Bar Items") while they're shown.
/// - Measured on 2026-12-07: the chevron shows up ~250 ms after a switch, and pressing it right away opens it
///   within ~40 ms. When collapsing, the open chevron usually vanishes on its own ~250 ms in, so that direction waits.
/// - A press can occasionally get lost, so the state is verified and the press retried.
/// Needs Accessibility permission.
enum MenuBarOverflow {
    private static let collapsedID = "menu-bar-overflow-indicator"
    private static let expandedID = "menu-bar-overflow-indicator-expanded"

    /// How long to wait for the chevron after a state switch. Many setups never overflow, so this is short.
    private static let appearanceTimeout: Duration = .seconds(5)
    /// Only checks the small extras menu bar, so polling this often is cheap.
    private static let pollInterval: Duration = .milliseconds(25)
    /// How long a press gets to take effect before we press again.
    private static let retryDelay: Duration = .milliseconds(500)
    private static let maxPresses = 3

    // MARK: - Permission

    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt that leads to System Settings › Privacy & Security › Accessibility, if not trusted yet.
    @discardableResult
    static func requestTrust() -> Bool {
        // `kAXTrustedCheckOptionPrompt` is a mutable global, which Swift 6 won't read from here; this is its value.
        let trusted = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        Logger.overflow.notice("Accessibility trusted: \(trusted)")
        return trusted
    }

    // MARK: - Opening and closing

    /// Waits for the chevron to show up after switching to Expanded and opens it.
    static func showHiddenItems() async {
        await press(from: collapsedID, to: expandedID, settleTime: .zero)
    }

    /// Closes the chevron if it's still open once collapsing has settled, so the app menus don't stay covered.
    static func hideHiddenItems() async {
        await press(from: expandedID, to: collapsedID, settleTime: .milliseconds(400))
    }

    /// Presses the chevron once it has shown `currentID` for `settleTime`, until it shows `targetID`.
    private static func press(from currentID: String, to targetID: String, settleTime: Duration) async {
        guard isTrusted else {
            Logger.overflow.error("Not trusted for Accessibility, leaving the chevron alone")
            return
        }
        Logger.overflow.notice("Waiting for \(currentID, privacy: .public)")

        let clock = ContinuousClock()
        let start = clock.now
        let deadline = start + appearanceTimeout
        /// When the chevron may be pressed next: after settling once it appears, then after `retryDelay` per press.
        var pressableAt: ContinuousClock.Instant?
        var presses = 0

        while clock.now < deadline, !Task.isCancelled {
            let chevron = findChevron()
            let id = chevron?.identifier
            let elapsed = (clock.now - start).formatted(.units(allowed: [.milliseconds]))
            switch id {
            case targetID:
                Logger.overflow.notice("Chevron is \(targetID, privacy: .public) after \(presses) press(es), \(elapsed, privacy: .public)")
                return
            case currentID:
                if pressableAt == nil {
                    Logger.overflow.debug("Chevron appeared after \(elapsed, privacy: .public)")
                    pressableAt = clock.now + settleTime
                }
                if let due = pressableAt, clock.now >= due, presses < maxPresses, let element = chevron?.element {
                    presses += 1
                    let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
                    Logger.overflow.notice("Pressed \(currentID, privacy: .public) (#\(presses)) after \(elapsed, privacy: .public): \(result.rawValue)")
                    // Pressing again too soon could undo a press that's just slow to land.
                    pressableAt = clock.now + retryDelay
                }
            default:
                if pressableAt != nil {
                    Logger.overflow.debug("Chevron went away after \(elapsed, privacy: .public) (now \(id ?? "nil", privacy: .public))")
                }
                pressableAt = nil
            }
            try? await Task.sleep(for: pollInterval)
        }
        let wasCancelled = Task.isCancelled
        Logger.overflow.notice("Gave up waiting for \(targetID, privacy: .public) after \(presses) press(es), cancelled: \(wasCancelled)")
    }

    // MARK: - Accessibility tree

    private struct Chevron {
        let element: AXUIElement
        let identifier: String
    }

    private static func findChevron() -> Chevron? {
        guard let agent = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent").first else {
            Logger.overflow.error("MenuBarAgent isn't running")
            return nil
        }
        let app = AXUIElementCreateApplication(agent.processIdentifier)
        // MenuBarAgent can be busy redrawing right after a switch; don't let it block the main thread for long.
        AXUIElementSetMessagingTimeout(app, 0.25)

        // Not the windows: off-screen ones hold chevrons in other states.
        guard let extras: AXUIElement = value(of: "AXExtrasMenuBar", in: app) else {
            Logger.overflow.debug("MenuBarAgent has no extras menu bar")
            return nil
        }
        return search(extras, depth: 0)
    }

    private static func search(_ element: AXUIElement, depth: Int) -> Chevron? {
        if let id: String = value(of: kAXIdentifierAttribute, in: element), id == collapsedID || id == expandedID {
            return Chevron(element: element, identifier: id)
        }
        guard depth < 4, let children: [AXUIElement] = value(of: kAXChildrenAttribute, in: element) else { return nil }
        for child in children {
            if let chevron = search(child, depth: depth + 1) { return chevron }
        }
        return nil
    }

    private static func value<T>(of attribute: String, in element: AXUIElement) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? T
    }
}
