//
//  TimelineMilestoneCardView.swift
//  us
//
//  Created by Grant Rosario on 2/23/26.
//

import SwiftUI
import UIKit
import Kingfisher

/// Card UI for `Event.EventType.moment`
struct TimelineMilestoneCardView: View {
    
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
        Theme.TimelineMilestoneCard.floatingCoverSize(for: tier)
    }
    private var customIconOffset: CGPoint {
        switch event.iconLocation?.lowercased() ?? "topleft" {
        case "topleft": Theme.TimelineMilestoneCard.customIconTopLeftOffset(for: tier)
        case "topright":
            Theme.TimelineMilestoneCard.customIconTopRightOffset(for: tier)
        default:
            Theme.TimelineMilestoneCard.customIconTopLeftOffset(for: tier)
        }
    }
    
    var photoCount: Int { event.photoRefs?.count ?? 0 }
    var floatingCoverHeight: CGFloat { floatingCoverSize.height }
    var floatingCoverWidth: CGFloat { floatingCoverSize.width }
    var floatingCoverOffsetX: CGFloat { Theme.TimelineMilestoneCard.floatingCoverXOffset(for: tier) }
    var floatingCoverOffsetY: CGFloat { Theme.TimelineMilestoneCard.floatingCoverYOffset(for: tier) }   // tweak later (negative moves it up)

    var iconSize: CGFloat { Theme.TimelineMilestoneCard.customIconSize(for: tier) }
    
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
                }
        }
        .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
        .allowsHitTesting(false)
    }

    
    var baseCard: some View {
        ZStack() {
            VStack() {
                HStack(alignment: .bottom) {
                    
                    VStack(alignment: .leading, spacing: 7) {
                        
                        Text(event.title)
                            .modifier(Theme.Typography.TinyTitleStyle())
                            .foregroundStyle(.primary)
                        
                        if !event.body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(event.body)
                                .modifier(Theme.Typography.TinyCaptionStyle())
                                .foregroundStyle(.primary.opacity(0.50))
                                .lineSpacing(2)
                                .lineLimit(2)
                        }
                        
                        datePill
                        
                        HStack() {
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(locationName)
                                    .modifier(Theme.Typography.TinyHeadlineStyle())
                                    .opacity(0.5)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.trailing, Theme.TimelineMilestoneCard.rightCardContentTrailingPadding(for: tier))
                    }
                    .padding(.top)
                    .frame(maxWidth: Theme.TimelineMilestoneCard.cardSize(for: tier).width, maxHeight: Theme.TimelineMilestoneCard.cardSize(for: tier).height, alignment: .leading)

                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            .containerShape(.rect(cornerRadius: cornerRadius))
            .overlay(alignment: .bottomTrailing) {
                Image("event-milestone-icon")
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
            
            eventIconOverlay
            
        }
    }
    
    var coverLeftImageCard: some View {
        HStack() {
            ZStack() {
                floatingCover
                    .offset(x: -floatingCoverOffsetX, y: -floatingCoverOffsetY)
                    .zIndex(999)
                
                Image("event-milestone-flag")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Theme.TimelineMilestoneCard.flagSize(for: tier).width, height: Theme.TimelineMilestoneCard.flagSize(for: tier).height)
                    .offset(x: Theme.TimelineMilestoneCard.flagLeftOffset(for: tier).x, y:Theme.TimelineMilestoneCard.flagLeftOffset(for: tier).y)
                
                // Background glass card
                VStack() {
                    
                    // Main content (title/body/location)
                    
                    HStack(alignment: .center, spacing: 0) {
                        
                        VStack(alignment: .center, spacing: Theme.TimelineMilestoneCard.cardContentSpacing(for: tier)) {
                            
                            Text(event.title)
                                .modifier(Theme.Typography.TinyTitleStyle())
                                .foregroundStyle(.primary)
                            
                            datePill

                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(locationName)
                                    .modifier(Theme.Typography.TinyHeadlineStyle())
                                    .opacity(0.5)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.top)
                    }
                    .padding(.trailing, Theme.TimelineMilestoneCard.leftCardContentTrailingPadding(for: tier))
                    .padding(.leading, Theme.TimelineMilestoneCard.leftCardContentLeadingPadding(for: tier))
                    .padding(.bottom)
                }
                .frame(maxWidth:Theme.TimelineMilestoneCard.cardSize(for: tier).width, maxHeight: Theme.TimelineMilestoneCard.cardSize(for: tier).height)
                .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
                .containerShape(.rect(cornerRadius: cornerRadius))
                .overlay(alignment: .bottomTrailing) {
                    Image("event-milestone-icon")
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
                
                eventIconOverlay
                
            }
        }
        .offset(x: floatingCoverOffsetX/2)
    }
    
    var coverRightImageCard: some View {
        HStack() {
            ZStack() {
                floatingCover
                    .offset(x: floatingCoverOffsetX, y: -floatingCoverOffsetY)
                    .zIndex(999)
                
                Image("event-milestone-flag")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Theme.TimelineMilestoneCard.flagSize(for: tier).width, height: Theme.TimelineMilestoneCard.flagSize(for: tier).height)
                    .offset(x: Theme.TimelineMilestoneCard.flagRightOffset(for: tier).x, y:Theme.TimelineMilestoneCard.flagRightOffset(for: tier).y)
                
                // Background glass card
                VStack() {
                    
                    //Spacer()
                    
                    // Main content (title/body/location)
                    
                    HStack(alignment: .bottom, spacing: 0) {
                        
                        //Spacer()
                        //Spacer(minLength: floatingCoverWidth)
                        VStack(alignment: .center, spacing: 10) {
                            
                            Text(event.title)
                                .modifier(Theme.Typography.TinyTitleStyle())
                                .foregroundStyle(.primary)
                            
                            datePill
                            
                            if let locationName = event.location?.name,
                               !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(locationName)
                                    .modifier(Theme.Typography.TinyHeadlineStyle())
                                    .opacity(0.5)
                                    .lineLimit(1)
                            }
                            
                        }
                        .padding(.top)
                        //Spacer(minLength: floatingCoverWidth)
                    }
                    //.frame(alignment: .center)
                    .padding(.trailing, Theme.TimelineMilestoneCard.rightCardContentTrailingPadding(for: tier))
                    .padding(.leading, Theme.TimelineMilestoneCard.rightCardContentLeadingPadding(for: tier))
                    .padding(.bottom)
                    
                }
                .frame(maxWidth:Theme.TimelineMilestoneCard.cardSize(for: tier).width, maxHeight: Theme.TimelineMilestoneCard.cardSize(for: tier).height)
                
                .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
                .containerShape(.rect(cornerRadius: cornerRadius))
                .overlay(alignment: .bottomLeading) {
                    Image("event-milestone-icon")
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
                
                eventIconOverlay
                
            }
        }
        .offset(x: -floatingCoverOffsetX/2)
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
private extension TimelineMilestoneCardView {

    
    var datePill: some View {
        HStack() {
            Text(event.eventDate.formatted(.dateTime.month(.abbreviated)).uppercased())
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .tracking(0.8)
                .padding(.horizontal, 3)
                .padding(.vertical, 3)
                // Apply ConcentricRectangle to just this text
                .background(
                    ConcentricRectangle()
                        .fill(Theme.Colors.secondary.opacity(0.35))
                        .frame(minWidth: Theme.TimelineMilestoneCard.datePillMonthWidth(for: tier))
                )
            
            Text(event.eventDate.formatted(.dateTime.day(.twoDigits)))
                .modifier(Theme.Typography.TinyTitleStyle())
                .foregroundStyle(.primary)
                .padding(.leading, 3)
                .frame(minWidth: Theme.TimelineMilestoneCard.datePillCenterWidth(for: tier))
            
            
            Text(event.eventDate.formatted(.dateTime.year()))
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(.secondary.opacity(0.85))
        }
        .frame(minWidth: Theme.TimelineMilestoneCard.datePillFrameWidth(for: tier))
        .padding(.vertical, 3)
        .padding(.leading,0)
        .padding(.trailing, 2)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(.thinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .containerShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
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
#Preview("Timeline Milestone Card") {
    let sample = Event(
        id: "preview",
        coverLocation: "right",
        iconLocation: "topright",
        eventDate: Calendar.current.date(from: DateComponents(year: 2024, month: 1, day: 2))!,
        title: "Late-night drive",
        body: "We took the long way home, windows down, and talked about everything we want to build together.",
        type: .moment,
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
        TimelineMilestoneCardView(event: sample, coverImage: nil)
            .padding(.horizontal, 16)
            .padding(.top, 24)
    }
    .installThemeDeviceTier()
}


