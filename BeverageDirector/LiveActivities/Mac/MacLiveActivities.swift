//
//  MacLiveActivities.swift
//  BeverageDirector
//

import AppKit
import os

/// Live Activities of the Mac's own apps, like Now Playing, Shortcuts, and Clock.
///
/// ⚠️ Private, reverse engineered on macOS 27.3.1:
/// - MenuBarAgent lists apps that have shown a Live Activity in `presentedLocalLiveActivityApplications`, an array of
///   bundle identifiers next to the "Allow in the Menu Bar" switches.
/// - The switches are in `AppAuthorizationRecords` in `com.apple.liveactivitiesd`, a `[String: Bool]`. An app without
///   one is allowed. liveactivitiesd reads them afresh whenever it needs one, so a change counts from the app's next
///   Live Activity on; one that's already showing stays.
/// - System Settings changes them through `ActivityAuthorization` in ActivityKit, which also ends the current Live
///   Activity. liveactivitiesd refuses that without `com.apple.private.activitykit.activityAuthorizer`.
enum MacLiveActivities {
    /// The service behind Now Playing. It has a blank name and icon.
    static let nowPlayingID = "com.apple.MediaRemoteUIService"

    private static let appsKey = "presentedLocalLiveActivityApplications"
    private static let domain = "com.apple.liveactivitiesd" as CFString
    private static let recordsKey = "AppAuthorizationRecords" as CFString

    /// The apps that have shown a Live Activity, sorted by name.
    static func apps() -> [LiveActivityApp] {
        let records = records() ?? [:]
        let ids = MenuBarAllowList.propertyList(forKey: appsKey) as? [String] ?? []
        return Set(ids).compactMap { id in
            guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else {
                Logger.liveActivities.info("Skipping \(id, privacy: .public): not installed")
                return nil
            }
            return LiveActivityApp(id: id, name: name(for: id, at: url), url: url, isAllowed: records[id] ?? true)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Every switch macOS has, including those of apps that aren't installed or haven't shown a Live Activity yet.
    static func switches() -> [String: Bool] {
        let listed = Dictionary(uniqueKeysWithValues: apps().map { ($0.id, $0.isAllowed) })
        return listed.merging(records() ?? [:]) { _, record in record }
    }

    @discardableResult
    static func setAllowed(_ allowed: Bool, for ids: Set<String>) -> Bool {
        guard var records = records() else {
            Logger.liveActivities.error("macOS keeps the Live Activity switches in an unknown format, leaving them alone")
            return false
        }
        for id in ids {
            records[id] = allowed
        }
        CFPreferencesSetAppValue(recordsKey, records as CFDictionary, domain)
        let saved = CFPreferencesAppSynchronize(domain)
        Logger.liveActivities.notice("Mac Live Activities \(allowed ? "+" : "-", privacy: .public)\(ids.sorted().joined(separator: " "), privacy: .public), saved: \(saved)")
        return saved
    }

    /// `nil` if there are records we can't read, which must not be overwritten.
    private static func records() -> [String: Bool]? {
        CFPreferencesAppSynchronize(domain)
        guard let value = CFPreferencesCopyAppValue(recordsKey, domain) else { return [:] }
        return value as? [String: Bool]
    }

    private static func name(for id: String, at url: URL) -> String {
        if id == nowPlayingID { return String(localized: "Now Playing") }
        let name = Bundle(url: url)?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
        return name ?? url.deletingPathExtension().lastPathComponent
    }
}
