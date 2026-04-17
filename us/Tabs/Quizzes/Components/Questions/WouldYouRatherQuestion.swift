//
//  WouldYouRatherQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Would You Rather question view. Stores "A" or "B" as the answer value.
struct WouldYouRatherQuestion: View {
    let question: QuizQuestion
    @Binding var selection: String?

    var body: some View {
        BinaryChoiceQuestionView(
            prompt: question.prompt,
            optionATitle: question.optionA ?? "",
            optionBTitle: question.optionB ?? "",
            valueA: "A",
            valueB: "B",
            selectedValue: $selection,
            dividerLabel: "OR",
            emojiA: question.optionAEmoji,
            emojiB: question.optionBEmoji
        )
    }
}
