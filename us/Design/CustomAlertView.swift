//
//  CustomAlertView.swift
//  us
//
//  Created by Grant Rosario on 3/3/26.
//

import SwiftUI

struct CustomAlertView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.themeDeviceTier) private var tier

    // Required
    let title: String
    let message: String
    let primaryButtonTitle: String
    let primaryAction: () -> Void
    let primaryActionType: String?

    // Optional (enables 2-button mode when present)
    let secondaryButtonTitle: String?
    let secondaryAction: (() -> Void)?
    let secondaryActionType: String?

    @Binding var isPresented: Bool

    @State private var opacity: Double = 0
    @State private var scale: CGFloat = 0.92

    // MARK: - Initializers

    /// One-button
    init(
        title: String,
        message: String,
        primaryButtonTitle: String,
        primaryAction: @escaping () -> Void,
        primaryActionType: String,
        isPresented: Binding<Bool>
    ) {
        self.title = title
        self.message = message
        self.primaryButtonTitle = primaryButtonTitle
        self.primaryAction = primaryAction
        self.primaryActionType = primaryActionType
        self.secondaryButtonTitle = nil
        self.secondaryAction = nil
        self.secondaryActionType = nil
        self._isPresented = isPresented
    }

    /// Two-button
    init(
        title: String,
        message: String,
        primaryButtonTitle: String,
        primaryAction: @escaping () -> Void,
        primaryActionType: String,
        secondaryButtonTitle: String,
        secondaryAction: @escaping () -> Void,
        secondaryActionType: String,
        isPresented: Binding<Bool>
    ) {
        self.title = title
        self.message = message
        self.primaryButtonTitle = primaryButtonTitle
        self.primaryAction = primaryAction
        self.primaryActionType = primaryActionType
        self.secondaryButtonTitle = secondaryButtonTitle
        self.secondaryAction = secondaryAction
        self.secondaryActionType = secondaryActionType
        self._isPresented = isPresented
    }

    private var isTwoButton: Bool {
        secondaryButtonTitle != nil && secondaryAction != nil
    }
    
    private func applyButtonStyle<V: View>(_ view: V, actionType: String?) -> some View {
        switch actionType?.lowercased() {
        case "destructive":
            AnyView(view.buttonStyle(AlertDestructiveButtonStyle()))
        case "secondary":
            AnyView(view.buttonStyle(AlertSecondaryButtonStyle()))
        default:
            AnyView(view.buttonStyle(AlertPrimaryButtonStyle()))
        }
    }

    var body: some View {
        ZStack {
            // Backdrop
            Color.black
                .opacity(0.25)
                .ignoresSafeArea()
                .onTapGesture {
                    // Optional: disable tap-to-dismiss by removing this
                    dismissWithAnimation()
                }

            // Card
            VStack(spacing: 2) {
                // 1) Title pinned to top
                VStack(spacing: 2) {
                    Text(title)
                        .modifier(Theme.Typography.SmallTitleStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .fontDesign(.rounded)
                        .multilineTextAlignment(.center)

                    Rectangle()
                        .frame(height: 1)
                        .cornerRadius(50)
                        .opacity(0.5)
                        .padding(.horizontal, 16)
                }
                .padding(.top, 8)

                // 2) Flexible middle region: keeps message centered between title + buttons
                VStack {
                    Spacer(minLength: 0)

                    Text(message)
                        .modifier(Theme.Typography.SmallHeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .fontDesign(.rounded)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true) // allows wrapping/expansion

                    Spacer(minLength: 0)
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 26)

                // 3) Buttons pinned to bottom
                Group {
                    if isTwoButton {
                        twoButtonSection
                            .padding(.horizontal, 10)
                    } else {
                        oneButtonSection
                            .padding(.horizontal, 50)
                    }
                }
            }
            .frame(maxWidth: Theme.Layout.alertSize(for: tier).width, maxHeight: Theme.Layout.alertSize(for: tier).height)
            .padding(16)
            .glassEffect(.regular, in: .rect)
            .cornerRadius(Theme.Layout.cardCornerRadius(for: tier))
            .scaleEffect(scale)
            .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                opacity = 1
                scale = 1
            }
        }
    }

    private var oneButtonSection: some View {
        applyButtonStyle(
            Button {
                dismissWithAnimation {
                    primaryAction()
                }
            } label: {
                Text(primaryButtonTitle)
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .fontDesign(.rounded)
                    .frame(maxWidth: .infinity)
            },
            actionType: primaryActionType
        )
    }

    private var twoButtonSection: some View {
        HStack(spacing: 20) {
            applyButtonStyle(
                Button(role: .cancel) {
                    dismissWithAnimation {
                        secondaryAction?()
                    }
                } label: {
                    Text(secondaryButtonTitle ?? "Cancel")
                        .modifier(Theme.Typography.SmallHeadlineStyle())
                        .fontDesign(.rounded)
                        .frame(maxWidth: .infinity)
                },
                actionType: secondaryActionType
            )
            applyButtonStyle(
                Button {
                    dismissWithAnimation {
                        primaryAction()
                    }
                } label: {
                    Text(primaryButtonTitle)
                        .modifier(Theme.Typography.SmallHeadlineStyle())
                        .fontDesign(.rounded)
                        .frame(maxWidth: .infinity)
                },
                actionType: primaryActionType
            )
        }
    }

    private func dismissWithAnimation(completion: @escaping () -> Void = {}) {
        withAnimation(.easeOut(duration: 0.18)) {
            opacity = 0
            scale = 0.96
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            isPresented = false
            completion()
        }
    }
}

// MARK: - ViewModifiers

private struct OneButtonCustomAlertModifier: ViewModifier {
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void
    let primaryActionType: String
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        ZStack {
            content
            if isPresented {
                CustomAlertView(
                    title: title,
                    message: message,
                    primaryButtonTitle: buttonTitle,
                    primaryAction: action,
                    primaryActionType: primaryActionType,
                    isPresented: $isPresented
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: isPresented)
    }
}

private struct TwoButtonCustomAlertModifier: ViewModifier {
    let title: String
    let message: String
    let primaryButtonTitle: String
    let primaryAction: () -> Void
    let primaryActionType: String
    let secondaryButtonTitle: String
    let secondaryAction: () -> Void
    let secondaryActionType: String
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        ZStack {
            content
            if isPresented {
                CustomAlertView(
                    title: title,
                    message: message,
                    primaryButtonTitle: primaryButtonTitle,
                    primaryAction: primaryAction,
                    primaryActionType: primaryActionType,
                    secondaryButtonTitle: secondaryButtonTitle,
                    secondaryAction: secondaryAction,
                    secondaryActionType: secondaryActionType,
                    isPresented: $isPresented
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: isPresented)
    }
}

// MARK: - Convenience API
extension View {
    func customAlert(
        title: String,
        message: String,
        buttonTitle: String = "Continue",
        isPresented: Binding<Bool>,
        action: @escaping () -> Void = {},
        primaryActionType: String = "regular"
    ) -> some View {
        modifier(
            OneButtonCustomAlertModifier(
                title: title,
                message: message,
                buttonTitle: buttonTitle,
                action: action,
                primaryActionType: primaryActionType,
                isPresented: isPresented
            )
        )
    }

    func customTwoButtonAlert(
        title: String,
        message: String,
        primaryButtonTitle: String = "Confirm",
        primaryAction: @escaping () -> Void,
        primaryActionType: String = "regular",
        secondaryButtonTitle: String = "Cancel",
        secondaryAction: @escaping () -> Void = {},
        secondaryActionType: String = "secondary",
        isPresented: Binding<Bool>
    ) -> some View {
        modifier(
            TwoButtonCustomAlertModifier(
                title: title,
                message: message,
                primaryButtonTitle: primaryButtonTitle,
                primaryAction: primaryAction,
                primaryActionType: primaryActionType,
                secondaryButtonTitle: secondaryButtonTitle,
                secondaryAction: secondaryAction,
                secondaryActionType: secondaryActionType,
                isPresented: isPresented
            )
        )
    }
}

#Preview("CustomAlert - One Button") {
    struct PreviewHost: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                // Fake screen underneath
                LinearGradient(colors: [.gray.opacity(0.25), .gray.opacity(0.05)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    Text("Underlying Content")
                        .font(.title2.weight(.semibold))

                    Button("Show Alert") { isPresented = true }
                        .buttonStyle(.borderedProminent)
                }
            }
            .customAlert(
                title: "Saved",
                message: "Your changes were saved successfully.",
                buttonTitle: "OK",
                isPresented: $isPresented,
                primaryActionType: "regular"
            )
        }
    }

    return PreviewHost().installThemeDeviceTier()
}

#Preview("CustomAlert - Two Buttons") {
    struct PreviewHost: View {
        @State private var isPresented = true

        var body: some View {
            ZStack {
                LinearGradient(colors: [.gray.opacity(0.25), .gray.opacity(0.05)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    Text("Underlying Content")
                        .font(.title2.weight(.semibold))

                    Button("Show Delete Alert") { isPresented = true }
                        .buttonStyle(.bordered)
                }
            }
            .customTwoButtonAlert(
                title: "Delete event?",
                message: "This will permanently remove the event and its photos.",
                primaryButtonTitle: "Delete",
                primaryAction: { },
                primaryActionType: "destructive",
                secondaryButtonTitle: "Cancel",
                secondaryAction: { },
                secondaryActionType: "secondary",
                isPresented: $isPresented
            )
        }
    }

    return PreviewHost().installThemeDeviceTier()
}

