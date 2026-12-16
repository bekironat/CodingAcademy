import MarkdownCore
import MarkdownRendering
import StudyCore
import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

/// What the tutor is asked about: a whole section, or one Key definitions term.
enum TutorTopic {
    case unit(StudyUnit, text: String)
    case term(Flashcard)

    var title: String {
        switch self {
        case .unit(let unit, _): unit.displayTitle
        case .term(let card): card.termText
        }
    }

    var suggestions: [String] {
        switch self {
        case .unit:
            ["Explain this section more simply", "Give me another example", "Quiz me with three questions",
             "What are the key points to remember?"]
        case .term(let card):
            ["Explain “\(card.termText)” in plain words", "Show me another example",
             "What is it often confused with?", "Ask me a question about it"]
        }
    }

    /// The ID of the language the topic belongs to: `rust`.
    var languageID: String {
        switch self {
        case .unit(let unit, _): unit.track.language
        case .term(let card): String(card.unitID.split(separator: "/").first ?? "")
        }
    }

    /// The material the model answers from, trimmed to `limit` characters.
    func material(limit: Int) -> String {
        switch self {
        case .unit(let unit, let text):
            "Section: \(unit.displayTitle)\n\n" + String(text.prefix(limit))
        case .term(let card):
            "Term: \(card.termText)\n\nDefinition:\n"
                + card.definition.map(\.plainText).joined(separator: "\n")
                + "\n\nExample:\n" + card.example.map(\.plainText).joined(separator: "\n")
        }
    }
}

/// Whether Apple's on-device model can be used here, and if not, why.
enum TutorAvailability {
    static var isAvailable: Bool { unavailableReason == nil }

    static var unavailableReason: String? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return nil
            case .unavailable(.deviceNotEligible): return "This device doesn't support Apple Intelligence."
            case .unavailable(.appleIntelligenceNotEnabled): return "Turn on Apple Intelligence in Settings to use the tutor."
            case .unavailable(.modelNotReady): return "The on-device model is still downloading. Try again in a little while."
            case .unavailable: return "The on-device model isn't available right now."
            }
        }
        #endif
        return "The tutor needs iOS 26 or macOS 26 with Apple Intelligence."
    }
}

/// A short conversation with Apple's on-device model about a section or a term. Nothing leaves
/// the device.
struct TutorView: View {
    let topic: TutorTopic
    @Environment(StudyStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                #if canImport(FoundationModels)
                if #available(iOS 26.0, macOS 26.0, *), TutorAvailability.isAvailable {
                    TutorChat(topic: topic, subject: store.manifest.language(topic.languageID)?.name ?? "programming")
                } else {
                    unavailable
                }
                #else
                unavailable
                #endif
            }
            .navigationTitle("Tutor")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 600)
        #endif
    }

    private var unavailable: some View {
        ContentUnavailableView("Tutor Unavailable", systemImage: "sparkles",
                               description: Text(TutorAvailability.unavailableReason ?? ""))
    }
}

#if canImport(FoundationModels)
@available(iOS 26.0, macOS 26.0, *)
@MainActor
@Observable
final class TutorConversation {
    struct Message: Identifiable {
        let id = UUID()
        var fromUser: Bool
        var text: String
    }

    private(set) var messages: [Message] = []
    private(set) var isResponding = false
    private var session: LanguageModelSession
    private let topic: TutorTopic
    /// The language's display name: "C#".
    private let subject: String

    init(topic: TutorTopic, subject: String) {
        self.topic = topic
        self.subject = subject
        session = Self.makeSession(topic, subject: subject, limit: Self.materialLimit)
        session.prewarm()
    }

    /// Characters of lesson text that fit alongside the instructions and a few exchanges.
    static var materialLimit: Int {
        let tokens = SystemLanguageModel.default.contextSize
        return max(2_000, min(24_000, (tokens - 1_800) * 3))
    }

    static func makeSession(_ topic: TutorTopic, subject: String, limit: Int) -> LanguageModelSession {
        LanguageModelSession(instructions: """
            You are a patient tutor helping someone learn \(subject) from a course.
            Answer from the course material below. If the material doesn't cover something, say so \
            briefly, then answer from general \(subject) knowledge and say that you did.
            Keep answers short: at most about 150 words unless asked for more. Prefer plain words \
            and one small example. Put code in Markdown code blocks marked \(topic.languageID).
            When asked to quiz, ask one question at a time and wait for the answer before giving feedback.

            \(topic.material(limit: limit))
            """)
    }

    func send(_ prompt: String) async {
        let prompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isResponding else { return }
        messages.append(Message(fromUser: true, text: prompt))
        messages.append(Message(fromUser: false, text: ""))
        let index = messages.count - 1
        isResponding = true
        defer { isResponding = false }
        do {
            try await stream(prompt, into: index)
        } catch let error as LanguageModelSession.GenerationError {
            if case .exceededContextWindowSize = error {
                // Start over with less material and only this question.
                session = Self.makeSession(topic, subject: subject, limit: Self.materialLimit / 2)
                messages[index].text = ""
                do {
                    try await stream(prompt, into: index)
                } catch {
                    messages[index].text = "The conversation got too long for the on-device model. Close the tutor and open it again to start fresh."
                }
            } else if case .guardrailViolation = error {
                messages[index].text = "The on-device model declined to answer that. Try asking in a different way."
            } else {
                messages[index].text = "Something went wrong: \(error.localizedDescription)"
            }
        } catch {
            messages[index].text = "Something went wrong: \(error.localizedDescription)"
        }
    }

    private func stream(_ prompt: String, into index: Int) async throws {
        for try await snapshot in session.streamResponse(to: prompt) {
            messages[index].text = snapshot.content
        }
    }
}

@available(iOS 26.0, macOS 26.0, *)
private struct TutorChat: View {
    let topic: TutorTopic
    @State private var conversation: TutorConversation
    @State private var draft = ""
    @FocusState private var isTyping: Bool

    init(topic: TutorTopic, subject: String) {
        self.topic = topic
        _conversation = State(initialValue: TutorConversation(topic: topic, subject: subject))
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Label("Answers come from Apple's on-device model, based on “\(topic.title)”. They can be wrong: check them against the lesson.",
                          systemImage: "sparkles")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if conversation.messages.isEmpty {
                        suggestions
                    }
                    ForEach(conversation.messages) { message in
                        bubble(message).id(message.id)
                    }
                    if !conversation.messages.isEmpty, !conversation.isResponding {
                        suggestions
                    }
                }
                .padding()
                .frame(maxWidth: 760, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .onChange(of: conversation.messages.last?.text) { _, _ in
                if let last = conversation.messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
            }
        }
        .safeAreaInset(edge: .bottom) { input }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(topic.suggestions, id: \.self) { suggestion in
                Button {
                    Task { await conversation.send(suggestion) }
                } label: {
                    Label(suggestion, systemImage: "text.bubble")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(conversation.isResponding)
            }
        }
    }

    @ViewBuilder
    private func bubble(_ message: TutorConversation.Message) -> some View {
        if message.fromUser {
            Text(message.text)
                .padding(10)
                .background(Color.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                .frame(maxWidth: .infinity, alignment: .trailing)
        } else if message.text.isEmpty {
            ProgressView().padding(.vertical, 6)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(MarkdownParser.parse(message.text).blocks.enumerated()), id: \.offset) { _, block in
                    ExpandableBlock(block: block)
                }
            }
        }
    }

    private var input: some View {
        HStack(spacing: 10) {
            TextField("Ask about this…", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)
                .focused($isTyping)
                .onSubmit(send)
            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill").font(.title2)
            }
            .buttonStyle(.borderless)
            .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty || conversation.isResponding)
            .accessibilityLabel("Send")
        }
        .padding()
        .background(.bar)
    }

    private func send() {
        let text = draft
        draft = ""
        Task { await conversation.send(text) }
    }
}
#endif
