//
//  ContentView.swift
//  MyRomanEmpire
//
//  Created by Jared Hettinger on 12/14/26.
//

import CoreLocation
import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(LocationProvider.self) private var location
    @Query(sort: \Topic.sortOrder) private var topics: [Topic]

    @State private var editorMode: TopicEditor.Mode?
    @State private var topicPendingDeletion: Topic?
    /// Edit mode, entered by long-pressing any tile:
    /// every tile shows delete and edit buttons.
    @State private var isEditing = false

    /// An iPhone in landscape has compact height, too short for a column of
    /// tiles. It uses a 2 × 2 grid with smaller tiles and tighter spacing.
    private var isCompact: Bool { verticalSizeClass == .compact }

    private var tileColumns: Int { isCompact ? 2 : 1 }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Text("My Roman Empire")
                        .font(.system(.largeTitle, design: .serif, weight: .bold))
                        .padding(.top, isCompact ? 8 : 24)
                        .padding(.bottom, isCompact ? 4 : 16)

                    if topics.isEmpty {
                        Spacer()
                        ContentUnavailableView(
                            "Nothing on your mind?",
                            systemImage: "building.columns",
                            description: Text("Add something you think about all the time.")
                        )
                        Spacer()
                    } else {
                        TileGridLayout(columns: tileColumns, spacing: isCompact ? 12 : 24) {
                            ForEach(topics) { topic in
                                TopicRow(
                                    topic: topic,
                                    isEditing: isEditing,
                                    onTap: {
                                        if isEditing {
                                            editorMode = .edit(topic)
                                        } else {
                                            increment(topic)
                                        }
                                    },
                                    onLongPress: { isEditing = true },
                                    onEdit: { editorMode = .edit(topic) },
                                    onDelete: { topicPendingDeletion = topic }
                                )
                            }
                        }
                        .padding(.top, isCompact ? 8 : 16)
                        .padding(.bottom, isCompact ? 12 : 24)
                        .animation(.smooth(duration: 0.4), value: tileColumns)
                    }

                    if isEditing {
                        Button("Done") { isEditing = false }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .padding(.bottom, isCompact ? 8 : 24)
                    } else if topics.count < Topic.maxCount {
                        Button("Add Topic", systemImage: "plus") {
                            editorMode = .create
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.bottom, isCompact ? 8 : 24)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                // Tapping empty space ends edit mode, like the Home Screen.
                // It sits behind the tiles so a tap on a tile never also
                // reaches it.
                .background {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture { isEditing = false }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: isEditing) { _, editing in editing }
        .onChange(of: topics.isEmpty) { _, isEmpty in
            if isEmpty { isEditing = false }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active:
                // Warm up location so a fix is ready by the first tap, but
                // only if the user already granted permission. Otherwise
                // the first tap asks.
                if location.isAuthorized { location.start() }
            case .background:
                location.stop()
                isEditing = false
            default:
                break
            }
        }
        .sheet(item: $editorMode) { mode in
            TopicEditor(mode: mode)
        }
        .alert(
            "Delete Topic?",
            isPresented: Binding(
                get: { topicPendingDeletion != nil },
                set: { if !$0 { topicPendingDeletion = nil } }
            ),
            presenting: topicPendingDeletion
        ) { topic in
            Button("Delete", role: .destructive) { delete(topic) }
            Button("Cancel", role: .cancel) {}
        } message: { topic in
            Text("“\(topic.name)” and all \(topic.count) logged thoughts will be permanently deleted.")
        }
    }

    private func increment(_ topic: Topic) {
        let event = ThoughtEvent()
        modelContext.insert(event)
        withAnimation(.snappy) {
            topic.events.append(event)
        }
        // Save the tap with the best location available right now, so
        // it has one even if the user leaves the app immediately.
        let tapTime = event.timestamp
        if let fix = location.bestAvailableLocation(for: tapTime) {
            event.setLocation(fix)
        }
        try? modelContext.save()

        // While the app stays open, swap in a fix taken closer to the tap.
        Task {
            guard let fix = await location.refinedLocation(for: tapTime) else { return }
            guard event.modelContext != nil, !event.isDeleted, event.isImproved(by: fix) else { return }
            event.setLocation(fix)
            try? modelContext.save()
        }
    }

    private func delete(_ topic: Topic) {
        withAnimation {
            modelContext.delete(topic)
        }
        try? modelContext.save()
    }
}

#Preview("With topics") {
    ContentView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}

#Preview("Empty") {
    ContentView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: false))
}
