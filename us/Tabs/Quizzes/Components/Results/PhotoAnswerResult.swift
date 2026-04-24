//
//  PhotoAnswerResult.swift
//  us
//
//  Created by Grant Rosario on 4/21/26.
//

import SwiftUI
import Kingfisher

/// Result view for a single PhotoAnswer question. Shows side-by-side
/// thumbnails of each partner's submitted photo. Tap a thumbnail to
/// enlarge it in a full-screen viewer.
struct PhotoAnswerResult: View {
    let questionNumber: Int
    let question: QuizQuestion
    let yourName: String
    let partnerName: String
    let yourAnswer: String?
    let partnerAnswer: String?

    @State private var enlargedURL: URL? = nil
    // Aspect of whichever photo loaded first — used so a placeholder cell
    // matches its sibling photo's shape instead of defaulting to a square.
    @State private var peerAspect: CGFloat? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(questionNumber). \(question.prompt)")
                .modifier(Theme.Typography.CaptionStyle())
                .fontWeight(.semibold)
                .foregroundStyle(Theme.Colors.dark)

            HStack(alignment: .top, spacing: 10) {
                photoCell(
                    name: yourName,
                    nameColor: Theme.Colors.primary,
                    payload: PhotoAnswer.decode(yourAnswer ?? "")
                )
                photoCell(
                    name: partnerName,
                    nameColor: Theme.Colors.secondary,
                    payload: PhotoAnswer.decode(partnerAnswer ?? "")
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
        .fullScreenCover(item: PresentedURL.binding($enlargedURL)) { wrapped in
            EnlargedPhotoView(url: wrapped.url) {
                enlargedURL = nil
            }
        }
    }

    @ViewBuilder
    private func photoCell(
        name: String,
        nameColor: Color,
        payload: PhotoAnswer?
    ) -> some View {
        VStack(spacing: 8) {
            if let path = payload?.photoPath, !path.isEmpty {
                PhotoAnswerThumbnail(
                    path: path,
                    onTap: { url in enlargedURL = url },
                    onAspectKnown: { aspect in
                        if peerAspect == nil { peerAspect = aspect }
                    }
                )
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .aspectRatio(peerAspect ?? 1, contentMode: .fit)
                    .frame(maxWidth: 180, maxHeight: 180)
                    .overlay(
                        Text("No answer yet.")
                            .modifier(Theme.Typography.SmallCaptionStyle())
                            .foregroundStyle(Theme.Colors.dark.opacity(0.5))
                    )
            }

            Text(name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(nameColor))
        }
        .frame(maxWidth: .infinity)
    }
}

/// Resolves a Firebase Storage path to a download URL and renders it via
/// Kingfisher. Tapping it bubbles the URL up to the parent for enlargement.
private struct PhotoAnswerThumbnail: View {
    let path: String
    let onTap: (URL) -> Void
    let onAspectKnown: (CGFloat) -> Void

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore
    @State private var url: URL? = nil

    var body: some View {
        Group {
            if let url {
                Button {
                    onTap(url)
                } label: {
                    KFImage(url)
                        .onSuccess { result in
                            let size = result.image.size
                            guard size.height > 0 else { return }
                            onAspectKnown(size.width / size.height)
                        }
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .frame(maxWidth: 180, maxHeight: 180)
                }
                .buttonStyle(.plain)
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

/// Full-screen photo viewer with a dismiss button.
private struct EnlargedPhotoView: View {
    let url: URL
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            KFImage(url)
                .resizable()
                .scaledToFit()
                .padding()

            VStack {
                HStack {
                    Spacer()
                    Button {
                        onDismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .padding()
                }
                Spacer()
            }
        }
    }
}

/// Identifiable wrapper so `URL` can drive a `.fullScreenCover(item:)`.
private struct PresentedURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }

    static func binding(_ source: Binding<URL?>) -> Binding<PresentedURL?> {
        Binding(
            get: { source.wrappedValue.map { PresentedURL(url: $0) } },
            set: { source.wrappedValue = $0?.url }
        )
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

#Preview("Both submitted (placeholder)") {
    // Uses non-resolvable storage paths, so each cell renders the
    // resolving-placeholder state. Good enough to verify layout.
    PhotoAnswerResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "pa_q1",
            prompt: "A photo that captures your happy place."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/your_photo.jpg")),
        partnerAnswer: PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/partner_photo.jpg"))
    )
    .padding()
    .environmentObject(previewAnswersStore())
}

#Preview("Waiting on partner") {
    PhotoAnswerResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "pa_q2",
            prompt: "Your most-used emoji as a real-life thing."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: PhotoAnswer.encode(PhotoAnswer(photoPath: "preview/your_photo.jpg")),
        partnerAnswer: nil
    )
    .padding()
    .environmentObject(previewAnswersStore())
}

#Preview("Neither submitted") {
    PhotoAnswerResult(
        questionNumber: 1,
        question: QuizQuestion(
            id: "pa_q3",
            prompt: "Something in your space that makes you smile."
        ),
        yourName: "Grant",
        partnerName: "Alex",
        yourAnswer: nil,
        partnerAnswer: nil
    )
    .padding()
    .environmentObject(previewAnswersStore())
}
