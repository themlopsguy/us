//
//  FirestoreClient.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import FirebaseFirestore

public final class FirestoreClient {
    public let db: Firestore

    public init(db: Firestore = Firestore.firestore()) {
        self.db = db
    }

    public func get<T: Decodable>(_ ref: DocumentReference, as type: T.Type = T.self) async throws -> T {
        let snapshot = try await ref.getDocument()
        guard snapshot.exists else {
            throw FirestoreClientError.documentMissing(ref.path)
        }
        return try snapshot.data(as: T.self)
    }

    public func set<T: Encodable>(_ ref: DocumentReference, _ value: T, merge: Bool = true) throws {
        try ref.setData(from: value, merge: merge)
    }

    public func set(_ ref: DocumentReference, _ data: [String: Any], merge: Bool = true) async throws {
        try await ref.setData(data, merge: merge)
    }

    @discardableResult
    public func listen<T: Decodable>(
        _ ref: DocumentReference,
        as type: T.Type = T.self,
        onChange: @escaping @MainActor (Result<T?, Error>) -> Void
    ) -> ListenerRegistration {
        ref.addSnapshotListener { snapshot, error in
            Task { @MainActor in
                if let error {
                    onChange(.failure(error))
                    return
                }
                guard let snapshot, snapshot.exists else {
                    onChange(.success(nil))
                    return
                }
                do {
                    let decoded = try snapshot.data(as: T.self)
                    onChange(.success(decoded))
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }
    
    public func getMany<T: Decodable>(_ query: Query, as type: T.Type = T.self) async throws -> [T] {
        let snapshot = try await query.getDocuments()
        return try snapshot.documents.map { try $0.data(as: T.self) }
    }

    @discardableResult
    public func listenMany<T: Decodable>(
        _ query: Query,
        as type: T.Type = T.self,
        onChange: @escaping @MainActor (Result<[T], Error>) -> Void
    ) -> ListenerRegistration {
        query.addSnapshotListener { snapshot, error in
            Task { @MainActor in
                if let error {
                    onChange(.failure(error))
                    return
                }
                guard let snapshot else {
                    onChange(.success([]))
                    return
                }
                do {
                    let decoded = try snapshot.documents.map { try $0.data(as: T.self) }
                    onChange(.success(decoded))
                } catch {
                    onChange(.failure(error))
                }
            }
        }
    }
}

public enum FirestoreClientError: Error, LocalizedError {
    case documentMissing(String)

    public var errorDescription: String? {
        switch self {
        case .documentMissing(let path):
            return "Firestore document missing: \(path)"
        }
    }
}
