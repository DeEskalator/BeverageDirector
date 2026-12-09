//
//  CoreMenuExtra.swift
//  BeverageDirector
//

import Foundation
import os

/// HIServices' CoreMenuExtra SPI, which loads and unloads `.menu` bundles in SystemUIServer.
enum CoreMenuExtra {
    private typealias Add = @convention(c) (CFURL, Int32, Int32, Int32, Int32, Int32) -> OSStatus
    private typealias Get = @convention(c) (CFString, UnsafeMutablePointer<UnsafeMutableRawPointer?>) -> OSStatus
    private typealias Remove = @convention(c) (UnsafeMutableRawPointer, Int32) -> OSStatus

    private static let library = dlopen("/System/Library/Frameworks/ApplicationServices.framework/Frameworks/HIServices.framework/HIServices", RTLD_NOW)

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let pointer = dlsym(library, name) else {
            Logger.systemItems.error("Missing symbol \(name, privacy: .public)")
            return nil
        }
        return unsafeBitCast(pointer, to: type)
    }

    private static func handle(for bundleIdentifier: String) -> UnsafeMutableRawPointer? {
        guard let get = symbol("CoreMenuExtraGetMenuExtra", as: Get.self) else { return nil }
        var extra: UnsafeMutableRawPointer?
        let status = get(bundleIdentifier as CFString, &extra)
        return status == noErr ? extra : nil
    }

    static func isLoaded(bundleIdentifier: String) -> Bool {
        handle(for: bundleIdentifier) != nil
    }

    static func add(path: String) -> String {
        guard let add = symbol("CoreMenuExtraAddMenuExtra", as: Add.self) else { return "unavailable" }
        return "add \(add(URL(filePath: path) as CFURL, 0, 0, 0, 0, 0))"
    }

    static func remove(bundleIdentifier: String) -> String {
        guard let remove = symbol("CoreMenuExtraRemoveMenuExtra", as: Remove.self) else { return "unavailable" }
        guard let extra = handle(for: bundleIdentifier) else { return "not loaded" }
        return "remove \(remove(extra, 0))"
    }
}
