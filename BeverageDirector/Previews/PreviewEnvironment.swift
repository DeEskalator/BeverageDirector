//
//  PreviewEnvironment.swift
//  BeverageDirector
//

import SwiftUI

/// Gives a preview its own preview-safe Settings models, see `SettingsDependencies.preview()`, and keeps
/// `@AppStorage` in the previews suite.
struct PreviewEnvironment: ViewModifier {
    private let permissions: PreviewPermissions?
    @State private var dependencies: SettingsDependencies

    init(permissions: PreviewPermissions? = nil) {
        self.permissions = permissions
        _dependencies = State(initialValue: .preview(hasLiveActivityAccess: permissions?.liveActivitySettings ?? true))
    }

    func body(content: Content) -> some View {
        content
            .settingsEnvironment(dependencies)
            .environment(\.previewPermissions, permissions)
            .defaultAppStorage(.previews)
    }
}
