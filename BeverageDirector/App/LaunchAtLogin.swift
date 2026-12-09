//
//  LaunchAtLogin.swift
//  BeverageDirector
//

import os
import ServiceManagement

/// Registers BeverageDirector as a login item.
enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Registers or unregisters, and sends the user to System Settings when macOS wants them to approve it there.
    static func setEnabled(_ enabled: Bool) {
        let service = SMAppService.mainApp
        guard isEnabled != enabled else { return }
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            Logger.launchAtLogin.error("Changing login item failed: \(String(describing: error), privacy: .public)")
        }
        Logger.launchAtLogin.notice("Status: \(service.status.rawValue)")
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
