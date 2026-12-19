//
//  TileGridLayout.swift
//  MyRomanEmpire
//

import SwiftUI

/// Arranges topic tiles in rows of `columns`: left to right, then top to
/// bottom. A short last row is centered.
///
/// Given more height than the tiles need, it shares the extra evenly above,
/// between and below the rows, so the tiles spread out to fill the screen.
///
/// Every tile stays in this one container whatever the column count, so
/// changing `columns` inside an animation slides each tile from its old spot
/// to its new one instead of rebuilding the tiles.
struct TileGridLayout: Layout {
    var columns: Int
    /// The smallest gap between tiles, across and down.
    var spacing: CGFloat
    /// How far the last tile has left the grid, from 0 (not at all) to 1
    /// (gone). The grid shrinks and the other tiles move toward where they'd
    /// be without it. The last tile moves toward `lastTileLanding` if there
    /// is one, and otherwise keeps its place, for whatever is taking it away
    /// to move it. Animating it slides everything along with that.
    var lastTileDeparture: Double = 0
    /// Where a departing last tile goes: centered below the grid's bottom
    /// edge, like the button below the grid it turns into. It keeps its size
    /// on the way, so whatever it turns into can shrink its look around its
    /// center. Moved in the same steps as the other tiles, it can't fall
    /// behind them or get ahead.
    var lastTileLanding: Landing?

    private var departure: CGFloat { min(max(lastTileDeparture, 0), 1) }

    /// Both animate. Animating any of a layout's values places the tiles
    /// anew at every step, from the values at that step, so a spacing left
    /// out here would jump to its new value at once.
    var animatableData: AnimatablePair<Double, CGFloat> {
        get { AnimatablePair(lastTileDeparture, spacing) }
        set {
            lastTileDeparture = newValue.first
            spacing = newValue.second
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let metrics = Metrics(sizes: sizes, columns: columns, spacing: spacing)
        var neededHeight = metrics.height
        if departure > 0 {
            let heightWithoutLast = Metrics(sizes: sizes.dropLast(), columns: columns, spacing: spacing).height
            neededHeight += (heightWithoutLast - metrics.height) * departure
        }
        // Fill any height offered (like a Spacer) but never less than needed.
        let height = max(neededHeight, proposal.height ?? neededHeight)
        return CGSize(width: metrics.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let spots = spots(for: sizes, in: bounds)
        guard departure > 0, let last = subviews.last, let lastSpot = spots.last else {
            for (subview, spot) in zip(subviews, spots) {
                spot.place(subview)
            }
            return
        }
        let spotsWithoutLast = self.spots(for: sizes.dropLast(), in: bounds)
        for (subview, (spot, spotWithoutLast)) in zip(subviews, zip(spots, spotsWithoutLast)) {
            spot.moved(toward: spotWithoutLast, by: departure).place(subview)
        }
        guard let lastTileLanding else {
            // Where it was, even past the grid's shrinking bottom edge.
            lastSpot.place(last)
            return
        }
        let landingSpot = Spot(
            center: CGPoint(
                x: bounds.midX,
                y: bounds.maxY + lastTileLanding.gap + lastTileLanding.height / 2
            ),
            size: lastSpot.size
        )
        lastSpot.moved(toward: landingSpot, by: departure).place(last)
    }

    /// A spot centered below the grid, for a departing last tile.
    struct Landing: Equatable {
        /// From the grid's bottom edge to the top of the spot.
        var gap: CGFloat
        var height: CGFloat
    }

    /// Where each tile goes, given the tiles' natural sizes.
    private func spots(for sizes: [CGSize], in bounds: CGRect) -> [Spot] {
        let metrics = Metrics(sizes: sizes, columns: columns, spacing: spacing)
        let extraHeight = max(bounds.height - metrics.height, 0)
        let gap = extraHeight / CGFloat(metrics.rows.count + 1)

        var spots: [Spot] = []
        var y = bounds.minY + gap
        for (row, indices) in metrics.rows.enumerated() {
            let rowHeight = metrics.rowHeights[row]
            let rowWidth = metrics.cellWidth * CGFloat(indices.count) + spacing * CGFloat(indices.count - 1)
            var x = bounds.midX - rowWidth / 2 + metrics.cellWidth / 2
            for index in indices {
                // Offer the full row height so tiles in a row match.
                spots.append(Spot(
                    center: CGPoint(x: x, y: y + rowHeight / 2),
                    size: CGSize(width: metrics.sizes[index].width, height: rowHeight)
                ))
                x += metrics.cellWidth + spacing
            }
            y += rowHeight + spacing + gap
        }
        return spots
    }

    /// One tile's place and the size it's offered.
    private struct Spot {
        let center: CGPoint
        let size: CGSize

        func moved(toward other: Spot, by fraction: CGFloat) -> Spot {
            Spot(
                center: CGPoint(
                    x: center.x + (other.center.x - center.x) * fraction,
                    y: center.y + (other.center.y - center.y) * fraction
                ),
                size: CGSize(
                    width: size.width + (other.size.width - size.width) * fraction,
                    height: size.height + (other.size.height - size.height) * fraction
                )
            )
        }

        func place(_ subview: LayoutSubview) {
            subview.place(at: center, anchor: .center, proposal: ProposedViewSize(size))
        }
    }

    /// The tiles' natural sizes, grouped into rows.
    private struct Metrics {
        let sizes: [CGSize]
        let rows: [Range<Int>]
        let rowHeights: [CGFloat]
        let cellWidth: CGFloat
        let width: CGFloat
        let height: CGFloat

        init(sizes: some Collection<CGSize>, columns: Int, spacing: CGFloat) {
            let columns = max(columns, 1)
            let sizes = Array(sizes)
            let rows = stride(from: 0, to: sizes.count, by: columns).map { start in
                start..<min(start + columns, sizes.count)
            }
            let rowHeights = rows.map { indices in
                indices.map { sizes[$0].height }.max() ?? 0
            }
            let cellWidth = sizes.map(\.width).max() ?? 0
            let widestRow = min(columns, sizes.count)

            self.sizes = sizes
            self.rows = rows
            self.rowHeights = rowHeights
            self.cellWidth = cellWidth
            width = widestRow == 0 ? 0 : cellWidth * CGFloat(widestRow) + spacing * CGFloat(widestRow - 1)
            height = rows.isEmpty ? 0 : rowHeights.reduce(0, +) + spacing * CGFloat(rows.count - 1)
        }
    }
}
