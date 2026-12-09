//
//  UpdatesSettingsView.swift
//  BeverageDirector
//

import SwiftUI

/// The Updates tab: the app's icon and version on a panel at the left, Sparkle's settings on the right.
struct UpdatesSettingsView: View {
    let updater: any UpdateChecking

    var body: some View {
        HStack(spacing: 0) {
            AppIdentityPanel()
            SettingsGrid {
                AutomaticUpdatesSection(updater: updater)
                SettingsSeparator()
                LastCheckSection(updater: updater)
            }
            .scenePadding()
        }
        // A background takes the stack's full height, which the panel itself wouldn't.
        .background(alignment: .leading) {
            Rectangle()
                .fill(.quaternary.opacity(0.4))
                .frame(width: AppIdentityPanel.width)
        }
        .fixedSize()
    }
}

#Preview {
    UpdatesSettingsView(updater: PreviewUpdater())
}
