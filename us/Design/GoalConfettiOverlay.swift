//
//  GoalConfettiOverlay.swift
//  us
//
//  Created by Grant Rosario on 3/11/26.
//

import SwiftUI
import RiveRuntime

struct GoalConfettiOverlay: View {
    let onFinished: () -> Void

    private let confetti = RiveViewModel(fileName: "confetti-full-screen")

    var body: some View {
        confetti.view()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .onAppear {
                confetti.reset()
                confetti.play()

                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1400))
                    onFinished()
                }
            }
    }
}
