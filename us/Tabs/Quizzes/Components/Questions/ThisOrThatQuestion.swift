//
//  ThisOrThatQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// This or That question view. Image-based: two stacked image options with
/// an "or" divider between them, plus a skip link. Stores "A", "B", or
/// "skip" as the answer value.
struct ThisOrThatQuestion: View {
    let question: QuizQuestion
    @Binding var selection: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {

            VStack(spacing: 15) {
                imageOption(
                    asset: question.optionAImage,
                    value: "A"
                )
                imageOption(
                    asset: question.optionBImage,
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
            .padding(.top, 20)
        }
    }

    private var orBadge: some View {
        Text("OR")
            .modifier(Theme.Typography.SmallHeadlineStyle())
            .foregroundStyle(Theme.Colors.dark)
            .frame(width: 55, height: 55)
            .background(Rectangle().fill(Theme.Colors.light))
            .cornerRadius(10)
            .shadow(
                color: .black.opacity(0.25),
                radius: 0,
                y: 5,
            )
            .overlay(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
            .stroke(
                Theme.Colors.primary,
                lineWidth: 3
            ))
    }

    @ViewBuilder
    private func imageOption(asset: String?, value: String) -> some View {
        let isSelected = selection == value

        Button {
            let haptic = UIImpactFeedbackGenerator(style: .rigid)
            haptic.prepare()
            haptic.impactOccurred(intensity: 1.0)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selection = value
            }
        } label: {
            ZStack {
                if let asset, !asset.isEmpty {
                    Image(asset)
                        .resizable()
                        //.scaledToFill()
                } else {
                    Rectangle().fill(.thinMaterial)
                }
            }
            //.frame(maxWidth: .infinity)
            .aspectRatio(4.0/3.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(
                        isSelected ? Theme.Colors.primaryDark : Color.black.opacity(0.1),
                        lineWidth: isSelected ? 4 : 0
                    )
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }
}

#Preview("Unanswered") {
    @Previewable @State var selection: String? = nil
    return ThisOrThatQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "This or that?",
            optionAImage: "q1-pg-beach",
            optionBImage: "q1-pg-mountain"
        ),
        selection: $selection
    )
    .padding()
}

#Preview("Option A selected") {
    @Previewable @State var selection: String? = "A"
    return ThisOrThatQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "This or that?",
            optionAImage: "q3-pg-boutique-balcony",
            optionBImage: "q3-pg-lakeside"
        ),
        selection: $selection
    )
    .padding()
}

#Preview("Skipped") {
    @Previewable @State var selection: String? = "skip"
    return ThisOrThatQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "This or that?",
            optionAImage: "q9-pg-northern-lights",
            optionBImage: "q9-pg-sailboat"
        ),
        selection: $selection
    )
    .padding()
}
