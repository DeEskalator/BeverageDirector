//
//  HiddenLiveActivities.swift
//  BeverageDirector
//

import Foundation
import notify
import os

/// macOS's list of apps whose App Protection Override Live Activity is hidden.
///
/// ⚠️ Private: `APIUsageLiveActivityHiddenClients` in `com.apple.universalaccess`. AXVisualSupportAgent reads it again
/// when `changeNotification` is posted. macOS can refuse to save a write from inside the app and still report success,
/// so writes go through `/usr/bin/defaults`, which reports the truth, and are read back.
nonisolated enum HiddenLiveActivities {
    static let key = "APIUsageLiveActivityHiddenClients"
    private static let changeNotification = "com.apple.accessibility.api-usage.live-activity-hidden-clients.changed"
    private static let probeKey = "BeverageDirectorAccessCheck"

    /// `nil` when the list has an unknown format, which must never be written over.
    static func read() -> [String]? {
        let domain = ProtectionOverrideUsage.domain as CFString
        CFPreferencesAppSynchronize(domain)
        guard let value = CFPreferencesCopyValue(key as CFString, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else { return [] }
        return value as? [String]
    }

    /// Replaces the list. Returns whether macOS saved it.
    @concurrent
    static func write(_ identifiers: [String]) async -> Bool {
        guard runDefaults(["write", ProtectionOverrideUsage.domain, key, "-array"] + identifiers) else {
            Logger.liveActivities.error("macOS refused to save the hidden Live Activities")
            return false
        }
        notify_post(changeNotification)
        // The new value reaches this process a moment after the other one wrote it.
        for _ in 0..<20 {
            if read() == identifiers {
                Logger.liveActivities.notice("Hidden Live Activities: \(identifiers.joined(separator: ", "), privacy: .public)")
                return true
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        Logger.liveActivities.error("The hidden Live Activities didn't change after writing them")
        return false
    }

    /// Whether macOS lets us save the list. Everyone can read the file but writing needs the user's grant, and the only
    /// reliable way to find out is to write: a throwaway key, removed again right away.
    @concurrent
    static func isWritable() async -> Bool {
        guard runDefaults(["write", ProtectionOverrideUsage.domain, probeKey, "-bool", "true"]) else { return false }
        _ = runDefaults(["delete", ProtectionOverrideUsage.domain, probeKey])
        return true
    }

    private static func runDefaults(_ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/defaults")
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            Logger.liveActivities.error("Running defaults failed: \(String(describing: error), privacy: .public)")
            return false
        }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
