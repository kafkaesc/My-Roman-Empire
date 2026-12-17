//
//  HomeView.swift
//  MyRomanEmpire
//

import OSLog
import SwiftData
import SwiftUI

/// The app's one screen: a tile for each topic, where a tap logs a thought.
/// Topics are added, edited and deleted here too, in a card that opens in
/// place of a tile.
struct HomeView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
    /// For morphing: the Add Topic button into a new card, a tile into its
    /// card, and the card's emoji into the emoji picker.
    @Namespace private var morphNamespace
    /// Shared by the Add Topic button's background and a new card's, so one
    /// grows into the other. Replaced when a new topic is saved, so the saved
    /// card becomes a tile instead of shrinking back into the button.
    @State private var addButtonMorphID = UUID()
    /// Where the top of the keyboard will be, in screen points, or `nil` when
    /// it's hidden. Set as the keyboard starts to move.
    @State private var keyboardTop: CGFloat?
    /// The tops of the tiles and the bottom of the open card, on screen.
    /// Both include any lift for the keyboard, so their difference doesn't
    /// change as the tiles lift.
    @State private var tilesTop: CGFloat = 0
    @State private var cardBottom: CGFloat = 0

    /// Space kept between the open card and the keyboard.
    private static let keyboardGap: CGFloat = 16

    /// The open card appears at full strength in the shape of what it grows
    /// out of, so the growth shows from the first frame. Fading it in would
    /// hide the card until it was nearly full size. With Reduce Motion
    /// nothing grows, so it fades in.
    private var cardTransition: AnyTransition {
        .asymmetric(
            insertion: reduceMotion ? .opacity : .identity,
            removal: .opacity.animation(Motion.quickFade)
        )
    }

    /// An iPhone in landscape has compact height, too short for a column of
    /// tiles. It uses a 2 × 2 grid with smaller tiles and tighter spacing.
    private var isCompact: Bool { verticalSizeClass == .compact }

    private var tileColumns: Int { isCompact ? 2 : 1 }

    private var isCardOpen: Bool { draft != nil }

    /// What the open card grows out of: the Add Topic button for a new topic,
    /// or the topic's tile. With Reduce Motion it matches nothing, so the
    /// card fades in instead.
    ///
    /// Matched geometry only pairs IDs of the same type, so every morph ID is
    /// an `AnyHashable`, including the button's and the tiles'.
    private var editorMorphID: AnyHashable {
        if reduceMotion { return AnyHashable("noMorph") }
        if let topic = draft?.topic { return AnyHashable(topic.persistentModelID) }
        return AnyHashable(addButtonMorphID)
    }

    var body: some View {
        GeometryReader { proxy in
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
                        tiles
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
                        addTopicButton
                    }
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                // Measured inside the keyboard lift's offset, like the card,
                // so the lift cancels out of `keyboardLift(in:)`.
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.frame(in: .global).minY
                } action: { top in
                    tilesTop = top
                }
                // Tapping empty space closes an open card or ends edit mode,
                // like the Home Screen. It sits behind the tiles so a tap on
                // a tile never also reaches it.
                .background {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(perform: tapOutside)
                }
                // Opening or closing a card slides the tiles, morphs the
                // card, and dims or brightens the other tiles together.
                .animation(Motion.morph, value: isCardOpen)
                // After the animation, so the lift moves only with the
                // keyboard's animation.
                .offset(y: -keyboardLift(in: proxy))
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(.keyboard)
        }
        // The keyboard doesn't resize the screen. Instead the tiles lift just
        // enough to keep the open card above it, moving with the keyboard
        // in one motion.
        .ignoresSafeArea(.keyboard)
        .overlay {
            if isChoosingEmoji, let draft {
                EmojiPicker(
                    selection: draft.emoji,
                    namespace: morphNamespace,
                    onSelect: { emoji in
                        self.draft?.emoji = emoji
                        isChoosingEmoji = false
                    },
                    onDismiss: { isChoosingEmoji = false }
                )
                .transition(.opacity)
            }
        }
        .animation(Motion.reveal, value: isChoosingEmoji)
        .trackKeyboardTop($keyboardTop, animation: Motion.morph)
        .sensoryFeedback(.impact(weight: .medium), trigger: isEditing) { _, editing in editing }
        .onChange(of: topics.isEmpty) { _, isEmpty in
            if isEmpty { isEditing = false }
        }
        .task {
            // Load the emoji list now, so the picker doesn't pause to load
            // it the first time it opens.
            _ = EmojiCatalog.bundled
        }
        .onChange(of: isCardOpen) { _, isOpen in
            if !isOpen { isChoosingEmoji = false }
        }
        .onChange(of: scenePhase) { _, phase in
            // Keep an open card, and the edit mode it's part of, so
            // switching apps briefly doesn't lose what was typed.
            if phase == .background && !isCardOpen { isEditing = false }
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
            Text("“\(topic.name)” and all \(topic.thoughtCount) logged thoughts will be permanently deleted.")
        }
    }

    private var tiles: some View {
        TileGridLayout(columns: tileColumns, spacing: isCompact ? 12 : 24) {
            ForEach(topics) { topic in
                if draft?.topic == topic {
                    editor
                } else {
                    TopicTile(
                        topic: topic,
                        isEditing: isEditing,
                        namespace: morphNamespace,
                        onLogThought: { logThought(about: topic) },
                        onStartEditing: { isEditing = true },
                        onEdit: { draft = TopicDraft(editing: topic) },
                        onDelete: { topicPendingDeletion = topic }
                    )
                    .opacity(isCardOpen ? 0.4 : 1)
                    // A tap on a dimmed tile falls through to
                    // the background, the same as tapping outside.
                    .allowsHitTesting(!isCardOpen)
                    .disabled(isCardOpen)
                    .transition(Motion.quickFadeOut)
                }
            }
            if draft?.isNew == true {
                editor
            }
        }
        .padding(.top, isCompact ? 8 : 16)
        .padding(.bottom, isCompact ? 12 : 24)
        .animation(Motion.reflow, value: tileColumns)
    }

    private var addTopicButton: some View {
        Button("Add Topic", systemImage: "plus") {
            draft = TopicDraft()
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        // Hidden behind the button, the same size and shape. It grows into
        // the new card's background. It comes before the padding so it
        // matches the button, not the padded area.
        .background {
            RoundedRectangle(cornerRadius: TileStyle.cornerRadius)
                .fill(.tint)
                .matchedGeometryEffect(id: AnyHashable(addButtonMorphID), in: morphNamespace)
        }
        .padding(.bottom, isCompact ? 8 : 24)
        .transition(Motion.quickFadeOut)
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
            namespace: morphNamespace,
            morphID: editorMorphID,
            isChoosingEmoji: isChoosingEmoji,
            onChooseEmoji: { isChoosingEmoji = true },
            onSave: saveDraft,
            onDiscard: { draft = nil },
            onDelete: { topicPendingDeletion = draft?.topic }
        )
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.frame(in: .global).maxY
        } action: { bottom in
            cardBottom = bottom
        }
        .transition(cardTransition)
    }

    /// How far to lift the tiles so the open card sits `keyboardGap` above
    /// the keyboard. Zero when the keyboard is hidden or the card already
    /// clears it, and while the emoji picker is open, since its keyboard is
    /// for searching. The tiles fit on screen without scrolling, so they
    /// start at the top of the scroll view.
    private func keyboardLift(in proxy: GeometryProxy) -> CGFloat {
        guard let keyboardTop, !isChoosingEmoji else { return 0 }
        let cardBottomOnScreen = proxy.frame(in: .global).minY + (cardBottom - tilesTop)
        return max(0, cardBottomOnScreen + Self.keyboardGap - keyboardTop)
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
            do {
                try draft.save(in: modelContext)
            } catch {
                Logger.persistence.error("Couldn't save a topic: \(error)")
            }
            self.draft = nil
            if draft.isNew { addButtonMorphID = UUID() }
        }
    }

    private func logThought(about topic: Topic) {
        let logger = ThoughtLogger(context: modelContext, locations: location)
        do {
            let event = try withAnimation(.snappy) {
                try logger.logThought(about: topic)
            }
            // While the app stays open, swap in a fix taken closer to the tap.
            Task {
                do {
                    try await logger.refineLocation(of: event)
                } catch {
                    Logger.persistence.error("Couldn't save a thought's refined location: \(error)")
                }
            }
        } catch {
            Logger.persistence.error("Couldn't save a thought: \(error)")
        }
    }

    private func delete(_ topic: Topic) {
        withAnimation {
            if draft?.topic == topic { draft = nil }
            modelContext.delete(topic)
        }
        do {
            try modelContext.save()
        } catch {
            Logger.persistence.error("Couldn't save after deleting a topic: \(error)")
        }
    }
}

#Preview("With topics") {
    HomeView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}

#Preview("Empty") {
    HomeView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: false))
}
