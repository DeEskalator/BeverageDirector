//
//  IconsTable.swift
//  BeverageDirector
//

import SwiftUI

/// Every system item and app in one table, with a checkbox column per state. Scope buttons and a search field narrow
/// the rows; All and Always Hidden group them under System Items and Apps disclosure rows. The bar below counts
/// the items and offers Show All and Hide All. Sorted by name unless a state's header is clicked.
struct IconsTable: View {
    let apps: [MenuBarAllowList.App]

    @Environment(MenuBarProfiles.self) private var profiles
    @Environment(LiveActivityManager.self) private var liveActivities
    @AppStorage(IconsScope.storageKey) private var scope = IconsScope.all
    @State private var searchText = ""
    @State private var selection = Set<IconTableRow.ID>()
    @State private var sortOrder = Self.defaultSortOrder
    @State private var expandedSections = Set(IconSection.allCases)
    /// Each item's visibility when the sort order last changed; see `IconRow.rows`.
    @State private var sortSnapshot: [String: IconRow.Visibility] = [:]
    /// Items that matched `scope` when it was chosen. They stay listed, dimmed, after an edit makes them stop matching.
    @State private var scopeMatches: Set<String> = []

    /// Alphabetical. Also breaks ties when sorting by a state.
    private static let defaultSortOrder = [KeyPathComparator(\IconTableRow.name, comparator: .localizedStandard)]

    var body: some View {
        // A local, so table cells and the context menu capture the object instead of reading `@Environment`
        // from their own hosting views.
        @Bindable var profiles = profiles
        let rows = rows
        VStack(spacing: 0) {
            scopeBar
            Divider()
            Table(of: IconTableRow.self, selection: $selection, sortOrder: $sortOrder) {
                TableColumn("Name", value: \.name, comparator: .localizedStandard) { row in
                    switch row {
                    case .section(let section, _):
                        IconSectionLabel(title: section.title, symbol: section.symbol, color: section.color)
                    case .item(let item):
                        IconRowLabel(row: item, isInSection: scope.isSectioned)
                            .opacity(scope.includes(item.id, in: profiles) ? 1 : 0.4)
                    }
                }
                // Takes the width the fixed columns leave, so there is nothing to drag.
                .disabledCustomizationBehavior(.resize)
                TableColumn("Collapsed", value: \.collapsedRank) { row in
                    if let item = row.item {
                        Toggle("Show \(item.name) When Collapsed", isOn: $profiles[isVisible: item.id, in: .collapsed])
                            .labelsHidden()
                    }
                }
                .width(80)
                .alignment(.center)
                TableColumn("Expanded", value: \.expandedRank) { row in
                    if let item = row.item {
                        Toggle("Show \(item.name) When Expanded", isOn: $profiles[isVisible: item.id, in: .expanded])
                            .labelsHidden()
                    }
                }
                .width(80)
                .alignment(.center)
                TableColumn("Show") { row in
                    if case .section(_, let count) = row {
                        Text("\(count)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    } else if let item = row.item, item.hasShowOptions {
                        Picker("When to Show \(item.name)", selection: $profiles[alwaysShownInBothStates: item.id]) {
                            Text("When Active").tag(false)
                            Text("Even When Inactive").tag(true)
                        }
                        .labelsHidden()
                        .controlSize(.small)
//                        .frame(maxWidth: .infinity)
                        .fixedSize()
                    }
                }
//                .width(min: 80, ideal: 80)
                .width(190)
            } rows: {
                if scope.isSectioned {
                    ForEach(IconSection.allCases) { section in
                        let sectionRows = rows.filter { $0.item.map(IconSection.init) == section }
                        if !sectionRows.isEmpty {
                            DisclosureTableRow(
                                IconTableRow.section(section, count: sectionRows.count),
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
            .contextMenu(forSelectionType: IconTableRow.ID.self) { ids in
                // Section rows can be selected too; only items change.
                let ids = ids.filter { !$0.hasPrefix(IconTableRow.sectionIDPrefix) }
                Button("Show in Both States") {
                    profiles.setVisible(true, for: ids, in: .collapsed)
                    profiles.setVisible(true, for: ids, in: .expanded)
                }
                Button("Show Only When Expanded") {
                    profiles.setVisible(false, for: ids, in: .collapsed)
                    profiles.setVisible(true, for: ids, in: .expanded)
                }
                Button("Always Hide") {
                    profiles.setVisible(false, for: ids, in: .collapsed)
                    profiles.setVisible(false, for: ids, in: .expanded)
                }
            }
            Divider()
            IconsStatusBar(ids: rows.map(\.id), profiles: profiles)
        }
        .clipShape(.rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.separator) }
        .onAppear {
            captureSortSnapshot()
            captureScopeMatches()
        }
        .onChange(of: sortOrder, captureSortSnapshot)
        .onChange(of: scope, captureScopeMatches)
    }

    /// The App Protection Override icon only exists while the Live Activities tab is set to show it.
    private var systemItems: [MenuBarSystemItems.Item] {
        MenuBarSystemItems.all + (LiveActivityManager.isSupported && liveActivities.indicator == .menuBarIcon ? [MenuBarSystemItems.protectionOverrideIcon] : [])
    }

    /// The items that pass scope and search, sorted; never section rows.
    private var rows: [IconTableRow] {
        IconRow.rows(systemItems: systemItems, apps: apps, profiles: profiles, snapshot: sortSnapshot)
            .filter { (scopeMatches.contains($0.id) || scope.includes($0.id, in: profiles)) && $0.matches(searchText) }
            .map(IconTableRow.item)
            .sorted(using: sortOrder + Self.defaultSortOrder)
    }

    private var scopeBar: some View {
        HStack(spacing: 4) {
            // An inline picker in an accessory bar draws as recessed scope buttons.
            Picker("Show", selection: $scope) {
                ForEach(IconsScope.allCases) { scope in
                    Text(scope.title)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Spacer()
            SearchField(text: $searchText, prompt: String(localized: "Search"))
                .frame(width: 180)
        }
        .buttonStyle(.accessoryBar)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.bar)
    }

    private func captureSortSnapshot() {
        let ids = systemItems.map(\.id) + apps.map(\.id)
        sortSnapshot = Dictionary(uniqueKeysWithValues: ids.map { id in
            (id, IconRow.Visibility(collapsed: profiles.isVisible(id, in: .collapsed), expanded: profiles.isVisible(id, in: .expanded)))
        })
    }

    private func captureScopeMatches() {
        let ids = systemItems.map(\.id) + apps.map(\.id)
        scopeMatches = Set(ids.filter { scope.includes($0, in: profiles) })
    }
}

#Preview {
    IconsTable(apps: MenuBarAllowList.installedApps() ?? [])
        .scenePadding()
        .frame(width: 720, height: 640)
        .previewEnvironment()
}
