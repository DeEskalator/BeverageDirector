//
//  ShortcutSection.swift
//  BeverageDirector
//

import SwiftUI

/// The system-wide shortcut that switches between Collapsed and Expanded.
struct ShortcutSection: View {
    var body: some View {
        SettingsSection("Keyboard Shortcut:") {
            VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                ShortcutRecorder()
                SettingDescription("Switches between Collapsed and Expanded from any app.")
            }
        }
    }
}

#Preview {
    SettingsGrid {
        ShortcutSection()
    }
    .scenePadding()
    .previewEnvironment()
}
