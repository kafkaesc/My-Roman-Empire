//
//  TitleFontTests.swift
//  MyRomanEmpireTests
//

import SwiftUI
import Testing
import UIKit
@testable import MyRomanEmpire

/// `TitleFont` is main-actor isolated, like the rest of the app.
@MainActor
struct TitleFontTests {
    @Test("Every title font is bundled and registers under its PostScript name")
    func everyFontIsAvailable() {
        for titleFont in TitleFont.allCases {
            // Asking for the font registers the bundled fonts.
            _ = titleFont.font

            #expect(UIFont(name: titleFont.postScriptName, size: 34) != nil, "\(titleFont.name) isn't available")
        }
    }

    @Test("Every Lexend weight for text is bundled and registers", arguments: [Font.Weight.regular, .semibold, .bold])
    func everyTextWeightIsAvailable(weight: Font.Weight) {
        // Asking for a text font registers the bundled fonts.
        #expect(TitleFont.lexend.textFont(.body, weight: weight) != nil)

        let name = TitleFont.lexendName(for: weight)
        #expect(UIFont(name: name, size: 17) != nil, "\(name) isn't available")
    }

    @Test(
        "Bold Text sets Lexend a weight heavier, as it does the system font",
        arguments: [
            (Font.Weight.regular, "Lexend-SemiBold"),
            (Font.Weight.semibold, "Lexend-Bold"),
            (Font.Weight.bold, "Lexend-Bold"),
        ]
    )
    func boldTextIsHeavier(weight: Font.Weight, expectedName: String) {
        #expect(TitleFont.lexendName(for: weight, isBoldTextOn: true) == expectedName)
    }

    @Test("Only Lexend is used for text beyond the titles")
    func onlyLexendIsUsedForText() {
        #expect(TitleFont.allCases.filter(\.isUsedForText) == [.lexend])
        #expect(TitleFont.cinzel.textFont(.body) == nil)
    }

    @Test("Saved choices keep their names, so a stored setting still loads")
    func storedNamesAreStable() {
        #expect(TitleFont.allCases.map(\.rawValue) == ["cinzel", "forum", "lexend"])
    }
}
