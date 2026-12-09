//
//  SearchCommands.swift
//  BeverageDirector
//

import SwiftUI

/// Edit › Find… (⌘F), which puts the cursor in the Icons tab's search field. Only the Icons tab has one.
struct SearchCommands: Commands {
    let navigation: SettingsNavigation
    let focusSearchField: () -> Void

    var body: some Commands {
        CommandGroup(after: .textEditing) {
            Button("Find…", action: focusSearchField)
                .keyboardShortcut("f")
                .disabled(navigation.selectedTab != .icons)
        }
    }
}
