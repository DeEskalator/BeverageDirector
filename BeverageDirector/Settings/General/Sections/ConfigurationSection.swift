//
//  ConfigurationSection.swift
//  BeverageDirector
//

import SwiftUI

/// Saving both states to a `.bdconfig` file and loading one.
struct ConfigurationSection: View {
    @Environment(ConfigurationTransfer.self) private var transfer

    var body: some View {
        SettingsSection("Configuration:") {
            VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                HStack(alignment: .firstTextBaseline) {
                    Button("Export…", action: export)
                    Button("Import…", action: importFile)
                }
                SettingDescription("Back up which icons Collapsed and Expanded show and move\nthem to another Mac.")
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
