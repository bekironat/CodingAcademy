import StudyCore
import SwiftUI

/// A menu of every subject, grouped by category. Picking one changes what Today, Learn,
/// Practice and Progress show. `content` is what the user taps to open it.
struct SubjectMenu<Content: View>: View {
    @Environment(StudyStore.self) private var store
    @ViewBuilder var content: () -> Content

    var body: some View {
        Menu {
            Picker("Switch Subject", selection: Binding(
                get: { store.language?.id ?? "" },
                set: { store.selectLanguage($0) })) {
                ForEach(store.subjectGroups) { group in
                    Section(group.category.title) {
                        ForEach(group.subjects) { language in
                            Label(language.name, systemImage: language.systemImage).tag(language.id)
                        }
                    }
                }
            }
        } label: {
            content()
        }
        .menuIndicator(.hidden)
        .accessibilityLabel("Subject")
        .accessibilityValue(store.language?.name ?? "")
        .accessibilityHint("Switches to another subject: \(store.languages.map(\.name).formatted(.list(type: .or)))")
        .help("Switch subject")
    }
}

/// The toolbar form of the switcher: the current subject's icon and name with an up-down
/// chevron, so it reads as "Rust, tap to change" rather than an unlabeled icon.
struct SubjectToolbarButton: View {
    @Environment(StudyStore.self) private var store

    var body: some View {
        if let language = store.language, store.languages.count > 1 {
            SubjectMenu {
                HStack(spacing: 5) {
                    Image(systemName: language.systemImage)
                    Text(language.name)
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(language.tint)
                .fixedSize()
            }
        }
    }
}

/// The big form, at the top of Learn: the subject's card, with a "Switch" button on it.
/// The whole card opens the menu.
struct SubjectHeaderCard: View {
    @Environment(StudyStore.self) private var store
    let language: LanguageInfo

    var body: some View {
        if store.languages.count > 1 {
            SubjectMenu { card(switchable: true) }
                .buttonStyle(.plain)
        } else {
            card(switchable: false)
        }
    }

    private func card(switchable: Bool) -> some View {
        HStack(spacing: 14) {
            Image(systemName: language.systemImage)
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(language.tint.gradient, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 3) {
                Text(language.name).font(.title2.weight(.semibold)).foregroundStyle(.primary)
                if let version = language.version {
                    Text(version).font(.subheadline).foregroundStyle(.secondary)
                }
                Text(switchable
                     ? "\(store.languages.count) subjects · tap to switch"
                     : "Introduction, cheat sheet, interview guide and deep dive")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if switchable {
                HStack(spacing: 4) {
                    Text("Switch")
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(language.tint)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(language.tint.opacity(0.15), in: Capsule())
                .fixedSize()
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

#if os(macOS)
/// The Mac's Subject menu in the menu bar, with ⌃⌘1, ⌃⌘2… for each subject.
struct SubjectCommands: Commands {
    let store: StudyStore

    var body: some Commands {
        CommandMenu("Subject") {
            ForEach(Array(store.languages.enumerated()), id: \.element.id) { index, language in
                Toggle(language.name, isOn: Binding(
                    get: { store.language?.id == language.id },
                    set: { if $0 { store.selectLanguage(language.id) } }))
                    .keyboardShortcut(index < 9
                        ? KeyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [.command, .control])
                        : nil)
            }
        }
    }
}
#endif
