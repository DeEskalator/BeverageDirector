//
//  ProtectionOverrideIndicator.swift
//  BeverageDirector
//

import Foundation

/// What the menu bar shows while an app uses App Protection Override. The raw values are saved in settings and
/// `.bdconfig` files.
nonisolated enum ProtectionOverrideIndicator: String, CaseIterable, Identifiable, Codable {
    /// macOS's default.
    case liveActivity
    /// The small icon macOS falls back to when an app's Live Activity is hidden.
    case menuBarIcon
    case nothing

    var id: Self { self }

    var title: String {
        switch self {
        case .liveActivity: String(localized: "Live Activity")
        case .menuBarIcon: String(localized: "Menu Bar Icon")
        case .nothing: String(localized: "Nothing")
        }
    }
}
