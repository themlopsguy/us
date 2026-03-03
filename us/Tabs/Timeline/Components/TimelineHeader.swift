//
//  TimelineHeader.swift
//  us
//
//  Created by Grant Rosario on 2/6/26.
//

import SwiftUI

struct TimelineHeader: View {
    let title: String
    let imageName: String
    let onAddTapped: () -> Void
    let scrollProgress: CGFloat

    @State private var showTitle = false
    @State private var showImage = false
    
    @Environment(\.themeDeviceTier) private var tier

    init(
        title: String = "The Story Of",
        imageName: String = "timeline-us-header",
        scrollProgress: CGFloat = 0,
        onAddTapped: @escaping () -> Void
    ) {
        self.title = title
        self.imageName = imageName
        self.scrollProgress = scrollProgress
        self.onAddTapped = onAddTapped
    }

    var body: some View {
        
        let p = min(1, max(0, scrollProgress))
        
        ZStack {
//            Image(imageName)
//                .resizable()
//                .scaledToFit()
//                .frame(maxWidth: 60 * (1 - 0.42))
//                .offset(y: -29)
            VStack(spacing: -2) {
                // Title: fade + move UP (from slightly lower)
                Text(title)
                    .modifier(Theme.Typography.TabHeaderTitleStyle())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .opacity((showTitle ? 1.0 : 0.0) * (1.0 - p))
                    .scaleEffect(1.0 - (0.18 * p), anchor: .center)
                    .offset(y: (showTitle ? 0.0 : 10.0) + (-18.0 * p))
                    .animation(.easeOut(duration: 0.75), value: showTitle)
                    .accessibilityAddTraits(.isHeader)
                
                // Image: fade + move DOWN (from slightly higher), delayed
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: Theme.TimelineHeader.headerImageWidth(for: tier))
                    .opacity(showImage ? 1 : 0)
                    .scaleEffect(1 - (0.32 * p), anchor: .center)
                    .offset(y: (showImage ? 0 : -10) + (Theme.TimelineHeader.headerImageOffsetY(for: tier) * p))
                    .animation(.easeOut(duration: 0.8), value: showImage)
                    .accessibilityHidden(true)
                    .overlay(alignment: .center) {
                        // ✅ This overlay is now *pinned to the exact same transformed location*
                        Image(imageName)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: Theme.TimelineHeader.headerImageWidth(for: tier) * (1 - 0.32))
                            .offset(y: Theme.TimelineHeader.headerImageOffsetY(for: tier))
                            .glassEffect(.regular, in: Capsule().offset(x: Theme.TimelineHeader.headerImageGlassOffset(for: tier).x, y: Theme.TimelineHeader.headerImageGlassOffset(for: tier).y).size(width:Theme.TimelineHeader.headerImageGlassSize(for: tier).width, height:Theme.TimelineHeader.headerImageGlassSize(for: tier).height))
                            .opacity((p >= 1 && showImage) ? 1 : 0)
                            .animation(.easeInOut(duration: 0.25), value: p)  // show only after collapse + image shown
                            // put your glassEffect / stroke / etc here if this is the “glass” layer
                            //.glassEffect(.regular, in: Capsule())
                    }
            }
            .frame(maxWidth: .infinity)
            
            // Trailing plus button pinned to the right edge
            HStack(alignment: .top) {
                //Spacer()

                Button(action: onAddTapped) {
                    Image(systemName: "plus")
                        .modifier(Theme.Typography.HeadlineStyle())
                        .frame(width: Theme.TimelineHeader.buttonImageSize(for: tier).width, height: Theme.TimelineHeader.buttonImageSize(for: tier).height)
                        .foregroundStyle(.black)
                }
                .accessibilityLabel("Add event")
                .glassEffect(.regular, in: .circle)
                //.buttonStyle(.glass)
                //.padding(.bottom, 16) // tap target only
                //.contentShape(Circle())
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal)
        .padding(.bottom, 6)
        .onAppear {
            // Prevent re-triggering on minor view updates
            guard !showTitle && !showImage else { return }

            showTitle = true

            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 400_000_000) // 0.4s delay
                showImage = true
            }
        }
    }
}

#Preview("TimelineHeader – Scroll Progress Preview") {
    TimelineHeaderScrollPreview()
        .installThemeDeviceTier()
}

/// A preview-only wrapper that drives `scrollProgress` from a real ScrollView offset.
private struct TimelineHeaderScrollPreview: View {
    @State private var progress: CGFloat = 0

    private let headerCollapseDistance: CGFloat = 120 // tweak to match your real screen behavior

    var body: some View {
        ZStack(alignment: .top) {
            TimelineHeader(
                scrollProgress: progress,
                onAddTapped: {}
            )
            .zIndex(10)
            ScrollView(.vertical, showsIndicators: true) {
                VStack(spacing: 18) {
                    
                    // Offset reader: place this immediately under the header so
                    // as you scroll, it moves and we can measure its minY.
                    Color.clear
                        .frame(height: 0)
                        .background(
                            GeometryReader { geo in
                                Color.clear
                                    .preference(
                                        key: ScrollOffsetPreferenceKey.self,
                                        value: geo.frame(in: .named("timelineScroll")).minY
                                    )
                            }
                        )
                    
                    // Fake content to enable scrolling
                    ForEach(0..<20, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.secondary.opacity(0.15))
                            .frame(height: 220)
                            .overlay(alignment: .topLeading) {
                                Text("Content placeholder \(i + 1)")
                                    .font(.headline)
                                    .padding()
                            }
                            .padding(.horizontal)
                    }
                    
                    Spacer(minLength: 40)
                }
            }
            .coordinateSpace(name: "timelineScroll")
            .onPreferenceChange(ScrollOffsetPreferenceKey.self) { minY in
                // When you scroll DOWN, minY becomes negative. We turn that into 0...1 progress.
                let raw = (-minY) / headerCollapseDistance
                progress = min(1, max(0, raw))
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
            
        }
    }
}

private struct ScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

