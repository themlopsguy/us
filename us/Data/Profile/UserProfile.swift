//
//  UserProfile.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation

struct UserProfile: Codable {
    var uid: String
    var createdAt: Date
    var updatedAt: Date
    
    /// Set after successful pairing (create or join).
    var coupleId: String?
    
    /// Set during onboarding.
    var displayName: String?
    var notificationsEnabled: Bool
    var onboardingCompleted: Bool

    /// FCM push token for the current device. Written on app launch.
    var fcmToken: String?
}
