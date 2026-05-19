//
//  QuizDeepLinkRouter.swift
//  us
//
//  Created by Grant Rosario on 5/2/26.
//

import Foundation
import Combine

/// Holds a pending deep-link target for the Quiz tab. Set when a push
/// notification is tapped; consumed (cleared) by `QuizHomeView` after it
/// navigates to the right destination.
@MainActor
final class QuizDeepLinkRouter: ObservableObject {

    static let shared = QuizDeepLinkRouter()

    enum Target: Equatable {
        /// Open the topic's quiz list screen (Scenario A — partner finished
        /// first, viewer hasn't taken the quiz yet).
        case topic(topicId: String)
        /// Open the quiz's results screen (Scenario B — both partners are
        /// done, viewer is being invited to compare).
        case quizResults(topicId: String, quizId: String)
    }

    @Published var pendingTarget: Target?

    private init() {}

    /// Parses an FCM `data` payload from a tapped notification. No-ops for
    /// payloads that aren't a quiz_completed type.
    func handleNotificationPayload(_ userInfo: [AnyHashable: Any]) {
        guard let type = userInfo["type"] as? String, type == "quiz_completed" else { return }
        let destination = userInfo["destination"] as? String ?? "quiz_topic"
        let topicId = userInfo["topicId"] as? String ?? ""
        let quizId = userInfo["quizId"] as? String ?? ""
        guard !topicId.isEmpty else { return }

        switch destination {
        case "quiz_results":
            guard !quizId.isEmpty else {
                pendingTarget = .topic(topicId: topicId)
                return
            }
            pendingTarget = .quizResults(topicId: topicId, quizId: quizId)
        default:
            pendingTarget = .topic(topicId: topicId)
        }
    }

    func consume() {
        pendingTarget = nil
    }
}
