//
//  FontSettingsPage.swift
//  MyRomanEmpire
//

import SwiftUI

/// The Font screen in Settings, for choosing the page titles' font, or with
/// Lexend, all the app's text. Each choice shows its title in its own font.
struct FontSettingsPage: View {
    /// From storage, unlike in other views, since this is where it changes.
    @AppStorage(TitleFont.storageKey) private var titleFont = TitleFont.standard

    /// A little under `.title`'s 28, so each choice reads as a row rather
    /// than a page title. A long title still shrinks to fit.
    private static let titleSize: CGFloat = 26

    var body: some View {
        List(TitleFont.allCases) { option in
            row(for: option)
        }
        .listStyle(.plain)
        .screenTitle("Font")
    }

    private func row(for option: TitleFont) -> some View {
        Button {
            titleFont = option
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(option.title)
                        .font(option.font(size: Self.titleSize, relativeTo: .title))
                        .lineLimit(1)
                        // Shrinks rather than wraps, like the page titles.
                        .minimumScaleFactor(0.6)
                    Text("\(option.name): \(option.summary)")
                        .textFont(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(option.textNote)
                        .textFont(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.tint)
                    .opacity(option == titleFont ? 1 : 0)
            }
            .foregroundStyle(.primary)
            .padding(.vertical, 6)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityValue("\(option.name): \(option.summary). \(option.textNote)")
        .accessibilityAddTraits(option == titleFont ? .isSelected : [])
    }
}

#Preview {
    NavigationStack {
        FontSettingsPage()
    }
}
