//
//  IconSectionLabel.swift
//  BeverageDirector
//

import SwiftUI

/// A section row's squircle icon and bold title.
struct IconSectionLabel: View {
    let title: String
    let symbol: MenuBarSystemItems.Symbol
    let color: Color

    static let iconSize: CGFloat = 20
    /// Room between the disclosure chevron and the icon.
    static let leadingSpace: CGFloat = 4
    /// How far the outline indents a section's rows. SwiftUI's `Table` doesn't expose it; measured on macOS 27.2.
    static let outlineIndentation: CGFloat = 12
    /// An item row's leading inset inside a section, which lines its icon up with the section's title.
    static let childInset = leadingSpace + iconSize + IconRowLabel.spacing - outlineIndentation

    var body: some View {
        HStack(spacing: IconRowLabel.spacing) {
            SquircleIcon(symbol: symbol, color: color, size: Self.iconSize)
            Text(title)
                .fontWeight(.semibold)
                .lineLimit(1)
        }
        .padding(.leading, Self.leadingSpace)
    }
}
