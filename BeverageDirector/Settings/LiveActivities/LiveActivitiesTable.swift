//
//  LiveActivitiesTable.swift
//  BeverageDirector
//

import SwiftUI

/// Every app whose Live Activities can be managed, with a checkbox to show them. Scope buttons and a search field
/// narrow the rows; All groups them under a disclosure row per kind. Sorted by name unless another header is clicked.
struct LiveActivitiesTable: View {
    @Environment(LiveActivityManager.self) private var manager
    @AppStorage(LiveActivitiesScope.storageKey) private var scope = LiveActivitiesScope.all
    @State private var searchText = ""
    @State private var selection = Set<LiveActivityRow.ID>()
    @State private var sortOrder = Self.defaultSortOrder
    @State private var expandedSections = Set(LiveActivitySection.allCases)
    /// Which apps were shown when the sort order last changed, so sorting by Show doesn't move a row the moment its
    /// checkbox is clicked.
    @State private var sortSnapshot: [LiveActivityItem.ID: Bool] = [:]

    /// Alphabetical. Also breaks ties when sorting by another column.
    private static let defaultSortOrder = [KeyPathComparator(\LiveActivityRow.name, comparator: .localizedStandard)]

    var body: some View {
        // A local, so table cells and the context menu capture the object instead of reading `@Environment`
        // from their own hosting views.
        @Bindable var manager = manager
        let rows = rows
        VStack(spacing: 0) {
            scopeBar
            Divider()
            Table(of: LiveActivityRow.self, selection: $selection, sortOrder: $sortOrder) {
                TableColumn("Name", value: \.name, comparator: .localizedStandard) { row in
                    switch row {
                    case .section(let section):
                        IconSectionLabel(title: section.title, symbol: section.symbol, color: section.color)
                    case .item(let item):
                        LiveActivityRowLabel(item: item, isInSection: scope.section == nil)
                    }
                }
                // Takes the width the fixed columns leave, so there is nothing to drag.
                .disabledCustomizationBehavior(.resize)
                TableColumn("Last Used", value: \.recencyRank) { row in
                    if case .protectionOverride(let app) = row.item?.source {
                        LiveActivityLastUsed(app: app)
                    }
                }
                .width(130)
                TableColumn("Show", value: \.shownRank) { row in
                    if let item = row.item {
                        Toggle("Show \(item.name)", isOn: $manager[isItemShown: item.section, item.appID])
                            .labelsHidden()
                            .disabled(!manager.canChangeItems(in: item.section))
                    }
                }
                .width(80)
                .alignment(.center)
            } rows: {
                if scope.section == nil {
                    ForEach(LiveActivitySection.allCases) { section in
                        let sectionRows = rows.filter { $0.item?.section == section }
                        if !sectionRows.isEmpty {
                            DisclosureTableRow(
                                LiveActivityRow.section(section),
                                isExpanded: $expandedSections[contains: section]
                            ) {
                                ForEach(sectionRows) { TableRow($0) }
                            }
                        }
                    }
                } else {
                    ForEach(rows) { TableRow($0) }
                }
            }
            .alternatingRowBackgrounds()
            .contextMenu(forSelectionType: LiveActivityRow.ID.self) { ids in
                // Section rows can be selected too; only apps change.
                let items = rows.compactMap(\.item).filter { ids.contains($0.id) && manager.canChangeItems(in: $0.section) }
                Group {
                    Button("Show") { setShown(true, for: items) }
                    Button("Hide") { setShown(false, for: items) }
                }
                .disabled(items.isEmpty)
            }
        }
        .clipShape(.rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.separator) }
        .onChange(of: sortOrder, captureSortSnapshot)
    }

    /// The apps that pass scope and search, sorted; never section rows.
    private var rows: [LiveActivityRow] {
        manager.items
            .filter { (scope.section == nil || scope.section == $0.section) && $0.matches(searchText) }
            .map { item in
                var item = item
                item.shownRank = sortSnapshot[item.id] ?? manager[isItemShown: item.section, item.appID] ? 0 : 1
                return .item(item)
            }
            .sorted(using: sortOrder + Self.defaultSortOrder)
    }

    private var scopeBar: some View {
        HStack(spacing: 4) {
            // An inline picker in an accessory bar draws as recessed scope buttons.
            Picker("Show", selection: $scope) {
                ForEach(LiveActivitiesScope.allCases) { scope in
                    Text(scope.title)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .fixedSize()
            Spacer()
            SearchField(text: $searchText, prompt: String(localized: "Search"))
                .frame(minWidth: 100, maxWidth: 180)
        }
        .buttonStyle(.accessoryBar)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private func setShown(_ shown: Bool, for items: [LiveActivityItem]) {
        for (section, items) in Dictionary(grouping: items, by: \.section) {
            manager.setShown(shown, for: Set(items.map(\.appID)), in: section)
        }
    }

    private func captureSortSnapshot() {
        sortSnapshot = Dictionary(uniqueKeysWithValues: manager.items.map { item in
            (item.id, manager[isItemShown: item.section, item.appID])
        })
    }
}

#Preview {
    LiveActivitiesTable()
        .scenePadding()
        .frame(width: 720, height: 500)
        .previewEnvironment()
}
