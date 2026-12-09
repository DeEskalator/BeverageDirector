//
//  Set+Contains.swift
//  BeverageDirector
//

extension Set {
    /// Membership as a settable property, for bindings: `$expanded[contains: section]`.
    subscript(contains element: Element) -> Bool {
        get { contains(element) }
        set {
            if newValue {
                insert(element)
            } else {
                remove(element)
            }
        }
    }
}
