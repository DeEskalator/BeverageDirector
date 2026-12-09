//
//  PermissionsSection.swift
//  BeverageDirector
//

import SwiftUI

/// Whether BeverageDirector can use Accessibility, with a way to grant it.
struct PermissionsSection: View {
    @Environment(\.openURL) private var openURL

    @State private var isAccessibilityTrusted = MenuBarOverflow.isTrusted

    private static let accessibilitySettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    var body: some View {
        SettingsSection("Permissions:") {
            VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Accessibility")
                    PermissionStatus(isGranted: isAccessibilityTrusted, grant: openAccessibilitySettings)
                }
                SettingDescription("Needed so BeverageDirector can show all menu bar items when expanded.")
            }
        }
        // Can change while BeverageDirector is in the background, in System Settings.
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                isAccessibilityTrusted = MenuBarOverflow.isTrusted
            }
        }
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
