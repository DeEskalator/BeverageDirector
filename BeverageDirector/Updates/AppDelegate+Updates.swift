//
//  AppDelegate+Updates.swift
//  BeverageDirector
//

import Foundation
import os
import Sparkle

/// Settings talks to Sparkle through this, so nothing creates the updater before launch finishes.
extension AppDelegate: UpdateChecking {
    var automaticallyChecksForUpdates: Bool {
        get { updaterController.updater.automaticallyChecksForUpdates }
        set { updaterController.updater.automaticallyChecksForUpdates = newValue }
    }

    var automaticallyDownloadsUpdates: Bool {
        get { updaterController.updater.automaticallyDownloadsUpdates }
        set { updaterController.updater.automaticallyDownloadsUpdates = newValue }
    }

    var updateCheckInterval: TimeInterval {
        get { updaterController.updater.updateCheckInterval }
        set { updaterController.updater.updateCheckInterval = newValue }
    }

    var lastUpdateCheckDate: Date? {
        updaterController.updater.lastUpdateCheckDate
    }

    func checkForUpdates() {
        updaterController.checkForUpdates(nil)
    }
}

/// A menu bar app can't let a scheduled update alert steal focus, so Sparkle asks us to point out pending updates ourselves.
extension AppDelegate: SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        Logger.updates.notice("Showing update \(update.displayVersionString, privacy: .public), user initiated: \(state.userInitiated)")
        if !state.userInitiated {
            statusItem?.isUpdateAvailable = true
        }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        statusItem?.isUpdateAvailable = false
    }

    func standardUserDriverWillFinishUpdateSession() {
        statusItem?.isUpdateAvailable = false
    }
}
