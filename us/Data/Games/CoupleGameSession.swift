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

    /// True when both couple members have joined the session.
    var bothParticipantsJoined: Bool {
        (participants?.count ?? 0) >= 2
    }
}
