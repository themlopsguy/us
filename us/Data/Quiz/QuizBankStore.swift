//
//  QuizBankStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class QuizBankStore: ObservableObject {

    @Published private(set) var questions: [QuizQuestion] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(sessionStore: SessionStore) {
        self.sessionStore = sessionStore
        bind()
    }

    deinit { stop() }

    private func bind() {
        // Start/stop based on auth
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil {
                    self.reset()
                } else {
                    self.start()
                }
            }
            .store(in: &cancellables)
    }

    private func start() {
        if listener != nil { return }

        isLoading = true
        errorMessage = nil

        let query = FirestorePaths.quizQuestionsCollection(db: firestore.db)
            .whereField("isActive", isEqualTo: true)
            .order(by: "updatedAt", descending: true)
            .limit(to: 1000)

        listener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }

                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }

                guard let snap else {
                    self.questions = []
                    self.isLoading = false
                    return
                }

                do {
                    self.questions = try snap.documents.map { doc in
                        var q = try doc.data(as: QuizQuestion.self)
                        q.id = doc.documentID
                        return q
                    }
                    self.isLoading = false
                } catch {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private nonisolated func stop() {
        listener?.remove()
        listener = nil
    }

    private func reset() {
        stop()
        questions = []
        isLoading = false
        errorMessage = nil
    }
}

