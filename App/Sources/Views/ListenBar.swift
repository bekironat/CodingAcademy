import StudyCore
import SwiftUI

/// Controls for Listen mode, pinned to the bottom of the lesson being read aloud.
struct ListenBar: View {
    let unit: StudyUnit
    @Environment(Preferences.self) private var preferences
    private let listener = ListenController.shared

    private static let rates: [Double] = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]

    var body: some View {
        HStack(spacing: 18) {
            Button { listener.skip(-1, bySection: true) } label: {
                Image(systemName: "backward.end.fill")
            }
            .accessibilityLabel("Previous Section")
            Button { listener.skip(-1) } label: {
                Image(systemName: "gobackward")
            }
            .accessibilityLabel("Previous Paragraph")
            Button { listener.togglePause() } label: {
                Image(systemName: listener.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.largeTitle)
            }
            .accessibilityLabel(listener.isPlaying ? "Pause" : "Play")
            Button { listener.skip(1) } label: {
                Image(systemName: "goforward")
            }
            .accessibilityLabel("Next Paragraph")
            Button { listener.skip(1, bySection: true) } label: {
                Image(systemName: "forward.end.fill")
            }
            .accessibilityLabel("Next Section")
            Menu {
                Picker("Speed", selection: Binding(get: { preferences.speechRate }, set: {
                    preferences.speechRate = $0
                    listener.applySettings()
                })) {
                    ForEach(Self.rates, id: \.self) { rate in
                        Text(rate == 1 ? "Normal" : "\(rate.formatted())×").tag(rate)
                    }
                }
            } label: {
                Text(preferences.speechRate == 1 ? "1×" : "\(preferences.speechRate.formatted())×")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .frame(minWidth: 38)
            }
            .accessibilityLabel("Speed")
            Button { listener.stop() } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Stop Listening")
        }
        .font(.title3)
        .buttonStyle(.borderless)
        .tint(unit.track.tint)
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}
