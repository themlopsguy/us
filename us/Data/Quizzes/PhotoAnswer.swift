//
//  PhotoAnswer.swift
//  us
//
//  Created by Grant Rosario on 4/21/26.
//

import Foundation

/// Payload stored for a single `photoAnswer` question. Persisted as a
/// JSON-encoded string inside the existing `answers: [String: String]` map
/// so we don't have to reshape the wire format used by other categories.
///
/// Photo-only category — the only field is `photoPath`, the Firebase Storage
/// path to the uploaded image.
struct PhotoAnswer: Codable, Equatable {
    var photoPath: String?

    var isEmpty: Bool {
        (photoPath ?? "").isEmpty
    }

    /// Encodes to a compact JSON string for storage in Firestore.
    static func encode(_ value: PhotoAnswer) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(value),
              let str = String(data: data, encoding: .utf8) else {
            return ""
        }
        return str
    }

    /// Tolerant decode — returns nil if the string isn't a PhotoAnswer
    /// payload.
    static func decode(_ string: String) -> PhotoAnswer? {
        guard let data = string.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(PhotoAnswer.self, from: data)
    }
}
