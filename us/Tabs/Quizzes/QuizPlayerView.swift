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
    /// When true, the viewer is retaking an already-completed quiz. Per-
    /// question writes are held locally and only flushed on finish, so the
    /// previously-saved answers stay intact (and visible in results) until
    /// the retake completes.
    var isDraft: Bool = false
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
    @State private var showExitAlert: Bool = false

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
                    if !isDraft {
                        await quizAnswersStore.writeAnswer(
                            quizId: quiz.id,
                            questionId: q.id,
                            value: v
                        )
                    }
                    // Short beat so the user sees their selection highlight
                    // before the view transitions to the next question.
                    try? await Task.sleep(for: .milliseconds(280))
                    await advance()
                }
            }
        )
    }

    var body: some View {
        categoryBackground {
            VStack(spacing: 20) {
                progressHeader

                Spacer(minLength: 0)

                if let question = currentQuestion {
                    questionContent(for: question)
                        .id(question.id) // force re-render on question change
                        .transition(.opacity)
                }

                if quiz.category != .whosMoreLikelyTo && quiz.category != .deepTalks {
                    Spacer(minLength: 0)
                }
            }
            .padding(20)
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    if currentIndex > 0 {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentIndex -= 1
                        }
                    } else if isDraft {
                        // Draft retake: bail without touching saved answers.
                        dismiss()
                    } else {
                        showExitAlert = true
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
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
        .customTwoButtonAlert(
            title: "Exit the quiz?",
            message: "All your current answers will be deleted.",
            primaryButtonTitle: "Exit",
            primaryAction: {
                let quizId = quiz.id
                Task { await quizAnswersStore.deleteMySubmission(quizId: quizId) }
                dismiss()
            },
            primaryActionType: "destructive",
            secondaryButtonTitle: "Cancel",
            secondaryAction: { },
            secondaryActionType: "secondary",
            isPresented: $showExitAlert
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
            
            if let title = headerTitle {
                Text(title)
                    .modifier(Theme.Typography.TitleStyle())
                    .foregroundStyle(Theme.Colors.dark)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal, 16)
    }
    
    @ViewBuilder
    private func categoryBackground<Content: View>(@ViewBuilder content: @escaping () -> Content) -> some View {
        switch quiz.category {
        case .agreeOrDisagree:
            Backgrounds.AgreeOrDisagreeBackgroundContainer { content() }
        case .thisOrThat:
            Backgrounds.ThisOrThatBackgroundContainer { content() }
        case .neverHaveIEver:
            Backgrounds.NeverHaveIEverBackgroundContainer { content() }
        case .wouldYouRather:
            Backgrounds.WouldYouRatherBackgroundContainer { content() }
        case .whosMoreLikelyTo:
            Backgrounds.WhosMoreLikelyToBackgroundContainer { content() }
        case .deepTalks:
            Backgrounds.DeepTalksBackgroundContainer { content() }
        case .photoAnswer:
            Backgrounds.PhotoAnswerBackgroundContainer { content() }
        }
    }

    private var headerTitle: String? {
        switch quiz.category {
        case .thisOrThat: return "This or that?"
        case .wouldYouRather: return "Would you rather?"
        case .neverHaveIEver: return currentQuestion?.prompt
        case .whosMoreLikelyTo: return currentQuestion?.prompt
        case .deepTalks: return currentQuestion?.prompt
        case .photoAnswer: return currentQuestion?.prompt
        default: return nil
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
        case .deepTalks:
            DeepTalksQuestion(
                question: question,
                answerStyle: quiz.answerStyle ?? .multipleChoice,
                quizId: quiz.id,
                selection: currentSelectionBinding
            )
        case .photoAnswer:
            PhotoAnswerQuestion(
                question: question,
                quizId: quiz.id,
                selection: currentSelectionBinding
            )
        }
    }

    // MARK: - Actions

    private func seedExistingAnswers() {
        // Draft retake — start fresh; previously saved answers stay intact
        // in the store until the retake is finished.
        if isDraft { return }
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
            if isDraft {
                await quizAnswersStore.submitDraft(quizId: quiz.id, answers: answers)
            } else {
                await quizAnswersStore.markCompleted(quizId: quiz.id)
            }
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

#Preview("ThisOrThat — Perfect Getaway") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_perfect_getaway",
        title: "Perfect Getaway",
        category: .thisOrThat,
        order: 1,
        questions: [
            QuizQuestion(
                id: "pg_q1",
                prompt: "This or that?",
                optionAImage: "q1-pg-beach",
                optionBImage: "q1-pg-mountain"
            ),
            QuizQuestion(
                id: "pg_q2",
                prompt: "This or that?",
                optionAImage: "q3-pg-boutique-balcony",
                optionBImage: "q3-pg-lakeside"
            ),
            QuizQuestion(
                id: "pg_q3",
                prompt: "This or that?",
                optionAImage: "q9-pg-northern-lights",
                optionBImage: "q9-pg-sailboat"
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("AgreeOrDisagree — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_agree_disagree",
        title: "How We Vibe",
        category: .agreeOrDisagree,
        order: 1,
        questions: [
            QuizQuestion(
                id: "ad_q1",
                prompt: "We should go out more often than we stay in."
            ),
            QuizQuestion(
                id: "ad_q2",
                prompt: "Splitting chores 50/50 matters more than who's better at them."
            ),
            QuizQuestion(
                id: "ad_q3",
                prompt: "Surprise gifts are better than planned ones."
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("WouldYouRather — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_would_you_rather",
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
                optionA: "Always be 30 minutes early",
                optionB: "Always be 5 minutes late",
                optionAEmoji: "⏰",
                optionBEmoji: "🐢"
            ),
            QuizQuestion(
                id: "wyr_q3",
                prompt: "Would you rather…",
                optionA: "Read minds",
                optionB: "Be invisible at will",
                optionAEmoji: "🧠",
                optionBEmoji: "👻"
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("NeverHaveIEver — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_never_have_i_ever",
        title: "Never Have I Ever",
        category: .neverHaveIEver,
        order: 1,
        questions: [
            QuizQuestion(
                id: "nhie_q1",
                prompt: "Never have I ever pulled an all-nighter just for fun.",
                optionAEmoji: "👍",
                optionBEmoji: "👎"
            ),
            QuizQuestion(
                id: "nhie_q2",
                prompt: "Never have I ever sent a text to the wrong person.",
                optionAEmoji: "👍",
                optionBEmoji: "👎"
            ),
            QuizQuestion(
                id: "nhie_q3",
                prompt: "Never have I ever fallen asleep during a movie at the theater.",
                optionAEmoji: "👍",
                optionBEmoji: "👎"
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("DeepTalks — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_deep_talks",
        title: "Deep Talks",
        category: .deepTalks,
        order: 1,
        questions: [
            QuizQuestion(
                id: "dt_q1",
                prompt: "What's something small that always makes you feel loved?",
                choices: [
                    "A handwritten note",
                    "An unexpected hug",
                    "Being brought coffee in the morning"
                ]
            ),
            QuizQuestion(
                id: "dt_q2",
                prompt: "When do you feel most like yourself with me?",
                choices: [
                    "On lazy mornings",
                    "On long drives",
                    "When we're laughing about nothing"
                ]
            ),
            QuizQuestion(
                id: "dt_q3",
                prompt: "Describe a moment this week you wish you could replay."
            )
        ],
        answerStyle: .multipleChoice
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("PhotoAnswer — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_photo_answer",
        title: "Show, Don't Tell",
        category: .photoAnswer,
        order: 1,
        questions: [
            QuizQuestion(
                id: "pa_q1",
                prompt: "A photo that captures your happy place."
            ),
            QuizQuestion(
                id: "pa_q2",
                prompt: "Your most-used emoji as a real-life thing."
            ),
            QuizQuestion(
                id: "pa_q3",
                prompt: "Something in your space that makes you smile."
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}

#Preview("WhosMoreLikelyTo — Sample") {
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    let quiz = Quiz(
        id: "preview_whos_more_likely_to",
        title: "Who's More Likely To",
        category: .whosMoreLikelyTo,
        order: 1,
        questions: [
            QuizQuestion(
                id: "wml_q1",
                prompt: "leave dishes in the sink overnight"
            ),
            QuizQuestion(
                id: "wml_q2",
                prompt: "fall asleep during a movie"
            ),
            QuizQuestion(
                id: "wml_q3",
                prompt: "send a long voice note instead of texting"
            )
        ]
    )

    return NavigationStack {
        QuizPlayerView(quiz: quiz)
            .environmentObject(answers)
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(profile)
    }
}
