//
//  SettingsDependencies+Preview.swift
//  BeverageDirector
//

extension SettingsDependencies {
    /// Models that start from the real System Settings but keep their state in the preview suite and never change
    /// the menu bar. Make a fresh set per preview; sharing one across previews crashes SwiftUI's `List`.
    static func preview(hasLiveActivityAccess: Bool = true) -> SettingsDependencies {
        let profiles = MenuBarProfiles(defaults: .previews, appliesChanges: false)
        let liveActivities = LiveActivityManager.preview(hasAccess: hasLiveActivityAccess)
        return SettingsDependencies(
            profiles: profiles,
            liveActivities: liveActivities,
            shortcut: ToggleShortcut(defaults: .previews) {},
            navigation: SettingsNavigation(defaults: .previews),
            transfer: ConfigurationTransfer(profiles: profiles, liveActivities: liveActivities),
            updater: PreviewUpdater()
        )
    }
}
