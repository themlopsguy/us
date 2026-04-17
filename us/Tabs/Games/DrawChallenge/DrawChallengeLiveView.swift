//
//  DrawChallengeLiveView.swift
//  us
//
//  Created by Grant Rosario on 3/30/26.
//

import SwiftUI

struct DrawChallengeLiveView: View {
    @EnvironmentObject private var sessionStore: SessionStore
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var coupleGameSessionStore: CoupleGameSessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var overlayState: OverlayState = .askToChallenge
    @State private var rolesAssigned = false
    @State private var partnerName: String = "Your partner"
    @State private var showLeaveConfirmation = false
    @State private var showPartnerLeftAlert = false
    @State private var gameWasActive = false

    private let gameId = "drawing_challenge"

    enum OverlayState: Equatable {
        case askToChallenge
        case waitingForPartner
        case none
    }

    private var session: CoupleGameSession {
        coupleGameSessionStore.session(for: gameId)
    }

    private var isDrawer: Bool {
        coupleGameSessionStore.isDrawer(for: gameId)
    }

    /// True when the game is in the drawing phase (DrawingGameView handles its own alerts).
    private var isInDrawingPhase: Bool {
        session.drawingGamePhase == .drawing
    }

    /// True when DrawingGameView is on screen (drawing or completed — completed keeps it visible for win alerts).
    private var isInDrawingOrCompletedPhase: Bool {
        session.drawingGamePhase == .drawing || session.drawingGamePhase == .completed
    }

    var body: some View {
        ZStack {
            // MARK: - Game Phases
            if overlayState == .none {
                gamePhaseContent
            } else {
                placeholderBackground
            }

            // MARK: - Challenge Overlay
            if overlayState != .none {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .transition(.opacity)

                overlayCard
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .navigationTitle("Drawing Challenge")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(overlayState == .none)
        .toolbar {
            // Show a back chevron on non-drawing phases (roleReveal, wordEntry)
            // DrawingGameView handles its own back button during drawing/completed
            if overlayState == .none && !isInDrawingOrCompletedPhase {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showLeaveConfirmation = true
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: overlayState)
        .onAppear {
            resolveInitialState()
            loadPartnerName()
        }
        .onChange(of: coupleStore.coupleId) { _ in
            // Retry loading partner name once couple data arrives
            if partnerName == "Your partner" {
                loadPartnerName()
            }
        }
        .onChange(of: coupleGameSessionStore.sessionsByGameId) { _ in
            handleSessionChange()
        }
        // Leave confirmation for non-drawing phases (roleReveal, wordEntry)
        .customTwoButtonAlert(
            title: "Leave game?",
            message: "The game will be canceled and you'll have to start a new one.",
            primaryButtonTitle: "Leave",
            primaryAction: { leaveAndDismiss() },
            primaryActionType: "destructive",
            secondaryButtonTitle: "Cancel",
            secondaryAction: { },
            secondaryActionType: "secondary",
            isPresented: $showLeaveConfirmation
        )
        // Partner left alert for non-drawing phases
        .customAlert(
            title: "\(partnerName) left",
            message: "\(partnerName) has left the game.",
            buttonTitle: "OK",
            isPresented: $showPartnerLeftAlert,
            action: { cleanupAndDismiss() },
            primaryActionType: "regular"
        )
    }

    // MARK: - Game Phase Content

    @ViewBuilder
    private var gamePhaseContent: some View {
        switch session.drawingGamePhase {
        case .roleReveal:
            RoleRevealView(isDrawer: isDrawer) {
                Task {
                    await coupleGameSessionStore.setDrawingGamePhase(
                        for: gameId,
                        phase: .wordEntry
                    )
                }
            }

        case .wordEntry:
            WordEntryView(isDrawer: isDrawer) { word in
                Task {
                    await coupleGameSessionStore.setTargetWord(for: gameId, word: word)
                }
            }

        case .drawing, .completed:
            DrawingGameView(
                session: session,
                isDrawer: isDrawer,
                partnerName: partnerName,
                onActiveStrokeChanged: { points in
                    Task {
                        await coupleGameSessionStore.updateActiveStroke(for: gameId, points: points)
                    }
                },
                onStrokeCompleted: { stroke in
                    Task {
                        await coupleGameSessionStore.completeStroke(for: gameId, stroke: stroke)
                    }
                },
                onClear: {
                    Task {
                        await coupleGameSessionStore.clearStrokes(for: gameId)
                    }
                },
                onGuess: { guess in
                    let correct = coupleGameSessionStore.checkGuess(for: gameId, guess: guess)
                    if correct {
                        Task {
                            await coupleGameSessionStore.setGameWon(for: gameId)
                        }
                    }
                    return correct
                },
                onWrongGuess: { guess in
                    Task {
                        await coupleGameSessionStore.recordWrongGuess(for: gameId, guess: guess)
                        // Brief pause to let the Firestore listener update local state
                        try? await Task.sleep(nanoseconds: 300_000_000)
                        let currentCount = coupleGameSessionStore.session(for: gameId).wrongGuesses?.count ?? 0
                        if currentCount >= 3 {
                            await coupleGameSessionStore.setGameLost(for: gameId, reason: "tooManyGuesses")
                        }
                    }
                },
                onTimedOut: {
                    Task {
                        // Only one device needs to write this — let the guesser do it,
                        // but either is fine since it's idempotent
                        await coupleGameSessionStore.setGameLost(for: gameId, reason: "timeUp")
                    }
                },
                onDismiss: { cleanupAndDismiss() }
            )

        case .none:
            // Waiting for roles to be assigned
            VStack(spacing: 24) {
                ProgressView()
                    .controlSize(.large)
                Text("Setting up the game...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var placeholderBackground: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "pencil.and.scribble")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.primary)
            Text("Drawing Challenge")
                .font(.title2.weight(.semibold))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Overlay Card

    @ViewBuilder
    private var overlayCard: some View {
        switch overlayState {
        case .askToChallenge:
            challengePromptCard
        case .waitingForPartner:
            waitingCard
        case .none:
            EmptyView()
        }
    }

    private var challengePromptCard: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.primary)

            Text("Challenge your partner?")
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            Text("We'll send them a notification to come play Drawing Challenge with you.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("No")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(.thinMaterial)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(.quaternary, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    Task {
                        await challengePartner()
                    }
                } label: {
                    Text("Yes!")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Theme.Colors.primary)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .padding(.horizontal, 32)
    }

    private var waitingCard: some View {
        VStack(spacing: 20) {
            ProgressView()
                .controlSize(.large)

            Text("Notification sent!")
                .font(.title3.weight(.semibold))

            Text("Waiting for your partner to join...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .padding(.horizontal, 32)
    }

    // MARK: - Actions

    private func challengePartner() async {
        await coupleGameSessionStore.startWaitingSession(for: gameId)
        overlayState = .waitingForPartner
    }

    private func loadPartnerName() {
        Task {
            if let name = await coupleGameSessionStore.partnerDisplayName() {
                partnerName = name
            }
        }
    }

    /// Signals the partner that this user left, then deletes the session and dismisses.
    private func leaveAndDismiss() {
        Task {
            // Only signal if both players had joined (partner needs to see the alert)
            if session.bothParticipantsJoined {
                await coupleGameSessionStore.leaveGame(for: gameId)
                // Small delay so the partner's listener picks up the change
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            await coupleGameSessionStore.deleteSession(for: gameId)
            dismiss()
        }
    }

    /// Deletes the session and dismisses (used after partner-left or win alerts).
    private func cleanupAndDismiss() {
        Task {
            await coupleGameSessionStore.deleteSession(for: gameId)
            dismiss()
        }
    }

    private func resolveInitialState() {
        let session = coupleGameSessionStore.session(for: gameId)

        // Already in a game phase — skip overlays
        if session.bothParticipantsJoined, session.drawingGamePhase != nil {
            overlayState = .none
            return
        }

        if session.bothParticipantsJoined {
            overlayState = .none
            triggerRoleAssignmentIfNeeded()
            return
        }

        if session.status == .waiting, session.initiatedBy == sessionStore.userID {
            overlayState = .waitingForPartner
            return
        }

        // Partner tapped the card — they're joining
        if coupleGameSessionStore.isPartnerWaiting(for: gameId) {
            let currentSession = coupleGameSessionStore.session(for: gameId)
            let initiatorId = currentSession.initiatedBy
            let joinerId = sessionStore.userID

            Task {
                await coupleGameSessionStore.joinSession(for: gameId)
                // Assign roles immediately using both IDs — local state may
                // not yet reflect the join, so pass participants explicitly.
                if let initiator = initiatorId, let joiner = joinerId {
                    await coupleGameSessionStore.assignDrawingRoles(
                        for: gameId,
                        participantIds: [initiator, joiner]
                    )
                }
            }
            overlayState = .none
            return
        }

        overlayState = .askToChallenge
    }

    private func handleSessionChange() {
        let session = coupleGameSessionStore.session(for: gameId)

        if session.bothParticipantsJoined && overlayState != .none {
            overlayState = .none
            triggerRoleAssignmentIfNeeded()
        }

        // Track that we were in an active game
        if session.drawingGamePhase != nil {
            gameWasActive = true
        }

        // Session was deleted by the other user (e.g. they tapped OK on the win alert first).
        // The listener returns a placeholder with .notStarted and no phase.
        if gameWasActive && session.status == .notStarted && session.drawingGamePhase == nil {
            dismiss()
            return
        }

        // Detect partner leaving during non-drawing phases
        // (DrawingGameView handles its own partner-left alert during drawing/completed)
        if let leftUID = session.partnerLeftGame,
           leftUID != sessionStore.userID,
           !isInDrawingOrCompletedPhase {
            showPartnerLeftAlert = true
        }
    }

    /// Only the initiator writes the role assignment to avoid race conditions.
    private func triggerRoleAssignmentIfNeeded() {
        let session = coupleGameSessionStore.session(for: gameId)
        guard session.drawingGamePhase == nil,
              session.drawerUserId == nil,
              !rolesAssigned else { return }

        guard coupleGameSessionStore.isInitiator(for: gameId) else { return }

        rolesAssigned = true
        Task {
            await coupleGameSessionStore.assignDrawingRoles(for: gameId)
        }
    }
}
