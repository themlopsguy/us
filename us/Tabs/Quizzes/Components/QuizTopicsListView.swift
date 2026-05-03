//
//  QuizTopicsListView.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Reusable component that renders a vertical list of topic cards.
/// Caller owns the data source and the tap handler, so the same component
/// can be used on the Quiz home, a "suggested topics" section, etc.
struct QuizTopicsListView: View {
    let topics: [QuizTopic]
    /// Returns the topic's completion in [0, 1] (0 = none completed,
    /// 1 = every quiz completed by both partners).
    let progressFor: (QuizTopic) -> Double
    let onSelect: (QuizTopic) -> Void

    /// Id of the currently press-down card, if any. Lifted here so the
    /// press state can drive the shadow on just the card's background
    /// (not the text/icon inside) — same pattern as QuizListView.
    @State private var pressedTopicId: String?

    var body: some View {
        VStack(spacing: 25) {
            ForEach(Array(topics.enumerated()), id: \.element.id) { index, topic in
                Button {
                    onSelect(topic)
                } label: {
                    // Even index → +1.5°, odd → -1.5°. Stable, positional.
                    QuizTopicCard(
                        topic: topic,
                        progress: progressFor(topic),
                        tilt: index.isMultiple(of: 2) ? 1.5 : -1.5,
                        isPressed: pressedTopicId == topic.id
                    )
                }
                .buttonStyle(
                    QuizTopicPressReportingButtonStyle { pressed in
                        pressedTopicId = pressed
                            ? topic.id
                            : (pressedTopicId == topic.id ? nil : pressedTopicId)
                    }
                )
            }
        }
    }
}

/// Reports press state up to the parent without otherwise styling the
/// label. Fires a rigid haptic on press-down so the tactile tick lines
/// up with the visual settle. Same pattern as the QuizListView cards.
private struct QuizTopicPressReportingButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed {
                    let haptic = UIImpactFeedbackGenerator(style: .rigid)
                    haptic.prepare()
                    haptic.impactOccurred(intensity: 1.0)
                }
                onPressChanged(pressed)
            }
    }
}

private struct ProgressRing: View {
    /// 0…1
    let progress: Double

    var body: some View {
        let clamped = max(0, min(1, progress))
        ZStack {
            Circle()
                .stroke(Theme.Colors.dark.opacity(0.15), lineWidth: 3)
            Circle()
                .trim(from: 0, to: CGFloat(clamped))
                .stroke(Theme.Colors.primary,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.3), value: clamped)
        }
    }
}

#if DEBUG
#Preview {
    let bundled = QuizCatalog.shared.topics
    let topics: [QuizTopic] = bundled.isEmpty
        ? [
            QuizTopic(id: "preview-a", title: "Basics",
                      icon: "new-heart", order: 1, quizzes: []),
            QuizTopic(id: "preview-b", title: "The Two of Us",
                      icon: "new-heart", order: 2, quizzes: []),
            QuizTopic(id: "preview-c", title: "Meaning & Purpose",
                      icon: "new-heart", order: 3, quizzes: []),
        ]
        : bundled

    // Deterministic mock progress so the preview shows a range.
    let mockProgress: [Double] = [0, 0.23, 0.5, 0.75, 1.0]

    return ScrollView {
        QuizTopicsListView(
            topics: topics,
            progressFor: { topic in
                let idx = topics.firstIndex(where: { $0.id == topic.id }) ?? 0
                return mockProgress[idx % mockProgress.count]
            },
            onSelect: { _ in }
        )
        .padding()
    }
}
#endif

private struct QuizTopicCard: View {
    let topic: QuizTopic
    /// 0…1 — the share of this topic's quizzes that both partners have completed.
    let progress: Double
    /// Degrees of rotation. Caller alternates +/- across rows.
    let tilt: Double
    /// Whether the card is currently being pressed.
    let isPressed: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(topic.icon)
                .resizable()
                .scaledToFit()
                .frame(width: 62, height: 62)
                .rotationEffect(.degrees(5))
//                .background(
//                    RoundedRectangle(cornerRadius: 14, style: .continuous)
//                        .fill(Theme.Colors.tertiary.opacity(0.6))
//                )

            VStack(alignment: .leading, spacing: 6) {
                Text(topic.title)
                    .modifier(Theme.Typography.HeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)

                HStack(spacing: 8) {
                    ProgressRing(progress: progress)
                        .frame(width: 18, height: 18)

                    Text("\(percentText) completed")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

//            Image(systemName: "chevron.right")
//                .font(.system(size: 14, weight: .semibold))
//                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(cardBackgroundColor)
                .shadow(
                    color: .black.opacity(isPressed ? 0.0 : 0.25),
                    radius: 0,
                    y: isPressed ? 0 : 3
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .offset(y: isPressed ? 3 : 0)
        .animation(.easeOut(duration: 0.12), value: isPressed)
        .rotationEffect(.degrees(tilt))
    }

    private var percentText: String {
        let clamped = max(0, min(1, progress))
        return "\(Int((clamped * 100).rounded()))%"
    }

    /// Hand-picked unique pastel per topic id. Falls back to a neutral
    /// background for any unrecognized topic so new topics still render
    /// before they're added to this map.
    private var cardBackgroundColor: Color {
        switch topic.id {
        case "basics":              return Color(hex: 0xE4E9FF)
        case "the_two_of_us":       return Color(hex: 0xF5E4FF)
        case "meaning_and_purpose": return Color(hex: 0xFFFAE4)
        case "money_matters":       return Color(hex: 0xD0F1CF)
        case "the_you_files":       return Color(hex: 0xE4FFF0)
        case "home_and_habits":     return Color(hex: 0xE4FFFB)
        case "away_we_go":          return Color(hex: 0xE4F5FF)
        case "personal_passions":   return Color(hex: 0xFFE4E4)
        case "work_mode":           return Color(hex: 0xE8E4FF)
        case "food_and_flavor":     return Color(hex: 0xFFECE4)
        case "off_the_wall":        return Color(hex: 0xFFE4EE)
        default:                    return Color(hex: 0xF5F5F5)
        }
    }
}
