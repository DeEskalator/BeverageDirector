//
//  MissingPermissionsPreviews.swift
//  BeverageDirector
//

import SwiftUI

// How Settings looks while permissions are missing.

#Preview("General") {
    GeneralSettingsView()
        .previewEnvironment(permissions: .allMissing)
}

#Preview("Icons") {
    IconsSettingsView()
        .previewEnvironment(permissions: .allMissing)
}

#Preview("Live Activities: No Live Activity Settings") {
    LiveActivitiesSettingsView()
        .frame(width: LiveActivitiesSettingsView.idealSize.width, height: LiveActivitiesSettingsView.idealSize.height)
        .previewEnvironment(permissions: PreviewPermissions(liveActivitySettings: false))
}

// Takes precedence when both are missing.
#Preview("Live Activities: No Menu Bar Settings") {
    LiveActivitiesSettingsView()
        .frame(width: LiveActivitiesSettingsView.idealSize.width, height: LiveActivitiesSettingsView.idealSize.height)
        .previewEnvironment(permissions: .allMissing)
}
