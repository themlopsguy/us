//
//  QuizResultsView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Shows the viewer's answers for a quiz alongside their partner's. If the
/// partner hasn't completed the quiz yet, a "waiting on partner" state is
/// shown in place of their picks (the viewer's own picks remain visible).
struct QuizResultsView: View {
    let quiz: Quiz

    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore
    @EnvironmentObject private var sessionStore: SessionStore
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var userProfileStore: UserProfileStore

    @State private var yourName: String = "You"
    @State private var partnerName: String = "Partner"
    @State private var yourUID: String = ""
    @State private var partnerUID: String = ""

    private var mySubmission: QuizSubmission? { quizAnswersStore.mySubmission(quizId: quiz.id) }
    private var partnerSubmission: QuizSubmission? { quizAnswersStore.partnerSubmission(quizId: quiz.id) }

    private var partnerHasCompleted: Bool {
        partnerSubmission?.isCompleted == true
    }

    /// DeepTalks and PhotoAnswer are expressive, not comparable — skip the
    /// similarity gauge for those. Every other category shows it.
    private var showsSimilarityGauge: Bool {
        switch quiz.category {
        case .deepTalks, .photoAnswer: return false
        default: return true
        }
    }

    /// Nil until both partners have completed, then [0, 1]. The gauge
    /// renders a "?" state for nil.
    private var similarityScore: Double? {
        QuizSimilarity.score(
            quiz: quiz,
            mySubmission: mySubmission,
            partnerSubmission: partnerSubmission
        )
    }

    var body: some View {
        categoryBackground {
            // Plain VStack so the header and ScrollView share the same
            // continuous background that's painted behind `categoryBackground`.
            // The ScrollView clips its own content to its frame — which starts
            // at the header's bottom edge — producing the harsh cutoff the
            // design calls for while leaving the header itself transparent so
            // the page's gradient shows straight through it.
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if showsSimilarityGauge {
                            SimilarityGauge(score: similarityScore, lineWidth: 19)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }

                        if !partnerHasCompleted {
                            waitingBanner
                        }

                        ForEach(Array(quiz.questions.enumerated()), id: \.element.id) { index, question in
                            resultRow(for: question, number: index + 1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
                // Disable horizontal rubber-band overscroll. `.basedOnSize`
                // only bounces along an axis when content actually overflows
                // it — so vertical bounce stays, horizontal stops.
                .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await loadNames()
        }
    }

    // MARK: - Subviews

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

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(quiz.title)
                    .modifier(Theme.Typography.GiantHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)

                Spacer(minLength: 0)

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .modifier(Theme.Typography.LargeHeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .padding(12)
                        .contentShape(Rectangle())
                        .glassEffect()
                }
                .shadow(
                    color: Theme.Colors.secondary,
                    radius: 10,
                    y: 0
                )
                .padding(.trailing, 10)
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            Text(partnerHasCompleted
                 ? "Here's what you both said."
                 : "Here's what you said — waiting on \(partnerName).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var waitingBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "hourglass")
                .foregroundStyle(Theme.Colors.primary)
            Text("\(partnerName) hasn't finished yet. Their answers will show up here once they do.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.Colors.tertiary.opacity(0.4))
        )
    }

    @ViewBuilder
    private func resultRow(for question: QuizQuestion, number: Int) -> some View {
        let yourAnswer = mySubmission?.answers[question.id]
        // Only surface partner's answers once they've finished.
        let partnerAnswer = partnerHasCompleted ? partnerSubmission?.answers[question.id] : nil

        switch quiz.category {
        case .wouldYouRather:
            WouldYouRatherResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .thisOrThat:
            ThisOrThatResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .whosMoreLikelyTo:
            WhosMoreLikelyToResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourUID: yourUID,
                partnerUID: partnerUID,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .agreeOrDisagree:
            AgreeOrDisagreeResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .neverHaveIEver:
            NeverHaveIEverResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .deepTalks:
            DeepTalksResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .photoAnswer:
            PhotoAnswerResult(
                questionNumber: number,
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        }
    }

    // MARK: - Loading

    private func loadNames() async {
        let myUID = sessionStore.userID ?? ""
        let pUID = coupleStore.partnerUID(currentUID: myUID) ?? ""

        yourUID = myUID
        partnerUID = pUID

        let myName = userProfileStore.profile?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
        yourName = (myName?.isEmpty == false) ? myName! : "You"

        if !pUID.isEmpty {
            do {
                let partnerProfile = try await UserProfileRepository.shared.fetchProfile(uid: pUID)
                let name = partnerProfile.displayName?.trimmingCharacters(in: .whitespacesAndNewlines)
                partnerName = (name?.isEmpty == false) ? name! : "Partner"
            } catch {
                partnerName = "Partner"
            }
        }
    }
}

// MARK: - Previews

#if DEBUG
/// Bundles up the env objects QuizResultsView needs and seeds the answers
/// store with submissions for both partners (or just the viewer) so the
/// preview renders rows instead of an empty body.
private struct QuizResultsPreviewHost<Content: View>: View {
    let quiz: Quiz
    let myAnswers: [String: String]
    let partnerAnswers: [String: String]?
    @ViewBuilder let content: (Quiz) -> Content

    var body: some View {
        let session = SessionStore.preview(userID: "preview-user")
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)
        let couple = CoupleStore.previewWithCouple()
        let answers = QuizAnswersStore.preview(
            sessionStore: session,
            coupleStore: couple,
            quizId: quiz.id,
            myAnswers: myAnswers,
            partnerAnswers: partnerAnswers
        )

        return NavigationStack {
            content(quiz)
                .environmentObject(session)
                .environmentObject(profile)
                .environmentObject(couple)
                .environmentObject(answers)
        }
    }
}
#endif

#Preview("WouldYouRather") {
    let quiz = Quiz(
        id: "preview_wyr_results",
        title: "Would You Rather",
        category: .wouldYouRather,
        order: 1,
        questions: [
            QuizQuestion(id: "wyr_q1", prompt: "Would you rather…",
                         optionA: "Travel the world for a year",
                         optionB: "Own your dream home",
                         optionAEmoji: "✈️", optionBEmoji: "🏡"),
            QuizQuestion(id: "wyr_q2", prompt: "Would you rather…",
                         optionA: "Always be 30 minutes early",
                         optionB: "Always be 5 minutes late",
                         optionAEmoji: "⏰", optionBEmoji: "🐢"),
            QuizQuestion(id: "wyr_q3", prompt: "Would you rather…",
                         optionA: "Read minds",
                         optionB: "Be invisible at will",
                         optionAEmoji: "🧠", optionBEmoji: "👻"),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: ["wyr_q1": "A", "wyr_q2": "B", "wyr_q3": "A"],
        partnerAnswers: ["wyr_q1": "A", "wyr_q2": "A", "wyr_q3": "skip"]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("ThisOrThat") {
    let quiz = Quiz(
        id: "preview_tot_results",
        title: "Perfect Getaway",
        category: .thisOrThat,
        order: 1,
        questions: [
            QuizQuestion(id: "tot_q1", prompt: "This or that?",
                         optionAImage: "q1-pg-beach", optionBImage: "q1-pg-mountain"),
            QuizQuestion(id: "tot_q2", prompt: "This or that?",
                         optionAImage: "q3-pg-boutique-balcony", optionBImage: "q3-pg-lakeside"),
            QuizQuestion(id: "tot_q3", prompt: "This or that?",
                         optionAImage: "q9-pg-northern-lights", optionBImage: "q9-pg-sailboat"),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: ["tot_q1": "A", "tot_q2": "B", "tot_q3": "A"],
        partnerAnswers: ["tot_q1": "A", "tot_q2": "A", "tot_q3": "skip"]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("WhosMoreLikelyTo") {
    let quiz = Quiz(
        id: "preview_wml_results",
        title: "Who's More Likely To",
        category: .whosMoreLikelyTo,
        order: 1,
        questions: [
            QuizQuestion(id: "wml_q1", prompt: "leave dishes in the sink overnight"),
            QuizQuestion(id: "wml_q2", prompt: "fall asleep during a movie"),
            QuizQuestion(id: "wml_q3", prompt: "send a long voice note instead of texting"),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: [
            "wml_q1": "preview-user",
            "wml_q2": "preview-partner",
            "wml_q3": "both",
        ],
        partnerAnswers: [
            "wml_q1": "preview-user",
            "wml_q2": "preview-user",
            "wml_q3": "neither",
        ]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("AgreeOrDisagree") {
    let quiz = Quiz(
        id: "preview_ad_results",
        title: "How We Vibe",
        category: .agreeOrDisagree,
        order: 1,
        questions: [
            QuizQuestion(id: "ad_q1", prompt: "We should go out more often than we stay in."),
            QuizQuestion(id: "ad_q2", prompt: "Splitting chores 50/50 matters more than who's better at them."),
            QuizQuestion(id: "ad_q3", prompt: "Surprise gifts are better than planned ones."),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: ["ad_q1": "2", "ad_q2": "1", "ad_q3": "3"],
        partnerAnswers: ["ad_q1": "2", "ad_q2": "5", "ad_q3": "skip"]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("NeverHaveIEver") {
    let quiz = Quiz(
        id: "preview_nhie_results",
        title: "Never Have I Ever",
        category: .neverHaveIEver,
        order: 1,
        questions: [
            QuizQuestion(id: "nhie_q1", prompt: "Never have I ever pulled an all-nighter just for fun."),
            QuizQuestion(id: "nhie_q2", prompt: "Never have I ever sent a text to the wrong person."),
            QuizQuestion(id: "nhie_q3", prompt: "Never have I ever fallen asleep during a movie at the theater."),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: ["nhie_q1": "have", "nhie_q2": "have", "nhie_q3": "never"],
        partnerAnswers: ["nhie_q1": "have", "nhie_q2": "never", "nhie_q3": "skip"]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("DeepTalks") {
    let quiz = Quiz(
        id: "preview_dt_results",
        title: "Deep Talks",
        category: .deepTalks,
        order: 1,
        questions: [
            QuizQuestion(
                id: "dt_q1",
                prompt: "What's something small that always makes you feel loved?"
            ),
            QuizQuestion(
                id: "dt_q2",
                prompt: "When do you feel most like yourself with me?"
            ),
            QuizQuestion(
                id: "dt_q3",
                prompt: "Describe a moment this week you wish you could replay."
            ),
        ],
        answerStyle: .multipleChoice
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: [
            "dt_q1": DeepTalksAnswer.encode(
                DeepTalksAnswer(choice: "An unexpected hug", text: nil, photoPath: nil)
            ),
            "dt_q2": DeepTalksAnswer.encode(
                DeepTalksAnswer(choice: "On long drives", text: nil, photoPath: nil)
            ),
            "dt_q3": DeepTalksAnswer.encode(
                DeepTalksAnswer(
                    choice: nil,
                    text: "Slow morning on the back porch with coffee — neither of us in a rush.",
                    photoPath: nil
                )
            ),
        ],
        partnerAnswers: [
            "dt_q1": DeepTalksAnswer.encode(
                DeepTalksAnswer(choice: "A handwritten note", text: nil, photoPath: nil)
            ),
            "dt_q2": DeepTalksAnswer.encode(
                DeepTalksAnswer(
                    choice: nil,
                    text: "When we're cooking something new together and it almost goes wrong.",
                    photoPath: nil
                )
            ),
            "dt_q3": DeepTalksAnswer.encode(
                DeepTalksAnswer(
                    choice: nil,
                    text: "Laughing at that ridiculous menu typo at dinner.",
                    photoPath: nil
                )
            ),
        ]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("PhotoAnswer") {
    let quiz = Quiz(
        id: "preview_pa_results",
        title: "Show, Don't Tell",
        category: .photoAnswer,
        order: 1,
        questions: [
            QuizQuestion(id: "pa_q1", prompt: "A photo that captures your happy place."),
            QuizQuestion(id: "pa_q2", prompt: "Your most-used emoji as a real-life thing."),
            QuizQuestion(id: "pa_q3", prompt: "Something in your space that makes you smile."),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: [
            "pa_q1": PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/your_q1.jpg")),
            "pa_q2": PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/your_q2.jpg")),
            "pa_q3": PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/your_q3.jpg")),
        ],
        partnerAnswers: [
            "pa_q1": PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/partner_q1.jpg")),
            "pa_q2": PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/partner_q2.jpg")),
        ]
    ) { QuizResultsView(quiz: $0) }
}

#Preview("Waiting on partner — WouldYouRather") {
    let quiz = Quiz(
        id: "preview_wyr_waiting",
        title: "Would You Rather",
        category: .wouldYouRather,
        order: 1,
        questions: [
            QuizQuestion(id: "wyr_q1", prompt: "Would you rather…",
                         optionA: "Beach vacation",
                         optionB: "Mountain getaway",
                         optionAEmoji: "🏖️", optionBEmoji: "⛰️"),
            QuizQuestion(id: "wyr_q2", prompt: "Would you rather…",
                         optionA: "Read minds",
                         optionB: "Be invisible at will",
                         optionAEmoji: "🧠", optionBEmoji: "👻"),
        ]
    )

    return QuizResultsPreviewHost(
        quiz: quiz,
        myAnswers: ["wyr_q1": "B", "wyr_q2": "A"],
        partnerAnswers: nil
    ) { QuizResultsView(quiz: $0) }
}
