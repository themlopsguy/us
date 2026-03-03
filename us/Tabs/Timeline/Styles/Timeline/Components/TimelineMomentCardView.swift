//
//  TimelineMomentCardView.swift
//  us
//
//  Created by Grant Rosario on 2/17/26.
//

import SwiftUI
import UIKit
import Kingfisher

/// Card UI for `Event.EventType.moment`
struct TimelineMomentCardView: View {
    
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
        Theme.TimelineMomentCard.floatingCoverSize(for: tier)
    }
    private var customIconOffset: CGPoint {
        switch event.iconLocation?.lowercased() ?? "topleft" {
        case "topleft": Theme.TimelineMomentCard.customIconTopLeftOffset(for: tier)
        case "topright":
            Theme.TimelineMomentCard.customIconTopRightOffset(for: tier)
        case "topcenter":
            Theme.TimelineMomentCard.customIconTopCenterOffset(for: tier)
        default:
            Theme.TimelineMomentCard.customIconTopLeftOffset(for: tier)
        }
    }
    
    var photoCount: Int { event.photoRefs?.count ?? 0 }
    var floatingCoverHeight: CGFloat { floatingCoverSize.height }
    var floatingCoverWidth: CGFloat { floatingCoverSize.width } 
    var floatingCoverOffsetX: CGFloat { Theme.TimelineMomentCard.floatingCoverXOffset(for: tier) }
    var floatingCoverOffsetY: CGFloat { Theme.TimelineMomentCard.floatingCoverYOffset(for: tier) }   // tweak later (negative moves it up)
    var floatingCoverRotation: Double { 8 }

    var cardMaxHeight: CGFloat { Theme.TimelineMomentCard.cardMaxHeight(for: tier) }
    var iconSize: CGFloat { Theme.TimelineMomentCard.customIconSize(for: tier) }
    var iconRotation: Double { 8 }
    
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
                    if event.coverLocation?.lowercased() == "left" {
                        coverLeftImageCard
                    } else {
                        coverRightImageCard
                    }
                } else {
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
                        .offset(x: customIconOffset.x, y: customIconOffset.y)
                        .rotationEffect(.degrees(-Theme.TimelineMomentCard.customIconTopLeftRotation(for: tier)))
                }
        }
        .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
        .allowsHitTesting(false)
        //.clipShape(ConcentricRectangle())
    }

    
    var baseCard: some View {
        ZStack() {
            eventIconOverlay
            VStack(alignment: .leading) {
                HStack(alignment: .center, spacing: 10) {
                    
                    dateChip
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 5) {
                        
                        Text(event.title)
                            .modifier(Theme.Typography.TinyTitleStyle())
                            .foregroundStyle(.primary)
                        
                        if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(event.body)
                                .modifier(Theme.Typography.TinyCaptionStyle())
                                .foregroundStyle(.primary.opacity(0.50))
                                .lineSpacing(2)
                                .lineLimit(1)
                        }
                        
                        HStack() {
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                locationPill(locationName)
                                    .padding(.top, 2)
                            }
                            
                            Image("event-moment-icon")
                                .resizable()
                                .scaledToFit()
                                .frame(width: Theme.TimelineMomentCard.eventTypeIconSize(for: tier), height: Theme.TimelineMomentCard.eventTypeIconSize(for: tier))
                                .allowsHitTesting(false)
                        }
                    }
                    .padding(.top)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .frame(maxWidth: .infinity, maxHeight: cardMaxHeight, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            .containerShape(.rect(cornerRadius: cornerRadius))
        }
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(Theme.Colors.primary.opacity(0.98), lineWidth: 2)
        )
    }
    
    var coverLeftImageCard: some View {
        ZStack() {
            floatingCover
                .offset(x: -floatingCoverOffsetX, y: -floatingCoverOffsetY)
                .rotationEffect(.degrees(-floatingCoverRotation))
                .zIndex(999)
            
            eventIconOverlay

            // Background glass card
            VStack(alignment: .leading) {

                // Main content (title/body/location)
                
                HStack(alignment: .center, spacing: 5) {
                    
                    Spacer(minLength: floatingCoverWidth)
                    VStack(alignment: .leading, spacing: 5) {
                    

                        Text(event.title)
                            .modifier(Theme.Typography.TinyTitleStyle())
                            .foregroundStyle(.primary)
                        
                        if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(event.body)
                                .modifier(Theme.Typography.TinyCaptionStyle())
                                .foregroundStyle(.primary.opacity(0.50))
                                .lineSpacing(2)
                                .lineLimit(1)
                        }
                        
                        HStack(spacing: 2) {
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                locationPill(locationName)
                                    .padding(.top, 2)
                            }
                            
                            Image("event-moment-icon")
                                .resizable()
                                .scaledToFit()
                                .frame(width: Theme.TimelineMomentCard.eventTypeIconSize(for: tier), height: Theme.TimelineMomentCard.eventTypeIconSize(for: tier))
                                .allowsHitTesting(false)
                        }

                        //Spacer(minLength: 8)
                        
                    }
                    .padding(.top)
                    
                    // ✅ Date chip positioned to “work around” the cover
                    // Start it near the top-left of the card; you can tweak offsets.
                    dateChip
                        .padding(.top)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .frame(maxHeight: cardMaxHeight)
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            .containerShape(.rect(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.Colors.primary.opacity(0.98), lineWidth: 2)
            )

        }
    }
    
    var coverRightImageCard: some View {
        ZStack() {
            floatingCover
                .offset(x: floatingCoverOffsetX, y: -floatingCoverOffsetY)
                .rotationEffect(.degrees(floatingCoverRotation))
                .zIndex(999)
            
            eventIconOverlay

            // Background glass card
            VStack(alignment: .leading) {

                // Main content (title/body/location)
                
                HStack(alignment: .center, spacing: 10) {
                    
                    // ✅ Date chip positioned to “work around” the cover
                    // Start it near the top-left of the card; you can tweak offsets.
                    dateChip
                        .padding(.top)
                    
                    //Spacer(minLength: floatingCoverWidth)
                    VStack(alignment: .leading, spacing: 5) {
                    

                        Text(event.title)
                            .modifier(Theme.Typography.TinyTitleStyle())
                            .foregroundStyle(.primary)
                        
                        if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(event.body)
                                .modifier(Theme.Typography.TinyCaptionStyle())
                                .foregroundStyle(.primary.opacity(0.50))
                                .lineSpacing(2)
                                .lineLimit(1)
                        }
                        
                        HStack(spacing: 2) {
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                locationPill(locationName)
                                    .padding(.top, 2)
                            }
                            
                            Image("event-moment-icon")
                                .resizable()
                                .scaledToFit()
                                .frame(width: Theme.TimelineMomentCard.eventTypeIconSize(for: tier), height: Theme.TimelineMomentCard.eventTypeIconSize(for: tier))
                                .allowsHitTesting(false)
                            
                        }
                        
                    }
                    .padding(.top)
                    Spacer(minLength: floatingCoverWidth)
                }
                .padding(.horizontal)
                .padding(.bottom)
                
            }
            .frame(maxHeight: cardMaxHeight)
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            .containerShape(.rect(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Theme.Colors.primary.opacity(0.98), lineWidth: 2)
            )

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
private extension TimelineMomentCardView {


    
    var dateChip: some View {
        VStack() {
            Text(event.eventDate.formatted(.dateTime.month(.abbreviated)).uppercased())
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .tracking(0.8)
                .padding(.horizontal, 11)
                .padding(.vertical, 2)
                // Apply ConcentricRectangle to just this text
                .background(
                    ConcentricRectangle()
                        .fill(Theme.Colors.secondary.opacity(0.35))
                        .frame(width: Theme.TimelineMomentCard.dateChipMonthBGSize(for: tier).width, height: Theme.TimelineMomentCard.dateChipMonthBGSize(for: tier).height)
                )
            
            Text(event.eventDate.formatted(.dateTime.day(.twoDigits)))
                .modifier(Theme.Typography.SmallTitleStyle())
                .foregroundStyle(.primary)
                .frame(height: Theme.TimelineMomentCard.dateChipCenterHeight(for: tier))
            
            Text(event.eventDate.formatted(.dateTime.year()))
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(.secondary.opacity(0.85))
        }
        .frame(width: Theme.TimelineMomentCard.dateChipFrameWidth(for: tier))
        .padding(.vertical, 3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.thinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .containerShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
    
    func locationPill(_ name: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "mappin.and.ellipse")
                .modifier(Theme.Typography.TinyHeadlineStyle())
            Text(name)
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .lineLimit(1)
        }
        .foregroundStyle(.secondary.opacity(0.92))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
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
#Preview("Timeline Moment Card") {
    let sample = Event(
        id: "preview",
        coverLocation: "right",
        iconLocation: "topleft",
        eventDate: Calendar.current.date(from: DateComponents(year: 2024, month: 1, day: 29))!,
        title: "Late-night drive",
        body: "We took the long way home, windows down, and talked about everything we want to build together.",
        type: .moment,
        photoRefs: nil,
        coverImageRef: "couples/preview/events/preview/cover.jpg",
        icon: .init(kind: .emoji, emoji: "🎸", photoRef: nil),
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
        TimelineMomentCardView(event: sample, coverImage: nil)
            .padding(.horizontal, 16)
            .padding(.top, 24)
    }
    .installThemeDeviceTier()
}

