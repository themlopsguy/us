//
//  DeepTalksResult.swift
//  us
//
//  Created by Grant Rosario on 4/17/26.
//

import SwiftUI
import Kingfisher

/// Result view for a single Deep Talks question. For each partner shows
/// whichever of (preset choice, free text, photo) they supplied. No match
/// indicator — free-text/photo answers don't compare cleanly.
struct DeepTalksResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(questionNumber). \(question.prompt)")
                .modifier(Theme.Typography.CaptionStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.dark)

            VStack(spacing: 10) {
                answerCard(
                    name: partnerName,
                    nameColor: Theme.Colors.secondary,
                    payload: DeepTalksAnswer.decode(partnerAnswer ?? ""),
                    isYours: false
                )
                answerCard(
                    name: yourName,
                    nameColor: Theme.Colors.primary,
                    payload: DeepTalksAnswer.decode(yourAnswer ?? ""),
                    isYours: true
                )
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.Colors.light)
                .shadow(
                    color: .black.opacity(0.25),
                    radius: 0,
                    y: 3
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func answerCard(
        name: String,
        nameColor: Color,
        payload: DeepTalksAnswer?,
        isYours: Bool
    ) -> some View {
        // Message-thread layout: yours → payload left, name pill right,
        // card aligned trailing; partner → name pill left, payload right,
        // card aligned leading.
        HStack(alignment: .bottom, spacing: 10) {
            if isYours {
                payloadStack(payload: payload)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.Colors.tertiary.opacity(0.4))
                    )
                namePill(name: name, nameColor: nameColor)
            } else {
                namePill(name: name, nameColor: nameColor)
                payloadStack(payload: payload)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.Colors.tertiary.opacity(0.4))
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: isYours ? .trailing : .leading)
    }

    @ViewBuilder
    private func namePill(name: String, nameColor: Color) -> some View {
        Text(name)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(nameColor))
    }

    @ViewBuilder
    private func payloadStack(payload: DeepTalksAnswer?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let payload, !payload.isEmpty {
                if let path = payload.photoPath, !path.isEmpty {
                    DeepTalksPhotoThumbnail(path: path)
                }
                if let choice = payload.choice, !choice.isEmpty {
                    Text(choice)
                        .modifier(Theme.Typography.SmallCaptionStyle())
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.dark)

                }
                if let text = payload.text, !text.isEmpty {
                    Text(text)
                        .modifier(Theme.Typography.SmallCaptionStyle())
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.dark)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("No answer yet.")
                    .modifier(Theme.Typography.SmallCaptionStyle())
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.Colors.dark.opacity(0.5))
            }
        }
    }
}

/// Resolves a Firebase Storage path to a download URL and renders it via
/// Kingfisher. Scoped to this view because it's only used here.
private struct DeepTalksPhotoThumbnail: View {
    let path: String

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore
    @State private var url: URL? = nil

    var body: some View {
        Group {
            if let url {
                KFImage(url)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(maxWidth: 180, maxHeight: 180)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.thinMaterial)
                    .frame(width: 140, height: 140)
                    .overlay(ProgressView())
            }
        }
        .task(id: path) {
            url = await quizAnswersStore.answerPhotoURL(path: path)
        }
    }
}

// MARK: - Previews

#if DEBUG
private func previewAnswersStore() -> QuizAnswersStore {
    let session = SessionStore.preview()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    return QuizAnswersStore(sessionStore: session, coupleStore: couple)
}
#endif

#Preview("Both — preset choices") {
    DeepTalksResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "dt_q1",
            prompt: "What's something small that always makes you feel loved?"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(choice: "An unexpected hug", text: nil, photoPath: nil)
        ),
        partnerAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(choice: "A handwritten note", text: nil, photoPath: nil)
        )
    )
    .padding()
    .environmentObject(previewAnswersStore())
}

#Preview("Both — free text") {
    DeepTalksResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "dt_q2",
            prompt: "Describe a moment this week you wish you could replay."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(
                choice: nil,
                text: "Slow morning on the back porch with coffee — neither of us in a rush.",
                photoPath: nil
            )
        ),
        partnerAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(
                choice: nil,
                text: "Laughing at that ridiculous menu typo at dinner.",
                photoPath: nil
            )
        )
    )
    .padding()
    .environmentObject(previewAnswersStore())
}

#Preview("Mixed — choice + text") {
    DeepTalksResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "dt_q3",
            prompt: "When do you feel most like yourself with me?"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(choice: "On long drives", text: nil, photoPath: nil)
        ),
        partnerAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(
                choice: nil,
                text: "When we're cooking something new together and it almost goes wrong.",
                photoPath: nil
            )
        )
    )
    .padding()
    .environmentObject(previewAnswersStore())
}

#Preview("Waiting on partner") {
    DeepTalksResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "dt_q4",
            prompt: "What's a quiet thing about us that you love?"
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: DeepTalksAnswer.encode(
            DeepTalksAnswer(
                choice: nil,
                text: "How we always end up reading next to each other without saying anything.",
                photoPath: nil
            )
        ),
        partnerAnswer: nil
    )
    .padding()
    .environmentObject(previewAnswersStore())
}
