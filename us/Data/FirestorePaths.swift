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
    static let quizQuestions = "quizQuestions"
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
    
    // MARK: - Quiz Questions
    static func quizQuestionDoc(questionId: String, db: Firestore) -> DocumentReference {
        db.collection(quizQuestions).document(questionId)
    }

    static func quizQuestionsCollection(db: Firestore) -> CollectionReference {
        db.collection(quizQuestions)
    }
    
    // MARK: - User subcollections
    static let devices = "devices"

    static func deviceDoc(uid: String, deviceId: String, db: Firestore) -> DocumentReference {
        userDoc(uid: uid, db: db).collection(devices).document(deviceId)
    }

    // MARK: - Couple subcollections
    static let events = "events"
    static let goals = "goals"
    static let widgets = "widgets"

    static func eventsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(events)
    }

    static func eventDoc(coupleId: String, eventId: String, db: Firestore) -> DocumentReference {
        eventsCollection(coupleId: coupleId, db: db).document(eventId)
    }
    
    static func goalsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(goals)
    }

    static func goalDoc(coupleId: String, goalId: String, db: Firestore) -> DocumentReference {
        goalsCollection(coupleId: coupleId, db: db).document(goalId)
    }
    
    static func widgetsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(widgets)
    }

    static func widgetDoc(coupleId: String, widgetId: String, db: Firestore) -> DocumentReference {
        widgetsCollection(coupleId: coupleId, db: db).document(widgetId)
    }
    
    // MARK: - Couple quiz selections/state
    static let selectedQuizQuestions = "selectedQuizQuestions"
    static let quizState = "quizState"

    static func selectedQuizQuestionsCollection(coupleId: String, db: Firestore) -> CollectionReference {
        coupleDoc(coupleId: coupleId, db: db).collection(selectedQuizQuestions)
    }

    static func selectedQuizQuestionDoc(coupleId: String, selectionId: String, db: Firestore) -> DocumentReference {
        selectedQuizQuestionsCollection(coupleId: coupleId, db: db).document(selectionId)
    }

    static func quizStateDoc(coupleId: String, db: Firestore) -> DocumentReference {
        coupleDoc(coupleId: coupleId, db: db).collection(quizState).document("current")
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
