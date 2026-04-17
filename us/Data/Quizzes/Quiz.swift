//
//  Quiz.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation

/// Category determines how a quiz's questions are rendered and answered.
/// Stored in the bundled JSON and used by the view layer to pick the
/// right question/result component.
enum QuizCategory: String, Codable, Hashable {
    case wouldYouRather
    case thisOrThat
    case whosMoreLikelyTo
    case agreeOrDisagree
    case neverHaveIEver
}

/// A top-level grouping of quizzes (e.g. "Just Starting", "Finances").
struct QuizTopic: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let emoji: String
    let order: Int
    let quizzes: [Quiz]
}

/// A single quiz belonging to a topic. All questions in a quiz share the
/// same category.
struct Quiz: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let category: QuizCategory
    let order: Int
    let questions: [QuizQuestion]
}

/// A single question inside a quiz. `optionA` / `optionB` are only used by
/// the `wouldYouRather` and `thisOrThat` categories. For `whosMoreLikelyTo`
/// the two options come from the couple's member display names at runtime.
/// `optionAEmoji` / `optionBEmoji` are optional — when present, the UI
/// renders the emoji above the option text in a VStack.
struct QuizQuestion: Codable, Identifiable, Hashable {
    let id: String
    let prompt: String
    let optionA: String?
    let optionB: String?
    let optionAEmoji: String?
    let optionBEmoji: String?
}
