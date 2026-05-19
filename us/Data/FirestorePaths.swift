//
//  FirestorePaths.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import FirebaseFirestore

enum FirestorePaths {

    // MARK: - Top-level collections
    static let users = "users"
    static let couples = "couples"
    static let inviteCodes = "inviteCodes"
    static let photos = "photos"
    static let drawings = "drawings"

    // MARK: - User
    static func userDoc(uid: String, db: Firestore) -> DocumentReference {
        db.collection(users).document(uid)
    }
    
    // MARK: - Couple
    static func coupleDoc(coupleId: String, db: Firestore) -> DocumentReference {
        db.collection(couples).document(coupleId)
    }

    // MARK: - Invite Codes
    /// Document ID IS the invite code (e.g., inviteCodes/K7Q9X3MP)
    static func inviteCodeDoc(code: String, db: Firestore) -> DocumentReference {
        db.collection(inviteCodes).document(code)
    }
    
    // MARK: - User subcollections
    static let devices = "devices"

    static func deviceDoc(uid: String, deviceId: String, db: Firestore) -> DocumentReference {
        userDoc(uid: uid, db: db).collection(devices).document(deviceId)
    }

    // MARK: - Couple subcollections
    static let events = "events"
    static let goalCards = "goalCards"
    static let widgets = "widgets"
    static let gameSessions = "gameSessions"

    static func eventsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(events)
    }

    static func eventDoc(coupleId: String, eventId: String, db: Firestore) -> DocumentReference {
        eventsCollection(coupleId: coupleId, db: db).document(eventId)
    }
    
    static func goalCardsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(goalCards)
    }

    static func goalCardsDoc(coupleId: String, goalCardId: String, db: Firestore) -> DocumentReference {
        goalCardsCollection(coupleId: coupleId, db: db).document(goalCardId)
    }
    
    static func widgetsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(widgets)
    }

    static func widgetDoc(coupleId: String, widgetId: String, db: Firestore) -> DocumentReference {
        widgetsCollection(coupleId: coupleId, db: db).document(widgetId)
    }
    
    static func gameSessionsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(gameSessions)
    }

    static func gameSessionDoc(coupleId: String, gameId: String, db: Firestore) -> DocumentReference {
        gameSessionsCollection(coupleId: coupleId, db: db).document(gameId)
    }

    static func gameDataDoc(coupleId: String, gameId: String, db: Firestore) -> DocumentReference {
        gameSessionDoc(coupleId: coupleId, gameId: gameId, db: db)
            .collection("gameData")
            .document("current")
    }
    
    // MARK: - Couple quiz answers
    static let quizAnswers = "quizAnswers"

    static func quizAnswersCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(quizAnswers)
    }

    static func quizAnswersDoc(coupleId: String, quizId: String, db: Firestore) -> DocumentReference {
        quizAnswersCollection(coupleId: coupleId, db: db).document(quizId)
    }

    // MARK: - Couple quiz chats
    static let quizChats = "quizChats"
    static let quizChatMessages = "messages"

    static func quizChatDoc(coupleId: String, quizId: String, db: Firestore) -> DocumentReference {
        coupleDoc(coupleId: coupleId, db: db).collection(quizChats).document(quizId)
    }

    static func quizChatMessagesCollection(coupleId: String, quizId: String, db: Firestore) -> CollectionReference {
        quizChatDoc(coupleId: coupleId, quizId: quizId, db: db).collection(quizChatMessages)
    }

    static func quizChatMessageDoc(coupleId: String, quizId: String, messageId: String, db: Firestore) -> DocumentReference {
        quizChatMessagesCollection(coupleId: coupleId, quizId: quizId, db: db).document(messageId)
    }
    
    // MARK: - Photos collection
    static func photosCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(photos)
    }

    static func photoDoc(coupleId: String, photoId: String, db: Firestore) -> DocumentReference {
        photosCollection(coupleId: coupleId, db: db).document(photoId)
    }
    
    // MARK: - Drawings collection
    static func drawingsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(drawings)
    }

    static func drawingDoc(coupleId: String, drawingId: String, db: Firestore) -> DocumentReference {
        drawingsCollection(coupleId: coupleId, db: db).document(drawingId)
    }
}
