//
//  UsWidgetBundle.swift
//  UsWidget
//
//  Created by Grant Rosario on 2/6/26.
//

import WidgetKit
import SwiftUI

@main
struct UsWidgetBundle: WidgetBundle {
    var body: some Widget {
        UsWidget()
        UsWidgetControl()
        UsWidgetLiveActivity()
    }
}
