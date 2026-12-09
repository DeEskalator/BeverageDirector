//
//  SearchField.swift
//  BeverageDirector
//

import AppKit
import SwiftUI

/// AppKit's `NSSearchField`, with its magnifying glass and clear button. SwiftUI's `searchable` only places a search
/// field in a toolbar, and the Settings window's toolbar holds the tabs.
struct SearchField: NSViewRepresentable {
    @Binding var text: String
    let prompt: String

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.placeholderString = prompt
        // Report every keystroke and the clear button, not just Return, so the list filters as you type.
        field.sendsSearchStringImmediately = true
        field.target = context.coordinator
        field.action = #selector(Coordinator.searchChanged(_:))
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.text = $text
        // Follow SwiftUI's `.controlSize`, which doesn't reach AppKit controls on its own.
        field.controlSize = switch context.environment.controlSize {
        case .mini: .mini
        case .small: .small
        case .large: .large
        case .extraLarge: .extraLarge
        default: .regular
        }
        if field.stringValue != text {
            field.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        @objc func searchChanged(_ sender: NSSearchField) {
            text.wrappedValue = sender.stringValue
        }
    }
}

#Preview {
    @Previewable @State var text = ""
    SearchField(text: $text, prompt: "Search Apps and Items")
        .frame(width: 220)
        .scenePadding()
}
