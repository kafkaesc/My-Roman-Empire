//
//  TitleFont.swift
//  MyRomanEmpire
//

import CoreText
import OSLog
import SwiftUI

/// The page titles' font, chosen in Settings.
///
/// Cinzel, the logo's font, is the default. Forum is for people who'd rather
/// not read titles in all capitals. Lexend, designed for easier reading,
/// is for people with dyslexia or otherwise want a more accessible font.
/// Choosing Lexend sets the rest of the app's text too. All three are bundled
/// under the SIL Open Font License, with their licenses in `Resources/Fonts`.
enum TitleFont: String, CaseIterable, Identifiable {
    case cinzel
    case forum
    case lexend

    /// The `UserDefaults` key the choice is saved under.
    static let storageKey = "titleFont"
    static let standard = TitleFont.cinzel

    var id: Self { self }

    var name: String {
        switch self {
        case .cinzel: "Cinzel"
        case .forum: "Forum"
        case .lexend: "Lexend"
        }
    }

    /// The choice's title in Settings, shown in the font itself.
    var title: String {
        switch self {
        case .cinzel: "Classic"
        case .forum: "Proper Casing"
        case .lexend: "Dyslexic Friendly"
        }
    }

    /// What sets the font apart, to show after its name in Settings.
    var summary: String {
        switch self {
        case .cinzel: "The standard font for the logo and titles"
        case .forum: "Roman letters with true upper and lower case"
        case .lexend: "Designed and tested for easier reading"
        }
    }

    /// Whether the font reaches past the titles, to show under its summary.
    var textNote: String {
        isUsedForText ? "Used for all app text" : "Used for titles only"
    }

    /// Who made the font, from its license, to credit in About.
    var credit: String {
        switch self {
        case .cinzel: "Natanael Gama and the Cinzel Project Authors"
        case .forum: "Denis Masharov"
        case .lexend: "The Lexend Project Authors"
        }
    }

    /// The font at the large title size, scaling with the user's text size.
    var font: Font {
        font(size: 34, relativeTo: .largeTitle)
    }

    /// The font at `size`, scaling with the user's text size like `style`.
    func font(size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        _ = Self.isEveryFontRegistered
        return .custom(postScriptName, size: size, relativeTo: style)
    }

    /// The name iOS looks the font up by, which isn't always its file's name.
    var postScriptName: String {
        switch self {
        case .cinzel: "Cinzel-Bold"
        case .forum: "Forum"
        case .lexend: "Lexend-Bold"
        }
    }

    // MARK: - Text

    /// Whether the rest of the app's text is set in this font too. Only
    /// Lexend's is, as it's made for reading at any size. Cinzel and Forum are
    /// for titles.
    var isUsedForText: Bool { self == .lexend }

    /// Lexend at `style`'s size, scaling with it, or `nil` when text is in the
    /// system font. `isBoldTextOn` sets Lexend a weight heavier, as Bold Text
    /// does the system font by itself.
    func textFont(_ style: Font.TextStyle, weight: Font.Weight? = nil, isBoldTextOn: Bool = false)
        -> Font?
    {
        guard isUsedForText else { return nil }
        _ = Self.isEveryFontRegistered
        let name = Self.lexendName(for: weight ?? style.weight, isBoldTextOn: isBoldTextOn)
        return .custom(name, size: style.size, relativeTo: style)
    }

    /// The bundled Lexend weight nearest `weight`, or with Bold Text on, the
    /// next one heavier, up to Bold.
    static func lexendName(for weight: Font.Weight, isBoldTextOn: Bool = false) -> String {
        switch weight {
        case .bold, .heavy, .black: "Lexend-Bold"
        case .medium, .semibold: isBoldTextOn ? "Lexend-Bold" : "Lexend-SemiBold"
        default: isBoldTextOn ? "Lexend-SemiBold" : "Lexend-Regular"
        }
    }

    // MARK: - Registering

    private static let fileNames = [
        "Cinzel-Bold", "Forum-Regular", "Lexend-Bold", "Lexend-Regular", "Lexend-SemiBold",
    ]

    /// Whether the bundled fonts registered with iOS. They register on first
    /// use, so previews and tests have them as well as the app.
    private static let isEveryFontRegistered = registerAll()

    private static func registerAll() -> Bool {
        var isEveryFontRegistered = true
        for fileName in fileNames {
            guard let url = Bundle.main.url(forResource: fileName, withExtension: "ttf") else {
                Logger.resources.error("Couldn't find the \(fileName) font file")
                isEveryFontRegistered = false
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                let reason =
                    error.map { ($0.takeRetainedValue() as Error).localizedDescription }
                    ?? "no reason given"
                Logger.resources.error("Couldn't register the \(fileName) font: \(reason)")
                isEveryFontRegistered = false
            }
        }
        return isEveryFontRegistered
    }
}

extension EnvironmentValues {
    /// The title font chosen in Settings, set here by `RootView` from the
    /// saved choice. Only the Font screen, which changes it, reads storage
    /// itself.
    @Entry var titleFont = TitleFont.standard
}

private extension Font.TextStyle {
    /// The system font's size for the style at the default text size, which
    /// custom fonts scale from with the user's text size.
    var size: CGFloat {
        switch self {
        case .extraLargeTitle2: 28
        case .extraLargeTitle: 36
        case .largeTitle: 34
        case .title: 28
        case .title2: 22
        case .title3: 20
        case .headline: 17
        case .body: 17
        case .callout: 16
        case .subheadline: 15
        case .footnote: 13
        case .caption: 12
        case .caption2: 11
        @unknown default: 17
        }
    }

    /// The style's own weight: semibold for headlines, regular otherwise.
    var weight: Font.Weight {
        if self == .headline { return .semibold }
        return .regular
    }
}
