//
//  WouldYouRatherQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Would You Rather question view. Two stacked text choices with an "OR"
/// divider. Stores "A" or "B" as the answer value.
struct WouldYouRatherQuestion: View {
    let question: QuizQuestion
    @Binding var selection: String?

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    var body: some View {
        VStack(spacing: 18) {

            VStack(spacing: 25) {
                choiceButton(
                    title: question.optionA ?? "",
                    emoji: question.optionAEmoji,
                    value: "A"
                )

//                Text("OR")
//                    .modifier(Theme.Typography.HeadlineStyle())
//                    .fontWeight(.bold)
//                    .foregroundStyle(.secondary)

                choiceButton(
                    title: question.optionB ?? "",
                    emoji: question.optionBEmoji,
                    value: "B"
                )
            }
            .overlay(orBadge)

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
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 8)
        }
    }
    
    private var orBadge: some View {
        Text("OR")
            .modifier(Theme.Typography.SmallHeadlineStyle())
            .foregroundStyle(Theme.Colors.dark)
            .frame(width: 55, height: 55)
            .background(Rectangle().fill(Color.white))
            .cornerRadius(10)
            .shadow(
                color: .black.opacity(0.25),
                radius: 0,
                y: 5,
            )
            .overlay(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(
                Theme.Colors.tertiary,
                lineWidth: 3
            ))
    }

    private func choiceButton(title: String, emoji: String?, value: String) -> some View {
        let isSelected = selection == value
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        return Button {
            playTapAnimationAndSelect(value: value)
        } label: {
            VStack(spacing: 6) {
                if let emoji {
                    Text(emoji)
                        .modifier(Theme.Typography.LargeTitleStyle())
                }
                Text(title)
                    .modifier(Theme.Typography.HeadlineStyle())
            }
            .foregroundStyle(Theme.Colors.dark)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 50)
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
            WouldYouRatherPressReportingButtonStyle { pressed in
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

private struct WouldYouRatherPressReportingButtonStyle: ButtonStyle {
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
    return WouldYouRatherQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "Would you rather…",
            optionA: "Travel the world for a year",
            optionB: "Own your dream home",
            optionAEmoji: "✈️",
            optionBEmoji: "🏡"
        ),
        selection: $selection
    )
    .padding()
}

#Preview("Option A selected") {
    @Previewable @State var selection: String? = "A"
    return WouldYouRatherQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "Would you rather…",
            optionA: "Always be 30 minutes early",
            optionB: "Always be 5 minutes late",
            optionAEmoji: "⏰",
            optionBEmoji: "🐢"
        ),
        selection: $selection
    )
    .padding()
}
