//
//  LiveActivityManager+Preview.swift
//  BeverageDirector
//

import Foundation

extension LiveActivityManager {
    /// Sample apps that use App Protection Override. Never changes the menu bar or macOS's settings.
    static func preview(hasAccess: Bool = true) -> LiveActivityManager {
        LiveActivityManager(defaults: .previews, appliesChanges: false, hasAccess: hasAccess, apps: [
            ProtectionOverrideApp(id: "com.apple.Automator", name: "Automator", lastUsed: .now),
            ProtectionOverrideApp(id: "com.apple.ScriptEditor2", name: "Script Editor", lastUsed: .now.addingTimeInterval(-3 * 60 * 60)),
            ProtectionOverrideApp(id: "com.apple.Terminal", name: "Terminal"),
        ])
    }
}
