//
//  GoalSheetItemRow.swift
//  us
//
//  Created by Grant Rosario on 3/10/26.
//

import SwiftUI

struct GoalSheetItemRow: View {
    let item: GoalItem
    let onToggleComplete: () -> Void
    
    @State private var isPressed = false
    @State private var isAnimatingTap = false
    @State private var overlayStrokeColor: Color = Theme.Colors.primary
    
    private var isVisuallyPressed: Bool {
        isPressed || isAnimatingTap
    }
    
    private var completedDateText: String? {
        guard item.status == .done, let completedAt = item.completedAt else { return nil }
        return completedAt.formatted(date: .abbreviated, time: .omitted)
    }

    var body: some View {
        Button {
            playTapAnimationAndToggle()
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: item.status == .done ? "checkmark.circle.fill" : "circle")
                    .modifier(Theme.Typography.TitleStyle())
                    .foregroundStyle(item.status == .done ? Theme.Colors.primary : Theme.Colors.dark.opacity(0.5))

                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title.isEmpty ? "Untitled Goal" : item.title)
                        .modifier(Theme.Typography.HeadlineStyle())
                        .fontDesign(.rounded)
                        .lineLimit(1)
                        .foregroundStyle(Theme.Colors.dark)
                }

                Spacer()
                
                if let completedDateText {
                    Text(completedDateText)
                        .modifier(Theme.Typography.TinyHeadlineStyle())
                        .fontDesign(.rounded)
                        .foregroundStyle(Theme.Colors.dark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .padding(12)
            .background {
                RoundedRectangle(cornerRadius: 90, style: .continuous)
                    .fill(.white)
                    .shadow(
                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.15),
                        radius: 0,
                        y: isVisuallyPressed ? 0 : 8
                    )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 90, style: .continuous)
                    .stroke(overlayStrokeColor, lineWidth: 4)
            )
            .offset(y: isVisuallyPressed ? 8 : 0)
            .animation(.easeOut(duration: 0.12), value: isVisuallyPressed)
            .contentShape(RoundedRectangle(cornerRadius: 90, style: .continuous))
        }
        .buttonStyle(
            GoalSheetPressReportingButtonStyle { pressed in
                isPressed = pressed
            }
        )
        .onChange(of: item.status) { _, newValue in
            if newValue == .done {
                playCompletionBorderAnimation()
            } else {
                overlayStrokeColor = Theme.Colors.primary
            }
        }
    }
    
    private func playTapAnimationAndToggle() {
        let haptic = UIImpactFeedbackGenerator(style: .rigid)
        
        if item.status == .open {
            // Tapping will mark it done
            haptic.prepare()
            haptic.impactOccurred(intensity: 1.0)
        } else {
            // Tapping will mark it open again
            haptic.prepare()
            haptic.impactOccurred(intensity: 0.55)
        }
        
        isAnimatingTap = true
        onToggleComplete()
        
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(110))
            isAnimatingTap = false
        }
    }
    
    private func playCompletionBorderAnimation() {
        let colors: [Color] = [
            .red,
            .orange,
            .yellow,
            .green,
            .blue,
            .purple,
            .pink
        ]

        Task { @MainActor in
            for color in colors {
                withAnimation(.easeInOut(duration: 0.06)) {
                    overlayStrokeColor = color
                }
                try? await Task.sleep(for: .milliseconds(60))
            }

            withAnimation(.easeInOut(duration: 0.10)) {
                overlayStrokeColor = Theme.Colors.primary
            }
        }
    }
}

private struct GoalSheetPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, newValue in
                onPressChanged(newValue)
            }
    }
}

#Preview("Goal Sheet Item Row — Open") {
    GoalSheetItemRow(
        item: GoalItem(
            id: "preview-open",
            title: "Plan a weekend getaway",
            notes: "",
            status: .open,
            dueDate: nil,
            completedAt: nil,
            completedBy: nil
        ),
        onToggleComplete: {}
    )
    .padding()
    .background(Color(.systemGroupedBackground))
}
