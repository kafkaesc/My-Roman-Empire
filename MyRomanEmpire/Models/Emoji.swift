//
//  Emoji.swift
//  MyRomanEmpire
//

import Foundation

/// An emoji the picker offers, with its name and search keywords from the
/// Unicode CLDR project.
struct Emoji: Decodable, Hashable {
    /// The kinds of emoji the picker suggests at random.
    enum Category: String, Decodable {
        case face, animal, food, activity, object
    }

    let character: String
    /// The emoji's Unicode name, such as "grinning face".
    let name: String
    let keywords: [String]
    /// `nil` for kinds the picker doesn't suggest at random, such as flags.
    let category: Category?
}
