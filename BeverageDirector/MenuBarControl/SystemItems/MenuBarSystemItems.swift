//
//  MenuBarSystemItems.swift
//  BeverageDirector
//

import Foundation
import os

/// Reads and writes the System Settings › Menu Bar checkboxes for the system's own items (Wi-Fi, Siri, Time Machine, …).
///
/// ⚠️ Private, reverse engineered on macOS 27.0.1 (2026-12-07). Every item has an integer in the current-host (ByHost)
/// `com.apple.controlcenter` domain, keyed by module name; a missing key means the built-in default. Bit 8 hides the
/// item, bit 16 remembers "Always Show" over "Show When Active", bit 2 marks a plain checkbox as on. System Settings
/// writes e.g. Siri 2 ↔ 8, Screen Mirroring 0 ↔ 16, Sound 24. How the menu bar learns about a change depends on the item:
/// - Control Center modules: ControlCenter observes the integer and adds or removes the item right away
///   (`Adding elements for modules [...]`). It ignores a deleted key, so we always write explicit values.
/// - Siri: SystemUIServer's Siri.bundle owns the item. `SRFUserDefaultsController.setStatusMenuVisible:` (SiriFoundation)
///   stores `com.apple.Siri StatusMenuVisible` and notifies it; writing the preference alone does nothing.
/// - Time Machine and VPN: classic `.menu` extras that SystemUIServer loads. `CoreMenuExtraAddMenuExtra` /
///   `CoreMenuExtraRemoveMenuExtra` (HIServices) load and unload them, as System Settings does.
/// - Text Input: `com.apple.TextInputMenu visible`, which TextInputMenuAgent picks up once the change is broadcast.
///   System Settings writes no integer for it. If the agent's own status item was ever removed from the menu bar,
///   AppKit's `NSStatusItem VisibleCC Item-0` in `com.apple.TextInputMenuAgent` is false and the menu never shows,
///   so showing it clears that flag too.
/// The integer is written for the other items so System Settings keeps showing the right checkbox.
/// Not covered: Weather, a login item inside Weather.app (`com.apple.weather.menu`) that System Settings enables
/// through Background Task Management.
enum MenuBarSystemItems {
    struct Item: Identifiable, Hashable {
        /// `system.<module>`, kept apart from bundle identifiers in the shared hidden sets.
        let id: String
        let name: String
        /// The glyph System Settings › Menu Bar shows for the item.
        let symbol: Symbol
        /// The ByHost preference key.
        fileprivate let module: String
        fileprivate let kind: Kind

        /// Has the "Show When Active / Always Show" menu in System Settings.
        var hasShowOptions: Bool {
            if case .controlCenterModule(hasShowOptions: true, _) = kind { true } else { false }
        }
    }

    fileprivate enum Kind: Hashable {
        /// `hasShowOptions`: has a "Show When Active / Always Show" menu, so bit 16 belongs to the user and bit 2 isn't used.
        case controlCenterModule(hasShowOptions: Bool, shownByDefault: Bool)
        case siri
        case menuExtra(bundleIdentifier: String, path: String)
        case textInputMenu
        case protectionOverrideIcon
    }

    /// An SF Symbol name. Some glyphs System Settings uses (Bluetooth, AirDrop, Now Playing) exist only in Apple's
    /// private symbol set, or only inside the app that shows the item; those carry a public stand-in for when the
    /// original can't be loaded.
    nonisolated struct Symbol: Hashable, ExpressibleByStringLiteral {
        let name: String
        /// Set for symbols that aren't public.
        let fallback: String?
        /// The app whose resources hold the symbol, if it's not one of the system's.
        let bundleIdentifier: String?

        init(stringLiteral name: String) {
            self.init(name: name, fallback: nil)
        }

        static func `private`(_ name: String, fallback: String) -> Symbol {
            Symbol(name: name, fallback: fallback)
        }

        static func inApp(_ bundleIdentifier: String, _ name: String, fallback: String) -> Symbol {
            Symbol(name: name, fallback: fallback, bundleIdentifier: bundleIdentifier)
        }

        static let nowPlaying = `private`("apple.nowplaying", fallback: "waveform")

        /// The layer stack with a pointer that macOS shows for App Protection Override.
        static let protectionOverride = inApp("com.apple.accessibility.AXVisualSupportAgent", "autonomous-control", fallback: "square.stack.3d.up.fill")

        private init(name: String, fallback: String?, bundleIdentifier: String? = nil) {
            self.name = name
            self.fallback = fallback
            self.bundleIdentifier = bundleIdentifier
        }
    }

    nonisolated static let idPrefix = "system."

    /// In System Settings order.
    static let all: [Item] = [
        item("Siri", "Siri", "siri", .siri),
        module("WiFi", "Wi‑Fi", "wifi", shownByDefault: true),
        module("Bluetooth", "Bluetooth", .private("bluetooth", fallback: "dot.radiowaves.left.and.right")),
        module("Battery", "Battery", "battery.100percent", shownByDefault: true),
        module("AirDrop", "AirDrop", .private("airdrop", fallback: "dot.radiowaves.up.forward")),
        module("FocusModes", "Focus", "moon.fill", hasShowOptions: true, shownByDefault: true),
        module("ScreenMirroring", "Screen Mirroring", "rectangle.on.rectangle", hasShowOptions: true, shownByDefault: true),
        module("Display", "Display", "sun.max.fill", hasShowOptions: true, shownByDefault: true),
        module("Sound", "Sound", "speaker.wave.3.fill", hasShowOptions: true, shownByDefault: true),
        module("NowPlaying", "Now Playing", .nowPlaying, hasShowOptions: true, shownByDefault: true),
        module("UserSwitcher", "Fast User Switching", "person.crop.circle"),
        item("TextInput", "Text Input", "keyboard", .textInputMenu),
        item("TimeMachine", "Time Machine", "clock.arrow.trianglehead.counterclockwise.rotate.90", .menuExtra(bundleIdentifier: "com.apple.menuextra.TimeMachine", path: "/System/Library/CoreServices/Menu Extras/TimeMachine.menu")),
        module("KeyboardBrightness", "Keyboard Brightness", "light.min"),
        item("VPN", "VPN", "network", .menuExtra(bundleIdentifier: "com.apple.menuextra.vpn", path: "/System/Library/CoreServices/Menu Extras/VPN.menu")),
        module("Timer", "Timer", "timer", hasShowOptions: true, shownByDefault: true),
    ]

    /// The icon macOS shows in place of a hidden App Protection Override Live Activity. Not in `all`, because it only
    /// exists while the user chose it in the Live Activities tab, and `LiveActivityManager` shows and hides it.
    static let protectionOverrideIcon = item("ProtectionOverride", "App Protection Override", .protectionOverride, .protectionOverrideIcon)

    private static func module(_ module: String, _ name: String, _ symbol: Symbol, hasShowOptions: Bool = false, shownByDefault: Bool = false) -> Item {
        item(module, name, symbol, .controlCenterModule(hasShowOptions: hasShowOptions, shownByDefault: shownByDefault))
    }

    private static func item(_ module: String, _ name: String, _ symbol: Symbol, _ kind: Kind) -> Item {
        Item(id: idPrefix + module, name: name, symbol: symbol, module: module, kind: kind)
    }

    nonisolated static func isSystemItem(_ id: String) -> Bool {
        id.hasPrefix(idPrefix)
    }

    /// Identifiers of the items currently switched off.
    static func hiddenIdentifiers() -> Set<String> {
        Set(all.filter { !isShown($0) }.map(\.id))
    }

    /// Identifiers of the items currently set to "Always Show" rather than "Show When Active".
    static func alwaysShownIdentifiers() -> Set<String> {
        Set(all.filter { $0.hasShowOptions && (value(of: $0) ?? 0) & 16 != 0 }.map(\.id))
    }

    /// Shows or hides every item, and sets "Always Show" or "Show When Active" for items with that choice.
    /// Touches only the ones that actually change.
    static func setShown(_ shouldShow: (String) -> Bool, alwaysShow: (String) -> Bool) {
        var changes: [String] = []
        for item in all {
            let show = shouldShow(item.id)
            let visibilityChanges = isShown(item) != show
            let current = value(of: item)
            let new = show
                ? shownValue(for: item, from: current, alwaysShow: alwaysShow(item.id))
                : hiddenValue(for: item, from: current, alwaysShow: alwaysShow(item.id))
            let optionChanges = item.hasShowOptions && new != current
            guard visibilityChanges || optionChanges else { continue }
            var change = "\(show ? "+" : "-")\(item.module)"
            if item.kind != .textInputMenu {
                CFPreferencesSetValue(item.module as CFString, new as CFNumber, domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
                change += " (\(current.map(String.init) ?? "unset") → \(new))"
            }
            guard visibilityChanges else {
                changes.append(change)
                continue
            }
            switch item.kind {
            case .controlCenterModule, .protectionOverrideIcon:
                break
            case .textInputMenu:
                change += " \(TextInputMenu.setVisible(show))"
            case .siri:
                change += " Siri: \(SiriStatusMenu.setVisible(show))"
            case .menuExtra(let bundleIdentifier, let path):
                change += " menu extra: \(show ? CoreMenuExtra.add(path: path) : CoreMenuExtra.remove(bundleIdentifier: bundleIdentifier))"
            }
            changes.append(change)
        }
        guard !changes.isEmpty else {
            Logger.systemItems.debug("Nothing to change")
            return
        }
        let synchronized = CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost)
        Logger.systemItems.notice("Wrote \(changes.count) change(s), synchronize: \(synchronized): \(changes.joined(separator: " "), privacy: .public)")
        // Same safety net as for the app switches, in case ControlCenter lost its cfprefsd observation.
        MenuBarAllowList.postValuesChanged(in: domain as String)
    }

    // MARK: - State

    private static func isShown(_ item: Item) -> Bool {
        switch item.kind {
        case .controlCenterModule(_, let shownByDefault):
            guard let value = value(of: item) else { return shownByDefault }
            return value & 8 == 0
        case .siri:
            // The integer can be stale if Siri's own settings changed it, so ask the owner.
            return SiriStatusMenu.isVisible ?? (value(of: item).map { $0 & 8 == 0 } ?? false)
        case .menuExtra(let bundleIdentifier, _):
            return CoreMenuExtra.isLoaded(bundleIdentifier: bundleIdentifier)
        case .textInputMenu:
            return TextInputMenu.isVisible
        case .protectionOverrideIcon:
            return MenuBarAllowList.isProtectionOverrideIconAllowed ?? false
        }
    }

    private static let domain = "com.apple.controlcenter" as CFString

    private static func value(of item: Item) -> Int? {
        CFPreferencesCopyValue(item.module as CFString, domain, kCFPreferencesCurrentUser, kCFPreferencesCurrentHost) as? Int
    }

    /// Clears "hidden". For items with the menu, also sets bit 16 for "Always Show".
    private static func shownValue(for item: Item, from value: Int?, alwaysShow: Bool) -> Int {
        if item.hasShowOptions {
            return withAlwaysShow(alwaysShow, in: (value ?? 0) & ~8)
        }
        // Plain checkboxes: System Settings writes 2, Wi-Fi ships as 18; both show.
        return ((value ?? 0) & ~8) | 2
    }

    /// Sets "hidden". Items with the menu keep the choice, which System Settings shows greyed out.
    private static func hiddenValue(for item: Item, from value: Int?, alwaysShow: Bool) -> Int {
        let hidden = ((value ?? 0) & ~2) | 8
        return item.hasShowOptions ? withAlwaysShow(alwaysShow, in: hidden) : hidden
    }

    private static func withAlwaysShow(_ alwaysShow: Bool, in value: Int) -> Int {
        alwaysShow ? value | 16 : value & ~16
    }
}
