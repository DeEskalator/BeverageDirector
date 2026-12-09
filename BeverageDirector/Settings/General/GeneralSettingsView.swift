//
//  GeneralSettingsView.swift
//  BeverageDirector
//

import SwiftUI

/// Classic Mac settings layout: right-aligned section labels, left-aligned controls, separators between groups.
struct GeneralSettingsView: View {
    var body: some View {
        SettingsGrid {
            StartupSection()
            SettingsSeparator()
            BehaviorSection()
            SettingsSeparator()
            ShortcutSection()
            SettingsSeparator()
            PermissionsSection()
            SettingsSeparator()
            ConfigurationSection()
        }
        .scenePadding()
        .fixedSize()
    }
}

#Preview {
    GeneralSettingsView()
        .previewEnvironment()
}
