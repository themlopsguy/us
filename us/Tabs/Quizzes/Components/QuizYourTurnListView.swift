//
//  QuizYourTurnListView.swift
//  us
//
//  Created by Grant Rosario on 5/4/26.
//

import SwiftUI

/// Horizontal scrollable strip of quiz cards for quizzes where the partner
/// has completed but the current user hasn't yet. Only rendered when there
/// is at least one such quiz.
struct QuizYourTurnListView: View {
    let quizzes: [Quiz]
    let onSelect: (Quiz) -> Void

    @State private var pressedQuizId: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Turn")
                .modifier(Theme.Typography.HeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(quizzes) { quiz in
                        Button {
                            onSelect(quiz)
                        } label: {
                            YourTurnCardView(
                                quiz: quiz,
                                isPressed: pressedQuizId == quiz.id
                            )
                        }
                        .buttonStyle(
                            YourTurnPressReportingButtonStyle { pressed in
                                pressedQuizId = pressed
                                    ? quiz.id
                                    : (pressedQuizId == quiz.id ? nil : pressedQuizId)
                            }
                        )
                    }
                }
                .padding(.bottom, 4)
                .padding(.top, 2)
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
        }
    }
}

private struct YourTurnPressReportingButtonStyle: ButtonStyle {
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

private struct YourTurnCardView: View {
    let quiz: Quiz
    let isPressed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(quiz.title)
                        .modifier(Theme.Typography.CaptionStyle())
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.dark)
                        .lineLimit(3)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()

                    Text(categoryLabel)
                        .modifier(Theme.Typography.TinyCaptionStyle())
                        .foregroundStyle(Theme.Colors.dark.opacity(0.5))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
                
                Spacer()

                Group {
                    if let asset = QuizIcon.assetName(for: quiz.title) {
                        Image(asset)
                            .resizable()
                            .scaledToFit()
                            .padding(4)
                    } else {
                        Image(systemName: categoryIcon)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primaryDark)
                    }
                }
                .frame(height: 88)
                .rotationEffect(.degrees(iconTilt))
            }

            //Spacer(minLength: 0)

//            HStack(spacing: 4) {
//                Text("Your Turn")
//                    .modifier(Theme.Typography.TinyCaptionStyle())
//                    .foregroundStyle(Theme.Colors.primary)
//                    .fontWeight(.semibold)
//            }
//            .padding(.horizontal, 10)
//            .padding(.vertical, 6)
//            .background(Capsule().stroke(Theme.Colors.primary))
        }
        .frame(minWidth: 150, idealWidth: 160, maxWidth: 180)
        .frame(height: 100)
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
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .offset(y: isPressed ? 3 : 0)
        .animation(.easeOut(duration: 0.12), value: isPressed)
    }

    private var iconTilt: Double {
        let hash = quiz.id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return hash.isMultiple(of: 2) ? -8 : 8
    }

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
             category: .neverHaveIEver, order: 4, questions: []),
    ]

    return ScrollView {
        QuizYourTurnListView(
            quizzes: quizzes,
            onSelect: { _ in }
        )
        //.padding()
    }
}
#endif
