//
//  Goal.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

struct GoalCard: Codable, Identifiable, Hashable {
    @DocumentID var id: String?

    var title: String              // card title
    var emoji: String              // card icon, ex: "🏡"
    var colorKey: String           // ex: "blue", "pink", "sage"
    var sortOrder: Int

    var items: [GoalItem]

    var createdAt: Date
    var createdBy: String
    var updatedAt: Date
    var updatedBy: String
}

struct GoalItem: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var notes: String
    var status: Status
    var dueDate: Date?
    var completedAt: Date?
    var completedBy: String?

    enum Status: String, Codable, CaseIterable, Hashable {
        case open
        case done
    }
}
