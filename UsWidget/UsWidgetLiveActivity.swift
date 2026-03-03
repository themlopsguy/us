//
//  UsWidgetLiveActivity.swift
//  UsWidget
//
//  Created by Grant Rosario on 2/6/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct UsWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct UsWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: UsWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension UsWidgetAttributes {
    fileprivate static var preview: UsWidgetAttributes {
        UsWidgetAttributes(name: "World")
    }
}

extension UsWidgetAttributes.ContentState {
    fileprivate static var smiley: UsWidgetAttributes.ContentState {
        UsWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: UsWidgetAttributes.ContentState {
         UsWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: UsWidgetAttributes.preview) {
   UsWidgetLiveActivity()
} contentStates: {
    UsWidgetAttributes.ContentState.smiley
    UsWidgetAttributes.ContentState.starEyes
}
