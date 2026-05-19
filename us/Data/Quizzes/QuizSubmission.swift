//
//  QuizSubmission.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation
import FirebaseFirestore

/// One user's progress/answers on a single quiz.
/// Answer values:
///   - wouldYouRather / thisOrThat: "A" or "B"
///   - whosMoreLikelyTo: the chosen partner's UID
struct QuizSubmission: Codable, Hashable {
    var answers: [String: String]
    var startedAt: Date
    var completedAt: Date?

    init(answers: [String: String] = [:], startedAt: Date = Date(), completedAt: Date? = nil) {
        self.answers = answers
        self.startedAt = startedAt
        self.completedAt = completedAt
    }

    var isCompleted: Bool { completedAt != nil }

    // Custom decoder: tolerate missing fields so partial Firestore docs
    // (e.g. a submission created via dotted-path update) don't crash the
    // entire fetch.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.answers = try container.decodeIfPresent([String: String].self, forKey: .answers) ?? [:]
        self.startedAt = try container.decodeIfPresent(Date.self, forKey: .startedAt) ?? Date()
        self.completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}

/// Per-couple document at `couples/{coupleId}/quizAnswers/{quizId}`.
/// `submissions` is keyed by UID so each member writes only to their own sub-map.
struct QuizAnswersDoc: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    let quizId: String
    /// Denormalized so the Cloud Function (and any future server-side
    /// consumer) can format push notifications without needing to load
    /// the bundled iOS catalog. Optional for backward compat with docs
    /// written before these fields existed.
    var quizTitle: String?
    var topicId: String?
    var submissions: [String: QuizSubmission]

    init(
        id: String? = nil,
        quizId: String,
        quizTitle: String? = nil,
        topicId: String? = nil,
        submissions: [String: QuizSubmission] = [:]
    ) {
        self.id = id
        self.quizId = quizId
        self.quizTitle = quizTitle
        self.topicId = topicId
        self.submissions = submissions
    }
}

/// Derived status for a quiz from the viewer's perspective.
enum QuizStatus: Hashable {
    case unanswered
    case waitingOnPartner       // viewer completed, partner hasn't
    case partnerWaitingOnYou    // partner completed, viewer hasn't
    case completed              // both completed
}
