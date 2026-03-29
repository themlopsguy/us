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
    
    struct SeedGoalCard {
        let id: String
        let title: String
        let emoji: String
        let colorKey: String
        let items: [GoalItem]
        let sortOrder: Int
    }
    
    // MARK: - Create Card

    func createGoalCard(
        coupleId: String,
        title: String,
        emoji: String,
        colorKey: String,
        sortOrder: Int,
        items: [GoalItem] = []
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        let col = FirestorePaths.goalCardsCollection(coupleId: coupleId, db: client.db)
        let ref = col.document()
        let cardId = ref.documentID

        let card = GoalCard(
            id: nil,
            title: title,
            emoji: emoji,
            colorKey: colorKey,
            sortOrder: sortOrder,
            items: items,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid
        )

        try client.set(ref, card, merge: true)
        return cardId
    }
    
    func seedDefaultGoalCards(
        coupleId: String,
        cards: [SeedGoalCard]
    ) async throws {
        let uid = try requireUID()
        let now = Date()
        let db = client.db

        let batch = db.batch()

        for seed in cards {
            let ref = FirestorePaths.goalCardsDoc(
                coupleId: coupleId,
                goalCardId: seed.id,
                db: db
            )

            let card = GoalCard(
                id: nil,
                title: seed.title,
                emoji: seed.emoji,
                colorKey: seed.colorKey,
                sortOrder: seed.sortOrder,
                items: seed.items,
                createdAt: now,
                createdBy: uid,
                updatedAt: now,
                updatedBy: uid
            )

            let data = try Firestore.Encoder().encode(card)
            batch.setData(data, forDocument: ref, merge: true)
        }

        try await batch.commit()
    }

    // MARK: - Update Card Metadata

    func updateGoalCard(
        coupleId: String,
        cardId: String,
        title: String? = nil,
        emoji: String? = nil,
        colorKey: String? = nil
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalCardsDoc(coupleId: coupleId, goalCardId: cardId, db: client.db)

        var patch: [String: Any] = [
            "updatedAt": Date(),
            "updatedBy": uid
        ]

        if let title { patch["title"] = title }
        if let emoji { patch["emoji"] = emoji }
        if let colorKey { patch["colorKey"] = colorKey }

        try await client.set(ref, patch, merge: true)
    }

    // MARK: - Replace Items

    func updateGoalItems(
        coupleId: String,
        cardId: String,
        items: [GoalItem]
    ) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.goalCardsDoc(coupleId: coupleId, goalCardId: cardId, db: client.db)

        let encodedItems: [[String: Any]] = try items.map { item in
            try Firestore.Encoder().encode(item)
        }

        try await client.set(ref, [
            "items": encodedItems,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Delete Card

    func deleteGoalCard(coupleId: String, cardId: String) async throws {
        let ref = FirestorePaths.goalCardsDoc(coupleId: coupleId, goalCardId: cardId, db: client.db)
        try await ref.delete()
    }

    // MARK: - Fetch / Listen

    func fetchGoalCards(coupleId: String, limit: Int = 200) async throws -> [GoalCard] {
        let query = FirestorePaths.goalCardsCollection(coupleId: coupleId, db: client.db)
            .order(by: "sortOrder", descending: false)
            .limit(to: limit)

        return try await client.getMany(query, as: GoalCard.self)
    }

    @discardableResult
    func listenGoalCards(
        coupleId: String,
        limit: Int = 200,
        onChange: @escaping @MainActor (Result<[GoalCard], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.goalCardsCollection(coupleId: coupleId, db: client.db)
            .order(by: "sortOrder", descending: false)
            .limit(to: limit)

        return client.listenMany(query, as: GoalCard.self, onChange: onChange)
    }
}
