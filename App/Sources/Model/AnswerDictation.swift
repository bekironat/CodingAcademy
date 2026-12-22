import AVFoundation
import Foundation
import Observation
import Speech

/// Turns a spoken mock-interview answer into text, on the device only. Audio goes straight to the
/// recognizer and is never stored or sent anywhere; if this device can't recognize speech offline,
/// dictation is unavailable and you type instead.
@MainActor @Observable
final class AnswerDictation {
    enum State: Equatable {
        case idle
        case listening
        case unavailable(String)
    }

    private(set) var state = State.idle
    /// Seconds spent speaking in this answer, across every start and stop.
    private(set) var spokenSeconds: Double = 0
    /// Called with the full text so far: what was there before listening started plus what was heard.
    var onText: ((String) -> Void)?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var startedAt: Date?
    private var prefix = ""

    var isListening: Bool { state == .listening }

    /// Starts listening. `existing` is the answer typed so far; what you say is added after it.
    /// `hints` are words the recognizer should expect, such as the question's key terms.
    func start(after existing: String, hints: [String]) async {
        guard state != .listening else { return }
        guard let recognizer, recognizer.supportsOnDeviceRecognition else {
            state = .unavailable("Speech recognition on this device needs a network connection, so it's turned off. Type your answer instead.")
            return
        }
        guard await Self.requestSpeechPermission(), await AVAudioApplication.requestRecordPermission() else {
            state = .unavailable("Allow microphone and speech recognition in Settings to answer out loud.")
            return
        }
        do {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            #endif
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.requiresOnDeviceRecognition = true
            request.shouldReportPartialResults = true
            request.addsPunctuation = true
            request.contextualStrings = Array(hints.prefix(100))
            let engine = AVAudioEngine()
            try Self.installTap(on: engine.inputNode, request: request)
            engine.prepare()
            try engine.start()
            prefix = existing.isEmpty || existing.hasSuffix(" ") || existing.hasSuffix("\n") ? existing : existing + " "
            self.request = request
            self.engine = engine
            task = Self.recognize(request, with: recognizer, dictation: self)
            startedAt = .now
            state = .listening
        } catch {
            stop()
            state = .unavailable("The microphone couldn't start: \(error.localizedDescription)")
        }
    }

    func stop() {
        if let startedAt { spokenSeconds += Date.now.timeIntervalSince(startedAt) }
        startedAt = nil
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.finish()
        engine = nil
        request = nil
        task = nil
        if state == .listening { state = .idle }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }

    /// Clears the timing for a new question.
    func reset() {
        stop()
        spokenSeconds = 0
        if case .unavailable = state { return }
        state = .idle
    }

    private func heard(_ text: String, isFinal: Bool) {
        guard request != nil || isFinal else { return }
        onText?(prefix + text)
    }

    // These run off the main actor: the audio tap and the recognizer call back on their own threads.

    private nonisolated static func installTap(on input: AVAudioInputNode, request: SFSpeechAudioBufferRecognitionRequest) throws {
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { throw CocoaError(.featureUnsupported) }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    private nonisolated static func recognize(_ request: SFSpeechAudioBufferRecognitionRequest,
                                              with recognizer: SFSpeechRecognizer,
                                              dictation: AnswerDictation) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let failed = error != nil
            Task { @MainActor in
                if let text { dictation.heard(text, isFinal: isFinal) }
                if failed || isFinal, dictation.isListening { dictation.stop() }
            }
        }
    }

    private nonisolated static func requestSpeechPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }
}
