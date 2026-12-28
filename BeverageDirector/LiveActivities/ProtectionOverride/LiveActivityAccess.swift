//
//  LiveActivityAccess.swift
//  BeverageDirector
//

import AppKit
import os
import UniformTypeIdentifiers

/// Access to `com.apple.universalaccess.plist`, where macOS keeps the hidden Live Activities. macOS refuses to save
/// changes to it until the user picks the file in an open panel.
enum LiveActivityAccess {
    static let fileURL = URL.userHomeDirectory.appending(path: "Library/Preferences/com.apple.universalaccess.plist", directoryHint: .notDirectory)

    private static let bookmark = SecurityScopedBookmark(key: "liveActivityAccessBookmark")

    /// Takes up the stored access once per launch; only the first call does anything.
    static func restore() {
        _ = restored
    }

    private static let restored: Void = bookmark.restore()

    /// Asks for the file in an open panel, as a sheet on the key window. Returns `false` when the user cancels.
    static func request() async -> Bool {
        let filter = OnlyFile(url: fileURL)
        let panel = NSOpenPanel()
        panel.delegate = filter
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.showsHiddenFiles = true
        // A file URL opens the enclosing folder with the file already selected.
        panel.directoryURL = fileURL
        panel.prompt = String(localized: "Grant Access")
        panel.message = String(localized: "Select “com.apple.universalaccess.plist”, then click Grant Access to let BeverageDirector hide Live Activities.")
        let response = if let window = NSApp.keyWindow {
            await panel.beginSheetModal(for: window)
        } else {
            panel.runModal()
        }
        // The panel only holds its delegate weakly.
        withExtendedLifetime(filter) {}
        guard response == .OK, let url = panel.url else { return false }
        Logger.access.notice("Picked \(url.path, privacy: .public), startAccessing: \(url.startAccessingSecurityScopedResource())")
        bookmark.store(url)
        return true
    }

    /// Disables everything but one file in an open panel.
    private final class OnlyFile: NSObject, NSOpenSavePanelDelegate {
        private let path: String

        init(url: URL) {
            path = url.standardizedFileURL.path
        }

        func panel(_ sender: Any, shouldEnable url: URL) -> Bool {
            url.standardizedFileURL.path == path
        }
    }
}
