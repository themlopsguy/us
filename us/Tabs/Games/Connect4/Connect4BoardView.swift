//
//  Connect4BoardView.swift
//  us
//
//  Created by Grant Rosario on 5/7/26.
//

import SwiftUI

struct Connect4BoardView: View {
    let gameData: Connect4GameData
    let isMyTurn: Bool
    let myCell: Connect4Cell
    @Binding var selectedColumn: Int?

    private let spacing: CGFloat = 18

    // Tracks the index of the cell currently animating a drop
    @State private var droppingIndex: Int? = nil
    // The vertical offset for the dropping piece (starts negative, animates to 0)
    @State private var dropOffset: CGFloat = 0
    // Previous board state to detect new pieces
    @State private var previousBoard: [Int]? = nil

    var body: some View {
        GeometryReader { geo in
            let cellSize = self.cellSize(in: geo.size)

            VStack(spacing: spacing) {
                ForEach(0..<Connect4GameData.rows, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<Connect4GameData.columns, id: \.self) { col in
                            cellView(row: row, col: col, cellSize: cellSize, boardSize: geo.size)
                                .frame(width: cellSize, height: cellSize)
                        }
                    }
                }
            }
            .padding(12)
            .overlay {
                if isMyTurn && !gameData.isGameOver {
                    crosshairOverlay(in: geo.size, cellSize: cellSize)
                }
            }
            .gesture(isMyTurn && !gameData.isGameOver ? dragGesture(in: geo.size, cellSize: cellSize) : nil)
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipped()
        .onAppear {
            previousBoard = gameData.board
            if isMyTurn && !gameData.isGameOver {
                initializeSelectedColumn()
            }
        }
        .onChange(of: isMyTurn) { myTurn in
            if myTurn && !gameData.isGameOver {
                initializeSelectedColumn()
            }
        }
        .onChange(of: gameData.board) { newBoard in
            detectAndAnimateDrop(newBoard: newBoard)
        }
    }

    private var aspectRatio: CGFloat {
        let cols = CGFloat(Connect4GameData.columns)
        let rows = CGFloat(Connect4GameData.rows)
        let totalWidth = cols + (cols - 1) * (spacing / 40) + (24 / 40)
        let totalHeight = rows + (rows - 1) * (spacing / 40) + (24 / 40)
        return totalWidth / totalHeight
    }

    // MARK: - Cell Size

    private func cellSize(in size: CGSize) -> CGFloat {
        let cols = CGFloat(Connect4GameData.columns)
        let rows = CGFloat(Connect4GameData.rows)
        let availableWidth = size.width - 24 - (cols - 1) * spacing
        let availableHeight = size.height - 24 - (rows - 1) * spacing
        let byWidth = availableWidth / cols
        let byHeight = availableHeight / rows
        return min(byWidth, byHeight)
    }

    // MARK: - Cell View

    @ViewBuilder
    private func cellView(row: Int, col: Int, cellSize: CGFloat, boardSize: CGSize) -> some View {
        let cell = gameData.cell(row: row, col: col)
        let index = row * Connect4GameData.columns + col
        let isWinning = gameData.winningCells?.contains(index) == true
        let canTap = isMyTurn && !gameData.isGameOver && gameData.lowestEmptyRow(in: col) != nil
        let isDropping = droppingIndex == index

        Circle()
            .fill(cellFill(for: cell))
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                Circle()
                    .stroke(cellStroke(for: cell, isWinning: isWinning), lineWidth: isWinning ? 3 : 1)
            )
            .opacity(opacityFor(cell: cell, isWinning: isWinning))
            .scaleEffect(isWinning && gameData.isGameOver ? 1.08 : 1.0)
            .offset(y: isDropping ? dropOffset : 0)
            .animation(.easeInOut(duration: 0.4), value: gameData.isGameOver)
            .contentShape(Circle())
            .onTapGesture {
                guard canTap else { return }
                moveCrosshairTo(col: col)
            }
    }

    // MARK: - Drop Animation

    private func detectAndAnimateDrop(newBoard: [Int]?) {
        guard let newBoard, let oldBoard = previousBoard else {
            previousBoard = newBoard
            return
        }

        // Find the cell that changed from empty to filled
        var changedIndex: Int? = nil
        for i in 0..<min(oldBoard.count, newBoard.count) {
            if oldBoard[i] == Connect4Cell.empty.rawValue && newBoard[i] != Connect4Cell.empty.rawValue {
                changedIndex = i
                break
            }
        }

        previousBoard = newBoard

        guard let index = changedIndex else { return }

        let row = index / Connect4GameData.columns

        // Calculate the distance from the top of the board to the target row
        let rowCount = CGFloat(row + 1)
        let estimatedDistance = -(rowCount * 60 + 80)

        droppingIndex = index
        dropOffset = estimatedDistance

        // Start haptic feedback during the drop
        playDropHaptics(row: row)

        withAnimation(.interpolatingSpring(stiffness: 500, damping: 28)) {
            dropOffset = 0
        }

        // Clear the dropping state after animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            droppingIndex = nil
        }
    }

    private func playDropHaptics(row: Int) {
        // Estimate the animation duration based on how far the piece drops
        let totalDuration: Double = 0.35
        // Number of haptic pulses during the drop
        let pulseCount = 8
        let interval = totalDuration / Double(pulseCount)

        for i in 0..<pulseCount {
            let delay = interval * Double(i)
            let progress = Double(i) / Double(pulseCount - 1) // 0.0 to 1.0

            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                let intensity: UIImpactFeedbackGenerator.FeedbackStyle
                switch progress {
                case 0..<0.4:
                    intensity = .light
                case 0.4..<0.7:
                    intensity = .medium
                default:
                    intensity = .heavy
                }
                let generator = UIImpactFeedbackGenerator(style: intensity)
                generator.impactOccurred()
            }
        }

        // Final strong impact when the piece lands
        DispatchQueue.main.asyncAfter(deadline: .now() + totalDuration + 0.02) {
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.impactOccurred(intensity: 1.0)
        }
    }

    // MARK: - Crosshair Overlay

    private func crosshairOverlay(in size: CGSize, cellSize: CGFloat) -> some View {
        let col = selectedColumn ?? 0
        let row = gameData.lowestEmptyRow(in: col) ?? 0
        let center = cellCenter(row: row, col: col, cellSize: cellSize, in: size)

        return ZStack {
            // Vertical dotted line
            Path { path in
                path.move(to: CGPoint(x: center.x, y: 0))
                path.addLine(to: CGPoint(x: center.x, y: size.height))
            }
            .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
            .foregroundStyle(crosshairColor)

            // Horizontal dotted line
            Path { path in
                path.move(to: CGPoint(x: 0, y: center.y))
                path.addLine(to: CGPoint(x: size.width, y: center.y))
            }
            .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
            .foregroundStyle(crosshairColor)

            // Center circle indicator
            Circle()
                .stroke(crosshairColor, lineWidth: 2)
                .frame(width: cellSize * 0.5, height: cellSize * 0.5)
                .position(center)
        }
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.15), value: selectedColumn)
    }

    private var crosshairColor: Color {
        switch myCell {
        case .red: return .red.opacity(0.6)
        case .yellow: return .yellow.opacity(0.8)
        case .empty: return .gray.opacity(0.5)
        }
    }

    // MARK: - Drag Gesture

    private func dragGesture(in size: CGSize, cellSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                let col = columnForX(value.location.x, cellSize: cellSize, in: size)
                guard col != selectedColumn,
                      gameData.lowestEmptyRow(in: col) != nil else { return }
                moveCrosshairTo(col: col)
            }
    }

    // MARK: - Position Calculations

    private func cellCenter(row: Int, col: Int, cellSize: CGFloat, in size: CGSize) -> CGPoint {
        let totalGridWidth = CGFloat(Connect4GameData.columns) * cellSize + CGFloat(Connect4GameData.columns - 1) * spacing
        let totalGridHeight = CGFloat(Connect4GameData.rows) * cellSize + CGFloat(Connect4GameData.rows - 1) * spacing
        let originX = (size.width - totalGridWidth) / 2
        let originY = (size.height - totalGridHeight) / 2

        let x = originX + CGFloat(col) * (cellSize + spacing) + cellSize / 2
        let y = originY + CGFloat(row) * (cellSize + spacing) + cellSize / 2
        return CGPoint(x: x, y: y)
    }

    private func columnForX(_ x: CGFloat, cellSize: CGFloat, in size: CGSize) -> Int {
        let totalGridWidth = CGFloat(Connect4GameData.columns) * cellSize + CGFloat(Connect4GameData.columns - 1) * spacing
        let originX = (size.width - totalGridWidth) / 2
        let relativeX = x - originX
        let col = Int(relativeX / (cellSize + spacing))
        return max(0, min(col, Connect4GameData.columns - 1))
    }

    // MARK: - Helpers

    private func initializeSelectedColumn() {
        guard selectedColumn == nil || gameData.lowestEmptyRow(in: selectedColumn!) == nil else { return }
        for col in 0..<Connect4GameData.columns {
            if gameData.lowestEmptyRow(in: col) != nil {
                selectedColumn = col
                return
            }
        }
    }

    private func moveCrosshairTo(col: Int) {
        guard col != selectedColumn else { return }
        selectedColumn = col
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    // MARK: - Cell Styling

    private func cellFill(for cell: Connect4Cell) -> Color {
        switch cell {
        case .empty:
            return Color(.systemGray5)
        case .red:
            return .red
        case .yellow:
            return .yellow
        }
    }

    private func cellStroke(for cell: Connect4Cell, isWinning: Bool) -> Color {
        if isWinning && gameData.isGameOver {
            return .white
        }
        switch cell {
        case .empty:
            return Color(.systemGray4)
        case .red:
            return .red.opacity(0.7)
        case .yellow:
            return .yellow.opacity(0.7)
        }
    }

    private func opacityFor(cell: Connect4Cell, isWinning: Bool) -> Double {
        guard gameData.isGameOver, cell != .empty else { return 1.0 }
        return isWinning ? 1.0 : 0.4
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Empty Board") {
    Connect4BoardView(
        gameData: Connect4GameData(
            board: Connect4GameData.emptyBoard(),
            redPlayerId: "user1",
            yellowPlayerId: "user2",
            currentTurnUserId: "user1"
        ),
        isMyTurn: true,
        myCell: .red,
        selectedColumn: .constant(0)
    )
    .padding()
}

#Preview("Mid-Game") {
    var board = Connect4GameData.emptyBoard()
    board[7 * 6 + 3] = Connect4Cell.red.rawValue
    board[7 * 6 + 4] = Connect4Cell.yellow.rawValue
    board[7 * 6 + 2] = Connect4Cell.red.rawValue
    board[6 * 6 + 3] = Connect4Cell.yellow.rawValue
    board[6 * 6 + 4] = Connect4Cell.red.rawValue
    board[7 * 6 + 5] = Connect4Cell.yellow.rawValue
    board[6 * 6 + 2] = Connect4Cell.red.rawValue
    board[5 * 6 + 3] = Connect4Cell.yellow.rawValue

    return Connect4BoardView(
        gameData: Connect4GameData(
            board: board,
            redPlayerId: "user1",
            yellowPlayerId: "user2",
            currentTurnUserId: "user1"
        ),
        isMyTurn: true,
        myCell: .red,
        selectedColumn: .constant(2)
    )
    .padding()
}

#Preview("Red Wins") {
    var board = Connect4GameData.emptyBoard()
    board[7 * 6 + 1] = Connect4Cell.red.rawValue
    board[7 * 6 + 2] = Connect4Cell.red.rawValue
    board[7 * 6 + 3] = Connect4Cell.red.rawValue
    board[7 * 6 + 4] = Connect4Cell.red.rawValue
    board[7 * 6 + 0] = Connect4Cell.yellow.rawValue
    board[6 * 6 + 1] = Connect4Cell.yellow.rawValue
    board[6 * 6 + 2] = Connect4Cell.yellow.rawValue

    let winCells = [7 * 6 + 1, 7 * 6 + 2, 7 * 6 + 3, 7 * 6 + 4]

    return Connect4BoardView(
        gameData: Connect4GameData(
            board: board,
            redPlayerId: "user1",
            yellowPlayerId: "user2",
            currentTurnUserId: nil,
            gameResult: "red",
            winningCells: winCells
        ),
        isMyTurn: false,
        myCell: .red,
        selectedColumn: .constant(nil)
    )
    .padding()
}
#endif
