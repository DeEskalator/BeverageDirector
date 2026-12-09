//
//  PreviewUpdater.swift
//  BeverageDirector
//

import Foundation

/// Stands in for Sparkle, which Xcode Previews can't create.
final class PreviewUpdater: UpdateChecking {
    var automaticallyChecksForUpdates = true
    var automaticallyDownloadsUpdates = false
    var updateCheckInterval = UpdateCheckInterval.daily.rawValue
    var lastUpdateCheckDate: Date? = .now.addingTimeInterval(-2 * 60 * 60)

    func checkForUpdates() {}
}
