//
//  IconsScope.swift
//  BeverageDirector
//

/// The scope buttons above the Icons table.
enum IconsScope: String, CaseIterable, Identifiable {
    case all, systemItems, apps, alwaysHidden

    /// `UserDefaults` key for the last selected scope.
    static let storageKey = "iconsScope"

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .systemItems: "System Items"
        case .apps: "Apps"
        case .alwaysHidden: "Always Hidden"
        }
    }

    /// Lists system items and apps under their own disclosure rows. The other scopes hold only one kind.
    var isSectioned: Bool {
        self == .all || self == .alwaysHidden
    }

    func includes(_ id: String, in profiles: MenuBarProfiles) -> Bool {
        switch self {
        case .all: true
        case .systemItems: MenuBarSystemItems.isSystemItem(id)
        case .apps: !MenuBarSystemItems.isSystemItem(id)
        case .alwaysHidden: !profiles.isVisible(id, in: .collapsed) && !profiles.isVisible(id, in: .expanded)
        }
    }
}
