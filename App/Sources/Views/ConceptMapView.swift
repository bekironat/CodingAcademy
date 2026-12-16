import StudyCore
import SwiftUI

extension Mastery {
    var tint: Color {
        switch self {
        case .notStudied: .gray
        case .needsWork: .orange
        case .learned: .blue
        case .solid: .green
        }
    }

    var systemImage: String {
        switch self {
        case .notStudied: "circle.dashed"
        case .needsWork: "exclamationmark.circle.fill"
        case .learned: "checkmark.circle"
        case .solid: "checkmark.seal.fill"
        }
    }
}

/// Every Deep Dive lecture of the current language by phase, coloured by how well you know it. Select one to see what it
/// builds on and what builds on it.
struct ConceptMapView: View {
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator
    @State private var selected: String?

    var body: some View {
        let track = store.track(.deepDive)
        let groups = track.map { store.catalog[$0].groups } ?? []
        let prerequisites = Set(selected.map { store.prerequisites(of: $0).map(\.unitID) } ?? [])
        let dependents = Set(selected.map { store.dependents(of: $0).map(\.unitID) } ?? [])
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                legend
                if let selected, let unit = store.catalog.unit(selected) {
                    detail(unit)
                } else {
                    Text("Select a lecture to see what it builds on (orange outline) and what builds on it (blue outline).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(groups) { group in
                    let units = group.unitIDs.compactMap { store.catalog.unit($0) }.filter { !$0.isReference }
                    if !units.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text([group.label, group.title].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.headline)
                            FlowLayout(spacing: 8) {
                                ForEach(units) { unit in
                                    chip(unit, isSelected: unit.id == selected,
                                         isPrerequisite: prerequisites.contains(unit.id),
                                         isDependent: dependents.contains(unit.id))
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(store.language.map { "Concept Map · \($0.name)" } ?? "Concept Map")
    }

    private var legend: some View {
        HStack(spacing: 14) {
            ForEach(Mastery.allCases, id: \.self) { mastery in
                Label(mastery.title, systemImage: mastery.systemImage)
                    .foregroundStyle(mastery.tint)
            }
        }
        .font(.caption.weight(.medium))
        .labelStyle(.titleAndIcon)
    }

    private func chip(_ unit: StudyUnit, isSelected: Bool, isPrerequisite: Bool, isDependent: Bool) -> some View {
        let mastery = store.mastery(unit.id)
        let outline: Color? = isSelected ? .primary : isPrerequisite ? .orange : isDependent ? .blue : nil
        return Button {
            withAnimation(.snappy) { selected = isSelected ? nil : unit.id }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: mastery.systemImage)
                Text(unit.label.isEmpty ? unit.title : unit.label.replacingOccurrences(of: "Week ", with: "W").replacingOccurrences(of: "Lecture ", with: "L"))
                    .lineLimit(1)
                    .monospacedDigit()
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .foregroundStyle(mastery.tint)
            .background(mastery.tint.opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(outline ?? .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(unit.displayTitle), \(mastery.title)")
        .help(unit.displayTitle)
    }

    private func detail(_ unit: StudyUnit) -> some View {
        let mastery = store.mastery(unit.id)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(unit.displayTitle).font(.title3.weight(.bold))
                Spacer()
                Label(mastery.title, systemImage: mastery.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(mastery.tint)
            }
            PrerequisiteChips(title: "Builds on", links: store.prerequisites(of: unit.id))
            PrerequisiteChips(title: "Leads to", links: store.dependents(of: unit.id))
            Button {
                navigator.push(UnitRoute(unitID: unit.id))
            } label: {
                Label("Open \(unit.label)", systemImage: "book")
            }
            .buttonStyle(.borderedProminent)
            .tint(unit.track.tint)
        }
        .padding(16)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
    }
}

/// A row of lecture chips (Lecture 01 ✓) that open their lecture.
struct PrerequisiteChips: View {
    let title: String
    let links: [ConceptGraph.Link]
    @Environment(StudyStore.self) private var store
    @Environment(\.unitNavigator) private var navigator

    var body: some View {
        if !links.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                FlowLayout(spacing: 6) {
                    ForEach(links, id: \.unitID) { link in
                        if let unit = store.catalog.unit(link.unitID) {
                            let mastery = store.mastery(unit.id)
                            Button {
                                navigator.push(UnitRoute(unitID: unit.id))
                            } label: {
                                Label(unit.label.isEmpty ? unit.title : unit.label, systemImage: mastery.systemImage)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .foregroundStyle(mastery.tint)
                                    .background(mastery.tint.opacity(0.12), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .help("\(unit.displayTitle) · \(mastery.title)")
                        }
                    }
                }
            }
        }
    }
}

/// At the top of a lecture: the earlier lectures it builds on, and a nudge to revisit the weak ones.
struct BuildsOnPanel: View {
    let unit: StudyUnit
    @Environment(StudyStore.self) private var store
    @State private var isExpanded = false

    var body: some View {
        let links = store.prerequisites(of: unit.id)
        if !links.isEmpty {
            let weak = links.compactMap { link -> StudyUnit? in
                let mastery = store.mastery(link.unitID)
                return mastery == .needsWork || mastery == .notStudied ? store.catalog.unit(link.unitID) : nil
            }
            VStack(alignment: .leading, spacing: 8) {
                PrerequisiteChips(title: "Builds on", links: links)
                if !weak.isEmpty {
                    Label("Worth a look first: \(weak.map(\.label).formatted(.list(type: .and))) \(weak.count == 1 ? "is" : "are") \(weak.allSatisfy { store.mastery($0.id) == .notStudied } ? "not studied yet" : "marked as needing work").",
                          systemImage: "lightbulb")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

/// Lays children out in rows, wrapping when a row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(for: subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: min(width, proposal.width ?? width), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if needed > width, !row.indices.isEmpty {
                rows.append(row)
                row = Row()
            }
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
        }
        if !row.indices.isEmpty { rows.append(row) }
        return rows
    }
}
