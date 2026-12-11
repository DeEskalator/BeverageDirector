//
//  PermissionsSection.swift
//  BeverageDirector
//

import SwiftUI

/// Whether BeverageDirector can use Accessibility and Control Center's settings, with a way to grant each.
struct PermissionsSection: View {
    @Environment(\.openURL) private var openURL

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
                        PermissionStatus(isGranted: isMenuBarSettingsReadable) { isGrantingMenuBarSettings = true }
                    }
                    GridRow(alignment: .firstTextBaseline) {
                        Text("Accessibility")
                        PermissionStatus(isGranted: isAccessibilityTrusted, grant: openAccessibilitySettings)
                    }
                }
                SettingDescription("Menu Bar Settings lets BeverageDirector see and change which apps may\nshow icons in the menu bar. Accessibility lets it show all menu bar items when expanded.")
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

    private func refresh() {
        isAccessibilityTrusted = MenuBarOverflow.isTrusted
        isMenuBarSettingsReadable = MenuBarAllowList.isReadable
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
