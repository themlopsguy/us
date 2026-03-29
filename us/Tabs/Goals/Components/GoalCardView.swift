//
//  GoalCardView.swift
//  us
//
//  Created by Grant Rosario on 3/6/26.
//

import SwiftUI

struct GoalCardView: View {
    
    @Environment(\.themeDeviceTier) private var tier
    
    let card: GoalCard

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            VStack(alignment: .leading, spacing: Theme.Goals.goalCardItemPadding(for: tier)) {
                if card.items.isEmpty {
                    Text("No goals yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(card.items.prefix(Int(Theme.Goals.goalCardItemLimit(for: tier)))) { item in
                        GoalCardItemRow(item: item)
                    }

                    if card.items.count > Int(Theme.Goals.goalCardItemLimit(for: tier)) {
                        Text("+\(card.items.count - Int(Theme.Goals.goalCardItemLimit(for: tier))) more")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                    }
                }
            }
            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(cardBackground)
        .overlay(cardStroke)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(card.emoji)
                .modifier(Theme.Typography.TitleStyle())

            VStack(alignment: .leading, spacing: 2) {
                Text(card.title)
                    .modifier(Theme.Typography.SmallTitleStyle())
                    .fontDesign(.rounded)
                    .lineLimit(1)
                    .foregroundStyle(Theme.Colors.dark)

                Text("\(card.items.count) goal\(card.items.count == 1 ? "" : "s")")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(backgroundColor)
    }
    
    private var cardStroke: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .stroke(borderColor, lineWidth: Theme.Goals.goalCardStrokeThickness(for: tier))
    }

    private var backgroundColor: LinearGradient {
        switch card.colorKey.lowercased() {
        case "pink":
            return LinearGradient(
                colors: [
                    Color(hex: 0xFFF2F2),
                    Color(hex: 0xFFD5D6)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case "blue":
            return LinearGradient(
                colors: [
                    Color(hex: 0xF3FAFF),
                    Color(hex: 0xC5E8FF)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case "purple":
            return LinearGradient(
                colors: [
                    Color(hex: 0xF9F3FF),
                    Color(hex: 0xE4C5FF)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case "green":
            return LinearGradient(
                colors: [
                    Color(hex: 0xEFFFE9),
                    Color(hex: 0xC5F1B6)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case "sage":
            return LinearGradient(
                colors: [
                    Color(hex: 0xF3F7F1),
                    Color(hex: 0xAFC6A7)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        case "orange":
            return LinearGradient(
                colors: [
                    Color(hex: 0xFFF3E8),
                    Color(hex: 0xFFDAB4)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        default:
            return LinearGradient(
                colors: [
                    .gray.opacity(0.18),
                    .gray.opacity(0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
    
    private var borderColor: Color {
        switch card.colorKey.lowercased() {
        case "pink":
            return Theme.Colors.secondary
        case "blue":
            return Color(hex: 0x5ABEFF)
        case "purple":
            return Theme.Colors.primary
        case "green":
            return Color(hex: 0x73B75C)
        case "sage":
            return Color(hex: 0x6C8166)
        case "orange":
            return Color(hex: 0xFFA448)
        default:
            return .gray.opacity(0.18)
        }
    }
}

private struct GoalCardItemRow: View {
    let item: GoalItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.status == .done ? "checkmark.circle.fill" : "circle")
                .modifier(Theme.Typography.HeadlineStyle())
                .foregroundStyle(item.status == .done ? Theme.Colors.primary : Theme.Colors.dark.opacity(0.5))
                .foregroundStyle(item.status == .done ? .primary : .secondary)

            ZStack(alignment: .leading) {
                Text(item.title)
                    .modifier(Theme.Typography.SmallHeadlineStyle())
                    .foregroundStyle(Theme.Colors.dark)
                    .fontDesign(.rounded)

                if item.status == .done {
                    Rectangle()
                        .fill(.yellow.opacity(0.5))
                        .frame(height: 7)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            Spacer()
        }
    }
}

#Preview("Goal Card") {
    GoalCardView(
        card: GoalCard(
            id: "preview-card",
            title: "House Projects",
            emoji: "🏡",
            colorKey: "sage",
            sortOrder: 0,
            items: [
                GoalItem(
                    id: "1",
                    title: "Paint the bedroom",
                    notes: "",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "2",
                    title: "Build nightstands",
                    notes: "",
                    status: .done,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "3",
                    title: "Replace hallway light",
                    notes: "",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "4",
                    title: "Build nightstands for my opm",
                    notes: "",
                    status: .done,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "5",
                    title: "Replace hallway light",
                    notes: "",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "6",
                    title: "Build nightstands",
                    notes: "",
                    status: .done,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "7",
                    title: "Replace hallway light",
                    notes: "",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "8",
                    title: "Build nightstands",
                    notes: "",
                    status: .done,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "9",
                    title: "Replace hallway light",
                    notes: "",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                )
            ],
            createdAt: .now,
            createdBy: "preview-user",
            updatedAt: .now,
            updatedBy: "preview-user"
        )
    )
    .padding()
    .installThemeDeviceTier()
}
