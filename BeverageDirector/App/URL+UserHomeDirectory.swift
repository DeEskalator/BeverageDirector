//
//  URL+UserHomeDirectory.swift
//  BeverageDirector
//

import Foundation

extension URL {
    /// The user's real home folder. `NSHomeDirectory()` and `homeDirectory` point into our own container when sandboxed.
    static let userHomeDirectory: URL = {
        let home = getpwuid(getuid()).flatMap { $0.pointee.pw_dir.map { String(cString: $0) } } ?? NSHomeDirectory()
        return URL(filePath: home, directoryHint: .isDirectory)
    }()
}
