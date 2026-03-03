//
//  FirebaseBootstrapper.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import FirebaseCore

public enum FirebaseBootstrapper {
    /// Safe to call multiple times.
    public static func configureIfNeeded() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }
}

