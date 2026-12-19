//
//  TitleFont.swift
//  MyRomanEmpire
//

import CoreText
import OSLog
import SwiftUI

/// The font of the page titles, which people will be able to change in
/// Settings.
///
/// Cinzel, the font of the logo, is the default. Forum is for people who'd
/// rather not read titles in all capitals, and Lexend, designed for easier
/// reading, is for people with dyslexia. All three are bundled under the SIL
/// Open Font License, with their licenses beside them in `Resources/Fonts`.
enum TitleFont: String, CaseIterable, Identifiable {
    case cinzel
    case forum
    case lexend

    /// The `UserDefaults` key the choice is saved under.
    static let storageKey = "titleFont"

    var id: Self { self }

    /// The font's name, to show in Settings.
    var name: String {
        switch self {
        case .cinzel: "Cinzel"
        case .forum: "Forum"
        case .lexend: "Lexend"
        }
    }

    /// The font at the large title size, scaling with the user's text size.
    var font: Font {
        _ = Self.isEveryFontRegistered
        return .custom(postScriptName, size: 34, relativeTo: .largeTitle)
    }

    /// The name iOS looks the font up by.
    var postScriptName: String {
        switch self {
        case .cinzel: "Cinzel-Bold"
        case .forum: "Forum"
        case .lexend: "Lexend-Bold"
        }
    }

    /// The font's file in the app bundle, without its extension.
    private var fileName: String {
        switch self {
        case .cinzel: "Cinzel-Bold"
        case .forum: "Forum-Regular"
        case .lexend: "Lexend-Bold"
        }
    }

    // MARK: - Registering

    /// Whether the bundled fonts registered with iOS, which they do the first
    /// time a title asks for its font. Registering here rather than at launch
    /// means previews and tests, which don't start the app, get the fonts too.
    private static let isEveryFontRegistered = registerAll()

    private static func registerAll() -> Bool {
        var isEveryFontRegistered = true
        for titleFont in allCases {
            guard let url = Bundle.main.url(forResource: titleFont.fileName, withExtension: "ttf") else {
                Logger.resources.error("Couldn't find the \(titleFont.name) font file")
                isEveryFontRegistered = false
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                let reason = error.map { ($0.takeRetainedValue() as Error).localizedDescription } ?? "no reason given"
                Logger.resources.error("Couldn't register the \(titleFont.name) font: \(reason)")
                isEveryFontRegistered = false
            }
        }
        return isEveryFontRegistered
    }
}
