//
//  DrawingGameView.swift
//  us
//
//  Created by Grant Rosario on 4/2/26.
//

import SwiftUI
import Combine

struct DrawingGameView: View {
    let session: CoupleGameSession
    let isDrawer: Bool
    let partnerName: String
    var onActiveStrokeChanged: (([DrawingPoint]) -> Void)? = nil
    var onStrokeCompleted: ((DrawingStroke) -> Void)? = nil
    var onClear: (() -> Void)? = nil
    let onGuess: (String) -> Bool
    let onWrongGuess: (String) -> Void
    let onTimedOut: () -> Void
    let onDismiss: () -> Void

    @State private var guessText: String = ""
    @State private var wrongGuess = false
    @State private var showGuesserWinAlert = false
    @State private var showDrawerWinAlert = false
    @State private var showLeaveConfirmation = false
    @State private var showPartnerLeftAlert = false
    @State private var showTimeUpAlert = false
    @State private var showTooManyGuessesAlert = false
    @State private var secondsRemaining: Int = 60
    @State private var timerActive = true
    @FocusState private var guessFocused: Bool

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var wrongGuesses: [String] {
        session.wrongGuesses ?? []
    }

    private var gameIsOver: Bool {
        session.gameResult != nil
    }

    var body: some View {
        VStack(spacing: 12) {
            // Role indicator
            HStack {
                Image(systemName: isDrawer ? "pencil.tip" : "questionmark.bubble")
                    .foregroundStyle(Theme.Colors.primary)
                Text(isDrawer ? "You are drawing" : "Guess what's being drawn!")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            // Timer
            Text("\(secondsRemaining)")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(secondsRemaining <= 10 ? Color.red : Theme.Colors.primary)
                .contentTransition(.numericText())
                .animation(.default, value: secondsRemaining)

            // Drawing canvas
            DrawingCanvasView(
                strokes: session.strokes ?? [],
                activeStroke: session.activeStroke ?? [],
                canDraw: isDrawer && !gameIsOver,
                onActiveStrokeChanged: onActiveStrokeChanged,
                onStrokeCompleted: onStrokeCompleted,
                onClear: isDrawer ? onClear : nil
            )
            .padding(.horizontal)

            if isDrawer {
                drawerFooter
            } else {
                guesserFooter
            }

            // Wrong guess circles
            wrongGuessIndicator
                .padding(.horizontal)

            Spacer(minLength: 0)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    showLeaveConfirmation = true
                } label: {
                    Image(systemName: "chevron.left")
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onReceive(timer) { _ in
            guard timerActive, !gameIsOver else { return }
            updateTimer()
        }
        .onAppear {
            syncTimer()
        }
        // Guesser wins — guesser sees this
        .customAlert(
            title: "You got it!",
            message: "The word was \"\(session.targetWord ?? "")\"",
            buttonTitle: "Continue",
            isPresented: $showGuesserWinAlert,
            action: { onDismiss() },
            primaryActionType: "regular"
        )
        // Guesser wins — drawer sees this
        .customAlert(
            title: "\(partnerName) won!",
            message: "They guessed \"\(session.targetWord ?? "")\"!",
            buttonTitle: "OK",
            isPresented: $showDrawerWinAlert,
            action: { onDismiss() },
            primaryActionType: "regular"
        )
        // Time's up
        .customAlert(
            title: "Time's up!",
            message: "The word was \"\(session.targetWord ?? "")\".",
            buttonTitle: "OK",
            isPresented: $showTimeUpAlert,
            action: { onDismiss() },
            primaryActionType: "regular"
        )
        // Too many wrong guesses
        .customAlert(
            title: "Out of guesses!",
            message: "\(isDrawer ? partnerName : "You") used all 3 guesses. The word was \"\(session.targetWord ?? "")\".",
            buttonTitle: "OK",
            isPresented: $showTooManyGuessesAlert,
            action: { onDismiss() },
            primaryActionType: "regular"
        )
        // Leave confirmation
        .customTwoButtonAlert(
            title: "Leave game?",
            message: "The game will be canceled and you'll have to start a new one.",
            primaryButtonTitle: "Leave",
            primaryAction: { onDismiss() },
            primaryActionType: "destructive",
            secondaryButtonTitle: "Cancel",
            secondaryAction: { },
            secondaryActionType: "secondary",
            isPresented: $showLeaveConfirmation
        )
        // Partner left
        .customAlert(
            title: "\(partnerName) left",
            message: "\(partnerName) has left the game.",
            buttonTitle: "OK",
            isPresented: $showPartnerLeftAlert,
            action: { onDismiss() },
            primaryActionType: "regular"
        )
        .onChange(of: session.gameResult) { result in
            guard let result else { return }
            timerActive = false
            switch result {
            case "won":
                if isDrawer {
                    showDrawerWinAlert = true
                } else {
                    showGuesserWinAlert = true
                }
            case "timeUp":
                showTimeUpAlert = true
            case "tooManyGuesses":
                showTooManyGuessesAlert = true
            default:
                break
            }
        }
        .onChange(of: session.partnerLeftGame) { leftUID in
            guard let leftUID, leftUID != currentUserUID else { return }
            timerActive = false
            showPartnerLeftAlert = true
        }
    }

    /// We don't own sessionStore here, so derive from session participants + isDrawer.
    private var currentUserUID: String? {
        isDrawer ? session.drawerUserId : session.guesserUserId
    }

    // MARK: - Timer

    private func syncTimer() {
        guard let startedAt = session.drawingStartedAt else { return }
        let elapsed = Int(Date().timeIntervalSince(startedAt))
        secondsRemaining = max(0, 60 - elapsed)
        if secondsRemaining <= 0 {
            timerActive = false
        }
    }

    private func updateTimer() {
        guard let startedAt = session.drawingStartedAt else { return }
        let elapsed = Int(Date().timeIntervalSince(startedAt))
        let remaining = max(0, 60 - elapsed)

        withAnimation {
            secondsRemaining = remaining
        }

        if remaining <= 0 {
            timerActive = false
            onTimedOut()
        }
    }

    // MARK: - Wrong Guess Indicator

    private var wrongGuessIndicator: some View {
        HStack(spacing: 16) {
            ForEach(0..<3, id: \.self) { index in
                VStack(spacing: 4) {
                    Circle()
                        .fill(index < wrongGuesses.count ? Color.red.opacity(0.15) : Color.gray.opacity(0.15))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Group {
                                if index < wrongGuesses.count {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.red)
                                }
                            }
                        )
                        .overlay(
                            Circle()
                                .stroke(index < wrongGuesses.count ? Color.red.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1.5)
                        )

                    if index < wrongGuesses.count {
                        Text(wrongGuesses[index])
                            .font(.caption2)
                            .foregroundStyle(.red)
                            .lineLimit(1)
                    }
                }
            }
        }
    }

    // MARK: - Drawer Footer

    private var drawerFooter: some View {
        VStack(spacing: 8) {
            if let word = session.targetWord {
                Text("Drawing: \"\(word)\"")
                    .font(.headline)
                    .foregroundStyle(Theme.Colors.primary)
            }

            Text("Draw with your finger on the canvas above.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }

    // MARK: - Guesser Footer

    private var guesserFooter: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                TextField("Type your guess...", text: $guessText)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.thinMaterial)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(
                                wrongGuess ? Color.red : Color.clear,
                                lineWidth: 2
                            )
                    )
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($guessFocused)
                    .onSubmit { submitGuess() }
                    .disabled(gameIsOver || wrongGuesses.count >= 3)

                Button {
                    submitGuess()
                } label: {
                    Text("Guess")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(gameIsOver || wrongGuesses.count >= 3 ? Color.gray : Theme.Colors.primary)
                        )
                }
                .buttonStyle(.plain)
                .disabled(gameIsOver || wrongGuesses.count >= 3)
            }
            .padding(.horizontal)
        }
    }

    private func submitGuess() {
        let trimmed = guessText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !gameIsOver, wrongGuesses.count < 3 else { return }

        if onGuess(trimmed) {
            // Correct!
            showGuesserWinAlert = true
            timerActive = false
            guessFocused = false
        } else {
            // Wrong — flash red, record the guess, clear
            onWrongGuess(trimmed)
            withAnimation(.easeInOut(duration: 0.15)) {
                wrongGuess = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation {
                    wrongGuess = false
                }
                guessText = ""
            }
        }
    }
}
