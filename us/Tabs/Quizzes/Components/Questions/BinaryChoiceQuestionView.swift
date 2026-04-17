//
//  BinaryChoiceQuestionView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Shared two-option picker used by the Would You Rather, This or That,
/// and Who's More Likely To question types. The caller supplies the two
/// option labels and an opaque pair of answer values ("A"/"B" or two UIDs).
struct BinaryChoiceQuestionView: View {
    let prompt: String
    let optionATitle: String
    let optionBTitle: String
    /// Answer value written when option A is picked (e.g. "A" or a UID).
    let valueA: String
    /// Answer value written when option B is picked (e.g. "B" or a UID).
    let valueB: String
    @Binding var selectedValue: String?
    /// Optional divider label shown between the two options (e.g. "OR").
    var dividerLabel: String? = "OR"
    /// Optional emojis displayed above each option's text.
    var emojiA: String? = nil
    var emojiB: String? = nil

    var body: some View {
        VStack(spacing: 18) {
            Text(prompt)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            VStack(spacing: 12) {
                choiceButton(title: optionATitle, emoji: emojiA, value: valueA)

                if let dividerLabel {
                    Text(dividerLabel)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }

                choiceButton(title: optionBTitle, emoji: emojiB, value: valueB)
            }
        }
    }

    private func choiceButton(title: String, emoji: String?, value: String) -> some View {
        let isSelected = selectedValue == value

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selectedValue = value
            }
        } label: {
            VStack(spacing: 6) {
                if let emoji {
                    Text(emoji)
                        .font(.system(size: 28))
                }
                Text(title)
                    .font(.headline)
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? Theme.Colors.primary : Color(.systemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isSelected ? Theme.Colors.primaryDark : Color.black.opacity(0.1),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
