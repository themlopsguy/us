//
//  QuizAnswersRepository.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation
import FirebaseFirestore

final class QuizAnswersRepository {

    static let shared = QuizAnswersRepository(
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

    // MARK: - Reads

    /// Fetches all quiz answer docs for a couple in one shot. Quizzes that have
    /// never been started simply have no doc and are absent from the result.
    /// Documents that fail to decode are silently skipped so one bad doc
    /// doesn't block loading all others.
    func fetchAllAnswers(coupleId: String) async throws -> [QuizAnswersDoc] {
        let query = FirestorePaths.quizAnswersCollection(coupleId: coupleId, db: client.db)
        let snapshot = try await query.getDocuments()
        return snapshot.documents.compactMap { doc in
            try? doc.data(as: QuizAnswersDoc.self)
        }
    }

    /// Fetches a single quiz's answer doc. Returns nil if nobody has started it.
    func fetchAnswers(coupleId: String, quizId: String) async throws -> QuizAnswersDoc? {
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)
        let snap = try await ref.getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: QuizAnswersDoc.self)
    }

    // MARK: - Writes

    /// Writes a single answer for the current user, creating the doc and the
    /// user's submission map on first write. Uses dotted merge paths so each
    /// user only touches their own sub-map.
    func writeAnswer(
        coupleId: String,
        quizId: String,
        questionId: String,
        value: String
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)

        let snap = try await ref.getDocument()
        let hasMySubmission: Bool = {
            guard let data = snap.data(),
                  let subs = data["submissions"] as? [String: Any] else { return false }
            return subs[uid] != nil
        }()

        if hasMySubmission {
            // Already scaffolded — just write the answer.
            try await ref.updateData([
                "submissions.\(uid).answers.\(questionId)": value
            ])
        } else {
            // Scaffold this user's full submission (works whether the doc
            // exists from the partner's write or doesn't exist at all).
            try await client.set(ref, [
                "quizId": quizId,
                "submissions": [
                    uid: [
                        "answers": [questionId: value],
                        "startedAt": Date(),
                        "completedAt": NSNull()
                    ]
                ]
            ], merge: true)
        }
    }

    /// Marks the current user's submission as complete.
    func markCompleted(coupleId: String, quizId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)

        try await ref.updateData([
            "submissions.\(uid).completedAt": Date()
        ])
    }

    /// Deletes the entire quiz answer doc (both submissions). Used by couple-cleanup.
    func deleteAnswers(coupleId: String, quizId: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)
        try await ref.delete()
    }
}
