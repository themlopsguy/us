//
//  ThisOrThatResult.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Result row for a This or That question. Shows two stacked image options
/// with name pills indicating each partner's pick. When either partner
/// skipped, the match checkmark is suppressed and a Skipped row appears.
struct ThisOrThatResult: View {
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
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    imageRow(asset: question.optionAImage, value: "A")
                    imageRow(asset: question.optionBImage, value: "B")
                }

                if eitherSkipped {
                    skippedRow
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

            // Number floats at the card's top-left, straddling the padding
            // and bleeding over the top-left of the left image below it.
            Text("\(questionNumber)")
                .modifier(Theme.Typography.CaptionStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.dark)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Circle()
                        .fill(Theme.Colors.light)
                )
                .padding(4)
        }
    }

    @ViewBuilder
    private func imageRow(asset: String?, value: String) -> some View {
        let isYours = yourAnswer == value
        let isPartners = partnerAnswer == value
        let isPicked = isYours || isPartners

        ZStack {
            if let asset, !asset.isEmpty {
                // No fixed cell height. `scaledToFit` + `.frame(maxWidth:
                // .infinity)` lets the HStack propose a width, and the image
                // sizes its height to preserve aspect. Cell bounds match
                // the image's actual drawn bounds, so the stroke overlay
                // wraps tightly instead of leaving a gap above/below.
                Image(asset)
                    .resizable()
                    .scaledToFit()
            } else {
                Rectangle()
                    .fill(.thinMaterial)
                    .aspectRatio(4.0 / 3.0, contentMode: .fit)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    isPicked ? Theme.Colors.primary : Color.black.opacity(0.08),
                    lineWidth: isPicked ? 2 : 1
                )
        )
        .overlay(alignment: .bottom) {
            HStack(spacing: 6) {
                if isYours {
                    NamePill(text: yourName, color: Theme.Colors.primary)
                }
                if isPartners {
                    NamePill(text: partnerName, color: Theme.Colors.secondary)
                }
            }
            .padding(10)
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
                .fill(.ultraThinMaterial)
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

#Preview("Match") {
    ThisOrThatResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "tot_q1",
            prompt: "This or that?",
            optionAImage: "q1-pg-beach",
            optionBImage: "q1-pg-mountain"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: "A"
    )
    .padding()
}

#Preview("Mismatch") {
    ThisOrThatResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "tot_q2",
            prompt: "This or that?",
            optionAImage: "q3-pg-boutique-balcony",
            optionBImage: "q3-pg-lakeside"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: "B"
    )
    .padding()
}

#Preview("Skipped") {
    ThisOrThatResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "tot_q3",
            prompt: "This or that?",
            optionAImage: "q9-pg-northern-lights",
            optionBImage: "q9-pg-sailboat"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "B",
        partnerAnswer: "skip"
    )
    .padding()
}

#Preview("Waiting on partner") {
    ThisOrThatResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "tot_q4",
            prompt: "This or that?",
            optionAImage: "q1-pg-beach",
            optionBImage: "q1-pg-mountain"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: "A",
        partnerAnswer: nil
    )
    .padding()
}
