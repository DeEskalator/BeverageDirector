//
//  PhoneLiveActivities.swift
//  BeverageDirector
//

import AppKit
import os

/// Live Activities of iPhone apps, which macOS mirrors into the menu bar.
///
/// ⚠️ Private, reverse engineered on macOS 27.3.1:
/// - The switches live in `remoteLiveActivityApplications` next to the "Allow in the Menu Bar" ones, a dictionary of
///   `{bundleID, isAllowed}` by bundle identifier. MenuBarAgent adds an app when it first shows a Live Activity and
///   observes changes (`Preferences: changed 'remoteLiveActivityApplications'`).
/// - `RemoteLiveActivitiesEnabled` in `com.apple.controlcenter` turns all of them on or off.
/// - Names and icons come from the placeholders macOS keeps for iPhone apps, which System Settings uses too.
enum PhoneLiveActivities {
    private static let key = "remoteLiveActivityApplications"
    private static let domain = "com.apple.controlcenter" as CFString
    private static let enabledKey = "RemoteLiveActivitiesEnabled" as CFString

    static var isEnabled: Bool {
        CFPreferencesAppSynchronize(domain)
        return CFPreferencesCopyAppValue(enabledKey, domain) as? Bool ?? true
    }

    static func setEnabled(_ enabled: Bool) {
        CFPreferencesSetAppValue(enabledKey, enabled as CFBoolean, domain)
        Logger.liveActivities.notice("iPhone Live Activities enabled: \(enabled), synchronize: \(CFPreferencesAppSynchronize(domain))")
        MenuBarAllowList.postValuesChanged(in: domain as String)
    }

    /// Apps still installed on the iPhone, sorted by name.
    static func apps() -> [LiveActivityApp] {
        entries().compactMap { id, entry in
            guard let placeholder = placeholder(for: id) else {
                Logger.liveActivities.info("Skipping \(id, privacy: .public): not on the iPhone anymore")
                return nil
            }
            return LiveActivityApp(id: id, name: placeholder.name, url: placeholder.url, isAllowed: entry["isAllowed"] as? Bool ?? true)
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func setAllowed(_ allowed: Bool, for ids: Set<String>) {
        var entries = entries()
        for id in ids where entries[id] != nil {
            entries[id]?["isAllowed"] = allowed
        }
        guard !entries.isEmpty else { return }
        let saved = MenuBarAllowList.setPropertyList(entries, forKey: key)
        Logger.liveActivities.notice("iPhone Live Activities \(allowed ? "+" : "-", privacy: .public)\(ids.sorted().joined(separator: " "), privacy: .public), saved: \(saved)")
    }

    private static func entries() -> [String: [String: Any]] {
        MenuBarAllowList.propertyList(forKey: key) as? [String: [String: Any]] ?? [:]
    }

    // MARK: - Private LSApplicationRecord SPI

    private typealias Allocate = @convention(c) (AnyClass, Selector) -> Unmanaged<AnyObject>?
    private typealias Initialize = @convention(c) (Unmanaged<AnyObject>, Selector, NSString, UnsafeMutableRawPointer?) -> Unmanaged<AnyObject>?

    private static func placeholder(for id: String) -> (name: String, url: URL)? {
        let allocate = NSSelectorFromString("alloc")
        let initialize = NSSelectorFromString("initWithRemotePlaceholderBundleIdentifier:error:")
        guard let recordClass: AnyClass = NSClassFromString("LSApplicationRecord"),
              let allocateMethod = class_getClassMethod(recordClass, allocate),
              let initializeMethod = class_getInstanceMethod(recordClass, initialize) else {
            Logger.liveActivities.error("LSApplicationRecord can't look up iPhone apps")
            return nil
        }
        // Called by hand because an initializer consumes the object `alloc` returned, which `perform` doesn't know.
        guard let allocated = unsafeBitCast(method_getImplementation(allocateMethod), to: Allocate.self)(recordClass, allocate),
              let record = unsafeBitCast(method_getImplementation(initializeMethod), to: Initialize.self)(allocated, initialize, id as NSString, nil)?
                  .takeRetainedValue() as? NSObject,
              record.responds(to: NSSelectorFromString("localizedName")), record.responds(to: NSSelectorFromString("URL")),
              let name = record.value(forKey: "localizedName") as? String, let url = record.value(forKey: "URL") as? URL else { return nil }
        return (name, url)
    }
}
