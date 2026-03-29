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

    @Published private(set) var goalCards: [GoalCard] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: GoalRepository
    private let maxCardCount = 6

    private var hasAttemptedDefaultSeed = false
    private var isSeedingDefaults = false
    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: GoalRepository = .shared,
        shouldBind: Bool = true
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo

        if shouldBind {
            bind()
        }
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
        hasAttemptedDefaultSeed = false
        isSeedingDefaults = false
        startListening(coupleId: cid)
    }

    private func startListening(coupleId: String) {
        stop()
        lastCoupleId = coupleId

        listener = repo.listenGoalCards(coupleId: coupleId) { [weak self] result in
            guard let self else { return }

            switch result {
            case .success(let cards):
                self.goalCards = cards
                self.isLoading = false
                self.errorMessage = nil
                
                if cards.isEmpty {
                    self.seedDefaultsIfNeeded(for: coupleId)
                }

            case .failure(let error):
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    private nonisolated func stop() {
        listener?.remove()
        listener = nil
    }

    private func reset() {
        stop()
        goalCards = []
        lastCoupleId = nil
        hasAttemptedDefaultSeed = false
        isSeedingDefaults = false
        isLoading = false
        errorMessage = nil
    }

    // MARK: - Helpers
    
    private var defaultSeedCards: [GoalRepository.SeedGoalCard] {
        [
            .init(
                id: "GoalCard-1",
                title: "Date Ideas",
                emoji: "💛",
                colorKey: "pink",
                items: [
                    GoalItem(
                        id: "date-ideas-1",
                        title: "Sunset picnic",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                sortOrder: 0
            ),
            .init(
                id: "GoalCard-2",
                title: "Trips",
                emoji: "✈️",
                colorKey: "blue",
                items: [
                    GoalItem(
                        id: "trips-1",
                        title: "Plan Italy trip",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                sortOrder: 1
            ),
            .init(
                id: "GoalCard-3",
                title: "Bucket List",
                emoji: "🪣",
                colorKey: "purple",
                items: [
                    GoalItem(
                        id: "bucket-list-1",
                        title: "See the northern lights",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                sortOrder: 2
            ),
        ]
    }
    
    private func seedDefaultsIfNeeded(for coupleId: String) {
        guard !hasAttemptedDefaultSeed, !isSeedingDefaults else { return }

        hasAttemptedDefaultSeed = true
        isSeedingDefaults = true

        Task {
            do {
                try await repo.seedDefaultGoalCards(
                    coupleId: coupleId,
                    cards: defaultSeedCards
                )
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                }
            }

            await MainActor.run {
                self.isSeedingDefaults = false
            }
        }
    }

    // MARK: - Card Actions

    func createCard(
        title: String,
        emoji: String,
        colorKey: String,
        sortOrder: Int,
        items: [GoalItem] = []
    ) async {
        guard let coupleId = coupleStore.coupleId else { return }
        guard goalCards.count < maxCardCount else { return }
        guard (0..<maxCardCount).contains(sortOrder) else { return }
        guard !goalCards.contains(where: { $0.sortOrder == sortOrder }) else { return }

        do {
            _ = try await repo.createGoalCard(
                coupleId: coupleId,
                title: title,
                emoji: emoji,
                colorKey: colorKey,
                sortOrder: sortOrder,
                items: items
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateCard(
        cardId: String,
        title: String? = nil,
        emoji: String? = nil,
        colorKey: String? = nil
    ) async {
        guard let coupleId = coupleStore.coupleId else { return }

        do {
            try await repo.updateGoalCard(
                coupleId: coupleId,
                cardId: cardId,
                title: title,
                emoji: emoji,
                colorKey: colorKey
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteCard(cardId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }

        do {
            try await repo.deleteGoalCard(coupleId: coupleId, cardId: cardId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Item Actions

    func replaceItems(cardId: String, items: [GoalItem]) async {
        guard let coupleId = coupleStore.coupleId else { return }

        do {
            try await repo.updateGoalItems(
                coupleId: coupleId,
                cardId: cardId,
                items: items
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#if DEBUG
extension GoalStore {
    func seedPreviewCards(_ cards: [GoalCard]) {
        self.goalCards = cards
        self.isLoading = false
        self.errorMessage = nil
    }

    static func previewWithCards(
        sessionStore: SessionStore,
        coupleStore: CoupleStore
    ) -> GoalStore {
        let store = GoalStore(
            sessionStore: sessionStore,
            coupleStore: coupleStore,
            shouldBind: false
        )

        store.seedPreviewCards([
            GoalCard(
                id: "bucket-list",
                title: "Bucket List",
                emoji: "🪣",
                colorKey: "purple",
                sortOrder: 0,
                items: [
                    GoalItem(
                        id: "bucket-list-1",
                        title: "See the northern lights",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    ),
                    GoalItem(
                        id: "bucket-list-2",
                        title: "Ride in a hot air balloon",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
            GoalCard(
                id: "vacations",
                title: "Vacations",
                emoji: "✈️",
                colorKey: "blue",
                sortOrder: 1,
                items: [
                    GoalItem(
                        id: "vacations-1",
                        title: "Plan Italy trip",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
            GoalCard(
                id: "date-ideas",
                title: "Date Ideas",
                emoji: "💛",
                colorKey: "pink",
                sortOrder: 2,
                items: [
                    GoalItem(
                        id: "date-ideas-1",
                        title: "Sunset picnic",
                        notes: "",
                        status: .open,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    ),
                    GoalItem(
                        id: "date-ideas-2",
                        title: "Arcade night",
                        notes: "",
                        status: .done,
                        dueDate: nil,
                        completedAt: nil,
                        completedBy: nil
                    )
                ],
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
        ])

        return store
    }
}
#endif
