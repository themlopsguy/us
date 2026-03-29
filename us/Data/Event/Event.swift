//
//  Event.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

struct Event: Codable, Identifiable {
    enum EventType: String, Codable {
        case moment
        case anniversary
        case milestone
        
        var coverAspectRatio: CGFloat {
            switch self {
            case .moment:      return 10.0 / 13.0   // 100x130
            case .anniversary: return 29.0 / 15.0   // 290x150
            case .milestone:   return 4.0 / 3.0     // 140x105
            }
        }
    }
    
    // Icon can be an emoji or a photo reference (Storage path)
    struct EventIcon: Codable {
        enum Kind: String, Codable { case emoji, photo }
        var kind: Kind
        /// Used when kind == .emoji
        var emoji: String?
        /// Used when kind == .photo (Storage path)
        var photoRef: String?
    }

    // Optional location stored on the event
    struct EventLocation: Codable {
        enum Source: String, Codable { case manual, photo }

        var name: String?          // e.g., "Central Park"
        var coordinate: GeoPoint?  // GeoPoint(lat,lng)
        var source: Source
        var updatedAt: Date
    }

    // Firestore doc id (store separately in the UI layer if you prefer,
    // but having it here makes list rendering easy)
    var id: String
    var coverLocation: String?
    var iconLocation: String?

    var eventDate: Date
    var title: String
    var body: String

    var type: EventType
    var photoRefs: [String]?
    var coverPhotoRef: String?  // photo id that was the source of the cover
    var coverImageRef: String?
    var coverImageURL: String?
    
    var icon: EventIcon
    var location: EventLocation?

    var createdAt: Date
    var createdBy: String
    var updatedAt: Date
    var updatedBy: String
}

