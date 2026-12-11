//
//  MenuBarSettingsUnavailableView.swift
//  BeverageDirector
//

import SwiftUI

/// Shown instead of the table when the list of apps that may show icons in the menu bar can't be read,
/// usually because access to Control Center's folder hasn't been granted yet.
struct MenuBarSettingsUnavailableView: View {
    /// Reads the list again.
    let tryAgain: () -> Void

    @State private var isGrantingAccess = false

    var body: some View {
        ContentUnavailableView {
            Label("Can’t Read Menu Bar Settings", systemImage: "lock")
        } description: {
            Text("BeverageDirector needs access to Control Center’s folder to see and change which apps may show icons in the menu bar. Click Grant Access, then confirm the folder that opens.")
        } actions: {
            Button("Grant Access…") { isGrantingAccess = true }
                .keyboardShortcut(.defaultAction)
            Button("Try Again", action: tryAgain)
        }
        .menuBarAccessImporter(isPresented: $isGrantingAccess)
    }
}

#Preview {
    MenuBarSettingsUnavailableView {}
        .frame(width: 640, height: 480)
        .previewEnvironment()
}
