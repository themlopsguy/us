//
//  EventView.swift
//  us
//
//  Created by Grant Rosario on 3/2/26.
//

import SwiftUI
import Kingfisher

struct EventView: View {
    
    @EnvironmentObject var eventStore: EventStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var showDeleteAlert = false

    let event: Event

    private var coverURL: URL? {
        guard let s = event.coverImageURL, !s.isEmpty else { return nil }
        return URL(string: s)
    }

    var body: some View {
        VStack {
            // Top row: Back + Search
            HStack(alignment: .top) {
                // ✅ Glass back button
                GlassBackButton()
                    .padding(.horizontal)
                
                Spacer()
                
                Menu {
                    Button {
                        //onEdit()
                    } label: {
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
            }
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    // Cover (basic for now)
                    if let coverURL {
                        KFImage(coverURL)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 220)
                            .clipped()
                            .cornerRadius(18)
                    }
                    
                    VStack(alignment: .leading, spacing: 10) {
                        
                        // Title + date
                        Text(event.title)
                            .font(.title2.weight(.semibold))
                        
                        Text(event.eventDate, format: .dateTime.month(.abbreviated).day().year())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        // Type
                        Text(event.type.rawValue.capitalized)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        
                        // Body
                        if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(event.body)
                                .font(.body)
                                .foregroundStyle(.primary)
                                .padding(.top, 4)
                        }
                        
                        // Location (basic)
                        if let name = event.location?.name,
                           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            HStack(spacing: 8) {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundStyle(.secondary)
                                Text(name)
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                            .padding(.top, 6)
                        }
                        
                        // Photos count (basic)
                        if let count = event.photoRefs?.count, count > 0 {
                            Text("Photos: \(count)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.top, 6)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
                .padding(.top, 12)
            }
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
        }
        .customTwoButtonAlert(
            title: "Delete event?",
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

#Preview {
    NavigationStack {
        EventView(
            event: Event(
                id: "preview",
                coverLocation: "right",
                iconLocation: "topleft",
                eventDate: .now,
                title: "A cute moment",
                body: "This is the event detail screen.",
                type: .moment,
                photoRefs: [],
                coverImageRef: nil,
                coverImageURL: nil,
                icon: .init(kind: .emoji, emoji: "✨", photoRef: nil),
                location: nil,
                createdAt: .now,
                createdBy: "preview",
                updatedAt: .now,
                updatedBy: "preview"
            )
        )
    }
}
