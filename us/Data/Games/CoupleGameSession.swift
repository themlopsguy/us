//
//  CoupleGameSession.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import Foundation
import FirebaseFirestore

enum CoupleGameSessionStatus: String, Codable, Hashable {
    case notStarted
    case waiting
    case active
    case paused
    case completed
}

// MARK: - Drawing Challenge

enum DrawingGamePhase: String, Codable, Hashable {
    case roleReveal
    case wordEntry
    case drawing
    case completed
}

struct DrawingPoint: Codable, Hashable {
    let x: Double
    let y: Double
}

struct DrawingStroke: Codable, Hashable {
    let points: [DrawingPoint]
}

// MARK: - Session

struct CoupleGameSession: Codable, Identifiable, Hashable {
    @DocumentID var id: String?

    let gameId: String
    let coupleId: String
    let status: CoupleGameSessionStatus
    let isActive: Bool
    let startedBy: String?
    let currentTurnUserId: String?
    let initiatedBy: String?
    let participants: [String]?
    let startedAt: Date?
    let updatedAt: Date?
    let completedAt: Date?

    // Drawing Challenge fields
    let drawingGamePhase: DrawingGamePhase?
    let drawerUserId: String?
    let guesserUserId: String?
    let targetWord: String?
    let strokes: [DrawingStroke]?
    /// Points of the stroke currently being drawn, streamed in real-time.
    let activeStroke: [DrawingPoint]?
    /// Set to the UID of the user who left the game early.
    let partnerLeftGame: String?
    /// Timestamp when the drawing phase began (used for the 60s countdown).
    let drawingStartedAt: Date?
    /// Wrong guesses made by the guesser (max 3).
    let wrongGuesses: [String]?
    /// Outcome of the game: "won", "timeUp", or "tooManyGuesses".
    let gameResult: String?

    init(
        id: String? = nil,
        gameId: String,
        coupleId: String,
        status: CoupleGameSessionStatus,
        isActive: Bool,
        startedBy: String? = nil,
        currentTurnUserId: String? = nil,
        initiatedBy: String? = nil,
        participants: [String]? = nil,
        startedAt: Date? = nil,
        updatedAt: Date? = nil,
        completedAt: Date? = nil,
        drawingGamePhase: DrawingGamePhase? = nil,
        drawerUserId: String? = nil,
        guesserUserId: String? = nil,
        targetWord: String? = nil,
        strokes: [DrawingStroke]? = nil,
        activeStroke: [DrawingPoint]? = nil,
        partnerLeftGame: String? = nil,
        drawingStartedAt: Date? = nil,
        wrongGuesses: [String]? = nil,
        gameResult: String? = nil
    ) {
        self.id = id
        self.gameId = gameId
        self.coupleId = coupleId
        self.status = status
        self.isActive = isActive
        self.startedBy = startedBy
        self.currentTurnUserId = currentTurnUserId
        self.initiatedBy = initiatedBy
        self.participants = participants
        self.startedAt = startedAt
        self.updatedAt = updatedAt
        self.completedAt = completedAt
        self.drawingGamePhase = drawingGamePhase
        self.drawerUserId = drawerUserId
        self.guesserUserId = guesserUserId
        self.targetWord = targetWord
        self.strokes = strokes
        self.activeStroke = activeStroke
        self.partnerLeftGame = partnerLeftGame
        self.drawingStartedAt = drawingStartedAt
        self.wrongGuesses = wrongGuesses
        self.gameResult = gameResult
    }

    /// True when both couple members have joined the session.
    var bothParticipantsJoined: Bool {
        (participants?.count ?? 0) >= 2
    }
}
