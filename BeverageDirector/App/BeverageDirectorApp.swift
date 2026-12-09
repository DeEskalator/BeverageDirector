//
//  BeverageDirectorApp.swift
//  BeverageDirector
//
//  Created by Jakob  on 17.11.2026.
//

import SwiftUI

@main
struct BeverageDirectorApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        // The Settings window is AppKit (`SettingsWindowController`) for its classic tab transition. An App needs a
        // scene, so this empty one only contributes menu commands; its Settings… item opens the AppKit window.
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings…", action: appDelegate.showSettings)
                    .keyboardShortcut(",")
            }
            ConfigurationCommands(transfer: appDelegate.configurationTransfer)
            SearchCommands(navigation: appDelegate.settingsNavigation, focusSearchField: appDelegate.focusSettingsSearchField)
        }
    }
}
