//
//  ViewEventPhotoContainer.swift
//  us
//
//  Created by Grant Rosario on 2/10/26.
//

//import SwiftUI
//import UIKit
//
//struct ViewEventPhotoContainer: View {
//    /// Raw image bytes (your current draft state)
//    let photoDatas: [Data]
//    @Binding var coverIndex: Int?
//
//    // Tweak once, and everything rebalances nicely
//    private let thumbSize = CGSize(width: 84, height: 104)
//    private let cornerRadius: CGFloat = 16
//    private let spacing: CGFloat = 10
//    
//    // overlap + tilts
//    private let overlap: CGFloat = 16
//    private let tilts: [Double] = [-13, 7, 12, -9, 4, 15, -6, -13, 6, 9]
//    
//    private let fadeWidth: CGFloat = 48
//    private let rightCutoff: CGFloat = 44
//
//    @State private var isPresentingViewer = false
//    @State private var selectedIndex: Int = 0
//
//    var body: some View {
//        if photoDatas.isEmpty {
//            EmptyView()
//        } else {
//            HStack(spacing: 0) {
//                ScrollView(.horizontal, showsIndicators: false) {
//                    HStack(spacing: -overlap) {
//                        ForEach(photoDatas.indices, id: \.self) { i in
//                            Button {
//                                selectedIndex = i
//                                isPresentingViewer = true
//                            } label: {
//                                ZStack(alignment: .topLeading) {
//                                    thumbnail(for: photoDatas[i])
//                                        .frame(width: thumbSize.width, height: thumbSize.height)
//                                        .rotationEffect(.degrees(tilts[i % tilts.count]))
//                                        .shadow(radius: 2, y: 1)
//                                        .zIndex(-Double(i))
//                                    if coverIndex == i {
//                                        Text("★")
//                                            .font(.caption.weight(.bold))
//                                            .foregroundStyle(.white)
//                                            .padding(6)
//                                            .background(.black.opacity(0.45))
//                                            .clipShape(Circle())
//                                            .padding(6)
//                                    }
//                                }
//                            }
//                            .buttonStyle(.plain)
//                            .accessibilityLabel("Photo \(i + 1) of \(photoDatas.count)")
//                        }
//                    }
//                    .padding(.vertical, 6)
//                    .padding(.horizontal, 6)
//                }
//                .scrollClipDisabled()
//                .fullScreenCover(isPresented: $isPresentingViewer) {
//                    EventPhotoViewer(
//                        photoDatas: photoDatas,
//                        startIndex: selectedIndex,
//                        coverIndex: $coverIndex
//                    )
//                }
//                // This mask creates the right-side fade, regardless of screen width
//                .mask {
//                    HStack(spacing: 0) {
//                        Rectangle() // fully visible
//                        LinearGradient(
//                            gradient: Gradient(colors: [.black, .clear]),
//                            startPoint: .leading,
//                            endPoint: .trailing
//                        )
//                        .frame(width: fadeWidth)
//                    }
//                }
//
//                // This is the “cut off sooner” gutter
//                Color.clear
//                    .frame(width: rightCutoff)
//            }
//            .frame(height: thumbSize.height + 12)
//        }
//    }
//
//    @ViewBuilder
//    private func thumbnail(for data: Data) -> some View {
//        if let image = UIImage(data: data) {
//            Image(uiImage: image)
//                .resizable()
//                .scaledToFill()
//                .frame(width: thumbSize.width, height: thumbSize.height)
//                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
//                .overlay(
//                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
//                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
//                )
//                .shadow(radius: 2, y: 1)
//        } else {
//            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
//                .fill(.thinMaterial)
//                .frame(width: thumbSize.width, height: thumbSize.height)
//                .overlay(
//                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
//                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
//                )
//        }
//    }
//}

//#Preview {
//    // Some fake images for preview
//    let datas: [Data] = [
//        UIImage(systemName: "photo")!.pngData()!,
//        UIImage(systemName: "heart.fill")!.pngData()!,
//        UIImage(systemName: "flag.fill")!.pngData()!
//    ]
//
//    return VStack(alignment: .leading, spacing: 16) {
//        Text("Selected photos")
//            .font(.headline)
//
//        EventPhotoContainer(photoDatas: datas)
//    }
//    .padding()
//}

