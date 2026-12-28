//
//  ConfigurationTransfer.swift
//  BeverageDirector
//

import AppKit
import Observation
import os
import UniformTypeIdentifiers

/// Exports both states and the Live Activities choices to a `.bdconfig` file and imports one, for the General tab's buttons and the File menu.
/// Uses AppKit's panels because the Settings window is AppKit: they attach to it as sheets.
@Observable
final class ConfigurationTransfer {
    /// The Settings window, which the panels and error alerts attach to. Without one they run app-modal.
    @ObservationIgnored weak var window: NSWindow?

    @ObservationIgnored private let profiles: MenuBarProfiles
    @ObservationIgnored private let liveActivities: LiveActivityManager

    init(profiles: MenuBarProfiles, liveActivities: LiveActivityManager) {
        self.profiles = profiles
        self.liveActivities = liveActivities
    }

    func export() {
        Task { await runExport() }
    }

    func importConfiguration() {
        Task { await runImport() }
    }

    private func runExport() async {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.menuBarConfiguration]
        panel.nameFieldStringValue = String(localized: "BeverageDirector Configuration")
        panel.directoryURL = URL.userHomeDirectory.appending(path: "Documents", directoryHint: .isDirectory)
        guard await present(panel) == .OK, let url = panel.url else { return }
        do {
            var configuration = profiles.configuration
            configuration.liveActivities = liveActivities.currentConfiguration()
            try configuration.jsonData().write(to: url, options: .atomic)
            Logger.configuration.notice("Saved to \(url.path, privacy: .public)")
        } catch {
            Logger.configuration.error("Save failed: \(String(describing: error), privacy: .public)")
            await showError(error)
        }
    }

    private func runImport() async {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.menuBarConfiguration]
        panel.directoryURL = URL.userHomeDirectory.appending(path: "Documents", directoryHint: .isDirectory)
        guard await present(panel) == .OK, let url = panel.url else { return }
        do {
            let configuration = try JSONDecoder().decode(MenuBarConfiguration.self, from: Data(contentsOf: url))
            // First, because it throws before changing anything if the file doesn't fit.
            try profiles.load(configuration)
            if let choices = configuration.liveActivities {
                liveActivities.load(choices)
            }
            Logger.configuration.notice("Imported \(url.path, privacy: .public)")
        } catch {
            Logger.configuration.error("Import failed: \(String(describing: error), privacy: .public)")
            await showError(error)
        }
    }

    private func present(_ panel: NSSavePanel) async -> NSApplication.ModalResponse {
        if let window {
            await panel.beginSheetModal(for: window)
        } else {
            panel.runModal()
        }
    }

    private func showError(_ error: any Error) async {
        let alert = NSAlert()
        alert.messageText = String(localized: "Couldn’t Use Configuration File")
        alert.informativeText = error.localizedDescription
        if let window {
            await alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
    }
}
