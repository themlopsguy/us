//
//  SessionStore.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import FirebaseAuth
import Combine

private final class AuthListenerToken {
    private var handle: AuthStateDidChangeListenerHandle?

    init(onChange: @escaping (User?) -> Void) {
        handle = Auth.auth().addStateDidChangeListener { _, user in
            onChange(user)
        }
    }

    deinit {
        if let handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
}

@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var userID: String? = nil
    @Published private(set) var hasResolvedAuthState: Bool = false

    private var handle: AuthStateDidChangeListenerHandle?

    init(shouldStartAuthListener: Bool = true) {
        if shouldStartAuthListener {
            startListening()
        } else {
            // preview/test mode: caller sets userID/hasResolvedAuthState manually
        }
    }

    private func startListening() {
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            self.userID = user?.uid
            self.hasResolvedAuthState = true
        }
    }

    deinit {
        if let handle { Auth.auth().removeStateDidChangeListener(handle) }
    }
}

#if DEBUG
extension SessionStore {
    /// Preview-only SessionStore that does NOT attach FirebaseAuth listeners.
    static func preview(userID: String? = "preview-user") -> SessionStore {
        let store = SessionStore(shouldStartAuthListener: false)
        store.userID = userID
        store.hasResolvedAuthState = true
        return store
    }
}
#endif
