//
//  RootView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI
import Combine
import FirebaseAuth

struct RootView: View {
    @EnvironmentObject private var sessionStore: SessionStore

    var body: some View {
        Group {
            if !sessionStore.hasResolvedAuthState {
                ProgressView()
            } else if sessionStore.userID == nil {
                WelcomeView()
            } else {
                AppEntryView()
            }
        }
    }
}

#Preview {
    RootView()
}
