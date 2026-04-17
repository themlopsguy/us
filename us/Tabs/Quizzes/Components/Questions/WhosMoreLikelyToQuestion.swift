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

    var body: some View {
        VStack(spacing: 18) {
            Text("Who's more likely to \(question.prompt)?")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            let columns = [GridItem(.flexible(), spacing: 12),
                           GridItem(.flexible(), spacing: 12)]

            LazyVGrid(columns: columns, spacing: 12) {
                gridButton(title: partnerAName, value: partnerAUID)
                gridButton(title: partnerBName, value: partnerBUID)
                gridButton(title: "Both", value: "both")
                gridButton(title: "Neither", value: "neither")
            }
        }
    }

    private func gridButton(title: String, value: String) -> some View {
        let isSelected = selection == value

        return Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selection = value
            }
        } label: {
            Text(title)
                .font(.headline)
                .foregroundStyle(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 80)
                .padding(.vertical, 14)
                .padding(.horizontal, 10)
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
