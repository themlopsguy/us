//
//  CreateEventView.swift
//  us
//
//  Created by Grant Rosario on 2/7/26.
//

import SwiftUI
import PhotosUI
import Photos
import MapKit
import CoreLocation
import UIKit
import UniformTypeIdentifiers
import ImageIO
import FirebaseFirestore

/// Full-screen (push) event creation view.
///
/// This is intentionally kept simple for now so you can iterate on the design
/// (glass cards, pinned primary button, photos, location, etc.).
struct CreateEventView: View {
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var eventStore: EventStore
    @EnvironmentObject private var photoStore: PhotoStore
    @Environment(\.themeDeviceTier) private var tier
    
    @State private var draft: EventEditorDraft
    @State private var isSaving = false
    
    init(initialDraft: EventEditorDraft = EventEditorDraft()) {
        _draft = State(initialValue: initialDraft)
    }
    
    private var isSaveDisabled: Bool {
        isSaving || draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        EventEditorView(
            draft: $draft,
            navigationTitle: "Create Event",
            saveButtonTitle: "Save",
            remoteThumbItems: nil,
            coverPhotoRef: nil,
            onRemoteRemove: nil,
            onRemoteSelectCover: nil,
            remainingPhotoSlots: 10,
            onSave: { await createEventFlow() }
        )
    }
    
    
    private func createEventFlow() async {
        Task {
            isSaving = true
            defer { isSaving = false }
            
            // 1) Create event FIRST so we have eventId for event-scoped photo paths
            guard let eventId = await eventStore.create(
                title: draft.title,
                body: draft.body,
                eventDate: draft.date,
                type: draft.type,
                photoRefs: nil, // we’ll update after uploads
                coverImageData: draft.coverImageData,
                icon: draft.icon,
                location: draft.location
            ) else {
                return
            }
            
            // 2) Snapshot the photos (up to 10) and dismiss immediately
            let photoDatas = Array(draft.photoDatas.prefix(10))
            dismiss()
            
            // 3) Upload photos in the background (bounded parallelism), then update event refs
            guard !photoDatas.isEmpty else { return }
            
            Task {
                let photoIds = await photoStore.uploadPhotos(
                    eventId: eventId,
                    photoDatas: photoDatas,
                    maxConcurrentUploads: 3
                )
                
                let coverIndex = draft.coverPhotoLocalIndex ?? 0
                let coverPhotoRef = photoIds.indices.contains(coverIndex) ? photoIds[coverIndex] : photoIds.first
                
                if !photoIds.isEmpty {
                    await eventStore.update(eventId: eventId, photoRefs: photoIds, coverPhotoRef: coverPhotoRef)
                }
            }
        }
    }
}

#Preview("Empty") {
    NavigationStack {
        CreateEventView().installThemeDeviceTier()
    }
}

#Preview("Filled") {
    NavigationStack {
        let d: EventEditorDraft = {
            var d = EventEditorDraft()
            d.title = "Dinner at Nobu"
            d.body = "First time trying the omakase 🍣"
            d.date = .now
            d.type = .moment
            d.icon = EventEditorDraft.defaultIcon(for: .moment)
            return d
        }()

        CreateEventView(initialDraft: d)
            .installThemeDeviceTier()
    }
}
