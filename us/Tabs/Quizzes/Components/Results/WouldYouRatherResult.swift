//
//  WouldYouRatherResult.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Result row for a Would You Rather question. Shows the prompt, both
/// options, and which option each partner picked. When either partner
/// skipped, the match indicator is suppressed and a Skipped row appears.
struct WouldYouRatherResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    private var answersMatch: Bool? {
        guard let y = yourAnswer, let p = partnerAnswer,
              y != "skip", p != "skip" else { return nil }
        return y == p
    }

    private var eitherSkipped: Bool {
        yourAnswer == "skip" || partnerAnswer == "skip"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(questionNumber).")
                .modifier(Theme.Typography.CaptionStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.dark)

            HStack(alignment: .top, spacing: 8) {
                optionRow(title: question.optionA ?? "", emoji: question.optionAEmoji, value: "A")
                optionRow(title: question.optionB ?? "", emoji: question.optionBEmoji, value: "B")
            }

            if eitherSkipped {
                skippedRow
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

    private var skippedRow: some View {
        HStack(spacing: 10) {
            Text("Skipped")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer()
            HStack(spacing: 6) {
                if yourAnswer == "skip" {
                    NamePill(text: yourName, color: Theme.Colors.primary)
                }
                if partnerAnswer == "skip" {
                    NamePill(text: partnerName, color: Theme.Colors.secondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
        )
    }

    @ViewBuilder
    private func optionRow(title: String, emoji: String?, value: String) -> some View {
        let isYours = yourAnswer == value
        let isPartners = partnerAnswer == value
        let isPicked = isYours || isPartners

        VStack(spacing: 10) {
            if let emoji {
                Text(emoji)
                    .font(.system(size: 20))
            }
            Text(title)
                .modifier(Theme.Typography.TinyTitleStyle())
                .foregroundStyle(Theme.Colors.dark)
                .multilineTextAlignment(.center)
                //.lineLimit(3, reservesSpace: true)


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
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
    }
}

private struct NamePill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(color))
    }
}

#Preview("Match") {
    WouldYouRatherResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "wyr_q1",
            prompt: "Would you rather…",
            optionA: "Travel the world for a year",
            optionB: "Own your dream home",
            optionAEmoji: "✈️",
            optionBEmoji: "🏡"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: "A"
    )
    .padding()
}

#Preview("Mismatch") {
    WouldYouRatherResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "wyr_q2",
            prompt: "Would you rather…",
            optionA: "Always be 30 minutes early",
            optionB: "Always be 5 minutes late",
            optionAEmoji: "⏰",
            optionBEmoji: "🐢"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: "B"
    )
    .padding()
}

#Preview("Skipped") {
    WouldYouRatherResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "wyr_q3",
            prompt: "Would you rather…",
            optionA: "Read minds",
            optionB: "Be invisible at will",
            optionAEmoji: "🧠",
            optionBEmoji: "👻"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: "skip"
    )
    .padding()
}

#Preview("Waiting on partner") {
    WouldYouRatherResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "wyr_q4",
            prompt: "Would you rather…",
            optionA: "Beach vacation",
            optionB: "Mountain getaway",
            optionAEmoji: "🏖️",
            optionBEmoji: "⛰️"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "B",
        partnerAnswer: nil
    )
    .padding()
}
