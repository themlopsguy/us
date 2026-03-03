//
//  SelectedQuizQuestion.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct SelectedQuizQuestion: Codable, Identifiable {
    var id: String?

    var questionId: String
    var selectedAt: Date
    var selectedBy: String

    var note: String?
}

