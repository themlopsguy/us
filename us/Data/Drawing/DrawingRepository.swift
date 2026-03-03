//
//  DrawingRepository.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import FirebaseFirestore

final class DrawingRepository {

    static let shared = DrawingRepository(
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

    /// Uploads drawing bytes to Storage and creates Firestore metadata.
    /// Returns drawingId (Firestore doc id).
    func addDrawing(
        coupleId: String,
        imageData: Data,
        contentType: String = "image/png",
        caption: String = "",
        isFeatured: Bool = false
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        let col = FirestorePaths.drawingsCollection(coupleId: coupleId, db: firestore.db)
        let ref = col.document()
        let drawingId = ref.documentID

        // Use png extension by default (even if contentType differs, you can adjust later)
        let storagePath = "couples/\(coupleId)/drawings/\(drawingId).png"

        // 1) Upload to Storage
        try await storage.upload(data: imageData, toPath: storagePath, contentType: contentType)

        // 2) Create Firestore metadata
        let drawing = Drawing(
            id: nil,
            storagePath: storagePath,
            contentType: contentType,
            caption: caption,
            isFeatured: isFeatured,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid
        )

        try firestore.set(ref, drawing, merge: true)
        return drawingId
    }

    // MARK: - Update

    func setCaption(coupleId: String, drawingId: String, caption: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.drawingDoc(coupleId: coupleId, drawingId: drawingId, db: firestore.db)

        try await firestore.set(ref, [
            "caption": caption,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    func setFeatured(coupleId: String, drawingId: String, isFeatured: Bool) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.drawingDoc(coupleId: coupleId, drawingId: drawingId, db: firestore.db)

        try await firestore.set(ref, [
            "isFeatured": isFeatured,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Delete (metadata + storage)

    func deleteDrawing(coupleId: String, drawingId: String) async throws {
        let ref = FirestorePaths.drawingDoc(coupleId: coupleId, drawingId: drawingId, db: firestore.db)

        let snap = try await ref.getDocument()
        guard snap.exists else { return }

        let drawing = try snap.data(as: Drawing.self)

        // 1) Delete metadata
        try await ref.delete()

        // 2) Delete storage
        try await storage.delete(atPath: drawing.storagePath)
    }

    // MARK: - Fetch / Listen

    func fetchDrawings(coupleId: String, limit: Int = 200) async throws -> [Drawing] {
        let query = FirestorePaths.drawingsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)

        return try await firestore.getMany(query, as: Drawing.self)
    }

    @discardableResult
    func listenDrawings(
        coupleId: String,
        limit: Int = 200,
        onChange: @escaping @MainActor (Result<[Drawing], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.drawingsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)

        return firestore.listenMany(query, as: Drawing.self, onChange: onChange)
    }

    // MARK: - Convenience

    func downloadURL(coupleId: String, drawingId: String) async throws -> URL {
        let ref = FirestorePaths.drawingDoc(coupleId: coupleId, drawingId: drawingId, db: firestore.db)
        let drawing = try await firestore.get(ref, as: Drawing.self)
        return try await storage.downloadURL(forPath: drawing.storagePath)
    }
}

