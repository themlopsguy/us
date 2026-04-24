//
//  NeverHaveIEverResult.swift
//  us
//
//  Created by Grant Rosario on 4/17/26.
//

import SwiftUI

/// Result view for a Never Have I Ever question. Shows the two primary rows
/// ("I have" / "I have never") with name pills indicating each partner's
/// pick. A "Skipped" row appears when either partner skipped. The match
/// checkmark is suppressed when either partner skipped.
struct NeverHaveIEverResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    private let options: [(value: String, label: String)] = [
        ("have", "I have"),
        ("never", "I have never"),
    ]

    private var answersMatch: Bool? {
        guard let y = yourAnswer, let p = partnerAnswer,
              y != "skip", p != "skip" else { return nil }
        return y == p
    }

    private var eitherSkipped: Bool {
        yourAnswer == "skip" || partnerAnswer == "skip"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(questionNumber). \(question.prompt)")
                    .modifier(Theme.Typography.CaptionStyle())
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.dark)
            }

            HStack(alignment: .top, spacing: 8) {
                ForEach(options, id: \.value) { option in
                    resultRow(title: option.label, value: option.value)
                }
            }
            
            if eitherSkipped {
                skippedRow
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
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
                .modifier(Theme.Typography.TinyTitleStyle())
                .foregroundStyle(Theme.Colors.dark)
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
    private func resultRow(title: String, value: String) -> some View {
        let isYours = yourAnswer == value
        let isPartners = partnerAnswer == value
        let isPicked = isYours || isPartners

        VStack(spacing: 10) {
            Text(title)
                .modifier(Theme.Typography.TinyTitleStyle())
                .foregroundStyle(Theme.Colors.dark)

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
    NeverHaveIEverResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "nhie_q1",
            prompt: "Never have I ever pulled an all-nighter just for fun."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "have",
        partnerAnswer: "have"
    )
    .padding()
}

#Preview("Mismatch") {
    NeverHaveIEverResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "nhie_q2",
            prompt: "Never have I ever sent a text to the wrong person."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "have",
        partnerAnswer: "never"
    )
    .padding()
}

#Preview("Skipped") {
    NeverHaveIEverResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "nhie_q3",
            prompt: "Never have I ever fallen asleep during a movie at the theater."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "never",
        partnerAnswer: "skip"
    )
    .padding()
}

#Preview("Waiting on partner") {
    NeverHaveIEverResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "nhie_q4",
            prompt: "Never have I ever sung karaoke in public."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "have",
        partnerAnswer: nil
    )
    .padding()
}
