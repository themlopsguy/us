//
//  DeepTalksQuestion.swift
//  us
//
//  Created by Grant Rosario on 4/17/26.
//

import SwiftUI
import PhotosUI
import Kingfisher

/// Deep Talks question view. Handles the two answering modes for the
/// category: multiple-choice (with a "Write your own answer" option that
/// animates into the text field) and text-only (straight to the text field).
///
/// Answer payload is encoded as JSON via `DeepTalksAnswer` and passed up
/// through the same `@Binding var selection: String?` used by other
/// categories. The multiple-choice path writes immediately when a preset
/// choice is tapped. The text path writes when the user taps the send arrow
/// (which also advances to the next question via `onAdvance`).
struct DeepTalksQuestion: View {
    let question: QuizQuestion
    let answerStyle: DeepTalksAnswerStyle
    let quizId: String
    @Binding var selection: String?

    @EnvironmentObject private var quizAnswersStore: QuizAnswersStore

    private enum Mode { case choices, text }

    @State private var mode: Mode = .choices
    @State private var text: String = ""
    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var localImageData: Data? = nil
    @State private var uploadedPhotoPath: String? = nil
    @State private var resolvedURL: URL? = nil
    @State private var isUploading: Bool = false
    @State private var isPickerPresented: Bool = false
    @FocusState private var textFocused: Bool

    @State private var pressedValue: String? = nil
    @State private var animatingValue: String? = nil

    private static let writeOwnTapKey = "__write_own__"

    init(
        question: QuizQuestion,
        answerStyle: DeepTalksAnswerStyle,
        quizId: String,
        selection: Binding<String?>
    ) {
        self.question = question
        self.answerStyle = answerStyle
        self.quizId = quizId
        self._selection = selection
        self._mode = State(initialValue: answerStyle == .textOnly ? .text : .choices)
    }

    var body: some View {
        Spacer()
        VStack(spacing: 18) {

            ZStack {
                if mode == .choices {
                    choicesView
                        .transition(.move(edge: .top).combined(with: .opacity))
                } else {
                    textInputView
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.82), value: mode)
        }
        .task(id: question.id) {
            resetForQuestion()
            hydrateFromExistingAnswer()
        }
        .onChange(of: pickerItem) { _, newItem in
            Task { await handlePickerChange(newItem) }
        }
    }

    // MARK: - Choices

    @ViewBuilder
    private var choicesView: some View {
        VStack(spacing: 10) {
            if let choices = question.choices, !choices.isEmpty {
                ForEach(Array(choices.enumerated()), id: \.offset) { index, choice in
                    choiceButton(label: choice, value: choice, index: index)
                }
            }
            writeYourOwnButton
        }
    }

    private func choiceButton(label: String, value: String, index: Int) -> some View {
        let current = DeepTalksAnswer.decode(selection ?? "")
        let isSelected = current?.choice == value
        let isVisuallyPressed = pressedValue == value || animatingValue == value
        let letter = String(UnicodeScalar(UInt8(65 + min(index, 25))))

        return Button {
            playTapAnimation(value: value)
            let payload = DeepTalksAnswer(choice: value, text: nil, photoPath: nil)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                selection = DeepTalksAnswer.encode(payload)
            }
        } label: {
            HStack(spacing: 12) {
                Text(letter)
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .foregroundStyle(Theme.Colors.light)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(                        LinearGradient(
                                colors: [
                                    Theme.Colors.primary,
                                    Theme.Colors.primaryDark
                                ],
                                startPoint: .topLeading,
                                endPoint: .trailing
                            ))
                            .shadow(
                                color: .black.opacity(0.35),
                                radius: 0,
                                y: 3
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(
                                Color.white,
                                lineWidth: 2
                            )
                    )


                Text(label)
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
                .padding(.vertical, 16)
                .padding(.horizontal, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.Colors.light)
                        .shadow(
                            color: .black.opacity(isVisuallyPressed ? 0.0 : 0.35),
                            radius: 0,
                            y: isVisuallyPressed ? 0 : 5
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(
                            isSelected ? Theme.Colors.primaryDark : Color.black.opacity(0.1),
                            lineWidth: isSelected ? 3 : 1
                        )
                )
                .offset(y: isVisuallyPressed ? 5 : 0)
                .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            DeepTalksPressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
    }

    private var writeYourOwnButton: some View {
        let value = Self.writeOwnTapKey
        let isVisuallyPressed = pressedValue == value || animatingValue == value

        return Button {
            playTapAnimation(value: value)
            // Raise the keyboard in the same frame the transition starts so
            // the two animations run together instead of stuttering.
            textFocused = true
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                mode = .text
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.light)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Theme.Colors.primary,
                                        Theme.Colors.primaryDark
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(
                                color: .black.opacity(0.35),
                                radius: 0,
                                y: 3
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(Color.white, lineWidth: 2)
                    )

                Text("Write your own answer")
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.Colors.light)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.35),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 5
                    )
            )
            .offset(y: isVisuallyPressed ? 5 : 0)
            .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
        }
        .buttonStyle(
            DeepTalksPressReportingButtonStyle { pressed in
                pressedValue = pressed ? value : (pressedValue == value ? nil : pressedValue)
            }
        )
    }

    // MARK: - Tap animation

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

    // MARK: - Text input

    @ViewBuilder
    private var textInputView: some View {
        VStack(spacing: 12) {
            if hasPhoto {
                photoThumbnailImage
                    .frame(width: 120, height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
                                    .modifier(Theme.Typography.TinyCaptionStyle()).foregroundStyle(.white)
                            }
                            .padding(.horizontal, 4)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.55), in: Capsule())
                            .padding(8)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.scale.combined(with: .opacity))
            }

            HStack(spacing: 10) {
                // Photo picker (left)
                Button {
                    let haptic = UIImpactFeedbackGenerator(style: .soft)
                    haptic.prepare()
                    haptic.impactOccurred()
                    isPickerPresented = true
                } label: {
                    Image(systemName: "photo")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .photosPicker(
                    isPresented: $isPickerPresented,
                    selection: $pickerItem,
                    matching: .images
                )

                TextField("Write your answer…", text: $text, axis: .vertical)
                    .font(.body)
                    .lineLimit(1...5)
                    .focused($textFocused)

                // Hamburger (back to choices) — only in MC quizzes
                if answerStyle == .multipleChoice {
                    Button {
                        Task { await returnToChoices() }
                    } label: {
                        Image("bullet-list")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 26, height: 26)
                    }
                    .padding(.trailing, 5)
                    .buttonStyle(.plain)
                }

                // Send arrow
                Button {
                    let haptic = UIImpactFeedbackGenerator(style: .rigid)
                    haptic.prepare()
                    haptic.impactOccurred(intensity: 1.0)
                    submitTextAndAdvance()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(canSubmit ? Theme.Colors.primary : Color.gray.opacity(0.4))
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 50, style: .continuous)
                    .fill(Theme.Colors.light)
            )
        }
    }

    private var canSubmit: Bool {
        let hasText = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return (hasText || hasPhoto) && !isUploading
    }

    private var hasPhoto: Bool {
        localImageData != nil || uploadedPhotoPath != nil
    }

    /// Prefer freshly-picked local data; fall back to a Kingfisher-backed
    /// load when only the storage path is known (i.e. we navigated back to
    /// a previously answered question). KFImage memory- and disk-caches by
    /// URL, so subsequent navigates back are instant.
    @ViewBuilder
    private var photoThumbnailImage: some View {
        if let data = localImageData, let ui = UIImage(data: data) {
            Image(uiImage: ui)
                .resizable()
                .scaledToFill()
        } else if let url = resolvedURL {
            KFImage(url)
                .resizable()
                .scaledToFill()
        } else {
            Color.black.opacity(0.05)
                .overlay(ProgressView())
        }
    }

    // MARK: - Actions

    private func submitTextAndAdvance() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = DeepTalksAnswer(
            choice: nil,
            text: trimmed.isEmpty ? nil : trimmed,
            photoPath: uploadedPhotoPath
        )
        guard !payload.isEmpty else { return }
        selection = DeepTalksAnswer.encode(payload)
        textFocused = false
    }

    private func returnToChoices() async {
        // Delete uploaded photo if any.
        if let path = uploadedPhotoPath {
            await quizAnswersStore.deleteAnswerPhoto(path: path)
        }
        pickerItem = nil
        localImageData = nil
        uploadedPhotoPath = nil
        resolvedURL = nil
        text = ""
        textFocused = false
        withAnimation { mode = .choices }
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
        // If an older photo was already uploaded, remove it first.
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
        // we already have locally, so subsequent navigates back are instant.
        if let path,
           let url = await quizAnswersStore.answerPhotoURL(path: path) {
            await MainActor.run { self.resolvedURL = url }
            seedKingfisherCache(data: data, url: url)
        }
    }

    private func resetForQuestion() {
        mode = (answerStyle == .textOnly) ? .text : .choices
        text = ""
        pickerItem = nil
        localImageData = nil
        uploadedPhotoPath = nil
        resolvedURL = nil
        isUploading = false
    }

    /// If the user already has a saved answer for this question, reflect it
    /// in the local state so navigating back mid-quiz keeps continuity.
    /// We only resolve the storage URL here — Kingfisher handles loading +
    /// caching from there.
    private func hydrateFromExistingAnswer() {
        guard let raw = selection,
              let payload = DeepTalksAnswer.decode(raw) else { return }

        if let t = payload.text, !t.isEmpty {
            mode = .text
            text = t
        }
        if let p = payload.photoPath, !p.isEmpty {
            mode = .text
            uploadedPhotoPath = p
            Task {
                if let url = await quizAnswersStore.answerPhotoURL(path: p) {
                    await MainActor.run { self.resolvedURL = url }
                }
            }
        }
        // If only a choice is stored, `choicesView` highlights it from `selection`.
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

private struct DeepTalksPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                onPressChanged(newValue)
            }
    }
}

#Preview("Multiple choice — Unanswered") {
    @Previewable @State var selection: String? = nil
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    return DeepTalksQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "What's something small that always makes you feel loved?",
            choices: [
                "A handwritten note",
                "An unexpected hug",
                "Being brought coffee in the morning"
            ]
        ),
        answerStyle: .multipleChoice,
        quizId: "preview_quiz",
        selection: $selection
    )
    .padding()
    .environmentObject(answers)
}

#Preview("Text only — Unanswered") {
    @Previewable @State var selection: String? = nil
    let session = SessionStore()
    let profile = UserProfileStore(sessionStore: session, shouldBind: false)
    let couple = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
    let answers = QuizAnswersStore(sessionStore: session, coupleStore: couple)

    return DeepTalksQuestion(
        question: QuizQuestion(
            id: "preview_q",
            prompt: "Describe a moment this week you wish you could replay."
        ),
        answerStyle: .textOnly,
        quizId: "preview_quiz",
        selection: $selection
    )
    .padding()
    .environmentObject(answers)
}
