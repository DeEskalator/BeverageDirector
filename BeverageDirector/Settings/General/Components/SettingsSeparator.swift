//
//  SettingsSeparator.swift
//  BeverageDirector
//

import SwiftUI

/// A separator between groups of the General tab. Placed directly in the grid, it spans all columns; it takes the
/// grid's width rather than widening it.
struct SettingsSeparator: View {
    var body: some View {
        Divider()
            .gridCellUnsizedAxes(.horizontal)
    }
}

#Preview {
    SettingsGrid {
        SettingsSection("Above:") {
            Toggle("An option", isOn: .constant(true))
        }
        SettingsSeparator()
        SettingsSection("Below:") {
            Toggle("Another option", isOn: .constant(false))
        }
    }
    .scenePadding()
}
