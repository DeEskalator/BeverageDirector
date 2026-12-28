//
//  ProtectionOverrideWatcher.swift
//  BeverageDirector
//

import Foundation
import notify

/// Calls back on the main actor when macOS updates which apps use App Protection Override, when the list of hidden
/// Live Activities changes, or when an app registers an event tap.
final class ProtectionOverrideWatcher: NSObject {
    private static let keys = [ProtectionOverrideUsage.stateKey, HiddenLiveActivities.key]

    private let defaults = UserDefaults(suiteName: ProtectionOverrideUsage.domain)
    private let onChange: () -> Void
    private var eventTapToken = NOTIFY_TOKEN_INVALID

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange
        super.init()
        for key in Self.keys {
            defaults?.addObserver(self, forKeyPath: key, context: nil)
        }
        notify_register_dispatch("com.apple.coregraphics.eventTapAdded", &eventTapToken, .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.onChange() }
        }
    }

    var usageState: Data? {
        defaults?.data(forKey: ProtectionOverrideUsage.stateKey)
    }

    isolated deinit {
        for key in Self.keys {
            defaults?.removeObserver(self, forKeyPath: key)
        }
        notify_cancel(eventTapToken)
    }

    /// Changes made by other processes arrive on a background thread.
    nonisolated override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?,
                                           context: UnsafeMutableRawPointer?) {
        Task { @MainActor [weak self] in self?.onChange() }
    }
}
