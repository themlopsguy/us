//
//  TimelineThreadView.swift
//  us
//
//  Created by Grant Rosario on 2/16/26.
//

import SwiftUI


/// Simple vertical timeline “thread” that naturally reveals as the user scrolls.
/// Put this as a background behind your scroll content (e.g. a LazyVStack).
struct TimelineThreadView: View {

    /// Distance from the leading edge of the background container to the center of the thread.
    var xOffset: CGFloat = 26

    var lineWidth: CGFloat = 12
    var opacity: CGFloat = 1

    var body: some View {
        GeometryReader { proxy in
            let h = max(1, proxy.size.height)

            // Horizontal center of the available width
//            let x = proxy.size.width / 2

            let centerX = proxy.size.width / 2
            let threadPath = buildThreadPath(height: h, centerX: centerX)

            threadPath
                .stroke(
                    Theme.Colors.primary.opacity(opacity),
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: proxy.size.width, height: h, alignment: .topLeading)
                .allowsHitTesting(false)

        }
    }
}
// MARK: - Thread segments (direction-aware)

private struct ThreadPen {
    var point: CGPoint
    var dir: CGVector   // should be normalized
}

private protocol ThreadSegment {
    /// Appends drawing commands starting from `pen.point`, using `pen.dir`.
    /// Returns the updated pen (new point + new direction).
    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen
}

// Helpers
private extension CGVector {
    var length: CGFloat { sqrt(dx*dx + dy*dy) }

    func normalized() -> CGVector {
        let len = max(0.0001, length)
        return CGVector(dx: dx / len, dy: dy / len)
    }

    func rotated(radians: CGFloat) -> CGVector {
        let c = cos(radians)
        let s = sin(radians)
        return CGVector(
            dx: dx * c - dy * s,
            dy: dx * s + dy * c
        )
    }
}

private extension CGPoint {
    func moved(by v: CGVector, distance: CGFloat) -> CGPoint {
        CGPoint(x: x + v.dx * distance, y: y + v.dy * distance)
    }
}

private func clamp01(_ x: CGFloat) -> CGFloat { min(1, max(0, x)) }

private struct StraightSegment: ThreadSegment {
    var length: CGFloat
    /// Control handle length as a fraction of segment length.
    /// 0.33–0.45 usually feels good.
    var handleFraction: CGFloat = 0.4

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let dir = pen.dir.normalized()
        let start = pen.point
        let end = start.moved(by: dir, distance: length)

        let h = max(6, length * handleFraction)

        // A cubic Bézier that is geometrically the same as a straight line,
        // but gives the renderer tangent handles for smoother joins.
        let c1 = start.moved(by: dir, distance: h)
        let c2 = end.moved(by: CGVector(dx: -dir.dx, dy: -dir.dy), distance: h)

        path.addCurve(to: end, control1: c1, control2: c2)
        return ThreadPen(point: end, dir: dir)
    }
}

private struct RightCurveSegment: ThreadSegment {
    /// 0...1 maps to 0...π (up to 180° turn)
    var strength: CGFloat
    /// Travel distance for this segment (roughly arc length)
    var length: CGFloat
    /// Handle size (bigger = smoother / wider)
    var handle: CGFloat = 80

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let dir0 = pen.dir.normalized()

        let angle = CGFloat.pi * clamp01(strength)          // 0...π
        let dir1 = dir0.rotated(radians: -angle).normalized() // right turn

        let start = pen.point

        // ✅ Move along the average direction so we actually drift right
        let avg = CGVector(dx: dir0.dx + dir1.dx, dy: dir0.dy + dir1.dy).normalized()
        let end = start.moved(by: avg, distance: max(1, length))

        // Tangent-matched controls for smooth join
        let s = clamp01(strength)
        let h = max(10, handle * (0.35 + 0.65 * s))

        let c1 = start.moved(by: dir0, distance: h)
        let c2 = end.moved(by: CGVector(dx: -dir1.dx, dy: -dir1.dy), distance: h)

        path.addCurve(to: end, control1: c1, control2: c2)
        return ThreadPen(point: end, dir: dir1)
    }
}



private struct LeftCurveSegment: ThreadSegment {
    var strength: CGFloat
    var length: CGFloat
    var handle: CGFloat = 80

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let dir0 = pen.dir.normalized()

        let angle = CGFloat.pi * clamp01(strength)
        let dir1 = dir0.rotated(radians: angle).normalized() // left turn

        let start = pen.point

        let avg = CGVector(dx: dir0.dx + dir1.dx, dy: dir0.dy + dir1.dy).normalized()
        let end = start.moved(by: avg, distance: max(1, length))

        let s = clamp01(strength)
        let h = max(10, handle * (0.35 + 0.65 * s))

        let c1 = start.moved(by: dir0, distance: h)
        let c2 = end.moved(by: CGVector(dx: -dir1.dx, dy: -dir1.dy), distance: h)

        path.addCurve(to: end, control1: c1, control2: c2)
        return ThreadPen(point: end, dir: dir1)
    }
}

private struct CurveToCenterSegment: ThreadSegment {
    var targetX: CGFloat
    /// How far (vertically) this correction segment should travel.
    var length: CGFloat = 260
    var handle: CGFloat = 160

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let start = pen.point
        let dir0 = pen.dir.normalized()

        // End after a fixed travel length, not at the bottom of the view
        let end = CGPoint(x: targetX, y: start.y + max(1, length))

        // We want to end pointing straight down
        let dir1 = CGVector(dx: 0, dy: 1)

        let dist = hypot(end.x - start.x, end.y - start.y)
        let h = min(max(30, handle), dist * 0.65)

        let c1 = start.moved(by: dir0, distance: h)
        let c2 = end.moved(by: CGVector(dx: 0, dy: -1), distance: h)

        path.addCurve(to: end, control1: c1, control2: c2)
        return ThreadPen(point: end, dir: dir1)
    }
}

private struct RightLoopSegment: ThreadSegment {

    /// Tune these if you ever want variants (tight loop / wide loop, etc.)
    var entry: (strength: CGFloat, length: CGFloat, handle: CGFloat) = (0.35, 190, 110)
    var peak:  (strength: CGFloat, length: CGFloat, handle: CGFloat) = (0.95, 100,  90)
    var exit:  (strength: CGFloat, length: CGFloat, handle: CGFloat) = (0.75, 190, 100)

    /// Small straight “settle” at the end so the next segment joins cleanly.
    var settle: CGFloat = 20

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        var p = pen

        // Build the exact sequence you tested.
        let parts: [ThreadSegment] = [
            RightCurveSegment(strength: entry.strength, length: entry.length, handle: entry.handle),
            RightCurveSegment(strength: peak.strength,  length: peak.length,  handle: peak.handle),
            RightCurveSegment(strength: exit.strength,  length: exit.length,  handle: exit.handle),
            StraightSegment(length: settle)
        ]

        for seg in parts {
            p = seg.append(to: &path, pen: p)
        }

        return p
    }
}

private struct LeftTurnSegment: ThreadSegment {
    
    /// Default values based on your verified good-looking curve.
    var strength: CGFloat = 0.35
    var length: CGFloat = 120
    var handle: CGFloat = 80

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let segment = LeftCurveSegment(
            strength: strength,
            length: length,
            handle: handle
        )
        
        return segment.append(to: &path, pen: pen)
    }
}

private struct RightTurnSegment: ThreadSegment {
    
    /// Default values based on your verified good-looking curve.
    var strength: CGFloat = 0.35
    var length: CGFloat = 120
    var handle: CGFloat = 80

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        let segment = RightCurveSegment(
            strength: strength,
            length: length,
            handle: handle
        )
        
        return segment.append(to: &path, pen: pen)
    }
}

/// Conditionally recenters the thread toward `centerX` if there is remaining space
/// in the container. Useful as a “cleanup” segment near the end of the thread.
private struct RecenterSegment: ThreadSegment {

    /// Total available drawing height (the same `h` you pass into buildThreadPath)
    var containerHeight: CGFloat

    /// Where to recenter horizontally
    var centerX: CGFloat

    /// Maximum amount of recentering to do (prevents a huge forced correction)
    var maxLength: CGFloat = 180

    /// Handle used by CurveToCenterSegment for the recenter curve
    var handle: CGFloat = 180

    func append(to path: inout Path, pen: ThreadPen) -> ThreadPen {
        // If we're already at/after the bottom, do nothing.
        guard pen.point.y < containerHeight else { return pen }

        let remaining = containerHeight - pen.point.y
        let correctionLen = min(remaining, maxLength)

        return CurveToCenterSegment(
            targetX: centerX,
            length: correctionLen,
            handle: handle
        )
        .append(to: &path, pen: pen)
    }
}




private func buildThreadPath(height h: CGFloat, centerX: CGFloat) -> Path {
    var path = Path()

    // Start at top center, going straight down
    var pen = ThreadPen(
        point: CGPoint(x: centerX, y: 0),
        dir: CGVector(dx: 0, dy: 1)
    )

    path.move(to: pen.point)

    // ✅ Try a few segments
    let segments: [ThreadSegment] = [
        RightLoopSegment(),
//        StraightSegment(length: 140),
//        RightCurveSegment(strength: 0.35, length: 190, handle: 110),
//        RightCurveSegment(strength: 0.95, length: 100, handle: 90),
//        RightCurveSegment(strength: 0.75, length: 190, handle: 100),
//        LeftCurveSegment(strength: 0.05, length: 20, handle: 10),
//        RightCurveSegment(strength: 0.05, length: 30, handle: 90),
//        LeftCurveSegment(strength: 0.35, length: 120, handle: 80),
        RecenterSegment(containerHeight: h, centerX: centerX, maxLength: 100, handle: 180),
        RightLoopSegment(),
        RecenterSegment(containerHeight: h, centerX: centerX, maxLength: 100, handle: 180),
        RightLoopSegment(),
        RecenterSegment(containerHeight: h, centerX: centerX, maxLength: 100, handle: 180),
        RightLoopSegment(),
        RecenterSegment(containerHeight: h, centerX: centerX, maxLength: 100, handle: 180),
        RightLoopSegment(),
        //StraightSegment(length: 20),
        //RightCurveSegment(strength: 0.15, length: 90, handle: 40),
        //StraightSegment(length: 20),
//        RightCurveSegment(strength: 0.35, length: 120, handle: 80),
//        RightLoopSegment(),
        //StraightSegment(length: 20),
//        LeftCurveSegment(strength: 0.35, length: 120, handle: 80),
        
//        RightCurveSegment(strength: 0.35, length: 120, handle: 80),
//        LeftCurveSegment(strength: 0.35, length: 120, handle: 80),
//        LeftCurveSegment(strength: 0.35, length: 120, handle: 80),
//        RightCurveSegment(strength: 0.35, length: 120, handle: 80),
//        RightCurveSegment(strength: 0.30, length: 100, handle: 60),
//        StraightSegment(length: 70),
//        LeftCurveSegment(strength: 0.25, length: 120, handle: 80),
//        StraightSegment(length: 70),
//        RightCurveSegment(strength: 0.30, length: 100, handle: 60),
//        StraightSegment(length: 140),
//        LeftCurveSegment(strength: 0.35, length: 120, handle: 150),
//        LoopSegment(height: 100, width: 120, pointiness: 0.7, exitLength: 40),
//        StraightSegment(length: 240),
//        LeftCurveSegment(strength: 0.25, length: 90, handle: 70),
//        StraightSegment(length: 240),
    ]

    for seg in segments {
        pen = seg.append(to: &path, pen: pen)
    }

//    // Smoothly return to center and point down, but DON'T jump to the bottom
//    if pen.point.y < h {
//        let remaining = h - pen.point.y
//        let correctionLen = min(remaining, 180) // tweak 180–360 to taste
//
//        pen = CurveToCenterSegment(targetX: centerX, length: correctionLen, handle: 180)
//            .append(to: &path, pen: pen)
//    }

    return path
}



/// Always-visible thread behind the content.
/// No masking, no scroll math — we just size it to the ScrollView content height.
struct StaticTimelineThreadBackground: ViewModifier {
    let contentHeight: CGFloat
    var xOffset: CGFloat = 38
    var lineWidth: CGFloat = 12
    var opacity: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .background(alignment: .top) {
                TimelineThreadView(
                    xOffset: xOffset,
                    lineWidth: lineWidth,
                    opacity: opacity
                )
                .frame(height: max(1, contentHeight))
            }
    }
}

extension View {
    func timelineThreadBackground(
        contentHeight: CGFloat,
        xOffset: CGFloat = 38,
        lineWidth: CGFloat = 12,
        opacity: CGFloat = 1
    ) -> some View {
        modifier(StaticTimelineThreadBackground(
            contentHeight: contentHeight,
            xOffset: xOffset,
            lineWidth: lineWidth,
            opacity: opacity
        ))
    }
}


// MARK: - Preview

#Preview("TimelineThreadView") {
    ZStack {
        // Gradient background so you can see the thread + glass behavior
//        LinearGradient(
//            colors: [
//                Theme.Colors.primary.opacity(1),
//                .black
//            ],
//            startPoint: .topLeading,
//            endPoint: .bottomTrailing
//        )
//        .ignoresSafeArea()
        
        // Thread behind the “cards”
        TimelineThreadView(
            lineWidth: 18
        )

//        VStack(spacing: 78) {
//            // Fake “cards” to judge weaving behind content
//            RoundedRectangle(cornerRadius: 28, style: .continuous)
//                .glassEffect(.clear, in: .rect(cornerRadius: 28))
//                .frame(height: 170)
//                .overlay(Text("Beginning Card").font(.headline).foregroundStyle(.white.opacity(0.7)))
//
//            RoundedRectangle(cornerRadius: 24, style: .continuous)
//                .glassEffect(.clear, in: .rect(cornerRadius: 28))
//                .frame(height: 120)
//                .overlay(Text("Event Card").font(.headline).foregroundStyle(.white.opacity(0.7)))
//
//            RoundedRectangle(cornerRadius: 24, style: .continuous)
//                .glassEffect(.clear, in: .rect(cornerRadius: 28))
//                .frame(height: 140)
//                .overlay(Text("Event Card").font(.headline).foregroundStyle(.white.opacity(0.7)))
//
//            Spacer()
//        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
    }
}
