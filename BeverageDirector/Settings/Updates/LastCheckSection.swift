//
//  LastCheckSection.swift
//  BeverageDirector
//

import SwiftUI

/// When Sparkle last checked, and a manual check.
struct LastCheckSection: View {
    let updater: any UpdateChecking

    var body: some View {
        SettingsSection("Last checked:") {
            // Sparkle doesn't announce new check dates, so read it again every minute along with the relative text.
            TimelineView(.everyMinute) { _ in
                if let date = updater.lastUpdateCheckDate {
                    Text(date, format: .relative(presentation: .named))
                } else {
                    Text("Never")
                }
            }
            Button("Check Now") { updater.checkForUpdates() }
        }
    }
}

#Preview {
    SettingsGrid {
        LastCheckSection(updater: PreviewUpdater())
    }
    .scenePadding()
}
