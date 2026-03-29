//
//  GoalTheme.swift
//  us
//
//  Created by Grant Rosario on 3/15/26.
//

import SwiftUI

extension Theme {
    
    enum Goals {
        
        static func goalCardSize(for tier: Theme.DeviceTier) -> CGSize {
            switch tier {
            case .smallPhone:   return .init(width: 190,  height: 240)
            case .regularPhone: return .init(width: 230, height: 280)
            case .largePhone:   return .init(width: 260, height: 310)
            }
        }
        
        static func goalCreateCradButtonSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 48
            case .regularPhone: return 58
            case .largePhone:   return 68
            }
        }
        
        static func goalsHeaderWidth(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 160
            case .regularPhone: return 180
            case .largePhone:   return 200
            }
        }
        
        static func goalsRowHeight(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 250
            case .regularPhone: return 270
            case .largePhone:   return 280
            }
        }
        
        static func goalsRowOverlap(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 80
            case .regularPhone: return 100
            case .largePhone:   return 130
            }
        }
        
        static func goalsRowLeadingPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 60
            case .regularPhone: return 90
            case .largePhone:   return 90
            }
        }
        
        static func goalCardItemPadding(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 5
            case .regularPhone: return 8
            case .largePhone:   return 10
            }
        }
        
        static func goalCardStrokeThickness(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 5
            case .regularPhone: return 7
            case .largePhone:   return 9
            }
        }

        static func goalCardItemLimit(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 4
            case .regularPhone: return 5
            case .largePhone:   return 5
            }
        }
        
        static func goalTabSpacing(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 25
            case .regularPhone: return 50
            case .largePhone:   return 75
            }
        }
        
        static func goalSheetEmojiSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 42
            case .regularPhone: return 47
            case .largePhone:   return 52
            }
        }
        
        static func goalSheetEmojiFrame(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 62
            case .regularPhone: return 67
            case .largePhone:   return 72
            }
        }
        
        static func goalColorPickerSize(for tier: Theme.DeviceTier) -> CGFloat {
            switch tier {
            case .smallPhone:   return 42
            case .regularPhone: return 48
            case .largePhone:   return 54
            }
        }
        
        static func headerImageGlassOffset(for tier: Theme.DeviceTier) -> CGPoint {
            switch tier {
            case .smallPhone:   return .init(x: -13,  y: -46)
            case .regularPhone: return .init(x: -13,  y: -50)
            case .largePhone:   return .init(x: -13,  y: -53)
            }
        }
        
    }
}


