//
//  UserProfileStore.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class UserProfileStore: ObservableObject {
    
    /// Auth state (single source of truth for "signed in vs signed out")
    @Published private(set) var profile: UserProfile? = nil
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var errorMessage: String? = nil
    
    private let userProfileRepository: UserProfileRepository
    private let firestoreClient = FirestoreClient()
    
    private var lastLoadedUID: String? = nil
    private nonisolated(unsafe) var profileListener: ListenerRegistration?
    
    private let sessionStore: SessionStore
    private var cancellables = Set<AnyCancellable>()
    
    
    init(
        sessionStore: SessionStore,
        userProfileRepository: UserProfileRepository? = nil,
        shouldBind: Bool = true
    ) {
        self.sessionStore = sessionStore
        self.userProfileRepository = userProfileRepository ?? .shared

        if shouldBind {
            bindToSession()
        }
    }
    
    deinit {
        stopProfileListener()
    }
    
    // MARK: - Session binding (single auth source of truth lives in SessionStore)
    
    private func bindToSession() {
        sessionStore.$userID
            .removeDuplicates()
            .sink { [weak self] uid in
                guard let self else { return }
                self.handleAuthChange(userID: uid)
            }
            .store(in: &cancellables)
    }
    
    private func handleAuthChange(userID uid: String?) {
        // If signed out -> clear everything
        guard let uid else {
            stopProfileListener()
            profile = nil
            lastLoadedUID = nil
            errorMessage = nil
            isLoading = false
            return
        }
        
        // If same user already loaded/listening, do nothing
        if lastLoadedUID == uid, profileListener != nil { return }
        
        // New sign-in or new user
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await userProfileRepository.ensureExists()
                await MainActor.run {
                    startProfileListener(uid: uid)
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    // MARK: - Profile Listener
    
    private func startProfileListener(uid: String) {
        stopProfileListener()
        
        let ref = FirestorePaths.userDoc(uid: uid, db: firestoreClient.db)
        profileListener = firestoreClient.listen(ref, as: UserProfile.self) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let profile):
                self.profile = profile
                self.lastLoadedUID = uid
            case .failure(let error):
                self.errorMessage = error.localizedDescription
            }
        }
    }
    
    private nonisolated func stopProfileListener() {
        profileListener?.remove()
        profileListener = nil
    }
    
}
