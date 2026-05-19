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
    /// Optional quiz id to auto-push on appear (used for deep-linking from
    /// a "see how you compare" push notification). Cleared once handled.
    var initialQuizId: String? = nil

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore
    @EnvironmentObject private var sessionStore: SessionStore
    @EnvironmentObject private var coupleStore: CoupleStore

    @State private var openedQuiz: Quiz?
    @State private var filter: QuizFilter = .all
    @State private var partnerName: String = "your partner"
    @State private var didHandleInitialQuiz: Bool = false

    /// Size of the topic icon rendered next to the title.
    private let headerIconSize: CGFloat = 45
    /// Subtle tilt (in degrees) applied to the topic icon.
    private let headerIconTilt: Double = -8

    private enum QuizFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case taken = "Taken"
        case untaken = "Untaken"
        case completed = "Completed"

        var id: String { rawValue }
    }

    private var sortedQuizzes: [Quiz] {
        topic.quizzes.sorted { $0.order < $1.order }
    }

    private func quizzes(for filter: QuizFilter) -> [Quiz] {
        sortedQuizzes.filter { quiz in
            switch filter {
            case .all:
                return true
            case .taken:
                return quizAnswersStore.status(for: quiz.id) == .waitingOnPartner
            case .untaken:
                let status = quizAnswersStore.status(for: quiz.id)
                return status == .unanswered || status == .partnerWaitingOnYou
            case .completed:
                return quizAnswersStore.status(for: quiz.id) == .completed
            }
        }
    }

    var body: some View {
        Backgrounds.PrimaryBackgroundContainer {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 12) {
                    header
                        .padding(.horizontal)
                    filterBar
                }
                .padding(.top)
                
                TabView(selection: $filter) {
                    ForEach(QuizFilter.allCases) { option in
                        Group {
                            let visible = quizzes(for: option)
                            if visible.isEmpty && option != .all {
                                emptyState(for: option)
                            } else {
                                ScrollView {
                                    QuizListView(
                                        quizzes: visible,
                                        statusFor: { quizAnswersStore.status(for: $0.id) },
                                        onSelect: { openedQuiz = $0 }
                                    )
                                    .padding(.horizontal)
                                    .padding(.vertical)
                                }
                            }
                        }
                        .tag(option)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea(.container, edges: .bottom)
                .animation(.easeInOut(duration: 0.2), value: filter)
            }
            .task(id: coupleStore.coupleId) {
                guard coupleStore.coupleId != nil else { return }
                await quizAnswersStore.refresh()
                autoPushInitialQuizIfNeeded()
            }
            .task {
                await loadPartnerName()
            }
            .scrollIndicators(.hidden)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $openedQuiz) { quiz in
                QuizHost(
                    quiz: quiz,
                    startInResults: quizAnswersStore.mySubmission(quizId: quiz.id)?.isCompleted == true
                )
            }
        }
    }

    /// Auto-pushes a specific quiz on first appear when arriving via a
    /// "see how you compare" deep link. Idempotent so subsequent appears
    /// (e.g. after popping back from QuizHost) don't re-push.
    private func autoPushInitialQuizIfNeeded() {
        guard !didHandleInitialQuiz else { return }
        guard let quizId = initialQuizId,
              let quiz = topic.quizzes.first(where: { $0.id == quizId }) else { return }
        didHandleInitialQuiz = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            openedQuiz = quiz
        }
    }

    @ViewBuilder
    private func emptyState(for filter: QuizFilter) -> some View {
        let message: String = {
            switch filter {
            case .all:
                return ""
            case .taken:
                return "Quizzes waiting on \(partnerName) will appear here."
            case .untaken:
                return "You've taken every quiz in this topic!"
            case .completed:
                return "Quizzes that you and \(partnerName) complete together will appear here."
            }
        }()

        VStack {
            Spacer()
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func loadPartnerName() async {
        let myUID = sessionStore.userID ?? ""
        let partnerUID = coupleStore.partnerUID(currentUID: myUID) ?? ""
        guard !partnerUID.isEmpty else { return }
        do {
            let profile = try await UserProfileRepository.shared.fetchProfile(uid: partnerUID)
            let name = profile.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let name, !name.isEmpty {
                partnerName = name
            }
        } catch {
            // Keep default.
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(QuizFilter.allCases) { option in
                    FilterPill(
                        title: option.rawValue,
                        isSelected: filter == option
                    ) {
                        filter = option
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 4)
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(topic.title)
                    .modifier(Theme.Typography.LargeTitleStyle())
                    .foregroundStyle(Theme.Colors.dark)
            }
            Image(topic.icon)
                .resizable()
                .scaledToFit()
                .frame(width: headerIconSize, height: headerIconSize)
                .rotationEffect(.degrees(headerIconTilt))
            Spacer()
        }
    }
}

private struct FilterPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.Colors.dark)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isSelected ? Theme.Colors.light : .white)
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Theme.Colors.primary : .gray.opacity(0.5), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
#Preview {
    let topic = QuizCatalog.shared.topics.first ?? QuizTopic(
        id: "preview-topic",
        title: "Sample Topic",
        icon: "new-heart",
        order: 1,
        quizzes: []
    )

    let session = SessionStore.preview(userID: "preview-user")
    let couple = CoupleStore.previewWithCouple()
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    return NavigationStack {
        QuizListScreen(topic: topic)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(answers)
    }
}
#endif
