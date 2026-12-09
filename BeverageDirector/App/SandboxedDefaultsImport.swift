//
//  SandboxedDefaultsImport.swift
//  BeverageDirector
//

import Foundation
import os

/// Up to 1.0.4 BeverageDirector was sandboxed, so its preferences live in its container. Without the sandbox,
/// `UserDefaults.standard` reads `~/Library/Preferences` instead and would start empty, seeding both states
/// from System Settings and making them identical. This copies the old preferences over once.
enum SandboxedDefaultsImport {
    private static let doneKey = "importedSandboxedDefaults"

    static func runIfNeeded(into defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: doneKey), let bundleID = Bundle.main.bundleIdentifier else { return }
        let url = URL.userHomeDirectory.appending(path: "Library/Containers/\(bundleID)/Data/Library/Preferences/\(bundleID).plist")
        guard FileManager.default.fileExists(atPath: url.path) else {
            Logger.profiles.notice("No sandboxed preferences at \(url.path, privacy: .public), nothing to import")
            defaults.set(true, forKey: doneKey)
            return
        }
        do {
            let data = try Data(contentsOf: url)
            guard let old = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
                Logger.profiles.error("Sandboxed preferences have an unexpected root type")
                return
            }
            // The old values win: anything already here was written by a launch that couldn't see them.
            // The bookmark to Control Center's folder only mattered inside the sandbox.
            for (key, value) in old where key != "controlCenterContainerBookmark" {
                defaults.set(value, forKey: key)
            }
            defaults.set(true, forKey: doneKey)
            Logger.profiles.notice("Imported \(old.count) sandboxed preference(s): \(old.keys.sorted().joined(separator: ", "), privacy: .public)")
        } catch {
            Logger.profiles.error("Importing sandboxed preferences failed: \(String(describing: error), privacy: .public)")
        }
    }
}
