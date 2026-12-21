//
//  RootView.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI
import UIKit

/// The app's pages side by side, opening on the home page, with the page bar
/// along the bottom.
///
/// In landscape on iPhone, the bar runs down the side away from the Dynamic
/// Island, mostly in the margin iOS keeps clear there to match the island's.
/// Turning the phone around moves it to the other side, so it suits
/// right- and left-handed users.
///
/// While the home page has a card open or is in edit mode, the pages stay
/// put, so a sideways drag mid-edit can't slide away. Swiping is also off
/// while Settings shows one of its screens, so a swipe back to its menu can't
/// slide to the home page, though the bar still works.
struct RootView: View {
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// The font chosen in Settings, which every page reads from the
    /// environment.
    @AppStorage(TitleFont.storageKey) private var titleFont = TitleFont.standard
    /// The appearance chosen in Settings, set on the window when the app opens.
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.standard
    @State private var pagePosition = ScrollPosition(id: AppPage.home)
    /// The page in view, or mostly in view mid-swipe. The bar highlights it.
    @State private var visiblePage = AppPage.home
    /// The page last stopped on. It's scrolled back into view when the pages
    /// change width, as when the phone turns, since the scroll view would
    /// otherwise keep its offset in points.
    @State private var settledPage = AppPage.home
    @State private var isNavigationLocked = false
    @State private var isSettingsScreenOpen = false
    @State private var interfaceOrientation = UIInterfaceOrientation.unknown

    /// Whether swiping between pages is off. A Settings screen locks it only
    /// while Settings is the page stopped on, so swiping still works after the
    /// bar moves away with a screen left open.
    private var isSwipingLocked: Bool {
        if isNavigationLocked { return true }
        return isSettingsScreenOpen && settledPage == .settings
    }

    /// The edge the page bar runs along. In landscape it's the side away
    /// from the Dynamic Island, which is at the top of the phone.
    private var barEdge: Edge {
        guard verticalSizeClass == .compact else { return .bottom }
        // Turned with its top to the left, the phone's interface is
        // `landscapeRight`.
        let isBarOnLeft = interfaceOrientation != .landscapeRight
        if isBarOnLeft == (layoutDirection == .leftToRight) { return .leading }
        return .trailing
    }

    /// The room the pages leave on their leading or trailing side: the
    /// screen's margin there, or a side bar's depth if it reaches farther.
    private func room(on edge: Edge, in insets: EdgeInsets) -> CGFloat {
        let margin = edge == .leading ? insets.leading : insets.trailing
        guard barEdge == edge else { return margin }
        return max(margin, PageBar.depth)
    }

    /// How far the page bar reaches up from the bottom of the safe area, or 0
    /// when it runs down a side.
    private var bottomBarDepth: CGFloat {
        if barEdge == .bottom { return PageBar.depth }
        return 0
    }

    private var sideBarAlignment: Alignment {
        if barEdge == .trailing { return .trailing }
        return .leading
    }

    var body: some View {
        // A reader, not measured state, so the pages are never laid out with
        // an old width or margins, which would throw paging off center.
        GeometryReader { proxy in
            pages(in: proxy)
        }
        // So text with no style of its own, such as list rows, is in Lexend
        // too when that's chosen.
        .textFont(.body)
        // The keyboard covers the bar instead of pushing it up. The home
        // page lifts its open card above the keyboard itself.
        .ignoresSafeArea(.keyboard)
        // Outside `textFont(.body)`, which reads it too.
        .environment(\.titleFont, titleFont)
        .onInterfaceOrientationChange { orientation in
            interfaceOrientation = orientation
        }
        .launchAppearance(appearance)
    }

    private func pages(in proxy: GeometryProxy) -> some View {
        let insets = proxy.safeAreaInsets
        // The scroll view's width, since it reaches past the side margins to
        // the screen's edges.
        let pageWidth = proxy.size.width + insets.leading + insets.trailing
        return ScrollView(.horizontal) {
            HStack(spacing: 0) {
                // Not lazy, so the home page keeps its state while another
                // page shows.
                ForEach(AppPage.allCases) { page in
                    content(for: page)
                        // The side margins, widened for a side bar, are kept
                        // inside each page, so the pages stay as wide as the
                        // scroll view, which paging assumes.
                        .padding(.leading, room(on: .leading, in: insets))
                        .padding(.trailing, room(on: .trailing, in: insets))
                        // Not `containerRelativeFrame`, which resized the
                        // pages a pass late, so turning the phone showed
                        // another page or blank space for most of the turn.
                        .frame(width: pageWidth)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition($pagePosition)
        // Opens on the home page, in the middle. The initial position alone
        // doesn't scroll there.
        .defaultScrollAnchor(.center, for: .initialOffset)
        .scrollIndicators(.hidden)
        .scrollDisabled(isSwipingLocked)
        .onScrollGeometryChange(for: AppPage.self) { geometry in
            Self.page(at: geometry)
        } action: { _, page in
            visiblePage = page
        }
        .onScrollPhaseChange { _, phase in
            if phase == .idle { settledPage = visiblePage }
        }
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { _ in
            pagePosition.scrollTo(id: settledPage)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if barEdge == .bottom { pageBar }
        }
        // Edge to edge, so the pages beside the one in view sit fully off
        // screen. Inside the margins, it drew into them, showing the next page
        // beside the Dynamic Island. This also keeps it from adding margins of
        // its own, which would shift every page sideways.
        .ignoresSafeArea(edges: .horizontal)
        // The side bar covers the margin on its side. It's aligned in its own
        // full-screen frame, since with the overlay's alignment, it stopped
        // short of the right edge by the margin there.
        .overlay {
            if barEdge != .bottom {
                pageBar
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: sideBarAlignment)
                    .ignoresSafeArea()
            }
        }
    }

    private var pageBar: some View {
        PageBar(
            selection: Binding(
                get: { visiblePage },
                set: { page in
                    settledPage = page
                    pagePosition.scrollTo(id: page)
                }
            ),
            edge: barEdge,
            isEnabled: !isNavigationLocked
        )
    }

    /// The page that fills most of the scroll view.
    private static func page(at geometry: ScrollGeometry) -> AppPage {
        let pages = AppPage.allCases
        let width = max(geometry.containerSize.width, 1)
        let index = Int((geometry.contentOffset.x / width).rounded())
        return pages[min(max(index, 0), pages.count - 1)]
    }

    @ViewBuilder
    private func content(for page: AppPage) -> some View {
        switch page {
        case .trends:
            ComingSoonPage(title: "Trends")
        case .home:
            HomeView(isNavigationLocked: $isNavigationLocked)
        case .settings:
            SettingsPage(isScreenOpen: $isSettingsScreenOpen, bottomBarDepth: bottomBarDepth)
        }
    }
}

// Debug only, like the sample data it uses.
#if DEBUG
#Preview {
    RootView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}
#endif
