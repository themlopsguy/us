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
        let ref = FirestorePaths.gameSessionDoc(
            coupleId: coupleId,
            gameId: gameId,
            db: client.db
        )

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

    /// Adds the current user to the session's participants array using arrayUnion.
    func joinSession(coupleId: String, gameId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(
            coupleId: coupleId,
            gameId: gameId,
            db: client.db
        )

        try await ref.updateData([
            "participants": FieldValue.arrayUnion([uid]),
            "status": CoupleGameSessionStatus.active.rawValue,
            "isActive": true,
            "updatedAt": Date()
        ])
    }

    func fetchSession(coupleId: String, gameId: String) async throws -> CoupleGameSession {
        let ref = FirestorePaths.gameSessionDoc(
            coupleId: coupleId,
            gameId: gameId,
            db: client.db
        )

        let snap = try await ref.getDocument()
        guard snap.exists else {
            return CoupleGameSession(
                id: gameId,
                gameId: gameId,
                coupleId: coupleId,
                status: .notStarted,
                isActive: false,
                startedBy: nil,
                currentTurnUserId: nil,
                startedAt: nil,
                updatedAt: nil,
                completedAt: nil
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
        let ref = FirestorePaths.gameSessionDoc(
            coupleId: coupleId,
            gameId: gameId,
            db: client.db
        )

        return ref.addSnapshotListener { snap, err in
            Task { @MainActor in
                if let err {
                    onChange(.failure(err))
                    return
                }

                guard let snap else {
                    onChange(.success(
                        CoupleGameSession(
                            id: gameId,
                            gameId: gameId,
                            coupleId: coupleId,
                            status: .notStarted,
                            isActive: false,
                            startedBy: nil,
                            currentTurnUserId: nil,
                            startedAt: nil,
                            updatedAt: nil,
                            completedAt: nil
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
                                id: gameId,
                                gameId: gameId,
                                coupleId: coupleId,
                                status: .notStarted,
                                isActive: false,
                                startedBy: nil,
                                currentTurnUserId: nil,
                                startedAt: nil,
                                updatedAt: nil,
                                completedAt: nil
                            )
                        ))
                    }
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }

    func clearSession(coupleId: String, gameId: String) async throws {
        _ = try requireUID()

        let ref = FirestorePaths.gameSessionDoc(
            coupleId: coupleId,
            gameId: gameId,
            db: client.db
        )

        try await ref.delete()
    }

    // MARK: - Drawing Challenge

    /// Assigns drawer/guesser roles and sets the phase to roleReveal.
    func assignDrawingRoles(
        coupleId: String,
        gameId: String,
        drawerUserId: String,
        guesserUserId: String
    ) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await client.set(ref, [
            "drawerUserId": drawerUserId,
            "guesserUserId": guesserUserId,
            "drawingGamePhase": DrawingGamePhase.roleReveal.rawValue,
            "strokes": [Any](),
            "targetWord": NSNull(),
            "updatedAt": Date()
        ], merge: true)
    }

    /// Advances the drawing game phase.
    func setDrawingGamePhase(
        coupleId: String,
        gameId: String,
        phase: DrawingGamePhase
    ) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await client.set(ref, [
            "drawingGamePhase": phase.rawValue,
            "updatedAt": Date()
        ], merge: true)
    }

    /// Sets the target word that the guesser must guess.
    func setTargetWord(
        coupleId: String,
        gameId: String,
        word: String
    ) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await client.set(ref, [
            "targetWord": word.lowercased().trimmingCharacters(in: .whitespacesAndNewlines),
            "drawingGamePhase": DrawingGamePhase.drawing.rawValue,
            "drawingStartedAt": Date(),
            "wrongGuesses": [String](),
            "updatedAt": Date()
        ], merge: true)
    }

    /// Updates the active (in-progress) stroke being drawn. Called frequently
    /// while the drawer's finger is moving to provide real-time sync.
    func updateActiveStroke(
        coupleId: String,
        gameId: String,
        points: [DrawingPoint]
    ) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        let encoded = try points.map { try Firestore.Encoder().encode($0) }

        try await ref.updateData([
            "activeStroke": encoded
        ])
    }

    /// Completes the active stroke: appends it to strokes array and clears activeStroke.
    func completeActiveStroke(
        coupleId: String,
        gameId: String,
        stroke: DrawingStroke
    ) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        let encoded = try Firestore.Encoder().encode(stroke)

        try await ref.updateData([
            "strokes": FieldValue.arrayUnion([encoded]),
            "activeStroke": [Any]()
        ])
    }

    /// Clears all strokes and the active stroke from the canvas.
    func clearStrokes(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await ref.updateData([
            "strokes": [Any](),
            "activeStroke": [Any]()
        ])
    }

    /// Marks the current user as having left the game, so the partner sees a notification.
    func leaveGame(coupleId: String, gameId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await ref.updateData([
            "partnerLeftGame": uid,
            "updatedAt": Date()
        ])
    }

    /// Marks the game as won so the drawer sees the win alert.
    func setGameWon(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await ref.updateData([
            "gameResult": "won",
            "drawingGamePhase": DrawingGamePhase.completed.rawValue,
            "updatedAt": Date()
        ])
    }

    /// Records a wrong guess. Returns the updated count.
    func recordWrongGuess(coupleId: String, gameId: String, guess: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await ref.updateData([
            "wrongGuesses": FieldValue.arrayUnion([guess]),
            "updatedAt": Date()
        ])
    }

    /// Sets the game result (e.g. "timeUp", "tooManyGuesses") and marks phase as completed.
    func setGameLost(coupleId: String, gameId: String, reason: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await ref.updateData([
            "gameResult": reason,
            "drawingGamePhase": DrawingGamePhase.completed.rawValue,
            "updatedAt": Date()
        ])
    }

    /// Resets drawing game fields for a new round (play again).
    func resetDrawingGame(coupleId: String, gameId: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.gameSessionDoc(coupleId: coupleId, gameId: gameId, db: client.db)

        try await client.set(ref, [
            "drawerUserId": NSNull(),
            "guesserUserId": NSNull(),
            "targetWord": NSNull(),
            "strokes": [Any](),
            "activeStroke": [Any](),
            "drawingGamePhase": NSNull(),
            "status": CoupleGameSessionStatus.active.rawValue,
            "updatedAt": Date()
        ], merge: true)
    }
}
