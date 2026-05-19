//
//  GamesCatalog.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import Foundation

enum GamesCatalog {
    static let all: [Game] = [
        Game(
            id: "this_or_that",
            title: "This or That",
            subtitle: "Pick between two options and compare answers.",
            mode: .live,
            isActive: false,
            sortOrder: 1,
            systemImageName: "square.grid.2x2"
        ),
        Game(
            id: "drawing_challenge",
            title: "Drawing Challenge",
            subtitle: "Draw something and let your partner guess.",
            mode: .live,
            isActive: true,
            sortOrder: 2,
            systemImageName: "pencil.and.scribble"
        ),
        Game(
            id: "connect_4",
            title: "Connect 4",
            subtitle: "Drop pieces and connect four in a row to win.",
            mode: .turnBased,
            isActive: true,
            sortOrder: 3,
            systemImageName: "circle.grid.3x3.fill"
        )
    ]

    static var active: [Game] {
        all
            .filter(\.isActive)
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    static var live: [Game] {
        active.filter { $0.mode == .live }
    }

    static var turnBased: [Game] {
        active.filter { $0.mode == .turnBased }
    }
}
