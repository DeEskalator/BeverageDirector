//
//  LiveActivityApp.swift
//  BeverageDirector
//

import Foundation

/// An app on the Mac or the iPhone whose Live Activities macOS lets the user turn off.
struct LiveActivityApp: Identifiable, Hashable {
    /// The app's bundle identifier.
    let id: String
    let name: String
    /// A bundle on this Mac that carries the app's icon.
    let url: URL
    var isAllowed: Bool
}
