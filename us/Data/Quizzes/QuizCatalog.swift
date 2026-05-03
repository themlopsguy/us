//
//  QuizCatalog.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation

/// In-memory catalog of all bundled quiz content. Each topic lives in its
/// own JSON file under `Resources/Quizzes/topics/`. Decoded once on first
/// access.
final class QuizCatalog {

    static let shared = QuizCatalog()

    private let allTopics: [QuizTopic]

    private init() {
        self.allTopics = Self.loadFromBundle()
    }

    // MARK: - Public API

    var topics: [QuizTopic] {
        allTopics.sorted { $0.order < $1.order }
    }

    func topic(id: String) -> QuizTopic? {
        allTopics.first(where: { $0.id == id })
    }

    /// Returns the topic containing the given quiz id, if any.
    func topic(containingQuizId quizId: String) -> QuizTopic? {
        allTopics.first(where: { topic in
            topic.quizzes.contains(where: { $0.id == quizId })
        })
    }

    func quiz(id: String) -> Quiz? {
        for topic in allTopics {
            if let q = topic.quizzes.first(where: { $0.id == id }) {
                return q
            }
        }
        return nil
    }

    func question(quizId: String, questionId: String) -> QuizQuestion? {
        quiz(id: quizId)?.questions.first(where: { $0.id == questionId })
    }

    /// Flat list of every quiz in the catalog, sorted by topic order then quiz order.
    var allQuizzes: [Quiz] {
        topics.flatMap { topic in
            topic.quizzes.sorted { $0.order < $1.order }
        }
    }

    // MARK: - Loading

    /// Bundled topic JSON file names (without extension). Adding a new
    /// topic = create the file under `Resources/Quizzes/topics/` and add
    /// its name here.
    private static let topicFileNames: [String] = [
        "basics",
        "the_two_of_us",
        "meaning_and_purpose",
        "money_matters",
        "the_you_files",
        "home_and_habits",
        "away_we_go",
        "personal_passions",
        "work_mode",
        "food_and_flavor",
        "off_the_wall",
    ]

    private static func loadFromBundle() -> [QuizTopic] {
        let decoder = JSONDecoder()
        var topics: [QuizTopic] = []

        for name in topicFileNames {
            guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
                assertionFailure("Quiz topic resource not found: \(name).json")
                continue
            }
            do {
                let data = try Data(contentsOf: url)
                let topic = try decoder.decode(QuizTopic.self, from: data)
                topics.append(topic)
            } catch {
                assertionFailure("Failed to decode \(name).json: \(error)")
            }
        }

        return topics
    }
}
