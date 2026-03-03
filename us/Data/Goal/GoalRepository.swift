//
//  GoalRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class GoalRepository {

    static let shared = GoalRepository(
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

    // MARK: - Create

    func createGoal(
        coupleId: String,
        title: String,
        notes: String = "",
        category: Goal.Category = .other,
        dueDate: Date? = nil
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        let col = FirestorePaths.goalsCollection(coupleId: coupleId, db: client.db)
        let ref = col.document()
        let goalId = ref.documentID

        let goal = Goal(
            id: nil,
            title: title,
            notes: notes,
            category: category,
            status: .open,
            dueDate: dueDate,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid,
            completedAt: nil,
            completedBy: nil
        )

        try client.set(ref, goal, merge: true)
        return goalId
    }

    // MARK: - Update fields

    func updateGoal(
        coupleId: String,
        goalId: String,
        title: String? = nil,
        notes: String? = nil,
        category: Goal.Category? = nil,
        dueDate: Date? = nil
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalDoc(coupleId: coupleId, goalId: goalId, db: client.db)

        var patch: [String: Any] = [
            "updatedAt": Date(),
            "updatedBy": uid
        ]

        if let title { patch["title"] = title }
        if let notes { patch["notes"] = notes }
        if let category { patch["category"] = category.rawValue }

        // Important: allow clearing dueDate by passing nil? We’ll treat dueDate parameter
        // as "set to this value" and use a separate method to clear.
        if let dueDate { patch["dueDate"] = Timestamp(date: dueDate) }

        try await client.set(ref, patch, merge: true)
    }

    func clearDueDate(coupleId: String, goalId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalDoc(coupleId: coupleId, goalId: goalId, db: client.db)

        try await client.set(ref, [
            "dueDate": NSNull(),
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Completion toggles

    func markDone(coupleId: String, goalId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalDoc(coupleId: coupleId, goalId: goalId, db: client.db)
        let now = Date()

        try await client.set(ref, [
            "status": Goal.Status.done.rawValue,
            "completedAt": now,
            "completedBy": uid,
            "updatedAt": now,
            "updatedBy": uid
        ], merge: true)
    }

    func markOpen(coupleId: String, goalId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalDoc(coupleId: coupleId, goalId: goalId, db: client.db)
        let now = Date()

        try await client.set(ref, [
            "status": Goal.Status.open.rawValue,
            "completedAt": NSNull(),
            "completedBy": NSNull(),
            "updatedAt": now,
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Delete

    func deleteGoal(coupleId: String, goalId: String) async throws {
        let ref = FirestorePaths.goalDoc(coupleId: coupleId, goalId: goalId, db: client.db)
        try await ref.delete()
    }

    // MARK: - Fetch / Listen

    /// Open goals first, then done goals; within each bucket, dueDate asc (nil last), then updated desc.
    /// (Firestore can’t do perfect nil-last sorting without extra fields, so we keep it simple.)
    func fetchGoals(coupleId: String, limit: Int = 200) async throws -> [Goal] {
        let query = FirestorePaths.goalsCollection(coupleId: coupleId, db: client.db)
            .order(by: "status", descending: false)     // "done" vs "open" sorts alphabetically; we handle in UI later
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return try await client.getMany(query, as: Goal.self)
    }

    @discardableResult
    func listenGoals(
        coupleId: String,
        limit: Int = 200,
        onChange: @escaping @MainActor (Result<[Goal], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.goalsCollection(coupleId: coupleId, db: client.db)
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return client.listenMany(query, as: Goal.self, onChange: onChange)
    }
}

