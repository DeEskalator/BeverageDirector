//
//  StatusItemController.swift
//  BeverageDirector
//

import AppKit
import os
import Sparkle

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
}
