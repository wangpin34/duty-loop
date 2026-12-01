//
//  duty_loopApp.swift
//  duty loop
//
//  Created by Penn on 2026/12/1.
//

import SwiftUI
import SwiftData

@main
struct duty_loopApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            DutyTeam.self,
            DutyRole.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
