//
//  NSView+FirstDescendant.swift
//  BeverageDirector
//

import AppKit

extension NSView {
    /// The first subview of the given type, searching depth-first, e.g. the `NSSearchField` inside a hosted SwiftUI pane.
    func firstDescendant<View: NSView>(ofType type: View.Type) -> View? {
        for subview in subviews {
            if let match = subview as? View ?? subview.firstDescendant(ofType: type) {
                return match
            }
        }
        return nil
    }
}
