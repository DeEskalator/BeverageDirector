//
//  LiveActivityConfiguration.swift
//  BeverageDirector
//

import Foundation

/// The choices in the Live Activities tab, as part of a `.bdconfig` file. Leaves out what's only history, like when an
/// app last used App Protection Override.
nonisolated struct LiveActivityConfiguration: Codable, Equatable {
    struct ProtectionOverride: Codable, Equatable {
        var indicator: ProtectionOverrideIndicator
        var hidesNewApps: Bool
        /// Bundle identifiers, or paths of programs without a bundle.
        var hiddenApps: [String]
    }

    /// Missing if the user never changed App Protection Override, so that importing doesn't take it over either.
    var protectionOverride: ProtectionOverride?
    /// Whether each app's Live Activities show, by bundle identifier. Importing leaves other apps as they are.
    var macApps: [String: Bool]
    /// The same for iPhone apps. Importing only changes those macOS already lists, because macOS fills that list.
    var phoneApps: [String: Bool]
    var showsPhoneActivities: Bool
}
