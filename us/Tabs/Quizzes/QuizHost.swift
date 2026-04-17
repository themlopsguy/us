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
                QuizPlayerView(quiz: quiz, onFinish: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        mode = .results
                    }
                })
            case .results:
                QuizResultsView(quiz: quiz)
            }
        }
    }
}
