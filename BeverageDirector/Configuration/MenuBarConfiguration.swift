//
//  MenuBarConfiguration.swift
//  BeverageDirector
//

import Foundation

/// Everything needed to recreate both states on another Mac, stored as readable JSON in a `.bdconfig` file.
nonisolated struct MenuBarConfiguration: Codable {
    /// 2 added system items (`system.WiFi`, …) to the hidden lists. Version 1 files leave them as they are.
    static let currentVersion = 2

    var version = currentVersion
    /// `"collapsed"` or `"expanded"`.
    var activeState: String
    /// Bundle identifiers, ad-hoc binary URLs and `system.<module>` identifiers.
    var hiddenWhenCollapsed: [String]
    var hiddenWhenExpanded: [String]
    /// System items set to "Always Show" rather than "Show When Active". Missing in files from before that choice,
    /// which then leave it as it is.
    var alwaysShownWhenCollapsed: [String]?
    var alwaysShownWhenExpanded: [String]?

    /// Readable JSON with stable key order, so files diff nicely.
    func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}
