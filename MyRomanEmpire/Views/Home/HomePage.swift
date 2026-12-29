//
//  HomePage.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

/// The Home page: a tile for each topic, where a tap logs a thought.
/// Topics are added, edited and deleted here too, in a card that opens in
/// place of a tile.
struct HomePage: View {
    /// Set while a card is open or in edit mode, so the pages stay put.
    @Binding var isNavigationLocked: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(LocationProvider.self) private var location
    @Query(sort: \Topic.sortOrder) private var topics: [Topic]

    /// Edit mode, the topic card, and deleting, which change only through
    /// its steps. This view animates them.
    @State private var model = HomeModel()
    @FocusState private var isNameFocused: Bool
    /// For morphing the Add Topic button into a new card, a tile into its
    /// card, and the card's emoji into the emoji picker, and for sliding the
    /// bottom button between the grid and below it.
    @Namespace private var morphNamespace
    /// Where the top of the keyboard will be, in screen points, or `nil` when
    /// it's hidden. Set as the keyboard starts to move.
    @State private var keyboardTop: CGFloat?
    /// The tops of the tiles and the bottom of the open card, on screen.
    /// Both include any lift for the keyboard, so their difference doesn't
    /// change as the tiles lift.
    @State private var tilesTop: CGFloat = 0
    @State private var cardBottom: CGFloat = 0
    /// The open card's size.
    @State private var cardSize = CGSize.zero
    /// The Add Topic button's size, kept from before the card opened, for
    /// the card to shrink back to. It's `nil` until the button is laid out.
    @State private var addButtonSize: CGSize?
    /// The card's size when it started shrinking, which its box shrinks
    /// from.
    @State private var shrinkStartSize = CGSize.zero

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
        if model.draft?.isNew == true { return AddTopicButton.cardInsertion }
        return .identity
    }

    private var layout: HomeLayout {
        HomeLayout(
            topicCount: topics.count,
            isCompact: verticalSizeClass == .compact,
            isEditing: model.isEditing,
            card: openCard,
            isCardShrinking: model.isCardShrinking,
            isTopicDeparting: model.isTopicDeparting
        )
    }

    private var openCard: HomeLayout.Card? {
        guard let draft = model.draft else { return nil }
        return draft.isNew ? .new : .existing
    }

    /// What the open card grows out of: the Add Topic button for a new topic,
    /// or the topic's tile. With Reduce Motion it matches nothing, so the
    /// card fades in instead.
    ///
    /// Matched geometry only pairs IDs of the same type, so every morph ID is
    /// an `AnyHashable`, including the button's and the tiles'.
    private var cardMorphID: AnyHashable {
        if reduceMotion { return AnyHashable("noMorph") }
        if let topic = model.draft?.topic { return AnyHashable(topic.persistentModelID) }
        return AnyHashable(model.addButtonMorphID)
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    PageTitle("My Roman Empire")

                    if topics.isEmpty && !model.isCardOpen {
                        Spacer()
                        EmptyHomeView()
                            // Fades in even after a discarded card shrinks
                            // back into the Add Topic button, which closes
                            // the card with nothing animated.
                            .fadeInOnAppear()
                        Spacer()
                    } else {
                        tiles(departureDistance: proxy.size.width)
                    }

                    bottomButton
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                // Measured inside the keyboard lift's offset, like the card,
                // so the lift cancels out of `cardBottomInTiles`.
                .onGeometryChange(for: CGFloat.self) { geometry in
                    geometry.frame(in: .global).minY
                } action: { top in
                    tilesTop = top
                }
                // Taps on empty space, which end edit mode as on the Home
                // Screen, or act on an open card. See `tapOutside()`. Behind
                // the tiles, so a tap on a tile never also reaches it.
                .background {
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(perform: tapOutside)
                }
                // Opening or closing a card slides the tiles, morphs the
                // card, and dims or brightens the other tiles together.
                .animation(Motion.morph, value: model.isCardOpen)
                // Moves with the keyboard's animation, and with this one as
                // a card opens or closes.
                .offset(y: -cardLift(in: proxy).amount)
                .animation(Motion.morph, value: model.isCardOpen)
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(.keyboard)
        }
        // The keyboard doesn't resize the screen. Instead the tiles lift just
        // enough to keep the open card above it, moving with the keyboard
        // in one motion.
        .ignoresSafeArea(.keyboard)
        .overlay {
            if model.isChoosingEmoji, let draft = model.draft {
                EmojiPicker(
                    selection: draft.emoji,
                    namespace: morphNamespace,
                    onSelect: { emoji in model.selectEmoji(emoji) },
                    onDismiss: { model.dismissEmojiPicker() }
                )
                .transition(.opacity)
            }
        }
        .animation(Motion.reveal, value: model.isChoosingEmoji)
        .trackKeyboardTop($keyboardTop, animation: Motion.morph)
        .sensoryFeedback(.impact(weight: .medium), trigger: model.isEditing) { _, editing in
            editing
        }
        .onChange(of: topics.isEmpty) { _, isEmpty in
            if isEmpty { model.endEditing() }
        }
        .task {
            // Load the emoji list now, so the picker doesn't pause to load
            // it the first time it opens.
            _ = EmojiCatalog.bundled
        }
        .onChange(of: model.isCardOpen || model.isEditing, initial: true) { _, isLocked in
            isNavigationLocked = isLocked
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { model.enterBackground() }
        }
        .deleteTopicAlert(for: $model.topicPendingDeletion, onDelete: delete)
        .saveFailureAlert(for: $model.saveFailure)
    }

    /// A deleted tile slides `departureDistance` to the right as it leaves.
    private func tiles(departureDistance: CGFloat) -> some View {
        TileGridLayout(
            columns: layout.columns,
            spacing: layout.density.spacing,
            lastTileDeparture: layout.lastTileDeparture,
            lastTileLanding: TileGridLayout.Landing(
                gap: layout.density.bottomPadding,
                height: addButtonSize?.height ?? 0
            )
        ) {
            ForEach(topics) { topic in
                if model.draft?.topic == topic {
                    topicCard(departureDistance: departureDistance)
                } else {
                    TopicTile(
                        topic: topic,
                        isEditing: model.isEditing,
                        namespace: morphNamespace,
                        onLogThought: { logThought(about: topic) },
                        onStartEditing: { model.startEditing() },
                        onEdit: { model.openCard(for: topic) },
                        onDelete: { model.topicPendingDeletion = topic }
                    )
                    .opacity(layout.areTilesDimmed ? 0.4 : 1)
                    .departing(model.departingTopic == topic, by: departureDistance)
                    // A tap on a dimmed tile falls through to
                    // the background, the same as tapping outside.
                    .allowsHitTesting(!model.isCardOpen && !model.isTopicDeparting)
                    .disabled(model.isCardOpen)
                    .transition(Motion.quickFadeOut)
                }
            }
            if model.draft?.isNew == true {
                topicCard(departureDistance: departureDistance)
            } else if layout.isBottomButtonInGrid {
                movableBottomButton
            }
        }
        .padding(.top, layout.density.topPadding)
        .padding(.bottom, layout.density.bottomPadding)
        .animation(Motion.reflow, value: layout.columns)
        .environment(\.tileDensity, layout.density)
    }

    /// The bottom button below the tiles, unless it's in the grid. The
    /// padding is on a container that stays, so a button's transition covers
    /// only the button. A transition covers the whole view it's on, padding
    /// included.
    private var bottomButton: some View {
        VStack {
            if !layout.isBottomButtonInGrid {
                movableBottomButton
            }
        }
        .padding(.bottom, layout.bottomButtonPadding)
    }

    /// The bottom button, in the grid or below it. Moving between the two
    /// takes it out of one and puts it in the other, so the two are matched
    /// to slide it across with the tiles instead.
    private var movableBottomButton: some View {
        HomeBottomButton(
            kind: layout.bottomButton,
            addTopicMorphID: AnyHashable(model.addButtonMorphID),
            namespace: morphNamespace,
            onDone: { model.done() },
            onAddTopic: { model.openNewCard() },
            onAddTopicSizeChange: { size in
                // Partway through growing into a card, it can report once
                // more.
                guard !model.isCardOpen else { return }
                addButtonSize = size
            }
        )
        .matchedGeometryEffect(id: AnyHashable("bottomButton"), in: morphNamespace)
        // A transition that changes nothing, but unlike none, keeps the
        // old copy for the new one to start from.
        .transition(.opacity.animation(.linear(duration: 0)))
    }

    /// The open card. Its edits go through `HomeModel.update(_:)`, which
    /// takes them only while the card is open, so a late edit during its
    /// closing animation can't bring it back.
    private func topicCard(departureDistance: CGFloat) -> some View {
        TopicCard(
            draft: Binding(
                get: { model.draft ?? TopicDraft() },
                set: { model.update($0) }
            ),
            isNameFocused: $isNameFocused,
            namespace: morphNamespace,
            morphID: cardMorphID,
            isChoosingEmoji: model.isChoosingEmoji,
            isShrinking: model.isCardShrinking,
            onChooseEmoji: { model.chooseEmoji() },
            onSave: saveCard,
            onDiscard: discardCard,
            onDelete: { model.topicPendingDeletion = model.draft?.topic }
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
            model.isCardShrinking,
            from: shrinkStartSize,
            to: addButtonSize ?? shrinkStartSize
        )
        .departing(model.isCardDeparting, by: departureDistance)
        .transition(cardTransition)
    }

    private func cardLift(in proxy: GeometryProxy) -> CardLift {
        let page = proxy.frame(in: .global)
        return CardLift(
            isCardOpen: model.isCardOpen,
            isCardShrinking: model.isCardShrinking,
            isTopicDeparting: model.isTopicDeparting,
            isChoosingEmoji: model.isChoosingEmoji,
            pageTop: page.minY,
            pageBottom: page.maxY,
            keyboardTop: keyboardTop,
            cardBottomInTiles: cardBottom - tilesTop
        )
    }

    /// Outside a new topic's card, a tap hides the keyboard. What else it
    /// does is up to `HomeModel.tapOutside()`.
    private func tapOutside() {
        if model.draft?.isNew == true { isNameFocused = false }
        model.tapOutside()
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
    private func discardCard() {
        guard model.draft?.isNew == true, !reduceMotion, addButtonSize != nil else {
            model.closeCard()
            return
        }
        // Once only, so a second tap's completion can't close the card
        // before it has shrunk.
        guard !model.isCardShrinking else { return }
        shrinkStartSize = cardSize
        isNameFocused = false
        withAnimation(Motion.morph, completionCriteria: .removed) {
            model.startShrinkingCard()
        } completion: {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                model.finishShrinkingCard()
            }
        }
    }

    /// Saves the card and closes it. If it can't be saved, the card stays
    /// open, with its changes, and an alert says so.
    private func saveCard() {
        do {
            try withAnimation {
                try model.saveCard(in: modelContext)
            }
        } catch {
            model.saveFailure = .topic
        }
    }

    private func logThought(about topic: Topic) {
        let logger = ThoughtLogger(context: modelContext, locations: location)
        do {
            let event = try withAnimation(.snappy) {
                try logger.logThought(about: topic)
            }
            // While the app stays open, swap in a fix taken closer to the tap.
            Task { await logger.refineLocation(of: event) }
        } catch {
            model.saveFailure = .thought(topicName: topic.name)
        }
    }

    /// Slides the topic's tile, or its open card, away to the right, then
    /// deletes the topic, and the other tiles close up its spot.
    ///
    /// The tile keeps its spot while it slides, so nothing else moves until
    /// it's gone. Saving is inside the second animation too, since the tiles
    /// only learn the topic is gone when it's saved, and would snap into
    /// place otherwise. If it can't be deleted, it slides back and an alert
    /// says so.
    private func delete(_ topic: Topic) {
        // One at a time, so a second delete's completion can't cut the first
        // one's slide short.
        guard !model.isTopicDeparting else { return }
        if model.draft?.topic == topic { isNameFocused = false }
        withAnimation(Motion.depart, completionCriteria: .logicallyComplete) {
            model.startDeparture(of: topic)
        } completion: {
            withAnimation(Motion.reflow) {
                model.finishDeparture(in: modelContext)
            }
        }
    }
}

// Debug only, like the sample data they use.
#if DEBUG
#Preview("With topics") {
    HomePage(isNavigationLocked: .constant(false))
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}

#Preview("Empty") {
    HomePage(isNavigationLocked: .constant(false))
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: false))
}
#endif
