//
//  Backgrounds.swift
//  us
//
//  Created by Grant Rosario on 2/14/26.
//

import SwiftUI

enum Backgrounds {

    /// Wraps any screen in the app's primary background.
    struct PrimaryBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer
                Theme.Colors.primary.opacity(0.1)
                    .ignoresSafeArea()

                // ✅ Your screen content sits on top
                content()
            }
        }
    }
    
    /// Wraps Timeline screens in the app's primary background + a bottom-left accent gradient.
    struct TimelineBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.primary.opacity(0.1)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.58),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 420
                )
                .ignoresSafeArea()
                .blur(radius: 18) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
}

#Preview("Primary Background") {
    Backgrounds.TimelineBackgroundContainer {
        VStack(spacing: 16) {
            Text("Us")
                .font(.system(size: 40, weight: .bold))

            Text("The Couples App")
                .font(.headline)
        }
        .foregroundStyle(.primary)
    }
}
