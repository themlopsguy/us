//
//  UserDevice.swift
//  us
//
//  Created by Grant Rosario on 2/5/26.
//

import Foundation

struct UserDevice: Codable {
    enum Platform: String, Codable {
        case ios
    }

    var platform: Platform
    var fcmToken: String

    var createdAt: Date
    var updatedAt: Date
}
