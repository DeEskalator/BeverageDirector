//
//  HotKey.swift
//  BeverageDirector
//

import AppKit
import Carbon.HIToolbox

/// A key combination that works from any app, stored as the virtual key code Carbon needs plus a name to show.
nonisolated struct HotKey: Codable, Equatable {
    let keyCode: UInt32
    /// `NSEvent.ModifierFlags` raw value, limited to ⌃⌥⇧⌘.
    let modifierFlags: UInt
    /// The key's name as typed when it was recorded, e.g. "B" or "F5".
    let keyName: String

    /// Builds a hot key from a key press, or `nil` if it has no ⌃, ⌥ or ⌘, which every other app would also receive.
    init?(keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags, characters: String?) {
        let modifiers = modifierFlags.intersection([.control, .option, .shift, .command])
        guard !modifiers.isDisjoint(with: [.control, .option, .command]) else { return nil }
        self.keyCode = UInt32(keyCode)
        self.modifierFlags = modifiers.rawValue
        keyName = Self.name(forKeyCode: Int(keyCode)) ?? characters?.uppercased() ?? "#\(keyCode)"
    }

    var modifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifierFlags)
    }

    /// For display, e.g. "⌃⌥B", in the system's modifier order.
    var displayName: String {
        let symbols: [(NSEvent.ModifierFlags, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + keyName
    }

    /// Modifiers in the form `RegisterEventHotKey` expects.
    var carbonModifiers: UInt32 {
        var result = 0
        if modifiers.contains(.control) { result |= controlKey }
        if modifiers.contains(.option) { result |= optionKey }
        if modifiers.contains(.shift) { result |= shiftKey }
        if modifiers.contains(.command) { result |= cmdKey }
        return UInt32(result)
    }

    /// Names for keys whose characters don't print.
    private static func name(forKeyCode keyCode: Int) -> String? {
        switch keyCode {
        case kVK_Space: "Space"
        case kVK_Return: "↩"
        case kVK_Tab: "⇥"
        case kVK_Delete: "⌫"
        case kVK_ForwardDelete: "⌦"
        case kVK_LeftArrow: "←"
        case kVK_RightArrow: "→"
        case kVK_UpArrow: "↑"
        case kVK_DownArrow: "↓"
        case kVK_Home: "↖"
        case kVK_End: "↘"
        case kVK_PageUp: "⇞"
        case kVK_PageDown: "⇟"
        case kVK_F1: "F1"
        case kVK_F2: "F2"
        case kVK_F3: "F3"
        case kVK_F4: "F4"
        case kVK_F5: "F5"
        case kVK_F6: "F6"
        case kVK_F7: "F7"
        case kVK_F8: "F8"
        case kVK_F9: "F9"
        case kVK_F10: "F10"
        case kVK_F11: "F11"
        case kVK_F12: "F12"
        default: nil
        }
    }
}
