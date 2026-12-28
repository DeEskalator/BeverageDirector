//
//  ProtectionOverrideIconEvent.swift
//  BeverageDirector
//

import Foundation

/// What a line of the unified log says about the App Protection Override icon.
///
/// ⚠️ Private log wording, checked on macOS 27.3.1. MenuBarAgent registers scenes for each status item:
/// `com.apple.appkit.status-items:<UUID>` as soon as the item exists, and `…<UUID>-Variant[ActiveSnapshot-…]`
/// only while it's drawn. So the icon is on screen exactly while it has snapshot scenes.
nonisolated enum ProtectionOverrideIconEvent: Equatable {
    /// `log stream` is attached. Earlier events may have been missed.
    case attached
    /// `log stream` ended.
    case detached
    case sceneRegistered(Scene, agent: pid_t)
    case sceneUnregistered(Scene)
    /// MenuBarAgent created some status item. It's the icon's if this follows the icon's first scene.
    case itemCreated
    /// AXVisualSupportAgent took its icon away, for example because the screen was locked.
    case iconRemoved
    /// MenuBarAgent noticed a change to the "Allow in the Menu Bar" switches.
    case allowListChanged

    struct Scene: Hashable {
        let name: String

        /// Shared by all scenes of one icon.
        var iconID: Substring { name.prefix(36) }
        var isDrawn: Bool { name.contains("Snapshot-") }
    }

    /// Selects the lines `init(line:)` understands.
    static let predicate = """
        (process == "MenuBarAgent" AND ( \
        (category == "SystemItemMenuBarPreferences" AND eventMessage CONTAINS "changed 'trackedApplications'") OR \
        (category == "statusItems" AND eventMessage CONTAINS "Creating status item") OR \
        (category == "ProcessWorkspace" AND eventMessage CONTAINS "AXVisualSupportAgent" AND eventMessage CONTAINS "status-items:"))) OR \
        (process == "AXVisualSupportAgent" AND eventMessage CONTAINS "Removed the menu extra")
        """

    /// Reads a line in `log`'s compact style.
    init?(line: String) {
        // The header repeats the predicate, so it has to be ruled out before looking for any wording.
        if line.hasPrefix("Filtering the log data") {
            self = .attached
        } else if line.contains(" AXVisualSupportAgent["), line.contains("Removed the menu extra") {
            self = .iconRemoved
        } else if let agent = Self.agent(in: line) {
            if line.contains("changed 'trackedApplications'") {
                self = .allowListChanged
            } else if line.contains("Creating status item ") {
                self = .itemCreated
            } else if line.contains("AXVisualSupportAgent"), let scene = Self.scene(in: line) {
                if line.contains("Registered new scene:") {
                    self = .sceneRegistered(scene, agent: agent)
                } else if line.contains("Unregistering scene:") {
                    self = .sceneUnregistered(scene)
                } else {
                    return nil
                }
            } else {
                return nil
            }
        } else {
            return nil
        }
    }

    /// The process that logged the line: ` MenuBarAgent[1137:2403] `.
    private static func agent(in line: String) -> pid_t? {
        guard let prefix = line.range(of: " MenuBarAgent[") else { return nil }
        return pid_t(line[prefix.upperBound...].prefix { $0.isNumber })
    }

    /// `<FBWorkspaceScene: 0x…; com.apple.appkit.status-items:<name>>`
    private static func scene(in line: String) -> Scene? {
        guard let prefix = line.range(of: "com.apple.appkit.status-items:") else { return nil }
        return Scene(name: String(line[prefix.upperBound...].prefix { $0 != ">" }))
    }
}
