//
//  SquircleIcon.swift
//  BeverageDirector
//

import AppKit
import SwiftUI

/// A white SF Symbol on a colored, continuously rounded square, like the icons in System Settings' sidebar.
struct SquircleIcon: View {
    let symbol: MenuBarSystemItems.Symbol
    let color: Color
    var symbolColor = Color.white
    var size: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay {
                SystemItemIcon(symbol: symbol, configuration: NSImage.SymbolConfiguration(pointSize: size * 0.55, weight: .semibold))
                    .font(.system(size: size * 0.55, weight: .semibold))
                    .foregroundStyle(symbolColor)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        SquircleIcon(symbol: "switch.2", color: .gray)
        SquircleIcon(symbol: "macwindow", color: .blue)
        SquircleIcon(symbol: "switch.2", color: .gray, size: 40)
        SquircleIcon(symbol: "macwindow", color: .blue, size: 40)
    }
    .scenePadding()
}
