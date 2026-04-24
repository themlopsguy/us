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
    
    struct AgreeOrDisagreeBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.4)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary,
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.7),
                        Theme.Colors.primary.opacity(0.4),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary.opacity(0.8),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct ThisOrThatBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.2)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary.opacity(0.25),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.2),
                        Theme.Colors.primary.opacity(0.05),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.primary.opacity(0.3),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.2),
                        Theme.Colors.primary.opacity(0.1),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct NeverHaveIEverBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.1)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary,
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.7),
                        Theme.Colors.primary.opacity(0.4),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary.opacity(0.8),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct WouldYouRatherBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.1)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary,
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary.opacity(0.8),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct WhosMoreLikelyToBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.1)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary.opacity(0.4),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.3),
                        Theme.Colors.primary.opacity(0.1),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 200
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.primary.opacity(0.5),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.3),
                        Theme.Colors.primary.opacity(0.2),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 500
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct DeepTalksBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.3)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary,
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.7),
                        Theme.Colors.primary.opacity(0.4),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary.opacity(0.8),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
    
    struct PhotoAnswerBackgroundContainer<Content: View>: View {

        @ViewBuilder let content: () -> Content

        init(@ViewBuilder content: @escaping () -> Content) {
            self.content = content
        }

        var body: some View {
            ZStack {

                // Base layer (same as PrimaryBackgroundContainer)
                Theme.Colors.tertiary.opacity(0.1)
                    .ignoresSafeArea()

                // Bottom-left gradient accent
                RadialGradient(
                    colors: [
                        Theme.Colors.primary,
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.primary.opacity(0.7),
                        Theme.Colors.primary.opacity(0.4),
                        .clear
                    ],
                    center: .bottomLeading,
                    startRadius: 0,
                    endRadius: 300
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly
                
                RadialGradient(
                    colors: [
                        Theme.Colors.secondary.opacity(0.8),
                        //Theme.Colors.primary.opacity(0.58),
                        Theme.Colors.secondary.opacity(0.7),
                        Theme.Colors.secondary.opacity(0.4),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 600
                )
                .ignoresSafeArea()
                .blur(radius: 50) // makes it feel more ambient / glass-friendly


                // Content on top
                content()
            }
        }
    }
}

#Preview("Primary Background") {
    Backgrounds.PhotoAnswerBackgroundContainer {
        VStack(spacing: 16) {
            Text("Us")
                .font(.system(size: 40, weight: .bold))

            Text("The Couples App")
                .font(.headline)
        }
        .foregroundStyle(.primary)
    }
}
