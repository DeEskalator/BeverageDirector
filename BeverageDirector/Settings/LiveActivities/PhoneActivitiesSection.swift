//
//  PhoneActivitiesSection.swift
//  BeverageDirector
//

import SwiftUI

/// The switch for all Live Activities macOS mirrors from the iPhone.
struct PhoneActivitiesSection: View {
    @Environment(LiveActivityManager.self) private var manager

    var body: some View {
        @Bindable var manager = manager
        SettingsSection {
            Toggle("Show Live Activities from your iPhone", isOn: $manager.showsPhoneActivities)
        }
    }
}

#Preview {
    SettingsGrid {
        PhoneActivitiesSection()
    }
    .scenePadding()
    .previewEnvironment()
}
