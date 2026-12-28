//
//  BundledFonts.swift
//  MyRomanEmpire
//

import CoreText
import Foundation
import OSLog

/// The font files bundled in `Resources/Fonts`, registered with iOS so
/// `TitleFont` can ask for them by PostScript name.
enum BundledFonts {
    /// Whether the bundled fonts registered with iOS. They register on first
    /// use, so previews and tests have them as well as the app.
    static let isEveryFontRegistered = registerAll()

    /// The files in `Resources/Fonts`. A new font needs its file name here and
    /// its PostScript name in `TitleFont`, which isn't always the same.
    private static let fileNames = [
        "Cinzel-Bold", "Forum-Regular", "Lexend-Bold", "Lexend-Regular", "Lexend-SemiBold",
    ]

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
