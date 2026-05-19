//
//  QuizAnswersRepository.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import Foundation
import FirebaseFirestore
import ImageIO
import UIKit

final class QuizAnswersRepository {

    static let shared = QuizAnswersRepository(
        authProvider: FirebaseAuthProvider(),
        client: FirestoreClient(),
        storage: StorageClient.shared
    )

    private let authProvider: AuthProviding
    private let client: FirestoreClient
    private let storage: StorageClient

    init(authProvider: AuthProviding, client: FirestoreClient, storage: StorageClient) {
        self.authProvider = authProvider
        self.client = client
        self.storage = storage
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw FirestoreServiceError.notSignedIn
        }
        return uid
    }

    // MARK: - Reads

    /// Fetches all quiz answer docs for a couple in one shot. Quizzes that have
    /// never been started simply have no doc and are absent from the result.
    /// Documents that fail to decode are silently skipped so one bad doc
    /// doesn't block loading all others.
    func fetchAllAnswers(coupleId: String) async throws -> [QuizAnswersDoc] {
        let query = FirestorePaths.quizAnswersCollection(coupleId: coupleId, db: client.db)
        let snapshot = try await query.getDocuments()
        return snapshot.documents.compactMap { doc in
            try? doc.data(as: QuizAnswersDoc.self)
        }
    }

    /// Fetches a single quiz's answer doc. Returns nil if nobody has started it.
    func fetchAnswers(coupleId: String, quizId: String) async throws -> QuizAnswersDoc? {
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)
        let snap = try await ref.getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: QuizAnswersDoc.self)
    }

    // MARK: - Writes

    /// Writes a single answer for the current user, creating the doc and the
    /// user's submission map on first write. Uses dotted merge paths so each
    /// user only touches their own sub-map.
    func writeAnswer(
        coupleId: String,
        quizId: String,
        quizTitle: String,
        topicId: String,
        questionId: String,
        value: String
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)

        let snap = try await ref.getDocument()
        let hasMySubmission: Bool = {
            guard let data = snap.data(),
                  let subs = data["submissions"] as? [String: Any] else { return false }
            return subs[uid] != nil
        }()

        if hasMySubmission {
            // Already scaffolded — just write the answer. Refresh the
            // denormalized title/topic in case they ever change.
            try await ref.updateData([
                "submissions.\(uid).answers.\(questionId)": value,
                "quizTitle": quizTitle,
                "topicId": topicId
            ])
        } else {
            // Scaffold this user's full submission (works whether the doc
            // exists from the partner's write or doesn't exist at all).
            try await client.set(ref, [
                "quizId": quizId,
                "quizTitle": quizTitle,
                "topicId": topicId,
                "submissions": [
                    uid: [
                        "answers": [questionId: value],
                        "startedAt": Date(),
                        "completedAt": NSNull()
                    ]
                ]
            ], merge: true)
        }
    }

    /// Atomically replaces the current user's answers map and stamps
    /// `completedAt` to now. Used by the "redo quiz" flow so old answers
    /// aren't visible mid-retake — the new set lands all at once on finish.
    func replaceMyAnswers(
        coupleId: String,
        quizId: String,
        quizTitle: String,
        topicId: String,
        answers: [String: String]
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)
        try await ref.updateData([
            "submissions.\(uid).answers": answers,
            "submissions.\(uid).completedAt": Date(),
            "quizTitle": quizTitle,
            "topicId": topicId
        ])
    }

    /// Marks the current user's submission as complete.
    func markCompleted(
        coupleId: String,
        quizId: String,
        quizTitle: String,
        topicId: String
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)

        try await ref.updateData([
            "submissions.\(uid).completedAt": Date(),
            "quizTitle": quizTitle,
            "topicId": topicId
        ])
    }

    /// Deletes the entire quiz answer doc (both submissions). Used by couple-cleanup.
    func deleteAnswers(coupleId: String, quizId: String) async throws {
        _ = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)
        try await ref.delete()
    }

    /// Deletes the current user's submission sub-map, leaving the partner's
    /// submission (if any) intact. Used when the viewer exits a quiz mid-flow.
    func deleteMySubmission(coupleId: String, quizId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.quizAnswersDoc(coupleId: coupleId, quizId: quizId, db: client.db)

        let snap = try await ref.getDocument()
        guard snap.exists else { return }

        let data = snap.data() ?? [:]
        let otherSubs = (data["submissions"] as? [String: Any])?.filter { $0.key != uid } ?? [:]

        if otherSubs.isEmpty {
            try await ref.delete()
        } else {
            try await ref.updateData([
                "submissions.\(uid)": FieldValue.delete()
            ])
        }
    }

    // MARK: - DeepTalks answer photos

    private let answerPhotoMaxPixel: Int = 1024
    private let answerPhotoJPEGQuality: CGFloat = 0.8

    /// Resizes the supplied image data and uploads it to a deterministic path
    /// (one photo per user per question — replacing overwrites). Returns the
    /// Storage path of the uploaded photo.
    func uploadAnswerPhoto(
        coupleId: String,
        quizId: String,
        questionId: String,
        imageData: Data
    ) async throws -> String {
        let uid = try requireUID()
        let resized = try resizedJPEG(from: imageData)
        let path = "couples/\(coupleId)/quizPhotos/\(quizId)/\(uid)/\(questionId).jpg"
        try await storage.upload(data: resized, toPath: path, contentType: "image/jpeg")
        return path
    }

    /// Deletes a previously uploaded answer photo. Silently ignores missing files.
    func deleteAnswerPhoto(path: String) async throws {
        do {
            try await storage.delete(atPath: path)
        } catch {
            // If the file doesn't exist, nothing to do — swallow.
        }
    }

    /// Resolves a download URL for a stored answer photo.
    func answerPhotoURL(path: String) async throws -> URL {
        try await storage.downloadURL(forPath: path)
    }

    private func resizedJPEG(from imageData: Data) throws -> Data {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            throw NSError(
                domain: "QuizAnswersRepository",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to read image data"]
            )
        }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: answerPhotoMaxPixel
        ]

        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw NSError(
                domain: "QuizAnswersRepository",
                code: -2,
                userInfo: [NSLocalizedDescriptionKey: "Failed to resize image"]
            )
        }

        let uiImage = UIImage(cgImage: cg)
        let opaque = uiImage.renderedOpaqueIfHasAlpha()
        guard let jpeg = opaque.jpegData(compressionQuality: answerPhotoJPEGQuality) else {
            throw NSError(
                domain: "QuizAnswersRepository",
                code: -3,
                userInfo: [NSLocalizedDescriptionKey: "Failed to encode JPEG"]
            )
        }
        return jpeg
    }
}
