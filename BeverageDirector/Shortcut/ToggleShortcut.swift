//
//  ToggleShortcut.swift
//  BeverageDirector
//

import Foundation
import Observation
import os

/// The optional system-wide keyboard shortcut that switches between Collapsed and Expanded.
@Observable
final class ToggleShortcut {
    var hotKey: HotKey? {
        didSet {
            save()
            updateRegistration()
        }
    }

    /// True while the recorder listens, so pressing the current shortcut records it instead of switching states.
    var isSuspended = false {
        didSet { updateRegistration() }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var registration: GlobalHotKey?

    private static let key = "toggleShortcut"

    init(defaults: UserDefaults = .standard, action: @escaping () -> Void) {
        self.defaults = defaults
        hotKey = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(HotKey.self, from: $0) }
        registration = GlobalHotKey(action: action)
        updateRegistration()
    }

    private func updateRegistration() {
        registration?.register(isSuspended ? nil : hotKey)
    }

    private func save() {
        guard let hotKey else {
            defaults.removeObject(forKey: Self.key)
            return
        }
        do {
            defaults.set(try JSONEncoder().encode(hotKey), forKey: Self.key)
        } catch {
            Logger.shortcut.error("Saving shortcut failed: \(String(describing: error), privacy: .public)")
        }
    }
}
