//
//  PermissionStatus.swift
//  BeverageDirector
//

import SwiftUI

/// A green check when granted, or a warning sign with a Grant button.
struct PermissionStatus: View {
    let isGranted: Bool
    let grant: () -> Void

    var body: some View {
        if isGranted {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .accessibilityLabel("Granted")
        } else {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .accessibilityLabel("Not Granted")
                Button("Grant", action: grant)
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        PermissionStatus(isGranted: true) {}
        PermissionStatus(isGranted: false) {}
    }
    .scenePadding()
}
