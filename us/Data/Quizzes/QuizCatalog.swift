//
//  QuizCatalog.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation

/// In-memory catalog of all bundled quiz content. Decoded once from
/// `quizzes.json` in the app bundle on first access.
final class QuizCatalog {

    static let shared = QuizCatalog()

    private let root: Root

    private struct Root: Decodable {
        let topics: [QuizTopic]
    }

    private init() {
        self.root = Self.loadFromBundle()
    }

    // MARK: - Public API

    var topics: [QuizTopic] {
        root.topics.sorted { $0.order < $1.order }
    }

    func topic(id: String) -> QuizTopic? {
        root.topics.first(where: { $0.id == id })
    }

    /// Returns the topic containing the given quiz id, if any.
    func topic(containingQuizId quizId: String) -> QuizTopic? {
        root.topics.first(where: { topic in
            topic.quizzes.contains(where: { $0.id == quizId })
        })
    }

    func quiz(id: String) -> Quiz? {
        for topic in root.topics {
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

    private static func loadFromBundle() -> Root {
        guard let url = Bundle.main.url(forResource: "quizzes", withExtension: "json") else {
            assertionFailure("quizzes.json not found in app bundle")
            return Root(topics: [])
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(Root.self, from: data)
        } catch {
            assertionFailure("Failed to decode quizzes.json: \(error)")
            return Root(topics: [])
        }
    }
}
