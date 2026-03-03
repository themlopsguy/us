//
//  Photo.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct Photo: Codable, Identifiable {
    var id: String?

    var storagePath: String
    var contentType: String

    var caption: String
    var isFeatured: Bool

    var createdAt: Date
    var createdBy: String
    var updatedAt: Date
    var updatedBy: String
}

