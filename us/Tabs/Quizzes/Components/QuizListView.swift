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

    /// Id of the currently press-down card, if any. Lifted here so the press
    /// state can drive the shadow on just the card's background (not the
    /// text/icon inside), using the same report-pressed-up pattern as the
    /// AgreeOrDisagree question buttons.
    @State private var pressedQuizId: String?

    private let columns: [GridItem] = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(quizzes) { quiz in
                Button {
                    onSelect(quiz)
                } label: {
                    QuizCardView(
                        quiz: quiz,
                        status: statusFor(quiz),
                        isPressed: pressedQuizId == quiz.id
                    )
                }
                .buttonStyle(
                    QuizCardPressReportingButtonStyle { pressed in
                        pressedQuizId = pressed
                            ? quiz.id
                            : (pressedQuizId == quiz.id ? nil : pressedQuizId)
                    }
                )
            }
        }
    }
}

/// Reports press state up to the parent without otherwise styling the
/// label. Matches the pattern used by AgreeOrDisagree / WouldYouRather
/// question buttons. Fires a rigid haptic on press-down so the tactile
/// tick lines up with the visual settle.
private struct QuizCardPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    let haptic = UIImpactFeedbackGenerator(style: .rigid)
                    haptic.prepare()
                    haptic.impactOccurred(intensity: 1.0)
                }
                onPressChanged(pressed)
            }
    }
}

private struct QuizCardView: View {
    let quiz: Quiz
    let status: QuizStatus
    let isPressed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(quiz.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.Colors.dark)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    Text(categoryLabel)
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.dark.opacity(0.5))
                        .lineLimit(2)
                }

                Group {
                    if let asset = QuizIcon.assetName(for: quiz.title) {
                        Image(asset)
                            .resizable()
                            .scaledToFit()
                            .padding(6)
                    } else {
                        // Fallback for quiz titles without a custom icon yet.
                        Image(systemName: categoryIcon)
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primaryDark)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: status == .unanswered ? 88 : 72)
                .rotationEffect(.degrees(iconTilt))
            }

            Spacer(minLength: 10)

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(cardBackgroundColor)
                .shadow(
                    color: .black.opacity(isPressed ? 0.0 : 0.25),
                    radius: 0,
                    y: isPressed ? 0 : 3
                )
        )
        .overlay(alignment: .bottomTrailing) {
            if status != .unanswered {
                StatusPill(status: status)
                    .padding(12)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .offset(y: isPressed ? 3 : 0)
        .animation(.easeOut(duration: 0.12), value: isPressed)
    }

    /// Stable pseudo-random tilt derived from the quiz id so the same card
    /// always tilts the same way (no re-randomizing on re-render), but the
    /// direction feels arbitrary across the grid.
    private var iconTilt: Double {
        let hash = quiz.id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return hash.isMultiple(of: 2) ? -8 : 8
    }

    /// Stable pseudo-random pastel background derived from the quiz id so the
    /// same card always renders the same tint across launches.
    private var cardBackgroundColor: Color {
        let palette: [Color] = [
            Color(hex: 0xFFE4E4),
            Color(hex: 0xFFECE4),
            Color(hex: 0xFFFAE4),
            Color(hex: 0xFBFFE4),
            Color(hex: 0xECFFE4),
            Color(hex: 0xE4FFE6),
            Color(hex: 0xE4FFF0),
            Color(hex: 0xE4FFFB),
            Color(hex: 0xE4F5FF),
            Color(hex: 0xE4E9FF),
            Color(hex: 0xE8E4FF),
            Color(hex: 0xF5E4FF),
            Color(hex: 0xFFE4FC),
            Color(hex: 0xFFE4EE)
        ]
        let hash = quiz.id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return palette[abs(hash) % palette.count]
    }

    private var categoryIcon: String {
        switch quiz.category {
        case .wouldYouRather: return "arrow.triangle.branch"
        case .thisOrThat: return "square.split.2x1"
        case .whosMoreLikelyTo: return "person.2"
        case .agreeOrDisagree: return "hand.thumbsup"
        case .neverHaveIEver: return "hand.raised"
        case .deepTalks: return "bubble.left.and.bubble.right"
        case .photoAnswer: return "camera"
        }
    }

    private var categoryLabel: String {
        switch quiz.category {
        case .wouldYouRather: return "Would You Rather"
        case .thisOrThat: return "This or That"
        case .whosMoreLikelyTo: return "Who's More Likely To"
        case .agreeOrDisagree: return "Agree or Disagree"
        case .neverHaveIEver: return "Never Have I Ever"
        case .deepTalks: return "Deep Talks"
        case .photoAnswer: return "Photo Answer"
        }
    }
}

/// Maps quiz titles to asset-catalog icon names in `quiz-icons/`.
/// Titles without an entry fall back to the category SF Symbol.
enum QuizIcon {
    private static let byTitle: [String: String] = [
        "Daily Life": "house",
        "Perfect Getaway": "palm-tree",
        "Love in the Little Things": "little-heart",
        "Weekend Energy": "cool-sun",
        "Opposite Attraction": "magnets",
        "Couple Life": "couple-hands",
        "Moody Foodie": "moody-chef",
        "Icebreakers": "broken-ice",
        "Getting Intimate": "lips"
        
    ]

    static func assetName(for title: String) -> String? {
        byTitle[title]
    }
}

private struct StatusPill: View {
    let status: QuizStatus

    var body: some View {
        HStack(spacing: 4) {
            Text(label)
            if status == .completed {
                Image(systemName: "chevron.right")
            }
        }
        .modifier(Theme.Typography.TinyCaptionStyle())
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
        case .waitingOnPartner: return "Waiting"
        case .partnerWaitingOnYou: return "Your Turn"
        case .completed: return "Results"
        }
    }

    private var foreground: Color {
        switch status {
        case .unanswered: return .secondary
        case .waitingOnPartner: return Theme.Colors.primaryDark
        case .partnerWaitingOnYou: return .white
        case .completed: return .white
        }
    }

    private var background: Color {
        switch status {
        case .unanswered: return Color.gray.opacity(0.15)
        case .waitingOnPartner: return Theme.Colors.tertiary.opacity(0.6)
        case .partnerWaitingOnYou: return Theme.Colors.primary
        case .completed: return Theme.Colors.dark
        }
    }
}

#if DEBUG
#Preview {
    let quizzes: [Quiz] = [
        Quiz(id: "p1", title: "Daily Life",
             category: .wouldYouRather, order: 1, questions: []),
        Quiz(id: "p2", title: "Perfect Getaway",
             category: .thisOrThat, order: 2, questions: []),
        Quiz(id: "p3", title: "Love in the Little Things",
             category: .whosMoreLikelyTo, order: 3, questions: []),
        Quiz(id: "p4", title: "Weekend Energy",
             category: .agreeOrDisagree, order: 4, questions: []),
        Quiz(id: "p5", title: "Opposite Attraction",
             category: .neverHaveIEver, order: 5, questions: []),
        Quiz(id: "p6", title: "Couple Life",
             category: .deepTalks, order: 6, questions: []),
        Quiz(id: "p7", title: "Moody Foodie",
             category: .photoAnswer, order: 7, questions: []),
        Quiz(id: "p8", title: "Icebreakers",
             category: .wouldYouRather, order: 7, questions: []),
    ]

    // One quiz per status so every pill state renders.
    let statuses: [String: QuizStatus] = [
        "p1": .unanswered,
        "p2": .unanswered,
        "p3": .waitingOnPartner,
        "p4": .partnerWaitingOnYou,
        "p5": .completed,
        "p6": .unanswered,
        "p7": .waitingOnPartner,
    ]

    return ScrollView {
        QuizListView(
            quizzes: quizzes,
            statusFor: { statuses[$0.id] ?? .unanswered },
            onSelect: { _ in }
        )
        .padding()
    }
}
#endif
