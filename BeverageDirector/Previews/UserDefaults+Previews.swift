//
//  UserDefaults+Previews.swift
//  BeverageDirector
//

import Foundation

extension UserDefaults {
    /// A separate suite for SwiftUI previews, so editing settings in the canvas never changes the app's own.
    static let previews = UserDefaults(suiteName: "net.dog-cow.BeverageDirector.previews") ?? UserDefaults()
}
