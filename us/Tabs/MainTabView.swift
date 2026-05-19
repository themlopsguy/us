//
//  MainTabView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI

struct MainTabView: View {
    enum Tab: Hashable {
        case timeline, goals, games, profile
    }

    @State private var selection: Tab = .timeline
    @State private var path = NavigationPath()
    @State private var isShowingJoinCoupleSheet = false

    @EnvironmentObject private var eventStore: EventStore
    @EnvironmentObject private var coupleStore: CoupleStore

    @ObservedObject private var quizDeepLink = QuizDeepLinkRouter.shared

    var body: some View {
        NavigationStack(path: $path) {
            TabView(selection: $selection) {
                
                TimelineTabView(path: $path)
                    .tag(Tab.timeline)
                    .tabItem {
                        Label("Timeline", systemImage: "clock.arrow.circlepath")
                    }
                
                GoalsTabView()
                    .tag(Tab.goals)
                    .tabItem {
                        Label("Goals", systemImage: "target")
                    }
                
                GamesTabView()
                    .tag(Tab.games)
                    .tabItem {
                        Label("Games", systemImage: "sparkles")
                    }
                
                ProfileTabPlaceholderView()
                    .tag(Tab.profile)
                    .tabItem {
                        Label("Profile", systemImage: "person.crop.circle")
                    }
            }
            .toolbarBackground(.hidden, for: .tabBar)
            .frame(maxHeight: .infinity)
            // Whenever a quiz push notification is tapped, jump to the
            // Games tab (which contains the Quiz section). The lower-level
            // views read the same router state and finish the navigation.
            .onChange(of: quizDeepLink.pendingTarget, initial: true) { _, target in
                if target != nil {
                    selection = .games
                }
            }
            .navigationDestination(for: TimelineRoute.self) { route in
                switch route {
                case .createEvent:
                    CreateEventView()
                case .event(let id):
                    if let event = eventStore.event(withId: id) {
                        EventView(event: event)
                    } else {
                        ContentUnavailableView(
                            "Event not found",
                            systemImage: "exclamationmark.triangle",
                            description: Text("This event may have been deleted or hasn’t loaded yet.")
                        )
                    }
                case .editEvent(let id):
                    if let event = eventStore.event(withId: id) {
                        EditEventView(event: event)
                    } else {
                        ContentUnavailableView(
                            "Event not found",
                            systemImage: "exclamationmark.triangle",
                            description: Text("This event may have been deleted or hasn’t loaded yet.")
                        )
                    }
                }
                
            }
            .overlay(alignment: .top) {
                if !coupleStore.isInCouple {
                    HStack {
                        Button {
                            isShowingJoinCoupleSheet = true
                        } label: {
                            Image(systemName: "person.2.badge.plus")
                                .modifier(Theme.Typography.HeadlineStyle())
                                .foregroundStyle(Theme.Colors.dark)
                                .frame(width: 49, height: 49)
                                .glassEffect()
                        }

                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.top, 18)
                }
            }
            .sheet(isPresented: $isShowingJoinCoupleSheet) {
                JoinCoupleSheet()
            }
        }
    }
}

// MARK: - Temporary placeholders (replace with real tabs later)

private struct ProfileTabPlaceholderView: View {
    var body: some View {
        ContentUnavailableView("Profile", systemImage: "person.crop.circle", description: Text("Profile tab UI coming next."))
            .navigationTitle("Profile")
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
    @StateObject private var goalStore: GoalStore
    @StateObject private var coupleGameSessionStore: CoupleGameSessionStore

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
        
        let goals = GoalStore(sessionStore: session, coupleStore: couple)
        let coupleGameSessions = CoupleGameSessionStore(sessionStore: session, coupleStore: couple)

        _sessionStore = StateObject(wrappedValue: session)
        _userProfileStore = StateObject(wrappedValue: profile)
        _coupleStore = StateObject(wrappedValue: couple)
        _eventStore = StateObject(wrappedValue: events)
        _goalStore = StateObject(wrappedValue: goals)
        _coupleGameSessionStore = StateObject(wrappedValue: coupleGameSessions)
    }

    var body: some View {
        MainTabView()
            .environmentObject(sessionStore)
            .environmentObject(userProfileStore)
            .environmentObject(coupleStore)
            .environmentObject(eventStore)
            .environmentObject(goalStore)
            .environmentObject(coupleGameSessionStore)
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

