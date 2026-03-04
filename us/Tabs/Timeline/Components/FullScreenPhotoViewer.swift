//
//  FullScreenPhotoViewer.swift
//  us
//
//  Created by Grant Rosario on 3/4/26.
//

import SwiftUI
import Kingfisher
import Photos

struct FullScreenPhotoViewer: View {
    let originalPaths: [String]
    let startIndex: Int

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var photoStore: PhotoStore

    @State private var index: Int
    @State private var urlByPath: [String: URL] = [:]
    @State private var isSaving: Bool = false
    @State private var saveErrorMessage: String? = nil
    @State private var showSaveResult: Bool = false
    @State private var saveResultMessage: String = ""

    init(originalPaths: [String], startIndex: Int) {
        self.originalPaths = originalPaths
        self.startIndex = startIndex
        _index = State(initialValue: startIndex)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $index) {
                ForEach(Array(originalPaths.enumerated()), id: \.offset) { i, path in
                    ZStack {
                        if let url = urlByPath[path] {
                            KFImage(
                                source: .network(
                                    KF.ImageResource(downloadURL: url, cacheKey: path)
                                )
                            )
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            ProgressView()
                                .task { await resolve(path: path) }
                        }
                    }
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))

            // Top bar overlay (Close • Counter • Spacer)
            VStack {
                ZStack {
                    // Center counter (true center)
                    Text("\(index + 1) / \(originalPaths.count)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())

                    // Left close button
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(12)
                                .background(.ultraThinMaterial, in: Circle())
                        }

                        Spacer()

                        // Right download button
                        Button {
                            Task { await saveCurrentPhotoToLibrary() }
                        } label: {
                            if isSaving {
                                ProgressView()
                                    .tint(.white)
                                    .frame(width: 44, height: 44)
                                    .background(.ultraThinMaterial, in: Circle())
                            } else {
                                Image(systemName: "arrow.down.to.line")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(12)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                        }
                        .disabled(isSaving || originalPaths.isEmpty)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
//                .alert("Download", isPresented: $showSaveResult) {
//                    Button("OK", role: .cancel) { }
//                } message: {
//                    Text(saveResultMessage)
//                }

                Spacer()
            }
        }
        .customAlert(
            title: "Success",
            message: "Photo successfully saved to device!",
            buttonTitle: "Ok",
            isPresented: $showSaveResult,
            action: { },
            primaryActionType: "regular"
        )
        .onAppear {
            // Preload current + neighbors so swiping feels instant
            preloadAround(index: index)
        }
        .onChange(of: index) { _, newValue in
            preloadAround(index: newValue)
        }
    }

    private func resolve(path: String) async {
        guard urlByPath[path] == nil else { return }
        do {
            let url = try await photoStore.resolveDownloadURL(forStoragePath: path)
            urlByPath[path] = url
        } catch {
            // You could show an error state here if desired
        }
    }

    private func preloadAround(index: Int) {
        guard !originalPaths.isEmpty else { return }

        let neighbors = [index - 1, index, index + 1]
            .filter { $0 >= 0 && $0 < originalPaths.count }
            .map { originalPaths[$0] }

        for path in neighbors {
            Task { await resolve(path: path) }
        }
    }
    
    private func saveCurrentPhotoToLibrary() async {
        guard !originalPaths.isEmpty else { return }
        isSaving = true
        defer { isSaving = false }

        let path = originalPaths[index]

        do {
            // 1) Ensure we have a download URL for the original
            let url: URL
            if let cached = urlByPath[path] {
                url = cached
            } else {
                url = try await photoStore.resolveDownloadURL(forStoragePath: path)
                urlByPath[path] = url
            }

            // 2) Download the bytes
            let (data, _) = try await URLSession.shared.data(from: url)

            // 3) Ask Photos permission (Add Only is ideal for “save”)
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                show(message: "Photos access not granted. Enable it in Settings to save images.")
                return
            }

            // 4) Save to Photos
            try await saveImageDataToPhotos(data)

            show(message: "Saved to Photos.")
        } catch {
            show(message: "Couldn’t save photo. \(error.localizedDescription)")
        }
    }

    private func saveImageDataToPhotos(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges({
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: data, options: nil)
            }, completionHandler: { success, error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume(returning: ())
                } else {
                    continuation.resume(throwing: NSError(
                        domain: "FullScreenPhotoViewer",
                        code: -1,
                        userInfo: [NSLocalizedDescriptionKey: "Unknown save failure."]
                    ))
                }
            })
        }
    }

    @MainActor
    private func show(message: String) {
        saveResultMessage = message
        showSaveResult = true
    }
}

//#Preview {
//    FullScreenPhotoViewer()
//}
