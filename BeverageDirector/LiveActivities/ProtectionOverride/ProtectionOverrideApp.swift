//
//  ProtectionOverrideApp.swift
//  BeverageDirector
//

import Foundation

/// An app that has used App Protection Override, or whose Live Activity is hidden.
nonisolated struct ProtectionOverrideApp: Identifiable, Codable, Equatable {
    /// How macOS identifies the app: its bundle identifier, or the path of a bare executable.
    let id: String
    var name: String
    var bundlePath: String?
    var lastUsed: Date?

    /// macOS updates the usage every few seconds while an app uses App Protection Override. This leaves room for
    /// a few missed updates.
    static let activeInterval: TimeInterval = 90

    func isActive(at date: Date = .now) -> Bool {
        lastUsed.map { date.timeIntervalSince($0) < Self.activeInterval } ?? false
    }
}
