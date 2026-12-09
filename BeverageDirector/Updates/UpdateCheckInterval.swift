//
//  UpdateCheckInterval.swift
//  BeverageDirector
//

import Foundation

/// The intervals the Updates tab offers for Sparkle's `updateCheckInterval`.
enum UpdateCheckInterval: TimeInterval, CaseIterable, Identifiable {
    case daily = 86_400
    case weekly = 604_800
    case monthly = 2_592_000

    var id: Self { self }

    var title: String {
        switch self {
        case .daily: String(localized: "Daily")
        case .weekly: String(localized: "Weekly")
        case .monthly: String(localized: "Monthly")
        }
    }

    /// The offered interval nearest to `seconds`, for a value set outside the Updates tab.
    init(closestTo seconds: TimeInterval) {
        self = Self.allCases.min { abs($0.rawValue - seconds) < abs($1.rawValue - seconds) } ?? .daily
    }
}
