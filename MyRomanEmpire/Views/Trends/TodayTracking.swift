//
//  TodayTracking.swift
//  MyRomanEmpire
//

import Combine
import SwiftUI
import UIKit

/// See `trackToday(_:)`.
struct TodayTracking: ViewModifier {
    @Binding var today: LocalDay

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            // Posted at midnight, and when the clock changes, such as for
            // daylight saving.
            .onReceive(
                NotificationCenter.default.publisher(
                    for: UIApplication.significantTimeChangeNotification)
            ) { _ in
                refresh()
            }
            // On the main thread, which this one isn't promised to be posted
            // on.
            .onReceive(
                NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)
                    .receive(on: DispatchQueue.main)
            ) { _ in
                refresh()
            }
            // Catches any change made while the app was in the background.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refresh() }
            }
    }

    private func refresh() {
        today = LocalDay(.now, in: .current)
    }
}

extension View {
    /// Keeps `today` set to the day on the phone's clock, in its current time
    /// zone: past midnight, after a change of time zone, and on coming back
    /// to the app.
    func trackToday(_ today: Binding<LocalDay>) -> some View {
        modifier(TodayTracking(today: today))
    }
}
