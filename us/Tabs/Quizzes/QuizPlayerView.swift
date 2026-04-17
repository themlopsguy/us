//
//  QuizPlayerView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Host view for answering a quiz. Steps through the quiz's questions,
/// renders the right per-category question component, and writes each
/// answer to Firestore as it's made. On finish, marks the viewer's
/// submission complete and pushes `QuizResultsView`.
struct QuizPlayerView: View {
    let quiz: Quiz
    /// Called once the viewer taps "Finish" and their submission is marked
    /// complete. The host uses this to swap in the results view in place of
    /// the player (so Back from results goes to the quiz list, not Q(n)).
    var onFinish: () -> Void = { }

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore
    @EnvironmentObject private var sessionStore: SessionStore
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var userProfileStore: UserProfileStore

    @State private var currentIndex: Int = 0
    @State private var answers: [String: String] = [:]

    // Who's More Likely To — loaded on appear when needed.
    @Environment(\.dismiss) private var dismiss

    @State private var partnerAName: String = "You"
    @State private var partnerBName: String = "Partner"
    @State private var partnerAUID: String = ""
    @State private var partnerBUID: String = ""
    @State private var whosMoreLikelyReady: Bool = false

    private var questions: [QuizQuestion] { quiz.questions }

    private var currentQuestion: QuizQuestion? {
        questions.indices.contains(currentIndex) ? questions[currentIndex] : nil
    }

    private var isLastQuestion: Bool {
        currentIndex == questions.count - 1
    }

    private var progress: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(currentIndex + 1) / Double(questions.count)
    }

    private var currentSelectionBinding: Binding<String?> {
        Binding(
            get: {
                guard let q = currentQuestion else { return nil }
                return answers[q.id]
            },
            set: { newValue in
                guard let q = currentQuestion, let v = newValue else { return }
                answers[q.id] = v
                Task {
                    await quizAnswersStore.writeAnswer(
                        quizId: quiz.id,
                        questionId: q.id,
                        value: v
                    )
                }
            }
        )
    }

    var body: some View {
        VStack(spacing: 20) {
            progressHeader

            Spacer(minLength: 0)

            if let question = currentQuestion {
                questionContent(for: question)
                    .id(question.id) // force re-render on question change
                    .transition(.opacity)
            }

            Spacer(minLength: 0)

            footerButton
        }
        .padding(20)
        .navigationTitle(quiz.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    if currentIndex > 0 {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentIndex -= 1
                        }
                    } else {
                        dismiss()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
                        if currentIndex == 0 {
                            Text("Back")
                        }
                    }
                }
            }
        }
        .task {
            seedExistingAnswers()
            if quiz.category == .whosMoreLikelyTo {
                await loadWhosMoreLikelyNames()
            } else {
                whosMoreLikelyReady = true
            }
        }
        .alert(
            "Couldn't save answer",
            isPresented: Binding(
                get: { quizAnswersStore.errorMessage != nil },
                set: { if !$0 { quizAnswersStore.clearError() } }
            ),
            actions: {
                Button("OK", role: .cancel) { quizAnswersStore.clearError() }
            },
            message: {
                Text(quizAnswersStore.errorMessage ?? "")
            }
        )
    }

    // MARK: - Subviews

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Question \(currentIndex + 1) of \(questions.count)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            ProgressView(value: progress)
                .tint(Theme.Colors.primary)
        }
    }

    @ViewBuilder
    private func questionContent(for question: QuizQuestion) -> some View {
        switch quiz.category {
        case .wouldYouRather:
            WouldYouRatherQuestion(
                question: question,
                selection: currentSelectionBinding
            )
        case .thisOrThat:
            ThisOrThatQuestion(
                question: question,
                selection: currentSelectionBinding
            )
        case .whosMoreLikelyTo:
            if whosMoreLikelyReady {
                WhosMoreLikelyToQuestion(
                    question: question,
                    partnerAName: partnerAName,
                    partnerBName: partnerBName,
                    partnerAUID: partnerAUID,
                    partnerBUID: partnerBUID,
                    selection: currentSelectionBinding
                )
            } else {
                ProgressView().controlSize(.large)
            }
        case .agreeOrDisagree:
            AgreeOrDisagreeQuestion(
                question: question,
                selection: currentSelectionBinding
            )
        case .neverHaveIEver:
            NeverHaveIEverQuestion(
                question: question,
                selection: currentSelectionBinding
            )
        }
    }

    private var footerButton: some View {
        let hasAnswer = currentQuestion.flatMap { answers[$0.id] } != nil

        return Button {
            Task { await advance() }
        } label: {
            Text(isLastQuestion ? "Finish" : "Next")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(hasAnswer ? Theme.Colors.primary : Color.gray.opacity(0.4))
                )
        }
        .buttonStyle(.plain)
        .disabled(!hasAnswer)
    }

    // MARK: - Actions

    private func seedExistingAnswers() {
        if let existing = quizAnswersStore.mySubmission(quizId: quiz.id) {
            answers = existing.answers
            // Jump to the first unanswered question so the user can resume.
            if let firstUnansweredIndex = questions.firstIndex(where: { answers[$0.id] == nil }) {
                currentIndex = firstUnansweredIndex
            } else {
                currentIndex = max(0, questions.count - 1)
            }
        }
    }

    private func advance() async {
        if isLastQuestion {
            await quizAnswersStore.markCompleted(quizId: quiz.id)
            onFinish()
        } else {
            withAnimation(.easeInOut(duration: 0.2)) {
                currentIndex += 1
            }
        }
    }

    // MARK: - Who's More Likely To setup

    private func loadWhosMoreLikelyNames() async {
        let myUID = sessionStore.userID ?? ""
        let partnerUID = coupleStore.partnerUID(currentUID: myUID) ?? ""

        partnerAUID = myUID
        partnerBUID = partnerUID

        let myName = userProfileStore.profile?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
        partnerAName = (myName?.isEmpty == false) ? myName! : "You"

        if !partnerUID.isEmpty {
            do {
                let partnerProfile = try await UserProfileRepository.shared.fetchProfile(uid: partnerUID)
                let name = partnerProfile.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
                partnerBName = (name?.isEmpty == false) ? name! : "Partner"
            } catch {
                partnerBName = "Partner"
            }
        }

        whosMoreLikelyReady = true
    }
}
