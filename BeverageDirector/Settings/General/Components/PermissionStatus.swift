//
//  PermissionStatus.swift
//  BeverageDirector
//

import SwiftUI

/// A green check when granted, or a warning sign with a Grant button.
struct PermissionStatus: View {
    let isGranted: Bool
    /// Keeps a granted permission's row as tall as one with a button, for even spacing when both are listed.
    let reservesButtonSpace: Bool
    let grant: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: isGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(isGranted ? .green : .orange)
                .accessibilityLabel(isGranted ? "Granted" : "Not Granted")
            if !isGranted || reservesButtonSpace {
                Button("Grant", action: grant)
                    .opacity(isGranted ? 0 : 1)
                    .disabled(isGranted)
                    .accessibilityHidden(isGranted)
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        PermissionStatus(isGranted: true, reservesButtonSpace: true) {}
        PermissionStatus(isGranted: false, reservesButtonSpace: true) {}
    }
    .scenePadding()
}
