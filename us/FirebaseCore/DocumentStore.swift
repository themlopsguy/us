//
//  DocumentStore.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import Foundation
import Combine
import FirebaseFirestore

/// Owns a Firestore listener and removes it on deinit (no actor-isolation issues).
private final class FirestoreListenerToken {
    private var registration: ListenerRegistration?

    init() {}

    deinit { registration?.remove() }

    func replace(with registration: ListenerRegistration) {
        self.registration?.remove()
        self.registration = registration
    }

    func stop() {
        registration?.remove()
        registration = nil
    }
}


@MainActor
public final class DocumentStore<T: Decodable>: ObservableObject {

    @Published public private(set) var value: T?
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var errorMessage: String?

    private let client: FirestoreClient

    // ✅ token handles removal automatically; avoids touching ListenerRegistration in deinit
    private let token = FirestoreListenerToken()
    private var isListening: Bool = false

    public init(client: FirestoreClient) {
        self.client = client
    }

    @MainActor
    public convenience init() {
        self.init(client: FirestoreClient())
    }

    public func startListening(to ref: DocumentReference) {
        isLoading = true
        errorMessage = nil
        isListening = true

        let registration = ref.addSnapshotListener { [weak self] snapshot, error in
            // Firestore callback can arrive on arbitrary threads.
            // Hop to MainActor to update published properties.
            DispatchQueue.main.async {
                guard let self else { return }

                self.isLoading = false

                if let error {
                    self.errorMessage = error.localizedDescription
                    return
                }

                guard let snapshot, snapshot.exists else {
                    self.value = nil
                    return
                }

                do {
                    let decoded = try snapshot.data(as: T.self)
                    self.value = decoded
                } catch {
                    self.errorMessage = error.localizedDescription
                }
            }
        }

        token.replace(with: registration)
    }

    public func stopListening() {
        isListening = false
        token.stop()
    }

    public func fetchOnce(from ref: DocumentReference) async {
        isLoading = true
        errorMessage = nil

        do {
            let fetched: T = try await client.get(ref, as: T.self)
            self.value = fetched
            self.isLoading = false
        } catch {
            self.isLoading = false
            self.errorMessage = error.localizedDescription
        }
    }
}

