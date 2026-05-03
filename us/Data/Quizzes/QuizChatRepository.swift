//
//  QuizChatRepository.swift
//  us
//
//  Created by Grant Rosario on 4/25/26.
//

import Foundation
import FirebaseFirestore

/// Per-couple chat thread for a single quiz. Messages live at
/// `couples/{coupleId}/quizChats/{quizId}/messages/{messageId}` and are
/// streamed live via a snapshot listener.
final class QuizChatRepository {

    static let shared = QuizChatRepository(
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

    /// Subscribes to message changes ordered oldest-first. Caller is
    /// responsible for removing the returned listener when finished.
    @discardableResult
    func listenForMessages(
        coupleId: String,
        quizId: String,
        onChange: @escaping @MainActor (Result<[QuizChatMessage], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths
            .quizChatMessagesCollection(coupleId: coupleId, quizId: quizId, db: client.db)
            .order(by: "createdAt", descending: false)
        return client.listenMany(query, as: QuizChatMessage.self, onChange: onChange)
    }

    /// Sends a chat message from the current user. Trims whitespace and
    /// silently no-ops if the result is empty.
    func sendMessage(coupleId: String, quizId: String, text: String) async throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let uid = try requireUID()
        let ref = FirestorePaths
            .quizChatMessagesCollection(coupleId: coupleId, quizId: quizId, db: client.db)
            .document()

        try await ref.setData([
            "senderUID": uid,
            "text": trimmed,
            "createdAt": FieldValue.serverTimestamp()
        ])
    }
}
