//
//  DeepTalksAnswer.swift
//  us
//
//  Created by Grant Rosario on 4/17/26.
//

import Foundation

/// Payload stored for a single `deepTalks` question answer. Persisted as a
/// JSON-encoded string inside the existing `answers: [String: String]` map
/// so we don't have to reshape the wire format used by other categories.
///
/// Exactly which fields are populated depends on what the user did:
///   - Picked a preset choice:        `choice` set, `text` nil, `photoPath` nil
///   - Wrote free text only:          `text` set, `choice` nil
///   - Wrote free text + photo:       `text` + `photoPath` set
///   - Picked photo only (no text):   `photoPath` set, `text` nil
struct DeepTalksAnswer: Codable, Equatable {
    var choice: String?
    var text: String?
    var photoPath: String?

    var isEmpty: Bool {
        let noChoice = (choice ?? "").isEmpty
        let noText = (text ?? "").isEmpty
        let noPhoto = (photoPath ?? "").isEmpty
        return noChoice && noText && noPhoto
    }

    /// Encodes to a compact JSON string for storage in Firestore.
    static func encode(_ value: DeepTalksAnswer) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value),
              let str = String(data: data, encoding: .utf8) else {
            return ""
        }
        return str
    }

    /// Tolerant decode — returns nil if the string isn't a DeepTalksAnswer
    /// payload (so legacy/plain-string answers don't trip parsing).
    static func decode(_ string: String) -> DeepTalksAnswer? {
        guard let data = string.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(DeepTalksAnswer.self, from: data)
    }
}
