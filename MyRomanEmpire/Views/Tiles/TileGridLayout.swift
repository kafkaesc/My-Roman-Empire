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

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let metrics = Metrics(subviews: subviews, columns: columns, spacing: spacing)
        // Fill any height offered (like a Spacer) but never less than needed.
        let height = max(metrics.height, proposal.height ?? metrics.height)
        return CGSize(width: metrics.width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let metrics = Metrics(subviews: subviews, columns: columns, spacing: spacing)
        let extraHeight = max(bounds.height - metrics.height, 0)
        let gap = extraHeight / CGFloat(metrics.rows.count + 1)

        var y = bounds.minY + gap
        for (row, indices) in metrics.rows.enumerated() {
            let rowHeight = metrics.rowHeights[row]
            let rowWidth = metrics.cellWidth * CGFloat(indices.count) + spacing * CGFloat(indices.count - 1)
            var x = bounds.midX - rowWidth / 2 + metrics.cellWidth / 2
            for index in indices {
                subviews[index].place(
                    at: CGPoint(x: x, y: y + rowHeight / 2),
                    anchor: .center,
                    // Offer the full row height so tiles in a row match.
                    proposal: ProposedViewSize(width: metrics.sizes[index].width, height: rowHeight)
                )
                x += metrics.cellWidth + spacing
            }
            y += rowHeight + spacing + gap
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

        init(subviews: Subviews, columns: Int, spacing: CGFloat) {
            let columns = max(columns, 1)
            let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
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
