//
//  WidgetContentService.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import FirebaseFirestore

@MainActor
final class WidgetContentService {

    static let shared = WidgetContentService(
        firestore: FirestoreClient(),
        storage: StorageClient.shared
    )

    private let firestore: FirestoreClient
    private let storage: StorageClient

    init(firestore: FirestoreClient, storage: StorageClient) {
        self.firestore = firestore
        self.storage = storage
    }

    // MARK: - Output Types

    struct ResolvedWidget: Identifiable {
        let id: String
        let type: Widget.WidgetType
        let title: String
        let enabled: Bool
        let content: WidgetContent
    }

    enum WidgetContent {
        case quiz(QuizContent)
        case photo(MediaContent)
        case drawing(MediaContent)
        case goals(GoalsContent)
        case empty(reason: String)
    }

    struct QuizContent {
        let questionId: String
        let prompt: String
        /// Optional – useful if you later filter/sort by category
        let category: String?
    }

    struct MediaContent {
        let itemId: String
        let caption: String
        let isFeatured: Bool
        let downloadURL: URL
        let storagePath: String
    }

    struct GoalsContent {
        struct Item: Identifiable {
            let id: String
            let title: String
            let category: String
            let status: String
            let dueDate: Date?
        }
        let items: [Item]
    }

    // MARK: - Public API

    /// Resolve a single widget into display-ready content.
    func resolve(widget: Widget, widgetId: String, coupleId: String) async -> ResolvedWidget {
        if widget.enabled == false {
            return ResolvedWidget(
                id: widgetId,
                type: widget.type,
                title: widget.title,
                enabled: false,
                content: .empty(reason: "Disabled")
            )
        }

        do {
            switch widget.config {
            case .quiz(let cfg):
                let quiz = try await resolveQuiz(coupleId: coupleId, config: cfg)
                return .init(id: widgetId, type: .quiz, title: widget.title, enabled: true, content: .quiz(quiz))

            case .photo(let cfg):
                let media = try await resolvePhoto(coupleId: coupleId, config: cfg)
                return .init(id: widgetId, type: .photo, title: widget.title, enabled: true, content: .photo(media))

            case .drawing(let cfg):
                let media = try await resolveDrawing(coupleId: coupleId, config: cfg)
                return .init(id: widgetId, type: .drawing, title: widget.title, enabled: true, content: .drawing(media))

            case .goals(let cfg):
                let goals = try await resolveGoals(coupleId: coupleId, config: cfg)
                return .init(id: widgetId, type: .goals, title: widget.title, enabled: true, content: .goals(goals))
            }
        } catch {
            return ResolvedWidget(
                id: widgetId,
                type: widget.type,
                title: widget.title,
                enabled: true,
                content: .empty(reason: error.localizedDescription)
            )
        }
    }

    /// Resolve all widgets for a couple (useful for your dashboard/widget preview screen).
    /// This fetches widgets, then resolves each (in parallel).
    func resolveAllWidgets(coupleId: String, limit: Int = 50) async -> [ResolvedWidget] {
        do {
            let widgetsQuery = FirestorePaths.widgetsCollection(coupleId: coupleId, db: firestore.db)
                .order(by: "updatedAt", descending: true)
                .limit(to: limit)

            // Fetch raw widgets
            let widgets = try await firestore.getMany(widgetsQuery, as: Widget.self)

            // Resolve in parallel
            return await withTaskGroup(of: ResolvedWidget.self) { group in
                for (idx, widget) in widgets.enumerated() {
                    let widgetId = widget.id ?? "widget-\(idx)"
                    group.addTask { [weak self] in
                        guard let self else {
                            return ResolvedWidget(
                                id: widgetId,
                                type: widget.type,
                                title: widget.title,
                                enabled: widget.enabled,
                                content: .empty(reason: "Service unavailable")
                            )
                        }
                        return await self.resolve(widget: widget, widgetId: widgetId, coupleId: coupleId)
                    }
                }

                var resolved: [ResolvedWidget] = []
                for await item in group {
                    resolved.append(item)
                }

                // keep deterministic ordering matching fetched order
                // (best-effort since ids may be missing if you’re not using @DocumentID yet)
                return resolved
            }
        } catch {
            return [
                ResolvedWidget(
                    id: "error",
                    type: .goals,
                    title: "Widgets",
                    enabled: true,
                    content: .empty(reason: error.localizedDescription)
                )
            ]
        }
    }

    // MARK: - QUIZ

    /// Resolves a quiz widget against the bundled `QuizCatalog`. No Firestore
    /// reads — the catalog is shipped with the app.
    ///
    /// Modes:
    ///   - `.fixed`  — `questionId` is expected to be `"{quizId}:{questionId}"`;
    ///                 on parse failure, falls back to the daily rotation.
    ///   - `.current` — deterministic daily pick across the whole catalog,
    ///                  so both partners see the same question on the same day.
    private func resolveQuiz(coupleId: String, config: QuizWidgetConfig) async throws -> QuizContent {
        if config.mode == .fixed,
           let raw = config.questionId,
           let resolved = Self.resolveFixedQuestion(from: raw) {
            return resolved
        }
        return try Self.dailyQuizContent(coupleId: coupleId)
    }

    private static func resolveFixedQuestion(from raw: String) -> QuizContent? {
        let parts = raw.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: true)
        guard parts.count == 2 else { return nil }
        let quizId = String(parts[0])
        let questionId = String(parts[1])

        guard let quiz = QuizCatalog.shared.quiz(id: quizId),
              let question = quiz.questions.first(where: { $0.id == questionId }) else {
            return nil
        }

        return QuizContent(
            questionId: "\(quizId):\(questionId)",
            prompt: question.prompt,
            category: quiz.category.rawValue
        )
    }

    private static func dailyQuizContent(coupleId: String) throws -> QuizContent {
        let flatQuestions: [(quizId: String, question: QuizQuestion, category: QuizCategory)] =
            QuizCatalog.shared.allQuizzes.flatMap { quiz in
                quiz.questions.map { (quiz.id, $0, quiz.category) }
            }

        guard !flatQuestions.isEmpty else {
            throw NSError(
                domain: "WidgetContentService",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "No quiz questions available"]
            )
        }

        // Deterministic index from day-of-epoch + a stable hash of coupleId.
        let dayIndex = Int(Date().timeIntervalSince1970 / 86_400)
        let coupleSalt = coupleId.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        let index = abs(dayIndex &+ coupleSalt) % flatQuestions.count
        let pick = flatQuestions[index]

        return QuizContent(
            questionId: "\(pick.quizId):\(pick.question.id)",
            prompt: pick.question.prompt,
            category: pick.category.rawValue
        )
    }

    // MARK: - PHOTO

    private func resolvePhoto(coupleId: String, config: PhotoWidgetConfig) async throws -> MediaContent {
        let (photoId, photo) = try await pickPhotoDoc(coupleId: coupleId, mode: config.mode, featuredRef: config.photoRef)
        let url = try await storage.downloadURL(forPath: photo.storagePath)

        return MediaContent(
            itemId: photoId,
            caption: photo.caption,
            isFeatured: photo.isFeatured,
            downloadURL: url,
            storagePath: photo.storagePath
        )
    }

    private func pickPhotoDoc(coupleId: String, mode: PhotoWidgetConfig.Mode, featuredRef: String?) async throws -> (String, Photo) {
        let col = FirestorePaths.photosCollection(coupleId: coupleId, db: firestore.db)

        switch mode {
        case .featured:
            // If widget config points to a specific Storage path, use that if you want,
            // but we still need the doc. For v1, we’ll just pick the newest featured doc.
            let query = col
                .whereField("isFeatured", isEqualTo: true)
                .order(by: "updatedAt", descending: true)
                .limit(to: 1)

            let docs = try await query.getDocuments()
            guard let doc = docs.documents.first else {
                throw NSError(domain: "WidgetContentService", code: 10, userInfo: [NSLocalizedDescriptionKey: "No featured photos found"])
            }
            let photo = try doc.data(as: Photo.self)
            return (doc.documentID, photo)

        case .latest:
            let query = col.order(by: "createdAt", descending: true).limit(to: 1)
            let docs = try await query.getDocuments()
            guard let doc = docs.documents.first else {
                throw NSError(domain: "WidgetContentService", code: 11, userInfo: [NSLocalizedDescriptionKey: "No photos found"])
            }
            let photo = try doc.data(as: Photo.self)
            return (doc.documentID, photo)
        }
    }

    // MARK: - DRAWING

    private func resolveDrawing(coupleId: String, config: DrawingWidgetConfig) async throws -> MediaContent {
        let (drawingId, drawing) = try await pickDrawingDoc(coupleId: coupleId, mode: config.mode, featuredRef: config.drawingRef)
        let url = try await storage.downloadURL(forPath: drawing.storagePath)

        return MediaContent(
            itemId: drawingId,
            caption: drawing.caption,
            isFeatured: drawing.isFeatured,
            downloadURL: url,
            storagePath: drawing.storagePath
        )
    }

    private func pickDrawingDoc(coupleId: String, mode: DrawingWidgetConfig.Mode, featuredRef: String?) async throws -> (String, Drawing) {
        let col = FirestorePaths.drawingsCollection(coupleId: coupleId, db: firestore.db)

        switch mode {
        case .featured:
            let query = col
                .whereField("isFeatured", isEqualTo: true)
                .order(by: "updatedAt", descending: true)
                .limit(to: 1)

            let docs = try await query.getDocuments()
            guard let doc = docs.documents.first else {
                throw NSError(domain: "WidgetContentService", code: 20, userInfo: [NSLocalizedDescriptionKey: "No featured drawings found"])
            }
            let drawing = try doc.data(as: Drawing.self)
            return (doc.documentID, drawing)

        case .latest:
            let query = col.order(by: "createdAt", descending: true).limit(to: 1)
            let docs = try await query.getDocuments()
            guard let doc = docs.documents.first else {
                throw NSError(domain: "WidgetContentService", code: 21, userInfo: [NSLocalizedDescriptionKey: "No drawings found"])
            }
            let drawing = try doc.data(as: Drawing.self)
            return (doc.documentID, drawing)
        }
    }

    // MARK: - GOALS

    private func resolveGoals(coupleId: String, config: GoalsWidgetConfig) async throws -> GoalsContent {

        var query: Query = FirestorePaths.goalCardsCollection(
            coupleId: coupleId,
            db: firestore.db
        )
        .order(by: "updatedAt", descending: true)
        .limit(to: max(1, config.limit))

        let cards = try await firestore.getMany(query, as: GoalCard.self)

        // Flatten card items
        var allItems: [(GoalCard, GoalItem)] = []

        for card in cards {
            for item in card.items {
                allItems.append((card, item))
            }
        }

        // Apply status filter
        switch config.filter {
        case .open:
            allItems = allItems.filter { $0.1.status == .open }
        case .done:
            allItems = allItems.filter { $0.1.status == .done }
        case .all:
            break
        }

        // Limit results
        let limited = allItems.prefix(max(1, config.limit))

        let items: [GoalsContent.Item] = limited.enumerated().map { idx, pair in
            let (card, item) = pair

            return GoalsContent.Item(
                id: item.id,
                title: item.title,
                category: card.title, // using card title as grouping/category
                status: item.status.rawValue,
                dueDate: item.dueDate
            )
        }

        return GoalsContent(items: items)
    }
}

