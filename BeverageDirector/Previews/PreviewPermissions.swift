//
//  PreviewPermissions.swift
//  BeverageDirector
//

import SwiftUI

/// The permissions a preview pretends to have, whatever this Mac granted.
nonisolated struct PreviewPermissions: Equatable {
    var menuBarSettings = true
    var liveActivitySettings = true
    var accessibility = true

    static let allMissing = PreviewPermissions(menuBarSettings: false, liveActivitySettings: false, accessibility: false)
}

extension EnvironmentValues {
    /// `nil` in the app, where the views ask macOS.
    @Entry var previewPermissions: PreviewPermissions?
}
