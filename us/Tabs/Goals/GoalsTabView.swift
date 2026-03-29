//
//  GoalsTabView.swift
//  us
//
//  Created by Grant Rosario on 3/6/26.
//

import SwiftUI

private struct CreateGoalSlotSelection: Identifiable {
    let slot: Int
    var id: Int { slot }
}

struct GoalsTabView: View {

    @Environment(\.themeDeviceTier) private var tier
    @EnvironmentObject private var goalStore: GoalStore
    @State private var selectedCard: GoalCard?
    @State private var selectedCreateSlot: CreateGoalSlotSelection?

    var body: some View {
        ZStack {
            Image("goals-bg")
                .resizable()
                //.scaledToFill()
                .ignoresSafeArea()
            //Backgrounds.PrimaryBackgroundContainer {
                content
                    .navigationBarTitleDisplayMode(.inline)
            //}
            .fullScreenCover(item: $selectedCard) { card in
                GoalSheet(card: card)
            }
            .fullScreenCover(item: $selectedCreateSlot) { selection in
                NewGoalCardSheet(targetSlot: selection.slot)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if goalStore.isLoading && goalStore.goalCards.isEmpty {
            ProgressView("Loading Goals...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let errorMessage = goalStore.errorMessage, goalStore.goalCards.isEmpty {
            ContentUnavailableView(
                "Something went wrong",
                systemImage: "exclamationmark.triangle",
                description: Text(errorMessage)
            )

        } else {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .center, spacing: 6) {
                    Image("goals-header")
                        .resizable()
                        .scaledToFit()
                        .ignoresSafeArea()
                        .frame(width: Theme.Goals.goalsHeaderWidth(for: tier))
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal)

                VStack(spacing: Theme.Goals.goalTabSpacing(for: tier)) {
                    ForEach(Array(cardRows.enumerated()), id: \.offset) { rowIndex, row in
                        GoalCardRowView(
                            items: row,
                            rowStartIndex: rowIndex * 3,
                            onCardTap: { card in
                                selectedCard = card
                            },
                            onCreateTap: { slot in
                                selectedCreateSlot = CreateGoalSlotSelection(slot: slot)
                            }
                        )
                    }
                }
                .padding(.vertical, 8)

                Spacer(minLength: 0)
            }
            .padding(.top)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
    
    private let maxCardCount = 6

    private var rowItems: [GoalCardRowItem] {
        let cardsBySlot = Dictionary(
            uniqueKeysWithValues: goalStore.goalCards.map { ($0.sortOrder, $0) }
        )

        return (0..<maxCardCount).map { slot in
            if let card = cardsBySlot[slot] {
                return .card(card)
            } else {
                return .create(slot: slot)
            }
        }
    }

    private var cardRows: [[GoalCardRowItem]] {
        stride(from: 0, to: rowItems.count, by: 3).map { start in
            Array(rowItems[start..<min(start + 3, rowItems.count)])
        }
    }
}

#Preview("Goals Tab") {
    let session = SessionStore.preview(userID: "preview-user")
    let couple = CoupleStore.previewWithCouple()
    let goals = GoalStore.previewWithCards(
        sessionStore: session,
        coupleStore: couple
    )

    NavigationStack {
        GoalsTabView()
            .environmentObject(goals)
            .installThemeDeviceTier()
    }
}
