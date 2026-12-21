import AVFoundation
import StudyCore
import SwiftUI

struct SettingsView: View {
    @Environment(StudyStore.self) private var store
    @Environment(Preferences.self) private var preferences
    @State private var confirmReset = false
    @State private var notificationsDenied = false
    @State private var confirmDownload = false
    @State private var confirmMajor: ContentCatalog.Entry?
    private let pack = OfflinePack.shared
    private let updater = ContentUpdater.shared

    var body: some View {
        @Bindable var preferences = preferences
        let plan = preferences.plan
        Form {
            Section {
                Stepper(value: $preferences.plan.dailyMinutes, in: 15...240, step: 15) {
                    LabeledContent("Daily goal", value: formatMinutes(plan.dailyMinutes))
                }
                if store.languages.count > 1 {
                    Picker("Study", selection: $preferences.plan.language) {
                        ForEach(store.subjectGroups) { group in
                            Section(group.category.title) {
                                ForEach(group.subjects) { language in
                                    Text(language.name).tag(language.id)
                                }
                            }
                        }
                    }
                }
                Toggle("Finish the introduction first", isOn: $preferences.plan.introFirst)
                ForEach(TrackKind.scheduled) { kind in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Label(kind.title, systemImage: kind.systemImage)
                            Spacer()
                            Text(formatMinutes(plan.budget(for: kind)))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: Binding(get: { plan.weight(for: kind) },
                                              set: { preferences.plan.setWeight($0, for: kind) }),
                               in: 0...1, step: 0.05)
                            .tint(kind.tint)
                    }
                }
                Stepper(value: $preferences.plan.streakMinimumMinutes, in: 5...60, step: 5) {
                    LabeledContent("Keeps the streak", value: formatMinutes(plan.streakMinimumMinutes))
                }
                Toggle("Spaced reviews", isOn: $preferences.plan.reviewsEnabled)
                if plan.reviewsEnabled {
                    Stepper(value: $preferences.plan.reviewMinutes, in: 5...30, step: 5) {
                        LabeledContent("Review time", value: formatMinutes(plan.reviewMinutes))
                    }
                }
            } header: {
                Text("Daily Plan")
            } footer: {
                Text("The sliders set how new-material time is shared between tracks once the introduction is done (or always, if \"Finish the introduction first\" is off). A finished track hands its time to the others. Review time is used only when reviews are due: interview sections, and deep-dive lectures you graded Partly or Missed. \"Keeps the streak\" is how much study counts as a day on your streak when you don't finish the whole plan. Plan settings sync with iCloud, and changes apply to today's plan right away.")
            }

            Section {
                Toggle("Daily reminder", isOn: $preferences.remindersEnabled)
                if preferences.remindersEnabled {
                    DatePicker("Time", selection: $preferences.reminderTime, displayedComponents: .hourAndMinute)
                    Toggle("Streak reminder", isOn: $preferences.streakReminderEnabled)
                    if preferences.streakReminderEnabled {
                        DatePicker("Streak reminder time", selection: $preferences.streakReminderTime, displayedComponents: .hourAndMinute)
                    }
                }
                if notificationsDenied {
                    Text("Notifications are turned off for Coding Academy in System Settings.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } header: {
                Text("Reminders")
            } footer: {
                Text("You're reminded only on days when your goal isn't done yet. The streak reminder comes in the evening, only if you haven't studied enough to keep your streak that day.")
            }
            .onChange(of: preferences.remindersEnabled) { _, enabled in
                guard enabled else { notificationsDenied = false; return }
                Task {
                    let granted = await Reminders.requestAuthorization()
                    notificationsDenied = !granted
                    store.refresh()
                }
            }

            Section("Reading") {
                #if os(iOS)
                LabeledContent("Text size") {
                    HStack(spacing: 16) {
                        Button { preferences.decreaseText() } label: { Image(systemName: "textformat.size.smaller") }
                        Button { preferences.increaseText() } label: { Image(systemName: "textformat.size.larger") }
                    }
                    .buttonStyle(.borderless)
                }
                #endif
                Toggle("Wrap code", isOn: $preferences.wrapCode)
                Toggle("Line numbers in code", isOn: $preferences.showLineNumbers)
            }

            Section {
                Picker("Voice", selection: $preferences.voiceIdentifier) {
                    Text("Best Available").tag(String?.none)
                    ForEach(ListenController.voices, id: \.identifier) { voice in
                        Text(Self.voiceName(voice)).tag(Optional(voice.identifier))
                    }
                }
                Toggle("Describe code aloud", isOn: $preferences.describeCodeAloud)
                    .disabled(!TutorAvailability.isAvailable)
            } header: {
                Text("Listen")
            } footer: {
                Text("Lessons are read with the device's own voices; Siri's voices aren't available to apps. For a more natural voice, download a Premium or Enhanced voice in Settings › Accessibility › Spoken Content › Voices. With Apple Intelligence on, code examples are described in a sentence instead of skipped.")
            }

            contentUpdatesSection

            offlineSection

            Section {
                LabeledContent("iCloud", value: Persistence.iCloudAvailable ? "Signed in" : "Not signed in")
            } header: {
                Text("Sync")
            } footer: {
                Text("Your progress is stored with SwiftData and synced through your private iCloud database when iCloud is available.")
            }

            ForEach(store.languages) { language in
                Section("Content · \(language.name)") {
                    ForEach(language.trackList) { track in
                        let catalog = store.catalog[track]
                        LabeledContent(store.title(of: track), value: track.kind.isScheduled
                                       ? "\(catalog.studyUnits.count) \(track.kind.unitNoun) · \(formatMinutes(catalog.totalMinutes))"
                                       : "\(catalog.units.count) sections")
                    }
                }
            }

            Section {
                Button("Reset All Progress…", role: .destructive) { confirmReset = true }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
        .confirmationDialog("Download \(pack.urls.count) reference documents?", isPresented: $confirmDownload, titleVisibility: .visible) {
            Button("Download") { pack.download() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("These are the Markdown documents on the web that lessons link to, such as READMEs and documentation pages on GitHub. They open from this device when you're offline.")
        }
        .confirmationDialog("Install \(confirmMajor?.name ?? "") \(confirmMajor?.version ?? "")?",
                            isPresented: Binding(get: { confirmMajor != nil }, set: { if !$0 { confirmMajor = nil } }),
                            titleVisibility: .visible, presenting: confirmMajor) { entry in
            Button("Install Update") { Task { await updater.install(entry) } }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("This is a big update that reorganizes lessons. Progress on lessons that moved or were removed may reset. You can revert it afterwards.")
        }
        .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset Progress", role: .destructive) { store.resetAllProgress() }
        } message: {
            Text("This removes every studied and reviewed mark and every grade on all your devices. It can't be undone.")
        }
    }

    private var contentUpdatesSection: some View {
        @Bindable var updater = updater
        return Section {
            Toggle("Update Automatically", isOn: $updater.autoUpdate)
            ForEach(updater.statuses(for: store.manifest)) { status in
                contentRow(status)
            }
            HStack {
                Button(updater.isChecking ? "Checking…" : "Check for Updates") {
                    Task { await updater.check(manifest: store.manifest, userInitiated: true) }
                }
                .disabled(updater.isChecking)
                Spacer()
                if let checked = updater.lastChecked {
                    Text("Checked \(checked, format: .relative(presentation: .named))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if let message = updater.errorMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        } header: {
            Text("Content Updates")
        } footer: {
            Text("Lessons are updated from GitHub without a new app version. With automatic updates on, small updates download on Wi-Fi and apply the next time you open the app. Big updates that reorganize lessons always ask first.")
        }
    }

    private func contentRow(_ status: ContentUpdater.SubjectStatus) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(status.name)
                Spacer()
                Text(status.current.map { "Version \($0)" } ?? "—")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if status.appliesOnNextLaunch, let installed = status.installed {
                Text("Version \(installed) is ready and applies the next time you open the app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let kind = status.update, let entry = status.available {
                if !entry.changes.isEmpty {
                    Text(entry.changes.prefix(3).map { "• " + $0 }.joined(separator: "\n"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    if updater.installing.contains(status.id) {
                        ProgressView().controlSize(.small)
                        Text("Updating…").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Button("Update to \(entry.version)") {
                            if kind == .major { confirmMajor = entry } else { Task { await updater.install(entry) } }
                        }
                        .buttonStyle(.borderless)
                        Text(entry.bytes.formatted(.byteCount(style: .file)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if status.canRevert, !updater.installing.contains(status.id) {
                Button("Revert to Previous Version", role: .destructive) {
                    Task { await updater.revert(status.id) }
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }
        }
    }

    private var offlineSection: some View {
        Section {
            LabeledContent("Saved", value: "\(pack.savedCount) of \(pack.urls.count)"
                           + (pack.savedBytes > 0 ? " · " + pack.savedBytes.formatted(.byteCount(style: .file)) : ""))
            if let progress = pack.progress {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: Double(progress.done), total: Double(max(progress.total, 1)))
                    Text("Downloading \(progress.done) of \(progress.total)…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Button("Stop Download", role: .cancel) { pack.cancel() }
            } else {
                Button(pack.savedCount == 0 ? "Download References…" : "Download Again…") { confirmDownload = true }
                    .disabled(pack.urls.isEmpty)
                if pack.savedCount > 0 {
                    Button("Remove Downloads", role: .destructive) { pack.removeAll() }
                }
            }
            if !pack.failed.isEmpty, !pack.isDownloading {
                Text("\(pack.failed.count) couldn't be downloaded. Check your connection and try again.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        } header: {
            Text("Offline Reading")
        } footer: {
            Text(pack.urls.isEmpty
                 ? "Lessons don't link to any Markdown documents on the web yet."
                 : "Lessons in every subject link to \(pack.urls.count) Markdown documents on the web. Download them to read them without a connection. Nothing is downloaded until you ask.")
        }
    }

    private static func voiceName(_ voice: AVSpeechSynthesisVoice) -> String {
        let quality = switch voice.quality {
        case .premium: " (Premium)"
        case .enhanced: " (Enhanced)"
        default: ""
        }
        let region = Locale.current.localizedString(forIdentifier: voice.language) ?? voice.language
        return "\(voice.name)\(quality) · \(region)"
    }
}
