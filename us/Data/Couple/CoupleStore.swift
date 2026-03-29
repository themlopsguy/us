//
//  CoupleStore.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import Combine
import FirebaseFirestore
import UIKit

@MainActor
final class CoupleStore: ObservableObject {

    @Published private(set) var couple: Couple? = nil
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil
    @Published private(set) var shareableInviteCode: String?

    private let firestoreClient = FirestoreClient()
    private let repo: CoupleRepository
    private let storage: StorageClient

    private let sessionStore: SessionStore
    private let userProfileStore: UserProfileStore

    private var cancellables = Set<AnyCancellable>()

    private var lastLoadedCoupleId: String? = nil
    private nonisolated(unsafe) var coupleListener: ListenerRegistration?

    init(
        sessionStore: SessionStore,
        userProfileStore: UserProfileStore,
        shouldBind: Bool = true,
        repo: CoupleRepository = .shared,
        storage: StorageClient = .shared
    ) {
        self.sessionStore = sessionStore
        self.userProfileStore = userProfileStore
        self.repo = repo
        self.storage = storage

        if shouldBind {
            bind()
        }
    }

    deinit {
        stopCoupleListener()
    }

    // MARK: - Public helpers

    var coupleId: String? { lastLoadedCoupleId }
    var beginningThumbnailRef: String? { couple?.beginningThumbnailRef }
    var beginningThumbnailURL: String? { couple?.beginningThumbnailURL }

    var hasCoupleContainer: Bool {
        (userProfileStore.profile?.coupleId?.isEmpty == false)
    }

    var isInCouple: Bool {
        couple?.isLinked == true
    }

    var isSoloPendingCouple: Bool {
        couple?.isSoloPending == true
    }

    func partnerUID(currentUID: String?) -> String? {
        guard let currentUID, let members = couple?.members else { return nil }
        return members.first(where: { $0 != currentUID })
    }

    // MARK: - Binding

    private func bind() {
        // If auth changes, clear everything on sign-out.
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                if uid == nil {
                    self.stopCoupleListener()
                    self.couple = nil
                    self.lastLoadedCoupleId = nil
                    self.shareableInviteCode = nil
                    self.errorMessage = nil
                    self.isLoading = false
                }
            }
            .store(in: &cancellables)

        // When the user's coupleId changes, start/stop listener.
        userProfileStore.$profile
            .map { $0?.coupleId }
            .removeDuplicates()
            .sink { [weak self] coupleId in
                guard let self else { return }
                self.handleCoupleIdChange(coupleId)
            }
            .store(in: &cancellables)
    }

    private func handleCoupleIdChange(_ coupleId: String?) {
        let trimmed = coupleId?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = (trimmed?.isEmpty == true) ? nil : trimmed

        // If user has no couple yet, that's valid — clear couple state.
        guard let normalized else {
            stopCoupleListener()
            couple = nil
            lastLoadedCoupleId = nil
            shareableInviteCode = nil
            errorMessage = nil
            isLoading = false
            return
        }

        // Already listening to this couple.
        if lastLoadedCoupleId == normalized, coupleListener != nil { return }

        isLoading = true
        errorMessage = nil
        startCoupleListener(coupleId: normalized)
    }

    // MARK: - Listener

    private func startCoupleListener(coupleId: String) {
        stopCoupleListener()

        let ref = FirestorePaths.coupleDoc(coupleId: coupleId, db: firestoreClient.db)
        coupleListener = firestoreClient.listen(ref, as: Couple.self) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let couple):
                self.lastLoadedCoupleId = coupleId   // ✅ set first
                self.couple = couple                 // ✅ then publish
                self.isLoading = false
            case .failure(let error):
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }

    private nonisolated func stopCoupleListener() {
        coupleListener?.remove()
        coupleListener = nil
    }
    
    static func previewNoCouple() -> CoupleStore {
        let session = SessionStore.preview(userID: "preview-user")
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)

        let store = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)
        store.couple = nil
        store.lastLoadedCoupleId = nil
        store.isLoading = false
        store.errorMessage = nil
        return store
    }

    static func previewWithCouple(
        coupleId: String = "preview-couple",
        relationshipStartDate: Date? = Calendar.current.date(from: DateComponents(year: 2012, month: 9, day: 29))
    ) -> CoupleStore {
        let session = SessionStore.preview(userID: "preview-user")
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)

        let store = CoupleStore(sessionStore: session, userProfileStore: profile, shouldBind: false)

        store.lastLoadedCoupleId = coupleId
        store.couple = Couple(
            createdAt: .now,
            createdBy: "preview-user",
            members: ["preview-user", "preview-partner"],
            memberCount: 2,
            status: .active,
            relationshipStartDate: relationshipStartDate,
            title: "Grant & Partner",
            beginningThumbnailRef: nil
        )

        store.isLoading = false
        store.errorMessage = nil
        return store
    }

    
    // MARK: - Actions
    
    func loadShareableInviteCode() async {
        do {
            shareableInviteCode = try await repo.fetchShareableInviteCode()
        } catch {
            shareableInviteCode = nil
            errorMessage = error.localizedDescription
        }
    }
    
    func joinCouple(withCode code: String) async throws {
        _ = try await repo.joinCouple(withCode: code)
        shareableInviteCode = nil
    }

    // MARK: - Beginning Thumbnail

    /// Uploads (and overwrites) the couple's "Our beginning" thumbnail.
    /// - Uploads to a fixed Storage path: couples/{coupleId}/beginning_thumb.jpg
    /// - Writes that ref to Firestore: beginningThumbnailRef
    func uploadBeginningThumbnail(from pickedData: Data) async {
        guard let coupleId = coupleId else {
            errorMessage = "No coupleId available."
            return
        }
        
        print(pickedData)

        // 1) Decode
        guard let uiImage = UIImage(data: pickedData) else {
            errorMessage = "Could not read selected image."
            return
        }
        
        print("UI IMAGE SUCCESSFUL: \(uiImage)")

        // 2) Downsample + crop (tune these numbers later if needed)
        let maxDimension: CGFloat = 1200
        let targetAspect: CGFloat = 4.0 / 5.0 // portrait-ish; good general default

        guard
            let resized = uiImage.resized(maxDimension: maxDimension),
            let cropped = resized.centerCropped(toAspect: targetAspect),
            let jpg = cropped.jpegData(compressionQuality: 0.82)
        else {
            errorMessage = "Could not process image."
            return
        }
        
        print("DOWNSAMPLE SUCCESSFUL: \(jpg)")

        // 3) Upload to fixed path (overwrite)
        let path = "couples/\(coupleId)/beginning_thumb.jpg"

        do {
            try await storage.upload(data: jpg, toPath: path, contentType: "image/jpeg")
            print("STORAGE UPLOAD SUCCESSFUL")

            // 4) Save ref and url on couple doc
            let downloadURL = try await storage.downloadURL(forPath: path)

            try await repo.setBeginningThumbnail(
                coupleId: coupleId,
                ref: path,
                url: downloadURL.absoluteString
            )
            print("REFRENCE UPLOAD SUCCESSFUL")
        } catch {
            errorMessage = error.localizedDescription
        }
    }

}
