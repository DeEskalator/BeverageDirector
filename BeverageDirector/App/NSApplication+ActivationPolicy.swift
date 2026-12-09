//
//  NSApplication+ActivationPolicy.swift
//  BeverageDirector
//

import AppKit
import os

extension NSApplication {
    /// A regular app (Dock icon and menu bar) while any titled window is open, menu bar only otherwise.
    /// - Parameter closingWindow: A window that is about to close and shouldn't count as open.
    func updateActivationPolicy(closing closingWindow: NSWindow? = nil) {
        let openWindows = windows.filter { $0 !== closingWindow && $0.isVisible && $0.styleMask.contains(.titled) }
        let policy: NSApplication.ActivationPolicy = openWindows.isEmpty ? .accessory : .regular
        guard activationPolicy() != policy else { return }
        setActivationPolicy(policy)
        Logger.settings.notice("Activation policy \(policy == .regular ? "regular" : "accessory", privacy: .public), open windows: \(openWindows.map(\.title).joined(separator: ", "), privacy: .public)")
    }
}
