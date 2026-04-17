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

    // MARK: - Drawing Challenge

    /// Randomly assigns drawer/guesser roles from the participants and writes to Firestore.
    /// Pass `participantIds` explicitly when local state may not yet reflect the join.
    func assignDrawingRoles(for gameId: String, participantIds: [String]? = nil) async {
        guard let coupleId = normalizedCoupleId else { return }

        let ids = participantIds ?? session(for: gameId).participants
        guard let participants = ids, participants.count >= 2 else { return }

        let shuffled = participants.shuffled()
        let drawer = shuffled[0]
        let guesser = shuffled[1]

        do {
            try await repo.assignDrawingRoles(
                coupleId: coupleId,
                gameId: gameId,
                drawerUserId: drawer,
                guesserUserId: guesser
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Advances the drawing game phase.
    func setDrawingGamePhase(for gameId: String, phase: DrawingGamePhase) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setDrawingGamePhase(coupleId: coupleId, gameId: gameId, phase: phase)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Sets the target word (drawer only).
    func setTargetWord(for gameId: String, word: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setTargetWord(coupleId: coupleId, gameId: gameId, word: word)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Streams the in-progress stroke points to Firestore. Throttled to avoid
    /// excessive writes — only sends if enough time has passed since the last update.
    private var lastActiveStrokeUpdate: Date = .distantPast

    func updateActiveStroke(for gameId: String, points: [DrawingPoint]) async {
        let now = Date()
        // Throttle: only write every 150ms
        guard now.timeIntervalSince(lastActiveStrokeUpdate) >= 0.15 else { return }
        lastActiveStrokeUpdate = now

        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.updateActiveStroke(coupleId: coupleId, gameId: gameId, points: points)
        } catch {
            // Silently drop throttled write errors to avoid spamming
        }
    }

    /// Completes the active stroke: moves it to the strokes array and clears activeStroke.
    func completeStroke(for gameId: String, stroke: DrawingStroke) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.completeActiveStroke(coupleId: coupleId, gameId: gameId, stroke: stroke)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Clears all strokes from the canvas.
    func clearStrokes(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.clearStrokes(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Checks if a guess matches the target word.
    func checkGuess(for gameId: String, guess: String) -> Bool {
        let session = self.session(for: gameId)
        guard let target = session.targetWord else { return false }
        return guess.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == target
    }

    /// Records a wrong guess in Firestore so both devices see it.
    func recordWrongGuess(for gameId: String, guess: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.recordWrongGuess(coupleId: coupleId, gameId: gameId, guess: guess)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Sets the game as lost with a reason ("timeUp" or "tooManyGuesses").
    func setGameLost(for gameId: String, reason: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setGameLost(coupleId: coupleId, gameId: gameId, reason: reason)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Resets drawing game fields for a new round.
    func resetDrawingGame(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.resetDrawingGame(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Signals to the partner that this user has left the game early.
    func leaveGame(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.leaveGame(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Marks the game phase as completed (guesser won).
    func setGameWon(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setGameWon(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Deletes the game session document entirely. Used when a live game ends.
    func deleteSession(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.clearSession(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Fetches the partner's display name.
    func partnerDisplayName() async -> String? {
        guard let uid = sessionStore.userID else { return nil }
        guard let partnerUID = coupleStore.partnerUID(currentUID: uid) else { return nil }

        do {
            let profile = try await UserProfileRepository.shared.fetchProfile(uid: partnerUID)
            return profile.displayName
        } catch {
            return nil
        }
    }

    /// Whether the current user is the initiator (used to decide who writes roles).
    func isInitiator(for gameId: String) -> Bool {
        sessionStore.userID == session(for: gameId).initiatedBy
    }

    /// Whether the current user is the drawer.
    func isDrawer(for gameId: String) -> Bool {
        sessionStore.userID == session(for: gameId).drawerUserId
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
