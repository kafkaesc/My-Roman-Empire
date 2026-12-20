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

            #expect(
                UIFont(name: titleFont.postScriptName, size: 34) != nil,
                "\(titleFont.name) isn't available")
        }
    }

    @Test(
        "Every Lexend weight for text is bundled and registers",
        arguments: [Font.Weight.regular, .semibold, .bold])
    func everyTextWeightIsAvailable(weight: Font.Weight) {
        // Asking for a text font registers the bundled fonts.
        _ = TitleFont.lexend.textFont(.body, weight: weight)

        let name = TitleFont.lexendName(for: weight)
        #expect(UIFont(name: name, size: 17) != nil, "\(name) isn't available")
    }

    @Test(
        "Every weight gets the nearest bundled Lexend weight",
        arguments: [
            (Font.Weight.ultraLight, "Lexend-Regular"),
            (Font.Weight.light, "Lexend-Regular"),
            (Font.Weight.regular, "Lexend-Regular"),
            (Font.Weight.medium, "Lexend-SemiBold"),
            (Font.Weight.semibold, "Lexend-SemiBold"),
            (Font.Weight.bold, "Lexend-Bold"),
            (Font.Weight.heavy, "Lexend-Bold"),
            (Font.Weight.black, "Lexend-Bold"),
        ]
    )
    func nearestWeight(weight: Font.Weight, expectedName: String) {
        #expect(TitleFont.lexendName(for: weight) == expectedName)
    }

    @Test(
        "Bold Text sets Lexend a weight heavier, as it does the system font",
        arguments: [
            (Font.Weight.light, "Lexend-SemiBold"),
            (Font.Weight.regular, "Lexend-SemiBold"),
            (Font.Weight.medium, "Lexend-Bold"),
            (Font.Weight.semibold, "Lexend-Bold"),
            (Font.Weight.bold, "Lexend-Bold"),
            (Font.Weight.heavy, "Lexend-Bold"),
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
