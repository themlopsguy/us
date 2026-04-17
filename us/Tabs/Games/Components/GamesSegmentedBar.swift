//
//  GamesSegmentedBar.swift
//  us
//
//  Created by Grant Rosario on 4/14/26.
//

import SwiftUI

/// Top segmented control for the Games tab that switches between the
/// "Games" and "Quiz" sub-sections. The underline slides between the
/// two labels using `matchedGeometryEffect` so the animation is driven
/// by the selection change.
struct GamesSegmentedBar<Section: Hashable>: View {
    let sections: [(section: Section, title: String)]
    @Binding var selection: Section

    @Namespace private var underlineNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(sections, id: \.section) { item in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selection = item.section
                    }
                } label: {
                    VStack(spacing: 8) {
                        Text(item.title)
                            .font(.headline)
                            .foregroundStyle(
                                selection == item.section
                                    ? Theme.Colors.primaryDark
                                    : Color.secondary
                            )
                            .frame(maxWidth: .infinity)

                        ZStack {
                            Capsule()
                                .fill(Color.clear)
                                .frame(height: 3)

                            if selection == item.section {
                                Capsule()
                                    .fill(Theme.Colors.primary)
                                    .frame(height: 3)
                                    .matchedGeometryEffect(id: "underline", in: underlineNamespace)
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 8)
    }
}
