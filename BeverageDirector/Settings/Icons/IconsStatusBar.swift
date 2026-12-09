//
//  IconsStatusBar.swift
//  BeverageDirector
//

import SwiftUI

/// The bar below the Icons table: how many items are listed, and Show All / Hide All for them. Both ask first which
/// state to change.
struct IconsStatusBar: View {
    /// The listed items, after scope and search.
    let ids: [String]
    let profiles: MenuBarProfiles

    /// Show All (true) or Hide All (false), waiting for the state to apply it to.
    @State private var pendingVisibility: Bool?

    var body: some View {
        HStack {
            Text(ids.count == 1 ? "1 Item" : "\(ids.count) Items")
                .foregroundStyle(.secondary)
            Spacer()
            ControlGroup {
                Button("Show All") { pendingVisibility = true }
                Button("Hide All") { pendingVisibility = false }
            }
            .fixedSize()
            .disabled(ids.isEmpty)
        }
        .controlSize(.small)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.bar)
        .confirmationDialog(title, item: $pendingVisibility, titleVisibility: .visible) { visible in
            Button("When Collapsed") { apply(visible, to: [.collapsed]) }
            Button("When Expanded") { apply(visible, to: [.expanded]) }
            Button("In Both States") { apply(visible, to: MenuBarProfiles.Mode.allCases) }
            Button("Cancel", role: .cancel) {}
                .keyboardShortcut(.defaultAction)
        } message: { visible in
            Text(message(visible))
        }
        .dialogIcon(Image(nsImage: NSImage(named: NSImage.cautionName)!))
    }

    private var itemCount: String {
        ids.count == 1 ? "1 Item" : "All \(ids.count) Items"
    }

    private var title: String {
        "\(pendingVisibility == false ? "Hide" : "Show") \(itemCount)?"
    }

    private func message(_ visible: Bool) -> String {
        let listed = ids.count == 1 ? "The listed item" : "Every listed item"
        return "\(listed) will be \(visible ? "shown" : "hidden") in the state you choose. Changes to the \(profiles.current.title) state apply to your menu bar right away."
    }

    private func apply(_ visible: Bool, to modes: [MenuBarProfiles.Mode]) {
        for mode in modes {
            profiles.setVisible(visible, for: ids, in: mode)
        }
    }
}
