//
//  IconDrawer.swift
//  us
//
//  Created by Grant Rosario on 2/10/26.
//

import SwiftUI

struct IconDrawer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 12) {
            content
        }
        .fixedSize(horizontal: false, vertical: true) // <-- key for dynamic height
        //.padding(10)
//        .background(
//            RoundedRectangle(cornerRadius: 20, style: .continuous)
//                .fill(.ultraThinMaterial)
//                .overlay(
//                    RoundedRectangle(cornerRadius: 20, style: .continuous)
//                        .stroke(Theme.Colors.subtleStroke, lineWidth: 1)
//                )
//        )
//        .shadow(radius: 8, y: 4)
    }
}



