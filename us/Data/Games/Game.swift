//
//  Game.swift
//  us
//
//  Created by Grant Rosario on 3/19/26.
//

import Foundation

enum GameMode: String, Codable, CaseIterable, Hashable {
    case live
    case turnBased
}

struct Game: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let mode: GameMode
    let isActive: Bool
    let sortOrder: Int
    let systemImageName: String
}
