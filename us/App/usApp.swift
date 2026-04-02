//
//  usApp.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI
import CoreData
import FirebaseAuth
import Combine
import FirebaseMessaging

@main
struct usApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @StateObject private var sessionStore: SessionStore
    @StateObject private var userProfileStore: UserProfileStore
    @StateObject private var coupleStore: CoupleStore
    @StateObject private var eventsStore: EventStore
    @StateObject private var goalsStore: GoalStore
    @StateObject private var widgetsStore: WidgetStore
    @StateObject private var photosStore: PhotoStore
    @StateObject private var drawingsStore: DrawingStore
    @StateObject private var quizBankStore: QuizBankStore
    @StateObject private var coupleQuizStore: CoupleQuizStore
    @StateObject private var coupleGameSessionStore: CoupleGameSessionStore
    @StateObject private var appState: AppState
    
    
    init() {
        FirebaseBootstrapper.configureIfNeeded()
        
//                #if DEBUG
                //try? Auth.auth().signOut()
////                Task {
////                    await ExerciseSeedService.seedAllExercises(ExerciseSeeds.all)
////                }
//                #endif
        
        let session = SessionStore()
        let profileStore = UserProfileStore(sessionStore: session)
        let couple = CoupleStore(sessionStore: session, userProfileStore: profileStore)

        let events = EventStore(sessionStore: session, coupleStore: couple)

        let goals = GoalStore(sessionStore: session, coupleStore: couple)
        let widgets = WidgetStore(sessionStore: session, coupleStore: couple)
        let photos = PhotoStore(sessionStore: session, coupleStore: couple)
        let drawings = DrawingStore(sessionStore: session, coupleStore: couple)

        let quizBank = QuizBankStore(sessionStore: session)
        let coupleQuiz = CoupleQuizStore(sessionStore: session, coupleStore: couple)
        let coupleGameSessions = CoupleGameSessionStore(sessionStore: session, coupleStore: couple)

        let appState = AppState(
            sessionStore: session,
            userProfileStore: profileStore
        )
        
        _sessionStore = StateObject(wrappedValue: session)
        _userProfileStore = StateObject(wrappedValue: profileStore)
        _coupleStore = StateObject(wrappedValue: couple)

        _eventsStore = StateObject(wrappedValue: events)
        _goalsStore = StateObject(wrappedValue: goals)
        _widgetsStore = StateObject(wrappedValue: widgets)
        _photosStore = StateObject(wrappedValue: photos)
        _drawingsStore = StateObject(wrappedValue: drawings)

        _quizBankStore = StateObject(wrappedValue: quizBank)
        _coupleQuizStore = StateObject(wrappedValue: coupleQuiz)
        _coupleGameSessionStore = StateObject(wrappedValue: coupleGameSessions)
        _appState = StateObject(wrappedValue: appState)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .installThemeDeviceTier()
                .environmentObject(userProfileStore)
                .environmentObject(coupleStore)
                .environmentObject(appState)
                .environmentObject(sessionStore)
                .environmentObject(eventsStore)
                .environmentObject(goalsStore)
                .environmentObject(widgetsStore)
                .environmentObject(photosStore)
                .environmentObject(drawingsStore)
                .environmentObject(quizBankStore)
                .environmentObject(coupleQuizStore)
                .environmentObject(coupleGameSessionStore)
                .onReceive(sessionStore.$userID.removeDuplicates()) { uid in
                    guard uid != nil else { return }
                    NotificationManager.shared.requestPermissionAndRegister()
                    Task {
                        await NotificationManager.shared.saveFCMTokenIfAvailable()
                    }
                }
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
        print("[AppDelegate] APNs token set on Messaging")
    }

    private var isDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("[AppDelegate] APNs registration failed: \(error)")
    }
}
