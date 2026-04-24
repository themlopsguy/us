//
//  AgreeOrDisagreeResult.swift
//  us
//
//  Created by Grant Rosario on 4/16/26.
//

import SwiftUI

/// Result view for an Agree or Disagree question. Shows the 5-point scale
/// as a row of `ag-1`…`ag-5` assets — the variants picked by either partner
/// swap to their `-chosen` form, with the picker's name(s) shown beneath.
/// A "Skipped" row appears when either partner skipped the question.
struct AgreeOrDisagreeResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    private let options: [(value: String, asset: String, label: String)] = [
        ("1", "ag-1", "Strongly Agree"),
        ("2", "ag-2", "Agree"),
        ("3", "ag-3", "Neutral"),
        ("4", "ag-4", "Disagree"),
        ("5", "ag-5", "Strongly Disagree"),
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
            // `fixedSize(horizontal: false, vertical: true)` + `maxWidth: .infinity`
            // is the canonical way to force a Text to wrap to its parent's width
            // instead of reporting its single-line intrinsic width upstream.
            Text("\(questionNumber). \(question.prompt)")
                .modifier(Theme.Typography.CaptionStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.dark)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            scaleRow

            if eitherSkipped {
                skippedRow
            }
        }
        .padding(14)
        // Pin the card to the parent's full width so its intrinsic content
        // can never push the ScrollView's contentSize wider than the viewport.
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

    private var scaleRow: some View {
        HStack(alignment: .top, spacing: 18) {
            ForEach(options, id: \.value) { option in
                scaleCell(value: option.value, asset: option.asset, label: option.label)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func scaleCell(value: String, asset: String, label: String) -> some View {
        let isYours = yourAnswer == value
        let isPartners = partnerAnswer == value
        let isPicked = isYours || isPartners

        VStack(spacing: 6) {
            Image(isPicked ? "\(asset)-chosen" : asset)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 55)
                //.frame(maxWidth: .infinity)
                .accessibilityLabel(label)

            // Reserve a fixed name strip so all cells stay vertically aligned,
            // whether or not anyone picked them.
            VStack(spacing: 2) {
                if isYours {
                    NamePill(text: yourName, color: Theme.Colors.primary)
                }
                if isPartners {
                    NamePill(text: partnerName, color: Theme.Colors.secondary)
                }
            }
            .frame(minHeight: 18)
        }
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
                .fill(Theme.Colors.light)
        )
    }
}

private struct NamePill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(color))
    }
}

#Preview("Match") {
    AgreeOrDisagreeResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "ad_q1",
            prompt: "We should go out more often than we stay in."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "2",
        partnerAnswer: "2"
    )
    .padding()
}

#Preview("Mismatch") {
    AgreeOrDisagreeResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "ad_q2",
            prompt: "Splitting chores 50/50 matters more than who's better at them."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "1",
        partnerAnswer: "5"
    )
    .padding()
}

#Preview("Skipped") {
    AgreeOrDisagreeResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "ad_q3",
            prompt: "Surprise gifts are better than planned ones."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "3",
        partnerAnswer: "skip"
    )
    .padding()
}

#Preview("Waiting on partner") {
    AgreeOrDisagreeResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "ad_q4",
            prompt: "Date night should always be planned in advance."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "2",
        partnerAnswer: nil
    )
    .padding()
}
