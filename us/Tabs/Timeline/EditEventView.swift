//
//  EditEventView.swift
//  us
//
//  Created by Grant Rosario on 3/3/26.
//

import SwiftUI
import SwiftyCrop

struct EditEventView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var eventStore: EventStore
    @EnvironmentObject private var photoStore: PhotoStore

    let event: Event

    @State private var draft: EventEditorDraft
    
    @State private var coverPhotoRef: String? = nil
    @State private var remoteThumbItems: [RemoteEventPhotoContainer.Item] = []
    @State private var removedPhotoIds: Set<String> = []
    @State private var isPresentingCropper = false
    @State private var croppingPhotoId: String? = nil
    @State private var croppingUIImage: UIImage? = nil
    @State private var originalImageByPhotoId: [String: UIImage] = [:]
    @State private var prefetchedPhotoIds: Set<String> = []
    @State private var localThumbIds: [String] = []
    @State private var combinedThumbItems: [RemoteEventPhotoContainer.Item] = []
    @State private var didUserChangeCover = false
    
    private var currentCoverAspect: CGFloat {
        draft.type.coverAspectRatio
    }

    init(event: Event) {
        self.event = event
        _draft = State(initialValue: EventEditorDraft(from: event))
        _coverPhotoRef = State(initialValue: event.coverPhotoRef)
    }

    var body: some View {
        EventEditorView(
            draft: $draft,
            navigationTitle: "Edit Event",
            saveButtonTitle: "Update",
            remoteThumbItems: $combinedThumbItems,
            coverPhotoRef: $coverPhotoRef,
            onRemoteRemove: { id in
                if id.hasPrefix("local-") {
                    // remove local draft photo
                    if let idx = localThumbIds.firstIndex(of: id),
                       draft.photoDatas.indices.contains(idx) {
                        draft.photoDatas.remove(at: idx)
                        localThumbIds.remove(at: idx)
                    }
                } else {
                    // ✅ remote removal: remove from the remote list + mark for backend deletion
                    remoteThumbItems.removeAll { $0.id == id }
                    removedPhotoIds.insert(id)
                }

                rebuildCombinedThumbItems()
            },
            onRemoteSelectCover: { id in
                handleCoverTap(itemId: id)
            },
            remainingPhotoSlots: max(0, 10 - remoteThumbItems.count),
            onSave: { await updateEventFlow() }
        )
        .task {
            await loadRemoteThumbnailsIfNeeded()
            await prefetchOriginalImagesIfNeeded()
            rebuildCombinedThumbItems()
        }
        .onChange(of: remoteThumbItems) { _, _ in
            rebuildCombinedThumbItems()
        }
        .onChange(of: draft.photoDatas) { _, _ in
            rebuildCombinedThumbItems()
        }
        .onChange(of: draft.type) { _, _ in
            Task {
                guard let ref = coverPhotoRef, !ref.isEmpty else { return }

                // If cropper is currently open, also reconfigure it by updating croppingUIImage’s .id aspect
                // (the .id(currentCoverAspect) we added handles that part)

                if ref.hasPrefix("local-") {
                    guard let idx = localThumbIds.firstIndex(of: ref),
                          draft.photoDatas.indices.contains(idx),
                          let img = UIImage(data: draft.photoDatas[idx])
                    else { return }

                    if let heic = defaultCoverData(from: img, aspect: currentCoverAspect) {
                        await MainActor.run { draft.coverImageData = heic }
                    }
                } else {
                    // Remote
                    if let img = await MainActor.run(body: { originalImageByPhotoId[ref] }) {
                        if let heic = defaultCoverData(from: img, aspect: currentCoverAspect) {
                            await MainActor.run { draft.coverImageData = heic }
                        }
                    } else {
                        // Optional: if you want to be thorough, you can kick off a download here.
                        // But since you prefetch, most of the time the image is already cached.
                    }
                }
            }
        }
        .sheet(isPresented: $isPresentingCropper) {
            if let img = croppingUIImage {
                NavigationView {
                    SwiftyCropView(
                        imageToCrop: img,
                        maskShape: .rectangle,
                        configuration: SwiftyCropConfiguration(
                            rectAspectRatio: currentCoverAspect,
                            colors: SwiftyCropConfiguration.Colors(
                                saveButtonBackground: Theme.Colors.primary
                            )
                        )
                    )
                    { cropped in
                        if let cropped,
                           let resized = cropped.resized(maxDimension: 800),
                           let heic = resized.heicData(compressionQuality: 0.65) {
                            draft.coverImageData = heic
                        }
                        isPresentingCropper = false
                    }.id(currentCoverAspect)
                }
            }
        }
    }
    
    private func defaultCoverData(from image: UIImage, aspect: CGFloat) -> Data? {
        guard
            let cropped = image.centerCropped(toAspect: aspect),
            let resized = cropped.resized(maxDimension: 800),
            let heic = resized.heicData(compressionQuality: 0.65)
        else { return nil }

        return heic
    }

    private func updateEventFlow() async {

        // 1) Remote ids that remain after explicit deletions
        // Use persisted event refs as source of truth, not UI thumbnail state.
        let existingRemoteIds = event.photoRefs ?? []
        let remoteIds = existingRemoteIds.filter { !removedPhotoIds.contains($0) }

        // 2) Upload newly added local photos, if any
        let newPhotoIds: [String]
        if draft.photoDatas.isEmpty {
            newPhotoIds = []
        } else {
            newPhotoIds = await photoStore.uploadPhotos(
                eventId: event.id,
                photoDatas: Array(draft.photoDatas.prefix(10)),
                maxConcurrentUploads: 5
            )
        }

        // 3) Final photo refs = surviving remote + new uploads
        let finalPhotoRefs = remoteIds + newPhotoIds

        // 4) Resolve final cover photo ref
        let originalCover = event.coverPhotoRef

        let finalCover: String? = {
            guard !finalPhotoRefs.isEmpty else { return nil }

            // No current in-memory cover selection:
            // preserve original persisted cover if still present.
            guard let c = coverPhotoRef, !c.isEmpty else {
                if let originalCover, finalPhotoRefs.contains(originalCover) {
                    return originalCover
                }
                return finalPhotoRefs.first
            }

            // Local item selected as cover
            if c.hasPrefix("local-") {
                guard let localIdx = localThumbIds.firstIndex(of: c),
                      newPhotoIds.indices.contains(localIdx) else {
                    if let originalCover, finalPhotoRefs.contains(originalCover) {
                        return originalCover
                    }
                    return finalPhotoRefs.first
                }

                return newPhotoIds[localIdx]
            }

            // Remote item selected as cover
            if finalPhotoRefs.contains(c) {
                return c
            }

            if let originalCover, finalPhotoRefs.contains(originalCover) {
                return originalCover
            }

            return finalPhotoRefs.first
        }()

        // 5) Decide whether cover assets actually need to be rewritten
        let coverSelectionChanged = (finalCover != originalCover)
        let shouldUploadCustomCoverImage = didUserChangeCover && (draft.coverImageData != nil)
        let coverNeedsUpdate = coverSelectionChanged || shouldUploadCustomCoverImage

        // 6) Persist event metadata first
        await eventStore.update(
            eventId: event.id,
            eventDate: draft.date,
            title: draft.title,
            body: draft.body,
            type: draft.type,
            photoRefs: finalPhotoRefs,
            coverPhotoRef: finalCover == nil ? .some(nil) : finalCover,
            coverImageRef: finalCover == nil ? .some(nil) : nil,
            coverImageURL: finalCover == nil ? .some(nil) : nil,
            icon: draft.icon,
            location: draft.location == nil ? nil : .some(draft.location)
        )

        // 7) Only rewrite the stored cover file when the user actually changed cover behavior
        if coverNeedsUpdate {
            if finalCover == nil {
                await eventStore.syncCoverFile(
                    eventId: event.id,
                    coverPhotoRef: nil,
                    eventType: draft.type
                )
            } else if shouldUploadCustomCoverImage,
                      let coverData = draft.coverImageData {
                await eventStore.updateCoverImage(
                    eventId: event.id,
                    coverImageData: coverData
                )

                await MainActor.run {
                    draft.coverImageData = nil
                }
            } else if coverSelectionChanged {
                await eventStore.syncCoverFile(
                    eventId: event.id,
                    coverPhotoRef: finalCover,
                    eventType: draft.type
                )
            }
        }

        // 8) Delete removed remote photos in background
        if !removedPhotoIds.isEmpty {
            let ids = Array(removedPhotoIds)
            Task.detached(priority: .utility) {
                await withTaskGroup(of: Void.self) { group in
                    for id in ids {
                        group.addTask { await photoStore.delete(photoId: id) }
                    }
                }
            }
        }

        // 9) Reset transient editor state
        await MainActor.run {
            draft.photoDatas = []
            draft.selectedPhotoItems = []
            draft.coverImageData = nil
            localThumbIds = []
            didUserChangeCover = false
        }

        dismiss()
    }
    
    private func loadRemoteThumbnailsIfNeeded() async {
        let ids = event.photoRefs ?? []
        guard !ids.isEmpty else {
            remoteThumbItems = []
            return
        }

        let photosById: [String: Photo] = Dictionary(uniqueKeysWithValues: photoStore.photos.compactMap { p in
            guard let id = p.id else { return nil }
            return (id, p)
        })

        let thumbPaths: [(id: String, path: String)] = ids.compactMap { id in
            guard let p = photosById[id] else { return nil }
            return (id: id, path: thumbPath(fromOriginalPath: p.storagePath))
        }

        var resolved: [(Int, RemoteEventPhotoContainer.Item)] = []
        resolved.reserveCapacity(thumbPaths.count)

        await withTaskGroup(of: (Int, RemoteEventPhotoContainer.Item)?.self) { group in
            for (idx, pair) in thumbPaths.enumerated() {
                group.addTask {
                    do {
                        let url = try await photoStore.resolveDownloadURL(forStoragePath: pair.path)
                        return (idx, .init(id: pair.id, source: .remote(url)))
                    } catch {
                        return nil
                    }
                }
            }

            for await result in group {
                if let result { resolved.append(result) }
            }
        }

        resolved.sort { $0.0 < $1.0 }
        remoteThumbItems = resolved.map { $0.1 }
    }
    
    private func prefetchOriginalImagesIfNeeded() async {
        let ids = event.photoRefs ?? []
        guard !ids.isEmpty else { return }

        let photosById: [String: Photo] = Dictionary(uniqueKeysWithValues: photoStore.photos.compactMap { p in
            guard let id = p.id else { return nil }
            return (id, p)
        })

        await withTaskGroup(of: (String, UIImage)?.self) { group in
            for id in ids {
                guard originalImageByPhotoId[id] == nil else { continue }
                guard !prefetchedPhotoIds.contains(id) else { continue }
                guard let photo = photosById[id] else { continue }

                prefetchedPhotoIds.insert(id)

                group.addTask {
                    do {
                        let url = try await photoStore.resolveDownloadURL(forStoragePath: photo.storagePath)
                        let (data, _) = try await URLSession.shared.data(from: url)
                        guard let image = UIImage(data: data) else { return nil }
                        return (id, image)
                    } catch {
                        return nil
                    }
                }
            }

            for await result in group {
                if let (id, image) = result {
                    await MainActor.run {
                        originalImageByPhotoId[id] = image
                    }
                }
            }
        }
    }

    private func thumbPath(fromOriginalPath originalPath: String) -> String {
        let trimmed = originalPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }

        if let dot = trimmed.lastIndex(of: ".") {
            let base = String(trimmed[..<dot])
            return base + "_thumb.jpg"
        } else {
            return trimmed + "_thumb.jpg"
        }
    }
    
    private func handleCoverTap(itemId: String) {
        if itemId.hasPrefix("local-") {
            selectLocalCover(localId: itemId)
        } else {
            selectRemoteCover(photoId: itemId) // your existing remote flow (prefetch + fallback)
        }
    }

    private func selectLocalCover(localId: String) {
        Task {
            // Update badge immediately
            await MainActor.run {
                coverPhotoRef = localId
                croppingPhotoId = localId
                draft.coverImageData = nil // optional: clear prior crop until user saves
                didUserChangeCover = true
            }

            // Find the corresponding local Data
            guard let idx = localThumbIds.firstIndex(of: localId),
                  draft.photoDatas.indices.contains(idx),
                  let img = UIImage(data: draft.photoDatas[idx])
            else { return }
            
            if let heic = defaultCoverData(from: img, aspect: currentCoverAspect) {
                await MainActor.run {
                    draft.coverImageData = heic
                }
            }

            // Present cropper immediately
            await MainActor.run {
                croppingUIImage = img
                isPresentingCropper = true
            }
        }
    }
    
    private func selectRemoteCover(photoId: String) {
        Task {
            await MainActor.run {
                coverPhotoRef = photoId
                croppingPhotoId = photoId
                draft.coverImageData = nil
                didUserChangeCover = true
            }

            // Fast path: use prefetched image if available
            if let cached = await MainActor.run(body: { originalImageByPhotoId[photoId] }) {
                if let heic = defaultCoverData(from: cached, aspect: currentCoverAspect) {
                    await MainActor.run { draft.coverImageData = heic }
                }
                await MainActor.run {
                    croppingUIImage = cached
                    isPresentingCropper = true
                }
                return
            }

            // Fallback: download on demand if prefetch hasn't finished yet
            guard let p = photoStore.photos.first(where: { $0.id == photoId }) else { return }

            do {
                let url = try await photoStore.resolveDownloadURL(forStoragePath: p.storagePath)
                let (data, _) = try await URLSession.shared.data(from: url)
                guard let img = UIImage(data: data) else { return }

                await MainActor.run {
                    originalImageByPhotoId[photoId] = img
                    if let heic = defaultCoverData(from: img, aspect: currentCoverAspect) {
                        draft.coverImageData = heic
                    }
                    croppingUIImage = img
                    isPresentingCropper = true
                }
            } catch {
                // non-fatal
            }
        }
    }
    
    private func rebuildCombinedThumbItems() {
        // 1) Ensure localThumbIds count matches draft.photoDatas count (stable across rebuilds)
        if localThumbIds.count != draft.photoDatas.count {
            if localThumbIds.count < draft.photoDatas.count {
                let addCount = draft.photoDatas.count - localThumbIds.count
                localThumbIds.append(contentsOf: (0..<addCount).map { _ in "local-\(UUID().uuidString)" })
            } else {
                localThumbIds = Array(localThumbIds.prefix(draft.photoDatas.count))
            }
        }

        // 2) Build local items
        let localItems: [RemoteEventPhotoContainer.Item] =
            zip(localThumbIds, draft.photoDatas).map { id, data in
                .init(id: id, source: .local(data))
            }

        // 3) Combine: remote first, then local (feels natural in edit)
        combinedThumbItems = remoteThumbItems + localItems
    }
}

#Preview("Edit Event") {
    NavigationStack {
        let sessionStore = SessionStore()
        let userProfileStore = UserProfileStore(sessionStore: sessionStore, shouldBind: false)
        let coupleStore = CoupleStore(
            sessionStore: sessionStore,
            userProfileStore: userProfileStore,
            shouldBind: false
        )
        let eventStore = EventStore.previewWithEvents(
            sessionStore: sessionStore,
            coupleStore: coupleStore
        )
        let photoStore = PhotoStore(
            sessionStore: sessionStore,
            coupleStore: coupleStore,
            storage: PreviewStorageClient(imagesByStoragePath: [:]),
            shouldBind: false
        )

        if let event = eventStore.events.first {
            EditEventView(event: event)
                .installThemeDeviceTier()
                .environmentObject(sessionStore)
                .environmentObject(userProfileStore)
                .environmentObject(coupleStore)
                .environmentObject(photoStore)
                .environmentObject(eventStore)
        } else {
            Text("No preview event available")
        }
    }
}
