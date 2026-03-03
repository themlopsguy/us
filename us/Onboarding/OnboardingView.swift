//
//  OnboardingView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI

struct OnboardingView: View {
    //@StateObject private var vm = OnboardingViewModel()
    @State private var path: [OnboardingRoute] = []
    @State private var isShowingPaywall = true
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var userProfileStore: UserProfileStore
    
    private var onboardingProgress: Double {
        // Intro screen = no route pushed yet
        let currentRoute = path.last

        // Ordered list of steps that count toward progress
        let steps: [OnboardingRoute] = [
        ]

        let total = steps.count

        // Intro is 0%
        guard let currentRoute else { return 0 }

        // Find index (1-based so first step isn't 0)
        if let idx = steps.firstIndex(of: currentRoute) {
            return Double(idx + 1) / Double(total)
        } else {
            return 0
        }
    }


    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Theme.Backgrounds.solid
                    .ignoresSafeArea()
                
//                IntroOnboardingView {
//                    path.append(.gender)
//                }
            }
            .navigationDestination(for: OnboardingRoute.self) { route in
                ZStack {
                    Theme.Backgrounds.solid
                        .ignoresSafeArea()
                    
//                    switch route {
//                    case .gender:
//                        GenderOnboardingView { gender in
//                            vm.gender = gender
//                            
//                            Task {
//                                do {
//                                    try await OnboardingRepository.shared.updateGender(gender.rawValue)
//                                    path.append(.age)   // ✅ go to metrics instead of ending onboarding
//                                } catch {
//                                    print("Failed to save gender:", error)
//                                }
//                            }
//                        }
//                    }
                        
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)                 // ✅ prevents a nav bar background layer
        .toolbarBackground(.hidden, for: .navigationBar)
//        .safeAreaInset(edge: .top) {
//            OnboardingProgressBar(progress: onboardingProgress)
//                .padding(.horizontal, 86)
//                .padding(.top, 10)
//                .padding(.bottom, 6)
//        }
    }
}

enum OnboardingRoute: Hashable {
    case gender
    case age
    case height
    case weight
    case strengthMotivation
    case bodyFatMethod
    case activityLevel
    case strengthTrainingStatus
    case foodMotivation
    case processedFood
    case eatingOut
    case youCanDoIt
    case yourPlan
}






struct NextOnboardingPlaceholderView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Next onboarding screen goes here")
                .font(.title2.bold())
            Text("We’ve captured your Ascension date.")
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    OnboardingView()
}
