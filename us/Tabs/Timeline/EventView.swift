//
//  EventView.swift
//  us
//
//  Created by Grant Rosario on 3/2/26.
//

import SwiftUI
import Kingfisher
import FirebaseFirestore // For Geopoint

struct EventView: View {
    
    @EnvironmentObject var eventStore: EventStore
    @EnvironmentObject private var photoStore: PhotoStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.themeDeviceTier) private var tier
    
    @State private var showDeleteAlert = false

    let event: Event
    
    var iconSize: CGFloat {Theme.TimelineMilestoneCard.customIconSize(for: tier)}

    private var coverURL: URL? {
        guard let s = event.coverImageURL, !s.isEmpty else { return nil }
        return URL(string: s)
    }

    var body: some View {
        let emoji = (event.icon.emoji?.trimmingCharacters(in: .whitespacesAndNewlines))!

        Backgrounds.PrimaryBackgroundContainer {
            VStack {
                // Top row: Back + Search
                HStack(alignment: .top) {
                    // ✅ Glass back button
                    GlassBackButton()
                        .padding(.horizontal)
                    
                    Spacer()
                    
                    Text(emoji)
                        .font(.system(size: iconSize, weight: .semibold))
                    
                    Spacer()
                    
                    Menu {
                        NavigationLink(value: TimelineRoute.editEvent(id: event.id)) {
                            Label("Edit", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        
                    } label: {
                        GlassIconButtonLabel(
                            systemName: "ellipsis",
                            foreground: .primary,
                            accessibilityLabel: "More options"
                        )
                    }
                    .padding(.horizontal)
                    .compositingGroup()
                }
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        
                        VStack(alignment: .leading, spacing: 10) {
                            
                            // Title + date
                            Text(event.title)
                                .modifier(Theme.Typography.EventTitleStyle())
                                .foregroundStyle(Theme.Colors.dark)
                            
                            HStack {
                                Text(event.eventDate, format: .dateTime.month(.abbreviated).day().year())
                                    .modifier(Theme.Typography.SmallCaptionStyle())
                                    .foregroundStyle(Theme.Colors.dark.opacity(0.6))
                                
                                // Location (only if present)
                                if let locationName = event.location?.name, !locationName.isEmpty {
                                    
                                    // Separator dot
                                    Circle()
                                        .fill(Theme.Colors.dark.opacity(0.6))
                                        .frame(width: 4, height: 4)
                                        .modifier(Theme.Typography.SmallCaptionStyle())
                                    
                                    Text(locationName)
                                        .modifier(Theme.Typography.SmallCaptionStyle())
                                        .foregroundStyle(Theme.Colors.dark.opacity(0.6))
                                        .lineLimit(1)
                                        .truncationMode(.tail)
                                }
                            }
                            
                            Divider().opacity(0.5)
                            
                            // Body
                            if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(event.body)
                                    .modifier(Theme.Typography.EventBodyStyle())
                                    .foregroundStyle(Theme.Colors.dark)
                                    .padding(.top, 4)
                                    .lineLimit(3...10)
                            }
                            
                            // ✅ Photos under Body
                            if let refs = event.photoRefs, !refs.isEmpty {
                                ViewEventPhotoContainer(photoIds: refs)
                                    .padding(.top, 10)
                                // match your current horizontal padding intent:
                                // (either keep it inside your existing VStack padding,
                                // or remove this line if it double-pads)
                                    .padding(.horizontal, Theme.Layout.horizontalPadding)
                            }
                            
                        }
                        .padding(.horizontal, Theme.Layout.horizontalPadding)
                        .padding(.bottom, 24)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
                }
                .navigationBarBackButtonHidden(true)
                .toolbar(.hidden, for: .navigationBar)
            }
            .customTwoButtonAlert(
                title: "Are you sure?",
                message: "This will permanently remove the event and its photos.",
                primaryButtonTitle: "Delete",
                primaryAction: {
                    dismiss()
                    Task { await eventStore.delete(eventId: event.id) }
                },
                primaryActionType: "destructive",
                secondaryButtonTitle: "Cancel",
                secondaryAction: { },
                secondaryActionType: "secondary",
                isPresented: $showDeleteAlert
            )
        }
    }
}

#Preview("EventView") {
    // Minimal, self-contained preview data that always returns a View
    struct PreviewContainer: View {
        var body: some View {
            let previewPhotoIds = ["p1", "p2", "p3", "p4", "p5"]

            // Build minimal stores required by EventView
            let sessionStore = SessionStore()
            let userProfileStore = UserProfileStore(sessionStore: sessionStore, shouldBind: false)
            let coupleStore = CoupleStore(
                sessionStore: sessionStore,
                userProfileStore: userProfileStore,
                shouldBind: false
            )

            // Provide a PhotoStore that can operate in preview without external deps
            let photoStore = PhotoStore(
                sessionStore: sessionStore,
                coupleStore: coupleStore,
                storage: PreviewStorageClient(imagesByStoragePath: [:]),
                shouldBind: false
            )

            // Seed a few preview photos (DEBUG only)
            #if DEBUG
            let now = Date()
            photoStore.seedPreviewPhotos(
                previewPhotoIds.map { id in
                    Photo(
                        id: id,
                        storagePath: "couples/preview/events/previewEvent/photos/\(id).heic",
                        contentType: "image/heic",
                        caption: "",
                        isFeatured: false,
                        createdAt: now,
                        createdBy: "preview",
                        updatedAt: now,
                        updatedBy: "preview"
                    )
                }
            )
            #endif

            let eventStore = EventStore(
                sessionStore: sessionStore,
                coupleStore: coupleStore,
                shouldBind: false
            )

            let event = Event(
                id: "preview",
                coverLocation: "right",
                iconLocation: "topleft",
                eventDate: .now,
                title: "A cute moment",
                body: "This is the event detail screen.",
                type: .moment,
                photoRefs: previewPhotoIds,
                coverImageRef: nil,
                coverImageURL: nil,
                icon: .init(kind: .emoji, emoji: "✨", photoRef: nil),
                location: Event.EventLocation(
                    name: "Central Park",
                    coordinate: GeoPoint(latitude: 40.7812, longitude: -73.9665),
                    source: .manual,
                    updatedAt: .now
                ),
                createdAt: .now,
                createdBy: "preview",
                updatedAt: .now,
                updatedBy: "preview"
            )

            return NavigationStack {
                EventView(event: event)
                    .installThemeDeviceTier()
                    .environmentObject(sessionStore)
                    .environmentObject(userProfileStore)
                    .environmentObject(coupleStore)
                    .environmentObject(photoStore)
                    .environmentObject(eventStore)
            }
        }
    }

    return PreviewContainer()
}
