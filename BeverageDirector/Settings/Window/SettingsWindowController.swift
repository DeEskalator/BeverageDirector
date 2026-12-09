//
//  SettingsWindowController.swift
//  BeverageDirector
//

import AppKit
import os

/// The Settings window. AppKit rather than SwiftUI's `Settings` scene for the classic tab transition: the pane
/// disappears, the empty window resizes, the new pane appears. See `SettingsTabViewController`.
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    private let tabViewController: SettingsTabViewController

    init(dependencies: SettingsDependencies) {
        tabViewController = SettingsTabViewController(dependencies: dependencies)
        let window = NSWindow(contentViewController: tabViewController)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        // Export and import sheets attach to this window.
        dependencies.transfer.window = window
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func show() {
        guard let window else { return }
        if !window.isVisible {
            tabViewController.prepare(window)
            window.center()
        }
        // A regular app (Dock icon + menu bar) only while Settings is open; menu bar only otherwise.
        NSApp.setActivationPolicy(.regular)
        showWindow(nil)
        NSApp.activate()
    }

    func focusSearchField() {
        tabViewController.focusSearchField()
    }

    /// The activation policy follows in `AppDelegate`, which watches every window closing.
    func windowWillClose(_ notification: Notification) {
        Logger.settings.notice("Closed")
    }
}
