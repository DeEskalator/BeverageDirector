//
//  MenuBarProfiles+AlwaysShown.swift
//  BeverageDirector
//

extension MenuBarProfiles {
    /// "Always Show" rather than "Show When Active" in both states at once, for the Icons table's Show column.
    /// True only when both states agree.
    subscript(alwaysShownInBothStates id: String) -> Bool {
        get { isAlwaysShown(id, in: .collapsed) && isAlwaysShown(id, in: .expanded) }
        set {
            for mode in Mode.allCases {
                setAlwaysShown(newValue, for: id, in: mode)
            }
        }
    }
}
