#if os(macOS)
import StudyCore
import SwiftUI

/// Today on the Mac: a summary card across the top, then the day's plan beside a column of
/// skills, courses and news. A full-width list left most of a wide window empty, with each
/// lesson's title and minutes at opposite edges. In a narrow window it becomes one column.
extension TodayView {
    var dashboard: some View {
        let plan = store.todayPlan
        return GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summaryCard(plan, isWide: proxy.size.width >= 640)
                    if proxy.size.width >= 820 {
                        HStack(alignment: .top, spacing: 16) {
                            planColumn(plan)
                                .frame(maxWidth: .infinity)
                            sideColumn
                                .frame(width: min(400, max(300, proxy.size.width * 0.34)))
                        }
                    } else {
                        planColumn(plan)
                        sideColumn
                    }
                }
                .padding(20)
                .frame(maxWidth: 1320)
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func summaryCard(_ plan: DayPlan, isWide: Bool) -> some View {
        let next = plan.items.first { !store.isDone($0) }
        let layout = isWide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
        return layout {
            header(plan)
                .padding(.leading, 6) // the ring's stroke extends past its frame
            if let next, let unit = store.catalog.unit(next.unitID) {
                VStack(alignment: isWide ? .trailing : .leading, spacing: 8) {
                    VStack(alignment: isWide ? .trailing : .leading, spacing: 2) {
                        Text("Up next · \(next.minutes) min")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(unit.displayTitle)
                            .font(.headline)
                            .lineLimit(2)
                            .multilineTextAlignment(isWide ? .trailing : .leading)
                    }
                    Button {
                        navigator.push(UnitRoute(unitID: unit.id, review: next.kind == .review))
                    } label: {
                        Label(plan.doneCount == 0 ? "Start" : "Continue", systemImage: "play.fill")
                            .padding(.horizontal, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .frame(maxWidth: isWide ? 340 : nil, alignment: isWide ? .trailing : .leading)
            }
        }
        .dashboardCard()
    }

    @ViewBuilder
    private func planColumn(_ plan: DayPlan) -> some View {
        VStack(spacing: 16) {
            if plan.isComplete {
                completeBanner
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .dashboardCard()
            }
            ForEach(TrackKind.scheduled) { kind in
                planCard(kind.title, footer: footer(for: kind), items: plan.items(kind, .learn), tint: kind.tint)
            }
            planCard("Review", footer: reviewFooter, items: plan.items.filter { $0.kind == .review }, tint: .teal)
            planCard("Also Done Today", items: plan.extras, showMinutes: false)

            if store.catalog.tracks.isEmpty {
                contentMissing.dashboardCard()
            } else if plan.items.isEmpty {
                everythingStudied.dashboardCard()
            }
        }
    }

    @ViewBuilder
    private func planCard(_ title: String, footer: String? = nil, items: [PlanItem], tint: Color? = nil,
                          showMinutes: Bool = true) -> some View {
        if !items.isEmpty {
            DashboardCard(title: title,
                          detail: showMinutes ? formatMinutes(items.reduce(0) { $0 + $1.minutes }) : nil,
                          footer: footer) {
                ForEach(items) { item in
                    if item.id != items.first?.id { Divider().padding(.leading, 44) }
                    row(item, tint: tint ?? (item.kind == .review ? .teal : item.track.tint))
                }
            }
        }
    }

    private var sideColumn: some View {
        VStack(spacing: 16) {
            if !store.skills.isEmpty {
                Button { navigator.push(route: .skills) } label: {
                    HStack {
                        skillsLabel
                        Spacer(minLength: 8)
                        Chevron()
                    }
                    .dashboardCard()
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            let courses = store.activeCourses
            if !courses.isEmpty {
                DashboardCard(title: "Courses") {
                    ForEach(courses) { course in
                        if course.id != courses.first?.id { Divider() }
                        TodayCourseRow(course: course)
                    }
                }
            }
            DashboardNewsCard()
        }
    }
}

/// The newest items for today's subject. Links open in the default browser.
private struct DashboardNewsCard: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator
    @Environment(\.openURL) private var openURL
    private let news = NewsStore.shared

    var body: some View {
        if let language = store.language {
            let items = NewsDigest.top(news.items(for: language.id), count: 5)
            let unread = news.unreadCount(for: language.id)
            if !items.isEmpty {
                DashboardCard(title: "What's New in \(language.name)") {
                    ForEach(items) { item in
                        Button {
                            news.markRead(item)
                            openURL(item.link)
                        } label: {
                            NewsRow(item: item, unread: !news.isRead(item))
                                // One line for source and date; the title sets its own limit.
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .fixedSize(horizontal: false, vertical: true)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 38)
                    }
                    Button { navigator.push(route: .news(language.id)) } label: {
                        HStack {
                            Text(unread > 0 ? "All \(language.name) News · \(unread) new" : "All \(language.name) News")
                                .font(.subheadline)
                            Spacer(minLength: 8)
                            Chevron()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.tertiary)
    }
}

/// A titled card: the dashboard's version of a list section.
private struct DashboardCard<Content: View>: View {
    let title: String
    var detail: String?
    var footer: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let detail {
                    Text(detail)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 4)
            content
            if let footer, !footer.isEmpty {
                Text(footer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
        .dashboardCard()
    }
}

private extension View {
    func dashboardCard() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}
#endif
