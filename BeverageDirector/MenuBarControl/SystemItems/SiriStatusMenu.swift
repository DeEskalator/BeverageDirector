//
//  SiriStatusMenu.swift
//  BeverageDirector
//

import Foundation
import ObjectiveC
import os

/// SiriFoundation's `SRFUserDefaultsController`, which Siri's settings use for the menu bar checkbox.
enum SiriStatusMenu {
    private typealias GetBool = @convention(c) (NSObject, Selector) -> Bool
    private typealias SetBool = @convention(c) (NSObject, Selector, Bool) -> Void

    private static let getter = NSSelectorFromString("isStatusMenuVisible")
    private static let setter = NSSelectorFromString("setStatusMenuVisible:")

    private static let controller: NSObject? = {
        guard dlopen("/System/Library/PrivateFrameworks/SiriFoundation.framework/SiriFoundation", RTLD_NOW) != nil,
              let type = NSClassFromString("SRFUserDefaultsController") as? NSObject.Type,
              let shared = type.perform(NSSelectorFromString("sharedUserDefaultsController"))?.takeUnretainedValue() as? NSObject,
              shared.responds(to: getter), shared.responds(to: setter) else {
            Logger.systemItems.error("SRFUserDefaultsController unavailable")
            return nil
        }
        return shared
    }()

    static var isVisible: Bool? {
        guard let controller else { return nil }
        return unsafeBitCast(controller.method(for: getter), to: GetBool.self)(controller, getter)
    }

    /// Returns a short result for the log.
    static func setVisible(_ visible: Bool) -> String {
        guard let controller else { return "unavailable" }
        unsafeBitCast(controller.method(for: setter), to: SetBool.self)(controller, setter, visible)
        return "now \(isVisible.map(String.init) ?? "?")"
    }
}
