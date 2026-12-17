//
//  Logger+Persistence.swift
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
}
