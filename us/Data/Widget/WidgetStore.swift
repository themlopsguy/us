//
//  WidgetStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class WidgetStore: ObservableObject {

    @Published private(set) var widgets: [Widget] = []
    @Published private(set) var resolved: [WidgetContentService.ResolvedWidget] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let widgetRepo: WidgetRepository
    private let resolver: WidgetContentService
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        coupleStore: CoupleStore,
        widgetRepo: WidgetRepository = .shared,
        resolver: WidgetContentService = .shared
    ) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.widgetRepo = widgetRepo
        self.resolver = resolver
        bind()
    }

    deinit { stop() }

    private func bind() {
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil { self.reset() }
            }
            .store(in: &cancellables)

        coupleStore.$couple
            .map { _ in self.coupleStore.coupleId }
            .removeDuplicates()
            .sink { [weak self] coupleId in
                guard let self else { return }
                self.handleCoupleChange(coupleId)
            }
            .store(in: &cancellables)
    }

    private func handleCoupleChange(_ coupleId: String?) {
        let normalized = coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let cid = normalized, !cid.isEmpty else {
            reset()
            return
        }
        if lastCoupleId == cid, listener != nil { return }

        isLoading = true
        errorMessage = nil
        startListening(coupleId: cid)
    }

    private func startListening(coupleId: String) {
        stop()
        lastCoupleId = coupleId

        let query = FirestorePaths
            .widgetsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "updatedAt", descending: true)
            .limit(to: 100)

        listener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }
                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }
                guard let snap else {
                    self.widgets = []
                    self.resolved = []
                    self.isLoading = false
                    return
                }
                do {
                    self.widgets = try snap.documents.map { doc in
                        var w = try doc.data(as: Widget.self)
                        w.id = doc.documentID
                        return w
                    }
                    self.isLoading = false

                    // Resolve previews for dashboard/widget config UI
                    if let cid = self.coupleStore.coupleId {
                        self.resolved = await self.resolver.resolveAllWidgets(coupleId: cid)
                    }
                } catch {
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    private nonisolated func stop() {
        listener?.remove()
        listener = nil
    }

    private func reset() {
        stop()
        widgets = []
        resolved = []
        lastCoupleId = nil
        isLoading = false
        errorMessage = nil
    }

    // MARK: - Actions

    func seedDefaultsIfNeeded() async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await widgetRepo.seedDefaultWidgetsIfMissing(coupleId: coupleId) }
        catch { errorMessage = error.localizedDescription }
    }

    func setEnabled(widgetId: String, enabled: Bool) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await widgetRepo.setEnabled(coupleId: coupleId, widgetId: widgetId, enabled: enabled) }
        catch { errorMessage = error.localizedDescription }
    }

    func rename(widgetId: String, title: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await widgetRepo.renameWidget(coupleId: coupleId, widgetId: widgetId, title: title) }
        catch { errorMessage = error.localizedDescription }
    }

    func setConfig(widgetId: String, config: WidgetConfig) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await widgetRepo.setConfig(coupleId: coupleId, widgetId: widgetId, config: config) }
        catch { errorMessage = error.localizedDescription }
    }
}

