//
//  IconRowLabel.swift
//  BeverageDirector
//

import AppKit
import SwiftUI

/// A row's icon and name: the system item's glyph or the app's icon. The identifier shows as a tooltip.
struct IconRowLabel: View {
    let row: IconRow
    var isInSection = false

    /// Between an icon and its text, in item and section rows alike.
    static let spacing: CGFloat = 6
    static let iconSize: CGFloat = 18

    var body: some View {
        HStack(spacing: Self.spacing) {
            icon
                .frame(width: Self.iconSize, height: Self.iconSize)
            Text(row.name)
                .lineLimit(1)
        }
        .padding(.leading, isInSection ? IconSectionLabel.childInset : 0)
        .help(row.id)
    }

    @ViewBuilder
    private var icon: some View {
        switch row.source {
        case .systemItem(let item):
            SystemItemIcon(symbol: item.symbol)
                .foregroundStyle(.secondary)
        case .app(let app):
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                .resizable()
        }
    }
}
