//
//  RemoteEventPhotoContainer.swift
//  us
//
//  Created by Grant Rosario on 3/4/26.
//

import SwiftUI
import Kingfisher

struct RemoteEventPhotoContainer: View {

    struct Item: Identifiable, Hashable {
        enum Source: Hashable {
            case remote(URL)     // Firebase thumb URL
            case local(Data)     // newly picked photo bytes (not uploaded yet)
        }

        let id: String           // remote: photoId, local: "local-<uuid>"
        let source: Source
    }

    @Binding var items: [Item]
    @Binding var coverPhotoRef: String?
    
    let onRemove: (String) -> Void
    let onSelectCover: (String) -> Void

    private let thumbSize = CGSize(width: 90, height: 90)
    private let cornerRadius: CGFloat = 16
    private let spacing: CGFloat = 10

    var body: some View {
        if items.isEmpty {
            EmptyView()
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: spacing) {
                    ForEach(items) { item in
                        Button {
                            onSelectCover(item.id)
                        } label: {
                            thumbView(for: item)
                        }
                        .buttonStyle(.plain)
                            .overlay(alignment: .bottom) {
                                if item.id == coverPhotoRef {
                                    Text("Cover Photo")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .padding(.vertical, 4)
                                        .padding(.horizontal, 6)
                                        .background(.black.opacity(0.6), in: Capsule())
                                        .padding(.bottom, 6)
                                }
                            }
                            .overlay(alignment: .topTrailing) {
                                Button {
                                    remove(item.id)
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
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 6)
            }
            .scrollClipDisabled()
        }
    }
    private func remove(_ photoId: String) {
        items.removeAll { $0.id == photoId }

        // If they deleted the cover, pick a new cover if any remain, else nil.
        if coverPhotoRef == photoId {
            coverPhotoRef = items.first?.id
        }

        onRemove(photoId)
    }
    
    @ViewBuilder
    private func thumbView(for item: Item) -> some View {
        switch item.source {
        case .remote(let url):
            KFImage(url)
                .resizable()
                .scaledToFill()
                .frame(width: thumbSize.width, height: thumbSize.height)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
                )
                .shadow(radius: 2, y: 1)

        case .local(let data):
            if let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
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
            }
        }
    }
}
