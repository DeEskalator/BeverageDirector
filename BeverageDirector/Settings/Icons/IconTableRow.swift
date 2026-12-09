//
//  IconTableRow.swift
//  BeverageDirector
//

/// A row in the Icons table: a section header or an item. The sort keys give section rows neutral values; sections
/// are never sorted against items, only items within a section against each other.
enum IconTableRow: Identifiable {
    case section(IconSection, count: Int)
    case item(IconRow)

    static let sectionIDPrefix = "section."

    var id: String {
        switch self {
        case .section(let section, _): Self.sectionIDPrefix + section.rawValue
        case .item(let row): row.id
        }
    }

    var name: String {
        switch self {
        case .section(let section, _): section.title
        case .item(let row): row.name
        }
    }

    var collapsedRank: Int {
        if case .item(let row) = self { row.collapsedRank } else { 0 }
    }

    var expandedRank: Int {
        if case .item(let row) = self { row.expandedRank } else { 0 }
    }

    var item: IconRow? {
        if case .item(let row) = self { row } else { nil }
    }
}
