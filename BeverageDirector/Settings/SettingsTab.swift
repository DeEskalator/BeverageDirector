//
//  SettingsTab.swift
//  BeverageDirector
//

import Foundation

/// The Settings window's tabs, in toolbar order.
enum SettingsTab: String, CaseIterable {
    case general, icons, liveActivities, updates

    /// The tabs this version of macOS has a use for.
    static let available = allCases.filter { $0 != .liveActivities || LiveActivityManager.isSupported }

    /// `UserDefaults` key for the last selected tab.
    static let storageKey = "selectedSettingsTab"

    var title: String {
        switch self {
        case .general: String(localized: "General")
        case .icons: String(localized: "Icons")
        case .liveActivities: String(localized: "Live Activities")
        case .updates: String(localized: "Updates")
        }
    }

    /// Tabs with a table can be resized by hand and keep their size; the others fit their content.
    var resizing: (ideal: CGSize, minimum: CGSize)? {
        switch self {
        case .general, .updates: nil
        case .icons: (IconsSettingsView.idealSize, IconsSettingsView.minimumSize)
        case .liveActivities: (LiveActivitiesSettingsView.idealSize, LiveActivitiesSettingsView.minimumSize)
        }
    }

    /// Edit › Find… (⌘F) works in these tabs.
    var hasSearchField: Bool {
        switch self {
        case .general, .updates: false
        case .icons, .liveActivities: true
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .icons: "menubar.rectangle"
        case .liveActivities: "timer"
        case .updates: "arrow.triangle.2.circlepath"
        }
    }
}
