//
//  InviteCode.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct InviteCode: Codable {
    enum Status: String, Codable {
        case active
        case used
        case revoked
    }

    /// Points to couples/{coupleId}
    var coupleId: String

    var createdAt: Date
    var createdBy: String

    var status: Status

    var usedBy: String?
    var usedAt: Date?

    var revokedBy: String?
    var revokedAt: Date?
}

