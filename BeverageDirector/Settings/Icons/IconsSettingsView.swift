//
//  IconsSettingsView.swift
//  BeverageDirector
//

import SwiftUI

/// The Icons tab: every system item and app in one table, with a checkbox per state.
/// Loads the tracked apps, or explains that they can't be read.
struct IconsSettingsView: View {
    @Environment(MenuBarProfiles.self) private var profiles
    @Environment(\.previewPermissions) private var previewPermissions

    /// `nil` while loading or when System Settings can't be read.
    @State private var apps: [MenuBarAllowList.App]?
    @State private var hasLoaded = false

    /// The window opens at this size; the Settings window controller uses it too.
    static let idealSize = CGSize(width: 720, height: 720)
    /// The smallest the window can be made while this tab is shown.
    static let minimumSize = CGSize(width: 640, height: 480)

    var body: some View {
        Group {
            if let apps {
                IconsTable(apps: apps)
            } else if hasLoaded {
                MenuBarSettingsUnavailableView { reload() }
            } else {
                ProgressView()
            }
        }
        .scenePadding()
        .frame(
            minWidth: Self.minimumSize.width, idealWidth: Self.idealSize.width, maxWidth: .infinity,
            minHeight: Self.minimumSize.height, idealHeight: Self.idealSize.height, maxHeight: .infinity
        )
        .task { reload() }
        // Apps get installed and uninstalled while BeverageDirector is in the background, and the Settings window
        // stays alive once opened, so read the list again whenever we come back.
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                reload()
            }
        }
        // Access can be granted from the General tab while this one stays alive.
        .task {
            for await _ in NotificationCenter.default.notifications(named: MenuBarAllowList.accessDidChange) {
                reload()
            }
        }
    }

    private func reload() {
        let ownIdentifier = Bundle.main.bundleIdentifier
        let isReadable = previewPermissions?.menuBarSettings ?? true
        apps = isReadable ? MenuBarAllowList.installedApps()?.filter { $0.id != ownIdentifier } : nil
        hasLoaded = true
        profiles.seedIfNeeded()
    }
}

#Preview {
    IconsSettingsView()
        .previewEnvironment()
}
