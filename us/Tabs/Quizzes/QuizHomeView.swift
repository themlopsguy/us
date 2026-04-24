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

                QuizTopicsListView(topics: topics) { topic in
                    selectedTopic = topic
                }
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

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Pick a topic")
                .font(.title2.weight(.semibold))
            Text("Answer on your own time. Compare once you both finish.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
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
