//
//  DrawingCanvasView.swift
//  us
//
//  Created by Grant Rosario on 4/2/26.
//

import SwiftUI

/// A drawing canvas that renders strokes and optionally allows drawing via finger gestures.
/// All points are stored in normalized coordinates (0...1) so they render
/// correctly on different screen sizes.
struct DrawingCanvasView: View {
    /// Completed strokes synced from Firestore.
    let strokes: [DrawingStroke]

    /// The in-progress stroke being drawn by the other device, synced from Firestore.
    let activeStroke: [DrawingPoint]

    /// Whether the user can draw (true for drawer, false for guesser).
    let canDraw: Bool

    /// Called continuously as the drawer moves their finger, with the full
    /// in-progress point array. Used for real-time streaming.
    var onActiveStrokeChanged: (([DrawingPoint]) -> Void)? = nil

    /// Called when the drawer finishes a stroke (lifts finger).
    var onStrokeCompleted: ((DrawingStroke) -> Void)? = nil

    /// Called when the drawer taps the clear button.
    var onClear: (() -> Void)? = nil

    /// Local points for the stroke currently being drawn on this device.
    @State private var localPoints: [DrawingPoint] = []

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(.quaternary, lineWidth: 1)
                    )

                // Render all strokes
                Canvas { context, size in
                    // Completed strokes
                    for stroke in strokes {
                        drawStroke(stroke.points, in: size, context: &context)
                    }

                    if canDraw {
                        // Drawer sees their own local in-progress stroke
                        if !localPoints.isEmpty {
                            drawStroke(localPoints, in: size, context: &context)
                        }
                    } else {
                        // Guesser sees the streamed active stroke from Firestore
                        if !activeStroke.isEmpty {
                            drawStroke(activeStroke, in: size, context: &context)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Clear button (top-right, drawer only)
                if canDraw, onClear != nil {
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                localPoints = []
                                onClear?()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.secondary)
                                    .padding(8)
                                    .background(.thinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .padding(8)
                        }
                        Spacer()
                    }
                }
            }
            .gesture(
                canDraw ?
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let normalized = DrawingPoint(
                            x: Double(value.location.x / geo.size.width),
                            y: Double(value.location.y / geo.size.height)
                        )
                        localPoints.append(normalized)
                        onActiveStrokeChanged?(localPoints)
                    }
                    .onEnded { _ in
                        guard !localPoints.isEmpty else { return }
                        let stroke = DrawingStroke(points: localPoints)
                        localPoints = []
                        onStrokeCompleted?(stroke)
                    }
                : nil
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func drawStroke(
        _ points: [DrawingPoint],
        in size: CGSize,
        context: inout GraphicsContext
    ) {
        guard points.count >= 2 else {
            if let p = points.first {
                let center = CGPoint(x: p.x * Double(size.width), y: p.y * Double(size.height))
                let rect = CGRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)
                context.fill(Path(ellipseIn: rect), with: .color(.black))
            }
            return
        }

        var path = Path()
        let first = points[0]
        path.move(to: CGPoint(x: first.x * Double(size.width), y: first.y * Double(size.height)))

        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.x * Double(size.width), y: point.y * Double(size.height)))
        }

        context.stroke(path, with: .color(.black), lineWidth: 3)
    }
}
