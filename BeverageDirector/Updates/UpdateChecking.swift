//
//  UpdateChecking.swift
//  BeverageDirector
//

import Foundation

/// What the Updates tab needs from Sparkle. Keeps Sparkle out of view construction: Xcode Previews can't
/// create Sparkle's updater, and the app only creates it once launch finishes.
protocol UpdateChecking: AnyObject {
    var automaticallyChecksForUpdates: Bool { get set }
    var automaticallyDownloadsUpdates: Bool { get set }
    var updateCheckInterval: TimeInterval { get set }
    var lastUpdateCheckDate: Date? { get }
    func checkForUpdates()
}
