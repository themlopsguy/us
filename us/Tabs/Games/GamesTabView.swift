//
//  GamesTabView.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import SwiftUI

struct GamesTabView: View {
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var coupleGameSessionStore: CoupleGameSessionStore
    @EnvironmentObject private var sessionStore: SessionStore

    var body: some View {
        Group {
            if !coupleStore.hasCoupleContainer {
                noCoupleState
            } else {
                gamesContent
            }
        }
        .navigationTitle("Games")
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { coupleGameSessionStore.errorMessage != nil },
                set: { if !$0 { } }
            )
        ) {
            Button("OK") { }
        } message: {
            Text(coupleGameSessionStore.errorMessage ?? "Unknown error")
        }
    }

    private var gamesContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if !coupleGameSessionStore.activeSessions.isEmpty {
                    section("Continue Playing") {
                        VStack(spacing: 12) {
                            ForEach(coupleGameSessionStore.activeSessions, id: \.gameId) { session in
                                if let game = GamesCatalog.active.first(where: { $0.id == session.gameId }) {
                                    NavigationLink {
                                        destinationView(for: game)
                                    } label: {
                                        GameCardView(
                                            game: game,
                                            session: session
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }

                if !GamesCatalog.live.isEmpty {
                    section("Live Games") {
                        VStack(spacing: 12) {
                            ForEach(GamesCatalog.live, id: \.id) { game in
                                let isPartnerWaiting = coupleGameSessionStore.isPartnerWaiting(for: game.id)

                                NavigationLink {
                                    destinationView(for: game)
                                } label: {
                                    GameCardView(
                                        game: game,
                                        session: coupleGameSessionStore.session(for: game.id),
                                        isPartnerWaiting: isPartnerWaiting
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                if !GamesCatalog.turnBased.isEmpty {
                    section("Turn-Based Games") {
                        VStack(spacing: 12) {
                            ForEach(GamesCatalog.turnBased, id: \.id) { game in
                                NavigationLink {
                                    destinationView(for: game)
                                } label: {
                                    GameCardView(
                                        game: game,
                                        session: coupleGameSessionStore.session(for: game.id)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }

    private var noCoupleState: some View {
        ContentUnavailableView(
            "Start playing together",
            systemImage: "person.2.fill",
            description: Text("Create or join a couple to unlock games you can play with your partner.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))

            content()
        }
    }
    
    @ViewBuilder
    private func destinationView(for game: Game) -> some View {
        switch game.id {
        case "quiz":
            QuizGameView()

        case "drawing_challenge":
            DrawChallengeLiveView()

        default:
            ContentUnavailableView(
                game.title,
                systemImage: game.systemImageName,
                description: Text("This game has not been wired up yet.")
            )
            .navigationTitle(game.title)
        }
    }
}

private struct GameCardView: View {
    let game: Game
    let session: CoupleGameSession
    var isPartnerWaiting: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: game.systemImageName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(isPartnerWaiting ? Theme.Colors.primary : .primary)
                    .frame(width: 42, height: 42)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(game.title)
                        .font(.headline)

                    Text(game.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(modeLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack {
                if isPartnerWaiting {
                    Text("Your partner wants to play!")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.Colors.primary)
                } else {
                    Text(statusText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(actionText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isPartnerWaiting ? Theme.Colors.primary : .primary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    isPartnerWaiting ? Theme.Colors.primary : Color.clear,
                    lineWidth: isPartnerWaiting ? 2 : 1
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: isPartnerWaiting ? 0 : 1)
        )
    }

    private var modeLabel: String {
        switch game.mode {
        case .live:
            return "Live"
        case .turnBased:
            return "Turn-Based"
        }
    }

    private var statusText: String {
        switch session.status {
        case .notStarted:
            return "Not started"
        case .waiting:
            return "Waiting"
        case .active:
            return "In progress"
        case .paused:
            return "Paused"
        case .completed:
            return "Completed"
        }
    }

    private var actionText: String {
        if isPartnerWaiting { return "Join" }
        return session.isActive ? "Continue" : "Open"
    }
}

//#Preview {
//    GamesTabView()
//}
