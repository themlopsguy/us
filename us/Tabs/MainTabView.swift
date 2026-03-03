//
//  MainTabView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI

struct MainTabView: View {
    enum Tab: Hashable {
        case timeline, goals, quiz, profile
    }

    @State private var selection: Tab = .timeline

    var body: some View {
        NavigationStack {
            TabView(selection: $selection) {
                
                TimelineTabView()
                    .tag(Tab.timeline)
                    .tabItem {
                        Label("Timeline", systemImage: "clock.arrow.circlepath")
                    }
                
                GoalsTabPlaceholderView()
                    .tag(Tab.goals)
                    .tabItem {
                        Label("Goals", systemImage: "target")
                    }
                
                QuizTabPlaceholderView()
                    .tag(Tab.quiz)
                    .tabItem {
                        Label("Quiz", systemImage: "sparkles")
                    }
                
                ProfileTabPlaceholderView()
                    .tag(Tab.profile)
                    .tabItem {
                        Label("Profile", systemImage: "person.crop.circle")
                    }
            }
        }
    }
}

// MARK: - Temporary placeholders (replace with real tabs later)

private struct GoalsTabPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView("Goals", systemImage: "target", description: Text("Goals tab UI coming next."))
                .navigationTitle("Goals")
        }
    }
}

private struct QuizTabPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView("Quiz", systemImage: "sparkles", description: Text("Quiz tab UI coming next."))
                .navigationTitle("Quiz")
        }
    }
}

private struct ProfileTabPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView("Profile", systemImage: "person.crop.circle", description: Text("Profile tab UI coming next."))
                .navigationTitle("Profile")
        }
    }
}

private struct MainTabPreviewHost: View {
    enum Scenario {
        case noCouple
        case emptyTimeline
        case timelineWithEvents
    }

    let scenario: Scenario

    // Stores
    @StateObject private var sessionStore: SessionStore
    @StateObject private var userProfileStore: UserProfileStore
    @StateObject private var coupleStore: CoupleStore
    @StateObject private var eventStore: EventStore

    init(scenario: Scenario) {
        self.scenario = scenario

        // ✅ preview-safe session
        let session = SessionStore.preview(userID: "preview-user")

        // ✅ preview-safe profile (you said you added shouldBind)
        let profile = UserProfileStore(sessionStore: session, shouldBind: false)

        // ✅ preview-safe couple + events (you said you added shouldBind + preview helpers)
        // Prefer your preview factories if you made them, otherwise use init(shouldBind: false)
        let couple: CoupleStore
        switch scenario {
        case .noCouple:
            couple = CoupleStore.previewNoCouple()
        case .emptyTimeline, .timelineWithEvents:
            couple = CoupleStore.previewWithCouple()
        }

        let events: EventStore
        switch scenario {
        case .noCouple:
            events = EventStore.previewEmpty(sessionStore: session, coupleStore: couple)
        case .emptyTimeline:
            events = EventStore.previewEmpty(sessionStore: session, coupleStore: couple)
        case .timelineWithEvents:
            events = EventStore.previewWithEvents(sessionStore: session, coupleStore: couple)
        }

        _sessionStore = StateObject(wrappedValue: session)
        _userProfileStore = StateObject(wrappedValue: profile)
        _coupleStore = StateObject(wrappedValue: couple)
        _eventStore = StateObject(wrappedValue: events)
    }

    var body: some View {
        MainTabView()
            .environmentObject(sessionStore)
            .environmentObject(userProfileStore)
            .environmentObject(coupleStore)
            .environmentObject(eventStore)
    }
}

// MARK: - MainTabView Previews

#Preview("Main Tabs — No Couple") {
    MainTabPreviewHost(scenario: .noCouple)
}

#Preview("Main Tabs — Empty Timeline") {
    MainTabPreviewHost(scenario: .emptyTimeline)
}

#Preview("Main Tabs — With Events") {
    MainTabPreviewHost(scenario: .timelineWithEvents)
}

