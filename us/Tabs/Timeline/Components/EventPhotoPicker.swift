//
//  EventPhotoPicker.swift
//  us
//
//  Created by Grant Rosario on 2/9/26.
//

import SwiftUI
import PhotosUI

struct EventPhotoPicker: View {
    /// Called after the user selects photos and we load their image data (for thumbnails).
    @Binding var selectedItems: [PhotosPickerItem]
    
    let onPhotosPicked: ([Data]) -> Void
    let maxSelectionCount: Int
    let helperText: String
    let pickerSize: CGFloat

    @State private var isPickerPresented = false
    @State private var isLoading = false
    @State private var thumbnailDatas: [Data] = []

    // Tweak these and the whole component rebalances
    private let cardCount = 10
    
    init(
        selectedItems: Binding<[PhotosPickerItem]>,
        pickerSize: CGFloat = 24,
        maxSelectionCount: Int = 10,
        helperText: String = "Select up to 10 photos",
        onPhotosPicked: @escaping ([Data]) -> Void
    ) {
        self._selectedItems = selectedItems
        self.pickerSize = pickerSize
        self.maxSelectionCount = maxSelectionCount
        self.helperText = helperText
        self.onPhotosPicked = onPhotosPicked
    }

    var body: some View {
        Button {
            isPickerPresented = true
        } label: {
            ZStack {

                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: pickerSize, weight: .semibold))
                    .foregroundStyle(Theme.Colors.primary)
            }
            .overlay(alignment: .trailing) {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.7)
                        .offset(x: 10)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add photos")
        .photosPicker(
            isPresented: $isPickerPresented,
            selection: $selectedItems,
            maxSelectionCount: maxSelectionCount,
            matching: .images
        )
        .onChange(of: selectedItems) { _, newItems in
            Task { await loadSelectedImages(from: newItems) }
        }
    }
    
    @MainActor
    private func loadSelectedImages(from items: [PhotosPickerItem]) async {
        // If the user clears selection, reset UI too
        if items.isEmpty {
            thumbnailDatas = []
            onPhotosPicked([])
            return
        }

        isLoading = true
        defer { isLoading = false }

        var datas: [Data] = []
        datas.reserveCapacity(min(items.count, cardCount))

        for item in items.prefix(cardCount) {
            if let data = try? await item.loadTransferable(type: Data.self) {
                datas.append(data)
            }
        }

        // Update button thumbnails
        thumbnailDatas = datas

        // Notify parent
        onPhotosPicked(datas)
    }
}


#Preview {
    struct Host: View {
        @State var items: [PhotosPickerItem] = []
        var body: some View {
            EventPhotoPicker(selectedItems: $items, pickerSize: 24) { _ in }
                .padding()
        }
    }
    return Host()
}
