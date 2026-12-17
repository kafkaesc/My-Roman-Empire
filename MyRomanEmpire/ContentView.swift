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

    @State private var topicPendingDeletion: Topic?
    /// Edit mode, entered by long-pressing any tile:
    /// every tile shows delete and edit buttons.
    @State private var isEditing = false
    /// The topic being created or edited in its card. Only one card is open
    /// at a time, and the other tiles are dimmed until it closes.
    @State private var draft: TopicDraft?
    @State private var isChoosingEmoji = false
    @FocusState private var isNameFocused: Bool

    /// Marks the space just below the open card, for scrolling it above the keyboard.
    private static let belowCardID = "belowCard"
    /// Space kept between the open card and the keyboard.
    private static let keyboardGap: CGFloat = 16

    /// An iPhone in landscape has compact height, too short for a column of
    /// tiles. It uses a 2 × 2 grid with smaller tiles and tighter spacing.
    private var isCompact: Bool { verticalSizeClass == .compact }

    private var tileColumns: Int { isCompact ? 2 : 1 }

    private var isCardOpen: Bool { draft != nil }

    var body: some View {
        GeometryReader { proxy in
            ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(spacing: 0) {
                        Text("My Roman Empire")
                            .font(.system(.largeTitle, design: .serif, weight: .bold))
                            .padding(.top, isCompact ? 8 : 24)
                            .padding(.bottom, isCompact ? 4 : 16)

                        if topics.isEmpty && !isCardOpen {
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
                                    if draft?.topic == topic {
                                        editor
                                    } else {
                                        TopicRow(
                                            topic: topic,
                                            isEditing: isEditing,
                                            onTap: {
                                                if isEditing {
                                                    draft = TopicDraft(editing: topic)
                                                } else {
                                                    increment(topic)
                                                }
                                            },
                                            onLongPress: { isEditing = true },
                                            onEdit: { draft = TopicDraft(editing: topic) },
                                            onDelete: { topicPendingDeletion = topic }
                                        )
                                        .opacity(isCardOpen ? 0.4 : 1)
                                        // A tap on a dimmed tile falls through to
                                        // the background, the same as tapping outside.
                                        .allowsHitTesting(!isCardOpen)
                                        .disabled(isCardOpen)
                                    }
                                }
                                if draft?.isNew == true {
                                    editor
                                }
                            }
                            .padding(.top, isCompact ? 8 : 16)
                            .padding(.bottom, isCompact ? 12 : 24)
                            .animation(.smooth(duration: 0.4), value: tileColumns)
                            .animation(.smooth(duration: 0.3), value: isCardOpen)
                        }

                        if isEditing {
                            Button("Done") {
                                draft = nil
                                isEditing = false
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .padding(.bottom, isCompact ? 8 : 24)
                        } else if topics.count < Topic.maxCount && !isCardOpen {
                            Button("Add Topic", systemImage: "plus") {
                                draft = TopicDraft()
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .padding(.bottom, isCompact ? 8 : 24)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                    // Tapping empty space closes an open card or ends edit mode,
                    // like the Home Screen. It sits behind the tiles so a tap on
                    // a tile never also reaches it.
                    .background {
                        Color.clear
                            .contentShape(.rect)
                            .onTapGesture(perform: tapOutside)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                // The keyboard shrinks the space for the tiles. SwiftUI scrolls
                // only far enough to show the name field, so scroll the whole
                // card into view, with a gap above the keyboard.
                .onChange(of: proxy.size.height) {
                    guard isNameFocused else { return }
                    withAnimation {
                        scrollProxy.scrollTo(Self.belowCardID, anchor: .bottom)
                    }
                }
            }
        }
        .overlay {
            if isChoosingEmoji, let draft {
                EmojiPicker(
                    selection: draft.emoji,
                    onSelect: { emoji in
                        self.draft?.emoji = emoji
                        isChoosingEmoji = false
                    },
                    onDismiss: { isChoosingEmoji = false }
                )
                .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.25), value: isChoosingEmoji)
        .sensoryFeedback(.impact(weight: .medium), trigger: isEditing) { _, editing in editing }
        .onChange(of: topics.isEmpty) { _, isEmpty in
            if isEmpty { isEditing = false }
        }
        .onChange(of: isCardOpen) { _, isOpen in
            if !isOpen { isChoosingEmoji = false }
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
                // Keep an open card, and the edit mode it's part of, so
                // switching apps briefly doesn't lose what was typed.
                if !isCardOpen { isEditing = false }
            default:
                break
            }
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

    /// The open card. It writes to `draft` only while the card is open, so a
    /// late edit during its closing animation can't bring it back.
    private var editor: some View {
        TopicEditor(
            draft: Binding(
                get: { draft ?? TopicDraft() },
                set: { if draft != nil { draft = $0 } }
            ),
            isNameFocused: $isNameFocused,
            onChooseEmoji: { isChoosingEmoji = true },
            onSave: saveDraft,
            onDiscard: { draft = nil },
            onDelete: { topicPendingDeletion = draft?.topic }
        )
        // An invisible marker reaching `keyboardGap` below the card. Its
        // center sits on the card's bottom edge. It doesn't affect layout.
        .overlay(alignment: .bottom) {
            Color.clear
                .frame(height: 2 * Self.keyboardGap)
                .alignmentGuide(.bottom) { $0[VerticalAlignment.center] }
                .id(Self.belowCardID)
        }
    }

    /// Tapping outside an existing topic's card throws away its changes.
    /// Outside a new topic's card, it only hides the keyboard, so a stray tap
    /// doesn't lose a typed name. With no card open, it ends edit mode.
    private func tapOutside() {
        guard let draft else {
            isEditing = false
            return
        }
        if draft.isNew {
            isNameFocused = false
        } else {
            self.draft = nil
        }
    }

    private func saveDraft() {
        guard let draft, draft.canSave else { return }
        withAnimation {
            draft.save(in: modelContext)
            self.draft = nil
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
            if draft?.topic == topic { draft = nil }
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
