//
//  MenuBarAllowList+Access.swift
//  BeverageDirector
//

import os
import SwiftUI
import UniformTypeIdentifiers

/// Access to Control Center's group container, which macOS protects even from apps outside the App Sandbox.
///
/// Without access, cfprefsd quietly hands back nothing: no prompt, no error. The user grants it by choosing the
/// folder in an open panel; that access is kept as a security-scoped bookmark and taken up again at every launch.
extension MenuBarAllowList {
    /// Posted after access was granted, so every view that shows its state can update.
    static let accessDidChange = Notification.Name("MenuBarAllowListAccessDidChange")

    /// Not `controlCenterContainerBookmark`, the sandboxed builds' key, which `SandboxedDefaultsImport` skips.
    private static let bookmarkKey = "controlCenterAccessBookmark"

    /// Keeps the access the open panel gave for `url` and stores it for later launches.
    /// Returns `false` when `url` is neither Control Center's folder nor one that contains it.
    @discardableResult
    static func grantAccess(to url: URL) -> Bool {
        let picked = url.standardizedFileURL.resolvingSymlinksInPath()
        let expected = containerURL.standardizedFileURL.resolvingSymlinksInPath()
        Logger.allowList.notice("Picked \(picked.path, privacy: .public), expected \(expected.path, privacy: .public)")
        guard expected.pathComponents.starts(with: picked.pathComponents) else {
            Logger.allowList.error("Picked folder doesn't contain Control Center's container")
            return false
        }
        Logger.allowList.notice("startAccessing: \(url.startAccessingSecurityScopedResource())")
        storeBookmark(for: url)
        Logger.allowList.notice("Readable after granting: \(isReadable)")
        NotificationCenter.default.post(name: accessDidChange, object: nil)
        return true
    }

    /// Takes up the stored access once per launch. Called before every read; only the first call does anything.
    static func restoreAccess() {
        _ = restoredAccess
    }

    private static let restoredAccess: Void = {
        guard let bookmark = UserDefaults.standard.data(forKey: bookmarkKey) else {
            Logger.allowList.notice("No stored bookmark for Control Center's folder")
            return
        }
        do {
            var isStale = false
            let url = try URL(resolvingBookmarkData: bookmark, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
            Logger.allowList.notice("Resolved bookmark to \(url.path, privacy: .public), stale: \(isStale), startAccessing: \(url.startAccessingSecurityScopedResource())")
            if isStale {
                storeBookmark(for: url)
            }
        } catch {
            Logger.allowList.error("Resolving bookmark failed: \(String(describing: error), privacy: .public)")
        }
    }()

    private static func storeBookmark(for url: URL) {
        do {
            let bookmark = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
            Logger.allowList.notice("Saved security-scoped bookmark (\(bookmark.count) bytes)")
        } catch {
            Logger.allowList.error("Creating bookmark failed: \(String(describing: error), privacy: .public)")
        }
    }
}

extension View {
    /// Shows the open panel that lets the user give BeverageDirector access to Control Center's folder.
    func menuBarAccessImporter(isPresented: Binding<Bool>) -> some View {
        modifier(MenuBarAccessImporter(isPresented: isPresented))
    }
}

/// The open panel starts inside Control Center's folder, so confirming it right away picks the right one.
private struct MenuBarAccessImporter: ViewModifier {
    @Binding var isPresented: Bool

    @Environment(MenuBarProfiles.self) private var profiles
    @State private var pickedWrongFolder = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isPresented, allowedContentTypes: [.folder]) { result in
                switch result {
                case .success(let url):
                    if MenuBarAllowList.grantAccess(to: url) {
                        profiles.seedIfNeeded()
                    } else {
                        pickedWrongFolder = true
                    }
                case .failure(let error):
                    Logger.allowList.error("Grant Access panel failed: \(String(describing: error), privacy: .public)")
                }
            }
            .fileDialogDefaultDirectory(MenuBarAllowList.containerURL)
            .fileDialogConfirmationLabel("Grant Access")
            .fileDialogMessage("Click Grant Access to let BeverageDirector change which apps may show icons in the menu bar.")
            .alert("That’s Not Control Center’s Folder", isPresented: $pickedWrongFolder) {
                Button("Try Again") { isPresented = true }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Choose the folder named “group.com.apple.controlcenter”.")
            }
    }
}
