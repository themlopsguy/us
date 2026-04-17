//
//  QuizListView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Reusable component that renders a vertical list of quiz cards.
/// The caller supplies a status function so the same component can be
/// reused in different contexts (e.g. a topic's quizzes, a "recently
/// completed" strip, etc.) without the component needing access to
/// the answers store.
struct QuizListView: View {
    let quizzes: [Quiz]
    let statusFor: (Quiz) -> QuizStatus
    let onSelect: (Quiz) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(quizzes) { quiz in
                Button {
                    onSelect(quiz)
                } label: {
                    QuizCardView(quiz: quiz, status: statusFor(quiz))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct QuizCardView: View {
    let quiz: Quiz
    let status: QuizStatus

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: categoryIcon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.Colors.primaryDark)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.Colors.light)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(quiz.title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(categoryLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            StatusPill(status: status)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    private var categoryIcon: String {
        switch quiz.category {
        case .wouldYouRather: return "arrow.triangle.branch"
        case .thisOrThat: return "square.split.2x1"
        case .whosMoreLikelyTo: return "person.2"
        case .agreeOrDisagree: return "hand.thumbsup"
        case .neverHaveIEver: return "hand.raised"
        }
    }

    private var categoryLabel: String {
        switch quiz.category {
        case .wouldYouRather: return "Would You Rather"
        case .thisOrThat: return "This or That"
        case .whosMoreLikelyTo: return "Who's More Likely To"
        case .agreeOrDisagree: return "Agree or Disagree"
        case .neverHaveIEver: return "Never Have I Ever"
        }
    }
}

private struct StatusPill: View {
    let status: QuizStatus

    var body: some View {
        Text(label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(background)
            )
    }

    private var label: String {
        switch status {
        case .unanswered: return "New"
        case .inProgress: return "In Progress"
        case .waitingOnPartner: return "Waiting"
        case .partnerWaitingOnYou: return "Your Turn"
        case .completed: return "Done"
        }
    }

    private var foreground: Color {
        switch status {
        case .unanswered: return .secondary
        case .inProgress: return Theme.Colors.primaryDark
        case .waitingOnPartner: return Theme.Colors.primaryDark
        case .partnerWaitingOnYou: return .white
        case .completed: return .white
        }
    }

    private var background: Color {
        switch status {
        case .unanswered: return Color.gray.opacity(0.15)
        case .inProgress: return Theme.Colors.tertiary.opacity(0.6)
        case .waitingOnPartner: return Theme.Colors.tertiary.opacity(0.6)
        case .partnerWaitingOnYou: return Theme.Colors.primary
        case .completed: return Theme.Colors.dark
        }
    }
}
