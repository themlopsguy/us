//
//  WidgetRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class WidgetRepository {

    static let shared = WidgetRepository(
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

    // MARK: - Create defaults (optional helper)
    /// You can call this once per couple to seed default widgets.
    func seedDefaultWidgetsIfMissing(coupleId: String) async throws {
        let existing = try await fetchWidgets(coupleId: coupleId, limit: 50)
        if !existing.isEmpty { return }

        _ = try await createWidget(
            coupleId: coupleId,
            type: .quiz,
            title: "Quiz Question",
            enabled: true,
            config: .quiz(.init(mode: .current, questionId: nil))
        )

        _ = try await createWidget(
            coupleId: coupleId,
            type: .photo,
            title: "Photo",
            enabled: true,
            config: .photo(.init(mode: .latest, photoRef: nil))
        )

        _ = try await createWidget(
            coupleId: coupleId,
            type: .drawing,
            title: "Drawing",
            enabled: true,
            config: .drawing(.init(mode: .latest, drawingRef: nil))
        )

        _ = try await createWidget(
            coupleId: coupleId,
            type: .goals,
            title: "Goals",
            enabled: true,
            config: .goals(.init(filter: .open, category: nil, limit: 3))
        )
    }

    // MARK: - Create

    func createWidget(
        coupleId: String,
        type: Widget.WidgetType,
        title: String,
        enabled: Bool = true,
        config: WidgetConfig
    ) async throws -> String {
        let uid = try requireUID()
        let now = Date()

        let col = FirestorePaths.widgetsCollection(coupleId: coupleId, db: client.db)
        let ref = col.document()
        let widgetId = ref.documentID

        let widget = Widget(
            id: nil,
            type: type,
            title: title,
            enabled: enabled,
            createdAt: now,
            createdBy: uid,
            updatedAt: now,
            updatedBy: uid,
            config: config
        )

        try client.set(ref, widget, merge: true)
        return widgetId
    }

    // MARK: - Update

    func setEnabled(coupleId: String, widgetId: String, enabled: Bool) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.widgetDoc(coupleId: coupleId, widgetId: widgetId, db: client.db)

        try await client.set(ref, [
            "enabled": enabled,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    func renameWidget(coupleId: String, widgetId: String, title: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.widgetDoc(coupleId: coupleId, widgetId: widgetId, db: client.db)

        try await client.set(ref, [
            "title": title,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    /// Replaces the entire config. (Simple + safe)
    func setConfig(coupleId: String, widgetId: String, config: WidgetConfig) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.widgetDoc(coupleId: coupleId, widgetId: widgetId, db: client.db)

        // Encode config to a Firestore-friendly dictionary using Firestore.Encoder
        let encoded = try Firestore.Encoder().encode(config)

        try await client.set(ref, [
            "config": encoded,
            "updatedAt": Date(),
            "updatedBy": uid
        ], merge: true)
    }

    // MARK: - Delete

    func deleteWidget(coupleId: String, widgetId: String) async throws {
        let ref = FirestorePaths.widgetDoc(coupleId: coupleId, widgetId: widgetId, db: client.db)
        try await ref.delete()
    }

    // MARK: - Fetch / Listen

    func fetchWidgets(coupleId: String, limit: Int = 50) async throws -> [Widget] {
        let query = FirestorePaths.widgetsCollection(coupleId: coupleId, db: client.db)
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return try await client.getMany(query, as: Widget.self)
    }

    @discardableResult
    func listenWidgets(
        coupleId: String,
        limit: Int = 50,
        onChange: @escaping @MainActor (Result<[Widget], Error>) -> Void
    ) -> ListenerRegistration {
        let query = FirestorePaths.widgetsCollection(coupleId: coupleId, db: client.db)
            .order(by: "updatedAt", descending: true)
            .limit(to: limit)

        return client.listenMany(query, as: Widget.self, onChange: onChange)
    }
}

