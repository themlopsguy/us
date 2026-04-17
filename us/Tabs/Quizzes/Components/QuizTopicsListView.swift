//
//  QuizTopicsListView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Reusable component that renders a vertical list of topic cards.
/// Caller owns the data source and the tap handler, so the same component
/// can be used on the Quiz home, a "suggested topics" section, etc.
struct QuizTopicsListView: View {
    let topics: [QuizTopic]
    let onSelect: (QuizTopic) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(topics) { topic in
                Button {
                    onSelect(topic)
                } label: {
                    QuizTopicCard(topic: topic)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct QuizTopicCard: View {
    let topic: QuizTopic

    var body: some View {
        HStack(spacing: 14) {
            Text(topic.emoji)
                .font(.system(size: 28))
                .frame(width: 52, height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.Colors.tertiary.opacity(0.6))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(topic.title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text("\(topic.quizzes.count) \(topic.quizzes.count == 1 ? "quiz" : "quizzes")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.tertiary)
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
}
