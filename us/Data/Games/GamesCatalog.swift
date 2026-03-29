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
            id: "quiz",
            title: "Quiz",
            subtitle: "Answer thoughtful questions together.",
            mode: .turnBased,
            isActive: true,
            sortOrder: 0,
            systemImageName: "questionmark.circle"
        ),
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
            isActive: false,
            sortOrder: 2,
            systemImageName: "pencil.and.scribble"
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
