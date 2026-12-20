//
//  GenerateEmojiData.swift
//  MyRomanEmpire
//
//  Builds MyRomanEmpire/Resources/Emoji.json, the emoji the picker offers,
//  from Unicode data:
//
//  - The emoji list, in order, with each emoji's name (emoji-test.txt).
//  - English keywords from the Unicode CLDR project, for search.
//
//  Both are under the Unicode License v3, which is saved next to the data as
//  LICENSE-Unicode.txt.
//
//  Run from the repository root:
//
//      swift Scripts/GenerateEmojiData.swift
//
//  Skin-tone variants are left out, as in the iOS emoji keyboard's search.
//  To add newer emoji once the app's minimum iOS version can draw them, raise
//  `emojiVersion` and run it again.
//

import Foundation

/// The newest emoji version that iOS 26.5, the app's minimum, can draw.
let emojiVersion = "17.0.0"
let cldrVersion = "49.0.0"

// The force unwraps below are on fixed addresses and code points. A typo in
// one should stop the script right there.
let emojiListURL = URL(
    string: "https://www.unicode.org/Public/\(emojiVersion)/emoji/emoji-test.txt")!
let cldrBaseURL = "https://raw.githubusercontent.com/unicode-org/cldr-json/\(cldrVersion)/cldr-json"
let keywordsURL = URL(
    string: "\(cldrBaseURL)/cldr-annotations-full/annotations/en/annotations.json")!
let derivedKeywordsURL = URL(
    string: "\(cldrBaseURL)/cldr-annotations-derived-full/annotationsDerived/en/annotations.json")!
let licenseURL = URL(string: "https://www.unicode.org/license.txt")!

let resources = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "MyRomanEmpire/Resources")

struct Emoji: Encodable {
    let character: String
    let name: String
    let keywords: [String]
    /// Set only for the kinds of emoji the picker suggests at random.
    let category: String?
}

func download(_ url: URL) throws -> Data {
    print("Downloading \(url.absoluteString)")
    return try Data(contentsOf: url)
}

/// CLDR's keywords for each emoji, keyed by the emoji without variation
/// selectors, the way CLDR writes them.
func keywords(from data: Data, section: String) throws -> [String: [String]] {
    let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let annotations =
        (root?[section] as? [String: Any])?["annotations"] as? [String: [String: [String]]]
    guard let annotations else { throw GeneratorError.unexpectedFormat(section) }
    return annotations.compactMapValues { $0["default"] }
}

/// The picker's random row draws from faces, animals, food, activities and
/// objects.
func category(group: String, subgroup: String) -> String? {
    switch group {
    case "Smileys & Emotion" where subgroup.contains("face"): "face"
    case "Animals & Nature" where subgroup.hasPrefix("animal-"): "animal"
    case "Food & Drink": "food"
    case "Activities": "activity"
    case "Objects": "object"
    default: nil
    }
}

enum GeneratorError: Error {
    case unexpectedFormat(String)
    case missingKeywords(String)
}

let skinTones = Set((0x1F3FB...0x1F3FF).compactMap(Unicode.Scalar.init))
let variationSelector = Unicode.Scalar(0xFE0F)!

let emojiList = String(decoding: try download(emojiListURL), as: UTF8.self)
let cldrKeywords = try keywords(from: try download(keywordsURL), section: "annotations")
    .merging(try keywords(from: try download(derivedKeywordsURL), section: "annotationsDerived")) {
        main, _ in main
    }

var emoji: [Emoji] = []
var group = ""
var subgroup = ""
for line in emojiList.split(separator: "\n") {
    if line.hasPrefix("# group:") {
        group = line.dropFirst("# group:".count).trimmingCharacters(in: .whitespaces)
    } else if line.hasPrefix("# subgroup:") {
        subgroup = line.dropFirst("# subgroup:".count).trimmingCharacters(in: .whitespaces)
    } else if line.contains("; fully-qualified"), group != "Component" {
        // For example: 1F355 ; fully-qualified # 🍕 E0.6 pizza
        let codePoints = line.prefix { $0 != ";" }.split(separator: " ")
        let scalars = codePoints.compactMap { UInt32($0, radix: 16).flatMap(Unicode.Scalar.init) }
        guard !scalars.contains(where: skinTones.contains) else { continue }
        var character = String.UnicodeScalarView()
        character.append(contentsOf: scalars)
        let comment = line.split(separator: "#", maxSplits: 1)[1]
        let name = comment.split(separator: " ", maxSplits: 2)[2].trimmingCharacters(
            in: .whitespaces)
        var cldrKey = String.UnicodeScalarView()
        cldrKey.append(contentsOf: scalars.filter { $0 != variationSelector })
        guard let keywords = cldrKeywords[String(cldrKey)] else {
            throw GeneratorError.missingKeywords(name)
        }
        emoji.append(
            Emoji(
                character: String(character),
                name: name,
                keywords: keywords,
                category: category(group: group, subgroup: subgroup)
            ))
    }
}

// One emoji per line, so a regenerated file diffs cleanly.
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
let lines = try emoji.map { String(decoding: try encoder.encode($0), as: UTF8.self) }
let json = "[\n" + lines.joined(separator: ",\n") + "\n]\n"

try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
try json.write(to: resources.appending(path: "Emoji.json"), atomically: true, encoding: .utf8)
try download(licenseURL).write(to: resources.appending(path: "LICENSE-Unicode.txt"))
print("Wrote \(emoji.count) emoji to \(resources.path)")
