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
    case deepTalks
    case photoAnswer
}

/// How a `deepTalks` quiz is answered. Consistent within a quiz — all
/// questions are either multiple choice (with a "Write your own answer"
/// escape hatch to text) or text-only.
enum DeepTalksAnswerStyle: String, Codable, Hashable {
    case multipleChoice
    case textOnly
}

/// A top-level grouping of quizzes (e.g. "Just Starting", "Finances").
struct QuizTopic: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    /// Asset-catalog image name rendered alongside the topic title.
    let icon: String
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
    /// Only meaningful when `category == .deepTalks`. Nil for other categories.
    let answerStyle: DeepTalksAnswerStyle?
    /// Flags quizzes with sexual or mature themes. Currently backend-only.
    let explicit: Bool

    init(
        id: String,
        title: String,
        category: QuizCategory,
        order: Int,
        questions: [QuizQuestion],
        answerStyle: DeepTalksAnswerStyle? = nil,
        explicit: Bool = false
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.order = order
        self.questions = questions
        self.answerStyle = answerStyle
        self.explicit = explicit
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, category, order, questions, answerStyle, explicit
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.category = try c.decode(QuizCategory.self, forKey: .category)
        self.order = try c.decode(Int.self, forKey: .order)
        self.questions = try c.decode([QuizQuestion].self, forKey: .questions)
        self.answerStyle = try c.decodeIfPresent(DeepTalksAnswerStyle.self, forKey: .answerStyle)
        self.explicit = try c.decodeIfPresent(Bool.self, forKey: .explicit) ?? false
    }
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
    /// Preset choices for `deepTalks` multiple-choice questions. The view
    /// appends "Write your own answer" as an additional option — not stored
    /// in JSON. Nil for other categories and for text-only deepTalks quizzes.
    let choices: [String]?
    /// Asset-catalog image names for image-based categories (currently
    /// `thisOrThat`). Nil for other categories.
    let optionAImage: String?
    let optionBImage: String?

    init(
        id: String,
        prompt: String,
        optionA: String? = nil,
        optionB: String? = nil,
        optionAEmoji: String? = nil,
        optionBEmoji: String? = nil,
        choices: [String]? = nil,
        optionAImage: String? = nil,
        optionBImage: String? = nil
    ) {
        self.id = id
        self.prompt = prompt
        self.optionA = optionA
        self.optionB = optionB
        self.optionAEmoji = optionAEmoji
        self.optionBEmoji = optionBEmoji
        self.choices = choices
        self.optionAImage = optionAImage
        self.optionBImage = optionBImage
    }

    private enum CodingKeys: String, CodingKey {
        case id, prompt, optionA, optionB, optionAEmoji, optionBEmoji, choices, optionAImage, optionBImage
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.prompt = try c.decode(String.self, forKey: .prompt)
        self.optionA = try c.decodeIfPresent(String.self, forKey: .optionA)
        self.optionB = try c.decodeIfPresent(String.self, forKey: .optionB)
        self.optionAEmoji = try c.decodeIfPresent(String.self, forKey: .optionAEmoji)
        self.optionBEmoji = try c.decodeIfPresent(String.self, forKey: .optionBEmoji)
        self.choices = try c.decodeIfPresent([String].self, forKey: .choices)
        self.optionAImage = try c.decodeIfPresent(String.self, forKey: .optionAImage)
        self.optionBImage = try c.decodeIfPresent(String.self, forKey: .optionBImage)
    }
}
