//
//  MenuBarSettingsUnavailableView.swift
//  BeverageDirector
//

import SwiftUI

/// Shown instead of the table when the list of apps that may show icons in the menu bar can't be read.
struct MenuBarSettingsUnavailableView: View {
    /// Reads the list again.
    let tryAgain: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Can’t Read Menu Bar Settings", systemImage: "exclamationmark.triangle")
        } description: {
            Text("BeverageDirector couldn’t read which apps may show icons in the menu bar from System Settings.")
        } actions: {
            Button("Try Again", action: tryAgain)
        }
    }
}

#Preview {
    MenuBarSettingsUnavailableView {}
        .frame(width: 640, height: 480)
}
