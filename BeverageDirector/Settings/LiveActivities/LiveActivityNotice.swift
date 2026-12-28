//
//  LiveActivityNotice.swift
//  BeverageDirector
//

import SwiftUI

/// Says so when macOS keeps showing the App Protection Override icon. Empty when all is well.
struct LiveActivityNotice: View {
    @Environment(LiveActivityManager.self) private var manager

    var body: some View {
        if manager.icon.isStuck {
            Label {
                Text("macOS keeps showing the App Protection Override icon. BeverageDirector will keep trying to hide it.")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, SettingsLayout.separatorSpacing)
        }
    }
}
