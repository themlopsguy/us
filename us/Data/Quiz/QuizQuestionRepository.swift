//
//  QuizQuestionRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class QuizQuestionRepository {

    static let shared = QuizQuestionRepository(client: FirestoreClient())

    private let client: FirestoreClient
    init(client: FirestoreClient) {
        self.client = client
    }

    func fetchActiveQuestions(limit: Int = 500) async throws -> [QuizQuestion] {
        let query = FirestorePaths.quizQuestionsCollection(db: client.db)
            .whereField("isActive", isEqualTo: true)
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return try await client.getMany(query, as: QuizQuestion.self)
    }

    @discardableResult
    func listenActiveQuestions(
        limit: Int = 500,
        onChange: @escaping @MainActor (Result<[QuizQuestion], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.quizQuestionsCollection(db: client.db)
            .whereField("isActive", isEqualTo: true)
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return client.listenMany(query, as: QuizQuestion.self, onChange: onChange)
    }
}

