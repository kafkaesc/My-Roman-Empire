//
//  MyRomanEmpireApp.swift
//  MyRomanEmpire
//
//  Created by Jared Hettinger on 12/14/26.
//

import SwiftData
import SwiftUI

@main
struct MyRomanEmpireApp: App {
    @State private var location = LocationProvider()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(location)
        }
        .modelContainer(for: [Topic.self, ThoughtEvent.self])
    }
}
