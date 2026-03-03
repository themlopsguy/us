//
//  Buttons.swift
//  us
//
//  Created by Grant Rosario on 2/13/26.
//

import SwiftUI

// MARK: - Glass Icon Button (reusable)

struct GlassIconButton: View {
    let systemName: String
    var foreground: Color = .black
    var accessibilityLabel: String
    var sizeOverride: CGFloat? = nil
    let action: () -> Void

    @Environment(\.themeDeviceTier) private var tier

    private var buttonSize: CGFloat {
        sizeOverride ?? Theme.Metrics.navGlassButtonSize(for: tier)
    }

    private var iconFontSize: CGFloat {
        Theme.Metrics.navGlassIconFontSize(for: tier)
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconFontSize, weight: .medium))
                .foregroundStyle(foreground)
                .frame(width: buttonSize, height: buttonSize)
                .glassEffect()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct GlassIconButtonLabel: View {
    let systemName: String
    var foreground: Color = .black
    var accessibilityLabel: String
    var sizeOverride: CGFloat? = nil

    @Environment(\.themeDeviceTier) private var tier

    private var buttonSize: CGFloat {
        sizeOverride ?? Theme.Metrics.navGlassButtonSize(for: tier)
    }

    private var iconFontSize: CGFloat {
        Theme.Metrics.navGlassIconFontSize(for: tier)
    }

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: iconFontSize, weight: .medium))
            .foregroundStyle(foreground)
            .frame(width: buttonSize, height: buttonSize)
            .glassEffect()
            .contentShape(Rectangle())
            .accessibilityLabel(accessibilityLabel)
    }
}

struct PressBounceStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.875

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(
                .spring(response: 0.28, dampingFraction: 0.55, blendDuration: 0),
                value: configuration.isPressed
            )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = Theme.Layout.buttonCornerRadius
    var shadowRadius: CGFloat = Theme.Layout.shadowRadius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.Colors.primary,
                                Theme.Colors.primaryDark
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(radius: shadowRadius)
            .padding(.horizontal)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Common Convenience Buttons

struct GlassBackButton: View {
    var foreground: Color = .black
    var accessibilityLabel: String = "Back"
    var action: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        GlassIconButton(
            systemName: "chevron.left",
            foreground: foreground,
            accessibilityLabel: accessibilityLabel
        ) {
            if let action { action() } else { dismiss() }
        }
    }
}

// MARK: - ALERT BUTTONS
struct AlertPrimaryButtonStyle: ButtonStyle {
    @Environment(\.themeDeviceTier) private var tier
    
    var cornerRadius: CGFloat = Theme.Layout.buttonCornerRadius + 10
    var shadowRadius: CGFloat = Theme.Layout.shadowRadius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Layout.verticalButtonPadding(for: tier))
            .foregroundStyle(Theme.Colors.light)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.Colors.primary,
                                Theme.Colors.primaryDark
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(radius: shadowRadius)
            //.padding(.horizontal)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct AlertSecondaryButtonStyle: ButtonStyle {
    @Environment(\.themeDeviceTier) private var tier
    
    var cornerRadius: CGFloat = Theme.Layout.buttonCornerRadius + 10
    var shadowRadius: CGFloat = Theme.Layout.shadowRadius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Layout.verticalButtonPadding(for: tier))
            .foregroundStyle(Theme.Colors.dark)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.Colors.dark.opacity(0.1))
            )
            .shadow(radius: shadowRadius)
            //.padding(.horizontal)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct AlertDestructiveButtonStyle: ButtonStyle {
    @Environment(\.themeDeviceTier) private var tier
    
    var cornerRadius: CGFloat = Theme.Layout.buttonCornerRadius + 10
    var shadowRadius: CGFloat = Theme.Layout.shadowRadius

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Layout.verticalButtonPadding(for: tier))
            .foregroundStyle(Theme.Colors.light)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Theme.Colors.error.opacity(0.7),
                                Theme.Colors.error
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .shadow(radius: shadowRadius)
            //.padding(.horizontal)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

