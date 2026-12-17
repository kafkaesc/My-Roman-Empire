//
//  TileButtonBar.swift
//  MyRomanEmpire
//

import SwiftUI

/// A button at each side of a tile or card, such as delete and edit, or
/// cancel and save.
///
/// It fills the tile, so `.move(edge: .top)` starts the buttons just above
/// it, and centers them vertically once they land.
struct TileButtonBar<Leading: View, Trailing: View>: View {
    private let leading: Leading
    private let trailing: Trailing

    init(@ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack {
            leading
            Spacer()
            trailing
        }
        .padding(.horizontal, TileStyle.buttonInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
