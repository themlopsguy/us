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
    @Published private(set) var drawingDataByGameId: [String: DrawingGameData] = [:]
    @Published private(set) var connect4DataByGameId: [String: Connect4GameData] = [:]
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: CoupleGameSessionRepository

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listenersByGameId: [String: ListenerRegistration] = [:]
    private nonisolated(unsafe) var drawingListenersByGameId: [String: ListenerRegistration] = [:]
    private nonisolated(unsafe) var connect4ListenersByGameId: [String: ListenerRegistration] = [:]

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

    func drawingData(for gameId: String) -> DrawingGameData {
        drawingDataByGameId[gameId] ?? DrawingGameData()
    }

    func connect4Data(for gameId: String) -> Connect4GameData {
        connect4DataByGameId[gameId] ?? Connect4GameData()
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

    func joinSession(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.joinSession(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func isPartnerWaiting(for gameId: String) -> Bool {
        guard let uid = sessionStore.userID else { return false }
        let session = self.session(for: gameId)
        return session.status == .waiting && session.initiatedBy != uid
    }

    // MARK: - Drawing Challenge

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

    func setDrawingGamePhase(for gameId: String, phase: DrawingGamePhase) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setDrawingGamePhase(coupleId: coupleId, gameId: gameId, phase: phase)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setTargetWord(for gameId: String, word: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setTargetWord(coupleId: coupleId, gameId: gameId, word: word)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var lastActiveStrokeUpdate: Date = .distantPast

    func updateActiveStroke(for gameId: String, points: [DrawingPoint]) async {
        let now = Date()
        guard now.timeIntervalSince(lastActiveStrokeUpdate) >= 0.15 else { return }
        lastActiveStrokeUpdate = now

        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.updateActiveStroke(coupleId: coupleId, gameId: gameId, points: points)
        } catch {
            // Silently drop throttled write errors
        }
    }

    func completeStroke(for gameId: String, stroke: DrawingStroke) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.completeActiveStroke(coupleId: coupleId, gameId: gameId, stroke: stroke)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearStrokes(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.clearStrokes(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func checkGuess(for gameId: String, guess: String) -> Bool {
        guard let target = drawingData(for: gameId).targetWord else { return false }
        return guess.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) == target
    }

    func recordWrongGuess(for gameId: String, guess: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.recordWrongGuess(coupleId: coupleId, gameId: gameId, guess: guess)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setGameLost(for gameId: String, reason: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setGameLost(coupleId: coupleId, gameId: gameId, reason: reason)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resetDrawingGame(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.resetDrawingGame(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func leaveGame(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.leaveGame(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setGameWon(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.setGameWon(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func deleteSession(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.clearSession(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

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

    func isInitiator(for gameId: String) -> Bool {
        sessionStore.userID == session(for: gameId).initiatedBy
    }

    func isDrawer(for gameId: String) -> Bool {
        sessionStore.userID == drawingData(for: gameId).drawerUserId
    }

    // MARK: - Connect 4

    func startConnect4Game(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }
        guard let uid = sessionStore.userID else { return }
        guard let partnerUID = coupleStore.partnerUID(currentUID: uid) else { return }

        // The person who starts the game always goes first (red)
        let redPlayer = uid
        let yellowPlayer = partnerUID

        do {
            try await repo.startConnect4Game(
                coupleId: coupleId,
                gameId: gameId,
                redPlayerId: redPlayer,
                yellowPlayerId: yellowPlayer
            )
            try await repo.upsertSession(
                coupleId: coupleId,
                gameId: gameId,
                status: .active,
                isActive: true,
                currentTurnUserId: redPlayer,
                participants: [uid, partnerUID]
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func placeConnect4Piece(for gameId: String, column: Int) async {
        guard let coupleId = normalizedCoupleId else { return }
        guard let uid = sessionStore.userID else { return }

        let data = connect4Data(for: gameId)
        guard data.currentTurnUserId == uid, !data.isGameOver else { return }

        let cellType = data.cellType(for: uid)
        guard cellType != .empty else { return }

        guard let (newBoard, row) = data.placePiece(col: column, cellValue: cellType) else { return }

        // Check for win
        if let winCells = Connect4GameData.checkWin(board: newBoard, row: row, col: column) {
            let result = cellType == .red ? "red" : "yellow"
            do {
                try await repo.placeConnect4Piece(
                    coupleId: coupleId,
                    gameId: gameId,
                    board: newBoard,
                    column: column,
                    nextTurnUserId: nil,
                    gameResult: result,
                    winningCells: winCells
                )
            } catch {
                errorMessage = error.localizedDescription
            }
            return
        }

        // Check for draw
        if Connect4GameData.isBoardFull(newBoard) {
            do {
                try await repo.placeConnect4Piece(
                    coupleId: coupleId,
                    gameId: gameId,
                    board: newBoard,
                    column: column,
                    nextTurnUserId: nil,
                    gameResult: "draw",
                    winningCells: nil
                )
            } catch {
                errorMessage = error.localizedDescription
            }
            return
        }

        // Normal move — switch turns
        let partnerId = data.redPlayerId == uid ? data.yellowPlayerId : data.redPlayerId
        do {
            try await repo.placeConnect4Piece(
                coupleId: coupleId,
                gameId: gameId,
                board: newBoard,
                column: column,
                nextTurnUserId: partnerId,
                gameResult: nil,
                winningCells: nil
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resetConnect4Game(for gameId: String) async {
        guard let coupleId = normalizedCoupleId else { return }

        do {
            try await repo.resetConnect4Game(coupleId: coupleId, gameId: gameId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func isMyTurnConnect4(for gameId: String) -> Bool {
        sessionStore.userID == connect4Data(for: gameId).currentTurnUserId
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
        drawingDataByGameId = [:]
        connect4DataByGameId = [:]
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

            let drawingListener = repo.listenGameData(coupleId: coupleId, gameId: game.id) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let data):
                    self.drawingDataByGameId[game.id] = data
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
            drawingListenersByGameId[game.id] = drawingListener

            let connect4Listener = repo.listenConnect4Data(coupleId: coupleId, gameId: game.id) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let data):
                    self.connect4DataByGameId[game.id] = data
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
            connect4ListenersByGameId[game.id] = connect4Listener
        }
    }

    private nonisolated func stopAllListeners() {
        listenersByGameId.values.forEach { $0.remove() }
        listenersByGameId.removeAll()
        drawingListenersByGameId.values.forEach { $0.remove() }
        drawingListenersByGameId.removeAll()
        connect4ListenersByGameId.values.forEach { $0.remove() }
        connect4ListenersByGameId.removeAll()
    }

    private func reset() {
        stopAllListeners()
        sessionsByGameId = [:]
        drawingDataByGameId = [:]
        connect4DataByGameId = [:]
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
            isActive: false
        )
    }
}
