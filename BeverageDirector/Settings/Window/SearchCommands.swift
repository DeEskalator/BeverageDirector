//
//  SearchCommands.swift
//  BeverageDirector
//

import SwiftUI

/// Edit › Find… (⌘F), which puts the cursor in the selected tab's search field, if it has one.
struct SearchCommands: Commands {
    let navigation: SettingsNavigation
    let focusSearchField: () -> Void

    var body: some Commands {
        CommandGroup(after: .textEditing) {
            Button("Find…", action: focusSearchField)
                .keyboardShortcut("f")
                .disabled(!navigation.selectedTab.hasSearchField)
        }
    }
}
