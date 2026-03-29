//
//  GoalCardColorPicker.swift
//  us
//
//  Created by Grant Rosario on 3/12/26.
//

import SwiftUI

struct GoalCardColorPicker: View {
    @Binding var selectedColorKey: String
    @Environment(\.themeDeviceTier) private var tier

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(colorOptions) { option in
                    Button {
                        selectedColorKey = option.key
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: option.colors,
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: Theme.Goals.goalColorPickerSize(for: tier), height: Theme.Goals.goalColorPickerSize(for: tier))
                                .shadow(color: .black.opacity(0.15), radius: 0, y: 6)

                            Circle()
                                .stroke(.gray, lineWidth: 3)
                                .frame(width: Theme.Goals.goalColorPickerSize(for: tier), height: Theme.Goals.goalColorPickerSize(for: tier)+20)

                            if selectedColorKey == option.key {
                                Image(systemName: "checkmark")
                                    .modifier(Theme.Typography.SmallTitleStyle())
                                    .foregroundStyle(.gray)
                            }
                        }
                        .scaleEffect(selectedColorKey == option.key ? 1.06 : 1.0)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 4)
        }
    }
}

private struct GoalCardPaletteOption: Identifiable {
    let id: String
    let key: String
    let colors: [Color]
}

private let colorOptions: [GoalCardPaletteOption] = [
    .init(id: "pink", key: "pink", colors: [
        Color(hex: 0xFFD5D6)
    ]),
    .init(id: "blue", key: "blue", colors: [
        Color(hex: 0xC5E8FF)
    ]),
    .init(id: "purple", key: "purple", colors: [
        Color(hex: 0xE4C5FF)
    ]),
    .init(id: "green", key: "green", colors: [
        Color(hex: 0xC5F1B6)
    ]),
    .init(id: "sage", key: "sage", colors: [
        Color(hex: 0xAFC6A7)
    ]),
    .init(id: "orange", key: "orange", colors: [
        Color(hex: 0xFFDAB4)
    ])
]

#Preview("GoalCardColorPicker") {
    PreviewGoalCardColorPicker()
        .padding(.vertical, 24)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 1.0, green: 0.93, blue: 0.95),
                    Color(red: 0.98, green: 0.96, blue: 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
}

private struct PreviewGoalCardColorPicker: View {
    @State private var selectedColorKey = "pink"

    var body: some View {
        GoalCardColorPicker(selectedColorKey: $selectedColorKey)
            .installThemeDeviceTier()
    }
}
