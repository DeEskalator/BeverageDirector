//
//  SettingDescription.swift
//  BeverageDirector
//

import SwiftUI

/// Small, secondary text under a setting that explains it, like the description of a `Toggle` with two `Text` labels.
struct SettingDescription: View {
    let text: LocalizedStringKey

    init(_ text: LocalizedStringKey) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
        Button("Some Action") {}
        SettingDescription("Explains what the button above does, in small secondary text.")
    }
    .scenePadding()
}
