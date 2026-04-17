//
//  NeverHaveIEverQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/17/26.
//

import SwiftUI

/// Never Have I Ever question view. Shows the "Never have I ever…" prompt
/// and two primary choices — "I have" (stored as "have") and "I have never"
/// (stored as "never") — plus a skip option (stored as "skip").
struct NeverHaveIEverQuestion: View {
    let question: QuizQuestion
    @Binding var selection: String?

    private let options: [(value: String, label: String)] = [
        ("have", "I have"),
        ("never", "I have never"),
    ]

    var body: some View {
        VStack(spacing: 18) {
            Text(question.prompt)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            VStack(spacing: 10) {
                ForEach(options, id: \.value) { option in
                    choiceButton(label: option.label, value: option.value)
                }
            }

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    selection = "skip"
                }
            } label: {
                Text("Skip")
                    .font(.subheadline)
                    .foregroundStyle(selection == "skip" ? Theme.Colors.primary : .secondary)
                    .underline(selection == "skip")
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    private func choiceButton(label: String, value: String) -> some View {
        let isSelected = selection == value

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selection = value
            }
        } label: {
            Text(label)
                .font(.headline)
                .foregroundStyle(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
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
