//
//  LiveActivityLastUsed.swift
//  BeverageDirector
//

import SwiftUI

/// When an app last used App Protection Override: "Now", or how long ago.
struct LiveActivityLastUsed: View {
    let app: ProtectionOverrideApp

    var body: some View {
        // Nothing else redraws the row when an app stops.
        TimelineView(.periodic(from: .now, by: 30)) { context in
            if app.isActive(at: context.date) {
                Text("Now")
            } else if let lastUsed = app.lastUsed {
                Text(lastUsed, format: .relative(presentation: .named))
                    .foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
    }
}
