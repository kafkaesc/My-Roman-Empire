//
//  LoggerAndCategories.swift
//  MyRomanEmpire
//

import Foundation
import OSLog

extension Logger {
    /// Failures saving or fetching topics and thoughts.
    static let persistence = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "MyRomanEmpire",
        category: "Persistence"
    )

    /// Failures loading files bundled with the app, such as
    /// fonts and the emoji list.
    static let resources = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "MyRomanEmpire",
        category: "Resources"
    )
}
