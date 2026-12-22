import StudyCore
import SwiftUI

extension Coverage {
    var systemImage: String {
        switch self {
        case .covered: "checkmark.circle.fill"
        case .partly: "circle.lefthalf.filled"
        case .missed: "xmark.circle"
        }
    }

    var tint: Color {
        switch self {
        case .covered: .green
        case .partly: .orange
        case .missed: .red
        }
    }

    var title: String {
        switch self {
        case .covered: "Covered"
        case .partly: "Partly covered"
        case .missed: "Missed"
        }
    }
}

/// Which key points an answer covered, and the grade that suggests.
struct AnswerFeedbackView: View {
    let feedback: AnswerFeedback
    var speech: SpeechStats?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Feedback").font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase)
                Spacer()
                Label("Suggested: \(feedback.suggested.title)", systemImage: feedback.suggested.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(feedback.suggested.tint)
            }
            Text(feedback.reason)
                .font(.subheadline)
            ForEach(Array(feedback.points.enumerated()), id: \.offset) { _, result in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: result.coverage.systemImage)
                        .foregroundStyle(result.coverage.tint)
                        .accessibilityLabel(result.coverage.title)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(result.point.text)
                            if result.point.weight == .bonus {
                                Text("Bonus")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1)
                                    .background(.secondary.opacity(0.15), in: Capsule())
                            }
                        }
                        .font(.subheadline)
                        if let evidence = result.evidence, result.coverage != .missed {
                            Text("“\(evidence)”")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let speech, speech.words > 0 {
                Divider()
                HStack(spacing: 16) {
                    if let pace = speech.wordsPerMinute {
                        Label("\(pace) words/min", systemImage: "speedometer")
                    }
                    Label("\(speech.fillers) filler\(speech.fillers == 1 ? "" : "s")", systemImage: "waveform")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Text("Checked on this device against the key points of a good answer. You have the final say on the grade.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(feedback.suggested.tint.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(feedback.suggested.tint.opacity(0.25)))
    }
}

/// The answer box: type, or tap the microphone and speak.
struct AnswerInput: View {
    @Binding var text: String
    let dictation: AnswerDictation
    var hints: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Your answer")
                if text.isEmpty {
                    Text(dictation.isListening ? "Listening…" : "Type your answer, or tap the microphone and say it.")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            HStack {
                Button {
                    if dictation.isListening {
                        dictation.stop()
                    } else {
                        Task { await dictation.start(after: text, hints: hints) }
                    }
                } label: {
                    Label(dictation.isListening ? "Stop" : "Speak",
                          systemImage: dictation.isListening ? "stop.circle.fill" : "mic.fill")
                }
                .buttonStyle(.bordered)
                .tint(dictation.isListening ? .red : .accentColor)
                .disabled({ if case .unavailable = dictation.state { true } else { false } }())
                if dictation.isListening {
                    Image(systemName: "waveform")
                        .symbolEffect(.variableColor.iterative, isActive: true)
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                }
                Spacer()
                if !text.isEmpty {
                    Text("\(text.split(whereSeparator: \.isWhitespace).count) words")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if case .unavailable(let message) = dictation.state {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
