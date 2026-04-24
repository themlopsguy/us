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

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    private var options: [(value: String, label: String, emoji: String?)] {
        [
            ("have", "I have", question.optionAEmoji),
            ("never", "I have never", question.optionBEmoji),
        ]
    }

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            HStack(spacing: 10) {
                ForEach(options, id: \.value) { option in
                    choiceButton(label: option.label, emoji: option.emoji, value: option.value)
                }
            }

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    selection = "skip"
                }
            } label: {
                Text("Skip")
                    .modifier(Theme.Typography.CaptionStyle())
                    .foregroundStyle(.black.opacity(0.6))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
    }

    private func choiceButton(label: String, emoji: String?, value: String) -> some View {
        let isSelected = selection == value
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        return Button {
            playTapAnimationAndSelect(value: value)
        } label: {
            VStack(spacing: 10) {
                if let emoji {
                    Text(emoji)
                        .modifier(Theme.Typography.LargeTitleStyle())
                }
                Text(label)
                    .modifier(Theme.Typography.HeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.Colors.light)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.25),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 5
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        isSelected ? Theme.Colors.primaryDark : Color.black.opacity(0.1),
                        lineWidth: isSelected ? 4 : 0
                    )
            )
            .offset(y: isVisuallyPressed ? 5 : 0)
            .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            NeverHaveIEverPressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
    }

    private func playTapAnimationAndSelect(value: String) {
        let haptic = UIImpactFeedbackGenerator(style: .rigid)
        haptic.prepare()
        haptic.impactOccurred(intensity: 1.0)

        animatingValue = value
        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
            selection = value
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            if animatingValue == value { animatingValue = nil }
        }
    }
}

private struct NeverHaveIEverPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                onPressChanged(newValue)
            }
    }
}

#Preview("Unanswered") {
    @Previewable @State var selection: String? = nil
    return NeverHaveIEverQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "Never have I ever pulled an all-nighter just for fun.",
            optionAEmoji: "👍",
            optionBEmoji: "👎"
        ),
        selection: $selection
    )
    .padding()
}

#Preview("I have selected") {
    @Previewable @State var selection: String? = "have"
    return NeverHaveIEverQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "Never have I ever sent a text to the wrong person.",
            optionAEmoji: "👍",
            optionBEmoji: "👎"
        ),
        selection: $selection
    )
    .padding()
}
