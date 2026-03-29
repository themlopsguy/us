//
//  EventRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class EventRepository {

    static let shared = EventRepository(
        authProvider: FirebaseAuthProvider(),
        client: FirestoreClient()
    )

    private let authProvider: AuthProviding
    private let client: FirestoreClient

    init(authProvider: AuthProviding, client: FirestoreClient) {
        self.authProvider = authProvider
        self.client = client
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw FirestoreServiceError.notSignedIn
        }
        return uid
    }
    
    private func defaultIcon(for type: Event.EventType) -> Event.EventIcon {
        switch type {
        case .anniversary:
            return .init(kind: .emoji, emoji: "❤️", photoRef: nil)
        case .milestone:
            return .init(kind: .emoji, emoji: "⭐️", photoRef: nil)
        case .moment:
            return .init(kind: .emoji, emoji: "✨", photoRef: nil)
        }
    }
    
    private func getCoverLocation(for type: Event.EventType) -> String {
        switch type {
        case .anniversary:
            return "test"
        case .milestone:
            return Bool.random() ? "left" : "right"
        case .moment:
            return Bool.random() ? "left" : "right"
        }
    }
    
    private func getIconLocation(
        for type: Event.EventType,
        coverLocation: String?,
        coverImageRef: String?
    ) -> String {

        switch type {
        case .anniversary:
            return "test"

        case .milestone:
            let c = coverLocation?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return c == "right" ? "topleft" : "topright"

        case .moment:
            return ["topleft", "topright", "topcenter"].randomElement()!
        }
    }

    // MARK: - Create

    func createEvent(
        coupleId: String,
        coverLocation: String? = nil,
        iconLocation: String? = nil,
        eventDate: Date,
        title: String,
        body: String = "",
        type: Event.EventType = .moment,
        photoRefs: [String]? = nil,
        coverPhotoRef: String? = nil,
        coverImageRef: String? = nil,
        coverImageURL: String? = nil,
        icon: Event.EventIcon? = nil,
        location: Event.EventLocation? = nil
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        let col = FirestorePaths.eventsCollection(coupleId: coupleId, db: client.db)
        let ref = col.document()
        let eventId = ref.documentID

        let resolvedIcon = icon ?? defaultIcon(for: type)
        let resolvedCoverLocation = coverLocation ?? getCoverLocation(for: type)
        let resolvedIconLocation =
            iconLocation ?? getIconLocation(
                for: type,
                coverLocation: resolvedCoverLocation,
                coverImageRef: coverImageRef
            )

        let event = Event(
            id: "",
            coverLocation: resolvedCoverLocation,
            iconLocation: resolvedIconLocation,
            eventDate: eventDate,
            title: title,
            body: body,
            type: type,
            photoRefs: photoRefs,
            coverPhotoRef: coverPhotoRef,
            coverImageRef: coverImageRef,
            coverImageURL: coverImageURL,
            icon: resolvedIcon,
            location: location,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid
        )

        try client.set(ref, event, merge: true)
        return eventId
    }
    
    func setEventIconEmoji(coupleId: String, eventId: String, emoji: String) async throws {
        let icon = Event.EventIcon(kind: .emoji, emoji: emoji, photoRef: nil)
        try await updateEvent(coupleId: coupleId, eventId: eventId, icon: icon)
    }

    func setEventIconPhoto(coupleId: String, eventId: String, photoRef: String) async throws {
        let icon = Event.EventIcon(kind: .photo, emoji: nil, photoRef: photoRef)
        try await updateEvent(coupleId: coupleId, eventId: eventId, icon: icon)
    }


    // MARK: - Update

    func updateEvent(
        coupleId: String,
        eventId: String,
        eventDate: Date? = nil,
        title: String? = nil,
        body: String? = nil,
        type: Event.EventType? = nil,
        photoRefs: [String]? = nil,
        coverPhotoRef: String?? = nil,
        coverImageRef: String?? = nil,
        coverImageURL: String?? = nil,
        icon: Event.EventIcon? = nil,
        location: Event.EventLocation?? = nil
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.eventDoc(coupleId: coupleId, eventId: eventId, db: client.db)

        var patch: [String: Any] = [
            "updatedAt": Date(),
            "updatedBy": uid
        ]

        if let eventDate { patch["eventDate"] = Timestamp(date: eventDate) }
        if let title { patch["title"] = title }
        if let body { patch["body"] = body }
        if let type { patch["type"] = type.rawValue }
        if let coverPhotoRef = coverPhotoRef {
            if let origin = coverPhotoRef {
                patch["coverPhotoRef"] = origin
            } else {
                patch["coverPhotoRef"] = FieldValue.delete()
            }
        }
        if let coverImageRef = coverImageRef {
            if let path = coverImageRef {
                patch["coverImageRef"] = path
            } else {
                patch["coverImageRef"] = FieldValue.delete()
            }
        }
        
        if let coverImageURL = coverImageURL {
            if let url = coverImageURL {
                patch["coverImageURL"] = url
            } else {
                patch["coverImageURL"] = FieldValue.delete()
            }
        }

        if let photoRefs { patch["photoRefs"] = photoRefs }

        if let icon {
            let encoded = try Firestore.Encoder().encode(icon)
            patch["icon"] = encoded
        }

        // location is special:
        // - location == nil (parameter omitted) => do nothing
        // - location == .some(nil) => clear field
        // - location == .some(.some(loc)) => set field
        if let location {
            if let loc = location {
                let encoded = try Firestore.Encoder().encode(loc)
                patch["location"] = encoded
            } else {
                patch["location"] = NSNull()
            }
        }

        try await client.set(ref, patch, merge: true)
    }

    // MARK: - Delete

    func deleteEvent(coupleId: String, eventId: String) async throws {
        let ref = FirestorePaths.eventDoc(coupleId: coupleId, eventId: eventId, db: client.db)
        try await ref.delete()
    }

    // MARK: - Fetch / Listen (for dashboard timeline)

    func fetchEvents(coupleId: String, limit: Int = 200) async throws -> [Event] {
        let query = FirestorePaths.eventsCollection(coupleId: coupleId, db: client.db)
            .order(by: "eventDate", descending: true)
            .limit(to: limit)

        var events = try await client.getMany(query, as: Event.self)
        // Optionally: attach ids later when you need them in UI (recommended approach is @DocumentID)
        return events
    }

    @discardableResult
    func listenEvents(
        coupleId: String,
        limit: Int = 200,
        onChange: @escaping @MainActor (Result<[Event], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.eventsCollection(coupleId: coupleId, db: client.db)
            .order(by: "eventDate", descending: true)
            .limit(to: limit)

        return client.listenMany(query, as: Event.self, onChange: onChange)
    }
}

