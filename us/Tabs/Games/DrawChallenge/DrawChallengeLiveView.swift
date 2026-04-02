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
    @State private var hasNotifiedPartner = false

    private let gameId = "drawing_challenge"

    enum OverlayState {
        case askToChallenge
        case waitingForPartner
        case none
    }

    var body: some View {
        ZStack {
            // MARK: - Game Content (visible once both players join)
            gameContent

            // MARK: - Overlay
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
        .animation(.easeInOut(duration: 0.3), value: overlayState)
        .onAppear {
            resolveInitialState()
        }
        .onChange(of: coupleGameSessionStore.sessionsByGameId) { _ in
            checkIfPartnerJoined()
        }
    }

    // MARK: - Game Content

    private var gameContent: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "pencil.and.scribble")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.primary)

            Text("Drawing Challenge")
                .font(.title2.weight(.semibold))

            Text("Game is starting...")
                .font(.subheadline)
                .foregroundStyle(.secondary)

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
        hasNotifiedPartner = true
        overlayState = .waitingForPartner
    }

    /// If the user is already the initiator with a waiting session, go straight to the waiting overlay.
    /// If both participants are in, skip the overlay entirely.
    private func resolveInitialState() {
        let session = coupleGameSessionStore.session(for: gameId)

        if session.bothParticipantsJoined {
            overlayState = .none
            return
        }

        if session.status == .waiting, session.initiatedBy == sessionStore.userID {
            overlayState = .waitingForPartner
            return
        }

        // The partner tapped the card from GamesTabView — they're joining, not initiating.
        if coupleGameSessionStore.isPartnerWaiting(for: gameId) {
            Task {
                await coupleGameSessionStore.joinSession(for: gameId)
            }
            overlayState = .none
            return
        }

        overlayState = .askToChallenge
    }

    private func checkIfPartnerJoined() {
        let session = coupleGameSessionStore.session(for: gameId)
        if session.bothParticipantsJoined {
            overlayState = .none
        }
    }
}
