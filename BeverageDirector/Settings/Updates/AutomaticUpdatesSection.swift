//
//  AutomaticUpdatesSection.swift
//  BeverageDirector
//

import os
import SwiftUI

/// Whether Sparkle checks and installs on its own, and how often it checks.
struct AutomaticUpdatesSection: View {
    let updater: any UpdateChecking

    @State private var checksAutomatically = false
    @State private var downloadsAutomatically = false
    @State private var interval = UpdateCheckInterval.daily

    var body: some View {
        SettingsSection("Automatically:") {
            Toggle("Check for updates", isOn: $checksAutomatically)
            Toggle("Download and install updates", isOn: $downloadsAutomatically)
                .disabled(!checksAutomatically)
        }
        SettingsSection("Check:") {
            Picker("Check", selection: $interval) {
                ForEach(UpdateCheckInterval.allCases) { interval in
                    Text(interval.title)
                }
            }
            .labelsHidden()
            .fixedSize()
            .disabled(!checksAutomatically)
        }
        .onAppear(perform: readPreferences)
        .onChange(of: checksAutomatically, checksAutomaticallyChanged)
        .onChange(of: downloadsAutomatically, downloadsAutomaticallyChanged)
        .onChange(of: interval, intervalChanged)
    }

    private func readPreferences() {
        checksAutomatically = updater.automaticallyChecksForUpdates
        downloadsAutomatically = updater.automaticallyDownloadsUpdates
        interval = UpdateCheckInterval(closestTo: updater.updateCheckInterval)
    }

    /// Choosing either way also answers Sparkle's "check automatically?" question, so it won't ask again.
    private func checksAutomaticallyChanged() {
        guard updater.automaticallyChecksForUpdates != checksAutomatically else { return }
        updater.automaticallyChecksForUpdates = checksAutomatically
        Logger.updates.notice("Automatic checks: \(checksAutomatically)")
    }

    private func downloadsAutomaticallyChanged() {
        guard updater.automaticallyDownloadsUpdates != downloadsAutomatically else { return }
        updater.automaticallyDownloadsUpdates = downloadsAutomatically
        Logger.updates.notice("Automatic downloads: \(downloadsAutomatically)")
    }

    private func intervalChanged() {
        guard updater.updateCheckInterval != interval.rawValue else { return }
        updater.updateCheckInterval = interval.rawValue
        Logger.updates.notice("Check interval: \(interval.rawValue, format: .fixed(precision: 0)) s")
    }
}

#Preview {
    SettingsGrid {
        AutomaticUpdatesSection(updater: PreviewUpdater())
    }
    .scenePadding()
}
