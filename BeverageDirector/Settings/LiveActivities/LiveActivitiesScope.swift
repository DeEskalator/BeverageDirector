//
//  LiveActivitiesScope.swift
//  BeverageDirector
//

import Foundation

/// The scope buttons above the Live Activities table.
enum LiveActivitiesScope: String, CaseIterable, Identifiable {
    case all, protectionOverride, mac, phone

    /// `UserDefaults` key for the last selected scope.
    static let storageKey = "liveActivitiesScope"

    var id: Self { self }

    var title: String {
        section?.title ?? String(localized: "All")
    }

    /// The only section this scope lists, or `nil` for all of them under their own disclosure rows.
    var section: LiveActivitySection? {
        switch self {
        case .all: nil
        case .protectionOverride: .protectionOverride
        case .mac: .mac
        case .phone: .phone
        }
    }
}
