//
//  WouldYouRatherResult.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

struct WouldYouRatherResult: View {
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    var body: some View {
        BinaryChoiceResultView(
            prompt: question.prompt,
            optionATitle: question.optionA ?? "",
            optionBTitle: question.optionB ?? "",
            valueA: "A",
            valueB: "B",
            yourName: yourName,
            partnerName: partnerName,
            yourPick: yourAnswer,
            partnerPick: partnerAnswer,
            emojiA: question.optionAEmoji,
            emojiB: question.optionBEmoji
        )
    }
}
