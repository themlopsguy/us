//
//  CoupleRepository.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation
import FirebaseFirestore

final class CoupleRepository {

    static let shared = CoupleRepository(
        authProvider: FirebaseAuthProvider(),
        client: FirestoreClient()
    )

    private let authProvider: AuthProviding
    private let client: FirestoreClient

    init(authProvider: AuthProviding, client: FirestoreClient) {
        self.authProvider = authProvider
        self.client = client
    }

    // MARK: - Errors

    enum CoupleRepositoryError: Error, LocalizedError {
        case notSignedIn
        case inviteCodeNotFound
        case inviteCodeNotActive
        case coupleNotFound
        case coupleAlreadyHasTwoMembers
        case alreadyInCouple
        case invalidState(String)

        var errorDescription: String? {
            switch self {
            case .notSignedIn:
                return "You must be signed in."
            case .inviteCodeNotFound:
                return "Invite code not found."
            case .inviteCodeNotActive:
                return "Invite code is no longer active."
            case .coupleNotFound:
                return "Couple not found."
            case .coupleAlreadyHasTwoMembers:
                return "This couple already has two members."
            case .alreadyInCouple:
                return "You are already in this couple."
            case .invalidState(let msg):
                return msg
            }
        }
    }

    private func requireUID() throws -> String {
        guard let uid = authProvider.currentUserID else {
            throw CoupleRepositoryError.notSignedIn
        }
        return uid
    }

    // MARK: - Invite Code Generation

    /// 8 chars, uppercase alphanumeric, avoids ambiguous characters.
    private static func generateInviteCode(length: Int = 8) -> String {
        let alphabet = Array("23456789ABCDEFGHJKLMNPQRSTUVWXYZ") // no 0,O,1,I
        var rng = SystemRandomNumberGenerator()
        return String((0..<length).map { _ in alphabet.randomElement(using: &rng)! })
    }

    // MARK: - Public API
    
    /// Sets `relationshipStartDate` on the couple **only if** it is currently missing.
    /// - Returns: `true` if the field was written, `false` if it was already set.
    func setRelationshipStartDateIfMissing(
        coupleId: String,
        date: Date
    ) async throws -> Bool {
        _ = try requireUID() // keep behind auth (consistent with the rest of the repo)
        let db = client.db
        let coupleRef = FirestorePaths.coupleDoc(coupleId: coupleId, db: db)

        return try await runTransaction(db: db) { transaction in
            let snap = try transaction.getDocument(coupleRef)
            guard snap.exists else { throw CoupleRepositoryError.coupleNotFound }

            let couple = try snap.data(as: Couple.self)
            guard couple.relationshipStartDate == nil else {
                return false
            }

            transaction.updateData([
                "relationshipStartDate": Timestamp(date: date)
            ], forDocument: coupleRef)

            return true
        }
    }


    /// Creates:
    /// - couples/{coupleId} with one member (current user)
    /// - inviteCodes/{code} -> coupleId (active)
    /// - users/{uid}.coupleId = coupleId
    ///
    /// Returns the invite code (document ID) + coupleId.
    func createCoupleAndInviteCode() async throws -> (coupleId: String, inviteCode: String) {
        let uid = try requireUID()
        let db = client.db

        // Ensure the user's profile exists (safe if already exists)
        try await UserProfileRepository.shared.ensureUserDocExistsOnly()

        // Try a few times to avoid an extremely rare invite-code collision.
        for _ in 0..<5 {
            let code = Self.generateInviteCode()
            let inviteRef = FirestorePaths.inviteCodeDoc(code: code, db: db)

            let existing = try await inviteRef.getDocument()
            if existing.exists {
                continue
            }

            let coupleRef = db.collection(FirestorePaths.couples).document()
            let coupleId = coupleRef.documentID

            let couple = Couple(
                createdAt: Date(),
                createdBy: uid,
                members: [uid],
                memberCount: 1,
                status: .pending,
                relationshipStartDate: nil,
                title: nil
            )

            let invite = InviteCode(
                coupleId: coupleId,
                createdAt: Date(),
                createdBy: uid,
                status: .active,
                usedBy: nil,
                usedAt: nil
            )

            let userRef = FirestorePaths.userDoc(uid: uid, db: db)

            let batch = db.batch()
            // Using your FirestoreClient helper for Encodable -> data encoding is clean,
            // but WriteBatch doesn't go through FirestoreClient, so we encode manually.
            let coupleData = try Firestore.Encoder().encode(couple)
            let inviteData = try Firestore.Encoder().encode(invite)

            batch.setData(coupleData, forDocument: coupleRef, merge: true)
            batch.setData(inviteData, forDocument: inviteRef, merge: true)
            batch.setData(["coupleId": coupleId], forDocument: userRef, merge: true)

            try await batch.commit()
            return (coupleId: coupleId, inviteCode: code)
        }

        throw CoupleRepositoryError.invalidState("Failed to generate a unique invite code. Please try again.")
    }

    /// Joins a couple via invite code:
    /// - Validates invite is active
    /// - Validates couple has exactly 1 member
    /// - Adds current user as 2nd member
    /// - Marks invite as used
    /// - Updates users/{uid}.coupleId
    ///
    /// Returns the joined coupleId.
    func joinCouple(withCode rawCode: String) async throws -> String {
        let uid = try requireUID()
        let db = client.db

        // Ensure the user's profile exists (safe if already exists)
        try await UserProfileRepository.shared.ensureExists()

        let code = rawCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let inviteRef = FirestorePaths.inviteCodeDoc(code: code, db: db)

        return try await runTransaction(db: db) { transaction in
            // 1) Load invite
            let inviteSnap: DocumentSnapshot
            do {
                inviteSnap = try transaction.getDocument(inviteRef)
            } catch {
                throw error
            }

            guard inviteSnap.exists else {
                throw CoupleRepositoryError.inviteCodeNotFound
            }

            let invite: InviteCode
            do {
                invite = try inviteSnap.data(as: InviteCode.self)
            } catch {
                throw error
            }

            guard invite.status == .active else {
                throw CoupleRepositoryError.inviteCodeNotActive
            }

            let coupleId = invite.coupleId
            let coupleRef = FirestorePaths.coupleDoc(coupleId: coupleId, db: db)

            // 2) Load couple
            let coupleSnap = try transaction.getDocument(coupleRef)
            guard coupleSnap.exists else {
                throw CoupleRepositoryError.coupleNotFound
            }

            let couple = try coupleSnap.data(as: Couple.self)

            // 3) Validate constraints
            if couple.members.contains(uid) {
                throw CoupleRepositoryError.alreadyInCouple
            }

            // Enforce "only 2 members ever"
            if couple.memberCount >= 2 || couple.members.count >= 2 {
                throw CoupleRepositoryError.coupleAlreadyHasTwoMembers
            }

            // Enforce pending -> active transition
            if couple.status != .pending {
                throw CoupleRepositoryError.invalidState("This couple is not accepting new members.")
            }

            // 4) Apply updates atomically
            transaction.updateData([
                "members": FieldValue.arrayUnion([uid]),
                "memberCount": 2,
                "status": Couple.Status.active.rawValue
            ], forDocument: coupleRef)

            transaction.updateData([
                "status": InviteCode.Status.used.rawValue,
                "usedBy": uid,
                "usedAt": Timestamp(date: Date())
            ], forDocument: inviteRef)

            let userRef = FirestorePaths.userDoc(uid: uid, db: db)
            transaction.setData(["coupleId": coupleId], forDocument: userRef, merge: true)

            return coupleId
        }
    }
    
    func setBeginningThumbnail(
        coupleId: String,
        ref: String?,
        url: String?
    ) async throws {
        _ = try requireUID()
        let db = client.db
        let coupleRef = FirestorePaths.coupleDoc(coupleId: coupleId, db: db)

        if let ref, let url {
            try await coupleRef.setData(
                [
                    "beginningThumbnailRef": ref,
                    "beginningThumbnailURL": url
                ],
                merge: true
            )
        } else {
            // Clear both fields
            try await coupleRef.updateData([
                "beginningThumbnailRef": FieldValue.delete(),
                "beginningThumbnailURL": FieldValue.delete()
            ])
        }
    }

    // MARK: - Transaction helper

    private func runTransaction<T>(
        db: Firestore,
        _ block: @escaping (Transaction) throws -> T
    ) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            db.runTransaction({ transaction, errorPointer -> Any? in
                do {
                    let result = try block(transaction)
                    return result as Any
                } catch {
                    errorPointer?.pointee = error as NSError
                    return nil
                }
            }, completion: { result, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let typed = result as? T else {
                    continuation.resume(throwing: CoupleRepositoryError.invalidState("Transaction returned an unexpected result."))
                    return
                }
                continuation.resume(returning: typed)
            })
        }
    }
}

