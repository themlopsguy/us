//
//  WhosMoreLikelyToResult.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Result view for a "Who's More Likely To" question. Always shows four
/// option rows: Partner A, Partner B, Both, and Neither.
struct WhosMoreLikelyToResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourUID: String
    let partnerUID: String
    /// Your pick (a UID, "both", or "neither").
    let yourAnswer: String?
    /// Partner's pick (a UID, "both", or "neither").
    let partnerAnswer: String?

    private var answersMatch: Bool? {
        guard let y = yourAnswer, let p = partnerAnswer else { return nil }
        return y == p
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(questionNumber). \(question.prompt)")
                    .modifier(Theme.Typography.CaptionStyle())
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.dark)
            }

            VStack(spacing: 8) {
                resultRow(title: yourName, value: yourUID)
                resultRow(title: partnerName, value: partnerUID)
                resultRow(title: "Both", value: "both")
                resultRow(title: "Neither", value: "neither")
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.Colors.light)
                .shadow(
                    color: .black.opacity(0.25),
                    radius: 0,
                    y: 3
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func resultRow(title: String, value: String) -> some View {
        let isYours = yourAnswer == value
        let isPartners = partnerAnswer == value
        let isPicked = isYours || isPartners

        HStack(spacing: 10) {
            Text(title)
                .modifier(Theme.Typography.TinyTitleStyle())
                .foregroundStyle(Theme.Colors.dark)

            Spacer()

            HStack(spacing: 6) {
                if isYours {
                    NamePill(text: yourName, color: Theme.Colors.primary)
                }
                if isPartners {
                    NamePill(text: partnerName, color: Theme.Colors.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isPicked ? Theme.Colors.tertiary.opacity(0.5) : Color.clear)
        )
    }
}

private struct NamePill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .modifier(Theme.Typography.SmallCaptionStyle())
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(color))
    }
}

#Preview("Match — both pick You") {
    WhosMoreLikelyToResult(
        questionNumber: 1,
        question: QuizQuestion(id: "wml_q1", prompt: "leave dishes in the sink overnight"),
        yourName: "Grant",
        partnerName: "Alex",
        yourUID: "preview-user",
        partnerUID: "preview-partner",
        yourAnswer: "preview-user",
        partnerAnswer: "preview-user"
    )
    .padding()
}

#Preview("Mismatch") {
    WhosMoreLikelyToResult(
        questionNumber: 1,
        question: QuizQuestion(id: "wml_q2", prompt: "fall asleep during a movie"),
        yourName: "Grant",
        partnerName: "Alex",
        yourUID: "preview-user",
        partnerUID: "preview-partner",
        yourAnswer: "preview-user",
        partnerAnswer: "preview-partner"
    )
    .padding()
}

#Preview("Both / Neither") {
    WhosMoreLikelyToResult(
        questionNumber: 1,
        question: QuizQuestion(id: "wml_q3", prompt: "send a long voice note instead of texting"),
        yourName: "Grant",
        partnerName: "Alex",
        yourUID: "preview-user",
        partnerUID: "preview-partner",
        yourAnswer: "both",
        partnerAnswer: "neither"
    )
    .padding()
}

#Preview("Waiting on partner") {
    WhosMoreLikelyToResult(
        questionNumber: 1,
        question: QuizQuestion(id: "wml_q4", prompt: "plan a surprise weekend getaway"),
        yourName: "Grant",
        partnerName: "Alex",
        yourUID: "preview-user",
        partnerUID: "preview-partner",
        yourAnswer: "preview-partner",
        partnerAnswer: nil
    )
    .padding()
}
