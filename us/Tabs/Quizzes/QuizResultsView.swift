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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if !partnerHasCompleted {
                    waitingBanner
                }

                ForEach(quiz.questions) { question in
                    resultRow(for: question)
                }
            }
            .padding()
        }
        .navigationTitle(quiz.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .task {
            await loadNames()
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Results")
                .font(.title2.weight(.semibold))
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
    private func resultRow(for question: QuizQuestion) -> some View {
        let yourAnswer = mySubmission?.answers[question.id]
        // Only surface partner's answers once they've finished.
        let partnerAnswer = partnerHasCompleted ? partnerSubmission?.answers[question.id] : nil

        switch quiz.category {
        case .wouldYouRather:
            WouldYouRatherResult(
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .thisOrThat:
            ThisOrThatResult(
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .whosMoreLikelyTo:
            WhosMoreLikelyToResult(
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
                question: question,
                yourName: yourName,
                partnerName: partnerName,
                yourAnswer: yourAnswer,
                partnerAnswer: partnerAnswer
            )
        case .neverHaveIEver:
            NeverHaveIEverResult(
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
