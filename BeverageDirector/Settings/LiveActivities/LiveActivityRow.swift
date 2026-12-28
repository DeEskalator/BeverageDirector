//
//  LiveActivityRow.swift
//  BeverageDirector
//

/// A row in the Live Activities table: a section header or an app. The sort keys give section rows neutral values;
/// sections are never sorted against apps, only apps within a section against each other.
enum LiveActivityRow: Identifiable {
    case section(LiveActivitySection)
    case item(LiveActivityItem)

    var id: String {
        switch self {
        case .section(let section): "section.\(section.rawValue)"
        case .item(let item): item.id
        }
    }

    var name: String {
        switch self {
        case .section(let section): section.title
        case .item(let item): item.name
        }
    }

    var recencyRank: Double { item?.recencyRank ?? 0 }
    var shownRank: Int { item?.shownRank ?? 0 }

    var item: LiveActivityItem? {
        if case .item(let item) = self { item } else { nil }
    }
}
