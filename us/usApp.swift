//
//  usApp.swift
//  us
//
//  Created by Grant Rosario on 2/4/26.
//

import SwiftUI
import CoreData

@main
struct usApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
