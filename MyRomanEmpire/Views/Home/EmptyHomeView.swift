//
//  EmptyHomeView.swift
//  MyRomanEmpire
//

import SwiftUI

/// What the Home page shows when there are no topics.
struct EmptyHomeView: View {
    var body: some View {
        // The text is styled here, as `ContentUnavailableView` styles it,
        // since its own fonts ignore the Lexend setting.
        ContentUnavailableView {
            Label {
                Text("Nothing on your mind?")
                    .textFont(.title2, weight: .bold)
            } icon: {
                Image(systemName: "building.columns")
            }
        } description: {
            Text("Add something you think about all the time.")
                .textFont(.subheadline)
        }
    }
}

#Preview {
    EmptyHomeView()
}
