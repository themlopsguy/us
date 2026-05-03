//
//  QuizChatStore.swift
//  us
//
//  Created by Grant Rosario on 4/25/26.
//

import Foundation
import Combine
import FirebaseFirestore

/// Per-quiz chat store. Created with `@StateObject` inside QuizResultsView
/// so it lives for that screen's lifetime. Subscribes to a Firestore
/// snapshot listener for live updates from both partners; tears it down on
/// `stopListening()` (called from `.onDisappear`).
@MainActor
final class QuizChatStore: ObservableObject {

    @Published private(set) var messages: [QuizChatMessage] = []
    @Published private(set) var errorMessage: String? = nil
    @Published var draft: String = ""

    private let coupleId: String
    private let quizId: String
    private let repo: QuizChatRepository

    private var listener: ListenerRegistration?

    init(
        coupleId: String,
        quizId: String,
        repo: QuizChatRepository = .shared
    ) {
        self.coupleId = coupleId
        self.quizId = quizId
        self.repo = repo
    }

    deinit {
        listener?.remove()
    }

    // MARK: - Lifecycle

    func startListening() {
        // Defensive: if already listening, don't double-subscribe.
        guard listener == nil else { return }
        listener = repo.listenForMessages(coupleId: coupleId, quizId: quizId) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let msgs):
                self.messages = msgs
            case .failure(let error):
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
    }

    // MARK: - Actions

    func send() async {
        let text = draft
        // Optimistically clear the field immediately so typing feels snappy
        // while the write goes out.
        draft = ""
        do {
            try await repo.sendMessage(coupleId: coupleId, quizId: quizId, text: text)
        } catch {
            errorMessage = error.localizedDescription
            // Restore the draft so the user can retry.
            draft = text
        }
    }

    func clearError() {
        errorMessage = nil
    }
}
