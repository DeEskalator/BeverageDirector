//
//  PermissionsSection.swift
//  BeverageDirector
//

import SwiftUI

/// Whether BeverageDirector can use Accessibility and Control Center's settings, with a way to grant each.
struct PermissionsSection: View {
    @Environment(\.openURL) private var openURL

    @Environment(LiveActivityManager.self) private var liveActivities
    @Environment(\.previewPermissions) private var previewPermissions

    @State private var isAccessibilityTrusted = MenuBarOverflow.isTrusted
    @State private var isMenuBarSettingsReadable = MenuBarAllowList.isReadable
    @State private var isGrantingMenuBarSettings = false

    private static let accessibilitySettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    var body: some View {
        SettingsSection("Permissions:") {
            VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                // A grid, so both statuses start in the same column however long their names are.
                Grid(alignment: .leading, verticalSpacing: SettingsLayout.controlSpacing) {
                    GridRow(alignment: .firstTextBaseline) {
                        Text("Menu Bar Settings")
                        PermissionStatus(isGranted: isMenuBarSettingsReadable, reservesButtonSpace: isAnyMissing) { isGrantingMenuBarSettings = true }
                    }
                    if LiveActivityManager.isSupported {
                        GridRow(alignment: .firstTextBaseline) {
                            Text("Live Activity Settings")
                            PermissionStatus(isGranted: hasLiveActivityAccess, reservesButtonSpace: isAnyMissing, grant: grantLiveActivityAccess)
                        }
                    }
                    GridRow(alignment: .firstTextBaseline) {
                        Text("Accessibility")
                        PermissionStatus(isGranted: isAccessibilityTrusted, reservesButtonSpace: isAnyMissing, grant: openAccessibilitySettings)
                    }
                }
                if LiveActivityManager.isSupported {
                    SettingDescription("Menu Bar Settings lets BeverageDirector see and change which apps may\nshow icons in the menu bar. Live Activity Settings lets it hide the Live\nActivities of apps that use App Protection Override. Accessibility lets it show\nall menu bar items when expanded.")
                } else {
                    SettingDescription("Menu Bar Settings lets BeverageDirector see and change which apps may\nshow icons in the menu bar. Accessibility lets it show all menu bar items\nwhen expanded.")
                }
            }
        }
        .menuBarAccessImporter(isPresented: $isGrantingMenuBarSettings)
        // Both can change while this tab is hidden: the tab view takes it out of the window, which cancels these
        // tasks, so they check once whenever the tab comes back, then follow changes while it's shown.
        // Accessibility changes in System Settings while BeverageDirector is in the background.
        .task {
            refresh()
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                refresh()
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: MenuBarAllowList.accessDidChange) {
                refresh()
            }
        }
    }

    private var hasLiveActivityAccess: Bool {
        liveActivities.hasAccess ?? true
    }

    private var isAnyMissing: Bool {
        !isMenuBarSettingsReadable || !hasLiveActivityAccess || !isAccessibilityTrusted
    }

    private func refresh() {
        isAccessibilityTrusted = previewPermissions?.accessibility ?? MenuBarOverflow.isTrusted
        isMenuBarSettingsReadable = previewPermissions?.menuBarSettings ?? MenuBarAllowList.isReadable
        Task { await liveActivities.checkAccess() }
    }

    private func grantLiveActivityAccess() {
        Task { await liveActivities.requestAccess() }
    }

    private func openAccessibilitySettings() {
        if let url = Self.accessibilitySettings {
            openURL(url)
        }
    }
}

#Preview {
    SettingsGrid {
        PermissionsSection()
    }
    .scenePadding()
    .previewEnvironment()
}
