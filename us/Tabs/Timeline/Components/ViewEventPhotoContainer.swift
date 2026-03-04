//
//  ViewEventPhotoContainer.swift
//  us
//
//  Created by Grant Rosario on 2/10/26.
//

import SwiftUI
import UIKit
import Kingfisher

struct ViewEventPhotoContainer: View {
    /// Photo document IDs stored on the Event (event.photoRefs)
    let photoIds: [String]
    @Environment(\.themeDeviceTier) private var tier

    @EnvironmentObject private var photoStore: PhotoStore

    private var thumbSize: CGSize{CGSize(width: Theme.Event.viewEventThumbnailSize(for: tier).width, height: Theme.Event.viewEventThumbnailSize(for: tier).height)}
    
    private let cornerRadius: CGFloat = Theme.Layout.buttonCornerRadius
    private let overlap: CGFloat = 6
    private let tilts: [Double] = [-13, 7, -2, -11, 4, 15, -6, -13, 6, 9]

    /// Cache resolved download URLs by thumb storage path
    @State private var urlByThumbPath: [String: URL] = [:]

    @State private var isPresentingViewer = false
    @State private var selectedIndex: Int = 0
    
    private func orderedOriginalPaths() -> [String] {
        let photosById: [String: Photo] = Dictionary(uniqueKeysWithValues: photoStore.photos.compactMap { p in
            guard let id = p.id else { return nil }
            return (id, p)
        })

        return photoIds.compactMap { id in
            guard let p = photosById[id] else { return nil }
            return p.storagePath
        }
    }

    var body: some View {
        let thumbPaths = orderedThumbPaths()
        let originalPaths = orderedOriginalPaths()

        if thumbPaths.isEmpty {
            EmptyView()
        } else {
            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: -overlap) {
                        ForEach(Array(thumbPaths.enumerated()), id: \.offset) { i, thumbPath in
                            Button {
                                selectedIndex = i
                                isPresentingViewer = true
                            } label: {
                                thumbnail(forThumbPath: thumbPath, index: i)
                                    .frame(width: thumbSize.width, height: thumbSize.height)
                                    .rotationEffect(.degrees(tilts[i % tilts.count]))
                                    .shadow(radius: 5, y: 1)
                                    .zIndex(-Double(i))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Photo \(i + 1) of \(thumbPaths.count)")
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 6)
                }
                .scrollClipDisabled()
            }
            .fullScreenCover(isPresented: $isPresentingViewer) {
                FullScreenPhotoViewer(
                    originalPaths: originalPaths,
                    startIndex: min(selectedIndex, max(0, originalPaths.count - 1))
                )
                .environmentObject(photoStore)
            }
        }
    }

    // photoIds -> Photo -> storagePath -> thumbPath
    private func orderedThumbPaths() -> [String] {
        let photosById: [String: Photo] = Dictionary(uniqueKeysWithValues: photoStore.photos.compactMap { p in
            guard let id = p.id else { return nil }
            return (id, p)
        })

        return photoIds.compactMap { id in
            guard let p = photosById[id] else { return nil }
            return thumbPath(fromOriginalPath: p.storagePath)
        }
    }

    private func thumbPath(fromOriginalPath originalPath: String) -> String {
        // matches PhotoRepository.thumbnailPath(forOriginalPath:)
        let url = URL(fileURLWithPath: originalPath)
        let base = url.deletingPathExtension().path
        return base + "_thumb.jpg"
    }

    @ViewBuilder
    private func thumbnail(forThumbPath thumbPath: String, index: Int) -> some View {
        if let url = urlByThumbPath[thumbPath] {
            KFImage(
                source: Source.network(
                    KF.ImageResource(downloadURL: url, cacheKey: thumbPath)
                ))
                .resizable()
                .scaledToFill()
                .frame(width: thumbSize.width, height: thumbSize.height)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.light, lineWidth: 3)
                )
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.thinMaterial)
                .frame(width: thumbSize.width, height: thumbSize.height)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
                )
                .task {
                    // Resolve once per thumb path (PhotoStore dedupes in-flight tasks)
                    if urlByThumbPath[thumbPath] == nil {
                        do {
                            let url = try await photoStore.resolveDownloadURL(forStoragePath: thumbPath)
                            urlByThumbPath[thumbPath] = url
                        } catch {
                            // keep placeholder on failure
                        }
                    }
                }
        }
    }
}

#Preview("ViewEventPhotoContainer") {
    let photoIds = ["p1", "p2", "p3", "p4", "p5"]

    let photoStore = PreviewStores.photoStoreForEventPreview(photoIds: photoIds)

    return ViewEventPhotoContainer(photoIds: photoIds)
        .environmentObject(photoStore)
        .padding()
        .installThemeDeviceTier()
}
