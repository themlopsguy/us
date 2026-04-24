//
//  Theme+DeviceTier.swift
//  us
//
//  Created by Grant Rosario on 2/13/26.
//

import SwiftUI

// MARK: - Theme Device Tier

extension Theme {
    enum DeviceTier: Equatable {
        case smallPhone   // “mini”
        case regularPhone
        case largePhone   // “plus/max”
    }

    /// Use the *shortest* side in points to bucket phone sizes.
    /// Tune thresholds once and reuse everywhere.
    static func tier(for screenBounds: CGRect) -> DeviceTier {
        let minSide = min(screenBounds.width, screenBounds.height)
        switch minSide {
        case ..<380: return .smallPhone
        case ..<430: return .regularPhone
        default:      return .largePhone
        }
    }
    
    enum Layout {
        static func cardCornerRadius(for tier: DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 20
            case .regularPhone: return 23
            case .largePhone:   return 25
            }
        }
        
        static let searchBarCornerRadius: CGFloat = 14
        static let buttonCornerRadius: CGFloat = 18
        static let buttonHeight: CGFloat = 60
        static let horizontalPadding: CGFloat = 16
        static let shadowRadius: CGFloat = 10
        
        static func alertSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 280,  height: 140)
            case .regularPhone: return .init(width: 310, height: 160)
            case .largePhone:   return .init(width: 320, height: 180)
            }
        }
        
        static func verticalButtonPadding(for tier: DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 10
            case .regularPhone: return 12
            case .largePhone:   return 14
            }
        }
        
    }

    enum Metrics {
        static func mapCenterPinSize(for tier: DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 32
            case .regularPhone: return 38
            case .largePhone:   return 44
            }
        }

        static func iconButtonSize(for tier: DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 46
            case .regularPhone: return 52
            case .largePhone:   return 56
            }
        }
        
        static func navGlassButtonSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 42
            case .largePhone:   return 46
            }
        }

        static func navGlassIconFontSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 17
            case .regularPhone: return 19
            case .largePhone:   return 21
            }
        }
        
        static func searchBarVerticalPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:
                return 8
            case .regularPhone:
                return 10
            case .largePhone:
                return 12
            }
        }
    }
    
    enum Event {
        
        static func viewEventThumbnailSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 95,  height: 95)
            case .regularPhone: return .init(width: 110, height: 110)
            case .largePhone:   return .init(width: 120, height: 120)
            }
        }
        
        static func createEventIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 52
            case .regularPhone: return 54
            case .largePhone:   return 56
            }
        }
        
        static func createEventDrawerIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 20
            case .regularPhone: return 24
            case .largePhone:   return 28
            }
        }
        
        static func createEventTypeTileSpacing(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 6
            case .regularPhone: return 9
            case .largePhone:   return 12
            }
        }
        
        static func createEventTypeTileSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 74
            case .regularPhone: return 80
            case .largePhone:   return 86
            }
        }
        
        static func createEventTypeTileFrame(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 32
            case .regularPhone: return 34
            case .largePhone:   return 36
            }
        }
        
    }
    
    enum TimelineHeader {
        
        static func headerImageWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 45
            case .largePhone:   return 50
            }
        }
        
        static func headerImageOffsetY(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return -36
            case .regularPhone: return -40
            case .largePhone:   return -44
            }
        }
        
        static func headerImageGlassSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 52,  height: 37)
            case .regularPhone: return .init(width: 55, height: 39)
            case .largePhone:   return .init(width: 60, height: 40)
            }
        }
        
        static func headerImageGlassOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: -13,  y: -46)
            case .regularPhone: return .init(x: -13,  y: -50)
            case .largePhone:   return .init(x: -13,  y: -53)
            }
        }
        
        static func buttonImageSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 40,  height: 40)
            case .regularPhone: return .init(width: 43, height: 43)
            case .largePhone:   return .init(width: 46, height: 46)
            }
        }
        
    }
    
    enum TimelineBeginningCard {
        
        static func imageWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 130
            case .regularPhone: return 140
            case .largePhone:   return 150
            }
        }
        
        static func cardHeight(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 115
            case .regularPhone: return 125
            case .largePhone:   return 130
            }
        }
        
        static func rightContentTrailingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 8
            case .regularPhone: return 12
            case .largePhone:   return 16
            }
        }

    }
    
    enum TimelineMomentCard {
        
        // Floating cover image
        static func floatingCoverSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 73,  height: 98)
            case .regularPhone: return .init(width: 88, height: 118)
            case .largePhone:   return .init(width: 100, height: 130)
            }
        }
        
        static func floatingCoverXOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 115
            case .regularPhone: return 130
            case .largePhone:   return 140
            }
        }
        
        static func floatingCoverYOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 20
            case .regularPhone: return 20
            case .largePhone:   return 20
            }
        }
        
        static func cardMaxHeight(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 80
            case .regularPhone: return 90
            case .largePhone:   return 100
            }
        }
        
        static func customIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 45
            case .largePhone:   return 50
            }
        }
        
        static func customIconTopLeftOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: -54,  y: -54)
            case .regularPhone: return .init(x: -54,  y: -60)
            case .largePhone:   return .init(x: -54,  y: -65)
            }
        }
        
        static func customIconTopRightOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: 70,  y: -37)
            case .regularPhone: return .init(x: 80,  y: -41)
            case .largePhone:   return .init(x: 90,  y: -45)
            }
        }
        
        static func customIconTopCenterOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: 0,  y: -50)
            case .regularPhone: return .init(x: 0,  y: -50)
            case .largePhone:   return .init(x: 44,  y: -50)
            }
        }
        
        static func customIconTopLeftRotation(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 8
            case .regularPhone: return 8
            case .largePhone:   return 8
            }
        }
        
        static func eventTypeIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 16
            case .regularPhone: return 20
            case .largePhone:   return 24
            }
        }
        
        static func dateChipCenterHeight(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 12
            case .regularPhone: return 15
            case .largePhone:   return 18
            }
        }
        
        static func dateChipFrameWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 45
            case .regularPhone: return 51
            case .largePhone:   return 54
            }
        }
        
        static func dateChipMonthBGSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 40,  height: 15)
            case .regularPhone: return .init(width: 46, height: 17)
            case .largePhone:   return .init(width: 48, height: 19)
            }
        }
        
        
    }
    
    enum TimelineMilestoneCard {
        
        // Floating cover image
        static func floatingCoverSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 116,  height: 81)
            case .regularPhone: return .init(width: 128, height: 93)
            case .largePhone:   return .init(width: 140, height: 105)
            }
        }
        
        static func floatingCoverXOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 115
            case .regularPhone: return 130
            case .largePhone:   return 140
            }
        }
        
        static func floatingCoverYOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 0
            case .regularPhone: return 0
            case .largePhone:   return 0
            }
        }
        
        static func cardSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 200,  height: 80)
            case .regularPhone: return .init(width: 210, height: 90)
            case .largePhone:   return .init(width: 220, height: 100)
            }
        }
        
        static func customIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 42
            case .largePhone:   return 44
            }
        }
        
        static func customIconTopLeftOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: -85,  y: -25)
            case .regularPhone: return .init(x: -95,  y: -35)
            case .largePhone:   return .init(x: -105,  y: -45)
            }
        }
        
        static func customIconTopRightOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: 85,  y: -35)
            case .regularPhone: return .init(x: 95,   y: -35)
            case .largePhone:   return .init(x: 105,  y: -45)
            }
        }
        
        static func eventTypeIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 16
            case .regularPhone: return 20
            case .largePhone:   return 24
            }
        }
        
        static func flagSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 80,  height: 80)
            case .regularPhone: return .init(width: 90, height: 90)
            case .largePhone:   return .init(width: 100, height: 100)
            }
        }
        
        static func flagRightOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: 150, y: -40)
            case .regularPhone: return .init(x: 160, y: -50)
            case .largePhone:   return .init(x: 170, y: -50)
            }
        }
        
        static func flagLeftOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: -150, y: -40)
            case .regularPhone: return .init(x: -160, y: -50)
            case .largePhone:   return .init(x: -170, y: -50)
            }
        }
        
        static func leftCardContentLeadingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 66
            case .regularPhone: return 56
            case .largePhone:   return 56
            }
        }
        
        static func leftCardContentTrailingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 36
            case .regularPhone: return 36
            case .largePhone:   return 36
            }
        }
        
        static func rightCardContentLeadingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 36
            case .regularPhone: return 41
            case .largePhone:   return 46
            }
        }
        
        static func rightCardContentTrailingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 61
            case .regularPhone: return 50
            case .largePhone:   return 56
            }
        }
        
        static func cardContentSpacing(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 8
            case .regularPhone: return 9
            case .largePhone:   return 10
            }
        }
        
        static func datePillCenterWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 16
            case .regularPhone: return 19
            case .largePhone:   return 22
            }
        }
        
        static func datePillFrameWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 100
            case .regularPhone: return 110
            case .largePhone:   return 120
            }
        }
        
        static func datePillMonthWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 43
            case .largePhone:   return 45
            }
        }
    }
    
    enum TimelineAnniversaryCard {
        
        static func cardSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 260, height: 120)
            case .regularPhone: return .init(width: 280, height: 140)
            case .largePhone:   return .init(width: 290, height: 150)
            }
        }
        
        static func floatingCoverSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 116,  height: 81)
            case .regularPhone: return .init(width: 128, height: 93)
            case .largePhone:   return .init(width: 140, height: 105)
            }
        }
        
        static func floatingCoverXOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 90
            case .regularPhone: return 90
            case .largePhone:   return 90
            }
        }
        
        static func floatingCoverYOffset(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 30
            case .regularPhone: return 30
            case .largePhone:   return 30
            }
        }
        
        static func customIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 40
            case .regularPhone: return 45
            case .largePhone:   return 50
            }
        }
        
        static func customIconOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: 0,  y: -70)
            case .regularPhone: return .init(x: 0,  y: -80)
            case .largePhone:   return .init(x: 0,  y: -85)
            }
        }
        
        static func eventTypeIconSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 20
            case .regularPhone: return 25
            case .largePhone:   return 30
            }
        }
        
        static func cardDateTopPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 8
            case .regularPhone: return 6
            case .largePhone:   return 4
            }
        }
        
        static func cardBottomPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 12
            case .regularPhone: return 14
            case .largePhone:   return 16
            }
        }
        
    }
    
    enum TimelineScrollTheme {
        
        static func cardSpacing(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 95
            case .regularPhone: return 110
            case .largePhone:   return 125
            }
        }
        
        static func scrollTopPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 50
            case .regularPhone: return 57
            case .largePhone:   return 65
            }
        }
        
        static func timelineBaseThickness(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 9
            case .regularPhone: return 11
            case .largePhone:   return 13
            }
        }
        
        static func timelineEdgeThickness(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 11
            case .regularPhone: return 13
            case .largePhone:   return 15
            }
        }
    }
}

extension Theme.Typography {

    static func largeTitle(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(38, tier: tier), weight: .bold)
    }

    static func title(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(26, tier: tier), weight: .bold)
    }
    
    static func smallTitle(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(18, tier: tier), weight: .bold)
    }
    
    static func tinyTitle(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(12, tier: tier), weight: .bold)
    }
    
    static func eventTitle(for tier: Theme.DeviceTier) -> Font {
        .custom("PlayfairDisplay-Bold", size: size(18, tier: tier))
    }
    
    static func smallArimaTitle(for tier: Theme.DeviceTier) -> Font {
        .custom("Arima-Bold", size: size(18, tier: tier))
    }
    
    static func tinyArimaTitle(for tier: Theme.DeviceTier) -> Font {
        .custom("Arima-Bold", size: size(12, tier: tier))
    }
    
    static func giantHeadline(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(32, tier: tier), weight: .semibold)
    }
    
    static func largeHeadline(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(22, tier: tier), weight: .semibold)
    }

    static func headline(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(18, tier: tier), weight: .semibold)
    }
    
    static func smallHeadline(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(13, tier: tier), weight: .semibold)
    }
    
    static func smallPlaywriteHeadline(for tier: Theme.DeviceTier) -> Font {
        .custom("PlaywriteAT-Regular", size: size(14, tier: tier))
    }
    
    static func tinyHeadline(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(12, tier: tier), weight: .semibold)
    }
    
    static func cardSubtext(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(10, tier: tier), weight: .semibold)
    }
    
    static func tinyArimaHeadline(for tier: Theme.DeviceTier) -> Font {
        .custom("Arima-SemiBold", size: size(10, tier: tier))
    }
    
    static func eventBody(for tier: Theme.DeviceTier) -> Font {
        .custom("PlayfairDisplay-SemiBold", size: size(14, tier: tier))
    }

    static func caption(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(15, tier: tier), weight: .medium)
    }

    static func smallCaption(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(13, tier: tier), weight: .medium)
    }
    
    static func tinyCaption(for tier: Theme.DeviceTier) -> Font {
        .system(size: size(10, tier: tier), weight: .medium)
    }

    // Tab header custom font
    static func tabHeaderTitle(for tier: Theme.DeviceTier) -> Font {
        .custom("Arima-Bold", size: size(26, tier: tier))
    }

    /// Central place to scale any base font size by tier.
    private static func size(_ base: CGFloat, tier: Theme.DeviceTier) -> CGFloat {
        switch tier {
        case .smallPhone:   return base - 2
        case .regularPhone: return base
        case .largePhone:   return base + 2
        }
    }
}

extension Theme.Typography {

    struct HeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.headline(for: tier))
        }
    }
    
    struct GiantHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.giantHeadline(for: tier))
        }
    }
    
    struct LargeHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.largeHeadline(for: tier))
        }
    }
    
    struct SmallHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.smallHeadline(for: tier))
        }
    }
    
    struct SmallPlaywriteHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.smallPlaywriteHeadline(for: tier))
        }
    }
    
    struct TinyHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tinyHeadline(for: tier))
        }
    }
    
    struct CardSubtextStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.cardSubtext(for: tier))
        }
    }
    
    struct TinyArimaHeadlineStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tinyArimaHeadline(for: tier))
        }
    }

    struct TitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.title(for: tier))
        }
    }

    struct LargeTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.largeTitle(for: tier))
        }
    }
    
    struct SmallTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.smallTitle(for: tier))
        }
    }
    
    struct SmallArimaTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.smallArimaTitle(for: tier))
        }
    }
    
    struct TinyTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tinyTitle(for: tier))
        }
    }
    
    struct EventTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.eventTitle(for: tier))
        }
    }
    
    struct EventBodyStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.eventBody(for: tier))
        }
    }
    
    struct TinyArimaTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tinyArimaTitle(for: tier))
        }
    }

    struct CaptionStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.caption(for: tier))
        }
    }

    struct SmallCaptionStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.smallCaption(for: tier))
        }
    }
    
    struct TinyCaptionStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tinyCaption(for: tier))
        }
    }

    struct TabHeaderTitleStyle: ViewModifier {
        @Environment(\.themeDeviceTier) private var tier
        func body(content: Content) -> some View {
            content.font(Theme.Typography.tabHeaderTitle(for: tier))
        }
    }
}



// MARK: - Environment Key

private struct ThemeDeviceTierKey: EnvironmentKey {
    static let defaultValue: Theme.DeviceTier = .regularPhone
}

extension EnvironmentValues {
    var themeDeviceTier: Theme.DeviceTier {
        get { self[ThemeDeviceTierKey.self] }
        set { self[ThemeDeviceTierKey.self] = newValue }
    }
}

// MARK: - Reader (iOS 26 friendly: view.window.windowScene.screen)

private struct ThemeDeviceTierReader: UIViewRepresentable {
    let onTier: (Theme.DeviceTier) -> Void

    func makeUIView(context: Context) -> UIView {
        let v = UIView(frame: .zero)
        DispatchQueue.main.async { report(from: v) }
        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async { report(from: uiView) }
    }

    private func report(from view: UIView) {
        guard let bounds = view.window?.windowScene?.screen.bounds else { return }
        onTier(Theme.tier(for: bounds))
    }
}

// MARK: - View Modifier to inject tier app-wide

private struct ThemeDeviceTierModifier: ViewModifier {
    @State private var tier: Theme.DeviceTier = .regularPhone

    func body(content: Content) -> some View {
        content
            .environment(\.themeDeviceTier, tier)
            .background(
                ThemeDeviceTierReader { newTier in
                    if tier != newTier { tier = newTier }
                }
                .frame(width: 0, height: 0)
            )
    }
}

extension View {
    /// Call once near the top of the app so all views can use `@Environment(\.themeDeviceTier)`.
    func installThemeDeviceTier() -> some View {
        modifier(ThemeDeviceTierModifier())
    }
}

