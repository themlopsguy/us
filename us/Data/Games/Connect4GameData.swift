//
//  Connect4GameData.swift
//  us
//
//  Created by Grant Rosario on 5/7/26.
//

import Foundation

// MARK: - Cell State

enum Connect4Cell: Int, Codable, Hashable {
    case empty = 0
    case red = 1
    case yellow = 2
}

// MARK: - Game Data (sub-document)

struct Connect4GameData: Codable, Hashable {
    var board: [Int]?                 // Flattened 6×7 grid (42 elements), row-major
    var redPlayerId: String?
    var yellowPlayerId: String?
    var currentTurnUserId: String?
    var gameResult: String?           // nil, "red", "yellow", "draw"
    var lastColumnPlayed: Int?
    var winningCells: [Int]?          // Indices into the flattened board array

    init(
        board: [Int]? = nil,
        redPlayerId: String? = nil,
        yellowPlayerId: String? = nil,
        currentTurnUserId: String? = nil,
        gameResult: String? = nil,
        lastColumnPlayed: Int? = nil,
        winningCells: [Int]? = nil
    ) {
        self.board = board
        self.redPlayerId = redPlayerId
        self.yellowPlayerId = yellowPlayerId
        self.currentTurnUserId = currentTurnUserId
        self.gameResult = gameResult
        self.lastColumnPlayed = lastColumnPlayed
        self.winningCells = winningCells
    }

    // MARK: - Board Helpers

    static let rows = 8
    static let columns = 6
    static let totalCells = rows * columns

    static func emptyBoard() -> [Int] {
        Array(repeating: Connect4Cell.empty.rawValue, count: totalCells)
    }

    func cell(row: Int, col: Int) -> Connect4Cell {
        guard let board, row >= 0, row < Self.rows, col >= 0, col < Self.columns else {
            return .empty
        }
        let index = row * Self.columns + col
        return Connect4Cell(rawValue: board[index]) ?? .empty
    }

    /// Returns the lowest empty row in the given column, or nil if the column is full.
    func lowestEmptyRow(in col: Int) -> Int? {
        guard let board, col >= 0, col < Self.columns else { return nil }
        for row in stride(from: Self.rows - 1, through: 0, by: -1) {
            let index = row * Self.columns + col
            if board[index] == Connect4Cell.empty.rawValue {
                return row
            }
        }
        return nil
    }

    /// Places a piece in the given column and returns the updated board + the row it landed in.
    func placePiece(col: Int, cellValue: Connect4Cell) -> (board: [Int], row: Int)? {
        guard var board = self.board,
              let row = lowestEmptyRow(in: col) else { return nil }
        let index = row * Self.columns + col
        board[index] = cellValue.rawValue
        return (board, row)
    }

    /// Checks for a win starting from the last placed piece.
    static func checkWin(board: [Int], row: Int, col: Int) -> [Int]? {
        let value = board[row * columns + col]
        guard value != Connect4Cell.empty.rawValue else { return nil }

        let directions: [(dr: Int, dc: Int)] = [
            (0, 1),   // horizontal
            (1, 0),   // vertical
            (1, 1),   // diagonal down-right
            (1, -1)   // diagonal down-left
        ]

        for (dr, dc) in directions {
            var cells = [row * columns + col]

            // Check forward
            for step in 1...3 {
                let r = row + dr * step
                let c = col + dc * step
                guard r >= 0, r < rows, c >= 0, c < columns,
                      board[r * columns + c] == value else { break }
                cells.append(r * columns + c)
            }

            // Check backward
            for step in 1...3 {
                let r = row - dr * step
                let c = col - dc * step
                guard r >= 0, r < rows, c >= 0, c < columns,
                      board[r * columns + c] == value else { break }
                cells.append(r * columns + c)
            }

            if cells.count >= 4 {
                return cells
            }
        }

        return nil
    }

    /// Checks if the board is completely full (draw).
    static func isBoardFull(_ board: [Int]) -> Bool {
        !board.contains(Connect4Cell.empty.rawValue)
    }

    /// Returns the cell type for the given player ID.
    func cellType(for userId: String?) -> Connect4Cell {
        guard let userId else { return .empty }
        if userId == redPlayerId { return .red }
        if userId == yellowPlayerId { return .yellow }
        return .empty
    }

    var isGameOver: Bool {
        gameResult != nil
    }
}
