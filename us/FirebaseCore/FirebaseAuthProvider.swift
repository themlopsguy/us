//
//  FirebaseAuthProvider.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import FirebaseAuth

enum FirestoreServiceError: Error, LocalizedError {
    case notSignedIn
    case unknown(data: String)

    var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return "You must be signed in."
            
        case .unknown(let data):
            return "\(data)"
        }
    }
}

public struct FirebaseAuthProvider: AuthProviding {
    public init() {}

    public var currentUserID: String? {
        Auth.auth().currentUser?.uid
    }
}

