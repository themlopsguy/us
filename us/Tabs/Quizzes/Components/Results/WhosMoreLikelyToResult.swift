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
                Text("Who's more likely to \(question.prompt)?")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                if let match = answersMatch {
                    Image(systemName: match ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(match ? Theme.Colors.primary : Theme.Colors.secondary)
                }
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
