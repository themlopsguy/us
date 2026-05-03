//
//  QuizHost.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Single navigation destination for a quiz. Hosts either the player or the
/// results view at the same nav-stack level, so finishing the quiz swaps the
/// player out for the results view in place — "back" then pops straight to
/// the quiz list instead of the last question.
struct QuizHost: View {
    let quiz: Quiz

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    @State private var mode: Mode
    @State private var isDraft: Bool = false

    enum Mode: Equatable {
        case play
        case results
    }

    init(quiz: Quiz, startInResults: Bool) {
        self.quiz = quiz
        self._mode = State(initialValue: startInResults ? .results : .play)
    }

    var body: some View {
        Group {
            switch mode {
            case .play:
                QuizPlayerView(quiz: quiz, isDraft: isDraft, onFinish: {
                    isDraft = false
                    withAnimation(.easeInOut(duration: 0.2)) {
                        mode = .results
                    }
                })
            case .results:
                QuizResultsView(quiz: quiz, onRedo: {
                    isDraft = true
                    withAnimation(.easeInOut(duration: 0.2)) {
                        mode = .play
                    }
                })
            }
        }
    }
}

#if DEBUG
private func quizHostPreviewQuiz() -> Quiz {
    Quiz(
        id: "preview_host_wyr",
        title: "Would You Rather",
        category: .wouldYouRather,
        order: 1,
        questions: [
            QuizQuestion(
                id: "wyr_q1",
                prompt: "Would you rather…",
                optionA: "Travel the world for a year",
                optionB: "Own your dream home",
                optionAEmoji: "✈️",
                optionBEmoji: "🏡"
            ),
            QuizQuestion(
                id: "wyr_q2",
                prompt: "Would you rather…",
                optionA: "Read minds",
                optionB: "Be invisible at will",
                optionAEmoji: "🧠",
                optionBEmoji: "👻"
            ),
        ]
    )
}

private struct QuizHostPreviewHost: View {
    let quiz: Quiz
    let startInResults: Bool
    let seedAnswers: Bool

    var body: some View {
        let session = SessionStore.preview(userID: "preview-user")
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)
        let couple = CoupleStore.previewWithCouple()
        let answers: QuizAnswersStore = {
            if seedAnswers {
                return QuizAnswersStore.preview(
                    sessionStore: session,
                    coupleStore: couple,
                    quizId: quiz.id,
                    myAnswers: ["wyr_q1": "A", "wyr_q2": "B"],
                    partnerAnswers: ["wyr_q1": "A", "wyr_q2": "A"]
                )
            } else {
                return QuizAnswersStore(sessionStore: session, coupleStore: couple)
            }
        }()

        return NavigationStack {
            QuizHost(quiz: quiz, startInResults: startInResults)
                .environmentObject(session)
                .environmentObject(profile)
                .environmentObject(couple)
                .environmentObject(answers)
        }
    }
}

#Preview("Play mode") {
    QuizHostPreviewHost(
        quiz: quizHostPreviewQuiz(),
        startInResults: false,
        seedAnswers: false
    )
}

#Preview("Results mode") {
    QuizHostPreviewHost(
        quiz: quizHostPreviewQuiz(),
        startInResults: true,
        seedAnswers: true
    )
}
#endif
