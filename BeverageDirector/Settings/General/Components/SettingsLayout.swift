//
//  SettingsLayout.swift
//  BeverageDirector
//

/// Spacing for the General tab, from the Mac layout guidelines for regular-size controls.
enum SettingsLayout {
    /// Between a section label's colon and its controls.
    static let labelSpacing = 6.0
    /// Between stacked controls.
    static let controlSpacing = 6.0
    /// Extra space that sets a control apart from the related group above it.
    static let groupSpacing = controlSpacing + 8
    /// Between a control and the description under it.
    static let descriptionSpacing = 4.0
    /// Above and below a separator: the control spacing plus 12.
    static let separatorSpacing = controlSpacing + 12
}
