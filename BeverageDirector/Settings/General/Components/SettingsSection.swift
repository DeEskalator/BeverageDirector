//
//  SettingsSection.swift
//  BeverageDirector
//

import SwiftUI

/// One row of the General tab's grid: a right-aligned label ending in a colon, and the section's controls stacked
/// in the second column, aligned to the label's baseline.
struct SettingsSection<Content: View>: View {
    /// Empty for controls that explain themselves; they still line up with the other sections' controls.
    let title: LocalizedStringKey?
    @ViewBuilder let content: Content

    init(_ title: LocalizedStringKey? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        GridRow {
            Text(title ?? "")
                .gridColumnAlignment(.trailing)
            VStack(alignment: .leading, spacing: SettingsLayout.controlSpacing) {
                content
            }
            // Take all the width the label column leaves, so wrapping text is measured at the width it's shown at.
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    SettingsGrid {
        SettingsSection("Section:") {
            Toggle("First option", isOn: .constant(true))
            Toggle("Second option", isOn: .constant(false))
        }
    }
    .scenePadding()
}
