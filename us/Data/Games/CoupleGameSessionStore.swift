//
//  CoupleGameSessionStore.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class CoupleGameSessionStore: ObservableObject {

    @Published private(set) var sessionsByGameId: [String: CoupleGameSession] = [:]
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: CoupleGameSessionRepository

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listenersByGameId: [String: ListenerRegistration] = [:]

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: CoupleGameSessionRepository = .shared
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
        bind()
    }

    deinit {
        Task { @MainActor in
            self.stopAllListeners()
        }
    }

    // MARK: - Derived access

    func session(for gameId: String) -> CoupleGameSession {
        sessionsByGameId[gameId] ?? Self.placeholderSession(
            coupleId: coupleStore.coupleId,
            gameId: gameId
        )
    }

    var activeSessions: [CoupleGameSession] {
        sessionsByGameId.values
            .filter(\.isActive)
            .sorted { lhs, rhs in
                let lhsDate = lhs.updatedAt ?? .distantPast
                let rhsDate = rhs.updatedAt ?? .distantPast
                return lhsDate > rhsDate
            }
    }
    
    func activateSession(for gameId: String) async {
        let normalized = coupleStore.coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let coupleId = normalized, !coupleId.isEmpty else {
            return
        }

        do {
            try await repo.upsertSession(
                coupleId: coupleId,
                gameId: gameId,
                status: .active,
                isActive: true,
                currentTurnUserId: nil,
                completedAt: nil
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Creates a waiting session for a live game. The initiator's UID is recorded
    /// and they become the first participant.
    func startWaitingSession(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }
        guard let uid = sessionStore.userID else { return }

        do {
            try await repo.upsertSession(
                coupleId: coupleId,
                gameId: gameId,
                status: .waiting,
                isActive: false,
                initiatedBy: uid,
                participants: [uid]
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// The partner joins an existing waiting session by appending themselves
    /// to participants and flipping the status to active.
    func joinSession(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.joinSession(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Returns true when the partner (not the current user) is waiting for them to join.
    func isPartnerWaiting(for gameId: String) -> Bool {
        guard let uid = sessionStore.userID else { return false }
        let session = self.session(for: gameId)
        return session.status == .waiting && session.initiatedBy != uid
    }

    // MARK: - Helpers

    private var normalizedCoupleId: String? {
        let trimmed = coupleStore.coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == true) ? nil : trimmed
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

        if lastCoupleId == cid, !listenersByGameId.isEmpty {
            return
        }

        errorMessage = nil
        lastCoupleId = cid
        startListeners(coupleId: cid)
    }

    // MARK: - Listeners

    private func startListeners(coupleId: String) {
        stopAllListeners()
        sessionsByGameId = [:]
        isLoading = true

        let activeGames = GamesCatalog.active

        guard !activeGames.isEmpty else {
            isLoading = false
            return
        }

        for game in activeGames {
            let listener = repo.listenSession(coupleId: coupleId, gameId: game.id) { [weak self] result in
                guard let self else { return }

                switch result {
                case .success(let session):
                    self.sessionsByGameId[game.id] = session
                    self.isLoading = false

                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                    self.sessionsByGameId[game.id] = Self.placeholderSession(
                        coupleId: coupleId,
                        gameId: game.id
                    )
                    self.isLoading = false
                }
            }

            listenersByGameId[game.id] = listener
        }
    }

    private nonisolated func stopAllListeners() {
        listenersByGameId.values.forEach { $0.remove() }
        listenersByGameId.removeAll()
    }

    private func reset() {
        stopAllListeners()
        sessionsByGameId = [:]
        isLoading = false
        errorMessage = nil
        lastCoupleId = nil
    }

    private static func placeholderSession(coupleId: String?, gameId: String) -> CoupleGameSession {
        CoupleGameSession(
            id: gameId,
            gameId: gameId,
            coupleId: coupleId ?? "",
            status: .notStarted,
            isActive: false,
            startedBy: nil,
            currentTurnUserId: nil,
            startedAt: nil,
            updatedAt: nil,
            completedAt: nil
        )
    }
}
