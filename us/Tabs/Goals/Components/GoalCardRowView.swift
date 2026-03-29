//
//  GoalCardRowView.swift
//  us
//
//  Created by Grant Rosario on 3/6/26.
//

import SwiftUI

enum GoalCardRowItem: Identifiable {
    case card(GoalCard)
    case create(slot: Int)

    var id: String {
        switch self {
        case .card(let card):
            return "card-\(card.id ?? UUID().uuidString)"
        case .create(let slot):
            return "create-\(slot)"
        }
    }
}

struct GoalCardRowView: View {
    
    @Environment(\.themeDeviceTier) private var tier
    
    @StateObject private var tiltManager = DeviceTiltManager.shared
    
    let items: [GoalCardRowItem]
    let rowStartIndex: Int
    let onCardTap: (GoalCard) -> Void
    let onCreateTap: (Int) -> Void

    private let tilts: [Double] = [-5, 3, -2, 5, -3, 2]
    private let verticalOffsets: [CGFloat] = [6, 0, 4, 3, 1, 7]
    
    private var leadingPadding: CGFloat {
        items.count == 3 ? 90 : 0
    }

    var body: some View {
        HStack(spacing: -Theme.Goals.goalsRowOverlap(for: tier)) {
            ForEach(Array(items.prefix(3).enumerated()), id: \.element.id) { index, item in
                ZStack(alignment: .top) {
                    Button {
                        switch item {
                        case .card(let card):
                            onCardTap(card)
                        case .create(let slot):
                            onCreateTap(slot)
                        }
                    } label: {
                        cardView(for: item)
                            .frame(width: Theme.Goals.goalCardSize(for: tier).width, height: Theme.Goals.goalCardSize(for: tier).height)
                    }
                    .buttonStyle(.plain)
                    .modifier(
                        HangingCardMotion(
                            index: index,
                            sharedRoll: tiltManager.roll,
                            baseTilt: tilt(for: rowStartIndex + index),
                            baseVerticalOffset: verticalOffset(for: rowStartIndex + index)
                        )
                    )
                    .shadow(color: .black.opacity(0.15), radius: 0, x:-2, y: 4)
//                    .shadow(
//                        color: .black.opacity(isVisuallyPressed ? 0.0 : 0.15),
//                        radius: 0,
//                        y: isVisuallyPressed ? 0 : 8
//                    )

                    if let thumbtackName = thumbtackImageName(for: item, index: index) {
                        Image(thumbtackName)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 34, height: 34)
                            .offset(y: -14)
                            .zIndex(10)
                            .allowsHitTesting(false)
                    }
                }
                .frame(width: Theme.Goals.goalCardSize(for: tier).width, height: Theme.Goals.goalsRowHeight(for: tier))
                .zIndex(Double(index))
            }
        }
        .frame(maxWidth: .infinity, minHeight: Theme.Goals.goalsRowHeight(for: tier), alignment: .leading)
        .padding(.horizontal, Theme.Layout.horizontalPadding)
        .padding(.leading, Theme.Goals.goalsRowLeadingPadding(for: tier))
        .onAppear {
            tiltManager.start()
        }
    }

    @ViewBuilder
    private func cardView(for item: GoalCardRowItem) -> some View {
        switch item {
        case .card(let card):
            GoalCardView(card: card)
        case .create(_):
            CreateGoalCardView()
        }
    }
    
    private func thumbtackImageName(for item: GoalCardRowItem, index: Int) -> String? {
        guard case .card = item else { return nil }

        let globalIndex = rowStartIndex + index

        let thumbtackNames = [
            "thumbtack-blue",
            "thumbtack-green",
            "thumbtack-yellow",
            "thumbtack-red",
            "thumbtack-purple",
            "thumbtack-orange"
        ]

        guard globalIndex < thumbtackNames.count else { return nil }
        return thumbtackNames[globalIndex]
    }

    private func tilt(for index: Int) -> Double {
        guard !tilts.isEmpty else { return 0 }
        return tilts[index % tilts.count]
    }

    private func verticalOffset(for index: Int) -> CGFloat {
        guard !verticalOffsets.isEmpty else { return 0 }
        return verticalOffsets[index % verticalOffsets.count]
    }
}

private struct HangingCardMotion: ViewModifier {
    let index: Int
    let sharedRoll: Double
    let baseTilt: Double
    let baseVerticalOffset: CGFloat

    @State private var dynamicAngle: Double = 0
    @State private var dynamicX: CGFloat = 0

    func body(content: Content) -> some View {
        let profile = motionProfile(for: index)

        content
            .rotationEffect(.degrees(baseTilt))
            .rotationEffect(.degrees(dynamicAngle), anchor: .top)
            .offset(x: dynamicX, y: baseVerticalOffset)
            .onAppear {
                updateMotion(for: sharedRoll, profile: profile)
            }
            .onChange(of: sharedRoll) { _, newValue in
                updateMotion(for: newValue, profile: profile)
            }
            .animation(
                .interpolatingSpring(
                    mass: profile.mass,
                    stiffness: profile.stiffness,
                    damping: profile.damping,
                    initialVelocity: profile.initialVelocity
                ),
                value: dynamicAngle
            )
            .animation(
                .interpolatingSpring(
                    mass: profile.mass,
                    stiffness: profile.xStiffness,
                    damping: profile.xDamping,
                    initialVelocity: profile.initialVelocity
                ),
                value: dynamicX
            )
    }

    private func updateMotion(for roll: Double, profile: MotionProfile) {
        dynamicAngle = -roll * profile.angleScale
        dynamicX = CGFloat(roll * profile.xScale)
    }

    private func motionProfile(for index: Int) -> MotionProfile {
        let profiles: [MotionProfile] = [
            .init(angleScale: 10.5, xScale: 10.0, mass: 0.35, stiffness: 110, damping: 12, xStiffness: 120, xDamping: 14, initialVelocity: 0.0),
            .init(angleScale: 13.0, xScale: 14.0, mass: 1.20, stiffness: 82, damping: 9, xStiffness: 92, xDamping: 10, initialVelocity: 0.0),
            .init(angleScale: 9.5, xScale: 11.5, mass: 0.90, stiffness: 125, damping: 15, xStiffness: 132, xDamping: 16, initialVelocity: 0.0),
            .init(angleScale: 11.5, xScale: 12.5, mass: 1.65, stiffness: 96, damping: 11, xStiffness: 104, xDamping: 12, initialVelocity: 0.0),
            .init(angleScale: 14.0, xScale: 15.5, mass: 0.7, stiffness: 76, damping: 8.5, xStiffness: 84, xDamping: 9.5, initialVelocity: 0.0),
            .init(angleScale: 10.0, xScale: 9.5, mass: 0.92, stiffness: 118, damping: 13.5, xStiffness: 126, xDamping: 15, initialVelocity: 0.0)
        ]

        return profiles[index % profiles.count]
    }

    private struct MotionProfile {
        let angleScale: Double
        let xScale: Double
        let mass: Double
        let stiffness: Double
        let damping: Double
        let xStiffness: Double
        let xDamping: Double
        let initialVelocity: Double
    }
}

#Preview("Goal Card Row - 3") {
    let cards: [GoalCard] = [
        GoalCard(
            id: "1",
            title: "House Projects",
            emoji: "🏡",
            colorKey: "sage",
            sortOrder: 0,
            items: [
                GoalItem(id: "1", title: "Paint bedroom", notes: "", status: .open, dueDate: nil, completedAt: nil, completedBy: nil),
                GoalItem(id: "2", title: "Build shelves", notes: "", status: .done, dueDate: nil, completedAt: nil, completedBy: nil),
            ],
            createdAt: .now,
            createdBy: "preview",
            updatedAt: .now,
            updatedBy: "preview"
        ),
        GoalCard(
            id: "2",
            title: "Travel Plans",
            emoji: "✈️",
            colorKey: "blue",
            sortOrder: 1,
            items: [
                GoalItem(id: "1", title: "Book hotel", notes: "", status: .open, dueDate: nil, completedAt: nil, completedBy: nil)
            ],
            createdAt: .now,
            createdBy: "preview",
            updatedAt: .now,
            updatedBy: "preview"
        ),
        GoalCard(
            id: "3",
            title: "Date Ideas",
            emoji: "💛",
            colorKey: "pink",
            sortOrder: 2,
            items: [
                GoalItem(id: "1", title: "Try rooftop dinner", notes: "", status: .open, dueDate: nil, completedAt: nil, completedBy: nil)
            ],
            createdAt: .now,
            createdBy: "preview",
            updatedAt: .now,
            updatedBy: "preview"
        )
    ]

    let items = cards.map { GoalCardRowItem.card($0) }

    ScrollView {
        GoalCardRowView(
            items: items,
            rowStartIndex: 0,
            onCardTap: { _ in },
            onCreateTap: { _ in }
        )
        .installThemeDeviceTier()
        .padding(.vertical, 30)
    }
}

#Preview("Goal Card Row - 2 + Create") {
    let cards: [GoalCard] = [
        GoalCard(
            id: "1",
            title: "House Projects",
            emoji: "🏡",
            colorKey: "sage",
            sortOrder: 0,
            items: [
                GoalItem(id: "1", title: "Paint bedroom", notes: "", status: .open, dueDate: nil, completedAt: nil, completedBy: nil)
            ],
            createdAt: .now,
            createdBy: "preview",
            updatedAt: .now,
            updatedBy: "preview"
        ),
        GoalCard(
            id: "2",
            title: "Travel Plans",
            emoji: "✈️",
            colorKey: "blue",
            sortOrder: 1,
            items: [
                GoalItem(id: "1", title: "Book hotel", notes: "", status: .open, dueDate: nil, completedAt: nil, completedBy: nil)
            ],
            createdAt: .now,
            createdBy: "preview",
            updatedAt: .now,
            updatedBy: "preview"
        ),
    ]

    let items: [GoalCardRowItem] = cards.map { .card($0) } + [.create(slot: 2)]

    ScrollView {
        GoalCardRowView(
            items: items,
            rowStartIndex: 0,
            onCardTap: { _ in },
            onCreateTap: { _ in }
        )
        .installThemeDeviceTier()
        .padding(.vertical, 30)
    }
}
