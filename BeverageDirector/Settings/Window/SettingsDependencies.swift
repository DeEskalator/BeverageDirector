//
//  SettingsDependencies.swift
//  BeverageDirector
//

/// Everything the Settings panes read: models through the environment, and the updater for the Updates tab.
struct SettingsDependencies {
    let profiles: MenuBarProfiles
    let liveActivities: LiveActivityManager
    let shortcut: ToggleShortcut
    let navigation: SettingsNavigation
    let transfer: ConfigurationTransfer
    let updater: any UpdateChecking
}
