//
//  AgreeOrDisagreeQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/16/26.
//

import SwiftUI

/// Agree or Disagree question view. Shows the statement and a 5-point image
/// scale from "Strongly Agree" (stored as "5") down to "Strongly Disagree"
/// (stored as "1"), plus a skip option. Each choice is an image that
/// cross-fades to its `-chosen` variant when selected.
struct AgreeOrDisagreeQuestion: View {
    let question: QuizQuestion
    @Binding var selection: String?

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    private static let labelColumnWidth: CGFloat = 110

    private let options: [(value: String, asset: String, label: String)] = [
        ("1", "ag-1", "Strongly Agree"),
        ("2", "ag-2", "Agree"),
        ("3", "ag-3", "Neutral"),
        ("4", "ag-4", "Disagree"),
        ("5", "ag-5", "Strongly Disagree"),
    ]

    var body: some View {
        VStack(spacing: 30) {
            Text(question.prompt)
                .modifier(Theme.Typography.TitleStyle())
                .foregroundStyle(Theme.Colors.dark)
                .multilineTextAlignment(.center)
                .lineLimit(3, reservesSpace: true)
                .padding(.horizontal, 8)

            HStack(spacing: 0) {
                labelColumn(visible: false)
                VStack(spacing: 20) {
                    ForEach(options, id: \.value) { option in
                        imageChoice(
                            asset: option.asset,
                            label: option.label,
                            value: option.value
                        )
                    }
                }
                labelColumn(visible: true)
            }
            .padding(.horizontal, 8)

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

    @ViewBuilder
    private func imageChoice(asset: String, label: String, value: String) -> some View {
        let isSelected = selection == value
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        Button {
            playTapAnimationAndSelect(value: value)
        } label: {
            ZStack {
                Image(asset)
                    .resizable()
                    .scaledToFit()
                    .opacity(isSelected ? 0 : 1)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.35),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 5
                    )

                Image("\(asset)-chosen")
                    .resizable()
                    .scaledToFit()
                    .opacity(isSelected ? 1 : 0)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.35),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 5
                    )
            }
            .offset(y: isVisuallyPressed ? 5 : 0)
            .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
            .accessibilityLabel(label)
        }
        .buttonStyle(
            AgreeOrDisagreePressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
    }

    @ViewBuilder
    private func labelColumn(visible: Bool) -> some View {
        VStack(alignment: .center, spacing: 0) {
            Text("Strongly\nAgree")
            Spacer(minLength: 0)
            Text("Strongly\nDisagree")
        }
        .multilineTextAlignment(.center)
        .modifier(Theme.Typography.SmallCaptionStyle())
        .foregroundStyle(.black.opacity(0.4))
        .lineLimit(2)
        .padding(.vertical, 30)
        .frame(width: Self.labelColumnWidth, alignment: .center)
        .padding(.leading, visible ? 8 : 0)
        .opacity(visible ? 1 : 0)
        .accessibilityHidden(!visible)
    }

    private func playTapAnimationAndSelect(value: String) {
        let haptic = UIImpactFeedbackGenerator(style: .rigid)
        haptic.prepare()
        haptic.impactOccurred(intensity: 1.0)

        animatingValue = value
        withAnimation(.easeInOut(duration: 0.25)) {
            selection = value
        }

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            if animatingValue == value { animatingValue = nil }
        }
    }
}

private struct AgreeOrDisagreePressReportingButtonStyle: ButtonStyle {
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
    return AgreeOrDisagreeQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "We should go out more often than we stay in."
        ),
        selection: $selection
    )
    .padding()
}

#Preview("Agree selected") {
    @Previewable @State var selection: String? = "4"
    return AgreeOrDisagreeQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "We should go out more often than we stay in."
        ),
        selection: $selection
    )
    .padding()
}
