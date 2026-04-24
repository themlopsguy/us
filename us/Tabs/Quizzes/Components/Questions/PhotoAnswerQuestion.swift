//
//  PhotoAnswerQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/21/26.
//

import SwiftUI
import PhotosUI
import Kingfisher

/// Photo-only question view. The user picks a single photo from their
/// library — that's the entire answer. No text, no presets. The photo
/// uploads to Firebase Storage and the resulting path is encoded as a
/// `PhotoAnswer` payload via the shared `selection` binding.
///
/// The send arrow commits the answer (advancing to the next question via
/// the player's selection-binding side effects). Selecting a photo alone
/// does NOT auto-advance — the user can re-pick before committing.
struct PhotoAnswerQuestion: View {
    let question: QuizQuestion
    let quizId: String
    @Binding var selection: String?

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var localImageData: Data? = nil
    @State private var uploadedPhotoPath: String? = nil
    @State private var resolvedURL: URL? = nil
    @State private var isUploading: Bool = false
    @State private var isPickerPresented: Bool = false

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    private static let submitTapKey = "__submit__"
    private static let pickerTapKey = "__picker__"

    private var hasPhoto: Bool {
        localImageData != nil || uploadedPhotoPath != nil
    }

    var body: some View {
        VStack(spacing: 18) {
            Spacer()

            if hasPhoto {
                photoThumbnail
                    .transition(.scale.combined(with: .opacity))
            } else {
                pickerCallout
                    .transition(.opacity)
            }

            Spacer()

            controlBar
        }
        .task(id: question.id) {
            resetForQuestion()
            hydrateFromExistingAnswer()
        }
        .onChange(of: pickerItem) { _, newItem in
            Task { await handlePickerChange(newItem) }
        }
    }

    // MARK: - Picker callout (no photo yet)

    private var pickerCallout: some View {
        let value = Self.pickerTapKey
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        return Button {
            playPickerTapAnimation(value: value)
            isPickerPresented = true
        } label: {
            VStack(spacing: 14) {
                Image(systemName: "photo.badge.plus")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
            }
            .frame(width: 140, height: 140)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.Colors.light)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.25),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 5
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.black.opacity(0.1), lineWidth: 1)
            )
            .offset(y: isVisuallyPressed ? 5 : 0)
            .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            PhotoAnswerPressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
        .photosPicker(
            isPresented: $isPickerPresented,
            selection: $pickerItem,
            matching: .images
        )
    }

    /// Picker uses a soft haptic (matches the lighter feel of opening a sheet)
    /// rather than the rigid haptic used for committing the answer.
    private func playPickerTapAnimation(value: String) {
        let haptic = UIImpactFeedbackGenerator(style: .soft)
        haptic.prepare()
        haptic.impactOccurred()

        animatingValue = value

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            if animatingValue == value { animatingValue = nil }
        }
    }

    // MARK: - Thumbnail (photo selected)

    @ViewBuilder
    private var photoThumbnail: some View {
        thumbnailImage
            .frame(width: 240, height: 240)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Button {
                    Task { await clearPhoto() }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(.black.opacity(0.55))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .padding(8)
            }
            .overlay(alignment: .bottomLeading) {
                if isUploading {
                    HStack(spacing: 6) {
                        ProgressView().scaleEffect(0.7).tint(.white)
                        Text("Uploading…")
                            .font(.caption).foregroundStyle(.white)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.55), in: Capsule())
                    .padding(8)
                }
            }
    }

    /// Prefer freshly-picked local data when present (avoids any URL roundtrip
    /// in the picking session). Otherwise resolve via Kingfisher, which
    /// memory- and disk-caches by URL — so navigating back is instant once
    /// the image has been seen once.
    @ViewBuilder
    private var thumbnailImage: some View {
        if let data = localImageData, let ui = UIImage(data: data) {
            Image(uiImage: ui)
                .resizable()
                .scaledToFill()
        } else if let url = resolvedURL {
            KFImage(url)
                .resizable()
                .scaledToFill()
        } else {
            // Path is known but URL hasn't resolved yet (very brief).
            Color.black.opacity(0.05)
                .overlay(ProgressView())
        }
    }

    // MARK: - Submit button (large circle, advances to next question)

    private var controlBar: some View {
        let value = Self.submitTapKey
        let isVisuallyPressed = pressedValue == value || animatingValue == value
        let diameter: CGFloat = 80

        return Button {
            playTapAnimation(value: value)
            submit()
        } label: {
            Image(systemName: "arrow.right")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: diameter, height: diameter)
                .background(
                    Circle()
                        .fill(canSubmit ? Theme.Colors.primary : Color.gray.opacity(0.35))
                        .shadow(
                            color: .black.opacity(isVisuallyPressed || !canSubmit ? 0.0 : 0.25),
                            radius: 0,
                            y: isVisuallyPressed || !canSubmit ? 0 : 3
                        )
                )
                .offset(y: isVisuallyPressed ? 5 : 0)
                .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            PhotoAnswerPressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
        .disabled(!canSubmit)
        .frame(maxWidth: .infinity)
    }

    private func playTapAnimation(value: String) {
        let haptic = UIImpactFeedbackGenerator(style: .rigid)
        haptic.prepare()
        haptic.impactOccurred(intensity: 1.0)

        animatingValue = value

        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            if animatingValue == value { animatingValue = nil }
        }
    }

    private var canSubmit: Bool {
        uploadedPhotoPath != nil && !isUploading
    }

    // MARK: - Actions

    private func submit() {
        guard let path = uploadedPhotoPath else { return }
        let payload = PhotoAnswer(photoPath: path)
        selection = PhotoAnswer.encode(payload)
    }

    private func clearPhoto() async {
        if let path = uploadedPhotoPath {
            await quizAnswersStore.deleteAnswerPhoto(path: path)
        }
        pickerItem = nil
        withAnimation {
            localImageData = nil
            resolvedURL = nil
        }
        uploadedPhotoPath = nil
    }

    private func handlePickerChange(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        guard let data = try? await item.loadTransferable(type: Data.self) else { return }
        // Discard any previously uploaded photo before uploading the new one.
        if let oldPath = uploadedPhotoPath {
            await quizAnswersStore.deleteAnswerPhoto(path: oldPath)
            uploadedPhotoPath = nil
            resolvedURL = nil
        }
        await MainActor.run {
            withAnimation { self.localImageData = data }
            self.isUploading = true
        }
        let path = await quizAnswersStore.uploadAnswerPhoto(
            quizId: quizId,
            questionId: question.id,
            imageData: data
        )
        await MainActor.run {
            self.uploadedPhotoPath = path
            self.isUploading = false
        }
        // Resolve the storage URL and seed Kingfisher's cache with the bytes
        // we already have locally so subsequent navigates back are instant.
        if let path,
           let url = await quizAnswersStore.answerPhotoURL(path: path) {
            await MainActor.run { self.resolvedURL = url }
            seedKingfisherCache(data: data, url: url)
        }
    }

    private func resetForQuestion() {
        pickerItem = nil
        localImageData = nil
        uploadedPhotoPath = nil
        resolvedURL = nil
        isUploading = false
    }

    /// Restore the photo if the user already submitted one for this question
    /// (e.g. coming back via the toolbar back button). We only resolve the
    /// storage URL — Kingfisher handles caching/loading from there.
    private func hydrateFromExistingAnswer() {
        guard let raw = selection,
              let payload = PhotoAnswer.decode(raw),
              let path = payload.photoPath, !path.isEmpty else { return }
        uploadedPhotoPath = path
        Task {
            if let url = await quizAnswersStore.answerPhotoURL(path: path) {
                await MainActor.run { self.resolvedURL = url }
            }
        }
    }

    private func seedKingfisherCache(data: Data, url: URL) {
        guard let image = UIImage(data: data) else { return }
        ImageCache.default.store(
            image,
            original: data,
            forKey: url.cacheKey
        )
    }
}

private struct PhotoAnswerPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                onPressChanged(newValue)
            }
    }
}

#Preview("Empty") {
    @Previewable @State var selection: String? = nil
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    return PhotoAnswerQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "A photo that captures your happy place."
        ),
        quizId: "preview_quiz",
        selection: $selection
    )
    .padding()
    .environmentObject(answers)
}
