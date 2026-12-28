//
//  ProtectionOverrideSection.swift
//  BeverageDirector
//

import SwiftUI

/// What the menu bar shows while an app uses App Protection Override, and whether new apps start out hidden.
struct ProtectionOverrideSection: View {
    @Environment(LiveActivityManager.self) private var manager

    var body: some View {
        @Bindable var manager = manager
        SettingsSection("App Protection Override:") {
            VStack(alignment: .leading, spacing: SettingsLayout.groupSpacing) {
                VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                    Picker("Show:", selection: $manager.indicator) {
                        ForEach(ProtectionOverrideIndicator.allCases) { indicator in
                            Text(indicator.title)
                        }
                    }
                    .fixedSize()
                    SettingDescription("What the menu bar shows while an app controls your Mac or monitors\nits input. Apps you uncheck below never show anything.")
                }
                Toggle("Hide new apps automatically", isOn: $manager.hidesNewApps)
                    .disabled(manager.indicator == .nothing)
            }
        }
    }
}

#Preview {
    SettingsGrid {
        ProtectionOverrideSection()
    }
    .scenePadding()
    .previewEnvironment()
}
