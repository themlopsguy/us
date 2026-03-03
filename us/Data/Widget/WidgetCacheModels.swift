//
//  WidgetCacheModels.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation

struct WidgetCachePayload: Codable {
    var generatedAt: Date
    var coupleId: String
    var widgets: [WidgetCacheItem]
}

struct WidgetCacheItem: Codable, Identifiable {
    var id: String
    var type: String
    var title: String
    var enabled: Bool

    var content: WidgetCacheContent
}

enum WidgetCacheContent: Codable {
    case quiz(prompt: String)
    case goals(items: [GoalItem])
    case media(localFilename: String?, caption: String)

    struct GoalItem: Codable {
        var title: String
        var category: String
        var status: String
        var dueDate: Date?
    }

    enum CodingKeys: String, CodingKey { case kind, quiz, goals, media }
    enum Kind: String, Codable { case quiz, goals, media }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(Kind.self, forKey: .kind)
        switch kind {
        case .quiz:
            let prompt = try c.decode(String.self, forKey: .quiz)
            self = .quiz(prompt: prompt)
        case .goals:
            let items = try c.decode([GoalItem].self, forKey: .goals)
            self = .goals(items: items)
        case .media:
            let media = try c.decode(MediaPayload.self, forKey: .media)
            self = .media(localFilename: media.localFilename, caption: media.caption)
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .quiz(let prompt):
            try c.encode(Kind.quiz, forKey: .kind)
            try c.encode(prompt, forKey: .quiz)
        case .goals(let items):
            try c.encode(Kind.goals, forKey: .kind)
            try c.encode(items, forKey: .goals)
        case .media(let localFilename, let caption):
            try c.encode(Kind.media, forKey: .kind)
            try c.encode(MediaPayload(localFilename: localFilename, caption: caption), forKey: .media)
        }
    }

    private struct MediaPayload: Codable {
        var localFilename: String?
        var caption: String
    }
}

