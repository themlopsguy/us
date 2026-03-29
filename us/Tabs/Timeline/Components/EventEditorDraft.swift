//
//  EventEditorDraft.swift
//  us
//
//  Created by Grant Rosario on 3/4/26.
//

import Foundation
import PhotosUI
import _PhotosUI_SwiftUI

struct EventEditorDraft {
    var title: String = ""
    var body: String = ""
    var date: Date = .now
    var type: Event.EventType = .moment
    var icon: Event.EventIcon = EventEditorDraft.defaultIcon(for: .moment)

    // Photos (Create uses these today; Edit will preload these later)
    var selectedPhotoItems: [PhotosPickerItem] = []
    var photoDatas: [Data] = []
    var coverPhotoLocalIndex: Int? = nil
    var coverImageData: Data? = nil

    // Existing backend refs (useful for Edit flow + persistence)
    var coverImageRef: String? = nil
    var location: Event.EventLocation? = nil

    // UX flags
    var didManuallyEditDate: Bool = false
    var didManuallyEditLocation: Bool = false
    var didAutoApplyFirstPhotoMetadata: Bool = false

    static func defaultIcon(for type: Event.EventType) -> Event.EventIcon {
        switch type {
        case .moment:
            return .init(kind: .emoji, emoji: "✨", photoRef: nil)
        case .anniversary:
            return .init(kind: .emoji, emoji: "💝", photoRef: nil)
        case .milestone:
            return .init(kind: .emoji, emoji: "🏁", photoRef: nil)
        }
    }

    // We’ll use this for EditEventView (pre-fill all fields).
    init(from event: Event) {
        self.title = event.title
        self.body = event.body
        self.date = event.eventDate
        self.type = event.type
        self.icon = event.icon
        self.location = event.location
        self.coverImageRef = event.coverImageRef

        // NOTE: We are NOT preloading photoDatas/coverImageData in Step 1.
        // We’ll do that once the shared editor UI exists, so Edit can prefill the photo container.
    }

    init() {}
}
