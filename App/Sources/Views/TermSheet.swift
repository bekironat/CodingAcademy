import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI

/// A Key definitions term opened from a link in a lecture or from search: its definition,
/// example, and the lecture that teaches it.
struct TermSheet: View {
    let card: Flashcard
    /// Opens the lecture that defines the term (the sheet closes first).
    var openLecture: ((String) -> Void)?
    @Environment(StudyStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showTutor = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    BlockView(block: .heading(level: 2, content: card.term, anchor: ""))
                    ForEach(Array(card.definition.enumerated()), id: \.offset) { _, block in
                        BlockView(block: block)
                    }
                    if !card.example.isEmpty {
                        Text("Example")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                            .padding(.top, 4)
                        ForEach(Array(card.example.enumerated()), id: \.offset) { _, block in
                            ExpandableBlock(block: block)
                        }
                    }
                    if let unit = store.catalog.unit(card.unitID) {
                        HStack {
                            if let openLecture {
                                Button {
                                    dismiss()
                                    openLecture(unit.id)
                                } label: {
                                    Label("Open \(unit.label.isEmpty ? unit.title : unit.label)", systemImage: "graduationcap")
                                }
                                .buttonStyle(.bordered)
                            }
                            if TutorAvailability.isAvailable {
                                Button { showTutor = true } label: {
                                    Label("Ask Tutor", systemImage: "sparkles")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.top, 8)
                        Text("From \(unit.displayTitle)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(20)
                .frame(maxWidth: 700, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showTutor) {
                TutorView(topic: .term(card))
            }
        }
        .presentationDetents([.medium, .large])
    }
}
