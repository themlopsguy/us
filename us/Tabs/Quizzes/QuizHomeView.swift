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
    @EnvironmentObject private var coupleStore: CoupleStore

    @State private var selectedTopic: QuizTopic?
    /// Quiz id to auto-push inside the topic on first appear — non-nil only
    /// when arriving via a "quiz_results" deep link.
    @State private var pendingInitialQuizId: String?
    @State private var directQuiz: Quiz?

    @ObservedObject private var quizDeepLink = QuizDeepLinkRouter.shared

    private let topics: [QuizTopic] = QuizCatalog.shared.topics

    var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !yourTurnQuizzes.isEmpty {
                        QuizYourTurnListView(
                            quizzes: yourTurnQuizzes,
                            onSelect: { quiz in
                                directQuiz = quiz
                            }
                        )
                    }

                    VStack(alignment: .leading, spacing: 20) {
                        header

                        QuizTopicsListView(
                            topics: topics,
                            progressFor: { progress(for: $0) },
                            onSelect: {
                                pendingInitialQuizId = nil
                                selectedTopic = $0
                            }
                        )
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .scrollIndicators(.hidden)
            .navigationDestination(item: $selectedTopic) { topic in
                QuizListScreen(
                    topic: topic,
                    initialQuizId: pendingInitialQuizId
                )
            }
            .navigationDestination(item: $directQuiz) { quiz in
                QuizHost(quiz: quiz, startInResults: false)
            }
            .task(id: coupleStore.coupleId) {
                guard coupleStore.coupleId != nil else { return }
                await quizAnswersStore.refresh()
            }
            .onChange(of: quizDeepLink.pendingTarget, initial: true) { _, target in
                handleDeepLink(target)
            }
        }

    private func handleDeepLink(_ target: QuizDeepLinkRouter.Target?) {
        guard let target else { return }
        switch target {
        case .topic(let topicId):
            guard let topic = topics.first(where: { $0.id == topicId }) else {
                quizDeepLink.consume()
                return
            }
            pendingInitialQuizId = nil
            selectedTopic = topic
            // Defer the consume so MainTabView / GamesTabView observers have
            // a chance to react to the non-nil target first. Without this,
            // SwiftUI may deliver the nil clear before the upstream tabs
            // have switched, leaving the user on the default tab.
            Task { @MainActor in
                quizDeepLink.consume()
            }
        case .quizResults(let topicId, let quizId):
            guard let topic = topics.first(where: { $0.id == topicId }) else {
                quizDeepLink.consume()
                return
            }
            pendingInitialQuizId = quizId
            selectedTopic = topic
            Task { @MainActor in
                quizDeepLink.consume()
            }
        }
    }

    private var yourTurnQuizzes: [Quiz] {
        topics.flatMap(\.quizzes).filter {
            quizAnswersStore.status(for: $0.id) == .partnerWaitingOnYou
        }
    }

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
