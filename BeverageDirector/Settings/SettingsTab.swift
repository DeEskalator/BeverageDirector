//
//  SettingsTab.swift
//  BeverageDirector
//

import Foundation

/// The Settings window's tabs, in toolbar order.
enum SettingsTab: String, CaseIterable {
    case general, icons, updates

    /// `UserDefaults` key for the last selected tab.
    static let storageKey = "selectedSettingsTab"

    var title: String {
        switch self {
        case .general: String(localized: "General")
        case .icons: String(localized: "Icons")
        case .updates: String(localized: "Updates")
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .icons: "menubar.rectangle"
        case .updates: "arrow.triangle.2.circlepath"
        }
    }
}
