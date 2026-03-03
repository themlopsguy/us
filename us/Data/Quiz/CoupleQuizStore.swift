//
//  CoupleQuizStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class CoupleQuizStore: ObservableObject {

    @Published private(set) var selected: [SelectedQuizQuestion] = []
    @Published private(set) var state: QuizState = QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)

    @Published private(set) var isLoadingSelected: Bool = false
    @Published private(set) var isLoadingState: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: CoupleQuizRepository
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil

    private nonisolated(unsafe) var selectedListener: ListenerRegistration?
    private nonisolated(unsafe) var stateListener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: CoupleQuizRepository = .shared
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
        bind()
    }

    deinit {
        Task { @MainActor in
            self.stopAll()
        }
    }

    private func bind() {
        // Clear on sign-out
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil { self.reset() }
            }
            .store(in: &cancellables)

        // Follow couple changes
        coupleStore.$couple
            .map { _ in self.coupleStore.coupleId }
            .removeDuplicates()
            .sink { [weak self] coupleId in
                guard let self else { return }
                self.handleCoupleChange(coupleId)
            }
            .store(in: &cancellables)
    }

    private func handleCoupleChange(_ coupleId: String?) {
        let normalized = coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let cid = normalized, !cid.isEmpty else {
            reset()
            return
        }
        if lastCoupleId == cid, (selectedListener != nil || stateListener != nil) { return }

        errorMessage = nil
        lastCoupleId = cid
        startSelectedListener(coupleId: cid)
        startStateListener(coupleId: cid)
    }

    // MARK: - Listeners

    private func startSelectedListener(coupleId: String) {
        stopSelectedListener()
        isLoadingSelected = true

        let query = FirestorePaths
            .selectedQuizQuestionsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "selectedAt", descending: true)
            .limit(to: 1000)

        selectedListener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }

                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoadingSelected = false
                    return
                }

                guard let snap else {
                    self.selected = []
                    self.isLoadingSelected = false
                    return
                }

                do {
                    self.selected = try snap.documents.map { doc in
                        var s = try doc.data(as: SelectedQuizQuestion.self)
                        s.id = doc.documentID
                        return s
                    }
                    self.isLoadingSelected = false
                } catch {
                    self.errorMessage = error.localizedDescription
                    self.isLoadingSelected = false
                }
            }
        }
    }

    private func startStateListener(coupleId: String) {
        stopStateListener()
        isLoadingState = true

        let ref = FirestorePaths.quizStateDoc(coupleId: coupleId, db: firestore.db)
        stateListener = ref.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }

                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoadingState = false
                    return
                }

                guard let snap else {
                    self.state = QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)
                    self.isLoadingState = false
                    return
                }

                do {
                    if snap.exists {
                        self.state = try snap.data(as: QuizState.self)
                    } else {
                        self.state = QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)
                    }
                    self.isLoadingState = false
                } catch {
                    self.errorMessage = error.localizedDescription
                    self.isLoadingState = false
                }
            }
        }
    }

    private nonisolated func stopSelectedListener() {
        selectedListener?.remove()
        selectedListener = nil
    }

    private nonisolated func stopStateListener() {
        stateListener?.remove()
        stateListener = nil
    }

    private func stopAll() {
        stopSelectedListener()
        stopStateListener()
    }

    private func reset() {
        stopAll()
        selected = []
        state = QuizState(activeQuestionId: nil, setAt: nil, setBy: nil)
        isLoadingSelected = false
        isLoadingState = false
        lastCoupleId = nil
        errorMessage = nil
    }

    // MARK: - Actions (UI calls)

    func select(questionId: String, note: String? = nil) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            try await repo.selectQuestion(coupleId: coupleId, questionId: questionId, note: note)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func unselect(questionId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            try await repo.unselectQuestion(coupleId: coupleId, questionId: questionId)
            // Optional: if the active question was removed, clear it
            if state.activeQuestionId == questionId {
                try await repo.setActiveQuestion(coupleId: coupleId, questionId: nil)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setActive(questionId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            try await repo.setActiveQuestion(coupleId: coupleId, questionId: questionId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearActive() async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            try await repo.setActiveQuestion(coupleId: coupleId, questionId: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

