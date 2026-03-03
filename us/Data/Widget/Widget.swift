//
//  Widget.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct Widget: Codable, Identifiable {
    enum WidgetType: String, Codable {
        case quiz
        case photo
        case drawing
        case goals
    }

    var id: String?

    var type: WidgetType
    var title: String
    var enabled: Bool

    var createdAt: Date
    var createdBy: String
    var updatedAt: Date
    var updatedBy: String

    /// Stored in Firestore as a map. We decode it into a typed config in code.
    var config: WidgetConfig
}

enum WidgetConfig: Codable {
    case quiz(QuizWidgetConfig)
    case photo(PhotoWidgetConfig)
    case drawing(DrawingWidgetConfig)
    case goals(GoalsWidgetConfig)

    // MARK: - Codable

    enum CodingKeys: String, CodingKey { case type, data }

    enum ConfigType: String, Codable { case quiz, photo, drawing, goals }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(ConfigType.self, forKey: .type)
        switch type {
        case .quiz:
            self = .quiz(try container.decode(QuizWidgetConfig.self, forKey: .data))
        case .photo:
            self = .photo(try container.decode(PhotoWidgetConfig.self, forKey: .data))
        case .drawing:
            self = .drawing(try container.decode(DrawingWidgetConfig.self, forKey: .data))
        case .goals:
            self = .goals(try container.decode(GoalsWidgetConfig.self, forKey: .data))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .quiz(let cfg):
            try container.encode(ConfigType.quiz, forKey: .type)
            try container.encode(cfg, forKey: .data)
        case .photo(let cfg):
            try container.encode(ConfigType.photo, forKey: .type)
            try container.encode(cfg, forKey: .data)
        case .drawing(let cfg):
            try container.encode(ConfigType.drawing, forKey: .type)
            try container.encode(cfg, forKey: .data)
        case .goals(let cfg):
            try container.encode(ConfigType.goals, forKey: .type)
            try container.encode(cfg, forKey: .data)
        }
    }
}

// MARK: - Config payloads

struct QuizWidgetConfig: Codable {
    enum Mode: String, Codable { case current, fixed }
    var mode: Mode
    var questionId: String?
}

struct PhotoWidgetConfig: Codable {
    enum Mode: String, Codable { case latest, featured }
    var mode: Mode
    var photoRef: String?
}

struct DrawingWidgetConfig: Codable {
    enum Mode: String, Codable { case latest, featured }
    var mode: Mode
    var drawingRef: String?
}

struct GoalsWidgetConfig: Codable {
    enum Filter: String, Codable { case open, done, all }
    var filter: Filter
    var category: String?
    var limit: Int
}

