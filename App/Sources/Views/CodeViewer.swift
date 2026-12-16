import MarkdownCore
import MarkdownRendering
import SwiftUI

/// A code block or text diagram with a button that opens it full screen.
struct ExpandableBlock: View {
    let block: MarkdownBlock
    @State private var isExpanded = false

    var body: some View {
        if case .codeBlock(let language, let code) = block {
            BlockView(block: block)
                .overlay(alignment: .topTrailing) {
                    Button {
                        isExpanded = true
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Open Full Screen")
                    .help("Open full screen")
                    .padding(.trailing, 78)      // left of the block's Copy button
                }
                #if os(iOS)
                .fullScreenCover(isPresented: $isExpanded) {
                    CodeViewer(language: language, code: code)
                }
                #else
                .sheet(isPresented: $isExpanded) {
                    CodeViewer(language: language, code: code)
                        .frame(minWidth: 760, minHeight: 520)
                }
                #endif
        } else {
            BlockView(block: block)
        }
    }
}

/// Code or a diagram on its own screen: wrap or scroll sideways, pinch or use the buttons to
/// zoom, and turn the device for long lines.
struct CodeViewer: View {
    let language: String?
    let code: String
    @Environment(\.dismiss) private var dismiss
    @Environment(Preferences.self) private var preferences
    @State private var sizeIndex = 2
    @State private var pinchStart: Int?
    @State private var wrap: Bool?

    private static let sizes: [DynamicTypeSize] = [.xSmall, .small, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility2, .accessibility3]
    private var isDiagram: Bool { language == nil || language == "text" }
    // Code wraps by default here (that is what this screen is for); diagrams keep their columns.
    private var wraps: Bool { wrap ?? !isDiagram }

    var body: some View {
        NavigationStack {
            ScrollView([.vertical]) {
                BlockView(block: .codeBlock(language: language, code: code))
                    .environment(\.renderContext, RenderContext(wrapCode: wraps, showLineNumbers: preferences.showLineNumbers))
                    .dynamicTypeSize(Self.sizes[sizeIndex])
                    .padding()
            }
            .gesture(
                MagnifyGesture()
                    .onChanged { value in
                        let start = pinchStart ?? sizeIndex
                        pinchStart = start
                        let steps = Int((log2(value.magnification) * 3).rounded())
                        sizeIndex = min(max(start + steps, 0), Self.sizes.count - 1)
                    }
                    .onEnded { _ in pinchStart = nil }
            )
            .navigationTitle(isDiagram ? "Diagram" : "Code")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { sizeIndex = max(sizeIndex - 1, 0) } label: {
                        Label("Smaller", systemImage: "minus.magnifyingglass")
                    }
                    .disabled(sizeIndex == 0)
                    Button { sizeIndex = min(sizeIndex + 1, Self.sizes.count - 1) } label: {
                        Label("Larger", systemImage: "plus.magnifyingglass")
                    }
                    .disabled(sizeIndex == Self.sizes.count - 1)
                    Toggle(isOn: Binding(get: { wraps }, set: { wrap = $0 })) {
                        Label("Wrap Lines", systemImage: "text.word.spacing")
                    }
                }
            }
        }
    }
}
