//
//  ThreadDebugOverlay.swift
//  us
//
//  Created by Grant Rosario on 2/16/26.
//

import SwiftUI

/// Lightweight on-screen HUD for verifying the timeline thread math while scrolling.
/// Tip: prefer enabling this only in DEBUG builds.
struct ThreadDebugOverlay: View {
    let scrollViewHeight: CGFloat
    let bottomBuffer: CGFloat
    let contentHeight: CGFloat
    let minY: CGFloat
    let viewportBottom: CGFloat
    let revealed: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Thread Debug").font(.caption.weight(.semibold))
            Text("scrollViewHeight: \(scrollViewHeight, specifier: "%.1f")")
            Text("bottomBuffer: \(bottomBuffer, specifier: "%.1f")")
            Text("contentHeight: \(contentHeight, specifier: "%.1f")")
            Text("minY: \(minY, specifier: "%.1f")")
            Text("viewportBottom: \(viewportBottom, specifier: "%.1f")")
            Text("revealed: \(revealed, specifier: "%.1f")")
        }
        .font(.caption2.monospaced())
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.white.opacity(0.18), lineWidth: 1)
        )
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
    }
}


