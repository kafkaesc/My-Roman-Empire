//
//  TrendsPage.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

/// The Trends page: cards on when and how often topics come to mind, for
/// every topic or the one picked in the filter above them. Until a card is
/// built, it says "Coming soon".
struct TrendsPage: View {
    @Query(sort: \Topic.sortOrder) private var topics: [Topic]
    /// The topic picked in the filter, or `nil` for all of them. Kept by ID,
    /// so once the topic is deleted it isn't found, and the filter is back on
    /// All. Not saved, so the page opens on All each launch.
    @State private var selectedTopicID: PersistentIdentifier?
    /// Today on the phone's clock, for the cards. See `trackToday(_:)`.
    @State private var today = LocalDay(.now, in: .current)

    /// The topics and their thoughts, for the cards.
    private var lineup: TopicLineup {
        TopicLineup(topics: topics, picked: selectedTopic)
    }

    private var selectedTopic: Topic? {
        topics.first { $0.persistentModelID == selectedTopicID }
    }

    private var selection: Binding<Topic?> {
        Binding(
            get: { selectedTopic },
            set: { selectedTopicID = $0?.persistentModelID }
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PageTitle("Trends")
                if !topics.isEmpty {
                    TopicFilter(topics: topics, selection: selection)
                    cards
                }
            }
            // In the pager, the scroll view is only as wide as what it holds.
            // Full width, so the empty message over it isn't squeezed to the
            // title's width.
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .overlay {
            if topics.isEmpty { emptyMessage }
        }
        .trackToday($today)
    }

    private var cards: some View {
        VStack(spacing: 16) {
            TrendsCard("How often") { comingSoon }
            TrendsCard("When") { comingSoon }
            TrendsCard("Streak") { comingSoon }
            TrendsCard("Share") { comingSoon }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var comingSoon: some View {
        Text("Coming soon")
            .textFont(.subheadline)
            .foregroundStyle(.secondary)
    }

    private var emptyMessage: some View {
        // The text is styled here, as `ContentUnavailableView` styles it,
        // since its own fonts ignore the Lexend setting.
        ContentUnavailableView {
            Label {
                Text("No trends yet")
                    .textFont(.title2, weight: .bold)
            } icon: {
                Image(systemName: "chart.line.uptrend.xyaxis")
            }
        } description: {
            Text("Add a topic on the Home page to see how often it comes to mind.")
                .textFont(.subheadline)
        }
    }
}

// Debug only, like the sample data they use.
#if DEBUG
#Preview("With topics") {
    TrendsPage()
        .modelContainer(.preview(withSampleData: true))
}

#Preview("Empty") {
    TrendsPage()
        .modelContainer(.preview(withSampleData: false))
}
#endif
