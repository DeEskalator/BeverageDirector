//
//  View+PreviewEnvironment.swift
//  BeverageDirector
//

import SwiftUI

extension View {
    /// The models the settings views read from the environment, in preview-safe versions. See `PreviewEnvironment`.
    func previewEnvironment() -> some View {
        modifier(PreviewEnvironment())
    }
}
