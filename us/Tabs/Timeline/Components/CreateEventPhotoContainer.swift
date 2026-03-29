//
//  EventPhotoContainer.swift
//  us
//
//  Created by Grant Rosario on 2/9/26.
//

import SwiftUI
import UIKit
import PhotosUI
import SwiftyCrop
import UniformTypeIdentifiers
import ImageIO

struct EventPhotoContainer: View {
    /// Raw image bytes (your current draft state)
    @Binding var photoDatas: [Data]
    @Binding var coverIndex: Int?
    @Binding var coverImageData: Data?
    @Binding var selectedPhotoItems: [PhotosPickerItem]

    // Tweak once, and everything rebalances nicely
    private let thumbSize = CGSize(width: 90, height: 90)
    private let cornerRadius: CGFloat = 16
    private let spacing: CGFloat = 10
    
    let coverAspect: CGFloat

    @State private var isPresentingCropper = false
    @State private var croppingIndex: Int = 0

    var body: some View {
        if photoDatas.isEmpty {
            EmptyView()
        } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: spacing) {
                        ForEach(photoDatas.indices, id: \.self) { i in
                            Button {
                                coverIndex = i
                                croppingIndex = i
                                
                                if let image = UIImage(data: photoDatas[i]),
                                   let cropped = image.centerCropped(toAspect: coverAspect),
                                   let resized = cropped.resized(maxDimension: 800),
                                   let data = resized.heicData(compressionQuality: 0.65) {
                                    coverImageData = data
                                }
                                
                                isPresentingCropper = true
                            } label: {
                                thumbnail(for: photoDatas[i])
                                    .frame(width: thumbSize.width, height: thumbSize.height)
                                    .overlay(alignment: .topTrailing) {
                                        Button {
                                            deletePhoto(at: i)
                                        } label: {
                                            Image(systemName: "xmark")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(6)
                                                .background(.black.opacity(0.55))
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)
                                        .padding(6)
                                    }
                                    .overlay(alignment: .bottom) {
                                        if coverIndex == i {
                                            Text("Cover Photo")
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(.white)
                                                .padding(.vertical, 4)
                                                .padding(.horizontal, 5)
                                                .background(.black.opacity(0.6), in: Capsule())
                                                .padding(.bottom, 6)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Photo \(i + 1) of \(photoDatas.count)")
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 6)
                }
                .scrollClipDisabled()
                .sheet(isPresented: $isPresentingCropper) {
                    if let uiImage = uiImageForCroppingIndex() {
                        // NOTE: If you hit nav issues in a sheet, wrap in NavigationView per SwiftyCrop README.
                        NavigationView {
                            SwiftyCropView(
                                imageToCrop: uiImage,
                                maskShape: .rectangle,
                                configuration: SwiftyCropConfiguration(// 4:5 etc.
                                    rectAspectRatio: coverAspect,
                                    colors: SwiftyCropConfiguration.Colors(
                                        saveButtonBackground: Theme.Colors.primary
                                    )
                                )
                            ) { croppedImage in
                                // croppedImage is a UIImage? (depending on library version); handle safely
                                if let croppedImage,
                                   let resized = croppedImage.resized(maxDimension: 800),
                                   let data = resized.heicData(compressionQuality: 0.65) {
                                    coverImageData = data
                                }
                                isPresentingCropper = false
                            }
                            .id(coverAspect)
                        }
                    } else {
                        VStack(spacing: 12) {
                            Text("Couldn’t load image.")
                            Button("Close") { isPresentingCropper = false }
                        }
                        .padding()
                    }
                }
        }
    }
    
    private func deletePhoto(at index: Int) {
        guard photoDatas.indices.contains(index) else { return }
        
        if selectedPhotoItems.indices.contains(index) {
            selectedPhotoItems.remove(at: index)
        }

        photoDatas.remove(at: index)

        // If we deleted everything, clear cover too
        guard !photoDatas.isEmpty else {
            coverIndex = nil
            coverImageData = nil
            return
        }

        // Keep coverIndex stable
        if let c = coverIndex {
            if c == index {
                // Deleted the cover source image -> default to first remaining
                coverIndex = 0
                coverImageData = nil // force user to crop again (new cover source)
            } else if c > index {
                coverIndex = c - 1
            }
        } else {
            coverIndex = 0
        }

        // If we were cropping something that got removed, clamp
        if croppingIndex >= photoDatas.count {
            croppingIndex = max(0, photoDatas.count - 1)
        }
    }
    
    private func uiImageForCroppingIndex() -> UIImage? {
        guard photoDatas.indices.contains(croppingIndex) else { return nil }
        return UIImage(data: photoDatas[croppingIndex])
    }


    @ViewBuilder
    private func thumbnail(for data: Data) -> some View {
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: thumbSize.width, height: thumbSize.height)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
                )
                .shadow(radius: 2, y: 1)
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.thinMaterial)
                .frame(width: thumbSize.width, height: thumbSize.height)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
                )
        }
    }
}

// MARK: - HEIC Encoding
//private extension UIImage {
//    func heicData(compressionQuality: CGFloat) -> Data? {
//        let mutableData = NSMutableData()
//
//        guard let destination = CGImageDestinationCreateWithData(
//            mutableData,
//            UTType.heic.identifier as CFString,
//            1,
//            nil
//        ) else { return nil }
//
//        let options = [kCGImageDestinationLossyCompressionQuality: compressionQuality] as CFDictionary
//
//        if let cgImage = self.cgImage {
//            CGImageDestinationAddImage(destination, cgImage, options)
//        } else {
//            let renderer = UIGraphicsImageRenderer(size: size)
//            let rendered = renderer.image { _ in
//                self.draw(in: CGRect(origin: .zero, size: size))
//            }
//            guard let cg = rendered.cgImage else { return nil }
//            CGImageDestinationAddImage(destination, cg, options)
//        }
//
//        guard CGImageDestinationFinalize(destination) else { return nil }
//        return mutableData as Data
//    }
//}


#Preview("EventPhotoContainer") {
    struct PreviewHost: View {
        @State private var datas: [Data] = {
            let images: [UIImage] = [
                UIImage(systemName: "sparkles")!,
                UIImage(systemName: "heart.fill")!,
                UIImage(systemName: "flag.fill")!,
                UIImage(systemName: "photo")!,
                UIImage(systemName: "calendar")!,
            ]
            return images.compactMap { $0.pngData() }
        }()

        @State private var selectedPhotoItems: [PhotosPickerItem] = []

        @State private var coverIndex: Int? = 1
        @State private var coverImageData: Data? = nil
        
        private let coverAspect: CGFloat = 29.0 / 15.0

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Text("Selected photos")
                    .font(.headline)

                EventPhotoContainer(
                    photoDatas: $datas,
                    coverIndex: $coverIndex,
                    coverImageData: $coverImageData,
                    selectedPhotoItems: $selectedPhotoItems,
                    coverAspect: coverAspect
                )

                Text("Cover index: \(coverIndex.map(String.init) ?? "nil")")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text("Cover cropped bytes: \(coverImageData?.count ?? 0)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
    }

    return PreviewHost()
}


