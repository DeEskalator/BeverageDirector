//
//  SystemItemIcon.swift
//  BeverageDirector
//

import AppKit
import os
import SwiftUI

/// The glyph System Settings › Menu Bar shows for a system item.
///
/// ⚠️ Private: Bluetooth, AirDrop and Now Playing only exist in Apple's private symbol set, which
/// `+[NSImage imageWithPrivateSystemSymbolName:accessibilityDescription:]` loads, and App Protection Override's only
/// in the app that shows it. When that fails, the item's public stand-in is shown instead.
struct SystemItemIcon: View {
    let symbol: MenuBarSystemItems.Symbol
    /// The size and weight of symbols that aren't public, which don't follow `.font`. By default they match the size
    /// `Image(systemName:)` gets from a table row's text.
    var configuration: NSImage.SymbolConfiguration?

    var body: some View {
        if let image = Self.image(for: symbol)?.withSymbolConfiguration(configuration ?? defaultConfiguration) {
            Image(nsImage: Self.centered(image))
        } else {
            Image(systemName: symbol.fallback ?? symbol.name)
        }
    }

    private var defaultConfiguration: NSImage.SymbolConfiguration {
        // App Protection Override's symbol is drawn larger than the system's at the same scale.
        NSImage.SymbolConfiguration(textStyle: .body, scale: symbol.bundleIdentifier == nil ? .large : .medium)
    }

    /// Symbols align like text, which leaves tall ones above the middle. Aligns the whole image instead.
    private static func centered(_ image: NSImage) -> NSImage {
        image.alignmentRect = CGRect(origin: .zero, size: image.size)
        return image
    }

    /// Loaded once per symbol; `nil` for public ones and those that can't be loaded.
    private static var images: [MenuBarSystemItems.Symbol: NSImage?] = [:]

    private static func image(for symbol: MenuBarSystemItems.Symbol) -> NSImage? {
        guard symbol.fallback != nil else { return nil }
        if let image = images[symbol] { return image }
        let image = if let bundleIdentifier = symbol.bundleIdentifier {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
                .flatMap(Bundle.init(url:))?.image(forResource: symbol.name)
        } else {
            privateSymbol(named: symbol.name)
        }
        if image == nil {
            Logger.settings.error("Symbol \(symbol.name, privacy: .public) not found, using \(symbol.fallback ?? "", privacy: .public)")
        }
        images[symbol] = .some(image)
        return image
    }

    private static let privateSymbolSelector = NSSelectorFromString("imageWithPrivateSystemSymbolName:accessibilityDescription:")

    private static func privateSymbol(named name: String) -> NSImage? {
        guard NSImage.responds(to: privateSymbolSelector) else { return nil }
        return NSImage.perform(privateSymbolSelector, with: name, with: nil)?.takeUnretainedValue() as? NSImage
    }
}

#Preview {
    HStack(spacing: 16) {
        ForEach(MenuBarSystemItems.all + [MenuBarSystemItems.protectionOverrideIcon]) { item in
            SystemItemIcon(symbol: item.symbol)
        }
    }
    .foregroundStyle(.secondary)
    .scenePadding()
}
