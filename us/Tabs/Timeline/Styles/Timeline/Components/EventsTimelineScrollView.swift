//
//  EventsTimelineScrollView.swift
//  us
//
//  Created by Grant Rosario on 2/16/26.
//

import SwiftUI

private enum TimelineItem: Identifiable {
    case year(Int)
    case event(Event)
    case beginning

    var id: AnyHashable {
        switch self {
        case .year(let y): return "year-\(y)"
        case .event(let e): return e.id
        case .beginning: return "beginning"
        }
    }
}

struct EventsTimelineScrollView: View {
    
    @Binding var path: NavigationPath

    @EnvironmentObject private var coupleStore: CoupleStore
    @EnvironmentObject private var eventStore: EventStore
    @EnvironmentObject private var photoStore: PhotoStore
    @Environment(\.themeDeviceTier) private var tier

    private var beginningDate: Date {
        coupleStore.couple?.relationshipStartDate ?? Date()
    }

    private var sortedEvents: [Event] {
        eventStore.events.sorted { $0.eventDate > $1.eventDate }
    }
    
    private var timelineItems: [TimelineItem] {
        let cal = Calendar.current
        let currentYear = cal.component(.year, from: Date())

        var items: [TimelineItem] = []
        var lastYear: Int? = nil

        for e in sortedEvents {
            let y = cal.component(.year, from: e.eventDate)

            // Insert year badge when we hit a new year
            if lastYear != y {
                lastYear = y

                // ✅ Your condition: only show if older than the current year
                if y < currentYear {
                    items.append(.year(y))
                }
            }

            items.append(.event(e))
        }

        items.append(.beginning)
        return items
    }
    
    // MARK: - Thread animation cache (for smooth in/out)
    @State private var threadPoints: [AnyHashable: CGPoint] = [:]
    @State private var threadOrder: [AnyHashable] = []
    @State private var revealedIDs: Set<AnyHashable> = []

    // Per-id fade state
    @State private var fadeFrom: [AnyHashable: CGFloat] = [:]
    @State private var fadeTo:   [AnyHashable: CGFloat] = [:]
    @State private var fadeStart: [AnyHashable: TimeInterval] = [:]
    @State private var fadeDuration: TimeInterval = 0.32

    // MARK: - Header collapse (scroll-driven)
    @State private var baselineContentOffsetY: CGFloat? = nil
    @State private var isBaselineLocked: Bool = false
    private let headerCollapseDistance: CGFloat = 120
    @State private var headerCollapseProgress: CGFloat = 0

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: Theme.TimelineScrollTheme.cardSpacing(for: tier)) {
                    ForEach(timelineItems) { item in
                        switch item {
                        case .year(let year):
                            YearBadgeView(year: year)
                                .debugTimelineRowAnchor(id: item.id)

                        case .event(let event):
                            EventTimelineRow(event: event)
                                .debugTimelineRowAnchor(id: item.id)

                        case .beginning:
                            TimelineBeginningCardView(
                                thumbnailRef: coupleStore.beginningThumbnailRef,
                                thumbnailURL: coupleStore.beginningThumbnailURL,
                                date: beginningDate
                            )
                            .debugTimelineRowAnchor(id: item.id)
                            .padding(.bottom)
                        }
                    }
                }
                .backgroundPreferenceValue(TimelineRowAnchorKey.self) { anchors in
                    GeometryReader { proxy in
                        // Resolve currently-laid-out rows to points (center of row)
                        let currentPoints: [AnyHashable: CGPoint] = Dictionary(
                            uniqueKeysWithValues: anchors.map { (id, anchor) in
                                let rect = proxy[anchor]
                                return (id, CGPoint(x: rect.midX, y: rect.midY))
                            }
                        )
                        
                        // ✅ Update cache whenever the resolved set changes
                        let visibleSignature = anchors.keys
                            .map { String(describing: $0) }
                            .sorted()
                            .joined(separator: "|")
                        
                        Color.clear
                            .onAppear { updateThreadCache(with: currentPoints) }
                            .onChange(of: visibleSignature) { _, _ in
                                updateThreadCache(with: currentPoints)
                            }
                        
                        // ✅ Draw using cached points + animated alpha
                        TimelineAnimatedThreadView(
                            orderedIDs: threadOrder,
                            points: threadPoints,
                            alphaAtTime: { id, now in
                                currentAlpha(for: id, now: now)
                            },
                            wiggleAmplitude: 28
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, Theme.TimelineScrollTheme.scrollTopPadding(for: tier))
            }
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.y
            } action: { _, newY in
                
                // 1) Establish baseline once (first value)
                if baselineContentOffsetY == nil {
                    baselineContentOffsetY = newY
                }
                
                guard let baseline = baselineContentOffsetY else { return }
                
                // 2) BEFORE lock: allow baseline to drift slightly more negative (initial layout settle),
                //    but DO NOT let rubber band keep pushing it downward forever.
                //
                //    We'll lock the baseline the moment the user scrolls UP from it at all.
                let deltaFromBaseline = newY - baseline
                
                if !isBaselineLocked {
                    if deltaFromBaseline > 0.5 {
                        // user has started scrolling up → baseline is good, lock it
                        isBaselineLocked = true
                    } else if newY < baseline {
                        // still settling *up front* (or very tiny bounce) → allow becoming slightly more negative
                        // If you want to be extra strict, cap this adjustment to a few points:
                        baselineContentOffsetY = newY
                    }
                }
                
                let lockedBaseline = baselineContentOffsetY ?? newY
                
                // 3) Compute progress ONLY from upward movement beyond the locked baseline.
                let deltaUp = max(0, newY - lockedBaseline)
                
                // Optional deadband to prevent tiny oscillations near the top from flickering:
                let deadband: CGFloat = 0.75
                let effectiveDeltaUp = max(0, deltaUp - deadband)
                
                let p = min(1, effectiveDeltaUp / headerCollapseDistance)
                headerCollapseProgress = p
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                // This creates the correct top spacing *without hardcoding*.
                // It's the same header view, but invisible and non-interactive.
                TimelineHeader(
                    scrollProgress: 0,
                    onAddTapped: {}
                )
                .opacity(0)
                .allowsHitTesting(false)
                .hidden()
            }
            .mask(alignment: .top) {
                // ✅ only masks the scroll view’s content
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.00), // fully transparent at the very top
                        .init(color: .black, location: 0.10), // fade-in region
                        .init(color: .black, location: 1.00)  // fully visible below
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }
            
            TimelineHeader(
                scrollProgress: headerCollapseProgress,
                onAddTapped: {
                    path.append(TimelineRoute.createEvent)
                }
            )
            .zIndex(10)
        }
    }
    
    private func updateThreadCache(with current: [AnyHashable: CGPoint]) {
        let now = Date().timeIntervalSinceReferenceDate

        // Update last-known points for ids that are currently laid out
        for (id, pt) in current {
            threadPoints[id] = pt

            // If we haven't revealed this id yet, reveal it once
            if !revealedIDs.contains(id) {
                revealedIDs.insert(id)

                // Initialize fade state: 0 -> 1 starting now
                fadeFrom[id] = 0
                fadeTo[id] = 1
                fadeStart[id] = now
            } else {
                // Already revealed:
                // Ensure it stays fully visible (in case any stale fade state exists)
                fadeFrom[id] = 1
                fadeTo[id] = 1
                fadeStart[id] = now
            }
        }

        // IMPORTANT: Do NOT fade out or remove anything when it disappears.
        // That is the whole point of "reveal once and keep forever".

        // Maintain stable vertical ordering from cached points
        threadOrder = threadPoints
            .sorted { $0.value.y < $1.value.y }
            .map { $0.key }
    }

    // Computes current alpha for an id based on fade state + current time
    private func currentAlpha(for id: AnyHashable, now: TimeInterval) -> CGFloat {
        let from = fadeFrom[id] ?? 1
        let to = fadeTo[id] ?? 1
        let start = fadeStart[id] ?? now

        let t = CGFloat(min(1, max(0, (now - start) / fadeDuration)))
        // Smoothstep easing (nice fade curve)
        let eased = t * t * (3 - 2 * t)
        return from + (to - from) * eased
    }
}

// MARK: - Debug: Row anchors
private struct TimelineRowAnchorKey: PreferenceKey {
    static var defaultValue: [AnyHashable: Anchor<CGRect>] = [:]

    static func reduce(
        value: inout [AnyHashable: Anchor<CGRect>],
        nextValue: () -> [AnyHashable: Anchor<CGRect>]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

private extension View {
    func debugTimelineRowAnchor(id: AnyHashable) -> some View {
        anchorPreference(key: TimelineRowAnchorKey.self, value: .bounds) { anchor in
            [id: anchor]
        }
    }
}

// MARK: - Debug: Smooth thread through midpoints (stable per-ID wiggle)
private struct TimelineAnimatedThreadView: View {
    let orderedIDs: [AnyHashable]
    let points: [AnyHashable: CGPoint]
    let alphaAtTime: (AnyHashable, TimeInterval) -> CGFloat
    let wiggleAmplitude: CGFloat
    
    @Environment(\.themeDeviceTier) private var tier
    
    var timelineEdgeThickness: CGFloat { Theme.TimelineScrollTheme.timelineEdgeThickness(for: tier) }
    
    var timelineBaseThickness: CGFloat { Theme.TimelineScrollTheme.timelineBaseThickness(for: tier) }
    
    var strokeStyleA: StrokeStyle {
        StrokeStyle(
            lineWidth: timelineEdgeThickness,
            lineCap: .round,
            lineJoin: .round,
            miterLimit: 10,
        )
    }
    
    var strokeStyleB: StrokeStyle {
        StrokeStyle(
            lineWidth: timelineBaseThickness,
            lineCap: .round,
            lineJoin: .round,
            miterLimit: 10,
        )
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate

            Canvas { context, size in
                // Build ordered points that exist
                let pts: [(AnyHashable, CGPoint)] = orderedIDs.compactMap { id in
                    guard let p = points[id] else { return nil }
                    let w = stableWiggle(for: id, amplitude: wiggleAmplitude)
                    return (id, CGPoint(x: p.x + w, y: p.y))
                }

                guard pts.count >= 2 else { return }

                // Pairwise curves (stable)
                for i in 0..<(pts.count - 1) {
                    let (id0, p0) = pts[i]
                    let (id1, p1) = pts[i + 1]

                    let a0 = alphaAtTime(id0, now)
                    let a1 = alphaAtTime(id1, now)
                    let segA = min(a0, a1)
                    if segA <= 0.001 { continue }

                    let dy = p1.y - p0.y
                    let handle = dy * 0.35
                    let c1 = CGPoint(x: p0.x, y: p0.y + handle)
                    let c2 = CGPoint(x: p1.x, y: p1.y - handle)

                    var seg = Path()
                    seg.move(to: p0)
                    seg.addCurve(to: p1, control1: c1, control2: c2)

                    context.stroke(seg, with: .color(Theme.Colors.dark.opacity(1 * segA)), style: strokeStyleA)
                    
                    context.stroke(
                        seg,
                        with: .color(Theme.Colors.primary.opacity(1 * segA)),
                        style: strokeStyleB)
                }

                // Dots
//                for (id, p) in pts {
//                    let a = alphaAtTime(id, now)
//                    if a <= 0.001 { continue }
//
//                    let r: CGFloat = 6
//                    let rect = CGRect(x: p.x - r, y: p.y - r, width: 2*r, height: 2*r)
//                    context.fill(Path(ellipseIn: rect), with: .color(.red.opacity(0.9 * a)))
//                }
            }
            .allowsHitTesting(false)
        }
    }

    private func stableWiggle(for id: AnyHashable, amplitude: CGFloat) -> CGFloat {
        var h = UInt64(bitPattern: Int64(id.hashValue))
        h &+= 0x9E3779B97F4A7C15
        h = (h ^ (h >> 30)) &* 0xBF58476D1CE4E5B9
        h = (h ^ (h >> 27)) &* 0x94D049BB133111EB
        h = h ^ (h >> 31)

        let sign: CGFloat = ((h & 1) == 0) ? -1 : 1
        return sign * amplitude
    }
}

// MARK: - Event Row
private struct EventTimelineRow: View {

    let event: Event
    @EnvironmentObject private var photoStore: PhotoStore

    @State private var navigationTrigger = 0

    var body: some View {
        NavigationLink(value: TimelineRoute.event(id: event.id)) {
            Group {
                switch event.type {
                case .moment:
                    TimelineMomentCardView(event: event, photoStore: photoStore)

                case .anniversary:
                    TimelineAnniversaryCardView(event: event, photoStore: photoStore)

                case .milestone:
                    TimelineMilestoneCardView(event: event, photoStore: photoStore)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressBounceStyle())
        // Keep your haptic trigger when the link is tapped
        .simultaneousGesture(TapGesture().onEnded {
            navigationTrigger += 1
        })
        .sensoryFeedback(.impact(weight: .light), trigger: navigationTrigger)
    }


    private var iconText: String {
        if event.icon.kind == .emoji, let e = event.icon.emoji, !e.isEmpty { return e }
        switch event.type {
        case .moment: return "✨"
        case .anniversary: return "❤️"
        case .milestone: return "🏁"
        }
    }
}

#Preview("EventsTimelineScrollView") {
    struct PreviewWrapper: View {
        @State private var path = NavigationPath()

        var body: some View {
            let coupleStore = CoupleStore.previewWithCouple()
            let session = SessionStore.preview(userID: "preview-user")
            let eventStore = EventStore.previewWithEvents(sessionStore: session, coupleStore: coupleStore)
            let photoStore = PhotoStore(sessionStore: session, coupleStore: coupleStore)

            Backgrounds.PrimaryBackgroundContainer {
                EventsTimelineScrollView(path: $path)
                    .environmentObject(coupleStore)
                    .environmentObject(eventStore)
                    .environmentObject(photoStore)
            }
            .installThemeDeviceTier()
        }
    }

    return PreviewWrapper()
}

