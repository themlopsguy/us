//
//  WhosMoreLikelyToQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Who's More Likely To question view. Always shows a 2×2 grid:
///   [Partner A]  [Partner B]
///   [  Both   ]  [ Neither ]
///
/// Answer values stored: partnerAUID, partnerBUID, "both", or "neither".
struct WhosMoreLikelyToQuestion: View {
    let question: QuizQuestion
    let partnerAName: String
    let partnerBName: String
    let partnerAUID: String
    let partnerBUID: String
    @Binding var selection: String?

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    private let partnerButtonHeight: CGFloat = 120
    private let partnerButtonVerticalPadding: CGFloat = 14
    private let secondaryButtonHeight: CGFloat = 40
    private let secondaryButtonVerticalPadding: CGFloat = 10

    var body: some View {
        Spacer()
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                gridButton(
                    title: partnerAName,
                    value: partnerAUID,
                    minHeight: partnerButtonHeight,
                    verticalPadding: partnerButtonVerticalPadding
                )
                gridButton(
                    title: partnerBName,
                    value: partnerBUID,
                    minHeight: partnerButtonHeight,
                    verticalPadding: partnerButtonVerticalPadding
                )
            }

            gridButton(
                title: "Both",
                value: "both",
                minHeight: secondaryButtonHeight,
                verticalPadding: secondaryButtonVerticalPadding
            )
            gridButton(
                title: "Neither",
                value: "neither",
                minHeight: secondaryButtonHeight,
                verticalPadding: secondaryButtonVerticalPadding
            )
        }
    }

    private func gridButton(
        title: String,
        value: String,
        minHeight: CGFloat,
        verticalPadding: CGFloat
    ) -> some View {
        let isSelected = selection == value
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        return Button {
            playTapAnimationAndSelect(value: value)
        } label: {
            Text(title)
                .modifier(Theme.Typography.HeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .frame(maxWidth: .infinity)
                .frame(minHeight: minHeight)
                .padding(.vertical, verticalPadding)
                .padding(.horizontal, 10)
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
                            lineWidth: isSelected ? 4 : 1
                        )
                )
                .offset(y: isVisuallyPressed ? 5 : 0)
                .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            WhosMoreLikelyToPressReportingButtonStyle { pressed in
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

private struct WhosMoreLikelyToPressReportingButtonStyle: ButtonStyle {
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
    return WhosMoreLikelyToQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "leave dishes in the sink overnight"
        ),
        partnerAName: "Alex",
        partnerBName: "Sam",
        partnerAUID: "uid_alex",
        partnerBUID: "uid_sam",
        selection: $selection
    )
    .padding()
}

#Preview("Both selected") {
    @Previewable @State var selection: String? = "both"
    return WhosMoreLikelyToQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "fall asleep during a movie"
        ),
        partnerAName: "Alex",
        partnerBName: "Sam",
        partnerAUID: "uid_alex",
        partnerBUID: "uid_sam",
        selection: $selection
    )
    .padding()
}
