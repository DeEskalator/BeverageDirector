//
//  AppIdentityPanel.swift
//  BeverageDirector
//

import AppKit
import SwiftUI

/// The app's icon, name and version, centered on a tinted panel.
struct AppIdentityPanel: View {
    static let width: CGFloat = 240

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)
            Text(Self.name)
                .font(.title2.bold())
            Text("Version \(Self.version)")
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .padding(24)
        .frame(width: Self.width)
    }

    private static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "BeverageDirector"

    private static let version: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }()
}

#Preview {
    AppIdentityPanel()
}
