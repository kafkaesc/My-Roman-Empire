//
//  AboutPage.swift
//  MyRomanEmpire
//

import SwiftUI

/// The About screen in Settings: the emblem, the app's name and version,
/// what the app is for, credits for the bundled fonts, and who built it.
struct AboutPage: View {
    @Environment(\.titleFont) private var titleFont

    /// The version people see, with the build after it, such as "1.0 (1)".
    private static let version: String? = {
        let info = Bundle.main.infoDictionary
        guard let version = info?["CFBundleShortVersionString"] as? String else { return nil }
        guard let build = info?["CFBundleVersion"] as? String else { return version }
        return "\(version) (\(build))"
    }()

    var body: some View {
        List {
            header
                .listRowSeparator(.hidden)
            // One row, so the paragraphs sit a paragraph's space apart
            // rather than a row's.
            VStack(alignment: .leading, spacing: 12) {
                Text("People say \"That is my Roman Empire\" to describe something they find themselves thinking about often. The phrase was inspired by [the 2023 viral trend](https://knowyourmeme.com/memes/how-often-do-you-think-about-the-roman-empire) of women asking their partners how often they think about The Roman Empire.")
                Text("This app helps you track your Roman Empire topics to discover how often you truly do think about them. Every time you tap a topic, the app records the date, time, and location of your thought. Soon we will introduce charts and analysis about when you think about different topics.")
            }
            .padding(.vertical, 6)
            .listRowSeparator(.hidden)
            Section {
                ForEach(TitleFont.allCases) { option in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(option.name)
                        Text(option.credit)
                            .textFont(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Fonts")
            } footer: {
                Text("Used under the SIL Open Font License 1.1.")
            }
            builtBy
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .screenTitle("About")
    }

    private var header: some View {
        VStack(spacing: 12) {
            emblem
            Text("My Roman Empire")
                .font(titleFont.font)
                .lineLimit(1)
                // Shrinks rather than wraps, like the page titles.
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            if let version = Self.version {
                Text("Version \(version)")
                    .textFont(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    /// The MRE logo in its gold-ringed dark circle, as on the page bar.
    private var emblem: some View {
        // A template, so it takes the gold. It's all one color.
        Image(.mreLogo)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(.brandGold)
            .padding(9)
            .frame(width: 96, height: 96)
            .background(.brandDark, in: .circle)
            .overlay {
                Circle()
                    .strokeBorder(.brandGold, lineWidth: 3)
            }
            .accessibilityHidden(true)
    }

    /// Who built the app, with a row of links to their profiles.
    private var builtBy: some View {
        VStack(spacing: 16) {
            Text("Built by Jared Hettinger")
            HStack(spacing: 24) {
                ForEach(Profile.allCases) { profile in
                    profileLink(profile)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private func profileLink(_ profile: Profile) -> some View {
        if let url = URL(string: profile.address) {
            Link(destination: url) {
                // The logos are templates in the asset catalog, so they take
                // the text color, white in dark mode.
                Image(profile.logo)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.primary)
                    .frame(width: 30, height: 30)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            // Plain, so each link in the row takes only its own taps, not
            // taps anywhere in the row, and isn't tinted like a borderless one.
            .buttonStyle(.plain)
            .accessibilityLabel(profile.name)
        }
    }
}

/// The places to find the app's builder, in the order their links show.
private enum Profile: CaseIterable, Identifiable {
    case gitHub
    case instagram
    case x
    case linkedIn

    var id: Self { self }

    var name: String {
        switch self {
        case .gitHub: "GitHub"
        case .instagram: "Instagram"
        case .x: "X"
        case .linkedIn: "LinkedIn"
        }
    }

    /// The service's logo, from Simple Icons, whose files are CC0.
    /// Each logo is still its company's trademark.
    var logo: ImageResource {
        switch self {
        case .gitHub: .gitHubLogo
        case .instagram: .instagramLogo
        case .x: .xLogo
        case .linkedIn: .linkedInLogo
        }
    }

    var address: String {
        switch self {
        case .gitHub: "https://github.com/kafkaesc"
        case .instagram: "https://www.instagram.com/kafkaesc"
        case .x: "https://x.com/_kafkaesc"
        case .linkedIn: "https://www.linkedin.com/in/jahettinger/"
        }
    }
}

#Preview {
    NavigationStack {
        AboutPage()
    }
}
