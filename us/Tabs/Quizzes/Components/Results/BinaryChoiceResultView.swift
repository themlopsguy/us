//
//  BinaryChoiceResultView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Shared renderer that shows a prompt, the two options, and which option
/// each partner picked. Partner values may be nil when the partner hasn't
/// completed the quiz yet.
struct BinaryChoiceResultView: View {
    let prompt: String
    let optionATitle: String
    let optionBTitle: String
    let valueA: String
    let valueB: String

    let yourName: String
    let partnerName: String
    let yourPick: String?
    let partnerPick: String?

    /// Optional emojis shown inline with each option's title.
    var emojiA: String? = nil
    var emojiB: String? = nil

    private var answersMatch: Bool? {
        guard let y = yourPick, let p = partnerPick else { return nil }
        return y == p
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(prompt)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                if let match = answersMatch {
                    Image(systemName: match ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(match ? Theme.Colors.primary : Theme.Colors.secondary)
                }
            }

            VStack(spacing: 8) {
                optionRow(title: optionATitle, emoji: emojiA, value: valueA)
                optionRow(title: optionBTitle, emoji: emojiB, value: valueB)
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
    private func optionRow(title: String, emoji: String?, value: String) -> some View {
        let isYours = yourPick == value
        let isPartners = partnerPick == value
        let isPicked = isYours || isPartners

        HStack(spacing: 10) {
            if let emoji {
                Text(emoji)
                    .font(.system(size: 20))
            }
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
