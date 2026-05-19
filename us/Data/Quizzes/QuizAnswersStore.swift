//
//  QuizAnswersStore.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation
import Combine

/// Holds per-couple quiz answer docs loaded on demand. Quizzes are turn-based
/// (no live sync), so this uses one-shot reads rather than Firestore listeners.
///
/// Typical flow:
///   - Quiz tab appears -> call `refresh()`
///   - User answers a question -> call `writeAnswer(...)` (optimistically updates local)
///   - User finishes -> call `markCompleted(...)` (optimistically updates local)
@MainActor
final class QuizAnswersStore: ObservableObject {

    @Published private(set) var answersByQuizId: [String: QuizAnswersDoc] = [:]
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: QuizAnswersRepository

    private var cancellables = Set<AnyCancellable>()
    private var lastLoadedCoupleId: String? = nil

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: QuizAnswersRepository = .shared
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
        bind()
    }

    // MARK: - Derived access

    /// Returns the submission for the given user on the given quiz, if any.
    func submission(quizId: String, uid: String) -> QuizSubmission? {
        answersByQuizId[quizId]?.submissions[uid]
    }

    /// Returns the viewer's own submission for a quiz.
    func mySubmission(quizId: String) -> QuizSubmission? {
        guard let uid = sessionStore.userID else { return nil }
        return submission(quizId: quizId, uid: uid)
    }

    /// Returns the partner's submission for a quiz (if any).
    func partnerSubmission(quizId: String) -> QuizSubmission? {
        guard let uid = sessionStore.userID,
              let partnerUID = coupleStore.partnerUID(currentUID: uid) else {
            return nil
        }
        return submission(quizId: quizId, uid: partnerUID)
    }

    /// Computes the status of a quiz from the current viewer's perspective.
    func status(for quizId: String) -> QuizStatus {
        let me = mySubmission(quizId: quizId)
        let partner = partnerSubmission(quizId: quizId)

        let iDone = me?.isCompleted == true
        let partnerDone = partner?.isCompleted == true

        if iDone && partnerDone { return .completed }
        if iDone && !partnerDone { return .waitingOnPartner }
        if !iDone && partnerDone { return .partnerWaitingOnYou }
        return .unanswered
    }

    /// Deletes the viewer's in-progress submission for a quiz (both locally
    /// and in Firestore). Leaves the partner's submission untouched.
    func deleteMySubmission(quizId: String) async {
        guard let coupleId = normalizedCoupleId else { return }
        guard let uid = sessionStore.userID else { return }

        // Optimistic local removal.
        if var doc = answersByQuizId[quizId] {
            doc.submissions.removeValue(forKey: uid)
            if doc.submissions.isEmpty {
                answersByQuizId.removeValue(forKey: quizId)
            } else {
                answersByQuizId[quizId] = doc
            }
        }

        do {
            try await repo.deleteMySubmission(coupleId: coupleId, quizId: quizId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Actions

    /// Re-reads all quiz answer docs for the current couple.
    func refresh() async {
        guard let coupleId = normalizedCoupleId else {
            answersByQuizId = [:]
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let docs = try await repo.fetchAllAnswers(coupleId: coupleId)
            var byId: [String: QuizAnswersDoc] = [:]
            for doc in docs {
                byId[doc.quizId] = doc
            }
            answersByQuizId = byId
            lastLoadedCoupleId = coupleId
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Records an answer for the current user on a quiz question. Optimistically
    /// updates local state so the UI reflects the answer immediately.
    func writeAnswer(quizId: String, questionId: String, value: String) async {
        guard let coupleId = normalizedCoupleId else {
            errorMessage = "No couple loaded yet — can't save answer."
            return
        }
        guard let uid = sessionStore.userID else {
            errorMessage = "Not signed in — can't save answer."
            return
        }

        // Optimistic local update.
        var doc = answersByQuizId[quizId] ?? QuizAnswersDoc(quizId: quizId)
        var sub = doc.submissions[uid] ?? QuizSubmission()
        sub.answers[questionId] = value
        doc.submissions[uid] = sub
        answersByQuizId[quizId] = doc

        let (title, topicId) = catalogContext(for: quizId)

        do {
            try await repo.writeAnswer(
                coupleId: coupleId,
                quizId: quizId,
                quizTitle: title,
                topicId: topicId,
                questionId: questionId,
                value: value
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Replaces the viewer's answers map wholesale and marks the submission
    /// completed in a single Firestore write. Used by the "redo quiz" flow
    /// so a draft retake commits atomically when the user finishes.
    func submitDraft(quizId: String, answers: [String: String]) async {
        guard let coupleId = normalizedCoupleId else {
            errorMessage = "No couple loaded yet — can't save answers."
            return
        }
        guard let uid = sessionStore.userID else {
            errorMessage = "Not signed in — can't save answers."
            return
        }

        // Optimistic local update.
        if var doc = answersByQuizId[quizId] {
            var sub = doc.submissions[uid] ?? QuizSubmission()
            sub.answers = answers
            sub.completedAt = Date()
            doc.submissions[uid] = sub
            answersByQuizId[quizId] = doc
        }

        let (title, topicId) = catalogContext(for: quizId)

        do {
            try await repo.replaceMyAnswers(
                coupleId: coupleId,
                quizId: quizId,
                quizTitle: title,
                topicId: topicId,
                answers: answers
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Marks the current user's submission as complete.
    func markCompleted(quizId: String) async {
        guard let coupleId = normalizedCoupleId else {
            errorMessage = "No couple loaded yet — can't mark quiz complete."
            return
        }
        guard let uid = sessionStore.userID else {
            errorMessage = "Not signed in — can't mark quiz complete."
            return
        }

        // Optimistic local update.
        if var doc = answersByQuizId[quizId],
           var sub = doc.submissions[uid] {
            sub.completedAt = Date()
            doc.submissions[uid] = sub
            answersByQuizId[quizId] = doc
        }

        let (title, topicId) = catalogContext(for: quizId)

        do {
            try await repo.markCompleted(
                coupleId: coupleId,
                quizId: quizId,
                quizTitle: title,
                topicId: topicId
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Looks up the bundled quiz title and parent topic id so writes can
    /// denormalize them onto the Firestore doc (used by the Cloud Function
    /// to format push notifications without needing the catalog).
    /// Returns empty strings if the quiz can't be found in the catalog —
    /// the writes still succeed so we don't lose answer data.
    private func catalogContext(for quizId: String) -> (title: String, topicId: String) {
        let title = QuizCatalog.shared.quiz(id: quizId)?.title ?? ""
        let topicId = QuizCatalog.shared.topic(containingQuizId: quizId)?.id ?? ""
        return (title, topicId)
    }

    /// Clears any surfaced error. Called after the UI has shown it.
    func clearError() {
        errorMessage = nil
    }

    // MARK: - DeepTalks photo helpers

    /// Uploads a photo attached to a deepTalks answer and returns the Storage
    /// path. Returns nil on failure (error surfaced via `errorMessage`).
    func uploadAnswerPhoto(quizId: String, questionId: String, imageData: Data) async -> String? {
        guard let coupleId = normalizedCoupleId else {
            errorMessage = "No couple loaded yet — can't upload photo."
            return nil
        }
        do {
            return try await repo.uploadAnswerPhoto(
                coupleId: coupleId,
                quizId: quizId,
                questionId: questionId,
                imageData: imageData
            )
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    /// Deletes a previously uploaded answer photo by Storage path.
    func deleteAnswerPhoto(path: String) async {
        do {
            try await repo.deleteAnswerPhoto(path: path)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Resolves a download URL for a stored answer photo.
    func answerPhotoURL(path: String) async -> URL? {
        do {
            return try await repo.answerPhotoURL(path: path)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: - Binding

    private func bind() {
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil {
                    self.reset()
                }
            }
            .store(in: &cancellables)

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

        // Couple changed — drop stale data and refetch on next access.
        if lastLoadedCoupleId != cid {
            answersByQuizId = [:]
            lastLoadedCoupleId = nil
            errorMessage = nil
            Task { await self.refresh() }
        }
    }

    private var normalizedCoupleId: String? {
        let trimmed = coupleStore.coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == true) ? nil : trimmed
    }

    private func reset() {
        answersByQuizId = [:]
        isLoading = false
        errorMessage = nil
        lastLoadedCoupleId = nil
    }
}

#if DEBUG
extension QuizAnswersStore {
    /// Preview-only store seeded with a single quiz's submissions for both
    /// partners. Bypasses Firestore entirely. Pair with
    /// `SessionStore.preview(userID: "preview-user")` and
    /// `CoupleStore.previewWithCouple()` so `mySubmission` /
    /// `partnerSubmission` resolve correctly.
    static func preview(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        quizId: String,
        myAnswers: [String: String],
        partnerAnswers: [String: String]?,
        myCompleted: Bool = true,
        partnerCompleted: Bool = true
    ) -> QuizAnswersStore {
        let store = QuizAnswersStore(sessionStore: sessionStore, coupleStore: coupleStore)

        var submissions: [String: QuizSubmission] = [
            "preview-user": QuizSubmission(
                answers: myAnswers,
                startedAt: Date(),
                completedAt: myCompleted ? Date() : nil
            )
        ]
        if let partnerAnswers {
            submissions["preview-partner"] = QuizSubmission(
                answers: partnerAnswers,
                startedAt: Date(),
                completedAt: partnerCompleted ? Date() : nil
            )
        }

        store.answersByQuizId = [
            quizId: QuizAnswersDoc(id: quizId, quizId: quizId, submissions: submissions)
        ]
        return store
    }
}
#endif
