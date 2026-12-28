//
//  View+PreviewEnvironment.swift
//  BeverageDirector
//

import SwiftUI

extension View {
    /// The models the settings views read from the environment, in preview-safe versions. See `PreviewEnvironment`.
    /// Pass `permissions` to see the view with some of them missing.
    func previewEnvironment(permissions: PreviewPermissions? = nil) -> some View {
        modifier(PreviewEnvironment(permissions: permissions))
    }
}
