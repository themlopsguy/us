//
//  EventStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class EventStore: ObservableObject {

    @Published private(set) var events: [Event] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil
    
    func event(withId id: String) -> Event? {
        events.first { $0.id == id }
    }

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let storage: StorageClient
    private let repo: EventRepository
    private let photoRepo: PhotoRepository
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: EventRepository = .shared,
        storage: StorageClient = .shared,
        photoRepo: PhotoRepository = .shared,
        shouldBind: Bool = true
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.storage = storage
        self.repo = repo
        self.photoRepo = photoRepo

        if shouldBind {
            bind()
        }
    }

    deinit { stop() }

    private func bind() {
        // Clear on sign-out
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil { self.reset() }
            }
            .store(in: &cancellables)

        // Follow coupleId changes
        coupleStore.$couple
            .map { _ in self.coupleStore.coupleId }
            .removeDuplicates()
            .sink { [weak self] coupleId in
                guard let self else { return }
                self.handleCoupleChange(coupleId)
            }
            .store(in: &cancellables)
    }

    private func handleCoupleChange(_ coupleId: String?) {
        let normalized = coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let cid = normalized, !cid.isEmpty else {
            reset()
            return
        }
        if lastCoupleId == cid, listener != nil { return }

        isLoading = true
        errorMessage = nil
        startListening(coupleId: cid)
    }

    private func startListening(coupleId: String) {
        stop()
        lastCoupleId = coupleId

        let query = FirestorePaths
            .eventsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "eventDate", descending: true)
            .limit(to: 500)

        listener = query.addSnapshotListener { [weak self] snap, err in
            if let docs = snap?.documents {
                for d in docs {
                    let data = d.data()
                    if let title = data["title"] {
                        //print("RAW title type:", type(of: title), "value:", title)
                    } else {
                        print("title missing in doc:", d.documentID)
                    }
                }
            }
            Task { @MainActor in
                guard let self else { return }
                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }
                guard let snap else {
                    self.events = []
                    self.isLoading = false
                    return
                }
                do {
                    self.events = try snap.documents.map { doc in
                        var e = try doc.data(as: Event.self)
                        e.id = doc.documentID
                        return e
                    }
                    self.isLoading = false
                } catch {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private nonisolated func stop() {
        listener?.remove()
        listener = nil
    }

    private func reset() {
        stop()
        events = []
        lastCoupleId = nil
        isLoading = false
        errorMessage = nil
    }

    // MARK: - Actions (UI calls these)
    @discardableResult
    func create(
        title: String,
        body: String,
        eventDate: Date,
        type: Event.EventType,
        photoRefs: [String]? = nil,
        coverPhotoRef: String? = nil,
        coverImageRef: String? = nil,
        coverImageData: Data? = nil,
        icon: Event.EventIcon? = nil,
        location: Event.EventLocation? = nil
    ) async -> String? {
        guard let coupleId = coupleStore.coupleId else { return nil }
        do {
            // 1) Create event to obtain eventId (needed for stable cover path)
            let eventId = try await repo.createEvent(
                coupleId: coupleId,
                eventDate: eventDate,
                title: title,
                body: body,
                type: type,
                photoRefs: photoRefs,
                coverPhotoRef: coverPhotoRef,
                coverImageRef: nil,
                icon: icon,
                location: location
            )
            
            // 2) Upload cover (overwriteable) if we have bytes
            if let coverImageData {
                let path = Self.coverImageStoragePath(coupleId: coupleId, eventId: eventId)
                try await storage.upload(
                    data: coverImageData,
                    toPath: path,
                    contentType: "image/heic"
                )

                // 3) Update doc with coverImageRef and coverImageUrl
                let downloadURL = try await storage.downloadURL(forPath: path)

                try await repo.updateEvent(
                    coupleId: coupleId,
                    eventId: eventId,
                    coverImageRef: .some(path),
                    coverImageURL: .some(downloadURL.absoluteString) // ✅ NEW
                )
            } else if let coverImageRef {
                let downloadURL = try await storage.downloadURL(forPath: coverImageRef)
                try await repo.updateEvent(
                    coupleId: coupleId,
                    eventId: eventId,
                    coverImageRef: .some(coverImageRef),
                    coverImageURL: .some(downloadURL.absoluteString)
                )
            }
            
            return eventId
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
    
    private static func coverImageStoragePath(coupleId: String, eventId: String) -> String {
        "couples/\(coupleId)/events/\(eventId)/cover.heic"
    }
    
    private static func eventFolderStoragePath(coupleId: String, eventId: String) -> String {
        "couples/\(coupleId)/events/\(eventId)"
    }
    
    func updateCoverImage(eventId: String, coverImageData: Data) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            let path = Self.coverImageStoragePath(coupleId: coupleId, eventId: eventId)
            try await storage.upload(data: coverImageData, toPath: path, contentType: "image/heic")
            let url = try await storage.downloadURL(forPath: path)

            try await repo.updateEvent(
                coupleId: coupleId,
                eventId: eventId,
                coverImageRef: .some(path),
                coverImageURL: .some(url.absoluteString)
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func update(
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
    ) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do {
            try await repo.updateEvent(
                coupleId: coupleId,
                eventId: eventId,
                eventDate: eventDate,
                title: title,
                body: body,
                type: type,
                photoRefs: photoRefs,
                coverPhotoRef: coverPhotoRef,
                coverImageRef: coverImageRef,
                coverImageURL: coverImageURL,
                icon: icon,
                location: location
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }


    func delete(eventId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }

        do {
            // 0) Fetch event to get photoRefs (and optionally icon photo)
            let eventRef = FirestorePaths.eventDoc(coupleId: coupleId, eventId: eventId, db: firestore.db)
            let event = try await firestore.get(eventRef, as: Event.self)

            var photoIds = event.photoRefs ?? []

            // If your icon can reference a photo doc id, include it too
            if event.icon.kind == .photo, let iconPhotoId = event.icon.photoRef {
                photoIds.append(iconPhotoId)
            }

            // 1) Delete photo docs (+ their Storage objects) in parallel, bounded
            if !photoIds.isEmpty {
                let limit = 4

                try await withThrowingTaskGroup(of: Void.self) { group in
                    var nextIndex = 0

                    func submit(_ i: Int) {
                        let photoId = photoIds[i]
                        group.addTask { [photoRepo] in
                            try await photoRepo.deletePhoto(coupleId: coupleId, photoId: photoId)
                        }
                    }

                    // Seed
                    for _ in 0..<min(limit, photoIds.count) {
                        submit(nextIndex)
                        nextIndex += 1
                    }

                    // Refill
                    while try await group.next() != nil {
                        if nextIndex < photoIds.count {
                            submit(nextIndex)
                            nextIndex += 1
                        }
                    }
                }
            }

            // 2) Delete ALL Storage assets under the event folder (cover + anything leftover)
            let folderPath = Self.eventFolderStoragePath(coupleId: coupleId, eventId: eventId)
            try await storage.deleteFolder(atPath: folderPath)

            // 3) Delete the Firestore event doc
            try await repo.deleteEvent(coupleId: coupleId, eventId: eventId)

        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    static func previewEmpty(
        sessionStore: SessionStore,
        coupleStore: CoupleStore
    ) -> EventStore {
        let store = EventStore(
            sessionStore: sessionStore,
            coupleStore: coupleStore,
            shouldBind: false
        )
        store.isLoading = false
        store.errorMessage = nil
        store.events = []
        return store
    }

    static func previewWithEvents(
        sessionStore: SessionStore,
        coupleStore: CoupleStore
    ) -> EventStore {
        let store = EventStore(
            sessionStore: sessionStore,
            coupleStore: coupleStore,
            shouldBind: false
        )
        store.isLoading = false
        store.errorMessage = nil

        func defaultIcon(for type: Event.EventType) -> Event.EventIcon {
            switch type {
            case .anniversary: return .init(kind: .emoji, emoji: "❤️", photoRef: nil)
            case .milestone:   return .init(kind: .emoji, emoji: "⭐️", photoRef: nil)
            case .moment:      return .init(kind: .emoji, emoji: "✨", photoRef: nil)
            }
        }

        store.events = [
            Event(
                id: "e1",
                coverLocation: nil,
                iconLocation: nil,
                eventDate: Calendar.current.date(byAdding: .year, value: -2, to: .now) ?? .now,
                title: "First Date",
                body: "Coffee turned into dinner and a long walk.",
                type: .moment,
                photoRefs: nil,
                coverImageRef: nil,
                icon: defaultIcon(for: .moment),
                location: nil,
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
            Event(
                id: "e2",
                coverLocation: nil,
                iconLocation: "topright",
                eventDate: Calendar.current.date(byAdding: .month, value: -14, to: .now) ?? .now,
                title: "Moved In Together",
                body: "Boxes everywhere. Pizza for dinner.",
                type: .milestone,
                photoRefs: nil,
                coverImageRef: nil,
                icon: defaultIcon(for: .milestone),
                location: nil,
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
            Event(
                id: "e3",
                coverLocation: nil,
                iconLocation: nil,
                eventDate: Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now,
                title: "Anniversary",
                body: "",
                type: .anniversary,
                photoRefs: nil,
                coverImageRef: nil,
                icon: defaultIcon(for: .anniversary),
                location: Event.EventLocation(
                    name: "Central Park",
                    coordinate: GeoPoint(latitude: 40.7812, longitude: -73.9665),
                    source: .manual,
                    updatedAt: .now
                ),
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            ),
            Event(
                id: "e4",
                coverLocation: nil,
                iconLocation: nil,
                eventDate: Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now,
                title: "Climbed Pikes Peak!",
                body: "",
                type: .milestone,
                photoRefs: nil,
                coverImageRef: nil,
                icon: defaultIcon(for: .anniversary),
                location: Event.EventLocation(
                    name: "Kilamnjaro",
                    coordinate: GeoPoint(latitude: 40.7812, longitude: -73.9665),
                    source: .manual,
                    updatedAt: .now
                ),
                createdAt: .now,
                createdBy: "preview-user",
                updatedAt: .now,
                updatedBy: "preview-user"
            )
        ]

        return store
    }
    
    @MainActor
    func syncCoverFile(eventId: String, coverPhotoRef: String?, eventType: Event.EventType) async {
        guard let coupleId = coupleStore.coupleId else { return }

        do {
            // If no cover photo, clear cover refs + delete cover file.
            guard let coverPhotoRef, !coverPhotoRef.isEmpty else {
                let coverPath = Self.coverImageStoragePath(coupleId: coupleId, eventId: eventId)
                try? await storage.delete(atPath: coverPath)

                try await repo.updateEvent(
                    coupleId: coupleId,
                    eventId: eventId,
                    coverImageRef: .some(nil),
                    coverImageURL: .some(nil)
                )
                return
            }

            // 1) Get original photo URL (storage -> download URL)
            let originalURL = try await photoRepo.downloadURL(coupleId: coupleId, photoId: coverPhotoRef)

            // 2) Download bytes
            let (data, _) = try await URLSession.shared.data(from: originalURL)

            // 3) Build default cover HEIC (same behavior as Create for now)
            guard
                let image = UIImage(data: data),
                let cropped = image.centerCropped(toAspect: eventType.coverAspectRatio),
                let resized = cropped.resized(maxDimension: 800),
                let heic = resized.heicData(compressionQuality: 0.65)
            else {
                return
            }

            // 4) Upload (overwrite) stable cover path
            let coverPath = Self.coverImageStoragePath(coupleId: coupleId, eventId: eventId)
            try await storage.upload(data: heic, toPath: coverPath, contentType: "image/heic")

            // 5) Update refs + URL
            let downloadURL = try await storage.downloadURL(forPath: coverPath)
            try await repo.updateEvent(
                coupleId: coupleId,
                eventId: eventId,
                coverImageRef: .some(coverPath),
                coverImageURL: .some(downloadURL.absoluteString)
            )

        } catch {
            errorMessage = error.localizedDescription
        }
    }

}

