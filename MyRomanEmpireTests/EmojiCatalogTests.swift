//
//  EmojiCatalogTests.swift
//  MyRomanEmpireTests
//

import Foundation
import Testing

@testable import MyRomanEmpire

/// `EmojiCatalog` is main-actor isolated, like the rest of the app.
@MainActor
struct EmojiCatalogTests {
    /// A small catalog in Unicode's order, so ranking doesn't depend on the
    /// bundled data.
    private let catalog = EmojiCatalog([
        Emoji(character: "🐾", name: "paw prints", keywords: ["dog", "feet", "paw"], category: nil),
        Emoji(
            character: "😍", name: "smiling face with heart-eyes",
            keywords: ["eye", "face", "love", "smile"], category: .face),
        Emoji(character: "❤️", name: "red heart", keywords: ["heart", "love"], category: nil),
        Emoji(
            character: "🐶", name: "dog face", keywords: ["dog", "pet", "puppy"], category: .animal),
        Emoji(character: "🐕", name: "dog", keywords: ["pet"], category: .animal),
        Emoji(
            character: "🌭", name: "hot dog", keywords: ["frankfurter", "sausage"], category: .food),
        Emoji(
            character: "☕", name: "hot beverage", keywords: ["café", "coffee", "drink"],
            category: .food),
        Emoji(
            character: "👕", name: "t-shirt", keywords: ["clothing", "shirt", "tshirt"],
            category: .object),
        Emoji(character: "🇮🇹", name: "flag: Italy", keywords: ["flag"], category: nil),
        Emoji(character: "🥕", name: "carrot", keywords: ["vegetable"], category: nil),
        Emoji(character: "🚗", name: "automobile", keywords: ["car"], category: nil),
    ])

    // MARK: - Keyword search

    @Test("An exact name comes first, then names starting with the query, then names ending in it")
    func ranksNamesFirst() {
        #expect(catalog.search("dog").prefix(3) == ["🐕", "🐶", "🌭"])
    }

    @Test("A name ending in the query comes before one that only contains it")
    func ranksNameEndingFirst() {
        #expect(catalog.search("heart") == ["❤️", "😍"])
    }

    @Test("Matches on names come before matches on keywords, even earlier in Unicode's order")
    func ranksNamesBeforeKeywords() {
        #expect(catalog.search("dog") == ["🐕", "🐶", "🌭", "🐾"])
    }

    @Test("Whole words come before partial ones")
    func ranksWholeWordsFirst() {
        #expect(catalog.search("car") == ["🚗", "🥕"])
    }

    @Test("Equal matches keep Unicode's order")
    func keepsUnicodeOrder() {
        #expect(catalog.search("pet") == ["🐶", "🐕"])
    }

    @Test("Each word of the query can begin any word of the name or keywords")
    func matchesWordPrefixes() {
        #expect(catalog.search("ho bev") == ["☕"])
        #expect(catalog.search("fla ita") == ["🇮🇹"])
        #expect(catalog.search("puppy hot").isEmpty)
    }

    @Test(
        "Ignores case, accents and punctuation",
        arguments: [
            ("HOT DOG", "🌭"),
            ("cafe", "☕"),
            ("t-shirt", "👕"),
            ("T Shirt", "👕"),
            ("  italy ", "🇮🇹"),
        ]
    )
    func ignoresCaseAndAccents(query: String, expected: String) {
        #expect(catalog.search(query).first == expected)
    }

    @Test("A blank query finds nothing", arguments: ["", "   ", "-"])
    func blankQuery(query: String) {
        #expect(catalog.search(query).isEmpty)
    }

    // MARK: - Typed emoji

    @Test("Typed emoji find exactly those emoji, in order, once each")
    func typedEmoji() {
        #expect(catalog.search("🐕") == ["🐕"])
        #expect(catalog.search("🌭🐕🌭") == ["🌭", "🐕"])
    }

    @Test("Typed emoji are found even when they aren't in the catalog")
    func typedEmojiOutsideCatalog() {
        #expect(catalog.search("👍🏽") == ["👍🏽"])
        #expect(catalog.search("🏛️") == ["🏛️"])
    }

    @Test("Digits and symbols that can be shown as emoji still search as text")
    func digitsAreText() {
        #expect(catalog.search("1").isEmpty)
        #expect(catalog.search("#").isEmpty)
    }

    // MARK: - Random suggestions

    @Test(
        "Random suggestions are different, from the suggested kinds, and leave out excluded emoji")
    func randomSuggestions() {
        let suggestions = catalog.randomSuggestions(count: 4, excluding: ["🐕"])
        let pool: Set = ["😍", "🐶", "🌭", "☕", "👕"]

        #expect(suggestions.count == 4)
        #expect(Set(suggestions).count == 4)
        #expect(Set(suggestions).isSubset(of: pool))
    }

    @Test("Random suggestions stop at the size of the pool")
    func randomSuggestionsSmallPool() {
        #expect(catalog.randomSuggestions(count: 20, excluding: []).count == 6)
    }

    // MARK: - Bundled list

    @Test("The bundled list loads, with names and keywords for every emoji")
    func bundledListLoads() {
        let emoji = EmojiCatalog.bundled.allEmoji

        #expect(emoji.count > 1_800)
        #expect(emoji.allSatisfy { !$0.name.isEmpty && !$0.keywords.isEmpty })
        #expect(emoji.contains { $0.character == TopicDraft.defaultEmoji })
    }

    @Test("The bundled list leaves out skin-tone variants")
    func bundledListHasNoSkinTones() {
        let skinTones = Set((0x1F3FB...0x1F3FF).compactMap(Unicode.Scalar.init))

        #expect(
            !EmojiCatalog.bundled.allEmoji.contains {
                $0.character.unicodeScalars.contains(where: skinTones.contains)
            })
    }

    @Test("The bundled list finds pizza")
    func bundledSearch() {
        #expect(EmojiCatalog.bundled.search("pizza").first == "🍕")
    }
}
