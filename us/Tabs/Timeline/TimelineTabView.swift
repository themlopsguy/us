//
//  TimelineTabView.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import SwiftUI

enum TimelineRoute: Hashable {
    case event(id: String)
    case editEvent(id: String)
    case createEvent
}

struct TimelineTabView: View {
    @Binding var path: NavigationPath
    
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var eventStore: EventStore

    var body: some View {
        //NavigationStack {
            Backgrounds.TimelineBackgroundContainer {
                Group {
                    if eventStore.isLoading {
                        ProgressView()
                    } else if eventStore.events.isEmpty {
                        ContentUnavailableView(
                            "No events yet",
                            systemImage: "clock",
                            description: Text(coupleStore.hasCoupleContainer
                                              ? "Add your first moment."
                                              : "Add your first moment — and invite your partner to share this timeline.")
                        )
                    } else {
                        eventsList
                    }
                }
//                .navigationDestination(isPresented: $isPresentingCreateEvent) {
//                    CreateEventView()
//                }

                .alert(
                    "Something went wrong",
                    isPresented: Binding(
                        get: { eventStore.errorMessage != nil },
                        set: { if !$0 { /* no-op */ } }
                    )
                ) {
                    Button("OK") {
                        // If you want, you can add a clearError() on the store.
                        // For now this just dismisses the alert.
                    }
                } message: {
                    Text(eventStore.errorMessage ?? "Unknown error")
                }
            }
        //}
    }

    // MARK: - States

    private var noCoupleEmptyState: some View {
        ContentUnavailableView(
            "Start your couple timeline",
            systemImage: "heart.circle",
            description: Text("Create or join a couple to share moments, milestones, and anniversaries.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var noEventsEmptyState: some View {
        ContentUnavailableView(
            "No events yet",
            systemImage: "clock",
            description: Text("Add your first moment to start building your shared timeline.")
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var eventsList: some View {
        VStack(spacing: 0) {
//            TimelineHeader {
//                isPresentingCreateEvent = true
//            }

            EventsTimelineScrollView(path: $path)
        }
    }
}

// MARK: - Row

private struct TimelineEventRow: View {
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(event.title)
                    .font(.headline)
                    .lineLimit(2)

                Spacer(minLength: 12)

                Text(event.eventDate, format: .dateTime.month(.abbreviated).day().year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(event.body)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(4)
            }

            HStack(spacing: 8) {
                Label(event.typeLabel, systemImage: event.typeIcon)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

private extension Event {
    var typeLabel: String {
        switch type {
        case .moment: return "Moment"
        case .anniversary: return "Anniversary"
        case .milestone: return "Milestone"
        }
    }

    var typeIcon: String {
        switch type {
        case .moment: return "sparkle"
        case .anniversary: return "heart"
        case .milestone: return "flag.checkered"
        }
    }
}

// MARK: - Add Event Sheet

private struct AddEventSheet: View {
    struct Draft {
        var title: String = ""
        var body: String = ""
        var date: Date = .now
        var type: Event.EventType = .moment
    }

    @Environment(\.dismiss) private var dismiss

    @State private var draft = Draft()
    let onSave: (Draft) async -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Event") {
                    TextField("Title", text: $draft.title)

                    TextField("Details", text: $draft.body, axis: .vertical)
                        .lineLimit(3...8)

                    DatePicker("Date", selection: $draft.date, displayedComponents: [.date])

                    Picker("Type", selection: $draft.type) {
                        Text("Moment").tag(Event.EventType.moment)
                        Text("Anniversary").tag(Event.EventType.anniversary)
                        Text("Milestone").tag(Event.EventType.milestone)
                    }
                }
            }
            .navigationTitle("New Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await onSave(draft)
                            dismiss()
                        }
                    }
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - PREVIEW
private struct TimelineTabViewPreviewHost: View {
    @State private var path = NavigationPath()

    let coupleStore: CoupleStore
    let eventStore: EventStore
    let photoStore: PhotoStore?

    var body: some View {
        TimelineTabView(path: $path)
            .environmentObject(coupleStore)
            .environmentObject(eventStore)
            .applyPhotoStore(photoStore)
    }
}

private extension View {
    @ViewBuilder
    func applyPhotoStore(_ photoStore: PhotoStore?) -> some View {
        if let photoStore {
            self.environmentObject(photoStore)
        } else {
            self
        }
    }
}

#Preview("Timeline — No Couple") {
    let couple = CoupleStore.previewNoCouple()
    let session = SessionStore.preview(userID: "preview-user")
    let events = EventStore.previewEmpty(sessionStore: session, coupleStore: couple)

    TimelineTabViewPreviewHost(
        coupleStore: couple,
        eventStore: events,
        photoStore: nil
    )
}

#Preview("Timeline — Empty") {
    let couple = CoupleStore.previewWithCouple()
    let session = SessionStore.preview(userID: "preview-user")
    let events = EventStore.previewEmpty(sessionStore: session, coupleStore: couple)

    TimelineTabViewPreviewHost(
        coupleStore: couple,
        eventStore: events,
        photoStore: nil
    )
}

#Preview("Timeline — With Events") {
    let session = SessionStore.preview(userID: "preview-user")
    let coupleStore = CoupleStore.previewWithCouple()
    let eventStore = EventStore.previewWithEvents(sessionStore: session, coupleStore: coupleStore)
    let photoStore = PhotoStore(sessionStore: session, coupleStore: coupleStore)

    TimelineTabViewPreviewHost(
        coupleStore: coupleStore,
        eventStore: eventStore,
        photoStore: photoStore
    )
}
