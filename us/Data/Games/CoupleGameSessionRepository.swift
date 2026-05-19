//
//  CoupleGameSessionRepository.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import Foundation
import FirebaseFirestore

final class CoupleGameSessionRepository {

    static let shared = CoupleGameSessionRepository(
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

    private func sessionRef(coupleId: String, gameId: String) -> DocumentReference {
        FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)
    }

    private func gameDataRef(coupleId: String, gameId: String) -> DocumentReference {
        FirestorePaths.gameDataDoc(coupleId: coupleId, gameId: gameId, db: client.db)
    }

    // MARK: - Session

    func upsertSession(
        coupleId: String,
        gameId: String,
        status: CoupleGameSessionStatus,
        isActive: Bool,
        currentTurnUserId: String? = nil,
        initiatedBy: String? = nil,
        participants: [String]? = nil,
        completedAt: Date? = nil
    ) async throws {
        let uid = try requireUID()
        let ref = sessionRef(coupleId: coupleId, gameId: gameId)

        let existing = try await ref.getDocument()
        let now = Date()

        if existing.exists {
            var data: [String: Any] = [
                "gameId": gameId,
                "coupleId": coupleId,
                "status": status.rawValue,
                "isActive": isActive,
                "currentTurnUserId": currentTurnUserId ?? NSNull(),
                "updatedAt": now,
                "completedAt": completedAt ?? NSNull()
            ]

            if let initiatedBy {
                data["initiatedBy"] = initiatedBy
            }
            if let participants {
                data["participants"] = participants
            }

            try await client.set(ref, data, merge: true)
        } else {
            let session = CoupleGameSession(
                id: nil,
                gameId: gameId,
                coupleId: coupleId,
                status: status,
                isActive: isActive,
                startedBy: uid,
                currentTurnUserId: currentTurnUserId,
                initiatedBy: initiatedBy,
                participants: participants,
                startedAt: now,
                updatedAt: now,
                completedAt: completedAt
            )

            try client.set(ref, session, merge: true)
        }
    }

    func joinSession(coupleId: String, gameId: String) async throws {
        let uid = try requireUID()
        let ref = sessionRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "participants": FieldValue.arrayUnion([uid]),
            "status": CoupleGameSessionStatus.active.rawValue,
            "isActive": true,
            "updatedAt": Date()
        ])
    }

    func fetchSession(coupleId: String, gameId: String) async throws -> CoupleGameSession {
        let ref = sessionRef(coupleId: coupleId, gameId: gameId)

        let snap = try await ref.getDocument()
        guard snap.exists else {
            return CoupleGameSession(
                id: gameId,
                gameId: gameId,
                coupleId: coupleId,
                status: .notStarted,
                isActive: false
            )
        }

        var session = try snap.data(as: CoupleGameSession.self)
        session.id = snap.documentID
        return session
    }

    @discardableResult
    func listenSession(
        coupleId: String,
        gameId: String,
        onChange: @escaping @MainActor (Result<CoupleGameSession, Error>) -> Void
    ) -> ListenerRegistration {
        let ref = sessionRef(coupleId: coupleId, gameId: gameId)

        return ref.addSnapshotListener { snap, err in
            Task { @MainActor in
                if let err {
                    onChange(.failure(err))
                    return
                }

                guard let snap else {
                    onChange(.success(
                        CoupleGameSession(
                            id: gameId, gameId: gameId, coupleId: coupleId,
                            status: .notStarted, isActive: false
                        )
                    ))
                    return
                }

                do {
                    if snap.exists {
                        var session = try snap.data(as: CoupleGameSession.self)
                        session.id = snap.documentID
                        onChange(.success(session))
                    } else {
                        onChange(.success(
                            CoupleGameSession(
                                id: gameId, gameId: gameId, coupleId: coupleId,
                                status: .notStarted, isActive: false
                            )
                        ))
                    }
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }

    @discardableResult
    func listenGameData(
        coupleId: String,
        gameId: String,
        onChange: @escaping @MainActor (Result<DrawingGameData, Error>) -> Void
    ) -> ListenerRegistration {
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        return ref.addSnapshotListener { snap, err in
            Task { @MainActor in
                if let err {
                    onChange(.failure(err))
                    return
                }

                guard let snap, snap.exists else {
                    onChange(.success(DrawingGameData()))
                    return
                }

                do {
                    let data = try snap.data(as: DrawingGameData.self)
                    onChange(.success(data))
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }

    func clearSession(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let dataRef = gameDataRef(coupleId: coupleId, gameId: gameId)
        let sessRef = sessionRef(coupleId: coupleId, gameId: gameId)
        try await dataRef.delete()
        try await sessRef.delete()
    }

    // MARK: - Drawing Challenge (writes to gameData sub-document)

    func assignDrawingRoles(
        coupleId: String,
        gameId: String,
        drawerUserId: String,
        guesserUserId: String
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await client.set(ref, [
            "drawerUserId": drawerUserId,
            "guesserUserId": guesserUserId,
            "drawingGamePhase": DrawingGamePhase.roleReveal.rawValue,
            "strokes": [Any](),
            "targetWord": NSNull()
        ], merge: true)
    }

    func setDrawingGamePhase(
        coupleId: String,
        gameId: String,
        phase: DrawingGamePhase
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await client.set(ref, [
            "drawingGamePhase": phase.rawValue
        ], merge: true)
    }

    func setTargetWord(
        coupleId: String,
        gameId: String,
        word: String
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await client.set(ref, [
            "targetWord": word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines),
            "drawingGamePhase": DrawingGamePhase.drawing.rawValue,
            "drawingStartedAt": Date(),
            "wrongGuesses": [String]()
        ], merge: true)
    }

    func updateActiveStroke(
        coupleId: String,
        gameId: String,
        points: [DrawingPoint]
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        let encoded = try points.map { try Firestore.Encoder().encode($0) }

        try await ref.updateData([
            "activeStroke": encoded
        ])
    }

    func completeActiveStroke(
        coupleId: String,
        gameId: String,
        stroke: DrawingStroke
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        let encoded = try Firestore.Encoder().encode(stroke)

        try await ref.updateData([
            "strokes": FieldValue.arrayUnion([encoded]),
            "activeStroke": [Any]()
        ])
    }

    func clearStrokes(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "strokes": [Any](),
            "activeStroke": [Any]()
        ])
    }

    func leaveGame(coupleId: String, gameId: String) async throws {
        let uid = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "partnerLeftGame": uid
        ])
    }

    func setGameWon(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "gameResult": "won",
            "drawingGamePhase": DrawingGamePhase.completed.rawValue
        ])
    }

    func recordWrongGuess(coupleId: String, gameId: String, guess: String) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "wrongGuesses": FieldValue.arrayUnion([guess])
        ])
    }

    func setGameLost(coupleId: String, gameId: String, reason: String) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await ref.updateData([
            "gameResult": reason,
            "drawingGamePhase": DrawingGamePhase.completed.rawValue
        ])
    }

    func resetDrawingGame(coupleId: String, gameId: String) async throws {
        _ = try requireUID()

        let dataRef = gameDataRef(coupleId: coupleId, gameId: gameId)
        try await client.set(dataRef, [
            "drawerUserId": NSNull(),
            "guesserUserId": NSNull(),
            "targetWord": NSNull(),
            "strokes": [Any](),
            "activeStroke": [Any](),
            "drawingGamePhase": NSNull(),
            "partnerLeftGame": NSNull(),
            "wrongGuesses": [Any](),
            "gameResult": NSNull(),
            "drawingStartedAt": NSNull()
        ], merge: true)

        let sessRef = sessionRef(coupleId: coupleId, gameId: gameId)
        try await sessRef.updateData([
            "status": CoupleGameSessionStatus.active.rawValue,
            "updatedAt": Date()
        ])
    }

    // MARK: - Connect 4

    @discardableResult
    func listenConnect4Data(
        coupleId: String,
        gameId: String,
        onChange: @escaping @MainActor (Result<Connect4GameData, Error>) -> Void
    ) -> ListenerRegistration {
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        return ref.addSnapshotListener { snap, err in
            Task { @MainActor in
                if let err {
                    onChange(.failure(err))
                    return
                }

                guard let snap, snap.exists else {
                    onChange(.success(Connect4GameData()))
                    return
                }

                do {
                    let data = try snap.data(as: Connect4GameData.self)
                    onChange(.success(data))
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }

    func startConnect4Game(
        coupleId: String,
        gameId: String,
        redPlayerId: String,
        yellowPlayerId: String
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        try await client.set(ref, [
            "board": Connect4GameData.emptyBoard(),
            "redPlayerId": redPlayerId,
            "yellowPlayerId": yellowPlayerId,
            "currentTurnUserId": redPlayerId,
            "gameResult": NSNull(),
            "lastColumnPlayed": NSNull(),
            "winningCells": NSNull()
        ], merge: true)
    }

    func placeConnect4Piece(
        coupleId: String,
        gameId: String,
        board: [Int],
        column: Int,
        nextTurnUserId: String?,
        gameResult: String?,
        winningCells: [Int]?
    ) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        var data: [String: Any] = [
            "board": board,
            "lastColumnPlayed": column
        ]

        data["currentTurnUserId"] = nextTurnUserId ?? NSNull()
        data["gameResult"] = gameResult ?? NSNull()
        data["winningCells"] = winningCells ?? NSNull()

        try await ref.updateData(data)
    }

    func resetConnect4Game(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = gameDataRef(coupleId: coupleId, gameId: gameId)

        let snap = try await ref.getDocument()
        guard snap.exists,
              let existing = try? snap.data(as: Connect4GameData.self),
              let redPlayer = existing.redPlayerId else { return }

        try await client.set(ref, [
            "board": Connect4GameData.emptyBoard(),
            "currentTurnUserId": redPlayer,
            "gameResult": NSNull(),
            "lastColumnPlayed": NSNull(),
            "winningCells": NSNull()
        ], merge: true)
    }
}
