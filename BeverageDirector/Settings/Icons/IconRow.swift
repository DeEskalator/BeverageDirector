//
//  IconRow.swift
//  BeverageDirector
//

import Foundation

/// One row in the Icons table: a system item or an app, with the keys the table sorts by.
struct IconRow: Identifiable {
    enum Source {
        case systemItem(MenuBarSystemItems.Item)
        case app(MenuBarAllowList.App)
    }

    let source: Source
    /// 0 when shown, 1 when hidden, so ascending puts shown items first.
    let collapsedRank: Int
    let expandedRank: Int

    var id: String {
        switch source {
        case .systemItem(let item): item.id
        case .app(let app): app.id
        }
    }

    var name: String {
        switch source {
        case .systemItem(let item): item.name
        case .app(let app): app.name
        }
    }

    /// Has System Settings' "Show When Active / Always Show" menu.
    var hasShowOptions: Bool {
        if case .systemItem(let item) = source { item.hasShowOptions } else { false }
    }

    func matches(_ searchText: String) -> Bool {
        searchText.isEmpty || name.localizedStandardContains(searchText) || id.localizedStandardContains(searchText)
    }

    /// Whether an item showed in each state when the table was last sorted.
    struct Visibility {
        let collapsed: Bool
        let expanded: Bool
    }

    /// `systemItems` and `apps`. Sort keys come from `snapshot` where it has the item, so sorting by a state
    /// doesn't move a row the moment its checkbox is clicked.
    static func rows(systemItems: [MenuBarSystemItems.Item], apps: [MenuBarAllowList.App], profiles: MenuBarProfiles, snapshot: [String: Visibility]) -> [IconRow] {
        let sources = systemItems.map(Source.systemItem) + apps.map(Source.app)
        return sources.map { source in
            let id = switch source {
            case .systemItem(let item): item.id
            case .app(let app): app.id
            }
            let visibility = snapshot[id] ?? Visibility(
                collapsed: profiles.isVisible(id, in: .collapsed),
                expanded: profiles.isVisible(id, in: .expanded)
            )
            return IconRow(source: source, collapsedRank: visibility.collapsed ? 0 : 1, expandedRank: visibility.expanded ? 0 : 1)
        }
    }
}
