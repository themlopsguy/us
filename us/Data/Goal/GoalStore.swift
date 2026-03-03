//
//  GoalStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class GoalStore: ObservableObject {

    @Published private(set) var goals: [Goal] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: GoalRepository
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: GoalRepository = .shared
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
        bind()
    }

    deinit { stop() }

    private func bind() {
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil { self.reset() }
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
        if lastCoupleId == cid, listener != nil { return }

        isLoading = true
        errorMessage = nil
        startListening(coupleId: cid)
    }

    private func startListening(coupleId: String) {
        stop()
        lastCoupleId = coupleId

        let query = FirestorePaths
            .goalsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "updatedAt", descending: true)
            .limit(to: 500)

        listener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }
                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }
                guard let snap else {
                    self.goals = []
                    self.isLoading = false
                    return
                }
                do {
                    self.goals = try snap.documents.map { doc in
                        var g = try doc.data(as: Goal.self)
                        g.id = doc.documentID
                        return g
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
        goals = []
        lastCoupleId = nil
        isLoading = false
        errorMessage = nil
    }

    // MARK: - Actions

    func create(title: String, notes: String, category: Goal.Category, dueDate: Date?) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            _ = try await repo.createGoal(coupleId: coupleId, title: title, notes: notes, category: category, dueDate: dueDate)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func markDone(goalId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.markDone(coupleId: coupleId, goalId: goalId) }
        catch { errorMessage = error.localizedDescription }
    }

    func markOpen(goalId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.markOpen(coupleId: coupleId, goalId: goalId) }
        catch { errorMessage = error.localizedDescription }
    }

    func delete(goalId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.deleteGoal(coupleId: coupleId, goalId: goalId) }
        catch { errorMessage = error.localizedDescription }
    }
}

