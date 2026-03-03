//
//  AuthProviding.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

public protocol AuthProviding: Sendable {
    var currentUserID: String? { get }
}
