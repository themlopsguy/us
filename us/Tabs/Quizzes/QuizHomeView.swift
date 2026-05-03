//
//  QuizHomeView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Root view of the Quiz sub-tab: lists all topics from the bundled catalog.
/// Tapping a topic pushes `QuizListScreen` onto the parent NavigationStack
/// via a value-based navigation destination.
struct QuizHomeView: View {
    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    @State private var selectedTopic: QuizTopic?

    private let topics: [QuizTopic] = QuizCatalog.shared.topics

    var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    
                    QuizTopicsListView(
                        topics: topics,
                        progressFor: { progress(for: $0) },
                        onSelect: { selectedTopic = $0 }
                    )
                }
                .padding()
            }
            .navigationDestination(item: $selectedTopic) { topic in
                QuizListScreen(topic: topic)
            }
            .task {
                await quizAnswersStore.refresh()
            }
        }

    /// Fraction of a topic's quizzes that both partners have completed.
    /// Returns 0 for empty topics so the ring renders cleanly.
    private func progress(for topic: QuizTopic) -> Double {
        guard !topic.quizzes.isEmpty else { return 0 }
        let completed = topic.quizzes.reduce(0) { running, quiz in
            running + (quizAnswersStore.status(for: quiz.id) == .completed ? 1 : 0)
        }
        return Double(completed) / Double(topic.quizzes.count)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Topics")
                .modifier(Theme.Typography.LargeTitleStyle())
                .foregroundStyle(Theme.Colors.dark)
        }
    }
}

#if DEBUG
#Preview {
    let session = SessionStore.preview(userID: "preview-user")
    let couple = CoupleStore.previewWithCouple()
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    return NavigationStack {
        QuizHomeView()
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(answers)
    }
}
#endif
