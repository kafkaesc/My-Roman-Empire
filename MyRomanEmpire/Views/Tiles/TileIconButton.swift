//
//  TileIconButton.swift
//  MyRomanEmpire
//

import SwiftUI

/// A round button at the side of a tile or card, such as delete, edit or save.
struct TileIconButton: View {
    private let label: String
    private let systemImage: String
    private let color: Color
    private let action: () -> Void

    /// `label` is read by VoiceOver, since the button shows only its image.
    init(_ label: String, systemImage: String, color: Color, action: @escaping () -> Void) {
        self.label = label
        self.systemImage = systemImage
        self.color = color
        self.action = action
    }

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
