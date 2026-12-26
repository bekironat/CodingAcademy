import StudyCore
import SwiftUI
#if os(iOS)
import SafariServices
#endif

extension NewsItem.Kind {
    var title: String {
        switch self {
        case .release: "Releases"
        case .post: "Official"
        case .community: "Community"
        }
    }

    var systemImage: String {
        switch self {
        case .release: "shippingbox.fill"
        case .post: "newspaper.fill"
        case .community: "person.2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .release: .green
        case .post: .blue
        case .community: .orange
        }
    }
}

/// Opens news links in an in-app browser on iPhone and iPad, and in the default browser on the Mac.
private struct NewsLinkModifier: ViewModifier {
    @Binding var url: URL?
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        #if os(iOS)
        content.sheet(item: $url) { url in
            SafariView(url: url).ignoresSafeArea()
        }
        #else
        content.onChange(of: url) { _, newValue in
            if let newValue { openURL(newValue) }
            url = nil
        }
        #endif
    }
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

#if os(iOS)
private struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
#endif

/// One news item as a row: kind, title, source and date, and a dot until you open it.
struct NewsRow: View {
    let item: NewsItem
    var showExcerpt = false
    var unread: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.kind.systemImage)
                .font(.caption)
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(item.kind.tint.gradient, in: RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(unread ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(showExcerpt ? 3 : 2)
                    .truncationMode(.tail)
                if showExcerpt, !item.excerpt.isEmpty {
                    Text(item.excerpt)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                Text("\(item.source) · \(item.date.formatted(.relative(presentation: .named)))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if unread {
                Circle().fill(.tint).frame(width: 8, height: 8).padding(.top, 6)
                    .accessibilityLabel("New")
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The News section on Today: the newest items for today's subject, with a recent release first.
struct TodayNewsSection: View {
    @Environment(StudyStore.self) private var store
    @State private var opened: URL?
    private let news = NewsStore.shared

    var body: some View {
        if let language = store.language {
            let items = NewsDigest.top(news.items(for: language.id), count: 3)
            if !items.isEmpty {
                Section {
                    ForEach(items) { item in
                        Button {
                            news.markRead(item)
                            opened = item.link
                        } label: {
                            NewsRow(item: item, unread: !news.isRead(item))
                        }
                        .buttonStyle(.plain)
                    }
                    NavigationLink(value: AppRoute.news(language.id)) {
                        let unread = news.unreadCount(for: language.id)
                        Label(unread > 0 ? "All \(language.name) News · \(unread) new" : "All \(language.name) News",
                              systemImage: "newspaper")
                            .font(.subheadline)
                    }
                } header: {
                    Text("What's New in \(language.name)")
                }
                .modifier(NewsLinkModifier(url: $opened))
            }
        }
    }
}

/// Every news item for one subject (or all of them), filtered by kind.
struct NewsView: View {
    @Environment(StudyStore.self) private var store
    @State private var selected: String?
    @State private var kind: NewsItem.Kind?
    @State private var opened: URL?
    private let news = NewsStore.shared

    init(subject: String?) {
        _selected = State(initialValue: subject)
    }

    private var items: [NewsItem] {
        let ids = selected.map { [$0] } ?? store.languages.map(\.id)
        return ids.flatMap(news.items(for:))
            .filter { kind == nil || $0.kind == kind }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        List {
            Section {
                Picker("Show", selection: $kind) {
                    Text("All").tag(NewsItem.Kind?.none)
                    ForEach(NewsItem.Kind.allCases, id: \.self) { kind in
                        Text(kind.title).tag(Optional(kind))
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }
            if items.isEmpty {
                ContentUnavailableView(
                    news.loading.isEmpty ? "No News Yet" : "Loading News…",
                    systemImage: "newspaper",
                    description: Text(news.failed.isEmpty
                        ? "News from the official blogs, release pages and well-known community sites appears here once a day."
                        : "The news couldn't be loaded. Check your connection and pull to refresh."))
            } else {
                Section {
                    ForEach(items) { item in
                        Button {
                            news.markRead(item)
                            opened = item.link
                        } label: {
                            NewsRow(item: item, showExcerpt: true, unread: !news.isRead(item))
                        }
                        .buttonStyle(.plain)
                    }
                } footer: {
                    Text("Collected once a day from each subject's official blog and releases and a few well-known community sites. Articles open on their own sites.")
                }
            }
        }
        .navigationTitle(selected.flatMap { store.manifest.language($0)?.name }.map { "\($0) News" } ?? "News")
        .toolbar {
            ToolbarItem {
                Menu {
                    Picker("Subject", selection: $selected) {
                        Text("All Subjects").tag(String?.none)
                        ForEach(store.languages) { language in
                            Text(language.name).tag(Optional(language.id))
                        }
                    }
                } label: {
                    Label("Subject", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
        .refreshable { await news.refresh(store.languages.map(\.id), force: true) }
        .task {
            await news.refresh(store.languages.map(\.id))
        }
        .onDisappear {
            for id in (selected.map { [$0] } ?? store.languages.map(\.id)) { news.markAllSeen(id) }
        }
        .modifier(NewsLinkModifier(url: $opened))
    }
}
