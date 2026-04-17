//
//  WordEntryView.swift
//  us
//
//  Created by Grant Rosario on 4/2/26.
//

import SwiftUI

struct WordEntryView: View {
    let isDrawer: Bool
    let onSubmit: (String) -> Void

    @State private var word: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            if isDrawer {
                drawerEntry
            } else {
                guesserWaiting
            }

            Spacer()
        }
        .padding()
    }

    private var drawerEntry: some View {
        VStack(spacing: 20) {
            Image(systemName: "pencil.tip")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Colors.primary)

            Text("What will you draw?")
                .font(.title3.weight(.semibold))

            Text("Enter a single word for your partner to guess.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("Enter a word", text: $word)
                .textFieldStyle(.plain)
                .font(.title3.weight(.medium))
                .multilineTextAlignment(.center)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.thinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(.quaternary, lineWidth: 1)
                )
                .padding(.horizontal, 40)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .focused($isFocused)
                .onSubmit {
                    submitWord()
                }

            Button {
                submitWord()
            } label: {
                Text("Start Drawing")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 180, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isValidWord ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.4))
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isValidWord)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .padding(.horizontal, 32)
        .onAppear {
            isFocused = true
        }
    }

    private var guesserWaiting: some View {
        VStack(spacing: 20) {
            ProgressView()
                .controlSize(.large)

            Text("Waiting for drawer...")
                .font(.title3.weight(.semibold))

            Text("Your partner is choosing what to draw.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.quaternary, lineWidth: 1)
        )
        .padding(.horizontal, 32)
    }

    private var isValidWord: Bool {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && !trimmed.contains(" ")
    }

    private func submitWord() {
        guard isValidWord else { return }
        onSubmit(word.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
