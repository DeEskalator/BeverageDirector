//
//  ProtectionOverrideUsage.swift
//  BeverageDirector
//

import AppKit
import CoreGraphics

/// Which apps use App Protection Override right now or did recently.
///
/// ⚠️ Private. macOS keeps the apps in `DisplayInUseState` in `com.apple.universalaccess`, a property list stored as
/// data. Times in it are seconds of system uptime. Reading it needs no permission.
nonisolated enum ProtectionOverrideUsage {
    static let domain = "com.apple.universalaccess"
    static let stateKey = "DisplayInUseState"

    /// The apps in `state`, unless it was written before the Mac last started up.
    static func apps(in state: Data?, now: Date = .now, uptime: TimeInterval = ProcessInfo.processInfo.systemUptime,
                     bootSession: String? = currentBootSession) -> [ProtectionOverrideApp] {
        guard let state,
              let plist = try? PropertyListSerialization.propertyList(from: state, format: nil) as? [String: Any],
              let entries = plist["clients"] as? [[String: Any]] else { return [] }
        let session = (plist["session"] as? [String: Any])?["bootSessionUUID"] as? String
        if let session, let bootSession, session != bootSession { return [] }

        return entries.compactMap { entry in
            guard let client = entry["client"] as? [String: Any], let key = client["identityKey"] as? String else { return nil }
            let id = identifier(fromKey: key)
            let taps = entry["taps"] as? [[String: Any]] ?? []
            let times = [entry["addedTime"], entry["lastTimedActivityTime"]].compactMap { $0 as? Double }
                + taps.compactMap { $0["lastAssertedTime"] as? Double }
            return ProtectionOverrideApp(
                id: id,
                name: client["displayName"] as? String ?? id,
                bundlePath: client["bundlePath"] as? String,
                lastUsed: times.max().map { now.addingTimeInterval(min(0, $0 - uptime)) }
            )
        }
    }

    /// Apps with an event tap that can change input. `DisplayInUseState` can list a new app several seconds after its
    /// Live Activity appears; its tap is there right away. This only reads who registered taps, never any input.
    static func eventTapOwners(now: Date = .now) -> [ProtectionOverrideApp] {
        var count: UInt32 = 0
        var taps = [CGEventTapInformation](repeating: CGEventTapInformation(), count: 128)
        guard CGGetEventTapList(UInt32(taps.count), &taps, &count) == .success else { return [] }
        let processes = Set(taps.prefix(Int(count)).filter { $0.enabled && $0.options == .defaultTap }.map(\.tappingProcess))
        return processes.compactMap { process in
            guard let app = NSRunningApplication(processIdentifier: process),
                  let id = app.bundleIdentifier, !id.hasPrefix("com.apple.") else { return nil }
            return ProtectionOverrideApp(id: id, name: app.localizedName ?? id, bundlePath: app.bundleURL?.path, lastUsed: now)
        }
    }

    /// `bundle:com.example.App` or `path:/usr/local/bin/tool`.
    private static func identifier(fromKey key: String) -> String {
        for prefix in ["bundle:", "path:"] where key.hasPrefix(prefix) {
            return String(key.dropFirst(prefix.count))
        }
        return key
    }

    static let currentBootSession: String? = {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &bytes, &size, nil, 0) == 0 else { return nil }
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }()
}
