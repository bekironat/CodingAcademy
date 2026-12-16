import AVFoundation
import MarkdownCore
import MediaPlayer
import StudyCore
import SwiftUI
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Reads a lesson aloud with the device's own voices, block by block, so the reader can follow
/// along. Code blocks are described in a sentence by the on-device model when it's available,
/// otherwise announced and skipped. Keeps playing in the background, with Lock Screen controls.
@MainActor
@Observable
final class ListenController: NSObject {
    static let shared = ListenController()

    struct Item {
        var blockIndex: Int
        var block: MarkdownBlock
    }

    private(set) var unitID: String?
    private(set) var title = ""
    private(set) var isPlaying = false
    /// The block being read, for highlighting and following along.
    private(set) var currentBlock: Int?

    private let synthesizer = AVSpeechSynthesizer()
    private var items: [Item] = []
    private var position = 0
    /// Spoken descriptions of code blocks, by block index, made ahead of time.
    private var codeDescriptions: [Int: String] = [:]
    private var describing: Set<Int> = []
    private var preferences: Preferences?
    /// Utterances this controller started; finishing any other one (after Stop) is ignored.
    private var current: AVSpeechUtterance?

    override private init() {
        super.init()
        synthesizer.delegate = self
        configureRemoteCommands()
    }

    var isActive: Bool { unitID != nil }

    // MARK: Control

    func play(_ unit: StudyUnit, blocks: [(index: Int, block: MarkdownBlock)], from start: Int? = nil, preferences: Preferences) {
        stopSpeaking()
        self.preferences = preferences
        unitID = unit.id
        title = unit.displayTitle
        items = blocks.compactMap { Self.isSpoken($0.block) ? Item(blockIndex: $0.index, block: $0.block) : nil }
        codeDescriptions = [:]
        describing = []
        position = start.flatMap { s in items.firstIndex { $0.blockIndex >= s } } ?? 0
        activateAudio()
        isPlaying = true
        speakCurrent()
    }

    func togglePause() {
        if isPlaying { pause() } else { resume() }
    }

    func pause() {
        guard isPlaying else { return }
        isPlaying = false
        synthesizer.pauseSpeaking(at: .word)
        updateNowPlaying()
    }

    func resume() {
        guard isActive else { return }
        isPlaying = true
        if synthesizer.isPaused { synthesizer.continueSpeaking() } else { speakCurrent() }
        updateNowPlaying()
    }

    /// Moves to the next or previous block; `bySection` jumps to the next or previous heading.
    func skip(_ step: Int, bySection: Bool = false) {
        guard isActive, !items.isEmpty else { return }
        var target = position + step
        if bySection {
            target = position
            repeat { target += step } while target > 0 && target < items.count && !Self.isHeading(items[target].block)
        }
        position = min(max(target, 0), items.count - 1)
        stopSpeaking()
        if isPlaying { speakCurrent() } else { currentBlock = items[position].blockIndex }
    }

    func stop() {
        stopSpeaking()
        unitID = nil
        currentBlock = nil
        isPlaying = false
        items = []
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    /// Restarts the current block with new settings (voice, rate).
    func applySettings() {
        guard isActive else { return }
        stopSpeaking()
        if isPlaying { speakCurrent() }
    }

    private func stopSpeaking() {
        current = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: Speaking

    private func speakCurrent() {
        guard position < items.count else { finish(); return }
        let item = items[position]
        currentBlock = item.blockIndex
        prepareCodeDescriptions()
        let utterance = AVSpeechUtterance(string: spokenText(for: item))
        utterance.voice = Self.voice(preferred: preferences?.voiceIdentifier)
        let rate = AVSpeechUtteranceDefaultSpeechRate * Float(preferences?.speechRate ?? 1)
        utterance.rate = min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        if Self.isHeading(item.block) {
            utterance.preUtteranceDelay = 0.25
            utterance.postUtteranceDelay = 0.35
        } else {
            utterance.postUtteranceDelay = 0.12
        }
        current = utterance
        synthesizer.speak(utterance)
        updateNowPlaying()
    }

    private func didFinish(_ utterance: AVSpeechUtterance) {
        guard utterance === current, isPlaying else { return }
        position += 1
        speakCurrent()
    }

    private func finish() {
        isPlaying = false
        currentBlock = nil
        updateNowPlaying()
    }

    private func spokenText(for item: Item) -> String {
        switch item.block {
        case .codeBlock(let language, _):
            if language == nil || language == "text" { return "A diagram. Look at the screen for this one." }
            return codeDescriptions[item.blockIndex].map { "Code example. \($0)" } ?? "A code example."
        case .table(let table):
            let header = table.header.map(\.plainText).joined(separator: ", ")
            let rows = table.rows.map { $0.map(\.plainText).joined(separator: ", ") }.joined(separator: ". ")
            return "A table with columns \(header). \(rows)"
        default:
            return Self.clean(item.block.plainText)
        }
    }

    /// Text that reads better aloud: no Markdown leftovers or long runs of symbols.
    static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "→", with: " to ")
            .replacingOccurrences(of: "×", with: " times ")
            .replacingOccurrences(of: "≤", with: " at most ")
            .replacingOccurrences(of: "≥", with: " at least ")
            .replacingOccurrences(of: "…", with: ", ")
    }

    static func isSpoken(_ block: MarkdownBlock) -> Bool {
        switch block {
        case .thematicBreak, .html, .frontMatter: false
        default: !block.plainText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isCode(block)
        }
    }

    static func isHeading(_ block: MarkdownBlock) -> Bool {
        if case .heading = block { true } else { false }
    }

    static func isCode(_ block: MarkdownBlock) -> Bool {
        if case .codeBlock = block { true } else { false }
    }

    /// Asks the on-device model, ahead of time, for a one-sentence description of the next few
    /// code blocks, so they're ready when reading reaches them.
    private func prepareCodeDescriptions() {
        #if canImport(FoundationModels)
        guard preferences?.describeCodeAloud ?? true, TutorAvailability.isAvailable else { return }
        guard #available(iOS 26.0, macOS 26.0, *) else { return }
        let upcoming = items[position...].prefix(6).filter {
            if case .codeBlock(let language, _) = $0.block { return language != nil && language != "text" }
            return false
        }
        for item in upcoming where codeDescriptions[item.blockIndex] == nil && !describing.contains(item.blockIndex) {
            guard case .codeBlock(let language, let code) = item.block else { continue }
            describing.insert(item.blockIndex)
            let index = item.blockIndex
            let unit = unitID
            Task {
                let description = await Self.describe(code: code, language: language ?? "source")
                guard self.unitID == unit else { return }
                self.describing.remove(index)
                if let description { self.codeDescriptions[index] = description }
            }
        }
        #endif
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, macOS 26.0, *)
    private static func describe(code: String, language: String) async -> String? {
        let session = LanguageModelSession(instructions: """
            You describe code for someone listening, not reading. In one or two short spoken \
            sentences, say what the code does and the idea it shows. Don't read code aloud, don't \
            spell symbols, don't use Markdown.
            """)
        let prompt = "Describe this \(language) code:\n\n\(code.prefix(3_000))"
        return try? await session.respond(to: prompt).content
    }
    #endif

    // MARK: Voices

    /// Installed English voices, best first. Siri's own voices aren't offered to apps; Premium
    /// and Enhanced voices can be downloaded in Settings › Accessibility › Spoken Content.
    static var voices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") && !$0.voiceTraits.contains(.isNoveltyVoice) }
            .sorted { a, b in
                if a.quality != b.quality { return a.quality.rawValue > b.quality.rawValue }
                let preferred = Locale.current.identifier.replacingOccurrences(of: "_", with: "-")
                if (a.language == preferred) != (b.language == preferred) { return a.language == preferred }
                return a.name < b.name
            }
    }

    static func voice(preferred identifier: String?) -> AVSpeechSynthesisVoice? {
        if let identifier, let voice = AVSpeechSynthesisVoice(identifier: identifier) { return voice }
        return voices.first ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    // MARK: System integration

    private func activateAudio() {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        #endif
    }

    private func updateNowPlaying() {
        guard isActive else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: "Coding Academy",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if !items.isEmpty {
            info[MPNowPlayingInfoPropertyChapterNumber] = position
            info[MPNowPlayingInfoPropertyChapterCount] = items.count
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { _ in
            MainActor.assumeIsolated { ListenController.shared.resume() }
            return .success
        }
        center.pauseCommand.addTarget { _ in
            MainActor.assumeIsolated { ListenController.shared.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { _ in
            MainActor.assumeIsolated { ListenController.shared.togglePause() }
            return .success
        }
        center.nextTrackCommand.addTarget { _ in
            MainActor.assumeIsolated { ListenController.shared.skip(1, bySection: true) }
            return .success
        }
        center.previousTrackCommand.addTarget { _ in
            MainActor.assumeIsolated { ListenController.shared.skip(-1, bySection: true) }
            return .success
        }
    }
}

extension ListenController: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard let current = ListenController.shared.current, ObjectIdentifier(current) == id else { return }
            ListenController.shared.didFinish(current)
        }
    }
}
