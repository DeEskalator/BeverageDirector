//
//  LiveActivityItem.swift
//  BeverageDirector
//

import AppKit
import UniformTypeIdentifiers

/// An app in the Live Activities table, with the keys the table sorts by.
struct LiveActivityItem: Identifiable {
    enum Source {
        case protectionOverride(ProtectionOverrideApp)
        case mac(LiveActivityApp)
        case phone(LiveActivityApp)
    }

    let source: Source
    /// 0 when shown, 1 when hidden, so ascending puts shown apps first.
    var shownRank = 0

    /// Prefixed, because the same bundle identifier can be in more than one section.
    var id: String {
        "\(section.rawValue).\(appID)"
    }

    var section: LiveActivitySection {
        switch source {
        case .protectionOverride: .protectionOverride
        case .mac: .mac
        case .phone: .phone
        }
    }

    /// The app's bundle identifier or path.
    var appID: String {
        switch source {
        case .protectionOverride(let app): app.id
        case .mac(let app), .phone(let app): app.id
        }
    }

    var name: String {
        switch source {
        case .protectionOverride(let app): app.name
        case .mac(let app), .phone(let app): app.name
        }
    }

    /// Ascending puts apps in use first, then the most recently used, then those without a known time.
    var recencyRank: Double {
        guard case .protectionOverride(let app) = source, let lastUsed = app.lastUsed else { return .infinity }
        // Apps in use all rank the same, so they don't swap places whenever macOS updates their times.
        return app.isActive() ? -.infinity : -lastUsed.timeIntervalSinceReferenceDate
    }

    var icon: NSImage {
        let workspace = NSWorkspace.shared
        switch source {
        case .protectionOverride(let app):
            guard let path = app.bundlePath ?? workspace.urlForApplication(withBundleIdentifier: app.id)?.path else {
                return workspace.icon(for: .application)
            }
            return workspace.icon(forFile: path)
        case .mac(let app), .phone(let app):
            return workspace.icon(forFile: app.url.path)
        }
    }

    func matches(_ searchText: String) -> Bool {
        searchText.isEmpty || name.localizedStandardContains(searchText) || appID.localizedStandardContains(searchText)
    }
}
