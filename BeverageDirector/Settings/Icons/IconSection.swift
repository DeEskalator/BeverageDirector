//
//  IconSection.swift
//  BeverageDirector
//

import SwiftUI

/// A disclosure section in the Icons table. Nonisolated, because `Table`'s row builder isn't on the main actor.
nonisolated enum IconSection: String, CaseIterable, Identifiable {
    case systemItems, apps

    var id: Self { self }

    var title: String {
        switch self {
        case .systemItems: "System Items"
        case .apps: "Apps"
        }
    }

    var symbol: MenuBarSystemItems.Symbol {
        switch self {
        case .systemItems: "switch.2"
        case .apps: "macwindow"
        }
    }

    var color: Color {
        switch self {
        case .systemItems: .gray
        case .apps: .blue
        }
    }

    init(_ row: IconRow) {
        self = if case .systemItem = row.source { .systemItems } else { .apps }
    }
}
