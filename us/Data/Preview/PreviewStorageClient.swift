//
//  PreviewStorageClient.swift
//  us
//
//  Created by Grant Rosario on 3/3/26.
//

import Foundation
import UIKit

final class PreviewStorageClient: StorageClientProviding {

    private var urlByPath: [String: URL] = [:]

    init(imagesByStoragePath: [String: UIImage]) {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("PreviewImages", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        for (path, image) in imagesByStoragePath {
            let filename = path
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: ":", with: "_")

            let fileURL = dir.appendingPathComponent(filename).appendingPathExtension("jpg")

            if let data = image.jpegData(compressionQuality: 0.9) {
                try? data.write(to: fileURL, options: [.atomic])
                urlByPath[path] = fileURL
            }
        }
    }

    func downloadURL(forPath path: String) async throws -> URL {
        if let url = urlByPath[path] { return url }
        throw NSError(domain: "PreviewStorageClient", code: 404,
                      userInfo: [NSLocalizedDescriptionKey: "No preview image for path: \(path)"])
    }

    // Unused in previews
    func upload(data: Data, toPath path: String, contentType: String) async throws {}
    func delete(atPath path: String) async throws {}
    func deleteFolder(atPath path: String) async throws {}
}
