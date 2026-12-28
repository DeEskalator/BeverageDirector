//
//  LiveActivitySection.swift
//  BeverageDirector
//

import SwiftUI

/// A disclosure section in the Live Activities table. Nonisolated, because `Table`'s row builder isn't on the main actor.
nonisolated enum LiveActivitySection: String, CaseIterable, Identifiable {
    case protectionOverride, mac, phone

    var id: Self { self }

    var title: String {
        switch self {
        case .protectionOverride: String(localized: "Protection Override")
        case .mac: String(localized: "Mac Apps")
        case .phone: String(localized: "iPhone Apps")
        }
    }

    var symbol: MenuBarSystemItems.Symbol {
        switch self {
        case .protectionOverride: .protectionOverride
        case .mac: "desktopcomputer"
        case .phone: "iphone"
        }
    }

    var color: Color {
        switch self {
        case .protectionOverride: .blue
        case .mac: .indigo
        case .phone: .gray
        }
    }
}
