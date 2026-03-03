//
//  QuizState.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct QuizState: Codable {
    var activeQuestionId: String?
    var setAt: Date?
    var setBy: String?
}

