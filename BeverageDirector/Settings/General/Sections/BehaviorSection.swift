//
//  BehaviorSection.swift
//  BeverageDirector
//

import SwiftUI

/// Automatic collapsing and opening macOS's overflow chevron.
struct BehaviorSection: View {
    @Environment(MenuBarProfiles.self) private var profiles

    var body: some View {
        @Bindable var profiles = profiles
        SettingsSection("Behavior:") {
            VStack(alignment: .leading, spacing: SettingsLayout.groupSpacing) {
                VStack(alignment: .leading, spacing: SettingsLayout.descriptionSpacing) {
                    Picker("Collapse automatically:", selection: $profiles.autoCollapseDelay) {
                        ForEach(MenuBarProfiles.autoCollapseDelays, id: \.self) { seconds in
                            Text(Self.title(forDelay: seconds))
                        }
                    }
                    .fixedSize()
                    SettingDescription("Option-click the BeverageDirector icon in the menu bar to stay expanded\nuntil you click it again.")
                }
                Toggle(isOn: $profiles.showsHiddenItemsWhenExpanded) {
                    Text("Show all menu bar items when expanded")
                    Text("On a Mac with a notch, items that don’t fit beside it appear right away.")
                }
            }
        }
    }

    private static func title(forDelay seconds: Int) -> String {
        guard seconds > 0 else { return String(localized: "Never") }
        let duration = Duration.seconds(seconds).formatted(.units(allowed: [.minutes, .seconds], width: .wide))
        return String(localized: "After \(duration)")
    }
}

#Preview {
    SettingsGrid {
        BehaviorSection()
    }
    .scenePadding()
    .previewEnvironment()
}
