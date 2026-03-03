//
//  CoupleQuizRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class CoupleQuizRepository {

    static let shared = CoupleQuizRepository(
        authProvider: FirebaseAuthProvider(),
        client: FirestoreClient()
    )

    private let authProvider: AuthProviding
    private let client: FirestoreClient

    init(authProvider: AuthProviding, client: FirestoreClient) {
        self.authProvider = authProvider
        self.client = client
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw FirestoreServiceError.notSignedIn
        }
        return uid
    }

    // MARK: - Select / Unselect

    /// Adds a selection doc. You can allow duplicates or prevent them later;
    /// for now we’ll prevent duplicates by using questionId as documentId.
    func selectQuestion(coupleId: String, questionId: String, note: String? = nil) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.selectedQuizQuestionDoc(
            coupleId: coupleId,
            selectionId: questionId, // using questionId as stable doc id prevents duplicates
            db: client.db
        )

        let selection = SelectedQuizQuestion(
            id: nil,
            questionId: questionId,
            selectedAt: Date(),
            selectedBy: uid,
            note: note
        )

        try client.set(ref, selection, merge: true)
    }

    func unselectQuestion(coupleId: String, questionId: String) async throws {
        let ref = FirestorePaths.selectedQuizQuestionDoc(
            coupleId: coupleId,
            selectionId: questionId,
            db: client.db
        )
        try await ref.delete()
    }

    func fetchSelectedQuestions(coupleId: String, limit: Int = 500) async throws -> [SelectedQuizQuestion] {
        let query = FirestorePaths.selectedQuizQuestionsCollection(coupleId: coupleId, db: client.db)
            .order(by: "selectedAt", descending: true)
            .limit(to: limit)

        return try await client.getMany(query, as: SelectedQuizQuestion.self)
    }

    @discardableResult
    func listenSelectedQuestions(
        coupleId: String,
        limit: Int = 500,
        onChange: @escaping @MainActor (Result<[SelectedQuizQuestion], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.selectedQuizQuestionsCollection(coupleId: coupleId, db: client.db)
            .order(by: "selectedAt", descending: true)
            .limit(to: limit)

        return client.listenMany(query, as: SelectedQuizQuestion.self, onChange: onChange)
    }

    // MARK: - Active question (for widget)

    func setActiveQuestion(coupleId: String, questionId: String?) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizStateDoc(coupleId: coupleId, db: client.db)

        // allow clearing by passing nil
        let now = Date()

        try await client.set(ref, [
            "activeQuestionId": questionId ?? NSNull(),
            "setAt": questionId == nil ? NSNull() : Timestamp(date: now),
            "setBy": questionId == nil ? NSNull() : uid
        ], merge: true)
    }

    func fetchQuizState(coupleId: String) async throws -> QuizState {
        let ref = FirestorePaths.quizStateDoc(coupleId: coupleId, db: client.db)
        // If it doesn't exist yet, return empty state
        let snap = try await ref.getDocument()
        guard snap.exists else {
            return QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)
        }
        return try snap.data(as: QuizState.self)
    }

    @discardableResult
    func listenQuizState(
        coupleId: String,
        onChange: @escaping @MainActor (Result<QuizState, Error>) -> Void
    ) -> ListenerRegistration {
        let ref = FirestorePaths.quizStateDoc(coupleId: coupleId, db: client.db)

        return client.listen(ref, as: QuizState.self) { result in
            switch result {
            case .success(let state):
                // If the doc doesn't exist yet, treat as empty state
                let resolved = state ?? QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)
                onChange(.success(resolved))

            case .failure(let error):
                onChange(.failure(error))
            }
        }
    }

}

