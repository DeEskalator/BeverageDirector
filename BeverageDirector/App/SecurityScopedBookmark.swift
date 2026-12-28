//
//  SecurityScopedBookmark.swift
//  BeverageDirector
//

import Foundation
import os

/// Keeps the access an open panel gave to a protected file or folder, so it's there again after a relaunch.
struct SecurityScopedBookmark {
    /// The `UserDefaults` key that holds the bookmark.
    let key: String

    func store(_ url: URL) {
        do {
            let bookmark = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: key)
            Logger.access.notice("Saved \(key, privacy: .public) (\(bookmark.count) bytes)")
        } catch {
            Logger.access.error("Creating \(key, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Takes up the stored access until the app quits. Call it once per launch.
    func restore() {
        guard let bookmark = UserDefaults.standard.data(forKey: key) else {
            Logger.access.notice("No stored \(key, privacy: .public)")
            return
        }
        do {
            var isStale = false
            let url = try URL(resolvingBookmarkData: bookmark, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
            Logger.access.notice("Resolved \(key, privacy: .public) to \(url.path, privacy: .public), stale: \(isStale), startAccessing: \(url.startAccessingSecurityScopedResource())")
            if isStale {
                store(url)
            }
        } catch {
            Logger.access.error("Resolving \(key, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }
}
