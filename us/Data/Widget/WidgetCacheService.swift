//
//  WidgetCacheService.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import UIKit

@MainActor
final class WidgetCacheService {

    static let shared = WidgetCacheService(
        contentService: WidgetContentService.shared
    )

    private let contentService: WidgetContentService

    /// Set this to your real app group identifier
    private let appGroupId = "group.com.yourcompany.us"

    /// Cache filenames
    private let payloadFilename = "widgets_cache.json"

    init(contentService: WidgetContentService) {
        self.contentService = contentService
    }

    // MARK: - Public

    /// Resolves all widgets, downloads media, and writes JSON + images to App Group container.
    func refreshWidgetCache(coupleId: String) async throws {
        guard let baseURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else {
            throw NSError(domain: "WidgetCacheService", code: 1, userInfo: [NSLocalizedDescriptionKey: "App Group container not available. Check App Group entitlement."])
        }

        // Resolve widget content from Firestore/Storage
        let resolved = await contentService.resolveAllWidgets(coupleId: coupleId)

        // Write media files + build cache payload items
        var items: [WidgetCacheItem] = []

        for widget in resolved {
            let cacheItem = try await cacheItem(for: widget, baseURL: baseURL)
            items.append(cacheItem)
        }

        let payload = WidgetCachePayload(
            generatedAt: Date(),
            coupleId: coupleId,
            widgets: items
        )

        try writeJSON(payload, to: baseURL.appendingPathComponent(payloadFilename))
    }

    // MARK: - Cache item builder

    private func cacheItem(for resolved: WidgetContentService.ResolvedWidget, baseURL: URL) async throws -> WidgetCacheItem {
        let id = resolved.id
        let type = resolved.type.rawValue

        switch resolved.content {
        case .quiz(let quiz):
            return WidgetCacheItem(
                id: id,
                type: type,
                title: resolved.title,
                enabled: resolved.enabled,
                content: .quiz(prompt: quiz.prompt)
            )

        case .goals(let goals):
            let goalItems = goals.items.map {
                WidgetCacheContent.GoalItem(
                    title: $0.title,
                    category: $0.category,
                    status: $0.status,
                    dueDate: $0.dueDate
                )
            }
            return WidgetCacheItem(
                id: id,
                type: type,
                title: resolved.title,
                enabled: resolved.enabled,
                content: .goals(items: goalItems)
            )

        case .photo(let media):
            let filename = "photo_\(id).jpg"
            try await downloadMedia(from: media.downloadURL, to: baseURL.appendingPathComponent(filename))
            return WidgetCacheItem(
                id: id,
                type: type,
                title: resolved.title,
                enabled: resolved.enabled,
                content: .media(localFilename: filename, caption: media.caption)
            )

        case .drawing(let media):
            let filename = "drawing_\(id).png"
            try await downloadMedia(from: media.downloadURL, to: baseURL.appendingPathComponent(filename))
            return WidgetCacheItem(
                id: id,
                type: type,
                title: resolved.title,
                enabled: resolved.enabled,
                content: .media(localFilename: filename, caption: media.caption)
            )

        case .empty(let reason):
            // For empty, we still cache an item so the widget can show a placeholder.
            return WidgetCacheItem(
                id: id,
                type: type,
                title: resolved.title,
                enabled: resolved.enabled,
                content: .quiz(prompt: reason) // simple placeholder; can add a dedicated "empty" kind later
            )
        }
    }

    // MARK: - IO helpers

    private func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(value)
        try data.write(to: url, options: [.atomic])
    }

    private func downloadMedia(from url: URL, to fileURL: URL) async throws {
        // Download bytes
        let (data, _) = try await URLSession.shared.data(from: url)
        try data.write(to: fileURL, options: [.atomic])
    }
}

