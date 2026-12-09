//
//  SettingsDependencies+Preview.swift
//  BeverageDirector
//

extension SettingsDependencies {
    /// Models that start from the real System Settings but keep their state in the preview suite and never change
    /// the menu bar. Make a fresh set per preview; sharing one across previews crashes SwiftUI's `List`.
    static func preview() -> SettingsDependencies {
        let profiles = MenuBarProfiles(defaults: .previews, appliesChanges: false)
        return SettingsDependencies(
            profiles: profiles,
            shortcut: ToggleShortcut(defaults: .previews) {},
            navigation: SettingsNavigation(defaults: .previews),
            transfer: ConfigurationTransfer(profiles: profiles),
            updater: PreviewUpdater()
        )
    }
}
