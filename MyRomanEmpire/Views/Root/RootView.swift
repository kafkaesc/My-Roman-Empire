//
//  RootView.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI
import UIKit

/// The app's pages side by side, with the page bar along the bottom. It
/// opens on the home page. Swiping slides to the page beside it, and the
/// bar's highlight follows.
///
/// In landscape on iPhone, the bar runs down the side away from the Dynamic
/// Island instead, mostly in the margin kept clear on that side to match the
/// island's. Turning the phone the other way moves it to the other side, so
/// it's under either thumb.
///
/// While the home page has a card open or is in edit mode, the pages stay
/// put, so a sideways drag while typing or rearranging can't slide away.
/// Swiping is also off while Settings shows one of its screens, so a swipe
/// back to its menu can't slide to the home page, though the bar still works.
struct RootView: View {
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    /// The font chosen in Settings, which every page reads from the
    /// environment.
    @AppStorage(TitleFont.storageKey) private var titleFont = TitleFont.standard
    @State private var pagePosition = ScrollPosition(id: AppPage.home)
    /// The page in view, or mostly in view mid-swipe. The bar highlights it.
    @State private var visiblePage = AppPage.home
    /// The page last scrolled to and stopped on. It's scrolled back into
    /// view when the pages change width, such as when the phone turns,
    /// since the scroll view keeps its offset in points instead.
    @State private var settledPage = AppPage.home
    @State private var isNavigationLocked = false
    @State private var isSettingsScreenOpen = false
    @State private var interfaceOrientation = UIInterfaceOrientation.unknown

    /// Whether swiping between pages is off. A Settings screen only locks it
    /// while the Settings page is the one stopped on, so swiping still works
    /// after the bar moves to another page with a screen left open.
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

    /// How far the page bar reaches up from the bottom of the screen, or 0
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
        // Read in the same pass as the layout, so the pages are never laid
        // out with an old width or old margins, such as before they're first
        // measured, which would leave paging off center.
        GeometryReader { proxy in
            pages(in: proxy)
        }
        // For text that sets no style of its own, such as list rows and
        // paragraphs, so it's in Lexend too when that's chosen.
        .textFont(.body)
        // The keyboard covers the bar instead of pushing it up. The home
        // page lifts its open card above the keyboard itself.
        .ignoresSafeArea(.keyboard)
        // Outside `textFont(.body)`, which reads it too.
        .environment(\.titleFont, titleFont)
        .onInterfaceOrientationChange { orientation in
            interfaceOrientation = orientation
        }
    }

    private func pages(in proxy: GeometryProxy) -> some View {
        let insets = proxy.safeAreaInsets
        // The scroll view's width, since it reaches past the side margins to
        // the screen's edges.
        let pageWidth = proxy.size.width + insets.leading + insets.trailing
        return ScrollView(.horizontal) {
            HStack(spacing: 0) {
                // Every page stays built, not just the visible one, so the
                // home page keeps its state while another page shows.
                ForEach(AppPage.allCases) { page in
                    content(for: page)
                        // The side margins, widened for a side bar, are kept
                        // inside each page, so the pages stay as wide as the
                        // scroll view, which paging assumes.
                        .padding(.leading, room(on: .leading, in: insets))
                        .padding(.trailing, room(on: .trailing, in: insets))
                        // Only the width, as they fill the height regardless.
                        // It's worked out in the same pass that sizes the
                        // scroll view. Sized with `containerRelativeFrame`,
                        // the pages took a new width a pass later, so when the
                        // phone turned, the scroll back to the page stopped on
                        // missed the turn's animation, and for most of the
                        // turn another page or blank space showed instead.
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
        // Edge to edge, so pages slide in and out at the screen's edges, and
        // the pages beside the one in view sit wholly off screen. Kept inside
        // the margins, it drew past its sides, showing the next page beside
        // the Dynamic Island. Ignoring the safe area also keeps it from adding
        // margins of its own, which would shift every page sideways.
        .ignoresSafeArea(edges: .horizontal)
        // Out to the screen's edges, over the margin on its side. The bar
        // is aligned in a frame of its own that reaches both edges. Aligned
        // in the overlay instead, it stopped short of the right edge by the
        // margin there, though not the left.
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

#Preview {
    RootView()
        .environment(LocationProvider())
        .modelContainer(.preview(withSampleData: true))
}
