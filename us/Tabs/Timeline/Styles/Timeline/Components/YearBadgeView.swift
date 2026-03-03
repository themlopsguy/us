//
//  YearBadgeView.swift
//  us
//
//  Created by Grant Rosario on 3/1/26.
//

import SwiftUI

struct YearBadgeView: View {
    let year: Int

    var body: some View {
        HStack(spacing: 12) {

            // Left Line
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.Colors.primary.opacity(0.75),
                            Theme.Colors.primaryDark.opacity(0.75)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(100)
                .frame(height: 2)
                .frame(maxWidth: .infinity)

            // Capsule Year
            Text(String(year))
                .modifier(Theme.Typography.TitleStyle())
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Theme.Colors.primary,
                            Theme.Colors.primaryDark
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Theme.Colors.primary, lineWidth: 2)
                )

            // Right Line
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Theme.Colors.primaryDark.opacity(0.75),
                            Theme.Colors.primary.opacity(0.75)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(100)
                .frame(height: 2)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

#Preview {
    YearBadgeView(year: 2013)
}
