//
//  SimilarityGauge.swift
//  us
//
//  Created by Grant Rosario on 4/22/26.
//

import SwiftUI

/// Circular gauge shown at the top of quiz results for non-expressive quiz
/// types (WYR, ToT, WML, AoD, NHIE). Renders a 0–100% similarity score as
/// a gradient arc with the number animating from 0 on appear. When `score`
/// is nil (partner hasn't finished), the arc stays empty and the label
/// reads "?".
struct SimilarityGauge: View {
    /// Similarity in [0, 1], or nil when we don't have a complete pair.
    let score: Double?

    /// Arc stroke thickness. Exposed so callers can tune the look.
    var lineWidth: CGFloat = 14
    /// Overall diameter of the gauge.
    var size: CGFloat = 120
    /// Duration of the appear animation (arc + counter).
    var animationDuration: Double = 1.2

    @State private var animatedProgress: Double = 0
    @State private var animatedPercent: Int = 0
    @State private var hasAnimated = false

    private var targetPercent: Int {
        guard let s = score else { return 0 }
        return Int((s * 100).rounded())
    }

    // Extra breathing room so the rounded stroke caps and the gradient's
    // outer edge don't get clipped by the container frame.
    private var horizontalPadding: CGFloat { lineWidth }
    private var containerWidth: CGFloat { size + horizontalPadding * 2 }
    private var containerHeight: CGFloat { size / 2 }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                // Track + gradient arc are drawn inside a `size × size`
                // square (so `Circle` stays actually circular), then rotated
                // 180° so the visible top half sweeps left → top → right
                // as progress increases. The outer frame + `.clipped()`
                // trims off the unused bottom half while leaving padding
                // around the sides for stroke width.
                ZStack {
                    Circle()
                        .trim(from: 0, to: 0.5)
                        .stroke(
                            Theme.Colors.dark.opacity(0.12),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(180))

                    Circle()
                        .trim(from: 0, to: animatedProgress * 0.5)
                        .stroke(
                            // Pre-rotation the drawn half is 0° → 180° (right
                            // → bottom → left). After the 180° rotation the
                            // same pixels land on top, so to get primary at
                            // the visible left end and green at the visible
                            // right end, the gradient must span 0° → 180°
                            // pre-rotation with [green, primary].
                            AngularGradient(
                                gradient: Gradient(colors: [
                                    Theme.Colors.primary,
                                    Theme.Colors.primaryDark
                                    //.green,
                                ]),
                                center: .center,
                                startAngle: .degrees(0),
                                endAngle: .degrees(180)
                            ),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(180))
                }
                .frame(width: size, height: size)
                .frame(width: containerWidth, height: containerHeight, alignment: .top)

                // Number sits just above the arc's diameter line so it
                // reads as the gauge's readout without floating in dead space.
                Group {
                    if score == nil {
                        Text("?")
                            .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                    } else {
                        Text("\(animatedPercent)%")
                            .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }
                }
                .foregroundStyle(Theme.Colors.dark)
                .frame(width: containerWidth, height: containerHeight, alignment: .bottom)
            }
            .frame(width: containerWidth, height: containerHeight)

            Text("Similarity Score")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.Colors.dark.opacity(0.7))
        }
        .onAppear(perform: animateOnce)
    }

    private func animateOnce() {
        guard !hasAnimated, let s = score else { return }
        hasAnimated = true

        // Arc tweens smoothly via SwiftUI's animatable `trim`.
        withAnimation(.easeOut(duration: animationDuration)) {
            animatedProgress = s
        }

        // Counter needs explicit frame-by-frame stepping because @State
        // changes don't emit intermediate values to Text. Drive it with
        // eased interpolation across 60 frames so the number rolls up in
        // lockstep with the arc.
        let target = targetPercent
        let frameCount = 60
        let interval = animationDuration / Double(frameCount)
        for step in 0...frameCount {
            let t = Double(step) / Double(frameCount)
            let eased = 1 - pow(1 - t, 2)
            let value = Int((Double(target) * eased).rounded())
            DispatchQueue.main.asyncAfter(deadline: .now() + interval * Double(step)) {
                animatedPercent = value
            }
        }
    }
}

#Preview("87%") {
    SimilarityGauge(score: 0.87)
        .padding()
}

#Preview("Waiting") {
    SimilarityGauge(score: nil)
        .padding()
}

#Preview("Thin arc") {
    SimilarityGauge(score: 0.62, lineWidth: 6)
        .padding()
}

#Preview("Thick arc") {
    SimilarityGauge(score: 1.0, lineWidth: 20)
        .padding()
}
