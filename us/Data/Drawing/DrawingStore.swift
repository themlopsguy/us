//
//  DrawingStore.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class DrawingStore: ObservableObject {

    @Published private(set) var drawings: [Drawing] = []
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil

    private let sessionStore: SessionStore
    private let coupleStore: CoupleStore
    private let repo: DrawingRepository
    private let firestore = FirestoreClient()

    private var cancellables = Set<AnyCancellable>()
    private var lastCoupleId: String? = nil
    private nonisolated(unsafe) var listener: ListenerRegistration?

    init(sessionStore: SessionStore, coupleStore: CoupleStore, repo: DrawingRepository = .shared) {
        self.sessionStore = sessionStore
        self.coupleStore = coupleStore
        self.repo = repo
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
            .drawingsCollection(coupleId: coupleId, db: firestore.db)
            .order(by: "createdAt", descending: true)
            .limit(to: 300)

        listener = query.addSnapshotListener { [weak self] snap, err in
            Task { @MainActor in
                guard let self else { return }
                if let err {
                    self.errorMessage = err.localizedDescription
                    self.isLoading = false
                    return
                }
                guard let snap else {
                    self.drawings = []
                    self.isLoading = false
                    return
                }
                do {
                    self.drawings = try snap.documents.map { doc in
                        var d = try doc.data(as: Drawing.self)
                        d.id = doc.documentID
                        return d
                    }
                    self.isLoading = false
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
        drawings = []
        lastCoupleId = nil
        isLoading = false
        errorMessage = nil
    }

    // MARK: - Actions

    func add(imageData: Data, caption: String = "") async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { _ = try await repo.addDrawing(coupleId: coupleId, imageData: imageData, caption: caption) }
        catch { errorMessage = error.localizedDescription }
    }

    func setFeatured(drawingId: String, featured: Bool) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.setFeatured(coupleId: coupleId, drawingId: drawingId, isFeatured: featured) }
        catch { errorMessage = error.localizedDescription }
    }

    func delete(drawingId: String) async {
        guard let coupleId = coupleStore.coupleId else { return }
        do { try await repo.deleteDrawing(coupleId: coupleId, drawingId: drawingId) }
        catch { errorMessage = error.localizedDescription }
    }
}

