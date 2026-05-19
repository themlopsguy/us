//
//  NotificationManager.swift
//  us
//
//  Created by Grant Rosario on 3/30/26.
//

import Foundation
import UIKit
import UserNotifications
import FirebaseMessaging
import Combine

/// Singleton that handles push notification permission, FCM token registration,
/// and writing the token to the user's Firestore profile.
@MainActor
final class NotificationManager: NSObject, ObservableObject {

    static let shared = NotificationManager()

    @Published private(set) var fcmToken: String?

    private let profileRepo: UserProfileRepository
    private var hasRegistered = false

    private override init() {
        self.profileRepo = .shared
        super.init()
        Messaging.messaging().delegate = self
        UNUserNotificationCenter.current().delegate = self
    }

    // MARK: - Public

    /// Requests notification permission and registers for remote notifications.
    /// Guarded to only run once per app launch.
    func requestPermissionAndRegister() {
        guard !hasRegistered else { return }
        hasRegistered = true
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error {
                print("[NotificationManager] Permission error: \(error.localizedDescription)")
                return
            }
            guard granted else {
                print("[NotificationManager] Permission denied by user.")
                return
            }

            Task { @MainActor in
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    /// Saves the current FCM token to Firestore. Called automatically when a token
    /// is received, but can also be called manually after sign-in.
    func saveFCMTokenIfAvailable() async {
        guard let token = Messaging.messaging().fcmToken else { return }
        self.fcmToken = token

        do {
            try await profileRepo.saveFCMToken(token)
        } catch {
            print("[NotificationManager] Failed to save FCM token: \(error.localizedDescription)")
        }
    }
}

// MARK: - MessagingDelegate

extension NotificationManager: MessagingDelegate {

    nonisolated func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        guard let fcmToken else { return }
        print("[NotificationManager] FCM token received: \(fcmToken)")

        Task { @MainActor in
            self.fcmToken = fcmToken

            do {
                try await self.profileRepo.saveFCMToken(fcmToken)
            } catch {
                print("[NotificationManager] Failed to save FCM token: \(error.localizedDescription)")
            }
        }
    }
}

extension NotificationManager: @preconcurrency UNUserNotificationCenterDelegate {

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .badge, .sound])
    }

    /// Called when the user taps a notification (foreground, background, or
    /// cold launch). We forward the payload to the deep-link router so the
    /// Quiz tab can navigate to the right destination.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        Task { @MainActor in
            QuizDeepLinkRouter.shared.handleNotificationPayload(userInfo)
            completionHandler()
        }
    }
}
