//
//  AppState.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var isLoading = true
    @Published var isShowingPaywall: Bool = false

    // ✅ Single source of truth
    @Published private(set) var sessionStore: SessionStore
    @Published private(set) var userProfileStore: UserProfileStore
    
    init(sessionStore: SessionStore, userProfileStore: UserProfileStore) {
        self.sessionStore = sessionStore
        self.userProfileStore = userProfileStore
    }

    var profile: UserProfile? {
        userProfileStore.profile
    }

    var needsOnboarding: Bool {
        profile?.onboardingCompleted != true
    }
}
