//
//  PreviewEnvironment.swift
//  BeverageDirector
//

import SwiftUI

/// Gives a preview its own preview-safe Settings models, see `SettingsDependencies.preview()`, and keeps
/// `@AppStorage` in the previews suite.
struct PreviewEnvironment: ViewModifier {
    @State private var dependencies = SettingsDependencies.preview()

    func body(content: Content) -> some View {
        content
            .settingsEnvironment(dependencies)
            .defaultAppStorage(.previews)
    }
}
