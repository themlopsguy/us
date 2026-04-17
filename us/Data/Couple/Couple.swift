//
//  Couple.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct Couple: Codable {
    enum Status: String, Codable {
        case pending
        case active
    }

    var createdAt: Date
    var createdBy: String

    /// Exactly 1 or 2 members. (We enforce "max 2" in transaction + rules.)
    var members: [String]

    /// Optional but convenient for rules/logic.
    var memberCount: Int

    var status: Status

    // Later during onboarding
    var relationshipStartDate: Date?
    var title: String?
    
    var beginningThumbnailRef: String?
    var beginningThumbnailURL: String?

    /// Couple score — starts at 100 when the couple links up.
    var coupleScore: Int?
    
    var isSoloPending: Bool {
        status == .pending && memberCount == 1
    }

    var isLinked: Bool {
        status == .active && memberCount == 2
    }

    var canAcceptPartner: Bool {
        status == .pending && memberCount == 1
    }
}

