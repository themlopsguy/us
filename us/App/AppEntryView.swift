//
//  AppEntryView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI

struct AppEntryView: View {
    @EnvironmentObject private var userProfileStore: UserProfileStore
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            // Signed in already — just wait for profile load.
            if userProfileStore.isLoading && userProfileStore.profile == nil {
                ProgressView()
            } else if userProfileStore.profile == nil {
                ProgressView()
//            } else if appState.needsOnboarding {
//                OnboardingView()
            } else {
                MainTabView()
            }
        }
        .fullScreenCover(isPresented: $appState.isShowingPaywall) {
            PaywallView(isPresented: $appState.isShowingPaywall)
        }
    }
}

