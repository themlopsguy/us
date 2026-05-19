//
//  Connect4GameView.swift
//  us
//
//  Created by Grant Rosario on 5/7/26.
//

import SwiftUI

struct Connect4GameView: View {
    @EnvironmentObject private var sessionStore: SessionStore
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var coupleGameSessionStore: CoupleGameSessionStore
    @Environment(\.dismiss) private var dismiss

    @State private var partnerName: String = "Your partner"
    @State private var showWinAlert = false
    @State private var showLoseAlert = false
    @State private var showDrawAlert = false
    @State private var showQuitConfirmation = false
    @State private var hasStartedGame = false
    @State private var selectedColumn: Int? = nil

    private let gameId = "connect_4"

    private var session: CoupleGameSession {
        coupleGameSessionStore.session(for: gameId)
    }

    private var gameData: Connect4GameData {
        coupleGameSessionStore.connect4Data(for: gameId)
    }

    private var isMyTurn: Bool {
        coupleGameSessionStore.isMyTurnConnect4(for: gameId)
    }

    private var myCell: Connect4Cell {
        gameData.cellType(for: sessionStore.userID)
    }

    private var hasAnyPieces: Bool {
        guard let board = gameData.board else { return false }
        return board.contains(where: { $0 != Connect4Cell.empty.rawValue })
    }

    private var isGameActive: Bool {
        gameData.board != nil && !gameData.isGameOver
    }

    var body: some View {
        mainContent
            .navigationTitle("Connect 4")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        if hasAnyPieces {
                            dismiss()
                        } else {
                            showQuitConfirmation = true
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                }
            }
            .navigationBarBackButtonHidden(true)
            .onAppear {
                loadPartnerName()
                startGameIfNeeded()
            }
            .onChange(of: coupleGameSessionStore.connect4DataByGameId) { _ in
                handleGameDataChange()
            }
            .modifier(Connect4AlertsModifier(
                partnerName: partnerName,
                showWinAlert: $showWinAlert,
                showLoseAlert: $showLoseAlert,
                showDrawAlert: $showDrawAlert,
                showQuitConfirmation: $showQuitConfirmation,
                onQuit: { quitAndDismiss() }
            ))
    }

    // MARK: - Main Content

    private var mainContent: some View {
        VStack(spacing: 16) {
            turnIndicator
                .padding(.top, 8)

            colorIndicator

            if gameData.isGameOver {
                playAgainButton
            } else {
                actionButtons
            }

            Spacer(minLength: 0)

            Connect4BoardView(
                gameData: gameData,
                isMyTurn: isMyTurn,
                myCell: myCell,
                selectedColumn: $selectedColumn
            )
            .padding(.horizontal)
        }
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameData.board == nil {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Setting up game...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else if gameData.isGameOver {
                Text(gameOverText)
                    .font(.headline)
                    .foregroundStyle(Theme.Colors.primary)
            } else if isMyTurn {
                Text("Your turn!")
                    .font(.headline)
                    .foregroundStyle(Theme.Colors.primary)
            } else {
                Text("Waiting for \(partnerName)...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Color Indicator

    private var colorIndicator: some View {
        HStack(spacing: 20) {
            colorLabel(
                color: .red,
                label: gameData.redPlayerId == sessionStore.userID ? "You" : partnerName,
                isActive: gameData.currentTurnUserId == gameData.redPlayerId && !gameData.isGameOver
            )

            Text("vs")
                .font(.caption.weight(.medium))
                .foregroundStyle(.tertiary)

            colorLabel(
                color: .yellow,
                label: gameData.yellowPlayerId == sessionStore.userID ? "You" : partnerName,
                isActive: gameData.currentTurnUserId == gameData.yellowPlayerId && !gameData.isGameOver
            )
        }
    }

    private func colorLabel(color: Color, label: String, isActive: Bool) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 20, height: 20)
                .overlay(Circle().stroke(color.opacity(0.7), lineWidth: 1))

            Text(label)
                .font(.subheadline.weight(isActive ? .semibold : .regular))
                .foregroundStyle(isActive ? .primary : .secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isActive ? Theme.Colors.primary.opacity(0.1) : Color.clear)
        )
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 12) {
            if hasAnyPieces {
                quitGameButton
            }

            if isMyTurn {
                dropHereButton
            }
        }
    }

    private var quitGameButton: some View {
        Button {
            showQuitConfirmation = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "xmark.circle.fill")
                Text("Quit Game")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.red)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.red.opacity(0.1))
            )
        }
        .buttonStyle(.plain)
    }

    private var playAgainButton: some View {
        Button {
            Task {
                await coupleGameSessionStore.resetConnect4Game(for: gameId)
            }
        } label: {
            Text("Play Again")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
        }
        .buttonStyle(.plain)
    }

    private var dropHereButton: some View {
        Button {
            guard let col = selectedColumn else { return }
            Task {
                await coupleGameSessionStore.placeConnect4Piece(for: gameId, column: col)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.circle.fill")
                Text("Drop Here")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Theme.Colors.primary)
            )
        }
        .buttonStyle(.plain)
        .disabled(selectedColumn == nil)
    }

    private var gameOverText: String {
        guard let result = gameData.gameResult else { return "" }
        switch result {
        case "draw":
            return "It's a draw!"
        case "red":
            return gameData.redPlayerId == sessionStore.userID ? "You win!" : "\(partnerName) wins!"
        case "yellow":
            return gameData.yellowPlayerId == sessionStore.userID ? "You win!" : "\(partnerName) wins!"
        default:
            return ""
        }
    }

    // MARK: - Actions

    private func loadPartnerName() {
        Task {
            if let name = await coupleGameSessionStore.partnerDisplayName() {
                partnerName = name
            }
        }
    }

    private func quitAndDismiss() {
        Task {
            await coupleGameSessionStore.deleteSession(for: gameId)
            dismiss()
        }
    }

    private func startGameIfNeeded() {
        guard !hasStartedGame else { return }

        // If there's already a game in progress or completed, don't start a new one
        if gameData.board != nil { return }

        hasStartedGame = true
        Task {
            await coupleGameSessionStore.startConnect4Game(for: gameId)
        }
    }

    private func handleGameDataChange() {
        let data = coupleGameSessionStore.connect4Data(for: gameId)

        // Reset crosshair when board changes (after a drop or reset)
        selectedColumn = nil

        guard let result = data.gameResult else { return }

        switch result {
        case "draw":
            showDrawAlert = true
        case "red":
            if data.redPlayerId == sessionStore.userID {
                showWinAlert = true
            } else {
                showLoseAlert = true
            }
        case "yellow":
            if data.yellowPlayerId == sessionStore.userID {
                showWinAlert = true
            } else {
                showLoseAlert = true
            }
        default:
            break
        }
    }
}

// MARK: - Alerts Modifier

private struct Connect4AlertsModifier: ViewModifier {
    let partnerName: String
    @Binding var showWinAlert: Bool
    @Binding var showLoseAlert: Bool
    @Binding var showDrawAlert: Bool
    @Binding var showQuitConfirmation: Bool
    let onQuit: () -> Void

    func body(content: Content) -> some View {
        content
            .customAlert(
                title: "You win!",
                message: "You connected four in a row!",
                buttonTitle: "OK",
                isPresented: $showWinAlert,
                action: { },
                primaryActionType: "regular"
            )
            .customAlert(
                title: "\(partnerName) wins!",
                message: "\(partnerName) connected four in a row.",
                buttonTitle: "OK",
                isPresented: $showLoseAlert,
                action: { },
                primaryActionType: "regular"
            )
            .customAlert(
                title: "It's a draw!",
                message: "The board is full with no winner.",
                buttonTitle: "OK",
                isPresented: $showDrawAlert,
                action: { },
                primaryActionType: "regular"
            )
            .customTwoButtonAlert(
                title: "Quit game?",
                message: "All progress will be deleted. This cannot be undone.",
                primaryButtonTitle: "Quit",
                primaryAction: { onQuit() },
                primaryActionType: "destructive",
                secondaryButtonTitle: "Cancel",
                secondaryAction: { },
                secondaryActionType: "secondary",
                isPresented: $showQuitConfirmation
            )
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Your Turn") {
    let session = SessionStore.preview(userID: "user1")
    let couple = CoupleStore.previewWithCouple()
    let gameSessions = CoupleGameSessionStore(sessionStore: session, coupleStore: couple)

    return NavigationStack {
        Connect4GameView()
            .environmentObject(session)
            .environmentObject(couple)
            .environmentObject(gameSessions)
    }
}
#endif
