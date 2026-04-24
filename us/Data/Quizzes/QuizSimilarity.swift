//
//  QuizSimilarity.swift
//  us
//
//  Created by Grant Rosario on 4/22/26.
//

import Foundation

/// Pure scoring for how similarly the two partners answered a quiz.
/// Used by the results header gauge. Kept view-free so it can be unit-tested.
enum QuizSimilarity {
    /// Returns similarity in [0, 1]. Nil when we can't produce a meaningful
    /// score — either partner hasn't completed, or every question had both
    /// partners skip (no comparable data).
    ///
    /// Per-question scoring:
    /// - `agreeOrDisagree`: graded by distance on the 1–5 scale.
    ///   Same = 1.0, off by 1 = 0.75, ..., off by 4 = 0.0.
    /// - All other strict categories: 1.0 for an exact match, else 0.0.
    ///
    /// Skip handling:
    /// - Both skipped → question is excluded from the denominator (no data).
    /// - Exactly one skipped → counted as a mismatch (0.0).
    static func score(
        quiz: Quiz,
        mySubmission: QuizSubmission?,
        partnerSubmission: QuizSubmission?
    ) -> Double? {
        guard
            let mine = mySubmission, mine.isCompleted,
            let theirs = partnerSubmission, theirs.isCompleted
        else {
            return nil
        }

        var total: Double = 0
        var count: Int = 0

        for question in quiz.questions {
            let mineAns = mine.answers[question.id]
            let theirsAns = theirs.answers[question.id]

            let mineSkipped = Self.isSkipped(mineAns)
            let theirsSkipped = Self.isSkipped(theirsAns)

            if mineSkipped && theirsSkipped { continue }

            count += 1
            if mineSkipped || theirsSkipped { continue } // mismatch, adds 0

            // Safe-unwrap: not-skipped means non-nil and non-empty per `isSkipped`.
            total += perQuestionScore(
                category: quiz.category,
                my: mineAns!,
                their: theirsAns!
            )
        }

        guard count > 0 else { return nil }
        return total / Double(count)
    }

    private static func isSkipped(_ answer: String?) -> Bool {
        guard let a = answer, !a.isEmpty else { return true }
        return a == "skip"
    }

    private static func perQuestionScore(
        category: QuizCategory,
        my: String,
        their: String
    ) -> Double {
        switch category {
        case .agreeOrDisagree:
            guard let a = Int(my), let b = Int(their) else {
                return my == their ? 1.0 : 0.0
            }
            let distance = abs(a - b)
            return max(0, 1.0 - Double(distance) / 4.0)
        default:
            return my == their ? 1.0 : 0.0
        }
    }
}
