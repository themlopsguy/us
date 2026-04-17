//
//  QuizListScreen.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Lists every quiz within a topic. Tapping a quiz pushes `QuizHost`, which
/// decides whether to start in play mode or jump straight to results.
struct QuizListScreen: View {
    let topic: QuizTopic

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    @State private var openedQuiz: Quiz?

    private var sortedQuizzes: [Quiz] {
        topic.quizzes.sorted { $0.order < $1.order }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                QuizListView(
                    quizzes: sortedQuizzes,
                    statusFor: { quizAnswersStore.status(for: $0.id) },
                    onSelect: { openedQuiz = $0 }
                )
            }
            .padding()
        }
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $openedQuiz) { quiz in
            QuizHost(
                quiz: quiz,
                startInResults: quizAnswersStore.mySubmission(quizId: quiz.id)?.isCompleted == true
            )
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Text(topic.emoji)
                .font(.system(size: 40))
            VStack(alignment: .leading, spacing: 4) {
                Text(topic.title)
                    .font(.title2.weight(.semibold))
                Text("\(topic.quizzes.count) \(topic.quizzes.count == 1 ? "quiz" : "quizzes")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
