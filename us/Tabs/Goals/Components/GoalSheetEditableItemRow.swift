//
//  GoalSheetEditableItemRow.swift
//  us
//
//  Created by Grant Rosario on 3/11/26.
//

import SwiftUI

struct GoalSheetEditableItemRow: View {
    @Binding var item: GoalItem
    @FocusState.Binding var focusedItemID: String?
    @FocusState private var isTitleFocused: Bool
    @State private var showDatePicker = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: item.status == .done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(item.status == .done ? .green : Theme.Colors.dark.opacity(0.5))
                .modifier(Theme.Typography.TitleStyle())

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    TextField("Enter goal title", text: $item.title)
                        .modifier(Theme.Typography.HeadlineStyle())
                        .fontDesign(.rounded)
                        .lineLimit(1)
                        .foregroundStyle(Theme.Colors.dark)
                        .textInputAutocapitalization(.sentences)
                        .focused($isTitleFocused)
                }
            }
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 90, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(0.15), radius: 0, y: 8)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 90, style: .continuous)
                .stroke(Theme.Colors.primary, lineWidth: 4)
        )
        .onAppear {
            if focusedItemID == item.id {
                DispatchQueue.main.async {
                    isTitleFocused = true
                }
            }
        }
        .onChange(of: focusedItemID) { _, newValue in
            isTitleFocused = (newValue == item.id)
        }
        .onChange(of: isTitleFocused) { _, newValue in
            if newValue {
                focusedItemID = item.id
            } else if focusedItemID == item.id {
                focusedItemID = nil
            }
        }
    }
}

private struct GoalSheetEditableItemRowPreviewHost: View {
    @State private var item = GoalItem(
        id: "preview-editable",
        title: "",
        notes: "",
        status: .open,
        dueDate: nil,
        completedAt: nil,
        completedBy: nil
    )

    @FocusState private var focusedItemID: String?

    var body: some View {
        GoalSheetEditableItemRow(
            item: $item,
            focusedItemID: $focusedItemID
        )
        .padding()
        .background(Color(.systemGroupedBackground))
    }
}

#Preview("Goal Sheet Editable Item Row") {
    GoalSheetEditableItemRowPreviewHost()
}
