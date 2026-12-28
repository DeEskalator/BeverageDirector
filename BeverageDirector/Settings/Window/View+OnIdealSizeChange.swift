//
//  View+OnIdealSizeChange.swift
//  BeverageDirector
//

import SwiftUI

extension View {
    /// Keeps the view at its ideal size, whatever its window's, and reports when that size changes.
    func onIdealSizeChange(perform action: @escaping () -> Void) -> some View {
        fixedSize()
            .background {
                // Not `onGeometryChange`: debug builds with Xcode 27.2 fail to link it here.
                GeometryReader { proxy in
                    Color.clear.onChange(of: proxy.size, action)
                }
            }
    }
}
