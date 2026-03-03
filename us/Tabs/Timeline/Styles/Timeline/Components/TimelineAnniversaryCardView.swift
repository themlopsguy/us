//
//  TimelineAnniversaryCardView.swift
//  us
//
//  Created by Grant Rosario on 2/23/26.
//

import SwiftUI
import UIKit
import Kingfisher

/// Card UI for `Event.EventType.moment`
struct TimelineAnniversaryCardView: View {
    
    let photoStore: PhotoStore?
    @Environment(\.themeDeviceTier) private var tier
    
    @State private var coverURL: URL?
    
    private var eventCoverURL: URL? {
        guard let s = event.coverImageURL, !s.isEmpty else { return nil }
        return URL(string: s)
    }

    let event: Event

    /// Optional already-resolved cover image (we’ll wire Storage loading later).
    let coverImage: UIImage?

    private var cornerRadius: CGFloat { Theme.Layout.cardCornerRadius(for: tier)
    }
    private var floatingCoverSize: CGSize {
        Theme.TimelineAnniversaryCard.floatingCoverSize(for: tier)
    }
    
    var photoCount: Int { event.photoRefs?.count ?? 0 }
    var floatingCoverHeight: CGFloat { floatingCoverSize.height }
    var floatingCoverWidth: CGFloat { floatingCoverSize.width }
    var floatingCoverOffsetX: CGFloat { Theme.TimelineAnniversaryCard.floatingCoverXOffset(for: tier) }
    var floatingCoverOffsetY: CGFloat { Theme.TimelineAnniversaryCard.floatingCoverYOffset(for: tier) }   // tweak later (negative moves it up)

    var iconSize: CGFloat { Theme.TimelineAnniversaryCard.customIconSize(for: tier) }
    
    var hasCover: Bool {
        coverImage != nil || (event.coverImageRef?.isEmpty == false)
    }

    var shouldUseCoverCard: Bool {
        hasCover
    }


    init(event: Event, coverImage: UIImage? = nil, photoStore: PhotoStore? = nil) {
        self.event = event
        self.coverImage = coverImage
        self.photoStore = photoStore
    }

    

    var body: some View {
        ZStack() {
            
            Group {
                if shouldUseCoverCard {
                        coverImageCard
                    }
                else {
                    baseCard
                }
            }
        }
    }
    
    var eventIconOverlay: some View {
        Group {
                let emoji = event.icon.emoji?.trimmingCharacters(in: .whitespacesAndNewlines)
                if let emoji, !emoji.isEmpty {
                    Text(emoji)
                        .font(.system(size: iconSize-5, weight: .semibold))
                        .frame(width: iconSize, height: iconSize)
                        .offset(x: Theme.TimelineAnniversaryCard.customIconOffset(for: tier).x, y: Theme.TimelineAnniversaryCard.customIconOffset(for: tier).y)
                }
        }
        .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
        .allowsHitTesting(false)
    }

    
    var baseCard: some View {
        ZStack() {
            eventIconOverlay
            VStack() {
                HStack(alignment: .bottom) {
                    
                    VStack(alignment: .center, spacing: 5) {
                        
                        VStack(spacing: 0) {
                            Text(event.title)
                                .modifier(Theme.Typography.SmallArimaTitleStyle())
                                .foregroundStyle(.primary)
                            
                            Rectangle()
                                .fill(Theme.Colors.dark.opacity(0.2))
                                .frame(height: 1)
                                .padding(.horizontal, 25)
                        }
                        
                        dateSection
                        
                        HStack() {
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                locationPill(locationName)
                                    .padding(.top, 2)
                            }
                        }
                        .padding(.horizontal, 30)
                    }
                    .padding(.top)
                    .frame(maxWidth: Theme.TimelineMilestoneCard.cardSize(for: tier).width, maxHeight: Theme.TimelineMilestoneCard.cardSize(for: tier).height, alignment: .leading)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .padding()
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            .containerShape(.rect(cornerRadius: cornerRadius))
            .overlay(alignment: .bottomTrailing) {
                Image("event-anniversary-icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Theme.TimelineAnniversaryCard.eventTypeIconSize(for: tier), height: Theme.TimelineAnniversaryCard.eventTypeIconSize(for: tier))
                    .allowsHitTesting(false)
                    .padding(8)
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Theme.Colors.primary, lineWidth: 2)
            )
        }
    }
    
    var coverImageCard: some View {
        HStack() {
            ZStack() {
                eventIconOverlay
                floatingCover
                    .offset(x: -floatingCoverOffsetX, y: floatingCoverOffsetY)
                    .rotationEffect(.degrees(8))
                    .zIndex(999)
                
                // Background glass card
                VStack() {
                    VStack(alignment: .center, spacing:0) {
                        
                        Text(event.title)
                            .modifier(Theme.Typography.SmallArimaTitleStyle())
                            .padding(.top, 5)
                        
                        
                        Rectangle()
                            .fill(Theme.Colors.dark.opacity(0.2))
                            .frame(height: 1)
                            .padding(.horizontal, 25)
                    
                            
                            VStack(spacing: 0) {
                                dateSection
                                
                                if let locationName = event.location?.name,
                                   !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    locationPill(locationName)
                                        .padding(.top, 2)
                                        .padding(.horizontal, 40)
                                }
                            }
                            .padding(.top, Theme.TimelineAnniversaryCard.cardDateTopPadding(for: tier))
                            .padding(.leading, floatingCoverOffsetX)
                        }
                    .padding(.bottom, Theme.TimelineAnniversaryCard.cardBottomPadding(for: tier))
                }
                .frame(maxWidth:Theme.TimelineAnniversaryCard.cardSize(for: tier).width, maxHeight: Theme.TimelineAnniversaryCard.cardSize(for: tier).height)
                .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
                .containerShape(.rect(cornerRadius: cornerRadius))
                .overlay(alignment: .bottomTrailing) {
                    Image("event-anniversary-icon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: Theme.TimelineAnniversaryCard.eventTypeIconSize(for: tier), height: Theme.TimelineAnniversaryCard.eventTypeIconSize(for: tier))
                        .allowsHitTesting(false)
                        .padding(8)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.primary, lineWidth: 2)
                )
            }
        }
    }

    var coverCountBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "photo.on.rectangle") // pick any SF Symbol
                .font(.system(size: 11, weight: .semibold))
            Text("\(photoCount)")
                .font(.system(size: 11, weight: .bold))
                .monospacedDigit()
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.thinMaterial, in: Capsule())
        .overlay(
            Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        )
    }
    
    var floatingCover: some View {
        Group {
            if let coverImage {
                Image(uiImage: coverImage)
                    .resizable()
                    .scaledToFill()

            } else {
                // Kingfisher version (only shows once coverURL resolved)
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.thinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        )

                    if let coverURL = eventCoverURL {
                        KFImage(coverURL)
                            .setProcessor(
                                DownsamplingImageProcessor(
                                    size: CGSize(width: 900, height: floatingCoverHeight)
                                )
                            )
                            .resizable()
                            .scaledToFill()
                            .transition(.opacity)

                    } else if let coverURL {
                        KFImage(coverURL)
                            .setProcessor(
                                DownsamplingImageProcessor(
                                    size: CGSize(width: 900, height: floatingCoverHeight)
                                )
                            )
                            .resizable()
                            .scaledToFill()
                            .transition(.opacity)
                    }
                }
                .task(id: event.coverImageRef) {
                    guard eventCoverURL == nil else { return } // ✅ don't resolve if Firestore already has it
                    do {
                        guard let photoStore else { return }
                        coverURL = try await photoStore.resolveDownloadURL(forStoragePath: event.coverImageRef)
                    } catch {
                        coverURL = nil
                    }
                }
            }
        }
        .frame(width: floatingCoverWidth, height: floatingCoverHeight)
        .clipped()
        .overlay(coverOverlay, alignment: .bottomLeading)
        .overlay(alignment: .bottomTrailing) {
            coverCountBadge
                .padding(8) // inset from the corner
        }
        .clipShape(.rect(cornerRadius: cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Theme.Colors.primary, lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.20), radius: 14, y: 8)
        .allowsHitTesting(false)
    }


}

// MARK: - Components
private extension TimelineAnniversaryCardView {
    
    func ordinalDayString(for date: Date, locale: Locale = .current, calendar: Calendar = .current) -> String {
        let day = calendar.component(.day, from: date)

        let nf = NumberFormatter()
        nf.numberStyle = .ordinal
        nf.locale = locale

        return nf.string(from: NSNumber(value: day)) ?? "\(day)"
    }

    
    var dateSection: some View {
        VStack(spacing: 2) {
            
            Text(event.eventDate.formatted(.dateTime.weekday(.wide)))
                .modifier(Theme.Typography.TinyTitleStyle())
            
            HStack(alignment: .center, spacing: 5) {
                Text(event.eventDate.formatted(.dateTime.month(.wide)))
                    .modifier(Theme.Typography.TinyHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
                
                Text(ordinalDayString(for: event.eventDate) + ",")
                    .modifier(Theme.Typography.TinyHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
            }
            
            
            Text(event.eventDate.formatted(.dateTime.year()))
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .padding(.bottom, 3)
        }
        .opacity(0.7)
    }
    
    
    
    func locationPill(_ name: String) -> some View {
        HStack(spacing: 6) {
            Text(name)
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .lineLimit(1)
        }
        .foregroundStyle(.secondary.opacity(0.92))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        //.frame(maxWidth: 110, alignment: .leading)
        .background(
            Capsule(style: .continuous)
                .fill(.thinMaterial)
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
    
    var coverOverlay: some View {
        // Keeps title readable if you later decide to show it on the image
        LinearGradient(
            colors: [
                .clear,
                .black.opacity(0.40)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Preview
#Preview("Timeline Anniversary Card") {
    let sample = Event(
        id: "preview",
        coverLocation: "left",
        iconLocation: "topright",
        eventDate: Calendar.current.date(from: DateComponents(year: 2024, month: 9, day: 2))!,
        title: "Late-night drive",
        body: "We took the long way home, windows down, and talked about everything we want to build together.",
        type: .anniversary,
        photoRefs: nil,
        coverImageRef: "couples/preview/events/preview/cover.jpg",
        icon: .init(kind: .emoji, emoji: "🥾", photoRef: nil),
        location: .init(
            name: "310 Woodwind Dr SW, Huntsville, AL",
            coordinate: nil,
            source: .manual,
            updatedAt: .now
        ),
        createdAt: .now,
        createdBy: "preview",
        updatedAt: .now,
        updatedBy: "preview"
    )

    Backgrounds.PrimaryBackgroundContainer {
        TimelineAnniversaryCardView(event: sample, coverImage: nil)
            .padding(.horizontal, 16)
            .padding(.top, 24)
    }
    .installThemeDeviceTier()
}

