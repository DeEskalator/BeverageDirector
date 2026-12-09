//
//  StartupSection.swift
//  BeverageDirector
//

import SwiftUI

/// Launch at login, and which state to start in.
struct StartupSection: View {
    @Environment(MenuBarProfiles.self) private var profiles
    @State private var launchesAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        @Bindable var profiles = profiles
        SettingsSection("Startup:") {
            Toggle("Launch at login", isOn: $launchesAtLogin)
            Picker("Start in:", selection: $profiles.startState) {
                ForEach(StartState.allCases) { state in
                    Text(state.title)
                }
            }
            .fixedSize()
        }
        .onChange(of: launchesAtLogin, launchAtLoginChanged)
        // The login item can also be switched off in System Settings › General › Login Items.
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
                launchesAtLogin = LaunchAtLogin.isEnabled
            }
        }
    }

    private func launchAtLoginChanged() {
        LaunchAtLogin.setEnabled(launchesAtLogin)
        launchesAtLogin = LaunchAtLogin.isEnabled
    }
}

#Preview {
    SettingsGrid {
        StartupSection()
    }
    .scenePadding()
    .previewEnvironment()
}
