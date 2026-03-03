//
//  Goal.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct Goal: Codable, Identifiable {
    enum Category: String, Codable {
        case dates
        case travel
        case chores
        case events
        case other
    }

    enum Status: String, Codable {
        case open
        case done
    }

    var id: String?

    var title: String
    var notes: String
    var category: Category
    var status: Status

    var dueDate: Date?

    var createdAt: Date
    var createdBy: String
    var updatedAt: Date
    var updatedBy: String

    var completedAt: Date?
    var completedBy: String?
}

