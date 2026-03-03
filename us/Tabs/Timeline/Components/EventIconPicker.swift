//
//  EventIconPicker.swift
//  us
//
//  Created by Grant Rosario on 2/9/26.
//

import SwiftUI
import ElegantEmojiPicker

struct EventIconPicker: View {
    @Binding var icon: Event.EventIcon
    @State private var isShowingPicker = false
    @State private var selectedEmoji: Emoji? = nil
    @ScaledMetric(relativeTo: .body) private var emojiSize: CGFloat = 18


    var body: some View {
        VStack(alignment: .center, spacing: 1) {
            Text("Icon")
                .modifier(Theme.Typography.TinyHeadlineStyle())
                .foregroundStyle(.secondary)

            Button {
                isShowingPicker = true
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.ultraThickMaterial)
                        .stroke(Theme.Colors.primary.opacity(0.5), lineWidth: 2)
//                        .overlay(
//                            RoundedRectangle(cornerRadius: 18, style: .continuous)
//                                .stroke(
//                                    Theme.Colors.subtleStroke,
//                                    lineWidth: 2
//                                )
//                        )

                    Text(icon.emoji ?? "✨")
                        .font(.system(size: emojiSize))
                }
                .aspectRatio(1, contentMode: .fit)
            }
            .buttonStyle(.plain)
            //.contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .emojiPicker(
            isPresented: $isShowingPicker,
            selectedEmoji: $selectedEmoji,
            detents: [.medium, .large],
            configuration: ElegantConfiguration(showRandom: false)
        )
        .onChange(of: selectedEmoji) { _, newValue in
            guard let emoji = newValue else { return }

            icon = .init(
                kind: .emoji,
                emoji: emoji.emoji,
                photoRef: nil
            )
        }
    }
}

private struct EmojiPickerSheet: View {
    @Binding var icon: Event.EventIcon
    @Environment(\.dismiss) private var dismiss

    private let emojis = [
        "✨","💝","🏁","🎉","❤️","📍","📸","🌟","🥂","🎂","🗓️","💫"
    ]

    var body: some View {
        NavigationStack {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible()), count: 5),
                spacing: 16
            ) {
                ForEach(emojis, id: \.self) { emoji in
                    Button {
                        icon = .init(kind: .emoji, emoji: emoji, photoRef: nil)
                        dismiss()
                    } label: {
                        Text(emoji)
                            .font(.system(size: 28))
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            .navigationTitle("Choose Icon")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium])
    }
}

#Preview("In Form") {
    struct PreviewHost: View {
        @State private var icon: Event.EventIcon = .init(kind: .emoji, emoji: "✨", photoRef: nil)

        var body: some View {
            Form {
                Section {
                    EventIconPicker(icon: $icon)
                }
                .listRowBackground(Color.clear)
            }
        }
    }

    return PreviewHost()
}
