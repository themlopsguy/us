//
//  UserProfileRepository.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import FirebaseFirestore

/// Focused repository responsible only for the `users/{uid}` profile document.
final class UserProfileRepository {

    static let shared = UserProfileRepository(
        authProvider: FirebaseAuthProvider(),
        client: FirestoreClient()
    )

    private let authProvider: AuthProviding
    private let client: FirestoreClient

    init(authProvider: AuthProviding, client: FirestoreClient) {
        self.authProvider = authProvider
        self.client = client
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw FirestoreServiceError.notSignedIn
        }
        return uid
    }

    private func userDocRef(uid: String) -> DocumentReference {
        FirestorePaths.userDoc(uid: uid, db: client.db)
    }

    func ensureExists() async throws {
        let uid = try requireUID()
        let db = client.db
        let userRef = userDocRef(uid: uid)

        let snapshot = try await userRef.getDocument()
        if snapshot.exists { return }   // ✅ No retroactive work

        // ✅ First-time user: create pending couple + invite code + user profile with coupleId
        let now = Date()

        // Try a few times to avoid a super-rare invite code collision
        for _ in 0..<5 {
            let code = Self.generateInviteCode()
            let inviteRef = FirestorePaths.inviteCodeDoc(code: code, db: db)

            let existingInvite = try await inviteRef.getDocument()
            if existingInvite.exists { continue }

            let coupleRef = db.collection(FirestorePaths.couples).document()
            let coupleId = coupleRef.documentID

            let couple = Couple(
                createdAt: now,
                createdBy: uid,
                members: [uid],
                memberCount: 1,
                status: .pending,
                relationshipStartDate: nil,
                title: nil
            )

            // Create user profile with coupleId immediately
            let profile = UserProfile(
                uid: uid,
                createdAt: now,
                updatedAt: now,
                coupleId: coupleId,
                displayName: nil,
                notificationsEnabled: true,
                onboardingCompleted: false
            )

            // Minimal invite doc payload (matches your CoupleRepository usage)
            let inviteData: [String: Any] = [
                "coupleId": coupleId,
                "createdAt": now,
                "createdBy": uid,
                "status": "active",
                "usedBy": NSNull(),
                "usedAt": NSNull(),
                "revokedBy": NSNull(),
                "revokedAt": NSNull()
            ]

            let batch = db.batch()
            let coupleData = try Firestore.Encoder().encode(couple)
            let profileData = try Firestore.Encoder().encode(profile)

            batch.setData(coupleData, forDocument: coupleRef, merge: true)
            batch.setData(inviteData, forDocument: inviteRef, merge: true)
            batch.setData(profileData, forDocument: userRef, merge: true)

            try await batch.commit()
            return
        }

        throw FirestoreServiceError.unknown(data: "Failed to generate a unique invite code. Please try again.")
    }
    
    func ensureUserDocExistsOnly() async throws {
        let uid = try requireUID()
        let docRef = userDocRef(uid: uid)

        let snapshot = try await docRef.getDocument()
        if snapshot.exists { return }

        let now = Date()
        let profile = UserProfile(
            uid: uid,
            createdAt: now,
            updatedAt: now,
            coupleId: nil,
            displayName: nil,
            notificationsEnabled: true,
            onboardingCompleted: false
        )

        try client.set(docRef, profile, merge: true)
    }

    
    // MARK: - Invite Code Generation

    /// 8 chars, uppercase alphanumeric, avoids ambiguous characters.
    private static func generateInviteCode(length: Int = 8) -> String {
        let alphabet = Array("23456789ABCDEFGHJKLMNPQRSTUVWXYZ") // no 0,O,1,I
        var rng = SystemRandomNumberGenerator()
        return String((0..<length).compactMap { _ in alphabet.randomElement(using: &rng) })
    }


    func fetch() async throws -> UserProfile {
        let uid = try requireUID()
        let docRef = userDocRef(uid: uid)
        return try await client.get(docRef, as: UserProfile.self)
    }

    /// Fetches any user's profile by UID (not just the current user).
    func fetchProfile(uid: String) async throws -> UserProfile {
        let docRef = userDocRef(uid: uid)
        return try await client.get(docRef, as: UserProfile.self)
    }
    
    func setDisplayName(_ name: String?) async throws {
        let uid = try requireUID()
        let ref = userDocRef(uid: uid)

        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        let value: Any = (trimmed?.isEmpty == false) ? trimmed! : NSNull()

        try await client.set(ref, [
            "displayName": value,
            "updatedAt": Date()
        ], merge: true)
    }

    func setOnboardingCompleted(_ completed: Bool) async throws {
        let uid = try requireUID()
        let ref = userDocRef(uid: uid)

        try await client.set(ref, [
            "onboardingCompleted": completed,
            "updatedAt": Date()
        ], merge: true)
    }

    func setCoupleId(_ coupleId: String?) async throws {
        let uid = try requireUID()
        let ref = userDocRef(uid: uid)

        // Store null in Firestore when removing the coupleId
        let value: Any = coupleId ?? NSNull()

        try await client.set(ref, [
            "coupleId": value,
            "updatedAt": Date()
        ], merge: true)
    }

    func setNotificationsEnabled(_ enabled: Bool) async throws {
        let uid = try requireUID()
        let ref = userDocRef(uid: uid)

        try await client.set(ref, [
            "notificationsEnabled": enabled,
            "updatedAt": Date()
        ], merge: true)
    }
    
    // MARK: - FCM Token

    func saveFCMToken(_ token: String) async throws {
        let uid = try requireUID()
        let ref = userDocRef(uid: uid)

        // Only write if the token has actually changed to avoid
        // triggering reactive listener loops.
        let snap = try await ref.getDocument()
        let existingToken = snap.data()?["fcmToken"] as? String
        guard existingToken != token else { return }

        try await client.set(ref, [
            "fcmToken": token,
            "updatedAt": Date()
        ], merge: true)
    }

    // MARK: - Devices (push-ready schema, no push implementation yet)

    /// Upserts the device doc at: users/{uid}/devices/{deviceId}
    ///
    /// - deviceId should be stable per install/device (you can decide later:
    ///   e.g., identifierForVendor string, or your own UUID stored in Keychain).
    func upsertDevice(deviceId: String, fcmToken: String, platform: UserDevice.Platform = .ios) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.deviceDoc(uid: uid, deviceId: deviceId, db: client.db)

        let snap = try await ref.getDocument()
        let now = Date()

        if snap.exists {
            // Update token + updatedAt
            try await client.set(ref, [
                "platform": platform.rawValue,
                "fcmToken": fcmToken,
                "updatedAt": now
            ], merge: true)
        } else {
            // Create full doc
            let device = UserDevice(
                platform: platform,
                fcmToken: fcmToken,
                createdAt: now,
                updatedAt: now
            )
            try client.set(ref, device, merge: true)
        }
    }

    /// Optional helper to remove a device document (useful for logout or token invalidation).
    func deleteDevice(deviceId: String) async throws {
        let uid = try requireUID()
        let ref = FirestorePaths.deviceDoc(uid: uid, deviceId: deviceId, db: client.db)
        try await ref.delete()
    }

}
