//
//  SettingsNavigation.swift
//  BeverageDirector
//

import Foundation
import Observation

/// The selected Settings tab, remembered across launches. The AppKit tab controller follows it, so code elsewhere
/// can switch tabs by setting it.
@Observable
final class SettingsNavigation {
    var selectedTab: SettingsTab {
        didSet { defaults.set(selectedTab.rawValue, forKey: SettingsTab.storageKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selectedTab = defaults.string(forKey: SettingsTab.storageKey).flatMap(SettingsTab.init) ?? .general
    }
}
