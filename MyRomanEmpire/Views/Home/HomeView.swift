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
    /// Set while a card is open or in edit mode, so the pages stay put.
    @Binding var isNavigationLocked: Bool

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
    /// Whether a discarded new card is shrinking back into the Add Topic
    /// button. The card closes once it has.
    @State private var isShrinkingCard = false
    /// The open card's size.
    @State private var cardSize = CGSize.zero
    /// The Add Topic button's size, kept from before the card opened, for
    /// the card to shrink back to. It's `nil` until the button is laid out.
    @State private var addButtonSize: CGSize?
    /// The card's size when it started shrinking, which its box shrinks
    /// from.
    @State private var shrinkStartSize = CGSize.zero
    /// A topic being deleted. Its tile, or its open card, slides away while
    /// keeping its spot, and the topic is deleted once it's gone.
    @State private var departingTopic: Topic?

    /// Space kept between the open card and the keyboard or page bar.
    private static let cardGap: CGFloat = 16

    /// The open card appears at full strength in the shape of what it grows
    /// out of, so the growth shows from the first frame. Fading it in would
    /// hide the card until it was nearly full size. It fades out quickly
    /// while what it came from returns. A discarded new card has already
    /// shrunk into a copy of the Add Topic button by then.
    ///
    /// A card's transitions are fixed when it opens, so they can't depend on
    /// how it closes, such as saving or discarding.
    private var cardTransition: AnyTransition {
        .asymmetric(
            insertion: cardInsertion,
            removal: .opacity.animation(Motion.quickFade)
        )
    }

    /// A new card starts out as a copy of the Add Topic button. A topic's
    /// card starts out as its tile, which looks the same, so it needs
    /// nothing more. With Reduce Motion nothing grows, so it fades in.
    private var cardInsertion: AnyTransition {
        if reduceMotion { return .opacity }
        if draft?.isNew == true { return AddTopicButton.cardInsertion }
        return .identity
    }

    /// An iPhone in landscape has compact height, too short for a column of
    /// tiles. It uses a 2 × 2 grid with smaller tiles and tighter spacing.
    private var isCompact: Bool { verticalSizeClass == .compact }

    private var tileColumns: Int { isCompact ? 2 : 1 }

    /// With every topic slot full, the column tightens so all the tiles fit
    /// above the page bar. A new card for the last slot counts as soon as it
    /// opens, and stops counting once it starts to shrink, so the tiles
    /// tighten and loosen in the same motion as the card.
    private var tileDensity: TileDensity {
        if isCompact { return .compact }
        let filledSlots = topics.count + (isAddingLastTopic && !isShrinkingCard ? 1 : 0)
        if filledSlots == Topic.maxCount { return .snug }
        return .regular
    }

    /// Whether the open card is a new topic that fills the last slot, so no
    /// Add Topic button comes back once it's saved.
    private var isAddingLastTopic: Bool {
        draft?.isNew == true && topics.count == Topic.maxCount - 1
    }

    private var isCardOpen: Bool { draft != nil }

    /// The other tiles are dimmed while a card is open. They brighten as a
    /// discarded card shrinks, or a deleted one slides away, in the same
    /// motion.
    private var areTilesDimmed: Bool { isCardOpen && !isShrinkingCard && departingTopic == nil }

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
                    PageTitle("My Roman Empire")

                    if topics.isEmpty && !isCardOpen {
                        Spacer()
                        // Its text is set here, in the same styles it uses
                        // itself, since its own fonts ignore the Lexend
                        // setting.
                        ContentUnavailableView {
                            Label {
                                Text("Nothing on your mind?")
                                    .textFont(.title2, weight: .bold)
                            } icon: {
                                Image(systemName: "building.columns")
                            }
                        } description: {
                            Text("Add something you think about all the time.")
                                .textFont(.subheadline)
                        }
                        // Fades in even after a discarded card shrinks back
                        // into the Add Topic button, which closes the card
                        // with nothing animated.
                        .modifier(FadeInOnAppear())
                        Spacer()
                    } else {
                        tiles(departureDistance: proxy.size.width)
                    }

                    bottomButton
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                // Measured inside the keyboard lift's offset, like the card,
                // so the lift cancels out of `cardLift(in:)`.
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
                // keyboard's animation, or with a card closing.
                .offset(y: -cardLift(in: proxy))
                .animation(Motion.morph, value: isCardOpen)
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
        .onChange(of: isCardOpen || isEditing, initial: true) { _, isLocked in
            isNavigationLocked = isLocked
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
            deletionMessage(for: topic)
        }
    }

    /// A deleted tile slides `departureDistance` to the right as it leaves.
    private func tiles(departureDistance: CGFloat) -> some View {
        TileGridLayout(
            columns: tileColumns,
            spacing: tileDensity.spacing,
            // While the card shrinks, the other tiles move to where they'll
            // be without it, and it moves to the Add Topic button's spot
            // below them, in the same motion. In the grid, the button comes
            // back to the card's own spot, so nothing moves.
            lastTileDeparture: isShrinkingCard && !isBottomButtonInGrid ? 1 : 0,
            lastTileLanding: TileGridLayout.Landing(
                gap: tileDensity.bottomPadding,
                height: addButtonSize?.height ?? 0
            )
        ) {
            ForEach(topics) { topic in
                if draft?.topic == topic {
                    editor(departureDistance: departureDistance)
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
                    .opacity(areTilesDimmed ? 0.4 : 1)
                    .departing(departingTopic == topic, by: departureDistance, reduceMotion: reduceMotion)
                    // A tap on a dimmed tile falls through to
                    // the background, the same as tapping outside.
                    .allowsHitTesting(!isCardOpen && departingTopic == nil)
                    .disabled(isCardOpen)
                    .transition(Motion.quickFadeOut)
                }
            }
            if draft?.isNew == true {
                editor(departureDistance: departureDistance)
            } else if isBottomButtonInGrid {
                movableBottomButton
            }
        }
        .padding(.top, tileDensity.topPadding)
        .padding(.bottom, tileDensity.bottomPadding)
        .animation(Motion.reflow, value: tileColumns)
        .environment(\.tileDensity, tileDensity)
    }

    private var isAddTopicButtonShown: Bool {
        !isEditing && topics.count < Topic.maxCount && !isCardOpen
    }

    /// While a new card is open, the Add Topic button's space is kept, so
    /// the tiles can make room for the button as the card shrinks, rather
    /// than when the button comes back.
    ///
    /// A card for the last slot is the exception: once it's saved there's no
    /// button, so its space would only add room to scroll. The space comes
    /// back only if the card is discarded, as it starts to shrink.
    private var isAddTopicButtonSpaceKept: Bool {
        guard !isEditing, draft?.isNew == true else { return false }
        return !isAddingLastTopic || isShrinkingCard
    }

    /// In landscape with three topics, the bottom button sits in the
    /// grid's empty fourth spot instead of a row of its own, which there
    /// isn't the height for. With fewer topics it stays centered below them,
    /// and with four there's no Add Topic button.
    ///
    /// The spot is always filled, by a placeholder if need be, so the third
    /// tile doesn't move to the middle of its row and back.
    private var isBottomButtonInGrid: Bool {
        isCompact && topics.count == Topic.maxCount - 1
    }

    /// The bottom button below the tiles, unless it's in the grid. The
    /// padding is on a container that stays, so a button's transition covers
    /// only the button. A transition covers the whole view it's on, padding
    /// included.
    private var bottomButton: some View {
        VStack {
            if !isBottomButtonInGrid {
                movableBottomButton
            }
        }
        .padding(.bottom, bottomButtonPadding)
    }

    /// The bottom button, in the grid or below it. Moving between the two
    /// takes it out of one and puts it in the other, so the two are matched
    /// to slide it across with the tiles instead.
    private var movableBottomButton: some View {
        bottomButtonContent
            .matchedGeometryEffect(id: AnyHashable("bottomButton"), in: morphNamespace)
            // A transition that changes nothing, but unlike none, keeps the
            // old copy for the new one to start from.
            .transition(.opacity.animation(.linear(duration: 0)))
    }

    /// Done in edit mode, or Add Topic while there's room for another topic.
    @ViewBuilder
    private var bottomButtonContent: some View {
        if isEditing {
            Button("Done") {
                draft = nil
                isEditing = false
            }
            .buttonStyle(.prominent)
        } else if isAddTopicButtonShown {
            addTopicButton
        } else if isAddTopicButtonSpaceKept || isBottomButtonInGrid {
            AddTopicButton.placeholder
        }
    }

    private var bottomButtonPadding: CGFloat {
        guard !isBottomButtonInGrid else { return 0 }
        guard isEditing || isAddTopicButtonShown || isAddTopicButtonSpaceKept else { return 0 }
        return isCompact ? 8 : 24
    }

    private var addTopicButton: some View {
        AddTopicButton(morphID: AnyHashable(addButtonMorphID), namespace: morphNamespace) {
            draft = TopicDraft()
        }
        .onGeometryChange(for: CGSize.self) { geometry in
            geometry.size
        } action: { size in
            // Partway through growing into a card, it can report once more.
            guard !isCardOpen else { return }
            addButtonSize = size
        }
        // A new card grows out of a copy of the button and shrinks back
        // into one, so the button itself only vanishes and reappears.
        // With Reduce Motion the card fades, so the button fades too.
        .transition(reduceMotion ? Motion.quickFadeOut : AddTopicButton.transition)
    }

    /// The open card. It writes to `draft` only while the card is open, so a
    /// late edit during its closing animation can't bring it back.
    private func editor(departureDistance: CGFloat) -> some View {
        TopicEditor(
            draft: Binding(
                get: { draft ?? TopicDraft() },
                set: { if draft != nil { draft = $0 } }
            ),
            isNameFocused: $isNameFocused,
            namespace: morphNamespace,
            morphID: editorMorphID,
            isChoosingEmoji: isChoosingEmoji,
            isShrinking: isShrinkingCard,
            onChooseEmoji: { isChoosingEmoji = true },
            onSave: saveDraft,
            onDiscard: discardDraft,
            onDelete: { topicPendingDeletion = draft?.topic }
        )
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.frame(in: .global).maxY
        } action: { bottom in
            cardBottom = bottom
        }
        .onGeometryChange(for: CGSize.self) { geometry in
            geometry.size
        } action: { size in
            cardSize = size
        }
        .shrinkingIntoAddTopicButton(
            isShrinkingCard,
            from: shrinkStartSize,
            to: addButtonSize ?? shrinkStartSize
        )
        .departing(departingTopic != nil && draft?.topic == departingTopic, by: departureDistance, reduceMotion: reduceMotion)
        .transition(cardTransition)
    }

    /// How far to lift the tiles so the open card sits `cardGap` above the
    /// keyboard, or above the bottom of the page, where the page bar starts,
    /// whichever is higher. Zero when the card already clears both, and once
    /// it starts to close. While the emoji picker is open, the keyboard is
    /// for searching, so only the page's bottom counts. The tiles start at
    /// the top of the scroll view.
    private func cardLift(in proxy: GeometryProxy) -> CGFloat {
        guard isCardOpen, !isShrinkingCard, departingTopic == nil else { return 0 }
        var limit = proxy.frame(in: .global).maxY
        if let keyboardTop, !isChoosingEmoji {
            limit = min(limit, keyboardTop)
        }
        let cardBottomOnScreen = proxy.frame(in: .global).minY + (cardBottom - tilesTop)
        return max(0, cardBottomOnScreen + Self.cardGap - limit)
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

    /// Closes the card without saving it. A new card shrinks back into the
    /// Add Topic button, in one motion with the keyboard going down and the
    /// tiles settling.
    ///
    /// The card stays open, its content fading, while the tiles' layout
    /// moves it to the button's spot and the other tiles close up behind it.
    /// A box over it shrinks to the button's size on the way. See
    /// `shrinkingIntoAddTopicButton(_:from:to:)`. Once the box is an exact
    /// copy of the button, the card closes and the button comes back in the
    /// same frame, with nothing animated, so the swap can't be seen.
    private func discardDraft() {
        guard draft?.isNew == true, !reduceMotion, addButtonSize != nil else {
            draft = nil
            return
        }
        guard !isShrinkingCard else { return }
        shrinkStartSize = cardSize
        isNameFocused = false
        withAnimation(Motion.morph, completionCriteria: .removed) {
            isShrinkingCard = true
        } completion: {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                draft = nil
                isShrinkingCard = false
            }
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

    /// Slides the topic's tile, or its open card, away to the right, then
    /// deletes the topic, and the other tiles close up its spot.
    ///
    /// The tile keeps its spot while it slides, so nothing else moves until
    /// it's gone. Saving is inside the second animation too, since the tiles
    /// only learn the topic is gone when it's saved, and would snap into
    /// place otherwise.
    private func delete(_ topic: Topic) {
        guard departingTopic == nil else { return }
        if draft?.topic == topic { isNameFocused = false }
        withAnimation(Motion.depart, completionCriteria: .logicallyComplete) {
            departingTopic = topic
        } completion: {
            withAnimation(Motion.reflow) {
                if draft?.topic == topic { draft = nil }
                modelContext.delete(topic)
                do {
                    try modelContext.save()
                } catch {
                    Logger.persistence.error("Couldn't save after deleting a topic: \(error)")
                }
                departingTopic = nil
            }
        }
    }

    /// The delete alert's message, which counts the logged thoughts that go
    /// with the topic, if there are any.
    private func deletionMessage(for topic: Topic) -> Text {
        switch topic.thoughtCount {
        case 0:
            Text("“\(topic.name)” will be permanently deleted.")
        case 1:
            Text("“\(topic.name)” and its 1 logged thought will be permanently deleted.")
        default:
            Text("“\(topic.name)” and all \(topic.thoughtCount) logged thoughts will be permanently deleted.")
        }
    }
}

private extension View {
    /// Slides a deleted tile or card `distance` to the right as it fades
    /// out. With Reduce Motion it only fades.
    ///
    /// The distance comes from outside, not from measuring the view, since
    /// a `visualEffect` around the open card's focused name field sets off
    /// an endless update loop with the keyboard lift.
    func departing(_ isDeparting: Bool, by distance: CGFloat, reduceMotion: Bool) -> some View {
        let isSliding = isDeparting && !reduceMotion
        return opacity(isDeparting ? 0 : 1)
            .offset(x: isSliding ? distance : 0)
    }
}

/// Fades a view in as it appears, even when it appears without animation.
private struct FadeInOnAppear: ViewModifier {
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(Motion.reveal) {
                    isVisible = true
                }
            }
    }
}

#Preview("With topics") {
    HomeView(isNavigationLocked: .constant(false))
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}

#Preview("Empty") {
    HomeView(isNavigationLocked: .constant(false))
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: false))
}
