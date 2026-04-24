//
//  Theme.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI
import AuthenticationServices

// MARK: - Theme Namespace
enum Theme {

    // MARK: Colors
    enum Colors {
        /// Brand: FF7A06
        static let primary = Color(hex: 0xB58DFF)
        static let primaryDark = Color(hex: 0x8B4EFF)

        /// Brand: D2FC1A
        static let secondary = Color(hex: 0xF99B9D)

        /// Brand: 3C3744
        static let tertiary = Color(hex: 0xF7D4FA)
        static let tertiaryDark = Color(hex: 0xF6ABFC)
        
        static let light = Color(hex: 0xF7F3FF)
        static let dark = Color(hex: 0x59457F)
        
        static let error = Color(hex: 0xFF4848)

        /// Common UI neutrals
        static let cardStroke = Color.black.opacity(0.5)
        static let subtleStroke = Color.black.opacity(0.25)
    }

    // MARK: Backgrounds
    enum Backgrounds {

        static var solid: Color {
            Theme.Colors.light
        }

        static var brandGradient: some View {
            let glowWidth: CGFloat = 560
            let glowHeight: CGFloat = 900
            let baseSize: CGFloat = 600
            let endRadius: CGFloat = baseSize * 0.5

            return ZStack {
                // Base
                solid

                // Lower-left primary glow
                Ellipse()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(stops: [
                                .init(color: Theme.Colors.primary.opacity(0.85), location: 0.0),
                                .init(color: Theme.Colors.primary.opacity(0.35), location: 0.35),
                                .init(color: Theme.Colors.primary.opacity(0.0), location: 1.0)
                            ]),
                            center: .center,
                            startRadius: 0,
                            endRadius: endRadius
                        )
                    )
                    .frame(width: baseSize, height: baseSize)   // keep square
                    .scaleEffect(x: 1.0, y: 1.6, anchor: .center) // ← makes it tall
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .offset(x: -220, y: 300)

                // Upper-right secondary glow
                Ellipse()
                    .fill(
                        RadialGradient(
                            gradient: Gradient(stops: [
                                .init(color: Theme.Colors.secondary.opacity(0.75), location: 0.0),
                                .init(color: Theme.Colors.secondary.opacity(0.30), location: 0.35),
                                .init(color: Theme.Colors.secondary.opacity(0.0), location: 1.0)
                            ]),
                            center: .center,
                            startRadius: 0,
                            endRadius: endRadius
                        )
                    )
                    .frame(width: glowWidth, height: glowHeight)
                    .scaleEffect(x: 1.0, y: 1.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .offset(x: 220, y: -300)
            }
        }
    }
    
    
    enum AuthButtons {

        /// Full-width (inside padding), pill style, Apple HIG-compliant button.
        struct AppleAuthButton: View {
            let onError: (_ message: String) -> Void
            @State private var isAuthorizing = false

            private let maxPillWidth: CGFloat = 360

            var body: some View {
                GeometryReader { geo in
                    let available = geo.size.width - (Theme.Layout.horizontalPadding * 2)
                    let pillWidth = min(maxPillWidth, max(0, available))

                    HStack {
                        Spacer()

                        SignInWithAppleButton(.signIn) { request in
                            guard !isAuthorizing else { return }
                            isAuthorizing = true

                            // Failsafe: if completion never comes back, re-enable after a bit
                            Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 4_000_000_000)
                                if isAuthorizing { isAuthorizing = false }
                            }

                            AuthService.shared.handleAppleRequest(request)
                        } onCompletion: { result in
                            Task { @MainActor in
                                defer { isAuthorizing = false }
                                do {
                                    try await AuthService.shared.handleAppleCompletion(result)
                                } catch {
                                    if error.isAppleAuthUserCancellation { return }
                                    onError(error.localizedDescription)
                                }
                            }
                        }
                        .signInWithAppleButtonStyle(.black)
                        .frame(width: pillWidth, height: 52)
                        .clipShape(Capsule())
                        .allowsHitTesting(!isAuthorizing)
                        .opacity(isAuthorizing ? 0.9 : 1.0)

                        Spacer()
                    }
                    .padding(.horizontal, Theme.Layout.horizontalPadding)
                }
                .frame(height: Theme.Layout.buttonHeight)
            }
        }

    }


    // MARK: Typography
    enum Typography {
        static let largeTitle = Font.system(size: 38, weight: .bold)
        static let title = Font.system(size: 26, weight: .bold)
        static let headline = Font.system(size: 17, weight: .semibold)
        static let caption = Font.system(size: 13, weight: .medium)
        static let subCaption = Font.system(size: 12, weight: .medium)
        
        // MARK: Tab Header Title (used ONLY for tab headers)
        static let tabHeaderTitle: Font = .custom("Italiana-Regular", size: 38)
        static let eventTitle: Font = .custom("PlayfairDisplay-Bold", size: 18)
        static let eventBody: Font = .custom("PlayfairDisplay-SemiBold", size: 14)
//
//        struct TabHeaderTitleStyle: ViewModifier {
//            func body(content: Content) -> some View {
//                content
//                    .font(Theme.Typography.tabHeaderTitle)
//            }
//        }
    }

    // MARK: Layout
//    enum Layout {
//        static let cardCornerRadius: CGFloat = 25
//        static let searchBarCornerRadius: CGFloat = 14
//        static let buttonCornerRadius: CGFloat = 18
//        static let buttonHeight: CGFloat = 60
//        static let horizontalPadding: CGFloat = 16
//        static let shadowRadius: CGFloat = 10
//    }
}

// MARK: - Card Style

//struct GlassCardStyle: ViewModifier {
//    func body(content: Content) -> some View {
//        content
//            .padding(16)
//            .background(
//                RoundedRectangle(cornerRadius: Theme.Layout.cardCornerRadius, style: .continuous)
//                    .fill(.thinMaterial)
//            )
//            .overlay(
//                RoundedRectangle(cornerRadius: Theme.Layout.cardCornerRadius, style: .continuous)
//                    .stroke(Theme.Colors.cardStroke, lineWidth: 1)
//            )
//    }
//}

//extension View {
//    func glassCard() -> some View {
//        modifier(GlassCardStyle())
//    }
//}

// MARK: - Primary Button Style

struct PrimaryPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(Theme.Typography.HeadlineStyle())
            .frame(maxWidth: .infinity)
            .frame(height: Theme.Layout.buttonHeight)
            .background(
                Capsule(style: .continuous)
                    .fill(Theme.Colors.tertiary
//                        LinearGradient(
//                            colors: [
//                                Theme.Colors.tertiary,
//                                Theme.Colors.secondary
//                            ],
//                            startPoint: .topLeading,
//                            endPoint: .bottomTrailing
//                        )
                    )
            )
            .overlay(
                Capsule(style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                .black.opacity(0.35),
                                .black.opacity(0.10)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            )

            // 🔥 Shadow stack
            .shadow(
                color: Theme.Colors.secondary.opacity(configuration.isPressed ? 0.15 : 0.30),
                radius: configuration.isPressed ? 6 : 10,
                x: 0,
                y: configuration.isPressed ? 2 : 6
            )
            .shadow(
                color: .black.opacity(configuration.isPressed ? 0.05 : 0.10),
                radius: configuration.isPressed ? 3 : 6,
                x: 0,
                y: configuration.isPressed ? 1 : 3
            )
            .foregroundStyle(.white.opacity(0.90))
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}


// MARK: - Hex Color Helper

extension Color {
    /// Hex is 0xRRGGBB
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension Error {
    var isAppleAuthUserCancellation: Bool {
        // Covers ASAuthorizationError.canceled (rawValue 1001)
        if let authError = self as? ASAuthorizationError {
            return authError.code == .canceled
        }

        // Covers NSError form (common when errors are bridged)
        let ns = self as NSError
        return ns.domain == ASAuthorizationError.errorDomain && ns.code == ASAuthorizationError.Code.canceled.rawValue
    }
}


