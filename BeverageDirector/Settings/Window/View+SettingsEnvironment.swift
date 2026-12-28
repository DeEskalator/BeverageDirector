//
//  View+SettingsEnvironment.swift
//  BeverageDirector
//

import SwiftUI

extension View {
    /// Puts the Settings models into the environment. Each tab is hosted on its own, so each needs this.
    func settingsEnvironment(_ dependencies: SettingsDependencies) -> some View {
        environment(dependencies.profiles)
            .environment(dependencies.liveActivities)
            .environment(dependencies.shortcut)
            .environment(dependencies.transfer)
    }
}
