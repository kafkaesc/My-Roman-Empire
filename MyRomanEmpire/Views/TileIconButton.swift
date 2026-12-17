//
//  TileIconButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// A round button at the side of a tile or card, such as delete, edit or save.
struct TileIconButton: View {
    let systemImage: String
    let color: Color
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title)
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, color)
                .frame(width: TileStyle.buttonSize, height: TileStyle.buttonSize)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
