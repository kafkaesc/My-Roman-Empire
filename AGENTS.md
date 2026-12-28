# My Roman Empire Project Guidelines

## Code Patterns

- **API Design Guidelines**: Follow Swift's API Design Guidelines for naming.
- **Avoid nested ternaries**: Extract the logic to a named private computed property or method outside `body`, using a `switch` or a flat sequence of early returns--one `if condition { return ... }` per branch with the fallback last.
- **Boolean nomenclature**: Name booleans so that they read as true/false questions, e.g., `isEditing`, `canSave`, `isRunning`.
- **Import order**: Modules A-Z, one per line, with `@testable` imports last.
- **Inferred types**: Omit types the compiler can infer, e.g., `let topic = Topic(...)`, not `let topic: Topic = Topic(...)`.
- **No force unwrapping**: Avoid using `!` and `try!` outside previews and tests. Where `!` or `try` is truly necessary, add a comment explaining why.
- **One type per file**: One main type per file, named after it. Small private helpers it uses can stay in the same file, like `Pulse` in `PulseRing`. Note that small private helpers should have a name that makes their close relationship to the purpose of the file obvious.
- **UTC preferred**: Use UTC, not GMT, in names and comments. Outside items using GMT, such as Apple's `secondsFromGMT(for:)`, are obviously still fine to use.

### SwiftUI modifier order

Chain view modifiers from the inside out, in this order:

1. **Content style**: `font`, `foregroundStyle`, `lineLimit`, `multilineTextAlignment`, `symbolRenderingMode`, `contentTransition`, `buttonStyle`, `controlSize`
2. **Layout**: `frame`, `padding`
3. **Decoration**: `background`, `overlay`, `clipShape`, `shadow`
4. **Visual effects**: `opacity`, `scaleEffect`, `offset`
5. **Interaction**: `contentShape`, gestures, `disabled`
6. **Accessibility**: `accessibilityLabel`, `accessibilityHint`, `accessibilityActions`, and the rest
7. **Animation**: `animation`, placed right after the modifiers it animates
8. **Lifecycle and data**: `onAppear`, `task`, `onChange`, `sensoryFeedback`
9. **Presentation and navigation**: `sheet`, `alert`, `toolbar`, `navigationTitle`

Correct behavior comes before this order. Modifiers that change size, position or drawing (`frame`, `padding`, `background`, `overlay`, `clipShape`, `offset`, `scaleEffect`) act on everything before them, so where they go changes the result. When a modifier has to break the order, add a comment saying why. For example, in `TopicTile`, `.gesture` comes before `.overlay` so the edit buttons sit above the tap gesture.

## Version control

Never `git commit` or `git push`. Staging and version control are the user's responsibility.

## Ways of Working

- After making a change to the file, scan its comments and if they are outdated after the change suggest and update
- When renaming a file that is imported elsewhere, double check the import order in those files