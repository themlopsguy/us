//
//  RoleRevealView.swift
//  us
//
//  Created by Grant Rosario on 4/2/26.
//

import SwiftUI

struct RoleRevealView: View {
    let isDrawer: Bool
    let onConfirm: () -> Void

    @State private var animationPhase: Int = 0
    @State private var revealed = false
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Text("You are the...")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)

            HStack(spacing: 40) {
                roleOption(
                    title: "Drawer",
                    systemImage: "pencil.tip",
                    isSelected: revealed && isDrawer,
                    isUnselected: revealed && !isDrawer,
                    highlightPhase: !revealed && animationPhase % 2 == 0
                )

                roleOption(
                    title: "Guesser",
                    systemImage: "questionmark.bubble",
                    isSelected: revealed && !isDrawer,
                    isUnselected: revealed && isDrawer,
                    highlightPhase: !revealed && animationPhase % 2 == 1
                )
            }

            if revealed {
                Button {
                    onConfirm()
                } label: {
                    Text("OK")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 120, height: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Theme.Colors.primary)
                        )
                }
                .buttonStyle(.plain)
                .transition(.scale.combined(with: .opacity))
            }

            Spacer()
        }
        .padding()
        .onAppear {
            startAnimation()
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private func roleOption(
        title: String,
        systemImage: String,
        isSelected: Bool,
        isUnselected: Bool,
        highlightPhase: Bool
    ) -> some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: isSelected ? 40 : 32))
                .foregroundColor(
                    isSelected ? Theme.Colors.primary :
                    isUnselected ? Color.secondary.opacity(0.4) :
                    highlightPhase ? Theme.Colors.primary : Color.secondary
                )

            Text(title)
                .font(.headline)
                .foregroundColor(
                    isSelected ? Color.primary :
                    isUnselected ? Color.secondary.opacity(0.4) :
                    highlightPhase ? Color.primary : Color.secondary
                )
        }
        .frame(width: 110, height: 110)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isSelected ? Theme.Colors.primary.opacity(0.1) : .clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    isSelected ? Theme.Colors.primary :
                    highlightPhase ? Theme.Colors.primary.opacity(0.5) :
                    Color.clear,
                    lineWidth: isSelected ? 2 : 1
                )
        )
        .scaleEffect(isSelected ? 1.15 : isUnselected ? 0.9 : highlightPhase ? 1.08 : 1.0)
        .animation(.easeInOut(duration: 0.3), value: animationPhase)
        .animation(.easeInOut(duration: 0.4), value: revealed)
    }

    private func startAnimation() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: true) { _ in
            Task { @MainActor in
                animationPhase += 1

                // Reveal after ~6 alternations
                if animationPhase >= 6 {
                    timer?.invalidate()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                        revealed = true
                    }
                }
            }
        }
    }
}
