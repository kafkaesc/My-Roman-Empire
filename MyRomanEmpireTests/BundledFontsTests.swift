//
//  BundledFontsTests.swift
//  MyRomanEmpireTests
//

import Testing

@testable import MyRomanEmpire

/// `BundledFonts` is main-actor isolated, like the rest of the app.
@MainActor
struct BundledFontsTests {
    @Test("Every bundled font file is found and registers")
    func everyFontRegisters() {
        #expect(BundledFonts.isEveryFontRegistered)
    }
}
