//
//  TopicColorTests.swift
//  MyRomanEmpireTests
//

import SwiftUI
import Testing

@testable import MyRomanEmpire

/// `Topic` and `Color(_:isDifferentiateWithoutColorOn:)` are main-actor
/// isolated, like the rest of the app.
@MainActor
struct TopicColorTests {
    @Test("There's a color for each topic the app allows")
    func oneColorPerTopic() {
        #expect(TopicColor.allCases.count == Topic.maxCount)
    }

    @Test("Saved colors keep their numbers, so a stored color still loads")
    func storedNumbersAreStable() {
        #expect(TopicColor.allCases.map(\.rawValue) == [0, 1, 2, 3])
    }

    @Test("No two colors share a pattern")
    func patternsDiffer() {
        let patterns = Set(TopicColor.allCases.map(\.pattern))
        #expect(patterns.count == TopicColor.allCases.count)
    }

    @Test("The first free color is the earliest one not taken")
    func firstFree() {
        #expect(TopicColor.firstFree(excluding: []) == .tyrianPurple)
        #expect(TopicColor.firstFree(excluding: [.tyrianPurple, .egyptianBlue]) == .cinnabar)
        #expect(TopicColor.firstFree(excluding: [.tyrianPurple, .cinnabar]) == .egyptianBlue)
    }

    @Test("Once all four are taken, none is free")
    func noneFree() {
        #expect(TopicColor.firstFree(excluding: Set(TopicColor.allCases)) == nil)
    }

    @Test(
        "All eight colors differ, in light and in dark",
        arguments: [ColorScheme.light, .dark])
    func colorsDiffer(scheme: ColorScheme) {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let colors = TopicColor.allCases.flatMap { topicColor in
            [false, true].map { isOn in
                Color(topicColor, isDifferentiateWithoutColorOn: isOn).resolve(in: environment)
            }
        }
        #expect(Set(colors).count == 8)
    }

    @Test("Every color has its own dark version")
    func darkVersionsDiffer() {
        var dark = EnvironmentValues()
        dark.colorScheme = .dark
        for topicColor in TopicColor.allCases {
            for isOn in [false, true] {
                let color = Color(topicColor, isDifferentiateWithoutColorOn: isOn)
                #expect(
                    color.resolve(in: EnvironmentValues()) != color.resolve(in: dark),
                    "\(topicColor) with Differentiate Without Color \(isOn ? "on" : "off")")
            }
        }
    }
}
