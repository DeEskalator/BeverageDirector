//
//  ConfigurationSection.swift
//  BeverageDirector
//

import SwiftUI

/// Saving both states and the Live Activities choices to a `.bdconfig` file and loading one.
struct ConfigurationSection: View {
    @Environment(ConfigurationTransfer.self) private var transfer

    var body: some View {
        SettingsSection("Configuration:") {
            VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                HStack(alignment: .firstTextBaseline) {
                    Button("Export…", action: export)
                    Button("Import…", action: importFile)
                }
                if LiveActivityManager.isSupported {
                    SettingDescription("Back up your Icons and Live Activities settings and move\nthem to another Mac.")
                } else {
                    SettingDescription("Back up which icons Collapsed and Expanded show and move\nthem to another Mac.")
                }
            }
        }
    }

    private func export() {
        transfer.export()
    }

    private func importFile() {
        transfer.importConfiguration()
    }
}

#Preview {
    SettingsGrid {
        ConfigurationSection()
    }
    .scenePadding()
    .previewEnvironment()
}
