//
//  QuizGameView.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import SwiftUI

struct QuizGameView: View {
    @EnvironmentObject private var quizBankStore: QuizBankStore
    @EnvironmentObject private var coupleQuizStore: CoupleQuizStore
    @EnvironmentObject private var coupleGameSessionStore: CoupleGameSessionStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                summaryCard

                section("Question Bank") {
                    Text("\(quizBankStore.questions.count) questions available")
                        .font(.headline)
                }

                section("Current Quiz Session") {
                    if let activeQuestion = activeQuestion {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Active Question")
                                .font(.headline)

                            Text(activeQuestion.prompt)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    } else if let selectedQuestion = firstSelectedQuestion {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Selected Question")
                                .font(.headline)

                            Text(selectedQuestion.prompt)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("No quiz questions have been selected for this couple yet.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Quiz")
        .task {
            await coupleGameSessionStore.activateSession(for: "quiz")
        }
    }

    private var activeQuestion: QuizQuestion? {
        guard let activeQuestionId = coupleQuizStore.state.activeQuestionId else {
            return nil
        }

        return quizBankStore.questions.first { $0.id == activeQuestionId }
    }

    private var firstSelectedQuestion: QuizQuestion? {
        guard let firstSelectedId = coupleQuizStore.selected.first?.questionId else {
            return nil
        }

        return quizBankStore.questions.first { $0.id == firstSelectedId }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quiz")
                .font(.title2.weight(.semibold))

            Text("This is the first game living inside the new Games architecture. We’re keeping the existing quiz data structure intact while moving the entry point under Games.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))

            content()
        }
    }
}
