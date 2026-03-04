//
//  PreviewStores.swift
//  us
//
//  Created by Grant Rosario on 3/3/26.
//

import SwiftUI
import UIKit

enum PreviewStores {

    @MainActor
    static func photoStoreForEventPreview(
        photoIds: [String]
    ) -> PhotoStore {

        // Build fake storage paths that match your app conventions.
        // Your PhotoRepository generates thumbs from original path:
        // original: ".../something.heic" -> thumb: ".../something_thumb.jpg"

        func originalPath(for id: String) -> String {
            "couples/preview/events/previewEvent/photos/\(id).heic"
        }

        // Create system images (or use real assets)
        let uiImages: [UIImage] = [
            UIImage(systemName: "sparkles")!,
            UIImage(systemName: "heart.fill")!,
            UIImage(systemName: "flag.fill")!,
            UIImage(systemName: "photo")!,
            UIImage(systemName: "calendar")!
        ]

        // Map thumb paths -> images
        var imagesByThumbPath: [String: UIImage] = [:]

        for (i, id) in photoIds.enumerated() {
            let original = originalPath(for: id)
            let base = URL(fileURLWithPath: original).deletingPathExtension().path
            let thumb = base + "_thumb.jpg"
            imagesByThumbPath[thumb] = uiImages[i % uiImages.count]
        }

        let previewStorage = PreviewStorageClient(imagesByStoragePath: imagesByThumbPath) // or imagesByStoragePath, match your init

        let sessionStore = SessionStore()
        let userProfileStore = UserProfileStore(sessionStore: sessionStore, shouldBind: false)

        let coupleStore = CoupleStore(
            sessionStore: sessionStore,
            userProfileStore: userProfileStore,
            shouldBind: false
        )

        let store = PhotoStore(
            sessionStore: sessionStore,
            coupleStore: coupleStore,
            storage: previewStorage,
            shouldBind: false
        )

        // Seed Photos with ids matching Event.photoRefs
        let now = Date()
        let photos: [Photo] = photoIds.map { id in
            Photo(
                id: id,
                storagePath: originalPath(for: id),
                contentType: "image/heic",
                caption: "",
                isFeatured: false,
                createdAt: now,
                createdBy: "preview",
                updatedAt: now,
                updatedBy: "preview"
            )
        }

        store.seedPreviewPhotos(photos)
        return store
    }
}
