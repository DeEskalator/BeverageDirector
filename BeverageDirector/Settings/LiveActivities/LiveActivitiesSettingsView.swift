//
//  LiveActivitiesSettingsView.swift
//  BeverageDirector
//

import SwiftUI

/// The Live Activities tab: what shows while apps use App Protection Override, whether iPhone Live Activities show, and a
/// table with a checkbox for every app. Explains what to do instead while a permission is missing.
struct LiveActivitiesSettingsView: View {
    @Environment(LiveActivityManager.self) private var manager
    @Environment(\.previewPermissions) private var previewPermissions

    @State private var isMenuBarSettingsReadable = MenuBarAllowList.isReadable

    /// The window opens at this size, which makes the table as large as the one in the Icons tab.
    static let idealSize = CGSize(
        width: IconsSettingsView.idealSize.width,
        height: IconsSettingsView.idealSize.height + heightAroundTable
    )
    /// The controls above the table and the note below it, with their spacing.
    private static let heightAroundTable = 187.0
    /// The smallest the window can be made while this tab is shown.
    static let minimumSize = CGSize(width: 640, height: 520)

    var body: some View {
        Group {
            if let missingAccess {
                LiveActivitiesUnavailableView(missingAccess: missingAccess) {
                    Task { await reload() }
                }
            } else if manager.hasAccess == nil {
                ProgressView()
            } else {
                content
            }
        }
        .scenePadding()
        .frame(
            minWidth: Self.minimumSize.width, idealWidth: Self.idealSize.width, maxWidth: .infinity,
            minHeight: Self.minimumSize.height, idealHeight: Self.idealSize.height, maxHeight: .infinity
        )
        // Runs whenever the tab comes back, then follows changes made in System Settings or on the iPhone meanwhile.
        .task {
            await reload()
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                await reload()
            }
        }
        // Access can be granted from the General tab while this one stays alive.
        .task {
            for await _ in NotificationCenter.default.notifications(named: MenuBarAllowList.accessDidChange) {
                await reload()
            }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            LiveActivityNotice()
            SettingsGrid {
                ProtectionOverrideSection()
                SettingsSeparator()
                PhoneActivitiesSection()
            }
            .fixedSize()
            .frame(maxWidth: .infinity)
            .coordinateSpace(SettingsSeparator.coordinateSpace)
            .padding(.bottom, SettingsLayout.separatorSpacing)
            LiveActivitiesTable()
            SettingDescription("Changes to Mac apps take effect with their next Live Activity.")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, SettingsLayout.groupSpacing)
        }
    }

    /// Control Center's folder first: without it there's nothing to list.
    private var missingAccess: LiveActivitiesUnavailableView.MissingAccess? {
        if !isMenuBarSettingsReadable { return .menuBarSettings }
        return manager.hasAccess == false ? .liveActivitySettings : nil
    }

    private func reload() async {
        isMenuBarSettingsReadable = previewPermissions?.menuBarSettings ?? MenuBarAllowList.isReadable
        manager.reloadApps()
        await manager.checkAccess()
    }
}

#Preview {
    LiveActivitiesSettingsView()
        .frame(width: LiveActivitiesSettingsView.idealSize.width, height: LiveActivitiesSettingsView.idealSize.height)
        .previewEnvironment()
}
