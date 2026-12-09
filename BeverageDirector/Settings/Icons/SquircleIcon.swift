//
//  SquircleIcon.swift
//  BeverageDirector
//

import SwiftUI

/// A white SF Symbol on a colored, continuously rounded square, like the icons in System Settings' sidebar.
struct SquircleIcon: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay {
                Image(systemName: systemName)
                    .font(.system(size: size * 0.55, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        SquircleIcon(systemName: "switch.2", color: .gray)
        SquircleIcon(systemName: "macwindow", color: .blue)
        SquircleIcon(systemName: "switch.2", color: .gray, size: 40)
        SquircleIcon(systemName: "macwindow", color: .blue, size: 40)
    }
    .scenePadding()
}
