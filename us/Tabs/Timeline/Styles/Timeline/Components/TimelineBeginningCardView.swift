//
//  TimelineBeginningCardView.swift
//  us
//
//  Created by Grant Rosario on 2/16/26.
//

import SwiftUI
import PhotosUI
import UIKit
import Kingfisher

struct TimelineBeginningCardView: View {
    
    @Environment(\.themeDeviceTier) private var tier
    
    let thumbnailRef: String?
    let thumbnailURL: String?
    let date: Date
    
    private var cardCornerRadius: CGFloat {Theme.Layout.cardCornerRadius(for: tier)}
    private var imageWidth: CGFloat {Theme.TimelineBeginningCard.imageWidth(for: tier)}
    private var cardHeight: CGFloat {Theme.TimelineBeginningCard.cardHeight(for: tier)}
    private var eventThumbnailURL: URL? {
        guard let s = thumbnailURL, !s.isEmpty else { return nil }
        return URL(string: s)
    }
    
    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var photoStore: PhotoStore
    @Environment(\.displayScale) private var displayScale

    @State private var remoteURL: URL?
    @State private var pickerItem: PhotosPickerItem?
    @State private var localThumbnail: UIImage?
    
    init(
        thumbnailRef: String? = nil,
        thumbnailURL: String? = nil,
        date: Date,
        onPickedThumbnailData: @escaping (Data) async -> Void = { _ in }
    ) {
        self.thumbnailRef = thumbnailRef
        self.thumbnailURL = thumbnailURL
        self.date = date
    }
    
    func formattedFullDate(_ date: Date) -> String {
        let calendar = Calendar.current

        let weekday = date.formatted(.dateTime.weekday(.wide))   // Tuesday
        let month = date.formatted(.dateTime.month(.wide))       // September
        let day = calendar.component(.day, from: date)           // 20
        let year = calendar.component(.year, from: date)         // 2012

        return "\(weekday),\n\(month) \(day)\(dayOrdinalSuffix(day)), \(year)"
    }

    func dayOrdinalSuffix(_ day: Int) -> String {
        // 11th, 12th, 13th are special cases
        let tens = day % 100
        if tens >= 11 && tens <= 13 { return "th" }

        switch day % 10 {
        case 1: return "st"
        case 2: return "nd"
        case 3: return "rd"
        default: return "th"
        }
    }

    
    var body: some View {
        VStack() {
            
            // MARK: Header
            
            // MARK: Content Row
            HStack(alignment: .top) {
                
                // MARK: Left "Photo" area (button)
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    leftPhotoArea
                }
                .buttonStyle(.plain)
                .onChange(of: pickerItem) { _, newItem in
                    guard let newItem else { return }
                    Task { await handlePickedItem(newItem) }
                }
                
                rightContent
                    .frame(height: cardHeight, alignment: .center)
            }
        }
        .frame(height: cardHeight)
        .clipShape(.rect(cornerRadius: cardCornerRadius))
        .glassEffect(.regular, in: .rect(cornerRadius: cardCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .stroke(Theme.Colors.primary, lineWidth: 2)
        )
    }
    
    private var rightContent: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Rectangle().fill(Theme.Colors.dark.opacity(0.5)).frame(height: 1)

                Text("Our beginning")
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .foregroundStyle(.primary.opacity(0.85))
                    .fixedSize()
                    .textCase(.uppercase)
                    .tracking(1.2)

                Rectangle().fill(Theme.Colors.dark.opacity(0.5)).frame(height: 1)
            }

            Text(formattedFullDate(date))
                .modifier(Theme.Typography.SmallPlaywriteHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, Theme.TimelineBeginningCard.rightContentTrailingPadding(for: tier))
        //.padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Left Photo Area
private extension TimelineBeginningCardView {
    
    var leftImageShape: some Shape {
        UnevenRoundedRectangle(
            topLeadingRadius: cardCornerRadius,
            bottomLeadingRadius: cardCornerRadius,
            bottomTrailingRadius: 0,
            topTrailingRadius: 0
        )
    }

    @ViewBuilder
    var leftPhotoArea: some View {
        ZStack {
            if let img = localThumbnail {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()

            } else if let url = eventThumbnailURL {
                KFImage(url)
                    .setProcessor(
                        DownsamplingImageProcessor(
                            size: CGSize(
                                width: imageWidth * displayScale,
                                height: cardHeight * displayScale
                            )
                        )
                    )
                    .fade(duration: 0.18)
                    .resizable()
                    .scaledToFill()

            } else if let remoteURL {
                KFImage(remoteURL)
                    .setProcessor(
                        DownsamplingImageProcessor(
                            size: CGSize(
                                width: imageWidth * displayScale,
                                height: cardHeight * displayScale
                            )
                        )
                    )
                    .fade(duration: 0.18)
                    .resizable()
                    .scaledToFill()
            } else {
                // Placeholder (nil/empty)
                VStack(spacing: 11) {
                    Image(systemName: "plus")
                        .modifier(Theme.Typography.SmallHeadlineStyle())
                        .foregroundStyle(.white)
                        .padding(7)
                        .background(
                            Circle().fill(Theme.Colors.primary)
                        )
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                        .shadow(color: .black.opacity(0.15), radius: 3, y: 1)

                    Text("Upload a photo\nof the day it all started")
                        .modifier(Theme.Typography.TinyHeadlineStyle())
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                }
                .padding(.horizontal, 10)
            }
            
        }
        .frame(width: imageWidth, height: cardHeight)
        .clipped()
        .clipShape(leftImageShape)
        .contentShape(Rectangle())
        .task(id: thumbnailRef) {
            // ✅ If Firestore has a URL already, do NOT resolve via network.
            guard eventThumbnailURL == nil else { return }
            guard localThumbnail == nil else { return }

            do {
                remoteURL = try await photoStore.resolveDownloadURL(forStoragePath: thumbnailRef)
            } catch {
                remoteURL = nil
            }
        }
    }

    
    func handlePickedItem(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let uiImage = UIImage(data: data)
            else { return }

            // Process: downsample + crop (tune as needed)
            let maxDimension: CGFloat = 1400
            let aspect: CGFloat = imageWidth / cardHeight  // match the visible frame aspect

            guard
                let resized = uiImage.resized(maxDimension: maxDimension),
                let cropped = resized.centerCropped(toAspect: aspect),
                let jpg = cropped.jpegData(compressionQuality: 0.82)
            else { return }

            // Update UI immediately
            await MainActor.run {
                self.localThumbnail = cropped
            }

            // Let the caller upload + save Firestore ref
            Task {
                await coupleStore.uploadBeginningThumbnail(from: jpg)
            }

        } catch {
            // keep silent for now; later you can surface toasts if you want
        }
    }
}


#Preview("Timeline Beginning Card") {

    let customDate = Calendar.current.date(
        from: DateComponents(year: 2012, month: 6, day: 29)
    )!

    let session = SessionStore()
    let userProfileStore = UserProfileStore(sessionStore: session)
    let coupleStore = CoupleStore(
        sessionStore: session,
        userProfileStore: userProfileStore
    )
    let photoStore = PhotoStore(
        sessionStore: session,
        coupleStore: coupleStore
    )

    TimelineBeginningCardView(
        thumbnailRef: nil,
        date: customDate,
        onPickedThumbnailData: { _ in }
    )
    .environmentObject(userProfileStore)
    .environmentObject(photoStore)
    .environmentObject(coupleStore)
    .padding()
    .background(
        ZStack {
            LinearGradient(
                colors: [
                    Theme.Colors.primary.opacity(0.1),
                    .white
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    .white.opacity(0.25),
                    .clear
                ],
                center: .topLeading,
                startRadius: 50,
                endRadius: 500
            )
        }
    )
    .installThemeDeviceTier()
}

