//
//  Logging.swift
//  BeverageDirector
//

import os

/// Unified log categories. Stream them with:
/// `log stream --level debug --predicate 'subsystem == "net.dog-cow.BeverageDirector"'`
extension Logger {
    nonisolated private static let subsystem = "net.dog-cow.BeverageDirector"

    nonisolated static let allowList = Logger(subsystem: subsystem, category: "MenuBarAllowList")
    nonisolated static let systemItems = Logger(subsystem: subsystem, category: "MenuBarSystemItems")
    nonisolated static let profiles = Logger(subsystem: subsystem, category: "MenuBarProfiles")
    nonisolated static let overflow = Logger(subsystem: subsystem, category: "MenuBarOverflow")
    nonisolated static let liveActivities = Logger(subsystem: subsystem, category: "LiveActivities")
    nonisolated static let access = Logger(subsystem: subsystem, category: "Access")
    nonisolated static let configuration = Logger(subsystem: subsystem, category: "Configuration")
    nonisolated static let launchAtLogin = Logger(subsystem: subsystem, category: "LaunchAtLogin")
    nonisolated static let updates = Logger(subsystem: subsystem, category: "Updates")
    nonisolated static let shortcut = Logger(subsystem: subsystem, category: "Shortcut")
    nonisolated static let settings = Logger(subsystem: subsystem, category: "Settings")
}
