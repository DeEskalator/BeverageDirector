//
//  LiveActivityRowLabel.swift
//  BeverageDirector
//

import SwiftUI

/// An app's icon and name. Its identifier shows as a tooltip.
struct LiveActivityRowLabel: View {
    let item: LiveActivityItem
    var isInSection = false

    var body: some View {
        HStack(spacing: IconRowLabel.spacing) {
            if item.appID == MacLiveActivities.nowPlayingID {
                SquircleIcon(symbol: .nowPlaying, color: .white, symbolColor: .pink, size: IconRowLabel.iconSize - 2)
                    // Sets the white tile apart from a white row.
                    .shadow(color: .black.opacity(0.3), radius: 0.5, y: 0.5)
                    // App icons have a margin of their own.
                    .frame(width: IconRowLabel.iconSize, height: IconRowLabel.iconSize)
            } else {
                Image(nsImage: item.icon)
                    .resizable()
                    .frame(width: IconRowLabel.iconSize, height: IconRowLabel.iconSize)
                    .accessibilityHidden(true)
            }
            Text(item.name)
                .lineLimit(1)
        }
        .padding(.leading, isInSection ? IconSectionLabel.childInset : 0)
        .help(item.appID)
    }
}
