//
//  NewGoalCardSheet.swift
//  us
//
//  Created by Grant Rosario on 3/12/26.
//

import SwiftUI
import ElegantEmojiPicker

private struct NewGoalCardDraft {
    var title: String
    var emoji: String
    var colorKey: String
    var items: [GoalItem]
}

struct NewGoalCardSheet: View {
    @Environment(\.themeDeviceTier) private var tier
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var goalStore: GoalStore
    
    let targetSlot: Int

    @State private var draft: NewGoalCardDraft
    @State private var isReordering = false
    @State private var isSaving = false
    @State private var editableNewItemIDs: Set<String> = []
    @FocusState private var focusedNewItemID: String?

    @State private var isEditingCard = true
    @State private var isShowingEmojiPicker = false
    @State private var selectedEmoji: Emoji? = nil
    
    private static func randomStarterColorKey() -> String {
        ["pink", "blue", "purple", "green", "sage", "orange"].randomElement() ?? "pink"
    }

    init(targetSlot: Int) {
        self.targetSlot = targetSlot
        
        let firstItem = GoalItem(
            id: UUID().uuidString,
            title: "",
            notes: "",
            status: .open,
            dueDate: nil,
            completedAt: nil,
            completedBy: nil
        )

        _draft = State(initialValue: NewGoalCardDraft(
            title: "",
            emoji: Self.randomStarterEmoji(),
            colorKey: Self.randomStarterColorKey(),
            items: [firstItem]
        ))

        _editableNewItemIDs = State(initialValue: [firstItem.id])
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
                    saveNewCard()
                } label: {
                    Text(isSaving ? "Saving..." : "Save")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .foregroundStyle(Theme.Colors.dark)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .glassEffect()
                }
                .buttonStyle(.plain)
                .disabled(isSaving || hasInvalidCardTitle || hasInvalidNewItems)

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
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isEditingCard {
                Button {
                    isShowingEmojiPicker = true
                } label: {
                    Text(draft.emoji.isEmpty ? "✨" : draft.emoji)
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
                Text(draft.emoji.isEmpty ? "✨" : draft.emoji)
                    .font(.system(size: Theme.Goals.goalSheetEmojiSize(for: tier)))
            }

            if isEditingCard {
                TextField("Title", text: $draft.title)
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
                Text(draft.title.isEmpty ? "Title" : draft.title)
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

    private var checklistSection: some View {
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
                .modifier(NewGoalSheetSwipeDeleteModifier(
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
        }
        .disabled(isSaving)
    }

    private func saveNewCard() {
        guard !isSaving else { return }
        guard !hasInvalidCardTitle else { return }
        guard !hasInvalidNewItems else { return }

        isSaving = true

        let cleanedItems = draft.items.filter {
            !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        Task {
            await goalStore.createCard(
                title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                emoji: draft.emoji.isEmpty ? "✨" : draft.emoji,
                colorKey: draft.colorKey,
                sortOrder: targetSlot,
                items: cleanedItems
            )

            await MainActor.run {
                isSaving = false
                dismiss()
            }
        }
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

        if draft.items.isEmpty {
            let replacement = makeNewGoalItem()
            draft.items = [replacement]
            editableNewItemIDs = [replacement.id]
        }
    }

    private func moveItems(from source: IndexSet, to destination: Int) {
        draft.items.move(fromOffsets: source, toOffset: destination)
    }

    private func toggleCompletion(for id: String) {
        guard let index = draft.items.firstIndex(where: { $0.id == id }) else { return }

        if draft.items[index].status == .done {
            draft.items[index].status = .open
            draft.items[index].completedAt = nil
            draft.items[index].completedBy = nil
        } else {
            draft.items[index].status = .done
            draft.items[index].completedAt = Date()
            draft.items[index].completedBy = nil
        }
    }

    private var hasInvalidCardTitle: Bool {
        draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasInvalidNewItems: Bool {
        draft.items.contains { item in
            editableNewItemIDs.contains(item.id) &&
            item.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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

    private static func randomStarterEmoji() -> String {
        [
            "✨", "💛", "🌴", "🏡", "🍽️", "🎯",
            "🎉", "🗺️", "🌈", "🧳", "🪴", "🎶"
        ].randomElement() ?? "✨"
    }
}

private struct NewGoalSheetSwipeDeleteModifier: ViewModifier {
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
