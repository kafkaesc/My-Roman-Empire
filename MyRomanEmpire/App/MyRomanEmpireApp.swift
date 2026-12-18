//
//  MyRomanEmpireApp.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

@main
struct MyRomanEmpireApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var location = LocationProvider()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(location)
        }
        .modelContainer(for: [Topic.self, ThoughtEvent.self])
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                // Warm up location so a fix is ready by the first tap, but
                // only if the user already granted permission. Otherwise
                // the first tap asks.
                if location.isAuthorized { location.start() }
            case .background:
                location.stop()
            default:
                break
            }
        }
    }
}
