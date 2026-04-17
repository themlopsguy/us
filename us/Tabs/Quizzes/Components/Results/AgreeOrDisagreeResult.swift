//
//  AgreeOrDisagreeResult.swift
//  us
//
//  Created by Grant Rosario on 4/16/26.
//

import SwiftUI

/// Result view for an Agree or Disagree question. Shows the 5-point scale
/// with name pills on each row indicating which option each partner chose.
/// A "Skipped" row appears when either partner skipped the question.
struct AgreeOrDisagreeResult: View {
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    private let options: [(value: String, label: String)] = [
        ("5", "Strongly Agree"),
        ("4", "Agree"),
        ("3", "Neutral"),
        ("2", "Disagree"),
        ("1", "Strongly Disagree"),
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
                Text(question.prompt)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                if let match = answersMatch {
                    Image(systemName: match ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(match ? Theme.Colors.primary : Theme.Colors.secondary)
                }
            }

            VStack(spacing: 8) {
                ForEach(options, id: \.value) { option in
                    resultRow(title: option.label, value: option.value)
                }

                if eitherSkipped {
                    resultRow(title: "Skipped", value: "skip")
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background)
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
                .font(.subheadline.weight(isPicked ? .semibold : .regular))
                .foregroundStyle(isPicked ? .primary : .secondary)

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
                .fill(isPicked ? Theme.Colors.light : Color.clear)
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
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(color))
    }
}
