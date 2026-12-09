//
//  SettingsGrid.swift
//  BeverageDirector
//

import SwiftUI

/// The General tab's two-column grid: right-aligned labels, controls next to them, separators between groups.
/// A `Grid` rather than a columns-style `Form`, because a `Divider` placed directly in a grid spans every column.
struct SettingsGrid<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Grid(
            alignment: .leadingFirstTextBaseline,
            horizontalSpacing: SettingsLayout.labelSpacing,
            verticalSpacing: SettingsLayout.separatorSpacing
        ) {
            content
        }
    }
}

#Preview {
    SettingsGrid {
        SettingsSection("First:") {
            Toggle("An option", isOn: .constant(true))
        }
        SettingsSeparator()
        SettingsSection("Second Section:") {
            Toggle("Another option", isOn: .constant(false))
        }
    }
    .scenePadding()
}
