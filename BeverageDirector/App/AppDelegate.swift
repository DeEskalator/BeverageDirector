//
//  AppDelegate.swift
//  BeverageDirector
//

import AppKit
import Sparkle

/// Owns the app's long-lived objects and starts them once launch finishes.
final class AppDelegate: NSObject, NSApplicationDelegate {
    let profiles: MenuBarProfiles = {
        // Must run before MenuBarProfiles reads its state, or it seeds both states fresh.
        SandboxedDefaultsImport.runIfNeeded()
        return MenuBarProfiles()
    }()
    let liveActivities = LiveActivityManager()
    /// The system-wide shortcut; created at launch so it's registered before Settings ever opens.
    private(set) lazy var toggleShortcut = ToggleShortcut { [weak self] in
        self?.profiles.toggle()
    }
    let settingsNavigation = SettingsNavigation()
    private(set) lazy var configurationTransfer = ConfigurationTransfer(profiles: profiles, liveActivities: liveActivities)
    private(set) var statusItem: StatusItemController?
    /// Lazy so it can name `self` as its delegate; Sparkle only holds delegates weakly.
    private(set) lazy var updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: self
    )
    /// Created on first use, so its SwiftUI panes aren't built until Settings opens.
    private lazy var settingsWindowController = SettingsWindowController(dependencies: SettingsDependencies(
        profiles: profiles,
        liveActivities: liveActivities,
        shortcut: toggleShortcut,
        navigation: settingsNavigation,
        transfer: configurationTransfer,
        updater: self
    ))


    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = StatusItemController(profiles: profiles, updaterController: updaterController) { [weak self] in
            self?.showSettings()
        }
        _ = toggleShortcut
        profiles.apply()
        followProtectionOverrideIconVisibility()
        liveActivities.start()
        // Back to menu bar only once the last window (Settings, a sheet's parent, Sparkle, …) closes.
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { notification in
            let window = notification.object as? NSWindow
            MainActor.assumeIsolated {
                NSApp.updateActivationPolicy(closing: window)
            }
        }
    }

    /// Shows the App Protection Override icon only in the menu bar states the Icons tab has it checked for.
    private func followProtectionOverrideIconVisibility() {
        let id = MenuBarSystemItems.protectionOverrideIcon.id
        // Right from the start, so the icon doesn't flash at launch.
        liveActivities.isIconVisible = profiles.isVisible(id, in: profiles.current)
        Task { [profiles, liveActivities] in
            for await isVisible in Observations({ profiles.isVisible(id, in: profiles.current) }) {
                liveActivities.isIconVisible = isVisible
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        liveActivities.stopForTermination()
    }

    func showSettings() {
        settingsWindowController.show()
    }

    func focusSettingsSearchField() {
        settingsWindowController.focusSearchField()
    }

    /// SwiftUI quits a single-`Window` app when that window closes; we live in the menu bar.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
