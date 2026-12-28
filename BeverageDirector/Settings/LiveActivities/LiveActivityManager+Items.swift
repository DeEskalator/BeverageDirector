//
//  LiveActivityManager+Items.swift
//  BeverageDirector
//

/// Lets the Live Activities table treat all of its sections alike.
extension LiveActivityManager {
    var items: [LiveActivityItem] {
        apps.map { LiveActivityItem(source: .protectionOverride($0)) }
            + macApps.map { LiveActivityItem(source: .mac($0)) }
            + phoneApps.map { LiveActivityItem(source: .phone($0)) }
    }

    /// For bindings: `$manager[isItemShown: item.section, item.appID]`.
    subscript(isItemShown section: LiveActivitySection, appID: String) -> Bool {
        get {
            switch section {
            case .protectionOverride: isShown(appID)
            case .mac: self[isMacAppShown: appID]
            case .phone: self[isPhoneAppShown: appID]
            }
        }
        set { setShown(newValue, for: [appID], in: section) }
    }

    func setShown(_ shown: Bool, for appIDs: Set<String>, in section: LiveActivitySection) {
        switch section {
        case .protectionOverride: setShown(shown, for: appIDs)
        case .mac: setMacAppsShown(shown, for: appIDs)
        case .phone: setPhoneAppsShown(shown, for: appIDs)
        }
    }

    /// Whether the checkboxes in a section do anything right now.
    func canChangeItems(in section: LiveActivitySection) -> Bool {
        switch section {
        case .protectionOverride: indicator != .nothing
        case .mac: true
        case .phone: showsPhoneActivities
        }
    }
}
