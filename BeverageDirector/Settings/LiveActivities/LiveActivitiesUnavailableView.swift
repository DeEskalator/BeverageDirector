//
//  LiveActivitiesUnavailableView.swift
//  BeverageDirector
//

import SwiftUI

/// Shown in place of the Live Activities tab while a permission it needs is missing, like
/// `MenuBarSettingsUnavailableView` in the Icons tab.
struct LiveActivitiesUnavailableView: View {
    enum MissingAccess {
        /// Control Center's folder, with the lists of Mac and iPhone apps and the switch for the menu bar icon.
        case menuBarSettings
        /// The file with the hidden Live Activities of apps that use App Protection Override.
        case liveActivitySettings
    }

    let missingAccess: MissingAccess
    /// Checks the access again.
    let tryAgain: () -> Void

    @Environment(LiveActivityManager.self) private var manager
    @State private var isGrantingMenuBarSettings = false

    var body: some View {
        ContentUnavailableView {
            switch missingAccess {
            case .menuBarSettings: Label("Can’t Read Menu Bar Settings", systemImage: "lock")
            case .liveActivitySettings: Label("Can’t Change Live Activity Settings", systemImage: "lock")
            }
        } description: {
            switch missingAccess {
            case .menuBarSettings:
                Text("BeverageDirector needs access to Control Center’s folder to see and change which apps may show Live Activities. Click Grant Access, then confirm the folder that opens.")
            case .liveActivitySettings:
                Text("BeverageDirector needs access to a macOS settings file to hide the Live Activities of apps that use App Protection Override. Click Grant Access, then confirm the file that’s selected.")
            }
        } actions: {
            Button("Grant Access…", action: grantAccess)
                .keyboardShortcut(.defaultAction)
            Button("Try Again", action: tryAgain)
        }
        .menuBarAccessImporter(isPresented: $isGrantingMenuBarSettings)
    }

    private func grantAccess() {
        switch missingAccess {
        case .menuBarSettings: isGrantingMenuBarSettings = true
        case .liveActivitySettings: Task { await manager.requestAccess() }
        }
    }
}
