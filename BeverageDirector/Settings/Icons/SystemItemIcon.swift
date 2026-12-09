//
//  SystemItemIcon.swift
//  BeverageDirector
//

import AppKit
import SwiftUI

/// The glyph System Settings › Menu Bar shows for a system item.
///
/// ⚠️ Private: Bluetooth, AirDrop and Now Playing only exist in Apple's private symbol set, which
/// `+[NSImage imageWithPrivateSystemSymbolName:accessibilityDescription:]` loads. When that fails, the item's public
/// stand-in is shown instead.
struct SystemItemIcon: View {
    let symbol: MenuBarSystemItems.Symbol

    var body: some View {
        if symbol.fallback != nil, let image = Self.privateSymbol(named: symbol.name) {
            Image(nsImage: image)
        } else {
            Image(systemName: symbol.fallback ?? symbol.name)
        }
    }

    private static let privateSymbolSelector = NSSelectorFromString("imageWithPrivateSystemSymbolName:accessibilityDescription:")

    private static func privateSymbol(named name: String) -> NSImage? {
        guard NSImage.responds(to: privateSymbolSelector),
              let image = NSImage.perform(privateSymbolSelector, with: name, with: nil)?.takeUnretainedValue() as? NSImage else {
            return nil
        }
        // Match the size `Image(systemName:)` gets from the row's text.
        return image.withSymbolConfiguration(NSImage.SymbolConfiguration(textStyle: .body, scale: .large))
    }
}

#Preview {
    HStack(spacing: 16) {
        ForEach(MenuBarSystemItems.all) { item in
            SystemItemIcon(symbol: item.symbol)
        }
    }
    .foregroundStyle(.secondary)
    .scenePadding()
}
