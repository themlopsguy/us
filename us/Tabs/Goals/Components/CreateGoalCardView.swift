//
//  CreateGoalCardView.swift
//  us
//
//  Created by Grant Rosario on 3/12/26.
//

import SwiftUI

struct CreateGoalCardView: View {
    
    @Environment(\.themeDeviceTier) private var tier
    
    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color(hex: 0xE7E7E7))
                    .frame(width: Theme.Goals.goalCreateCradButtonSize(for: tier), height: Theme.Goals.goalCreateCradButtonSize(for: tier))
                    .shadow(color: .black.opacity(0.15), radius: 0, y: 4)

                Image(systemName: "plus")
                    .modifier(Theme.Typography.TitleStyle())
                    .foregroundStyle(Theme.Colors.dark)
            }

            Text("Create a new goal list!")
                .modifier(Theme.Typography.HeadlineStyle())
                .foregroundStyle(Theme.Colors.dark)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Spacer()
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white,
                            Color(hex: 0xE7E7E7)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(
                    Color(hex: 0xE4E4E4), lineWidth: 9
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

#Preview("Create Goal Card") {
    CreateGoalCardView()
        .installThemeDeviceTier()
        .frame(width: 260, height: 260)
        .padding()
        .background(Color.pink.opacity(0.12))
}
