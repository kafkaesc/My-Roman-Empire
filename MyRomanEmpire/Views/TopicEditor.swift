//
//  TopicEditor.swift
//  MyRomanEmpire
//

import SwiftData
import SwiftUI

/// Sheet for creating a topic or editing one.
struct TopicEditor: View {
    enum Mode: Identifiable {
        case create
        case edit(Topic)

        var id: AnyHashable {
            switch self {
            case .create: "create"
            case .edit(let topic): topic.persistentModelID
            }
        }
    }

    static let nameLimit = 16
    private static let suggestedEmoji = [
        "🏛️", "⚔️", "🛡️", "🏺", "🍕", "⚽️", "🏀", "🎮",
        "🎵", "📚", "💼", "💰", "❤️", "🐶", "✈️", "🌮",
    ]

    let mode: Mode

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var emoji = ""

    init(mode: Mode) {
        self.mode = mode
        if case .edit(let topic) = mode {
            _name = State(initialValue: topic.name)
            _emoji = State(initialValue: topic.emoji)
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedName.isEmpty && !emoji.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. The Roman Empire", text: $name)
                        .textInputAutocapitalization(.words)
                        .onChange(of: name) { _, newValue in
                            if newValue.count > Self.nameLimit {
                                name = String(newValue.prefix(Self.nameLimit))
                            }
                        }
                }

                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 8) {
                        ForEach(Self.suggestedEmoji, id: \.self) { option in
                            Button {
                                emoji = option
                            } label: {
                                Text(option)
                                    .font(.title)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        Circle().fill(emoji == option ? Color.accentColor.opacity(0.25) : .clear)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(emoji == option ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)

                    TextField("Or type any emoji", text: $emoji)
                        .onChange(of: emoji) { _, newValue in
                            // Keep exactly one emoji: the most recently typed one.
                            let sanitized = newValue.last(where: \.isEmoji).map(String.init) ?? ""
                            if sanitized != newValue { emoji = sanitized }
                        }
                } header: {
                    Text("Emoji")
                }
            }
            .navigationTitle(isCreating ? "New Topic" : "Edit Topic")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private var isCreating: Bool {
        if case .create = mode { true } else { false }
    }

    private func save() {
        switch mode {
        case .create:
            let existing = (try? modelContext.fetch(FetchDescriptor<Topic>())) ?? []
            guard existing.count < Topic.maxCount else { break }
            let nextOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
            modelContext.insert(Topic(name: trimmedName, emoji: emoji, sortOrder: nextOrder))
        case .edit(let topic):
            topic.name = trimmedName
            topic.emoji = emoji
        }
        try? modelContext.save()
        dismiss()
    }
}

private extension Character {
    var isEmoji: Bool {
        guard let first = unicodeScalars.first else { return false }
        // Emoji-presentation scalars (😀), or text-default emoji made into emoji by a
        // following variation selector or modifier sequence (❤️, 1️⃣).
        return first.properties.isEmojiPresentation
            || (first.properties.isEmoji && unicodeScalars.count > 1)
    }
}

#Preview {
    TopicEditor(mode: .create)
        .modelContainer(.preview(withSampleData: false))
}
