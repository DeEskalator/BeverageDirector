//
//  TextInputMenu.swift
//  BeverageDirector
//

import Foundation

/// The input menu, drawn by TextInputMenuAgent.
enum TextInputMenu {
    private static let menu = "com.apple.TextInputMenu" as CFString
    private static let visibleKey = "visible" as CFString
    private static let agent = "com.apple.TextInputMenuAgent" as CFString
    /// AppKit's per-item flag, false once the item was removed from the menu bar.
    private static let statusItemKey = "NSStatusItem VisibleCC Item-0" as CFString

    static var isVisible: Bool {
        CFPreferencesAppSynchronize(menu)
        CFPreferencesAppSynchronize(agent)
        let enabled = CFPreferencesCopyAppValue(visibleKey, menu) as? Bool ?? false
        let statusItemVisible = CFPreferencesCopyAppValue(statusItemKey, agent) as? Bool ?? true
        return enabled && statusItemVisible
    }

    /// Returns a short result for the log.
    static func setVisible(_ visible: Bool) -> String {
        var result = ""
        if visible, CFPreferencesCopyAppValue(statusItemKey, agent) as? Bool == false {
            CFPreferencesSetAppValue(statusItemKey, true as CFBoolean, agent)
            result += "status item restored, synchronize: \(CFPreferencesAppSynchronize(agent)) "
            MenuBarAllowList.postValuesChanged(in: agent as String)
        }
        CFPreferencesSetAppValue(visibleKey, visible as CFBoolean, menu)
        result += "visible \(visible), synchronize: \(CFPreferencesAppSynchronize(menu))"
        MenuBarAllowList.postValuesChanged(in: menu as String)
        return result
    }
}
