//
//  PhotoRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore
import ImageIO
import UIKit

final class PhotoRepository {

    static let shared = PhotoRepository(
        authProvider: FirebaseAuthProvider(),
        firestore: FirestoreClient(),
        storage: StorageClient.shared
    )

    private let authProvider: AuthProviding
    private let firestore: FirestoreClient
    private let storage: StorageClient

    init(authProvider: AuthProviding, firestore: FirestoreClient, storage: StorageClient) {
        self.authProvider = authProvider
        self.firestore = firestore
        self.storage = storage
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw FirestoreServiceError.notSignedIn
        }
        return uid
    }

    // MARK: - Create (upload + metadata)
    
    private let thumbnailMaxPixel: Int = 360
    private let thumbnailJPEGQuality: CGFloat = 0.72
    
    private func thumbnailPath(forOriginalPath originalPath: String) -> String {
        let url = URL(fileURLWithPath: originalPath)
        let base = url.deletingPathExtension().path
        return base + "_thumb.jpg"
    }
    
    private func makeJPEGThumbnail(from imageData: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            throw NSError(
                domain: "PhotoRepository",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create image source"]
            )
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbnailMaxPixel
        ]

        guard let cgThumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw NSError(
                domain: "PhotoRepository",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create thumbnail image"]
            )
        }

        let uiImage = UIImage(cgImage: cgThumb)
        let opaqueThumb = uiImage.renderedOpaqueIfHasAlpha()

        guard let jpeg = opaqueThumb.jpegData(compressionQuality: thumbnailJPEGQuality) else {
            throw NSError(
                domain: "PhotoRepository",
                code: -3,
                userInfo: [NSLocalizedDescriptionKey: "Failed to encode JPEG thumbnail"]
            )
        }

        return jpeg
    }



    /// Uploads photo bytes to Storage and creates a Firestore metadata doc.
    /// Returns the photoId (Firestore doc id).
    func addPhoto(
        coupleId: String,
        eventId: String,
        imageData: Data,
        contentType: String = "image/heic",
        caption: String = "",
        isFeatured: Bool = false
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        // Create Firestore doc ID first so we can use it in the Storage path.
        let col = FirestorePaths.photosCollection(coupleId: coupleId, db: firestore.db)
        let ref = col.document()
        let photoId = ref.documentID

        let originalPath = "couples/\(coupleId)/events/\(eventId)/photos/\(photoId).heic"
        let thumbPath = thumbnailPath(forOriginalPath: originalPath)
        let thumbData = try makeJPEGThumbnail(from: imageData)

        // 1) Upload to Storage
        async let uploadOriginal: Void = storage.upload(data: imageData, toPath: originalPath, contentType: contentType)
        async let uploadThumb: Void = storage.upload(data: thumbData, toPath: thumbPath, contentType: "image/jpeg")
        _ = try await (uploadOriginal, uploadThumb)

        // 2) Create Firestore metadata
        let photo = Photo(
            id: nil,
            storagePath: originalPath,
            contentType: contentType,
            caption: caption,
            isFeatured: isFeatured,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid
        )

        try firestore.set(ref, photo, merge: true)
        return photoId
    }

    // MARK: - Update

    func setCaption(coupleId: String, photoId: String, caption: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.photoDoc(coupleId: coupleId, photoId: photoId, db: firestore.db)

        try await firestore.set(ref, [
            "caption": caption,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    func setFeatured(coupleId: String, photoId: String, isFeatured: Bool) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.photoDoc(coupleId: coupleId, photoId: photoId, db: firestore.db)

        try await firestore.set(ref, [
            "isFeatured": isFeatured,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Delete (metadata + storage)

    /// Deletes the Firestore doc and the underlying Storage object.
    /// If Storage delete fails, you’ll get an error — you can later soften this if you want.
    func deletePhoto(coupleId: String, photoId: String) async throws {
        let ref = FirestorePaths.photoDoc(coupleId: coupleId, photoId: photoId, db: firestore.db)

        // Read metadata first so we know which storagePath to delete
        let snap = try await ref.getDocument()
        guard snap.exists else {
            // Nothing to do
            return
        }

        let photo = try snap.data(as: Photo.self)
        let thumbPath = thumbnailPath(forOriginalPath: photo.storagePath)

        // 1) Delete Firestore metadata
        try await ref.delete()

        // 2) Delete Storage object
        async let delOriginal: Void = storage.delete(atPath: photo.storagePath)
        async let delThumb: Void = storage.delete(atPath: thumbPath)
        _ = try await (delOriginal, delThumb)
    }

    // MARK: - Fetch / Listen

    func fetchPhotos(coupleId: String, limit: Int = 200) async throws -> [Photo] {
        let query = FirestorePaths.photosCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)

        return try await firestore.getMany(query, as: Photo.self)
    }

    @discardableResult
    func listenPhotos(
        coupleId: String,
        limit: Int = 200,
        onChange: @escaping @MainActor (Result<[Photo], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.photosCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)

        return firestore.listenMany(query, as: Photo.self, onChange: onChange)
    }

    // MARK: - Convenience

    func downloadURL(coupleId: String, photoId: String) async throws -> URL {
        let ref = FirestorePaths.photoDoc(coupleId: coupleId, photoId: photoId, db: firestore.db)
        let photo = try await firestore.get(ref, as: Photo.self)
        return try await storage.downloadURL(forPath: photo.storagePath)
    }
    
    func downloadThumbnailURL(coupleId: String, photoId: String) async throws -> URL {
        let ref = FirestorePaths.photoDoc(coupleId: coupleId, photoId: photoId, db: firestore.db)
        let photo = try await firestore.get(ref, as: Photo.self)

        let thumbPath = thumbnailPath(forOriginalPath: photo.storagePath)
        return try await storage.downloadURL(forPath: thumbPath)
    }
}

