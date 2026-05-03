//
//  QuizChatMessage.swift
//  us
//
//  Created by Grant Rosario on 4/25/26.
//

import Foundation
import FirebaseFirestore

/// One chat message in a quiz's per-couple thread. Stored at
/// `couples/{coupleId}/quizChats/{quizId}/messages/{messageId}`.
struct QuizChatMessage: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    let senderUID: String
    let text: String
    let createdAt: Date?

    init(id: String? = nil, senderUID: String, text: String, createdAt: Date? = nil) {
        self.id = id
        self.senderUID = senderUID
        self.text = text
        self.createdAt = createdAt
    }
}
