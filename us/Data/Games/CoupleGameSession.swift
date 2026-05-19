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

// MARK: - Drawing Challenge Types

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

// MARK: - Drawing Game Data (sub-document)

struct DrawingGameData: Codable, Hashable {
    var drawingGamePhase: DrawingGamePhase?
    var drawerUserId: String?
    var guesserUserId: String?
    var targetWord: String?
    var strokes: [DrawingStroke]?
    var activeStroke: [DrawingPoint]?
    var partnerLeftGame: String?
    var drawingStartedAt: Date?
    var wrongGuesses: [String]?
    var gameResult: String?

    init(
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
        completedAt: Date? = nil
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
    }

    var bothParticipantsJoined: Bool {
        (participants?.count ?? 0) >= 2
    }
}
