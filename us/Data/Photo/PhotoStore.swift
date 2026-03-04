//
//  PhotoStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore
import UIKit

@MainActor
final class PhotoStore: ObservableObject {

    @Published private(set) var photos: [Photo] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: PhotoRepository
    private let firestore = FirestoreClient()
    private let storage: StorageClientProviding
    
    /// Cache: Storage path -> resolved Firebase download URL
    private var urlCache: [String: URL] = [:]

    /// Prevent duplicate simultaneous resolutions for the same path
    private var inFlightURLTasks: [String: Task<URL, Error>] = [:]

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        repo: PhotoRepository = .shared,
        storage: StorageClientProviding = StorageClient.shared,
        shouldBind: Bool = true
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
        self.storage = storage
        
        if shouldBind {
            bind()
        }
    }

    deinit { stop() }

    private func bind() {
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil { self.reset() }
            }
            .store(in: &cancellables)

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
            .photosCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: 300)

        listener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }
                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }
                guard let snap else {
                    self.photos = []
                    self.isLoading = false
                    return
                }
                do {
                    self.photos = try snap.documents.map { doc in
                        var p = try doc.data(as: Photo.self)
                        p.id = doc.documentID
                        return p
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
        photos = []
        lastCoupleId = nil
        isLoading = false
        errorMessage = nil

        urlCache.removeAll()
        inFlightURLTasks.removeAll()
    }

    // MARK: - Actions
    
    func add(eventId: String, imageData: Data, caption: String = "") async -> String? {
        guard let coupleId = coupleStore.coupleId else { return nil }
        do {
            return try await repo.addPhoto(
                coupleId: coupleId,
                eventId: eventId,
                imageData: imageData,
                caption: caption
            )
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
    
    func uploadPhotos(
        eventId: String,
        photoDatas: [Data],
        maxConcurrentUploads: Int = 3,
        caption: String = ""
    ) async -> [String] {
        guard let coupleId = coupleStore.coupleId else { return [] }
        guard !photoDatas.isEmpty else { return [] }

        let repo = self.repo
        let limit = max(1, min(maxConcurrentUploads, 6))

        var results: [(Int, String)] = []
        results.reserveCapacity(photoDatas.count)

        await withTaskGroup(of: (Int, String)?.self) { group in
            var nextIndex = 0

            // Seed initial batch up to limit
            for _ in 0..<min(limit, photoDatas.count) {
                let currentIndex = nextIndex
                nextIndex += 1

                group.addTask {
                    let data = photoDatas[currentIndex]
                    let heic = await Self.normalizedHEIC(data)

                    do {
                        let id = try await repo.addPhoto(
                            coupleId: coupleId,
                            eventId: eventId,
                            imageData: heic,
                            contentType: "image/heic",
                            caption: caption
                        )
                        return (currentIndex, id)
                    } catch {
                        return nil
                    }
                }
            }

            // As each finishes, submit another
            while let output = await group.next() {
                if let output {
                    results.append(output)
                }

                if nextIndex < photoDatas.count {
                    let currentIndex = nextIndex
                    nextIndex += 1

                    group.addTask {
                        let data = photoDatas[currentIndex]
                        let heic = await Self.normalizedHEIC(data)

                        do {
                            let id = try await repo.addPhoto(
                                coupleId: coupleId,
                                eventId: eventId,
                                imageData: heic,
                                contentType: "image/heic",
                                caption: caption
                            )
                            return (currentIndex, id)
                        } catch {
                            return nil
                        }
                    }
                }
            }
        }

        results.sort { $0.0 < $1.0 }
        return results.map { $0.1 }
    }
    
    
    /// Resolve a Firebase Storage path (e.g. "couples/.../cover.jpg") into a download URL.
    /// - Uses an in-memory cache to avoid repeated token fetches while scrolling.
    func resolveDownloadURL(forStoragePath path: String?) async throws -> URL {
        let trimmed = path?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else {
            throw NSError(
                domain: "PhotoStore",
                code: -10,
                userInfo: [NSLocalizedDescriptionKey: "Missing storage path"]
            )
        }

        // 1) Cache hit
        if let cached = urlCache[trimmed] {
            return cached
        }

        // 2) If already resolving, await the same task
        if let task = inFlightURLTasks[trimmed] {
            return try await task.value
        }

        // 3) Create a new task to resolve it
        let task = Task<URL, Error> { [storage] in
            try await storage.downloadURL(forPath: trimmed)
        }
        inFlightURLTasks[trimmed] = task

        do {
            let url = try await task.value
            urlCache[trimmed] = url
            inFlightURLTasks[trimmed] = nil
            return url
        } catch {
            inFlightURLTasks[trimmed] = nil
            throw error
        }
    }

    
    
    static func normalizedHEIC(_ data: Data) -> Data {
        guard let image = UIImage(data: data),
              let heic = image.heicData() else {
            return data
        }
        return heic
    }



    func setFeatured(photoId: String, featured: Bool) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.setFeatured(coupleId: coupleId, photoId: photoId, isFeatured: featured) }
        catch { errorMessage = error.localizedDescription }
    }

    func delete(photoId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.deletePhoto(coupleId: coupleId, photoId: photoId) }
        catch { errorMessage = error.localizedDescription }
    }

}

#if DEBUG
extension PhotoStore {
    func seedPreviewPhotos(_ photos: [Photo]) {
        self.photos = photos
        self.isLoading = false
        self.errorMessage = nil
    }
}
#endif
