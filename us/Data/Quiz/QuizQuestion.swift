//
//  QuizQuestion.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct QuizQuestion: Codable, Identifiable {
    var id: String?

    var prompt: String
    var category: String
    var isActive: Bool

    var createdAt: Date
    var updatedAt: Date
}
