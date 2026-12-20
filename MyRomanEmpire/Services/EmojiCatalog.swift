//
//  EmojiCatalog.swift
//  MyRomanEmpire
//

import Foundation
import OSLog

/// The emoji the picker offers, searchable by name and keyword like the iOS
/// emoji keyboard.
///
/// The bundled list, `Emoji.json`, is built by `Scripts/GenerateEmojiData.swift`
/// from Unicode's emoji list and the Unicode CLDR project's keywords.
struct EmojiCatalog {
    /// The bundled emoji, loaded on first use. If the list can't be read,
    /// it's empty, and the picker still offers its featured row and typed
    /// emoji.
    static let bundled = loadBundled()

    private let entries: [Entry]

    init(_ emoji: [Emoji]) {
        entries = emoji.map { Entry($0) }
    }

    var allEmoji: [Emoji] { entries.map(\.emoji) }

    /// The emoji matching `query`, best first.
    ///
    /// A query with emoji in it, typed from the emoji keyboard, finds exactly
    /// those emoji, including ones not in the catalog, such as skin-tone
    /// variants. Otherwise every word of the query has to begin a word of an
    /// emoji's name or keywords, ignoring case and accents.
    func search(_ query: String) -> [String] {
        let typedEmoji = query.filter(\.isEmoji).map(String.init)
        if !typedEmoji.isEmpty {
            var seen: Set<String> = []
            return typedEmoji.filter { seen.insert($0).inserted }
        }
        let phrase = Self.normalized(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let queryWords = Self.words(in: phrase)
        guard !queryWords.isEmpty else { return [] }
        return entries.enumerated()
            .compactMap { index, entry in
                entry.rank(for: phrase, words: queryWords).map {
                    (rank: $0, index: index, character: entry.emoji.character)
                }
            }
            .sorted { ($0.rank, $0.index) < ($1.rank, $1.index) }
            .map(\.character)
    }

    /// `count` different emoji picked at random from the faces, animals, food,
    /// activities and objects, leaving out `excluded`.
    func randomSuggestions(count: Int, excluding excluded: Set<String>) -> [String] {
        let pool =
            entries
            .map(\.emoji)
            .filter { $0.category != nil && !excluded.contains($0.character) }
            .map(\.character)
        return Array(pool.shuffled().prefix(count))
    }

    // MARK: - Matching

    /// Lowercased and without accents, so "Café" finds "cafe".
    nonisolated private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    /// The words in `text`, normalized. Punctuation separates words, so
    /// "t-shirt" is "t" and "shirt".
    nonisolated private static func words(in text: String) -> [String] {
        normalized(text)
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// An emoji with its name and keywords prepared for matching.
    private struct Entry {
        let emoji: Emoji
        let name: String
        let nameWords: [String]
        let keywords: Set<String>
        /// Every word of the name and keywords.
        let words: [String]

        init(_ emoji: Emoji) {
            self.emoji = emoji
            name = EmojiCatalog.normalized(emoji.name)
            nameWords = EmojiCatalog.words(in: emoji.name)
            keywords = Set(emoji.keywords.map(EmojiCatalog.normalized))
            words = nameWords + emoji.keywords.flatMap(EmojiCatalog.words)
        }

        /// How well this emoji matches a query, lower being better, or `nil`
        /// if it doesn't. `phrase` is the whole normalized query, and `words`
        /// its words.
        ///
        /// Whole words rank above partial ones, so "car" finds 🚗 (keyword
        /// "car") before 🥕 carrot. Among whole words, names rank above
        /// keywords, and a name that starts or ends with the query ranks above
        /// one with it in the middle, since that's usually what the emoji is:
        /// "heart" finds "red heart" before "smiling face with heart-eyes".
        func rank(for phrase: String, words queryWords: [String]) -> Int? {
            guard queryWords.allSatisfy({ word in words.contains { $0.hasPrefix(word) } }) else {
                return nil
            }
            if name == phrase { return 0 }
            if nameWords.starts(with: queryWords) { return 1 }
            let isInName = queryWords.allSatisfy(nameWords.contains)
            if isInName && nameWords.last == queryWords.last { return 2 }
            if isInName { return 3 }
            if keywords.contains(phrase) { return 4 }
            if queryWords.allSatisfy({ word in nameWords.contains { $0.hasPrefix(word) } }) {
                return 5
            }
            return 6
        }
    }

    // MARK: - Loading

    private static func loadBundled() -> EmojiCatalog {
        do {
            guard let url = Bundle.main.url(forResource: "Emoji", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            let emoji = try JSONDecoder().decode([Emoji].self, from: Data(contentsOf: url))
            return EmojiCatalog(emoji)
        } catch {
            Logger.resources.error("Couldn't load the emoji list: \(error)")
            return EmojiCatalog([])
        }
    }
}

private extension Character {
    /// Whether this is an emoji, such as 🍕, 🏛️ or 👍🏽. Digits and symbols
    /// with emoji forms, such as "1" or "©", count only with the emoji style
    /// added.
    var isEmoji: Bool {
        guard let first = unicodeScalars.first else { return false }
        return first.properties.isEmojiPresentation
            || (first.properties.isEmoji && unicodeScalars.count > 1)
    }
}
