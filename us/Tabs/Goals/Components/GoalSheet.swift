//
//  GoalSheet.swift
//  us
//
//  Created by Grant Rosario on 3/7/26.
//

import SwiftUI
import ElegantEmojiPicker

private struct GoalCardDraft {
    var title: String
    var emoji: String
    var colorKey: String
    var items: [GoalItem]

    init(card: GoalCard) {
        self.title = card.title
        self.emoji = card.emoji
        self.colorKey = card.colorKey
        self.items = card.items
    }
}

struct GoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.themeDeviceTier) private var tier
    @EnvironmentObject private var goalStore: GoalStore

    let card: GoalCard
    @State private var draft: GoalCardDraft
    @State private var isReordering = false
    @State private var isSaving = false
    @State private var editableNewItemIDs: Set<String> = []
    @FocusState private var focusedNewItemID: String?
    
    @State private var showConfetti = false
    @State private var confettiPlaybackID = UUID()
    @State private var isEditingCard = false
    @State private var isShowingEmojiPicker = false
    @State private var selectedEmoji: Emoji? = nil

    init(card: GoalCard) {
        self.card = card
        _draft = State(initialValue: GoalCardDraft(card: card))
    }

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                header
                    .padding(.horizontal, 20)
                
                if isEditingCard {
                    GoalCardColorPicker(selectedColorKey: $draft.colorKey)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                checklistSection
                
                itemControls
                    .padding(.horizontal, 20)
            }
            .animation(.spring(response: 0.28, dampingFraction: 0.9), value: isEditingCard)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .toolbar(.hidden, for: .navigationBar)
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 10) {
                Button {
                    isEditingCard.toggle()
                } label: {
                    Text(isEditingCard ? "Done" : "Edit")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect()
                }
                .buttonStyle(.plain)
                .disabled(isSaving)
                Button {
                    saveChanges()
                } label: {
                    Text(isSaving ? "Saving..." : "Save")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect()
                }
                .buttonStyle(.plain)
                .disabled(isSaving || card.id == nil || hasInvalidNewItems)

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .padding(10)
                        .glassEffect()
                }
                .buttonStyle(.plain)
                .disabled(isSaving)
            }
            .padding(.top, 14)
            .padding(.trailing, 16)
        }
        .overlay {
            if showConfetti {
                GoalConfettiOverlay {
                    showConfetti = false
                }
                .id(confettiPlaybackID)
                .transition(.opacity)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Group {
                if isEditingCard {
                    Button {
                        isShowingEmojiPicker = true
                    } label: {
                        Text(draft.emoji)
                            .font(.system(size: Theme.Goals.goalSheetEmojiSize(for: tier)))
                            .frame(width: Theme.Goals.goalSheetEmojiFrame(for: tier), height: Theme.Goals.goalSheetEmojiFrame(for: tier))
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(.white.opacity(0.35))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(.primary.opacity(0.18), lineWidth: 2)
                            )
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(draft.emoji)
                        .font(.system(size: Theme.Goals.goalSheetEmojiSize(for: tier)))
                }
            }

            if isEditingCard {
                TextField("Enter card title", text: $draft.title)
                    .modifier(Theme.Typography.LargeTitleStyle())
                    .fontDesign(.rounded)
                    .foregroundStyle(Theme.Colors.dark)
                    .textInputAutocapitalization(.words)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.white.opacity(0.35))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(.primary.opacity(0.18), lineWidth: 2)
                    )
            } else {
                Text(draft.title)
                    .modifier(Theme.Typography.LargeTitleStyle())
                    .fontDesign(.rounded)
                    .foregroundStyle(Theme.Colors.dark)
            }
        }
        .padding(.top, 32)
        .emojiPicker(
            isPresented: $isShowingEmojiPicker,
            selectedEmoji: $selectedEmoji,
            detents: [.medium, .large],
            configuration: ElegantConfiguration(showRandom: false)
        )
        .onChange(of: selectedEmoji) { _, newValue in
            guard let emoji = newValue?.emoji else { return }
            draft.emoji = emoji
        }
    }
    
    private var itemControls: some View {
        HStack(spacing: 12) {
            Button {
                let newItem = makeNewGoalItem()
                draft.items.append(newItem)
                editableNewItemIDs.insert(newItem.id)

                DispatchQueue.main.async {
                    focusedNewItemID = newItem.id
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Goal")
                }
                .modifier(Theme.Typography.SmallHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .fontDesign(.rounded)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .glassEffect()
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) {
                    isReordering.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "line.3.horizontal")
                    Text(isReordering ? "Done Reordering" : "Reorder")
                }
                .modifier(Theme.Typography.SmallHeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .fontDesign(.rounded)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .glassEffect()
            }
            .buttonStyle(.plain)

            Spacer()
            
        }.disabled(isSaving)
    }
    
    private func makeNewGoalItem() -> GoalItem {
        GoalItem(
            id: UUID().uuidString,
            title: "",
            notes: "",
            status: .open,
            dueDate: nil,
            completedAt: nil,
            completedBy: nil
        )
    }
    
    private func deleteItem(id: String) {
        draft.items.removeAll { $0.id == id }
        editableNewItemIDs.remove(id)
    }
    
    private func moveItems(from source: IndexSet, to destination: Int) {
        draft.items.move(fromOffsets: source, toOffset: destination)
    }
    
    private func toggleCompletion(for id: String) {
        guard let index = draft.items.firstIndex(where: { $0.id == id }) else { return }

        let wasOpen = draft.items[index].status == .open

        if draft.items[index].status == .done {
            draft.items[index].status = .open
            draft.items[index].completedAt = nil
            draft.items[index].completedBy = nil
        } else {
            draft.items[index].status = .done
            draft.items[index].completedAt = Date()
            draft.items[index].completedBy = nil
        }

        if wasOpen && draft.items[index].status == .done {
            confettiPlaybackID = UUID()
            withAnimation(.easeInOut(duration: 0.15)) {
                showConfetti = true
            }
        }
    }
    
    private func saveChanges() {
        guard let cardId = card.id, !cardId.isEmpty else { return }
        guard !isSaving else { return }

        isSaving = true

        Task {
            await goalStore.updateCard(
                cardId: cardId,
                title: draft.title,
                emoji: draft.emoji,
                colorKey: draft.colorKey
            )
            
            await goalStore.replaceItems(cardId: cardId, items: draft.items)

            await MainActor.run {
                isSaving = false
                editableNewItemIDs.removeAll()
                dismiss()
            }
        }
    }
    
    private var hasInvalidNewItems: Bool {
        draft.items.contains { item in
            editableNewItemIDs.contains(item.id) &&
            item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private var checklistSection: some View {
        Group {
            if draft.items.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("No goals yet...")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.horizontal, 20)
                .padding(.top, 8)

            } else {
                List {
                    ForEach($draft.items) { $item in
                        Group {
                            if editableNewItemIDs.contains(item.id) {
                                GoalSheetEditableItemRow(
                                    item: $item,
                                    focusedItemID: $focusedNewItemID
                                )
                            } else {
                                GoalSheetItemRow(item: item) {
                                    toggleCompletion(for: item.id)
                                }
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                        .listRowBackground(Color.clear)
                        .moveDisabled(!isReordering)
                        .listRowSeparator(.hidden)
                        .modifier(GoalSheetSwipeDeleteModifier(
                            isEnabled: !isReordering,
                            onDelete: {
                                deleteItem(id: item.id)
                            }
                        ))
                    }
                    .onMove(perform: moveItems)
                }
                .disabled(isSaving)
                .environment(\.editMode, .constant(isReordering ? .active : .inactive))
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
        }
    }

    private var backgroundColor: Color {
        switch draft.colorKey.lowercased() {
        case "pink":
            return Color(hex: 0xFFD5D6)
        case "blue":
            return Color(hex: 0xC5E8FF)
        case "purple":
            return Color(hex: 0xE4C5FF)
        case "green":
            return Color(hex: 0xC5F1B6)
        case "sage":
            return Color(hex: 0xAFC6A7)
        case "orange":
            return Color(hex: 0xFFDAB4)
        default:
            return .gray.opacity(0.18)
        }
    }
}

private struct GoalSheetSwipeDeleteModifier: ViewModifier {
    let isEnabled: Bool
    let onDelete: () -> Void

    func body(content: Content) -> some View {
        if isEnabled {
            content.swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                }
            }
        } else {
            content
        }
    }
}

#Preview("Goal Sheet") {
    let session = SessionStore.preview(userID: "preview-user")
    let couple = CoupleStore.previewWithCouple()
    let goals = GoalStore(sessionStore: session, coupleStore: couple, shouldBind: false)

    GoalSheet(
        card: GoalCard(
            id: "preview-card",
            title: "Date Ideas",
            emoji: "💛",
            colorKey: "blue",
            sortOrder: 0,
            items: [
                GoalItem(
                    id: "1",
                    title: "Plan a weekend getaway",
                    notes: "Bring wine and blankets.",
                    status: .open,
                    dueDate: nil,
                    completedAt: nil,
                    completedBy: nil
                ),
                GoalItem(
                    id: "2",
                    title: "Try rooftop dinner",
                    notes: "",
                    status: .done,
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
    .installThemeDeviceTier()
    .environmentObject(goals)
}
