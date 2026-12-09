//
//  UTType+MenuBarConfiguration.swift
//  BeverageDirector
//

import UniformTypeIdentifiers

extension UTType {
    /// `.bdconfig`, declared under `UTExportedTypeDeclarations` in Info.plist.
    nonisolated static let menuBarConfiguration = UTType(exportedAs: "net.dog-cow.BeverageDirector.configuration", conformingTo: .json)
}
