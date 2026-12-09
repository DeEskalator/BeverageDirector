//
//  StartState.swift
//  BeverageDirector
//

/// Which state BeverageDirector switches to when it launches.
enum StartState: String, CaseIterable, Identifiable {
    case lastUsed, collapsed, expanded

    var id: Self { self }

    var title: String {
        switch self {
        case .lastUsed: "Last Used"
        case .collapsed: MenuBarProfiles.Mode.collapsed.title
        case .expanded: MenuBarProfiles.Mode.expanded.title
        }
    }

    /// The state to launch in, or `nil` to keep the one in use when BeverageDirector quit.
    var mode: MenuBarProfiles.Mode? {
        switch self {
        case .lastUsed: nil
        case .collapsed: .collapsed
        case .expanded: .expanded
        }
    }
}
