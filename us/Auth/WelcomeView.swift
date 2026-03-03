//
//  WelcomeView.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI
import AuthenticationServices

struct WelcomeView: View {
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            // Background
            Theme.Backgrounds.brandGradient
                .ignoresSafeArea()
                .overlay(
                    Image("noise")
                        .resizable()
                        .scaledToFill()
                        .opacity(0.25)
                        .blendMode(.overlay)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                        )
                )
            
            VStack(spacing: 16) {
                Spacer()
                
                Image("logo_wordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 55)
                    .zIndex(0)
                
                Text("Log food. Track workouts. \nBe Optimal")
                    .foregroundStyle(Theme.Colors.tertiary)
                    .multilineTextAlignment(.center)
                
                Spacer()
                
                Theme.AuthButtons.AppleAuthButton { message in
                    errorMessage = message
                }

                
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
        }

    }
}


#Preview {
    WelcomeView()
}
