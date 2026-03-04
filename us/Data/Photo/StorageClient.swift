//
//  StorageClient.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseStorage

protocol StorageClientProviding {
    func downloadURL(forPath path: String) async throws -> URL
    func upload(data: Data, toPath path: String, contentType: String) async throws
    func delete(atPath path: String) async throws
    func deleteFolder(atPath path: String) async throws
}

extension StorageClient: StorageClientProviding {}

final class StorageClient {
    static let shared = StorageClient()

    private let storage = Storage.storage()

    /// Upload raw image data to a Storage path and return the path.
    func upload(
        data: Data,
        toPath path: String,
        contentType: String
    ) async throws {
        let ref = storage.reference(withPath: path)

        let metadata = StorageMetadata()
        metadata.contentType = contentType

        _ = try await ref.putDataAsync(data, metadata: metadata)
    }

    func delete(atPath path: String) async throws {
        let ref = storage.reference(withPath: path)
        try await ref.delete()
    }

    /// Useful later (widget/app) to download image bytes.
    func downloadURL(forPath path: String) async throws -> URL {
        let ref = storage.reference(withPath: path)
        return try await ref.downloadURL()
    }
    
    /// Delete everything under a "folder" prefix (Storage is prefix-based, not real folders).
    /// Example: couples/{coupleId}/events/{eventId}
    func deleteFolder(atPath path: String) async throws {
        let ref = storage.reference(withPath: path)
        try await deleteRecursively(ref: ref)
    }

    private func deleteRecursively(ref: StorageReference) async throws {
        let result = try await ref.listAllAsync()

        // Delete all files + recurse into subfolders concurrently
        try await withThrowingTaskGroup(of: Void.self) { group in
            for item in result.items {
                group.addTask {
                    try await item.deleteAsync()
                }
            }

            for prefix in result.prefixes {
                group.addTask { [weak self] in
                    guard let self else { return }
                    try await self.deleteRecursively(ref: prefix)
                }
            }

            try await group.waitForAll()
        }
    }
}

// MARK: - Firebase Storage async helpers
private extension StorageReference {
    func listAllAsync() async throws -> StorageListResult {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<StorageListResult, Error>) in
            self.listAll { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                if let result = result {
                    continuation.resume(returning: result)
                    return
                }
                continuation.resume(throwing: NSError(
                    domain: "StorageClient",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "listAll returned neither result nor error"]
                ))
            }
        }
    }

    func deleteAsync() async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.delete { error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: ())
                }
            }
        }
    }
}

