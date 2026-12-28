//
//  SettingsSeparator.swift
//  BeverageDirector
//

import SwiftUI

/// A separator between groups of the General tab. Placed directly in the grid, it spans all columns; it takes the
/// grid's width rather than widening it. In a pane wider than its grid, give the pane `coordinateSpace` and the
/// separator reaches across all of it.
struct SettingsSeparator: View {
    nonisolated static let coordinateSpace = NamedCoordinateSpace.named("settingsPane")

    var body: some View {
        Divider()
            .gridCellUnsizedAxes(.horizontal)
            // Stretched when drawn, because laying it out wider would push the grid's columns apart. The grid is
            // centered in the pane, so both ends land on the pane's edges.
            .visualEffect { content, proxy in
                let paneWidth = proxy.bounds(of: SettingsSeparator.coordinateSpace)?.width ?? proxy.size.width
                return content.scaleEffect(x: proxy.size.width > 0 ? paneWidth / proxy.size.width : 1)
            }
    }
}

#Preview {
    SettingsGrid {
        SettingsSection("Above:") {
            Toggle("An option", isOn: .constant(true))
        }
        SettingsSeparator()
        SettingsSection("Below:") {
            Toggle("Another option", isOn: .constant(false))
        }
    }
    .scenePadding()
}
