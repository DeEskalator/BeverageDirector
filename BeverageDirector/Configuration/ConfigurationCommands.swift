//
//  ConfigurationCommands.swift
//  BeverageDirector
//

import SwiftUI

/// File menu items. The menu bar only exists while the Settings window is open, so they're always available.
struct ConfigurationCommands: Commands {
    let transfer: ConfigurationTransfer

    var body: some Commands {
        // Not `replacing:`, which would drop the system's Close (⌘W) along with it.
        CommandGroup(after: .saveItem) {
            Button("Save Configuration to File…", action: transfer.export)
                .keyboardShortcut("s")
        }
        CommandGroup(replacing: .importExport) {
            Button("Import Configuration…", action: transfer.importConfiguration)
                .keyboardShortcut("o")
        }
    }
}
