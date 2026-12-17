# Swift Deep Dive

How Swift really works, from memory layout and ownership to POSIX systems, C interop, WebAssembly, graphics, Metal, SwiftUI internals and RealityKit: 68 weekly lectures in eleven phases, each with runnable Swift examples and primary sources. Targets the **Swift 6.4** toolchain in Swift 6 language mode. The reference catalog is at the end.

Ported from Swift Academy (refined edition, 2026-11-26).

## How to use this guide

Every lecture follows the same template, so you always know where to look:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. If a section does not serve one of them, it is not in the lecture. |
| **Why this topic matters** | The problem the topic solves, in plain terms. |
| **Key definitions** | Every term the lecture relies on, defined before it is used. |
| **How the idea works** | The mechanism: what actually happens, often with a diagram. |
| **Worked example** | A small case with concrete numbers you can predict before reading the explanation. |
| **Swift example** and **Walk through the program** | Runnable code, then a line-by-line explanation of why it behaves as it does. |
| **Pitfall** | A short example of the most common mistake, when the topic has one. |
| **Program structure** | Where this code belongs in a real project and which responsibilities stay separate. |
| **Verify it** | How to check the claims for yourself: commands, tests, what to look for, and what the evidence can and cannot prove. |
| **Check your understanding** | Prompts to answer before experimenting. In the app, model answers sit behind **Show Answers**: try first, then check. |
| **Common misunderstandings**, **Discussion question**, **Summary** | Short consolidation, with links to related weeks. |
| **Sources** | Primary references for deeper reading, with a note on what to read in each. |

#### Conventions used in every lecture

**Toolchain.** Examples target Swift 6 language mode with the Swift 6.4 toolchain the course requires. Platform-specific examples say so: `import Darwin`, `import Foundation` process APIs, `simd`, and `Metal` examples are macOS examples; the course's Linux adapters use `Glibc`. Expected outputs in comments are derived by hand from the language rules. Compile and run an example before treating its output as observed.

**The evidence rule.** One rule applies to every lecture, so it is stated once here instead of repeated in each one:

- *Language guides* define guarantees. *Compiler documents* describe implementation details of particular releases. *Platform manuals* define the environment's rules.
- A result observed on one compiler, target, build configuration, or device is evidence about that setup. It does not turn an implementation detail into a portable guarantee.
- Equal output does not prove equal work: optimizers can fold, hoist, or remove code. Measure with runtime inputs and a visible result.
- A check that was not run is recorded as *not run*, never as passed.

Each lecture's **Verify it** section applies this rule to its own topic.

**Running examples.** Examples in this academy are displayed, not executed. Process, network, GPU, and hardware examples run only if you choose to build them in your own workspace.

## Contents

- [Phase I](#phase-i) · Swift execution model
  - [01. Layout, alignment, and representations](#week-01)
  - [02. ARC, lifetimes, and closure capture](#week-02)
  - [03. Dispatch, specialization, and measurement](#week-03)
  - [04. Copy-on-write and a tiny vector](#week-04)
- [Phase II](#phase-ii) · Ownership and memory
  - [05. Borrowing, consuming, and exclusivity](#week-05)
  - [06. Noncopyable resource owners](#week-06)
  - [07. Span and inline storage](#week-07)
  - [08. Unsafe allocation and initialization](#week-08)
  - [09. Binary parsing and safety boundaries](#week-09)
- [Phase III](#phase-iii) · POSIX systems
  - [10. File descriptors and short I/O](#week-10)
  - [11. Directory traversal and metadata](#week-11)
  - [12. Virtual memory and mmap](#week-12)
  - [13. Processes, pipes, and cancellation](#week-13)
  - [14. TCP streams and incremental HTTP](#week-14)
  - [15. Reactors, backpressure, and event loops](#week-15)
- [Phase IV](#phase-iv) · C, C++, ABI, and Embedded
  - [16. C modules, callbacks, and ownership contracts](#week-16)
  - [17. C++ value types and RAII boundaries](#week-17)
  - [18. SIL, LLVM IR, and ABI evidence](#week-18)
  - [19. Embedded state machines and hardware boundaries](#week-19)
- [Phase V](#phase-v) · WebAssembly
  - [20. Wasm modules, linear memory, and WAT](#week-20)
  - [21. Swift to WASI and capability-oriented I/O](#week-21)
  - [22. Browser hosts and JavaScript lifetimes](#week-22)
  - [23. A deterministic portable engine core](#week-23)
  - [24. Wasm costs, batching, and measurement](#week-24)
  - [25. Wasm project integration and deployment gates](#week-25)
- [Phase VI](#phase-vi) · Graphics math and software rendering
  - [26. Vectors, bases, and coordinate conventions](#week-26)
  - [27. Transforms, projection, and homogeneous clipping](#week-27)
  - [28. Triangle coverage and barycentric interpolation](#week-28)
  - [29. Depth, textures, and a software renderer](#week-29)
- [Phase VII](#phase-vii) · Metal and GPU
  - [30. Metal devices, queues, and compute](#week-30)
  - [31. CPU/GPU layout and resource storage](#week-31)
  - [32. Dispatch geometry, bounds, and reductions](#week-32)
  - [33. Render pipelines and offscreen triangles](#week-33)
  - [34. Frames in flight and synchronization](#week-34)
  - [35. GPU profiling and evidence-led optimization](#week-35)
- [Phase VIII](#phase-viii) · Advanced graphics
  - [36. Lighting, normals, and color space](#week-36)
  - [37. Spatial acceleration and robustness](#week-37)
- [Phase IX](#phase-ix) · Integrated capstone
  - [38. Capstone architecture and protocol contracts](#week-38)
  - [39. Cross-backend testing and release evidence](#week-39)
  - [40. Defense, reproducibility, and maintenance](#week-40)
- [Phase X](#phase-x) · SwiftUI internals
  - [41. View values, identity, and lifetime](#week-41)
  - [42. State, Binding, and sources of truth](#week-42)
  - [43. Observation: dependency tracking and Observations](#week-43)
  - [44. View updates, invalidation, and measuring them](#week-44)
  - [45. The layout protocol: proposals, sizes, and placement](#week-45)
  - [46. AnyLayout and ViewThatFits: adaptive layout without losing state](#week-46)
  - [47. Geometry: GeometryReader, onGeometryChange, and preferences](#week-47)
  - [48. Lazy containers, ForEach identity, and scrolling](#week-48)
  - [49. Environment, size classes, and Dynamic Type](#week-49)
  - [50. Async work in views: task, cancellation, and isolation](#week-50)
  - [51. Image loading, decoding, and memory](#week-51)
  - [52. Video with AVKit: players, lifetimes, and observation](#week-52)
  - [53. Animation, transactions, and transitions](#week-53)
  - [54. UIKit and AppKit interop with representables](#week-54)
  - [55. Navigation as data: stacks, paths, and destinations](#week-55)
- [Phase XI](#phase-xi) · RealityKit
  - [56. Entities, transforms, and coordinate spaces](#week-56)
  - [57. RealityView: the bridge between SwiftUI and the scene](#week-57)
  - [58. Components and systems: the ECS loop](#week-58)
  - [59. State flow: SwiftUI, Observation, and entities](#week-59)
  - [60. Assets: USD, loading, cloning, and resource lifetime](#week-60)
  - [61. Materials, lighting, and shadows](#week-61)
  - [62. Procedural meshes: MeshDescriptor and LowLevelMesh](#week-62)
  - [63. Animation: transforms, animation resources, and playback](#week-63)
  - [64. Physics and collision](#week-64)
  - [65. Interaction: gestures, hit testing, and rays](#week-65)
  - [66. AR on iPhone and iPad: tracking and anchors](#week-66)
  - [67. Performance: instancing, level of detail, and profiling](#week-67)
  - [68. Navigation meshes and agents: RealityKit 27](#week-68)
- [Reference catalog](#reference-catalog)

## Phase I — Swift execution model

<a id="week-01"></a>
### Week 01 — Layout, alignment, and representations

**You will be able to:**
- Work out the size, alignment, and stride of a simple struct by hand, then confirm it with `MemoryLayout`.
- Explain why contiguous storage is sized with stride, not size.
- Explain why reordering fields can change memory use without changing a value's meaning.
- Explain why a struct's in-memory bytes are not a file or network format.

#### Why this topic matters

Every value occupies bytes. How many bytes, and where they may start, decides how much memory an array needs, how a buffer must be allocated, and whether data can be shared with C or a GPU. Swift hides most of this, and that is usually what you want. But when you allocate raw storage, cross a language boundary, or estimate the cost of a million records, you need the exact rules.

Keep two ideas apart from the start. **Value semantics** describes what copying means: a copy is independent. **Layout** describes how the bytes of one value are arranged. Neither one says *where* the bytes live: a struct can be stored on the stack, inside a heap-allocated array, or inside a class instance.

#### Key definitions

##### Size

The number of bytes occupied by one value's representation, **excluding** trailing padding. This differs from C, where `sizeof` includes trailing padding; Swift's stride is the C-equivalent number.

##### Alignment

The address boundary a value requires. Alignment 8 means a correctly stored value starts at an address divisible by 8.

##### Stride

The distance in bytes from one element to the next in contiguous storage, such as an array. It is the size rounded up to a multiple of the alignment, with a minimum of 1.

##### Padding

Unused bytes inserted so that fields and following elements satisfy alignment. **Interior padding** sits between fields; **tail padding** sits after the last field. Padding is not a stored property and has no defined contents.

##### Field offset

The byte position of a stored property from the start of its struct.

#### How the idea works

For a struct with a fixed layout, Swift's ABI document describes these rules: fields are placed in declaration order, each field's offset is rounded up to its own alignment, the struct's alignment is the largest field alignment, and stride is the size rounded up to that alignment. Because size and stride differ, an enclosing struct may place a following field inside an inner struct's tail padding.

Apply the rules to two structs with the same three fields in different orders:

```text
Loose { flag: UInt8, timestamp: UInt64, status: UInt8 }

offset  0        1 ............ 7   8 ................ 15   16       17 ........ 23
        [flag]   [interior padding] [     timestamp      ]  [status]  [tail padding]
size = 17, alignment = 8, stride = 24

Tight { timestamp: UInt64, flag: UInt8, status: UInt8 }

offset  0 ................ 7   8       9         10 ........ 15
        [     timestamp      ]  [flag]  [status]  [tail padding]
size = 10, alignment = 8, stride = 16
```

`Loose` needs seven interior bytes so `timestamp` starts at offset 8. `Tight` puts the most-aligned field first, so only tail padding remains. The logical values are identical; only the memory cost changes. An array of 1,000 `Loose` values needs 24,000 bytes of element storage, while 1,000 `Tight` values need 16,000.

Enums and optionals have their own layout rules. On current 64-bit targets you will typically observe that `Optional<UInt8>` needs an extra byte for its "none" case, while an optional class reference fits in one pointer, because the null address is spare. Treat such numbers as observations to measure, not promises.

#### Worked example

```text
Struct: { a: UInt64, b: UInt8 }   with UInt64 alignment 8, UInt8 alignment 1

a occupies offsets 0…7, b occupies offset 8.
size      = 9   (last occupied byte is offset 8)
alignment = 8   (largest field alignment)
stride    = 16  (9 rounded up to a multiple of 8)
Array of 100 elements: 100 × 16 = 1,600 bytes of element storage.
```

The second element cannot start at offset 9, because its `UInt64` would be misaligned. Seven tail-padding bytes push it to offset 16. That is why allocation uses `count × stride`. Using `count × size` here would allocate 900 bytes for data that needs 1,600 when laid out as an array.

#### Swift example — Measure layout instead of assuming it

```swift
// Same three fields, two declaration orders. Swift lays stored properties out in
// declaration order, so the order decides how much padding is needed.
struct Loose {
    var flag: UInt8        // offset 0; then 7 bytes of interior padding
    var timestamp: UInt64  // must start on a multiple of 8, so offset 8
    var status: UInt8      // offset 16; size ends at 17, stride rounds up to 24
}

struct Tight {
    var timestamp: UInt64  // most-aligned field first: offset 0
    var flag: UInt8        // offset 8
    var status: UInt8      // offset 9; size 10, stride rounds up to 16
}

// Takes the metatype (`Loose.self`), so no value has to be created to ask about layout.
func describe<T>(_ type: T.Type) -> String {
    "size=\(MemoryLayout<T>.size) "            // bytes one value occupies, without tail padding
        + "stride=\(MemoryLayout<T>.stride) "  // distance between array elements
        + "alignment=\(MemoryLayout<T>.alignment)" // start address must be a multiple of this
}

// Bytes needed for `count` elements stored back to back, or nil if the request is invalid.
func elementBytes<T>(_ type: T.Type, count: Int) -> Int? {
    guard count >= 0 else { return nil }   // a negative count is a caller bug, not a size
    // Multiply by stride (not size), and detect overflow instead of wrapping to a small number.
    let product = count.multipliedReportingOverflow(by: MemoryLayout<T>.stride)
    return product.overflow ? nil : product.partialValue
}

print("Loose:", describe(Loose.self))                       // typically size=17 stride=24 alignment=8
print("Tight:", describe(Tight.self))                       // typically size=10 stride=16 alignment=8
print(MemoryLayout<Loose>.offset(of: \.timestamp) as Any)   // typically Optional(8)
print(elementBytes(Loose.self, count: 1_000) as Any)        // typically Optional(24000)
```

##### Walk through the program

`describe` takes a **metatype** (`T.Type`), so it can report on a type without creating a value. `MemoryLayout<T>` answers three separate questions: how many bytes one value occupies, how far apart array elements are, and where values may start. `MemoryLayout<T>.offset(of:)` takes a key path to a stored property and returns its byte offset; it returns `nil` when the property has no fixed offset, such as a computed property.

`elementBytes` multiplies with overflow reporting. A large requested count can exceed `Int`; a wrapped result would allocate far less memory than intended, and later writes would run past the end. Negative counts are rejected too. The result estimates element storage only. A real `Array` may reserve extra capacity and has a small header, so it is not the array's total footprint.

The comments say "typically" because these numbers belong to a target. The rules above predict them for current 64-bit targets; running the program confirms them for yours.

#### Pitfall — Treating a struct's bytes as a file format

```swift
// Wrong: couples the file to padding, field order, and the machine's byte order.
// withUnsafeBytes(of: record) { file.write(Data($0)) }

// Right: encode each field explicitly, in a documented byte order.
func encode(_ record: Tight) -> [UInt8] {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(10)
    withUnsafeBytes(of: record.timestamp.littleEndian) { bytes.append(contentsOf: $0) }
    bytes.append(record.flag)
    bytes.append(record.status)
    return bytes   // exactly 10 bytes, no padding
}
```

Dumping memory copies padding bytes with undefined contents, uses the current machine's byte order, and silently changes whenever a field is added or reordered. The explicit encoder writes exactly the fields the format defines, little-endian, with no padding. Week 09 builds the matching decoder.

#### Program structure

Keep record declarations in a model file, layout inspection in a diagnostic helper or test, and printing in the executable's entry point. Business logic should pass typed values, not layout numbers. Serialization belongs in a separate encoder that names each field's width and byte order. For C interoperability, the imported C declaration is the contract (Week 16); a similarly shaped Swift struct is not.

#### Verify it

- Run the example on each target you ship, and record the toolchain and target alongside the numbers. A 32-bit target such as wasm32 changes the size of `Int` and pointers.
- Put the layout assumptions your code depends on into tests, for example `#expect(MemoryLayout<Tight>.stride == 16)`, so a field change that breaks them fails loudly.
- Never test a file format by comparing it with `withUnsafeBytes(of:)` output. Compare against hand-written expected bytes.

#### Check your understanding

1. Predict size, alignment, and stride for `{ a: UInt8, b: UInt32, c: UInt16 }`, then reorder it to minimize stride.
2. Explain why changing field order changes the measurements but not the logical value of a record.
3. Which measurement gives array element spacing, and what information does an explicit binary encoder need instead?

#### Common misunderstandings

- "Struct means stack." Value semantics describes copying behavior, not storage location.
- "Size is enough to allocate an array." Use stride; size excludes tail padding.
- "Copying a struct copies its raw bytes into a portable form." Copying is a semantic operation; portable formats need explicit encoding.

#### Discussion question

Why might a million values occupy more than a million times the measured size, and how much of that difference could a field reorder recover?

#### Summary

Size counts occupied bytes, alignment restricts starting addresses, and stride spaces array elements. Fields go in declaration order with interior and tail padding, so ordering affects memory cost but not meaning. Measure layout on your target, and encode files explicitly instead of dumping memory. Week 08 uses stride for raw allocation, Week 09 decodes explicit formats, and Week 31 applies the same rules to CPU/GPU buffers.

#### Sources

- [Swift ABI: Type Layout](https://raw.githubusercontent.com/swiftlang/swift/main/docs/ABI/TypeLayout.rst): Read the struct layout algorithm and the size/stride distinction. Compiler-owned document; describes the ABI, not the language guarantees.
- [Swift language: Structures and Classes](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/ClassesAndStructures.md): Read value types versus reference types. Primary language guide.

<a id="week-02"></a>
### Week 02 — ARC, lifetimes, and closure capture

**You will be able to:**
- Draw the ownership graph for a small set of objects and closures.
- Find the exact strong edge that keeps an "unused" object alive.
- Choose between strong, weak, and unowned references from the intended lifetime.
- Predict what a closure observes with and without a capture list.

#### Why this topic matters

Automatic Reference Counting (ARC) frees a class instance when nothing owns it anymore. Most of the time that is invisible. The exceptions are leaks, where objects stay alive because they own each other, and crashes, where code reaches an object that has already gone. Both come from the same place: the shape of the ownership graph. Closures matter here because a stored closure is itself an object that can own whatever it captures.

#### Key definitions

##### Strong reference

An owning reference. While at least one strong reference to an instance exists, the instance stays alive.

##### Weak reference

A non-owning reference, always optional, that becomes `nil` automatically when the instance is deallocated. Use it when "the object is gone" is a valid state.

##### Unowned reference

A non-owning, non-optional reference that assumes the instance outlives every access. Accessing it after deallocation traps. Use it only when the lifetime relationship is enforced by design.

##### Retain cycle

A loop of strong references. Every object in the loop is owned by another, so none is ever freed, even when nothing outside the loop refers to them.

##### Capture list

The `[...]` clause at the start of a closure. Each entry is evaluated when the closure is **created** and stored in the closure, optionally as `weak` or `unowned`.

#### How the idea works

Model ARC as a graph. Objects and closures are nodes; strong references are owning edges. An object is freed when no strong edge from the program's live variables reaches it. Removing a variable removes one edge; it does not destroy everything reachable from that variable.

A closure that outlives the current call (an **escaping** closure) is stored on the heap with its captures. By default, a closure captures **variables**, not values: it refers to the variable's storage, so it sees later changes. A capture list instead takes a **snapshot** when the closure is created: a copy of a value, or a reference to an object. For an object, the snapshot holds the same object, so later mutations of that object are still visible.

```text
A owns B, B stores a closure, the closure captures A strongly:

   A ──strong──▶ B ──strong──▶ closure ──strong──▶ A      (cycle)

With [weak self] in the closure:

   A ──strong──▶ B ──strong──▶ closure ┄┄weak┄┄▶ A        (no cycle)
```

A common safe pattern is a parent that owns its children while each child refers to its parent weakly.

#### Worked example

```text
Object A owns object B. B stores a closure that captures A strongly.
The program's only variable referring to A goes out of scope.

Edges remaining: A → B, B → closure, closure → A.
No live variable reaches A, but each node still has an owner.
Result: A, B, and the closure are never freed.
```

There are two ways to break the loop: clear the stored closure (removing B → closure), or capture A weakly (removing closure → A). The right repair follows the intended lifetime. If the callback must be able to run after A is gone, it must handle A's absence; if the callback should never outlive A, removing it when A shuts down is clearer.

#### Swift example — Break a callback cycle

```swift
final class DownloadPanel {
    // The panel owns this closure: panel ──strong──▶ closure.
    var onRefresh: (() -> String)?
    var title = "Downloads"

    func configure() {
        // [weak self] makes the edge back to the panel weak: closure ┄┄weak┄┄▶ panel.
        // Without it the closure would own the panel and the panel would own the closure.
        onRefresh = { [weak self] in
            // Upgrade to a strong reference for this call only. If the panel is already
            // gone, `self` is nil and the callback says so instead of crashing.
            guard let self else { return "Panel closed" }
            return "Refresh \(self.title)"
        }   // the temporary strong reference ends when the closure returns
    }

    deinit { print("Panel released") }   // runs once no strong reference remains
}

func demonstrateLifetime() {
    let panel = DownloadPanel()   // the local variable is the panel's only strong owner
    panel.configure()
    print(panel.onRefresh?() ?? "No callback")   // Refresh Downloads
}   // `panel` goes away here, nothing else owns the object, so it can be freed

demonstrateLifetime()                             // then: Panel released
```

##### Walk through the program

The local `panel` owns the object. The object owns `onRefresh`. The capture list stores a weak reference back, so there is no cycle. When the closure runs, `guard let self` creates a temporary strong reference for the duration of the call, which keeps the panel alive while the closure uses it, and then ends.

When `demonstrateLifetime` returns, the only strong owner disappears and the panel can be freed. The `deinit` print is a teaching observation. The optimizer may shorten or extend a local's lifetime within the language rules, so correctness must not depend on when that line appears. When an operation, such as a C call holding a pointer, needs an object alive through a specific point, say so with `withExtendedLifetime`.

#### Pitfall — The same closure without a capture list

```swift
func configureLeaky(_ panel: DownloadPanel) {
    panel.onRefresh = { "Refresh \(panel.title)" }   // closure → panel, panel → closure
}
```

The closure strongly captures `panel`, and `panel` stores the closure. Nothing outside needs to refer to either for both to stay alive forever. Swift requires an explicit `self.` inside escaping closures in classes precisely so that captures like this are visible when you read the code.

#### Swift example — Check release with a weak probe

```swift
enum Week02 {
    final class Node {
        var child: Node?        // owning edge downward: parent ──strong──▶ child
        weak var parent: Node?  // non-owning edge upward: child ┄┄weak┄┄▶ parent
    }

    static func released() -> Bool {
        // Observes the parent without owning it; reads nil once the parent is freed.
        weak var probe: Node?
        do {
            let parent = Node()   // the only strong owner of the parent
            let child = Node()
            parent.child = child
            child.parent = parent   // weak, so this does not close a strong loop
            probe = parent
            // Guarantees the parent is alive up to here, so the probe really saw it alive.
            withExtendedLifetime(parent) {}
        }   // `parent` and `child` go out of scope: no strong edge reaches the parent any more
        return probe == nil   // true means the parent was released; make `parent` strong and this is false
    }
}

print(Week02.released())   // expected: true
```

##### Walk through the program

The parent owns its child strongly; the child refers to its parent weakly, so there is no all-strong loop. A weak `probe` lets the test observe whether the parent was freed without keeping it alive. `withExtendedLifetime(parent) {}` guarantees the parent lives until that point, so the probe is set while it exists. After the `do` block, no strong owner remains, and the probe reads `nil`. Changing `weak var parent` to a strong reference makes the function return `false`, even though the declarations still look like a simple tree. This is a better leak test than watching for a `deinit` print, because it asserts the ownership property directly.

#### Program structure

Put shared identity and lifetime in an owning class; put plain data in values. Register and remove callbacks close together, ideally through a subscription token the owner keeps. Weak capture prevents a leak but does not stop work: it does not cancel a request, release a subscription, or move execution to the main actor. When an operation must own its dependencies until it finishes, a strong capture is correct.

#### Verify it

- Write release tests with weak probes, as above, instead of relying on `deinit` print order.
- On macOS, Xcode's memory graph debugger and the Leaks instrument show cycles in a running app. A clean run is evidence about the paths exercised, not proof that no path leaks.
- ARC keeping an object alive says nothing about thread safety: concurrent mutation of `title` would still need isolation (Week 15).

#### Interview practice — predict, explain, vary

These prompts connect closure capture here with copy-on-write (Week 04), exclusivity (Week 05), and concurrency (Weeks 13 and 15). They are independent study questions; the app has model answers behind **Show Answer**. Write your prediction before experimenting, and record an observed result only if you actually run it.

For each snippet, decide whether it compiles, predict the output where the language determines it, and explain the rule. Then change one assumption and predict again. The snippets use local function scope so they focus on captures rather than isolation of top-level variables; they are standalone Swift 6 code.

##### Prompt 1 — Capture list over an array

When is the capture initialized, and which later operation changes the outer variable? Does your answer depend on whether the array's storage is copied eagerly?

```swift
func capturedNumbersQuestion() {
    var numbers = [1, 2, 3]
    let printNumbers = { [numbers] in
        numbers.forEach { print("Number \($0)") }
    }
    numbers.append(4)
    printNumbers()
}
```

##### Prompt 2 — Remove the capture list

Predict the output, then compare the two ownership diagrams. Would assigning a new array instead of appending change your reasoning?

```swift
func sharedVariableQuestion() {
    var numbers = [1, 2, 3]
    let printNumbers = {
        numbers.forEach { print("Number \($0)") }
    }
    numbers.append(4)
    printNumbers()
}
```

##### Prompt 3 — Snapshot a binding or snapshot an object?

Does the capture list freeze `Counter.value`? Separate mutating the captured instance from rebinding the outer variable. Repeat with `Counter` as a struct.

```swift
func referenceCaptureQuestion() {
    final class Counter { var value = 1 }
    var counter = Counter()
    let show = { [counter] in print(counter.value) }
    counter.value = 2
    counter = Counter()
    counter.value = 3
    show()
}
```

##### Prompt 4 — Arrays of references

Which changes can the closure observe? Draw array values and object identities separately, then repeat with `Item` as a struct.

```swift
func arrayOfReferencesQuestion() {
    final class Item { var score = 1 }
    var items = [Item()]
    let show = { [items] in print(items.map(\.score)) }
    items[0].score = 9
    items.append(Item())
    show()
}
```

##### Prompt 5 — Two closures from one scope

Which storage survives after `makePair` returns? Add a capture list to the reader and explain how its relationship to the writer changes.

```swift
func closurePairQuestion() {
    func makePair() -> (increment: () -> Void, read: () -> Int) {
        var count = 0
        return ({ count += 1 }, { count })
    }
    let pair = makePair()
    pair.increment()
    pair.increment()
    print(pair.read())
}
```

##### Prompt 6 — Weak capture after the owner disappears

Trace strong and weak edges at creation and at invocation. Then replace `weak` with `unowned` and state the lifetime condition you would have to prove first.

```swift
func weakCaptureQuestion() {
    final class Owner { let name = "Reader" }
    var owner: Owner? = Owner()
    let show = { [weak owner] in print(owner?.name ?? "Gone") }
    owner = nil
    show()
}
```

##### Further interview rounds

- **Copy-on-write (Week 04):** distinguish the independent-value guarantee from an observed allocation count. Design an experiment without claiming arrays are copied at closure creation.
- **Escaping closures and ARC (this week):** draw a cycle where an object stores a closure that owns it. When is weak ownership right, and when would it remove an owner the operation needs?
- **Exclusivity (Week 05):** explain why overlapping `inout` accesses need a different argument from reference counting.
- **Structured work (Week 13):** compare sequential `await`, `async let`, task groups, `Task`, and `Task.detached` by lifetime, failure observation, cancellation, and isolation.
- **Actor reentrancy (Week 15):** describe an invariant that can become stale across `await` even without a data race.
- **Sendable (Week 15):** explain why making a captured binding constant cannot alone make a mutable object graph safe to transfer.

##### Primary reading — interview foundations

- [Swift language guide: Closures](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Closures.md)
- [Swift language guide: ARC and closure capture lists](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/AutomaticReferenceCounting.md)
- [Swift language guide: Structures and classes](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/ClassesAndStructures.md)
- [Swift language guide: Memory safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md)

#### Check your understanding

1. Draw the strong edges in `DownloadPanel` with and without the capture list.
2. What should the callback do after the panel closes, and who should remove it?
3. Name a case where weak capture is wrong because the operation must keep its dependency alive until it finishes.

#### Common misunderstandings

- "The closing brace frees the object." Scope is not a destruction timestamp; ownership is the contract.
- "Make everything weak to be safe." Weak removes owners an operation may need, and it does not cancel work.
- "A capture list freezes an object." It freezes the *reference*; the object can still change.

#### Discussion question

In a leaking screen, how would you find the single strong edge whose removal frees the whole group?

#### Summary

ARC frees an instance when no strong edge reaches it. A cycle is a graph property, not a large reference count. Weak references observe without owning and become `nil`; unowned references assume a lifetime you must guarantee. Closures capture variables by default and take snapshots with a capture list; a snapshot of an object still shares the object. Test releases with weak probes rather than print timing. Week 04 reuses shared references for copy-on-write; Week 15 adds isolation, which ARC does not provide.

#### Sources

- [Swift language: Automatic Reference Counting](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/AutomaticReferenceCounting.md): Read ownership graphs, weak and unowned references, and closure cycles. Primary language guide.
- [Swift language: Closures](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Closures.md): Read capturing values and escaping closures. Primary language guide.

<a id="week-03"></a>
### Week 03 — Dispatch, specialization, and measurement

**You will be able to:**
- Predict whether a call is dispatched statically, through a vtable, or through a witness table.
- Explain when the compiler can specialize generic code, and what module boundaries change.
- Choose between a concrete type, a generic parameter, and an existential based on what the code must express.
- Inspect compiler output and run a fair benchmark instead of guessing.

#### Why this topic matters

Every time you write `value.method()`, the program has to decide which function body runs. Sometimes the compiler settles that while building the program; sometimes the running program looks it up in a table. That choice determines what the optimizer can do next: a call whose target is known can be inlined and simplified, while a call through a table usually cannot. Source code gives strong hints about which kind of call you wrote, but the final machine code depends on what the compiler can prove in a particular build.

#### Key definitions

##### Static dispatch

A call whose target is fixed at compile time. The compiler emits a direct call to one known function, which also makes inlining possible.

##### Dynamic dispatch

A call whose target is selected at runtime through a lookup. Swift uses three mechanisms: a class **vtable** for overridable class methods, a **protocol witness table** for protocol requirements, and Objective-C message sending for `@objc dynamic` members.

##### Protocol witness

The concrete function that satisfies a protocol requirement for one conforming type. For each conformance (one type paired with one protocol), the compiler collects these witnesses into a **witness table**, with one slot per requirement.

##### Existential

A value of type `any P`: a box that holds one value of some type conforming to `P`, plus the information needed to find that value's witnesses at runtime. Different `any P` values can hold different types.

##### Specialization

An optimization in which the compiler copies a generic function for one concrete type, so witness-table calls inside the copy become direct calls.

##### Devirtualization

Replacing a dynamic call with a direct call because the compiler has proved which implementation will run. Specialization is one route to it; seeing the exact type placed into a box, or a `final` class, are others.

#### How the idea works

Separate two questions:

1. **Semantics: which implementation must run?** The language guarantees this. A protocol requirement always runs the conforming type's witness, whatever the optimizer does.
2. **Mechanism: how does the program reach it?** The compiler decides this for each build. The same source call can be a table lookup in a debug build and an inlined direct call in a release build.

| Written as | What the compiler knows | Unoptimized mechanism | What optimization can do |
|---|---|---|---|
| Concrete: `func f(_ s: Doubler)` | The exact type | Direct call | Inline it |
| Generic: `func f<S: Scorer>(_ s: S)` or `func f(_ s: some Scorer)` | One fixed type per call, chosen by the caller | Witness-table call using hidden type-metadata and witness-table arguments | Specialize for the caller's type, then inline |
| Existential: `func f(_ s: any Scorer)` | Only "something conforming" | Open the box, then a witness-table call | Devirtualize only if it can see what went into the box |

An unspecialized generic function is compiled once and receives two hidden arguments: the **type metadata** for `S` (size, alignment, how to copy and destroy values) and the **witness table** for `S: Scorer`. Each `scorer.score(_:)` call reads the `score` slot from that table. An existential carries the same information inside the value. Conceptually it looks like this; the exact layout is a current implementation detail:

```text
Witness table for Doubler: Scorer
┌─────────────┬─────────────────────────┐
│ score(_:)   │ → Doubler.score(_:)     │
└─────────────┴─────────────────────────┘

any Scorer (existential container)
┌──────────────────────────────────────────────────────────┐
│ value buffer   small values inline; larger values in a   │
│                separately allocated heap box             │
│ type metadata  → Doubler                                 │
│ witness table  → Doubler: Scorer                         │
└──────────────────────────────────────────────────────────┘
```

Classes add a vtable: an overridable method is called through the instance's class table. Marking a class or method `final`, or making it `private` or `fileprivate`, tells the compiler no override can exist, so the call can be direct. With whole-module optimization the compiler can also prove this for `internal` classes it sees in full.

Specialization needs two things visible at once: the **body** of the generic function and the **concrete type** at the call site. Both are visible inside one module built with optimization; release builds normally compile the whole module together. Across modules, a public generic function is usually called through its single unspecialized entry point, unless the library marks it `@inlinable` (publishing the body to clients) or the build enables cross-module optimization.

#### Worked example

```text
Three functions sum [1, 2, 3] with a scorer that doubles:

A. sumConcrete(values, Doubler())     known type    → direct call
B. sumGeneric(values, Doubler())      S = Doubler   → witness call, or direct after specialization
C. sumExistential(values, Doubler())  any Scorer    → open box + witness call, unless devirtualized

All three return 2 + 4 + 6 = 12.
```

Equal results show equal **semantics** for this input; they say nothing about the **mechanism**. In an optimized single-module build, A and B often compile to identical code, because B was specialized and inlined. With a constant input array, the optimizer may even compute `12` at compile time and run no loop, which is why benchmarks need inputs the compiler cannot see. C may still be devirtualized if the optimizer sees `Doubler()` placed into the box just before the call. If the existential arrives from another module, a file, or a heterogeneous array, it usually cannot be.

#### Swift example — One contract, three call sites

```swift
// The contract. Because `score(_:)` is a requirement, every conforming type gets a
// witness table with a slot that points at its own implementation.
protocol Scorer {
    func score(_ value: Int) -> Int
}

struct Doubler: Scorer {                          // witness table: score → Doubler.score
    func score(_ value: Int) -> Int { value * 2 }
}

struct Offset: Scorer {                           // witness table: score → Offset.score
    let amount: Int
    func score(_ value: Int) -> Int { value + amount }
}

// Generic: exactly one scorer type for the whole call.
// Unoptimized, the caller passes S's metadata and witness table as hidden arguments.
// Optimized, the compiler can make a copy specialized for S and call score directly.
func total<S: Scorer>(_ values: [Int], using scorer: S) -> Int {
    values.reduce(0) { $0 + scorer.score($1) }   // same witness for every element
}

// Existential: each element of `scorers` may be a different type.
// Every `any Scorer` box carries its own metadata and witness table.
func mixedTotal(_ values: [Int], scorers: [any Scorer]) -> Int {
    scorers.reduce(0) { sum, scorer in
        // Open this box, then call score through this element's witness table.
        sum + values.reduce(0) { $0 + scorer.score($1) }
    }
}

let values = [1, 2, 3]
print(total(values, using: Doubler()))                                // 12  (2 + 4 + 6)
print(total(values, using: Offset(amount: 10)))                       // 36  (11 + 12 + 13)
print(mixedTotal(values, scorers: [Doubler(), Offset(amount: 10)]))   // 48  (12 + 36)
```

##### Walk through the program

`score(_:)` is declared in the protocol, so it is a requirement with a slot in each conformance's witness table; `Doubler` and `Offset` each get their own table. `total` is one generic function called with two types, so an optimized build may generate two specialized copies, each calling its `score` directly. Within one call `S` cannot change, so a `Doubler` and an `Offset` cannot be passed to the same call.

`mixedTotal` accepts an array of boxes, each with its own witness-table pointer, so it can visit a `Doubler` and then an `Offset`. The results are 12 (2 + 4 + 6), 36 (11 + 12 + 13), and 48 (12 + 36). The real difference between the two functions is "one type per call" versus "a type per element", not "fast versus slow".

#### Pitfall — Requirement or extension method?

Only protocol requirements go through the witness table. A method that exists only in a protocol extension has no slot, so it is chosen from the type the compiler sees at the call site.

```swift
protocol Greeter {
    func greet() -> String              // requirement: has a witness-table slot
}

extension Greeter {
    func greet() -> String { "Hello" }    // default witness for the requirement
    func farewell() -> String { "Bye" }   // not a requirement: no slot
}

struct French: Greeter {
    func greet() -> String { "Bonjour" }
    func farewell() -> String { "Au revoir" }
}

let concrete = French()
let boxed: any Greeter = French()
print(concrete.greet(), concrete.farewell())   // Bonjour Au revoir
print(boxed.greet(), boxed.farewell())         // Bonjour Bye
```

Through `boxed`, `greet()` reads `French`'s witness table, but `farewell()` is resolved from the static type `any Greeter` and runs the extension's version. A generic function `<G: Greeter>` calling `farewell()` prints "Bye" too. This is the language rule, not an optimization artifact. If callers must observe each conformer's implementation, declare the method in the protocol.

#### Swift example — Opening an existential into generic code

```swift
enum Week03 {
    protocol Operation { func apply(_ x: Int) -> Int }

    struct DoubleIt: Operation {
        func apply(_ x: Int) -> Int { x * 2 }
    }

    // `some Operation` in a parameter is shorthand for `<T: Operation>`.
    // The caller's concrete type is fixed for the whole body.
    static func generic(_ op: some Operation, _ values: [Int]) -> Int {
        values.reduce(0) { $0 + op.apply($1) }
    }

    // `any Operation` is a box. Each `op.apply` call opens it to find the witness table.
    static func existential(_ op: any Operation, _ values: [Int]) -> Int {
        values.reduce(0) { $0 + op.apply($1) }
    }

    // Passing `any Operation` to a `some Operation` parameter opens the box once.
    // Inside `generic`, T is whatever type was in the box, discovered at run time:
    // this is not specialization, the metadata and witness table are still runtime values.
    static func opened(_ op: any Operation, _ values: [Int]) -> Int {
        generic(op, values)
    }
}

let sample = [2, 4]
print(Week03.generic(Week03.DoubleIt(), sample))      // 12
print(Week03.existential(Week03.DoubleIt(), sample))  // 12
print(Week03.opened(Week03.DoubleIt(), sample))       // 12
```

##### Walk through the program

All three return 4 + 8 = 12. `opened` shows implicit existential opening, available since Swift 5.7: an `any Operation` can be passed to a generic parameter, which binds the generic type to whatever is inside the box for that call. Opening does **not** make the call specialized: the type is still known only at runtime, so `generic` receives real metadata and a witness table. What opening provides is a fixed type for the whole body, which allows `Self` and associated-type requirements and avoids reopening the box at every use.

#### Program structure

Keep the behavior protocol near its consumers, concrete strategies in their own files, and the aggregation algorithm independent of printing and timing. Use generics (or `some`) when the algorithm can stay statically typed; use existentials when the program truly needs different implementations in one collection or property. Do not replace a useful abstraction because an isolated microbenchmark looks faster: the difference often disappears in realistic work, where memory access and caches dominate.

#### Verify it

Inspect the compiler output for the **same flags** you measure:

1. Emit optimized SIL, for example `swiftc -O -emit-sil Scorers.swift`, or the equivalent for a release package build.
2. Read the calls inside the function you care about. `witness_method` is a protocol-requirement lookup; `class_method` is a vtable lookup; `function_ref` followed by `apply` is a direct call; `open_existential_addr` and `init_existential_addr` show values leaving and entering existential boxes.
3. Look for specialized copies. Their demangled names typically read like `generic specialization <Doubler> of total<A>(_:using:)`.
4. Change one thing, such as moving `total` into another module without `@inlinable`, regenerate, and compare. Record compiler version, target, and flags with the output.

A fair timing experiment uses a release build, identical inputs for every variant, repeated samples, inputs the compiler cannot precompute, and a printed result so the work cannot be removed:

```swift
@inline(never)
func measure(_ label: String, repetitions: Int, _ body: () -> Int) {
    precondition(repetitions > 0)
    let clock = ContinuousClock()
    var samples: [Duration] = []
    var checksum = 0
    for _ in 0..<repetitions {
        let start = clock.now
        checksum &+= body()
        samples.append(clock.now - start)
    }
    samples.sort()
    print(label, "median:", samples[samples.count / 2], "checksum:", checksum)
}

func runBenchmarks(count: Int) {
    let values = (0..<count).map { $0 % 7 }   // built at runtime
    let amount = count % 5                    // parameter the compiler cannot predict
    measure("generic", repetitions: 21) {
        total(values, using: Offset(amount: amount))
    }
    measure("existential", repetitions: 21) {
        mixedTotal(values, scorers: [Offset(amount: amount)])
    }
}

runBenchmarks(count: Int(CommandLine.arguments.dropFirst().first ?? "") ?? 1_000_000)
```

Setup happens outside the timed region, both variants do the same work, and their checksums must match. The harness adds one closure call per sample, equally for each variant. Even so, the existential variant may be devirtualized because the box is created next to its use; to measure a real lookup, the existential must come from somewhere the optimizer cannot see. The printed value is the upper median; keep the raw samples, because a median hides outliers.

#### Check your understanding

1. Add a third scorer to the existential array and predict the new `mixedTotal` result.
2. Explain why one generic parameter `S` cannot mean "a different type per element".
3. Move `farewell()` into the protocol and predict both `Greeter` output lines.
4. Which of these can a unit test check: that the correct witness runs, or that a call was specialized?

#### Common misunderstandings

- "An existential is always slow; a generic is always specialized." Both claims need evidence from a specific build.
- "Protocol extension methods dispatch dynamically." Only requirements do.
- "Opening an existential specializes the generic code." It fixes the type for the call; specialization still needs a compile-time type.

#### Discussion question

What information would let the compiler remove an apparent runtime lookup, and which module or build boundary could hide that information?

#### Summary

Requirements are reached through witness tables, overridable class methods through vtables, and everything else directly. Generics keep one concrete type per call and can be specialized when body and type are both visible; existentials let the type vary at runtime. `final`, whole-module optimization, and `@inlinable` change what the compiler can prove. Verify mechanisms in SIL and measure with runtime inputs. Week 18 goes deeper into SIL and ABI; Week 17 and Week 38 use protocols as boundaries between modules.

#### Sources

- [Swift language: Opaque and Boxed Protocol Types](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/OpaqueTypes.md): Read how `some` preserves type identity and `any` does not. Primary language guide.
- [SE-0352: Implicitly Opened Existentials](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0352-implicit-open-existentials.md): Read when an `any P` value can be passed to a generic parameter. Implemented in Swift 5.7.
- [SE-0335: Introduce existential any](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0335-existential-any.md): Read why existentials are spelled explicitly. Requiring `any` everywhere is gated behind the `ExistentialAny` upcoming feature; check your language mode.
- [Swift compiler: Optimization Tips](https://raw.githubusercontent.com/swiftlang/swift/main/docs/OptimizationTips.rst): Read about dynamic dispatch, `final`, whole-module optimization, and generic specialization. Compiler-owned document.
- [Swift compiler: SIL documentation](https://raw.githubusercontent.com/swiftlang/swift/main/docs/SIL/SIL.md): Find `witness_method`, `class_method`, and existential instructions. Compiler-owned document.

<a id="week-04"></a>
### Week 04 — Copy-on-write and a tiny vector

**You will be able to:**
- Explain how a value type can share storage until mutation without losing value semantics.
- Implement a uniqueness check that every mutating path goes through.
- Distinguish allocated capacity from initialized count, and destroy only initialized elements.
- Explain why a uniqueness check is not a lock.

#### Why this topic matters

Copying a large array on every assignment would be slow, but sharing one buffer between copies would break value semantics: changing one copy would change the other. Copy-on-write (CoW) does both: copies share storage until one of them is about to change, and only then does that copy get its own storage. Swift's `Array`, `Dictionary`, `Set`, and `String` all work this way. Building one yourself teaches the ownership rules behind them.

#### Key definitions

##### Value semantics

Changing one value never changes another value it was copied from.

##### Shared storage

A heap allocation referenced by more than one value wrapper.

##### Unique reference

A reference that is the only strong reference to its object. `isKnownUniquelyReferenced(&ref)` returns `true` only when that is the case.

##### Count

The number of initialized, logically present elements.

##### Capacity

The number of element slots allocated, including slots that do not yet hold an initialized value.

#### How the idea works

A CoW type is a struct (the value wrapper) holding a reference to a class instance (the storage). Copying the struct copies only the reference, so copies share storage. Before any mutation, the wrapper asks whether its reference is unique. If yes, it mutates in place. If not, it first creates its own storage with a copy of the elements, then mutates that.

```text
var a = NumberList([10, 20])    a ──▶ S [10, 20]           (one owner)
var b = a                       a ──▶ S [10, 20] ◀── b     (two owners, no copy yet)
b.append(30)                    b is not unique → copy first:
                                a ──▶ S  [10, 20]
                                b ──▶ S' [10, 20, 30]
```

A low-level vector adds a second responsibility. Its allocation has **capacity** slots, but only the first **count** slots hold live values. Growth allocates more capacity and copies the live elements. Destruction must end exactly the count live values, never the whole capacity.

#### Worked example

```text
a and b share storage S describing [10, 20] (capacity 4, count 2).
b.append(30):
  1. b is not the unique owner of S.
  2. b allocates S' and copies the 2 live elements.
  3. b appends 30 to S'. Now a → [10, 20], b → [10, 20, 30].
Destroying S later ends 2 element lifetimes, not 4.
```

The copy happens at the first write, not at assignment. Slots 2 and 3 of S were never initialized, so they must not be destroyed.

#### Swift example — A copy-on-write list with two mutators

```swift
struct NumberList {
    // The shared storage. A class, so copying a NumberList copies only this reference.
    // Private: callers can never get at it and mutate it behind the wrapper's back.
    private final class Storage {
        var values: [Int]
        init(_ values: [Int]) { self.values = values }
    }

    private var storage: Storage

    init(_ values: [Int]) { storage = Storage(values) }

    var values: [Int] { storage.values }   // reading never needs a copy

    // The one gate every write goes through.
    private mutating func makeUnique() {
        // `&storage` because the check needs the variable itself, not a copy of the reference.
        if !isKnownUniquelyReferenced(&storage) {
            // Someone else shares this storage: take a private copy before writing.
            storage = Storage(storage.values)
        }
        // Otherwise this wrapper is the only owner and can write in place.
    }

    mutating func append(_ value: Int) {
        makeUnique()                  // 1. make sure no other copy can see the write
        storage.values.append(value)  // 2. then mutate
    }

    subscript(index: Int) -> Int {
        get { storage.values[index] }
        set {
            makeUnique()              // every mutator, including the setter, uses the same gate
            storage.values[index] = newValue
        }
    }
}

var first = NumberList([1, 2])   // first → S1 [1, 2]
var second = first               // first, second → S1 (shared, nothing copied yet)
second.append(3)                 // S1 is shared → second gets S2 [1, 2], then appends 3
second[0] = 99                   // second already owns S2 uniquely → writes in place
print(first.values)    // [1, 2]
print(second.values)   // [99, 2, 3]
```

##### Walk through the program

Assignment copies the wrapper, so `first` and `second` share one `Storage`. `append` calls `makeUnique` first; since two wrappers refer to the storage, `second` gets a new `Storage`. The subscript setter also calls `makeUnique`, but by then `second` already owns its storage uniquely, so it mutates in place. Every mutating entry point goes through the same helper; that is the invariant that keeps the type a value.

There are two layers of sharing here. `Storage(storage.values)` copies an `Array` value, and that array itself shares its buffer until it is mutated, so the array's own CoW does the actual element copy. This example teaches the pattern; it is not a replacement for `Array`.

#### Pitfall — A mutator that skips the check

```swift
extension NumberList {
    // Bug: compiles, but mutates storage that other copies share.
    func clearEverything() {
        storage.values.removeAll()
    }
}
```

Because `storage` is a class reference, even a **non-mutating** method can change the shared object. Calling `second.clearEverything()` would also empty `first` if they still shared storage. The compiler cannot catch this; the type's author must route every write through `makeUnique` and never expose `Storage` to callers.

#### Swift example — A tiny vector with count and capacity

This version manages raw element storage with `ManagedBuffer`, so count and capacity are separate and visible.

```swift
struct TinyVector<Element> {
    // Stored in front of the elements, in the same heap object.
    private struct Header { var count: Int }   // how many slots hold live values

    // One allocation: a Header followed by `capacity` raw element slots.
    private final class Buffer: ManagedBuffer<Header, Element> {
        // Runs when the last TinyVector sharing this buffer goes away.
        deinit {
            withUnsafeMutablePointers { header, elements in
                // End the lifetime of the live elements only. Slots past `count` were
                // never initialized, so "destroying" them would touch garbage.
                _ = elements.deinitialize(count: header.pointee.count)   // count, not capacity
            }
        }
    }

    private var buffer: Buffer

    init() { buffer = TinyVector.makeBuffer(capacity: 4) }

    private static func makeBuffer(capacity: Int) -> Buffer {
        // `create` may give more slots than asked for; the header starts with no live elements.
        let made = Buffer.create(minimumCapacity: capacity) { _ in Header(count: 0) }
        // `create` is declared to return ManagedBuffer; it really made our subclass.
        return unsafeDowncast(made, to: Buffer.self)
    }

    var count: Int { buffer.header.count }
    var capacity: Int { buffer.capacity }   // real slot count, may exceed what was requested

    subscript(index: Int) -> Element {
        // Only slots 0..<count are initialized; reading any other slot is undefined.
        precondition(index >= 0 && index < count, "index out of range")
        return buffer.withUnsafeMutablePointerToElements { $0[index] }
    }

    mutating func append(_ value: Element) {
        let full = count == capacity
        // Growth and copy-on-write share one path: either way we need a buffer we own
        // alone that has a free slot.
        if full || !isKnownUniquelyReferenced(&buffer) {
            // Double when full; keep the same capacity when we only need a private copy.
            buffer = copied(toCapacity: full ? Swift.max(1, capacity * 2) : capacity)
        }
        buffer.withUnsafeMutablePointers { header, elements in
            // The slot at index `count` is raw memory: initialize it, don't assign to it.
            (elements + header.pointee.count).initialize(to: value)
            header.pointee.count += 1   // only now is the new element counted as live
        }
    }

    // Makes a new buffer holding copies of the live elements. The old buffer is untouched,
    // so any other TinyVector still sharing it keeps its values.
    private func copied(toCapacity newCapacity: Int) -> Buffer {
        let fresh = TinyVector.makeBuffer(capacity: newCapacity)
        buffer.withUnsafeMutablePointers { oldHeader, oldElements in
            fresh.withUnsafeMutablePointers { newHeader, newElements in
                // Copy-initialize the first `count` slots (retaining references as needed).
                newElements.initialize(from: oldElements, count: oldHeader.pointee.count)
                newHeader.pointee.count = oldHeader.pointee.count
            }
        }
        return fresh
    }
}

var a = TinyVector<String>()
a.append("x")
a.append("y")             // a: count 2, capacity ≥ 4, sole owner
var b = a                 // a and b share one buffer
b.append("z")             // shared → b copies to its own buffer, then appends
print(a.count, b.count)   // 2 3
print(a[1], b[2])         // y z
```

##### Walk through the program

`ManagedBuffer` allocates a header and a tail of element slots in one heap object. The header records `count`; `capacity` reports how many slots exist, which may be more than requested. `append` copies the buffer when it is full **or** shared, so growth and copy-on-write use the same path. A new element is written with `initialize(to:)`, because the slot holds no value yet; assigning into it would try to destroy a value that does not exist.

`copied(toCapacity:)` initializes the new buffer's first `count` slots from the old ones, leaving the old buffer intact for any other owner. When a buffer's last owner goes away, `deinit` ends exactly `count` element lifetimes. Destroying `capacity` elements would run cleanup on uninitialized memory, a real bug for elements like `String` that hold references. `capacity * 2` assumes capacities far below `Int.max`; a production vector checks that multiplication. Week 08 covers the initialize/assign/deinitialize rules in detail.

#### Program structure

Keep the storage class nested and private, value-facing operations on the struct, and experiments in a test target. A lower-level vector also tracks count, capacity, initialization, alignment, and destruction; keep those responsibilities in one small type with a documented invariant. Never hand out a mutable reference to the storage.

#### Verify it

- Test behavior, not identity: mutate each copy in turn and assert the other is unchanged. Comparing object identities alone misses a mutator that skips the check.
- Count element lifetimes with a test element type whose `deinit` increments a counter, and assert the counter equals the number of elements created.
- Measure mutation patterns, not just assignment: the first write to shared large storage allocates and copies.
- Uniqueness is checked by one thread at a time. Two threads mutating the same variable is still a data race; Swift 6 concurrency checking is the first defense (Week 15).

#### Check your understanding

1. Trace `first` and `second` through each line of the `NumberList` example, drawing which storage each refers to.
2. Add a `removeLast()` to `TinyVector`. Which element lifetime must it end, and what happens to the slot?
3. Why must `append` initialize rather than assign the new slot?

#### Common misunderstandings

- "Cheap assignment means cheap mutation." The first write to shared storage allocates and copies.
- "`isKnownUniquelyReferenced` makes mutation thread-safe." It is a local ownership check, not a lock.
- "Capacity elements exist." Only count elements are live; the rest are raw slots.

#### Discussion question

Which mutation would violate value semantics if the uniqueness step were omitted, and how would a test detect it?

#### Summary

Copy-on-write pairs a value wrapper with shared reference storage. Reads share; every mutation first establishes unique storage. A raw vector also separates capacity from count, initializes new slots, and destroys only live elements. Uniqueness is not synchronization. Week 05 formalizes ownership at call boundaries, and Week 08 covers raw allocation without `ManagedBuffer`.

#### Sources

- [Swift compiler: Optimization Tips](https://raw.githubusercontent.com/swiftlang/swift/main/docs/OptimizationTips.rst): Read the advice on copy-on-write for large values. Compiler-owned document.
- [Swift language: Automatic Reference Counting](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/AutomaticReferenceCounting.md): Read how strong references determine uniqueness. Primary language guide.

## Phase II — Ownership and memory

<a id="week-05"></a>
### Week 05 — Borrowing, consuming, and exclusivity

**You will be able to:**
- Read a function signature and say whether the caller keeps, lends, or gives away a value.
- Predict which uses of a noncopyable value compile after a consuming call.
- Recognize overlapping accesses that violate exclusivity, at compile time and at runtime.
- Explain why ownership rules do not replace concurrency isolation.

#### Why this topic matters

"The function receives a value" hides three different contracts: the callee might only look at it, might take it over, or might change it in place. For ordinary copyable values the compiler quietly copies whenever needed, so the difference rarely shows. For values that must not be copied, such as a file handle or a one-time token, the difference is the whole point. Ownership modifiers make each contract explicit and let the compiler enforce it.

#### Key definitions

##### Borrowing

Temporary, read-only access to an argument. The caller keeps ownership and can use the value afterward.

##### Consuming

Transfer of ownership into the callee. For a noncopyable value, the caller can no longer use it after the call.

##### inout

Exclusive read-write access for the duration of a call. The caller marks the argument with `&`.

##### Exclusivity

The rule that two accesses to the same storage may not overlap in time if at least one of them modifies it.

##### Copyable and noncopyable

Types are `Copyable` by default. Declaring `struct T: ~Copyable` removes that capability, so every transfer of a `T` is a move that the compiler tracks.

##### consume operator

`consume x` ends the lifetime of the binding `x` at that point. Any later use of `x` is a compile-time error.

#### How the idea works

| Convention | Caller's value after the call | Callee may mutate? | Typical use |
|---|---|---|---|
| `borrowing` | Still owned and usable | No | Inspect, compute, print |
| `consuming` | Gone (noncopyable) or copied first (copyable) | Its own copy, yes | Store, transform, close, finish |
| `inout` | Owned, possibly changed | Yes, exclusively | Update in place |

For a copyable value the compiler can satisfy `consuming` by copying, so the caller may still have its value. For a noncopyable value there is no copy to make, so the transfer is visible: the caller's binding becomes unusable.

An **access** is a read or a modification lasting some duration; an `inout` argument is a modification lasting the whole call. Two accesses **conflict** when they touch the same storage, overlap in time, and at least one modifies. For local variables the compiler proves exclusivity statically. For class properties, globals, and variables captured by escaping closures, Swift adds runtime checks that trap on a conflict.

#### Worked example

```text
A resource handle passes through three operations:

inspect(handle)          borrowing: caller still owns handle
update(&counter)         inout:     no other access to counter during the call
finish(handle)           consuming: caller's handle is gone after this line
inspect(handle)          compile-time error: use after consume
```

Each line is a different lifetime story. `inspect` must not keep a pointer to the borrowed value after it returns. `update` cannot overlap a read of the same storage. `finish` takes responsibility for the handle, including any cleanup.

#### Swift example — Transfer a noncopyable token

```swift
// `~Copyable`: the compiler may never make an implicit copy, so every use is tracked.
struct WorkToken: ~Copyable {
    let id: Int
}

// borrowing: read-only access for the duration of the call. The caller keeps the token.
func describe(_ token: borrowing WorkToken) -> String {
    "Token \(token.id)"
}

// consuming: the callee takes ownership. The token's lifetime ends inside this function.
func finish(_ token: consuming WorkToken) -> Int {
    token.id   // copying the Int field is fine; the token itself is never duplicated
}

// inout: exclusive read-write access for the whole call; the result is written back.
func increment(_ value: inout Int) {
    value += 1
}

func demonstrate() {
    let token = WorkToken(id: 7)
    print(describe(token))   // Token 7   (borrowed: still usable afterwards)
    print(finish(token))     // 7         (consumed: `token` is dead from here on)
    // print(describe(token))  // error: 'token' used after consume
    var completed = 0
    increment(&completed)    // `&` marks the exclusive access; nothing else may touch `completed` meanwhile
    print(completed)         // 1
}

demonstrate()
```

##### Walk through the program

`~Copyable` removes implicit copying, so the compiler tracks every use of `token`. `describe` borrows it; afterward the caller still has it. `finish` consumes it; afterward the binding is dead, and uncommenting the last `describe` produces a compile-time error. This is a static relationship: nothing at runtime records that the token was consumed.

Copying `token.id` inside `finish` is fine, because `Int` is copyable; it is the token as a whole that cannot be duplicated. `increment(&completed)` grants exclusive access to `completed` for the call. If anything else read or wrote `completed` during that call, the accesses would conflict.

#### Pitfall — Overlapping accesses

```swift
// Two inout parameters: two modifications that both last the whole call.
func balance(_ a: inout Int, _ b: inout Int) {
    let sum = a + b
    a = sum / 2
    b = sum - a
}

var x = 10
// balance(&x, &x)   // compile-time error: overlapping accesses to 'x'

final class Account { var value = 10 }
func add(_ target: inout Int, reading source: () -> Int) { target += source() }

let account = Account()
// add(&account.value) { account.value }   // traps at runtime: simultaneous accesses
```

Passing `x` twice as `inout` creates two overlapping modifications of the same variable, which the compiler rejects. The class-property case cannot be proved statically, so Swift checks it while running: the closure reads `account.value` while `add` is still modifying it, and the program stops. The fix in both cases is a local snapshot: read into a temporary, then perform one access.

#### Swift example — Ending a copyable binding with consume

```swift
func handOff() -> [String] {
    let names = ["Ada", "Grace"]
    // `consume` ends the `names` binding here and hands its value to `moved`.
    // Arrays are copyable, so this is about intent: no later code can use `names` by mistake.
    let moved = consume names
    // print(names)   // error: 'names' used after consume
    return moved
}

print(handOff())   // ["Ada", "Grace"]
```

##### Walk through the program

`consume` works on copyable values too. It ends the `names` binding, so later code cannot accidentally keep using it, and the array can be handed off without an extra reference. The semantic effect is guaranteed: further use is an error. The performance effect, avoiding a retain or copy, is a likely optimization, not a promise.

#### Program structure

A workflow can have an entry point that creates a token, read-only helpers that borrow it, and one terminal operation that consumes it. Keep the token's state private so outside code cannot fabricate invalid transitions. For a real resource, the noncopyable owner can also clean up in `deinit` (Week 06). Prefer small functions and explicit local snapshots; they make access durations short and easy to reason about.

#### Verify it

- Write the "use after consume" line, read the diagnostic, then delete it. The diagnostic is the evidence that the compiler enforces the contract.
- Runtime exclusivity checks are enabled by default in debug and release builds. Do not disable them to silence a trap; restructure the access instead.
- Do not read borrowing as "passes a raw pointer" or consuming as "zero instructions". Check SIL (Week 18) if the generated code matters.

#### Check your understanding

1. Move a read of `token` below `finish` and explain the diagnostic.
2. Explain why copying `token.id` is allowed while copying the token is not.
3. Rewrite `add(&account.value) { account.value }` so it does what the author intended without a conflict.

#### Common misunderstandings

- "Consuming always moves." For copyable values the compiler may copy instead.
- "Exclusive access is thread safety." Exclusivity is about overlapping accesses in one flow of control; coordinating tasks needs isolation (Week 15).
- "Borrowing lets me keep a reference to the argument." A borrow ends when the call returns.

#### Discussion question

What must the caller stop doing after transferring a noncopyable value, and how does the compiler know?

#### Summary

`borrowing` lends, `consuming` gives away, and `inout` grants exclusive mutation. Noncopyable types make transfers visible and compiler-checked; `consume` ends a binding explicitly. Exclusivity forbids overlapping accesses when one modifies, checked statically where possible and at runtime otherwise. Ownership and thread isolation solve different problems. Week 06 applies these rules to operating-system handles.

#### Sources

- [SE-0377: borrowing and consuming parameter ownership modifiers](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0377-parameter-ownership-modifiers.md): Read the three parameter conventions. Implemented in Swift 5.9.
- [SE-0390: Noncopyable structs and enums](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0390-noncopyable-structs-and-enums.md): Read the noncopyable ownership model. Later proposals extend this design.
- [SE-0366: consume operator](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0366-move-function.md): Read how `consume` ends a binding's lifetime. Implemented in Swift 5.9.
- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Read conflicting accesses and exclusivity. Primary language guide.

<a id="week-06"></a>
### Week 06 — Noncopyable resource owners

**You will be able to:**
- Explain why copying a file descriptor number is dangerous even though it is just an integer.
- Build a noncopyable owner that closes its resource exactly once.
- Add an explicit, throwing close operation alongside automatic cleanup.
- Duplicate a resource correctly, by asking the operating system.

#### Why this topic matters

Operating-system handles look like ordinary integers, but each one carries a responsibility: it must be released exactly once. If two wrappers both believe they own descriptor 7, the second close can hit a different file that was opened later and happened to receive number 7. The problem is duplicated responsibility, not duplicated bits. A noncopyable type lets the compiler enforce "one owner".

#### Key definitions

##### File descriptor

A small integer that indexes a process's table of open resources, such as files, pipes, and sockets.

##### Owned handle

A handle together with the responsibility for releasing it according to its API contract.

##### Move

A transfer of ownership that leaves no second owner behind.

##### RAII

Resource Acquisition Is Initialization: tying a resource's release to the end of an owning value's lifetime.

##### discard self

A statement in a `consuming` method that ends the value's lifetime **without** running its `deinit`, so the method can perform cleanup itself.

#### How the idea works

The owner's initializer acquires the resource and either succeeds with a valid handle or throws without creating an owner. While the owner exists, borrowing methods use the handle. When the owner's lifetime ends, its `deinit` releases the handle. Because the type is noncopyable, the only way to pass it on is a move, which transfers the single cleanup obligation.

Two refinements make the owner production-ready. First, `deinit` cannot throw, so callers who need to know whether close failed need an explicit `consuming func close() throws`, which uses `discard self` to prevent `deinit` from closing a second time. Second, duplication is an operating-system operation: `dup` creates a new descriptor number referring to the same open file, and that new number gets its own owner.

#### Worked example

```text
Owner A holds descriptor 7.
Moving A into B transfers the single close obligation. A is unusable.
Copying the integer 7 into unrelated wrapper C creates a second claimed obligation
without a second OS handle.

A deliberate dup(7) returns descriptor 8, which refers to the same open file.
7 and 8 can be closed independently, but they share OS state such as the file offset.
```

Independent handle ownership does not mean independent underlying state: reading through descriptor 8 advances the offset that descriptor 7 also sees.

#### Swift example — A read handle with automatic and explicit close

This macOS example opens the harmless `/dev/null` device. It belongs in a local command-line target.

```swift
import Darwin

enum HandleError: Error { case open(Int32), duplicate(Int32), close(Int32) }

// Noncopyable: there is exactly one owner, so exactly one close.
struct ReadHandle: ~Copyable {
    private let descriptor: Int32   // private: outside code can't copy the number and close it

    init(path: String) throws {
        // `withCString` lends a NUL-terminated C string for the duration of the call.
        // O_CLOEXEC: the descriptor won't leak into child processes started later.
        let result = path.withCString { Darwin.open($0, O_RDONLY | O_CLOEXEC) }
        // -1 means failure. Read errno right away, before anything else can overwrite it,
        // and throw before an owner exists, so there is nothing for deinit to close.
        guard result >= 0 else { throw HandleError.open(errno) }
        descriptor = result   // from here on, this owner is responsible for closing it
    }

    // Wraps a descriptor that some other call (dup) already opened for us.
    private init(adopting descriptor: Int32) {
        self.descriptor = descriptor
    }

    // Scoped access: the descriptor is valid only inside `body`.
    borrowing func withDescriptor<R>(_ body: (Int32) throws -> R) rethrows -> R {
        try body(descriptor)
    }

    // A second owner requires a second OS descriptor.
    borrowing func duplicate() throws -> ReadHandle {
        let copy = dup(descriptor)
        guard copy >= 0 else { throw HandleError.duplicate(errno) }
        return ReadHandle(adopting: copy)
    }

    // Explicit close that can report failure. `discard self` skips deinit.
    consuming func close() throws {
        let fd = descriptor   // copy the number out first: `self` is about to end
        discard self          // ends the value's lifetime without running deinit
        // Close exactly once, here. Don't retry on error; report it and treat the handle as gone.
        if Darwin.close(fd) != 0 { throw HandleError.close(errno) }
    }

    // Automatic cleanup when the owner simply goes out of scope.
    // deinit can't throw, so a close error here is ignored; call close() to see it.
    deinit { _ = Darwin.close(descriptor) }
}

func inspectDevice() throws {
    let handle = try ReadHandle(path: "/dev/null")
    let second = try handle.duplicate()   // a second OS descriptor with its own owner
    handle.withDescriptor { print("first:", $0) }
    second.withDescriptor { print("second:", $0) }
    try handle.close()        // explicit, reports errors
}                             // `second` is closed by its deinit here

try inspectDevice()
```

##### Walk through the program

`open` returns a nonnegative descriptor or `-1` with `errno` set. The initializer reads `errno` immediately on failure and throws before any owner exists, so an invalid descriptor can never be closed. `O_CLOEXEC` keeps the descriptor from leaking into child processes launched later (Week 13).

`withDescriptor` lends the integer only for the duration of a closure, which discourages storing it. `duplicate` asks the OS for a new descriptor and wraps it in a new owner, so there are now two handles and two obligations. `close()` is `consuming`: after `discard self`, the value's lifetime is over and `deinit` will not run, so the descriptor is closed exactly once, by this method, and any error reaches the caller. `second` is never closed explicitly, so its `deinit` closes it when `inspectDevice` returns, including if an error is thrown first.

#### Pitfall — Retrying close

Do not retry `close` blindly after an error. On Linux, the descriptor is released even when `close` reports `EINTR`, so a retry could close a descriptor number that another thread has just reused. Other systems document different behavior. Report the error and treat the handle as gone.

#### Swift example — Count releases with a ledger

```swift
enum Week06 {
    // Test double for "the operating system": it just counts releases.
    final class Ledger { var released = 0 }

    // Stands in for a real resource owner such as ReadHandle.
    struct Ticket: ~Copyable {
        let ledger: Ledger
        deinit { ledger.released += 1 }   // one release per owner lifetime
    }

    // Takes ownership and does nothing, so the ticket's lifetime ends when this returns.
    static func pass(_ ticket: consuming Ticket) {}

    static func releaseCount() -> Int {
        let ledger = Ledger()
        do {
            let ticket = Ticket(ledger: ledger)
            pass(ticket)   // moved: deinit runs once, inside `pass`; `ticket` is now dead here
        }                  // nothing left to release at the end of the scope
        return ledger.released
    }
}

print(Week06.releaseCount())   // expected: 1
```

##### Walk through the program

The ledger is a test aid that counts how many times a ticket was destroyed. Passing the ticket into `pass` moves it; `pass` ends its lifetime, and its `deinit` runs once. There is no second owner, so there is no second increment. This is the testing pattern for owners: replace the real resource with an observable one and assert the release count. The ledger is not thread-safe; that would need isolation of its own.

#### Program structure

Put the owner in a platform adapter file, domain operations in functions that borrow it, and error reporting in the executable. A Linux adapter imports `Glibc` and checks that platform's close semantics. Expose read operations or scoped borrowing callbacks rather than returning the raw integer; the compiler tracks the owner, not every integer you let escape.

#### Verify it

- Test release counts with a ledger-style fake, including the error path where an operation throws between acquire and release.
- On a real system, compare open descriptor counts before and after a test, for example by listing `/dev/fd` on macOS or `/proc/self/fd` on Linux.
- Check the platform manual for `close` and `dup` semantics on each target you support.

#### Check your understanding

1. Identify the exact line where the cleanup obligation begins in `ReadHandle`.
2. Why must a throwing initializer never leave an apparently valid owner?
3. What extra contract would this owner need before concurrent tasks could use it?

#### Common misunderstandings

- "A descriptor number identifies a file permanently." The OS reuses numbers after close.
- "Destructors can report errors." `deinit` cannot throw; offer an explicit consuming close.
- "Copying the number duplicates the resource." Only `dup` does, and the duplicate shares OS state.

#### Discussion question

Why can copying a descriptor integer be more dangerous than copying an ordinary measurement?

#### Summary

A noncopyable owner encodes one cleanup obligation: the initializer acquires or throws, borrowing methods use, `deinit` releases, and moves transfer responsibility. A consuming `close()` with `discard self` reports errors without double-closing. Duplication is an OS call that creates a separately owned handle. Week 10 uses borrowed descriptors for I/O; Week 16 applies the same thinking to C APIs.

#### Sources

- [SE-0390: Noncopyable structs and enums](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0390-noncopyable-structs-and-enums.md): Read `deinit` and `discard self` for noncopyable types.
- [Linux man-pages: close(2)](https://man7.org/linux/man-pages/man2/close.2.html): Read the notes on errors and why `close` should not be retried after `EINTR` on Linux. Compare local Darwin man pages.
- [Linux man-pages: read(2)](https://man7.org/linux/man-pages/man2/read.2.html): Maintainer-authored Linux API manual: short counts, EOF, and errno.

<a id="week-07"></a>
### Week 07 — Span and inline storage

**You will be able to:**
- Distinguish an owner of storage from a view of it.
- Pass a `Span` to an algorithm instead of copying a collection.
- Explain why a span cannot outlive its owner, and what the compiler does when you try.
- Describe what `InlineArray` stores inline, and why that does not mean "on the stack".

#### Why this topic matters

Many algorithms only need to read a run of elements: sum them, search them, parse them. Passing an `Array` works, but it ties the algorithm to one container type, and slicing or converting can allocate. A span gives read access to contiguous elements from any owner, without copying and without unsafe pointers. The cost is a lifetime rule: the view must not outlive the storage it reads, and Swift checks that at compile time.

#### Key definitions

##### Contiguous storage

Elements stored one after another in memory, spaced by the element type's stride (Week 01).

##### Span

A bounded, read-only, non-owning view of contiguous elements, with a lifetime dependency on its source. Its indices run from 0 to `count - 1`.

##### Lifetime dependency

A compile-time relationship that prevents a value, such as a span, from outliving the value it depends on.

##### InlineArray

A fixed-size collection, written `InlineArray<N, Element>`, whose `N` elements are stored directly inside the containing value rather than in a separate heap buffer.

#### How the idea works

An owner creates and maintains storage; a view grants temporary access to some or all of it. A view must stay within two boundaries: an **index** boundary (only valid positions) and a **lifetime** boundary (only while the owner exists). Avoiding a copy removes neither obligation; it makes the lifetime one visible.

`InlineArray` stores its elements where the `InlineArray` value itself lives. A local `InlineArray` typically lives in the function's frame; one stored in a class instance lives inside that heap object. "Inline" describes the relationship to the containing value, not the stack. The count is part of the type, so `InlineArray<4, Int>` and `InlineArray<5, Int>` are different types, and neither can `append`.

#### Worked example

```text
An owner holds [4, 8, 12, 16]. A helper views the middle two elements.

View indices:      0    1
Owner positions:   1    2
Values:            8   12

The view owns neither element. If the owner is gone, the view is invalid.
```

The view's index 0 refers to the first selected element, not the owner's first element. A pointer-shaped object that remembered the old address would not keep the data alive; a safe view API makes the dependency part of its type.

#### Swift example — Inline storage and a borrowed span

The example needs the Swift 6.4 toolchain required by the course.

```swift
// Takes a read-only view, so it works on any contiguous Int storage without copying it.
// The span can't escape this call: the compiler ties its lifetime to the owner it came from.
func sum(_ values: Span<Int>) -> Int {
    var total = 0
    for index in values.indices {   // 0..<count of the view, not of the whole owner
        total += values[index]      // bounds-checked, like Array
    }
    return total
}

func demonstrateInlineStorage() {
    // The count 4 is part of the type. The four Ints live inside `samples` itself
    // (here, in this function's frame); there is no separate heap buffer and no append.
    var samples: InlineArray<4, Int> = [2, 4, 6, 8]
    samples[0] = 10                   // mutate through the owner before taking a view
    // `samples.span` borrows `samples` only for this expression; while it exists,
    // `samples` can't be mutated.
    print(sum(samples.span))          // 28  (10 + 4 + 6 + 8)
    let heap = [1, 2, 3]              // an Array: elements in a heap buffer
    print(sum(heap.span))             // 6   (same function, different owner)
}

demonstrateInlineStorage()
```

##### Walk through the program

The count `4` is part of `samples`' type; there is no runtime capacity to grow. Indexing is still bounds-checked. Mutation happens through the owner before the span is taken; while a span of `samples` exists, the owner cannot be mutated. `sum` accepts a span, so the same function reads an `InlineArray` and an `Array` with no copy. 10 + 4 + 6 + 8 = 28, and 1 + 2 + 3 = 6.

Each span lives only for the call expression that uses it. That is the lifetime the compiler can prove, and it is enough for an algorithm that reads and returns an owned result.

#### Pitfall — Letting a view escape its owner

```swift
// Rejected by the compiler: the span would outlive the local storage it views.
// func leakView() -> Span<Int> {
//     let local: InlineArray<4, Int> = [1, 2, 3, 4]
//     return local.span
// }

// Correct: return an owned value when the data must outlive the call.
func firstTwo(_ values: Span<Int>) -> [Int] {
    var result: [Int] = []
    for index in 0..<min(2, values.count) { result.append(values[index]) }
    return result
}
```

The commented function tries to return a view of a local that is destroyed when the function returns. Lifetime checking rejects it instead of producing a dangling view. If data must persist, return an owner, such as an array.

#### Swift example — A byte checksum over any contiguous source

```swift
enum Week07 {
    static func checksum(_ bytes: Span<UInt8>) -> UInt32 {
        var sum: UInt32 = 0
        // Widen each byte to 32 bits before adding, so 255 + 2 doesn't overflow a UInt8.
        // `&+=` wraps on purpose if a very long input ever exceeds UInt32.max.
        for i in bytes.indices { sum &+= UInt32(bytes[i]) }
        return sum
    }
}

let packet: [UInt8] = [1, 2, 255]
print(Week07.checksum(packet.span))   // 258
```

##### Walk through the program

Each byte is widened to `UInt32` before adding, so 1 + 2 + 255 = 258 instead of overflowing an 8-bit sum. Wrapping addition (`&+=`) makes the eventual overflow behavior explicit for very large inputs. The checksum reads through a span, so a parser (Week 09) can use the same function on a slice of a larger buffer without copying.

#### Program structure

Use `InlineArray` for models with a truly fixed dimension, such as four coefficients or a 4×4 matrix. Put algorithms that only read in span-taking helpers. Let an outer service own buffers and decide when results must be copied into longer-lived storage; that makes allocation decisions explicit instead of hiding them in every helper.

#### Verify it

- Try the escaping example and read the diagnostic; that is the lifetime check working.
- Confirm API availability against your installed toolchain. Span-related APIs are recent and still being extended.
- Measure allocations in the real calling pattern before claiming a span removed them; a view avoids one copy, not every allocation in the call chain.
- A span is not a concurrency permission. The owner still needs isolation.

#### Check your understanding

1. Change the four numbers and predict the sum.
2. Why does changing the count change the type, while changing one element does not?
3. Name a function that must return an owned array because its result outlives the storage it read.

#### Common misunderstandings

- "Non-owning means always valid." A view is valid only while its owner is.
- "Inline means stack." It means inside the containing value, wherever that lives.
- "A span makes the whole path allocation-free." It removes one copy; measure the rest.

#### Discussion question

What would have to remain alive for a returned view to be valid, and how could an API express that?

#### Summary

An owner holds storage; a span is a bounded, read-only view whose lifetime the compiler ties to the owner. `InlineArray` keeps a fixed count of elements inside its containing value. Algorithms that only read should take spans; results that must persist should be owned. Week 08 shows the unsafe machinery that safe views replace, and Week 09 parses through views.

#### Sources

- [SE-0447: Span](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0447-span-access-shared-contiguous-storage.md): Read owner/view lifetimes and contiguous access. Compile local probes against your toolchain.
- [SE-0453: InlineArray](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0453-vector.md): Read the fixed-size inline representation. The historic filename says vector; the type is InlineArray.

<a id="week-08"></a>
### Week 08 — Unsafe allocation and initialization

**You will be able to:**
- Name the four steps that `Array` performs for you: allocate, initialize, deinitialize, deallocate.
- Choose correctly between initializing and assigning a slot.
- Clean up correctly when initialization fails partway through.
- Read unaligned binary fields without violating alignment rules.

#### Why this topic matters

`Array` hides four separate operations behind one type. Unsafe pointers expose them, and each one has a precondition the compiler no longer checks. Getting them wrong does not always crash: it can leak references, destroy values that never existed, or read garbage. Understanding the states memory moves through is what makes unsafe code reviewable.

#### Key definitions

##### Allocation

Reserving a suitably sized and aligned region of memory. Its contents are uninitialized.

##### Initialization

Beginning the lifetime of a value in a slot that holds no value.

##### Assignment

Replacing the value in a slot that already holds one. The old value is destroyed first.

##### Deinitialization

Ending the lifetimes of values, running any cleanup they need, and leaving the slots uninitialized.

##### Deallocation

Returning the region to the allocator. Values in it must already be deinitialized.

##### Binding

Declaring which type raw memory holds. Typed pointers must only access memory bound to their type.

#### How the idea works

Every slot moves through a cycle:

```text
            allocate                initialize               deinitialize            deallocate
 (nothing) ─────────▶ uninitialized ──────────▶ initialized ─────────────▶ uninitialized ──────────▶ (nothing)
                                                   │    ▲
                                                   └────┘ assign (destroy old, store new)
```

Each operation has a precondition: initialize needs an uninitialized slot; assign needs an initialized one; deinitialize needs initialized slots; deallocate needs an allocation with no live values. For trivial types such as `Int`, a mistake may look harmless. For types holding references, such as `String`, initializing over a live value leaks it, assigning into an uninitialized slot destroys garbage, and skipping deinitialization leaks everything the values own.

Raw memory adds two more rules. Typed access must match the memory's bound type, and typed loads need suitable alignment. External bytes, such as a packet, often place multi-byte fields at arbitrary offsets, so reading them as typed values needs an unaligned load or byte-wise decoding.

#### Worked example

```text
Allocated slots:              5
Successfully initialized:     0, 1, 2
Initialization of slot 3 throws before producing a value.

Cleanup: deinitialize 3 values (slots 0…2), then deallocate the 5-slot region.
Wrong:   deinitialize 5 values — slots 3 and 4 never held values.
```

Capacity controls storage; the initialized prefix controls destruction. The prefix count is part of the safety state.

#### Swift example — Initialize with a possible failure

```swift
func makeLabels(count: Int, _ make: (Int) throws -> String) rethrows -> [String] {
    precondition(count >= 0)
    // Room for `count` Strings. Every slot is uninitialized: raw bytes, no live value.
    let storage = UnsafeMutablePointer<String>.allocate(capacity: count)
    // The safety state: slots 0..<initialized hold live Strings, the rest are raw.
    var initialized = 0
    // Runs on every exit, normal return or thrown error.
    defer {
        storage.deinitialize(count: initialized)   // end only the lifetimes that began
        storage.deallocate()                       // then free the memory (no live values left)
    }
    while initialized < count {
        let label = try make(initialized)          // may throw; `initialized` is still correct
        // The slot is raw memory, so initialize it. Assigning would destroy a value that isn't there.
        (storage + initialized).initialize(to: label)
        initialized += 1                           // count the slot only after it really holds a value
    }
    // Copy into an owned Array. The buffer pointer is just a view of `storage`, which the
    // defer block is about to free, so it must never leave this function.
    return Array(UnsafeBufferPointer(start: storage, count: count))
}

print(makeLabels(count: 3) { "item-\($0)" })   // ["item-0", "item-1", "item-2"]
```

##### Walk through the program

`allocate(capacity:)` reserves space for `count` strings, none of them live. The loop initializes one slot at a time and increments `initialized` only after success. If `make` throws on slot 3, `initialized` is 3, and the deferred block deinitializes exactly three strings before freeing the memory. `String` holds a reference to its storage, so this is the case where counting correctly matters.

On success, `Array(UnsafeBufferPointer(...))` copies the strings into an owned array; then the `defer` block destroys the originals and frees the region. The buffer pointer is a view and must not escape this function. For real code, `Array(unsafeUninitializedCapacity:initializingWith:)` performs the same pattern without a separate copy.

#### Pitfall — Loading a field at an arbitrary offset

```swift
let packet: [UInt8] = [0xFF, 0x34, 0x12, 0x00, 0x00]
let value = packet.withUnsafeBytes { raw in
    // raw.load(fromByteOffset: 1, as: UInt32.self) would require 4-byte alignment at offset 1.
    raw.loadUnaligned(fromByteOffset: 1, as: UInt32.self)
}
print(UInt32(littleEndian: value))   // 4660 (0x1234)
```

`load(fromByteOffset:as:)` requires the address to be aligned for the type; offset 1 is not aligned for `UInt32`, even though the array's start is. `loadUnaligned` has no alignment requirement. It still reads in the machine's byte order, so the result is converted from the format's little-endian order explicitly. Week 09 shows the byte-wise alternative, which needs no unsafe code at all.

#### Program structure

Keep raw allocation in one small storage type with a documented invariant: capacity, which slots are initialized, the element type, and the single release obligation. Expose a safe interface to everything else. Prefer standard scoped APIs (`withUnsafeBytes`, `withUnsafeMutableBufferPointer`, `Array(unsafeUninitializedCapacity:initializingWith:)`) over allocating a second raw buffer.

#### Verify it

- Test partial failure explicitly: inject a `make` closure that throws at each position and count element lifetimes with a counting type (Week 06's ledger pattern).
- Run tests with the Address Sanitizer (`-sanitize=address`) to catch out-of-bounds access and use-after-free on the paths you exercise.
- Rebinding raw bytes to an unrelated type is not a parsing technique; decode external data byte-wise or with unaligned loads.

#### Check your understanding

1. Trace every slot's state in `makeLabels` when `make` throws on index 1.
2. Why must the buffer pointer not be returned from the function?
3. Replace `initialize(to:)` with assignment through the subscript and explain what goes wrong for `String`.

#### Common misunderstandings

- "Deallocate destroys the values." It only frees memory; deinitialize first.
- "An aligned allocation makes every offset aligned." Only offsets that are multiples of the type's alignment are.
- "`assumingMemoryBound` converts bytes." It asserts a binding that must already be true; it does not check or convert.

#### Discussion question

Which slots are legal to read or destroy after construction fails halfway, and where does your code record that?

#### Summary

Allocation, initialization, assignment, deinitialization, and deallocation are separate steps, each with a precondition about slot state. Track the initialized prefix so failure paths destroy exactly the live values. Typed loads need alignment; use unaligned loads or byte-wise decoding for external formats. Week 09 builds a parser that needs none of this unsafe machinery.

#### Sources

- [SE-0107: UnsafeRawPointer API](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0107-unsaferawpointer.md): Read memory binding, initialized versus uninitialized memory, and strict aliasing.
- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Read the safety guarantees unsafe code must preserve. Primary language guide.

<a id="week-09"></a>
### Week 09 — Binary parsing and safety boundaries

**You will be able to:**
- Write a byte reader that cannot read past its input.
- Check an untrusted length field without integer overflow.
- Decode multi-byte integers in a specified byte order.
- Explain what a checksum does and does not establish.

#### Why this topic matters

A binary parser turns bytes into meaning according to a format. The bytes may come from a file, a network, or an attacker. Every length, count, and offset in them is a claim, not a fact. A correct parser establishes that each read is in bounds before performing it, and returns either a fully valid message or an error, never a half-filled structure.

#### Key definitions

##### Cursor

The position of the next byte to read.

##### Remaining length

The number of bytes after the cursor. With the invariant `cursor <= count`, it is `count - cursor` and never negative.

##### Endianness

The order of a multi-byte integer's bytes. Little-endian stores the least significant byte first.

##### Checksum

A value computed over data to detect some accidental changes. It does not prove who sent the data.

#### How the idea works

A format might define a kind byte, a two-byte length, a payload, and a checksum. The length field is input, not permission: before reading `length` bytes, the parser checks it against a format limit and against the remaining bytes. Compare `length <= remaining` instead of computing `cursor + length`, which could overflow for a hostile length.

Keep the cursor private and advance it only after a complete field has been validated. Then the invariant `cursor <= count` always holds, `remaining` is always safe to compute, and a failed read leaves the cursor at the start of the field that failed.

#### Worked example

```text
Input length = 12 bytes; cursor = 8; remaining = 4.
A field declares 6 bytes. 6 > 4, so the parser rejects it before reading.

Two little-endian bytes 0x34, 0x12 decode as 0x34 + 0x12 × 256 = 0x1234 = 4660.
The same bytes read big-endian would be 0x3412 = 13330.
```

The bounds check protects memory access; the byte-order rule determines meaning. A valid checksum cannot repair a read that already went out of bounds.

#### Swift example — A bounded reader and a message decoder

```swift
enum DecodeError: Error, Equatable {
    case truncated, lengthTooLarge, trailingBytes
}

struct ByteReader {
    private let bytes: [UInt8]
    private(set) var offset = 0          // invariant: offset <= bytes.count

    init(_ bytes: [UInt8]) { self.bytes = bytes }

    var remaining: Int { bytes.count - offset }

    mutating func readUInt8() throws -> UInt8 {
        guard remaining >= 1 else { throw DecodeError.truncated }   // check before touching memory
        defer { offset += 1 }        // advance only after the value has been read
        return bytes[offset]
    }

    mutating func readUInt16LE() throws -> UInt16 {
        guard remaining >= 2 else { throw DecodeError.truncated }   // both bytes must exist
        // Assemble from single bytes: no alignment needed, no reliance on the machine's byte order.
        let low = UInt16(bytes[offset])          // widen first, so the shift below can't lose bits
        let high = UInt16(bytes[offset + 1])
        offset += 2
        return low | (high << 8)                 // little-endian: first byte is the low byte
    }

    mutating func readBytes(count: Int, limit: Int) throws -> ArraySlice<UInt8> {
        // 1. Is the declared length allowed by the format at all? (Rejects hostile lengths early.)
        guard count >= 0, count <= limit else { throw DecodeError.lengthTooLarge }
        // 2. Is it actually present? Compare with `remaining`; `offset + count` could overflow.
        guard count <= remaining else { throw DecodeError.truncated }
        defer { offset += count }
        return bytes[offset..<(offset + count)]  // a slice: no copy yet
    }
}

struct Message: Equatable {
    let kind: UInt8
    let payload: [UInt8]
}

// Wire format: kind (1 byte), payload length (UInt16, little-endian), payload bytes.
func decodeMessage(_ input: [UInt8]) throws -> Message {
    var reader = ByteReader(input)               // local reader: a failure leaves nothing half-done
    let kind = try reader.readUInt8()
    let length = try Int(reader.readUInt16LE())  // untrusted: just a claim made by the input
    // The format's own limit (1024) is checked before the input length.
    let payload = try Array(reader.readBytes(count: length, limit: 1024))   // copy out into an owned array
    // Policy: one message per input. Write the policy down; a stream would keep the rest.
    guard reader.remaining == 0 else { throw DecodeError.trailingBytes }
    return Message(kind: kind, payload: payload) // all fields valid, or we threw above
}

print(try decodeMessage([7, 2, 0, 0xAA, 0xBB]))   // Message(kind: 7, payload: [170, 187])
```

##### Walk through the program

Because `offset` can only change inside the reader, and every read checks `remaining` first, `offset <= bytes.count` always holds. Each multi-byte value is assembled from individual bytes, so no alignment or machine byte order is assumed, and each byte is widened to `UInt16` before shifting. `readBytes` checks the declared length against a format limit first, then against the input, so a hostile length of 65,535 fails with `lengthTooLarge` before anything is allocated.

`decodeMessage` returns a complete `Message` or throws. Kind 7, length 2 (bytes `2, 0` little-endian), then two payload bytes. Trailing bytes are rejected, which is one possible policy; a streaming format would instead leave them for the next message. Whatever the policy, write it down.

#### Pitfall — Overflowing the bounds check

```swift
// Wrong: offset + length can overflow Int for a hostile length,
// wrapping to a small number that passes the check.
// guard offset + length <= bytes.count else { throw ... }

// Right: compare against the remaining length, which cannot overflow.
// guard length <= bytes.count - offset else { throw ... }
```

With the cursor invariant in place, `bytes.count - offset` is always safe, and the comparison cannot be fooled by a huge length.

#### Swift example — A tiny packet format with a checksum

```swift
enum Week09 {
    enum PacketError: Error { case malformed }

    // Format: 0x53, version 1, big-endian UInt16 length, payload, 8-bit sum of payload.
    static func parse(_ bytes: [UInt8]) throws -> [UInt8] {
        // 5 = magic + version + 2 length bytes + checksum: the smallest valid packet.
        guard bytes.count >= 5, bytes[0] == 0x53, bytes[1] == 1 else { throw PacketError.malformed }
        let count = Int(bytes[2]) * 256 + Int(bytes[3])   // big-endian: first byte is the high byte
        // The declared length must match the bytes actually present before we slice.
        guard count == bytes.count - 5 else { throw PacketError.malformed }
        let payload = Array(bytes[4..<(4 + count)])       // in bounds thanks to the check above
        // 8-bit wrapping sum (`&+`) compared with the last byte. Catches some corruption; proves nothing about who sent it.
        guard payload.reduce(UInt8(0), &+) == bytes[bytes.count - 1] else { throw PacketError.malformed }
        return payload
    }
}

print(try Week09.parse([0x53, 1, 0, 2, 3, 4, 7]))   // [3, 4]
```

##### Walk through the program

The magic byte and version identify the format. The length is big-endian: `0, 2` means 2. The total length is checked before slicing, so the slice is always in bounds. The payload 3 + 4 = 7 matches the final byte. This sum detects some accidental corruption; it is not CRC32 and not authentication. Anyone can compute it for a forged payload.

#### Program structure

Put primitive reads in `ByteReader.swift`, format rules in a decoder, and validated messages in immutable domain types. Keep file and network I/O separate, so parser tests use small byte arrays. Define policies for unknown tags, string encodings, and trailing bytes explicitly.

#### Verify it

- Test every truncation point: for a valid message of n bytes, each prefix of length 0 through n − 1 must throw.
- Fuzz the decoder with random and mutated inputs and assert it never crashes and never returns a message that fails re-encoding.
- Test maximum-length fields and lengths just above the limit.

#### Check your understanding

1. Feed `decodeMessage` an empty array and a one-byte array; which error does each produce?
2. Why would decoding a Swift struct through a raw pointer add alignment, padding, and byte-order assumptions?
3. For a multi-field message, should a failure leave the cursor at the failed field or roll back the whole message? Document your choice.

#### Common misunderstandings

- "A valid checksum means a trusted message." It detects some corruption; it does not authenticate.
- "Zero-copy parsing is safe parsing." Avoiding copies says nothing about bounds or lifetimes.
- "Locally generated input does not need checks." Files get truncated and formats change.

#### Discussion question

Which facts must be established before advancing a parser cursor, and which part of the code is responsible for each?

#### Summary

A parser is a state machine over untrusted bytes. Keep the cursor private, check lengths against limits and the remaining bytes without overflow, decode integers byte-wise in the format's order, and return a complete value or an error. Checksums detect accidents, not forgeries. Week 14 extends this to input that arrives in pieces.

#### Sources

- [SE-0447: Span](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0447-span-access-shared-contiguous-storage.md): Read how views over contiguous storage support zero-copy parsing with lifetime checks.
- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Read the guarantees a safe parser keeps. Primary language guide.

## Phase III — POSIX systems

<a id="week-10"></a>
### Week 10 — File descriptors and short I/O

**You will be able to:**
- Write read and write loops that handle partial transfers correctly.
- Distinguish end of file, interruption, would-block, and permanent errors.
- Capture `errno` at the right moment.
- Decide which layer turns a short result into a format error.

#### Why this topic matters

`read` and `write` report progress, not completion. Asking to write 10 bytes may write 4. Asking to read 10 may return 3 now and more later. Code that treats one call as "the whole request" works on a quiet laptop and fails under load, on pipes, and on sockets. A reliable loop records exactly how many bytes moved and decides what to do with every possible result.

#### Key definitions

##### Short read or write

A successful call that transfers fewer bytes than requested.

##### EOF

End of input. A `read` asking for a nonzero number of bytes returns 0 when no more bytes will ever arrive.

##### EINTR

"Interrupted": a signal arrived before the call transferred anything. Whether to retry depends on the call; for `read` and `write` it is safe.

##### EAGAIN

"Try again": a nonblocking descriptor cannot make progress right now. A real event loop waits for readiness instead of spinning (Week 15).

##### errno

A thread-local variable holding the error code of the most recent failed call. Any later call may overwrite it.

#### How the idea works

Each call returns one of four outcomes, and each needs a different next step:

| Result | Meaning | Next step |
|---|---|---|
| `n > 0` | `n` bytes transferred | Advance by `n`; continue with the remainder |
| `0` from `read` | EOF | Stop; decide whether the data is complete |
| `-1` with `EINTR` | Interrupted before progress | Retry the same request |
| `-1` with `EAGAIN` | Would block (nonblocking) | Wait for readiness |
| `-1` with other `errno` | Failure | Report the captured code |

The operating system's return value is the only source of truth for progress. For writes, the next call must start after the bytes already sent; starting over would duplicate them.

#### Worked example

```text
Buffer length = 10.
write(fd, buffer[0...], 10)  returns 4  → bytes 0…3 sent
write(fd, buffer[4...], 6)   returns 6  → bytes 4…9 sent, done

read(fd, 10 requested) returns 3, then 4, then 0.
Received 7 bytes, then EOF. Whether 7 is acceptable is the format's decision, not the read loop's.
```

#### Swift example — Read up to a limit from a borrowed descriptor

This macOS helper does not open or close the descriptor; its caller owns it (Week 06).

```swift
import Darwin

enum IOFailure: Error { case system(Int32), noProgress }

// Borrows `fd`: it neither opens nor closes it. Returns at most `limit` bytes.
func readPrefix(from fd: Int32, limit: Int) throws -> [UInt8] {
    precondition(limit >= 0)                     // a negative limit is a caller bug
    var bytes = [UInt8](repeating: 0, count: limit)
    var received = 0                             // progress so far: bytes 0..<received are filled
    while received < limit {
        // Scoped pointer into the array; it is only valid inside this closure.
        let result = bytes.withUnsafeMutableBytes { buffer in
            // Ask only for the unfilled remainder, writing after what we already have.
            Darwin.read(fd, buffer.baseAddress! + received, limit - received)
        }
        if result > 0 { received += result; continue }   // short reads are normal: keep going
        if result == 0 { break }                // EOF: no more bytes will ever come
        let code = errno                        // capture before any other call
        if code == EINTR { continue }           // interrupted before any progress: same request again
        throw IOFailure.system(code)            // anything else (EAGAIN included) is reported
    }
    return Array(bytes.prefix(received))         // only the bytes that actually arrived
}
```

##### Walk through the program

A negative limit is a programming error. For a zero limit the loop never runs. Otherwise the array is nonempty, so `baseAddress!` is valid inside the scoped access, and the pointer never escapes. Each call requests only the unfilled suffix, so short reads append rather than overwrite.

`errno` is copied immediately after failure. `EINTR` retries; `EAGAIN` is reported, because this helper is meant for blocking descriptors and must not spin. An early EOF returns the bytes received so far; a fixed-length decoder above it decides whether that is a truncation error (Week 09).

#### Swift example — Write everything or fail

```swift
func writeAll(_ bytes: [UInt8], to fd: Int32) throws {
    var sent = 0                                  // bytes 0..<sent have been accepted by the OS
    try bytes.withUnsafeBytes { buffer in
        while sent < buffer.count {               // empty input never enters, so baseAddress! is safe
            // Write only what hasn't been sent; restarting at 0 would duplicate bytes.
            let result = Darwin.write(fd, buffer.baseAddress! + sent, buffer.count - sent)
            if result > 0 { sent += result; continue }       // partial write: continue with the rest
            if result == 0 { throw IOFailure.noProgress }    // would otherwise loop forever
            let code = errno                      // capture immediately
            if code == EINTR { continue }         // interrupted: retry the same remainder
            throw IOFailure.system(code)          // e.g. EPIPE when the reader has gone away
        }
    }
}
```

##### Walk through the program

`sent` records the prefix already transferred, and each call writes the remainder. An empty array never enters the loop, so `baseAddress!` is never evaluated for empty storage. A zero return for a nonzero request would otherwise loop forever, so it becomes an explicit error. Writing to a pipe or socket whose reader has closed raises `SIGPIPE`, which terminates the process by default; servers typically ignore that signal or set a per-socket option so the write fails with `EPIPE` instead.

#### Pitfall — Retrying from the beginning

```text
Request: write 10 bytes. First call returns 4.
Wrong retry: write all 10 again → the receiver sees bytes 0…3 twice.
Right retry: write bytes 4…9.
```

#### Program structure

A resource owner opens and closes the descriptor. Transfer helpers borrow it. A decoder interprets the bytes. The executable chooses paths and presents errors. Keeping these separate prevents a parser from closing a handle its caller still needs. Swift task cancellation does not interrupt a blocking `read`; cancellable I/O needs nonblocking descriptors or a deliberate wakeup (Week 15).

#### Verify it

- Test with a fake that returns short counts, `EINTR`, and early EOF in scripted orders; real files rarely produce short reads, so tests must.
- Use a pipe in tests to get genuinely partial reads.
- Check your local man pages; Linux and Darwin differ in some error details.

#### Check your understanding

1. Trace a 10-byte read that returns 3, then 4, then 0. What does `readPrefix` return?
2. Why would a single `read` not establish that a full record arrived?
3. Which layer should turn a short prefix into a format-specific error?

#### Common misunderstandings

- "A successful call transfers the full size." Short transfers are normal.
- "A short read means EOF." Only a return of 0 does.
- "errno can be read whenever convenient." Capture it immediately after the failed call.

#### Discussion question

What goes wrong if a partial write is retried from the beginning, and who would notice?

#### Summary

Read and write return progress. Loop on the remainder, stop on EOF, retry `EINTR`, wait on `EAGAIN`, and report other errors with `errno` captured immediately. Treat zero progress on a write as an error. Week 11 moves from bytes to names, Week 14 turns byte streams into messages, and Week 15 adds readiness.

#### Sources

- [Linux man-pages: read(2)](https://man7.org/linux/man-pages/man2/read.2.html): Read short counts, EOF, and errors. Compare local Darwin man pages.
- [Swift System upstream](https://github.com/apple/swift-system): Read the typed wrappers for descriptors and errno. Use upstream docs before selecting a version.

<a id="week-11"></a>
### Week 11 — Directory traversal and metadata

**You will be able to:**
- Distinguish a path (a name) from the object it currently names.
- Choose between `stat` and `lstat` deliberately.
- Explain time-of-check/time-of-use races and how descriptor-relative operations reduce them.
- Define a traversal policy for links, depth, and errors.

#### Why this topic matters

A path is a name looked up through directories at the moment you use it. Between two uses, another process can rename, delete, or replace what it names. Directory traversal combines naming, metadata, and a policy for symbolic links; getting the policy wrong produces tools that loop forever, escape the directory they were meant to stay in, or act on a different file than they checked.

#### Key definitions

##### Directory entry

A name inside a directory that refers to a filesystem object.

##### Symbolic link

An object containing another path to be resolved, rather than file contents.

##### Metadata

Information about an object: type, size, permissions, timestamps.

##### TOCTOU

Time of check to time of use: a race where something changes between inspecting a name and acting on it.

##### Descriptor-relative operation

An operation such as `openat` that resolves a name relative to an already open directory descriptor, instead of a full path string.

#### How the idea works

`stat` follows a final symbolic link and describes its target; `lstat` describes the link itself. Neither reserves anything: the next operation on the same path string performs a fresh lookup.

The safer pattern is to **act first and check what you actually got**. Open the name relative to a directory you already hold, refuse to follow a link at that step, then call `fstat` on the open descriptor. The checks now describe the exact object you will read, because a descriptor refers to an object, not a name.

```text
Racy:    lstat("root/photos") → "directory"   …   open("root/photos")   (could be a different object)
Safer:   fd = openat(rootFD, "photos", O_NOFOLLOW)   →   fstat(fd)        (checks the object you hold)
```

#### Worked example

```text
A traversal sees root/photos as a directory.
Before it opens that path, another process replaces the entry with a link to /etc.
The earlier observation describes the old entry; opening the path now follows the link.
```

The check and the open are separate events. A tool cannot infer that the second event uses the same object just because the string did not change. Even ordinary search tools need a defined response to disappearing entries and link cycles.

#### Swift example — Inspect an entry without following links

```swift
import Darwin

struct EntryInfo {
    let path: String
    let size: Int64
    let isDirectory: Bool
    let isSymbolicLink: Bool
}

enum MetadataError: Error { case system(Int32), invalidName, notRegularFile }

func inspectEntry(_ path: String) throws -> EntryInfo {
    var metadata = stat()                       // a zeroed C `struct stat` for lstat to fill in
    // lstat, not stat: if the final component is a symbolic link, describe the link itself.
    let result = path.withCString { lstat($0, &metadata) }
    guard result == 0 else { throw MetadataError.system(errno) }   // never read fields after a failure
    // st_mode packs the file type and the permission bits; S_IFMT keeps only the type.
    let kind = metadata.st_mode & mode_t(S_IFMT)
    return EntryInfo(path: path,
                     size: metadata.st_size,    // for a directory this is NOT the size of its contents
                     isDirectory: kind == mode_t(S_IFDIR),
                     isSymbolicLink: kind == mode_t(S_IFLNK))
    // This describes the entry at the moment of the call. By the next call it may have changed.
}
```

##### Walk through the program

`stat()` creates a zeroed imported C structure, which `lstat` fills. On failure the function throws before reading any field. Masking `st_mode` with `S_IFMT` extracts the file type; the remaining bits are permissions. Because this is `lstat`, a final symbolic link reports as a link. A directory's `st_size` is not the total size of its contents; name report fields honestly.

#### Swift example — Open a child name without following links

```swift
func openRegularFile(in directory: Int32, name: String) throws -> Int32 {
    // Exactly one path component: no "a/b" (would walk through intermediate links),
    // no "." (this directory again) and no ".." (would climb out of `directory`).
    guard !name.isEmpty, !name.contains("/"), name != ".", name != ".." else {
        throw MetadataError.invalidName
    }
    // Resolve `name` relative to a directory we already hold open, not by a full path.
    // O_NOFOLLOW: fail if the entry is a symbolic link instead of following it.
    let fd = name.withCString { openat(directory, $0, O_RDONLY | O_NOFOLLOW | O_CLOEXEC) }
    guard fd >= 0 else { throw MetadataError.system(errno) }
    // Act first, then check: fstat describes the object we actually opened,
    // so a rename or swap of the name after this point can't change what we read.
    var info = stat()
    guard fstat(fd, &info) == 0 else {
        let code = errno                        // capture before close() can overwrite errno
        _ = close(fd)                           // every failure path closes what it opened
        throw MetadataError.system(code)
    }
    guard info.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG) else {   // e.g. a directory or a device
        _ = close(fd)
        throw MetadataError.notRegularFile
    }
    return fd   // caller wraps it in an owner (Week 06)
}
```

##### Walk through the program

Restricting `name` to a single component means `openat` resolves exactly one step from a directory the caller already holds; `..` and embedded slashes could otherwise climb out. `O_NOFOLLOW` makes the open fail if that final component is a symbolic link. `fstat` then checks the object actually opened, so a swap after the open cannot change what is read. Every failure path closes the descriptor before throwing. A full traversal repeats this step by step, opening each directory relative to its parent.

#### Program structure

Separate an entry enumerator, a metadata adapter, a policy (descend or skip, follow links or not, maximum depth, how to report permission errors), and a reporter. Following links needs cycle detection, for example by remembering device and inode pairs. String prefix checks are not containment checks: `/data2` starts with `/data`, and link resolution can escape any prefix.

#### Verify it

- Build fixtures with a broken link, a link cycle, an unreadable directory, and a name with invalid UTF-8 bytes, and assert the traversal's documented response to each.
- Simulate a swap in a test: replace a file with a link between enumeration and open, and assert the safe open refuses it.
- The helpers here teach the pieces; a traversal is not escape-proof until every step is descriptor-relative.

#### Check your understanding

1. Classify a broken link, an unreadable directory, and a directory renamed mid-traversal as expected environmental outcomes or bugs.
2. Why does `openRegularFile` reject `..` even though `O_NOFOLLOW` is set?
3. What can change between reading metadata by path and opening the same path?

#### Common misunderstandings

- "A path string identifies a file." It names whatever is there at lookup time.
- "Filenames are valid Unicode." On Unix filesystems they are bytes; converting can lose information.
- "Checking first then opening is safe." Act on a descriptor, then check it.

#### Discussion question

Which single operation in your traversal would you make descriptor-relative first, and why that one?

#### Summary

Paths are names; descriptors are objects. `lstat` observes links, `stat` follows them, and neither reserves anything. Open relative to a held directory with `O_NOFOLLOW`, then `fstat` what you opened. Traversal needs explicit policies for links, depth, cycles, and errors. Week 12 maps file contents into memory.

#### Sources

- [Linux man-pages: stat(2)](https://man7.org/linux/man-pages/man2/stat.2.html): Read the difference between `stat`, `lstat`, and `fstat`. Compare local Darwin man pages.
- [Swift System upstream](https://github.com/apple/swift-system): Read typed file paths and descriptors.

<a id="week-12"></a>
### Week 12 — Virtual memory and mmap

**You will be able to:**
- Explain what a mapping is and why mapping a file does not read it all.
- Release a mapping correctly and know which event invalidates its addresses.
- Compute a page-aligned window for an arbitrary file range.
- Name the hazards of mapping a file that can change.

#### Why this topic matters

Every address a process uses is virtual: the operating system translates it through a page table to physical memory or backing storage. `mmap` adds an entry to that table, making a file or fresh memory appear at an address range. That can avoid copying through `read`, but its costs move to page faults, and its failures move from return codes to crashes.

#### Key definitions

##### Virtual address

An address interpreted through the process's mappings.

##### Page

The unit, typically 4 or 16 KiB, in which the OS maps and protects memory.

##### Page fault

A trap to the OS when an access needs handling, such as loading a page from the file.

##### Mapping lifetime

The interval during which a mapped range is valid, from a successful `mmap` until `munmap`.

##### Anonymous mapping

A mapping backed by zero-filled memory rather than a file.

#### How the idea works

`mmap` reserves an address range and records where its contents come from. Nothing is read yet. When the program first touches a page, a page fault loads it. Access pattern and cache state therefore dominate the cost: sequential access over warm pages is cheap; random access over cold pages pays a fault each time.

A file mapping and its descriptor have separate lifetimes: after `mmap` succeeds, closing the descriptor does not unmap anything. `munmap` does, and any pointer into the range becomes invalid. A mapping is also not a snapshot: if another process truncates the file, touching pages past the new end raises a signal such as `SIGBUS`, which Swift's `throw` cannot catch.

Mapping offsets must be page-aligned. To map bytes starting at an arbitrary offset, map from the page boundary below it and remember the displacement.

#### Worked example

```text
Page size 4096. Want 100 bytes starting at file offset 5000.

Aligned file offset = 5000 − (5000 mod 4096) = 4096
Displacement        = 5000 − 4096 = 904
Mapping length      = 904 + 100 = 1004
The wanted bytes start at (mapping address + 904).
```

#### Swift example — Copy bytes from a read-only mapping

This macOS helper borrows an open regular-file descriptor. The caller must ensure the range exists and the file is not truncated during the call.

```swift
import Darwin

enum MappingError: Error { case failed(Int32) }

func copyMappedBytes(fd: Int32, length: Int) throws -> [UInt8] {
    precondition(length >= 0)
    guard length > 0 else { return [] }          // mmap rejects zero-length mappings
    // nil: let the kernel pick the address. PROT_READ: read-only. MAP_PRIVATE: our writes
    // (none here) would never reach the file. Offset 0 is page-aligned, as mmap requires.
    // Nothing is read yet; pages load on first touch.
    let address = mmap(nil, length, PROT_READ, MAP_PRIVATE, fd, 0)
    // Failure is the MAP_FAILED sentinel, not nil, so check for it explicitly.
    guard address != MAP_FAILED, let address else {
        throw MappingError.failed(errno)
    }
    // The mapping lives until munmap, not until fd is closed. Unmap on every exit.
    defer { _ = munmap(address, length) }
    // Fine here: this memory is only ever accessed as bytes.
    let bytes = address.assumingMemoryBound(to: UInt8.self)
    // Copy into an owned Array: the mapping (and any pointer into it) is gone after the defer runs.
    // Touching each page here is what actually reads the file.
    return Array(UnsafeBufferPointer(start: bytes, count: length))
}
```

##### Walk through the program

A zero length returns early, because zero-length mappings are invalid. Failure is signaled by the `MAP_FAILED` sentinel, not by `nil`. After success, `defer` guarantees `munmap` on every exit. The buffer pointer is a view of the mapping; building an `Array` copies the bytes into owned storage so the result survives the unmap. `assumingMemoryBound(to: UInt8.self)` is appropriate here because the region is only ever accessed as bytes.

`MAP_PRIVATE` with read-only protection means this process never writes the file. It does not freeze the file against other processes; a production mapped-file type must document or enforce that stability.

#### Swift example — Plan a page-aligned window

```swift
enum Week12 {
    struct MappingWindow: Equatable {
        let fileOffset: Int
        let length: Int
        let displacement: Int
    }

    static func window(offset: Int, length: Int, pageSize: Int) -> MappingWindow? {
        guard offset >= 0, length > 0, pageSize > 0 else { return nil }
        let aligned = offset - offset % pageSize   // round down to the page boundary: 5000 → 4096
        let displacement = offset - aligned        // where the wanted bytes start inside the mapping: 904
        // Map the extra leading bytes too; detect overflow for a huge length.
        let (total, overflow) = length.addingReportingOverflow(displacement)
        guard !overflow else { return nil }
        // Map `total` bytes at `aligned`, then read from (mapping address + displacement).
        return MappingWindow(fileOffset: aligned, length: total, displacement: displacement)
    }
}

if let w = Week12.window(offset: 5000, length: 100, pageSize: 4096) {
    print(w.fileOffset, w.length, w.displacement)   // 4096 1004 904
}
```

##### Walk through the program

The function reproduces the worked example and rejects invalid inputs and overflow. In a real call, use the system's page size (`getpagesize()` or `sysconf(_SC_PAGESIZE)`) rather than a constant, map `w.length` bytes at `w.fileOffset`, and read from `address + w.displacement`. Apple silicon Macs use 16 KiB pages, so hard-coding 4096 is a portability bug.

#### Program structure

A mapped-file type owns the address and length and unmaps exactly that region. Expose scoped reads, decoded values, or owned copies, never a raw pointer that can outlive the mapping. Keep parsers independent of where bytes came from: `read`, a mapping, or a test array. Writable shared mappings raise durability questions; `munmap` is not a promise that data reached the disk.

#### Verify it

- Compare mapped and buffered reading with the same file, same cache state (cold and warm runs reported separately), and the same access pattern.
- Test truncation explicitly in a child process if your design claims to tolerate it.
- Query the page size at runtime in tests on each target.

#### Check your understanding

1. Why does the first example return an owned array, even though mapping is described as avoiding copies?
2. Compute the window for offset 8192, length 10, page size 4096.
3. Which event ends the validity of an address returned by `mmap`: closing the descriptor, or unmapping?

#### Common misunderstandings

- "mmap reads the file into RAM." It maps pages that load on first touch.
- "Mapped access is always faster than read." It depends on access pattern and cache state.
- "A private mapping is a snapshot." Truncation by another process can still fault.

#### Discussion question

For a 2 GB log file searched once from start to end, would you map or read in chunks, and what would you measure to decide?

#### Summary

A mapping makes file or anonymous pages addressable; pages load on first touch. The mapping outlives its descriptor but not `munmap`. Offsets must be page-aligned, so plan windows with a displacement. Mappings are not snapshots, and truncation faults are not Swift errors. Week 13 moves from memory to processes.

#### Sources

- [Linux man-pages: mmap(2)](https://man7.org/linux/man-pages/man2/mmap.2.html): Read mapping lifetime, flags, alignment, and truncation caveats. Linux details are not automatically Darwin guarantees.
- [Linux man-pages: read(2)](https://man7.org/linux/man-pages/man2/read.2.html): Compare the buffered-read alternative.

<a id="week-13"></a>
### Week 13 — Processes, pipes, and cancellation

**You will be able to:**
- Launch a fixed executable with an argument array, without a shell.
- Drain a child's output before waiting, and explain the deadlock otherwise.
- Distinguish launch failure, nonzero exit, and signal termination.
- Explain which lifetimes a timeout or cancellation must resolve.

#### Why this topic matters

A child process is a separate program with its own memory, descriptors, and lifetime. Pipes connect its output to yours, but a pipe holds only a limited amount of data. If the child fills it while you wait for the child to exit, both sides wait forever. Process management is therefore a lifecycle problem: start, drain, stop, reap, and report.

#### Key definitions

##### Argument vector

The explicit list of arguments passed to a program, with no shell interpreting quotes, pipes, or substitutions.

##### Pipe

A bounded byte channel with a read end and a write end.

##### Exit status

How a child ended: a normal exit with a code, or termination by a signal.

##### Reaping

Collecting a terminated child's status so the OS can release its process-table entry.

#### How the idea works

```text
parent                              child
run()   ───────────── spawn ─────▶  starts, writes to stdout pipe
read until EOF  ◀──── bytes ──────  writes … closes stdout on exit
wait for exit   ◀──── status ─────  exits
```

Reading must happen while the child runs, because a full pipe blocks the child's writes. If both stdout and stderr are piped, both must be drained concurrently; draining one to EOF while the other fills deadlocks the same way. Output limits protect the parent from unbounded memory use, and a timeout policy must cover the whole lifecycle: request termination, wait for exit, and reap. Sending a signal does not prove the child stopped, and stopping the direct child does not stop its descendants.

In a multithreaded parent, spawning (as Foundation's `Process` and `posix_spawn` do) avoids running arbitrary code between fork and exec.

#### Worked example

```text
The parent calls waitUntilExit() before reading.
The child writes more output than the pipe can hold, then blocks on write.
The parent never reads, so the child never exits, so the wait never returns.
```

The deadlock comes from the order of operations, not from a slow child.

#### Swift example — Run a fixed program and drain its output with a limit

This standalone macOS example runs only `/bin/echo` with a fixed argument.

```swift
import Foundation

enum ProbeError: Error { case outputTooLarge }

struct ProbeResult {
    let status: Int32
    let exitedNormally: Bool
    let output: String
}

func runEcho(limit: Int = 64 * 1024) throws -> ProbeResult {
    let process = Process()
    // A fixed executable and a separate argument array: no shell, so nothing is re-parsed.
    process.executableURL = URL(fileURLWithPath: "/bin/echo")
    process.arguments = ["hello"]
    let pipe = Pipe()
    process.standardOutput = pipe                 // the child's stdout → our read end
    process.standardError = FileHandle.nullDevice // discard stderr: only one pipe to drain
    try process.run()                             // throws only if the launch itself fails

    // Drain while the child runs; stop if it exceeds the limit.
    // (Waiting first would deadlock once the child fills the pipe buffer.)
    let reader = pipe.fileHandleForReading
    var data = Data()
    // read(upToCount:) returns whatever is available, up to 4096 bytes;
    // an empty chunk means EOF: the child closed its end, usually by exiting.
    while let chunk = try reader.read(upToCount: 4096), !chunk.isEmpty {
        if data.count + chunk.count > limit {
            process.terminate()          // ask the child to stop (SIGTERM)...
            process.waitUntilExit()      // still reap the child
            throw ProbeError.outputTooLarge
        }
        data.append(chunk)
    }

    process.waitUntilExit()              // output fully drained; now collect the exit status
    return ProbeResult(status: process.terminationStatus,
                       exitedNormally: process.terminationReason == .exit,
                       output: String(decoding: data, as: UTF8.self))
}

print(try runEcho())   // status 0, exitedNormally true, output "hello\n"
```

##### Walk through the program

The executable URL and argument array are separate; no shell parses anything. `run()` throws if the launch itself fails, which is a different failure from a child that starts and exits with a nonzero code. stderr goes to the null device, so only one pipe needs draining. The loop reads in chunks until EOF, which arrives when the child closes its end, usually by exiting. Exceeding the limit terminates the child and still waits for it, so it is reaped.

`terminationReason` distinguishes a normal exit from death by signal. The synchronous waits are acceptable in a command-line demonstration; on a UI thread they would freeze the interface.

#### Program structure

A production process adapter defines the approved executable, argument validation, environment, working directory, output limits, timeout, termination escalation, and descendant handling. Completion means both that the process ended and that its streams were drained. Keep the adapter separate from lesson content and UI; a curriculum instruction is not authorization to run a program.

#### Verify it

- Test with a fixture program that writes more than a pipe holds (for example 1 MB) to prove draining works.
- Test launch failure (a missing executable), nonzero exit, and signal termination as three distinct outcomes.
- Test that a cancelled or timed-out run leaves no child behind, including grandchildren, if your design claims that.

#### Structured concurrency — task lifetimes before syntax

This supplement extends the lecture from operating-system processes to Swift tasks. A process, a thread, and a task have different lifetimes. A task is an asynchronous unit of work scheduled by Swift; creating one does not create a thread. Concurrency permits overlapping progress; parallelism means simultaneous execution, and the source code does not guarantee it.

##### Learning route and toolchain

Read this supplement before the isolation supplement in Week 15. You should already understand throwing functions, closures, value types, and ARC. Work in Swift 6 language mode. The academy's root package selects `.v6` with no explicit default actor isolation or upcoming-feature overrides, and the snippet checker uses `swiftc -swift-version 6`. A different project's isolation and feature settings can change isolation inference.

An `async` declaration permits suspension. `await` marks a **possible** suspension point; it neither creates a task nor guarantees suspension or background execution. Two awaited calls written one after another run sequentially. Suspension frees the thread for other work, but synchronous file I/O, a semaphore wait, or a long CPU loop still blocks the thread even inside an async function.

##### Task trees and scope exit

`async let` and task groups create **structured children**. The enclosing scope owns their lifetime and cannot finish until they finish. Cancellation flows down the tree; priority and task-local values are inherited. Priority is scheduling information, not a deadline or ordering guarantee.

| Situation | What happens to children |
|---|---|
| Task-group body returns normally | Remaining children are awaited, **not** cancelled |
| Task-group body throws | Outstanding children are cancelled, then awaited |
| `async let` scope exits without awaiting the value | That child is cancelled, then awaited |

Cancellation is cooperative in every case: a child that ignores it can delay scope exit indefinitely. Swift never forcibly kills a task. When returning an early result from a group, cancel unwanted work explicitly.

##### Fixed fan-out with async let

Use separate bindings when a fixed number of independent operations should overlap. The example models work with a cancellable sleep; it makes no network or performance claim.

```swift
import Foundation

struct LessonPart: Sendable {
    let title: String
}

func readPart(_ title: String) async throws -> LessonPart {
    try Task.checkCancellation()                   // don't start work for a cancelled parent
    try await Task.sleep(for: .milliseconds(1))    // stands in for real work; also observes cancellation
    return LessonPart(title: title)
}

func readPair() async throws -> [LessonPart] {
    // Each `async let` starts a child task immediately; both now run concurrently.
    // They are structured: they can't outlive this function.
    async let introduction = readPart("Introduction")
    async let exercises = readPart("Exercises")
    // Awaits `introduction`, then `exercises`. If one throws, the error appears here, and
    // leaving the scope cancels and awaits the other child before the error propagates.
    let pair = try await (introduction, exercises)
    return [pair.0, pair.1]                        // order chosen by the code, not by finishing time
}
```

`readPair` owns two children, not two escaping handles. The returned order is chosen by the code, independent of which child finishes first. A thrown error propagates when the parent awaits the failing value; unwinding then cancels and awaits any unfinished sibling. If the parent first awaits a slow sibling, it observes a fast failure later. There is no wall-clock schedule to memorize.

##### Dynamic fan-out with a bounded throwing task group

A group fits when the input decides how many children exist. One task per item can exhaust memory or overload a service, so seed a fixed window and add one replacement each time a result is consumed. At most `limit` children are outstanding, counting completed children whose results have not been consumed.

```swift
import Foundation

enum BatchFailure: Error { case invalidLimit }

func loadSummary(_ id: Int) async throws -> String {
    try Task.checkCancellation()
    try await Task.sleep(for: .milliseconds(1))
    return "Lesson \(id)"
}

func summaries(ids: [Int], limit: Int) async throws -> [String] {
    guard limit > 0 else { throw BatchFailure.invalidLimit }   // fail before starting any work
    // Each child returns (input index, result) so the parent can restore input order.
    return try await withThrowingTaskGroup(of: (Int, String).self) { group in
        var next = 0                                     // next input position to start
        var ordered = Array(repeating: "", count: ids.count)   // only the parent writes this
        // Seed the window: start at most `limit` children.
        for _ in 0..<min(limit, ids.count) {
            let index = next                             // immutable copies for the child to capture
            let id = ids[index]
            group.addTask { (index, try await loadSummary(id)) }
            next += 1
        }
        // Results arrive in completion order. A child's error is rethrown here, and leaving
        // the body with an error cancels and awaits the remaining children.
        while let (index, text) = try await group.next() {
            try Task.checkCancellation()                 // stop feeding new work if we were cancelled
            ordered[index] = text
            // One finished, so start one more: never more than `limit` outstanding.
            if next < ids.count {
                let index = next
                let id = ids[index]
                group.addTask { (index, try await loadSummary(id)) }
                next += 1
            }
        }
        return ordered                                   // every child finished: input order restored
    }
}
```

Only the parent mutates `ordered` and `next`. Children capture immutable indices and IDs and return Sendable results. `group.next()` yields results in completion order, and the index restores input order. Empty input returns an empty array; an invalid limit throws before any work. A child failure surfaces through `try await group.next()`, and propagating it out of the body cancels and awaits the rest. This bounds task fan-out only: input and output arrays still use O(n) memory, and a group bounds neither CPU time nor permissions.

##### Cancellation, errors, and cleanup

`cancel()` and `cancelAll()` **request** cancellation. `Task.isCancelled` lets you branch; `Task.checkCancellation()` throws `CancellationError`. Many async APIs, including `Task.sleep`, already observe cancellation. Check between chunks of CPU work and before irreversible side effects. A check is not a transaction: cancellation can arrive just after it.

Do not catch every error and return an empty success. Decide separately how cancellation, transient failures, and invalid input are surfaced or retried, and never use `try?` just to hide cancellation.

`defer` handles synchronous cleanup on every exit; resources needing asynchronous shutdown need an explicit `await` on both success and error paths. `withTaskCancellationHandler` connects cancellation to a legacy cancel method, but its `onCancel` closure is synchronous, can run concurrently with the operation, cannot await an actor, and must use a thread-safe token. The operation still runs if the task was already cancelled, so handle that case before registering.

##### First-result races and timeout limits

For first-success semantics, consume outcomes until one succeeds, cancel the rest, then leave the group, and define what happens if all fail or the input is empty. Merely awaiting the first completed child implements first-**completion**, which can report a fast failure while a slower success was still possible.

A timeout can race the work against a sleeping child and cancel the loser, but the structured scope still awaits the loser. A timeout is therefore not a hard deadline if the work ignores cancellation or blocks a thread. Swift task cancellation does not terminate a `Process`; the process adapter above still needs its own termination policy.

##### Unstructured tasks need an explicit owner

`Task { ... }` creates an unstructured task, even inside another task. It inherits actor context, priority, and task-local values, but not the structured scope lifetime or automatic cancellation. Keep its handle if anyone must cancel or await it, and decide which owner does so; discarding the handle does not stop the task.

`Task.detached` also creates unstructured work and does not inherit actor isolation, task-local values, or priority in the same way. It is not a routine way to make an async operation faster. In Swift 6.2 and later, `@concurrent` explicitly runs an async function off the caller's actor; check the project's feature settings before generalizing how an unannotated `nonisolated async` function behaves.

##### Lifetimes, task-local context, and testing

A task closure can retain its owner for the whole operation. A weak capture followed by `guard let self` before a long `await` keeps a strong reference across that await. For view-owned work, tie cancellation to the view's lifecycle; avoiding a retain cycle does not stop a request. Task-local values suit request IDs and tracing, not shared mutable state or unvalidated authorization.

Test semantics with controlled dependencies, not sleeps. Have a test double signal when children start, hold completion behind explicit async gates, and release chosen results. Check maximum in-flight count, output order, empty input, invalid limit, child errors, cancellation propagation, and shutdown. A cancellation test must wait for the cancelled work to finish and inspect cleanup. Bounded test timeouts catch hangs; they are not evidence that production work meets a deadline.

##### Interview practice — explain the guarantee

1. Replace two sequential awaited loads with two `async let` bindings. Which dependencies permit overlap, and which side effects would make it incorrect?
2. One child throws immediately while the parent first awaits its slow sibling. When can the parent observe the error, and what happens during unwinding?
3. A task-group body returns after the first value. Which work remains alive, and where would you cancel it?
4. A child ignores cancellation forever. Can the structured scope return on time? Compare with terminating a subprocess.
5. A button action creates `Task { ... }` and discards its handle. Identify the owner, isolation, lifetime, and cancellation problems separately.
6. Design a bounded batch-loader test that proves concurrency without depending on exact millisecond delays.

These prompts require no execution; the app has model answers behind **Show Answers**. Keep predictions separate from any experiment you choose to run.

##### Primary reading — structured concurrency

- [Swift language guide: Concurrency](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Concurrency.md)
- [SE-0304: Structured concurrency](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0304-structured-concurrency.md)
- [SE-0317: async let](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0317-async-let.md)
- [SE-0461: Async function isolation and @concurrent](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0461-async-function-isolation.md)

#### Check your understanding

1. Draw the deadlock when a child writes more than a pipe holds while its parent waits without reading.
2. Which resources must be closed on launch failure, on cancellation, and on normal completion?
3. Distinguish terminating the direct child from guaranteeing that no descendant remains.

#### Common misunderstandings

- "Sending a termination signal stops the child." Observe exit and reap it.
- "Exit status and raw wait status are the same." A raw status also encodes signal termination.
- "Cancelling a Swift task stops the process it started." Only the adapter's termination policy does.

#### Discussion question

Why does waiting before reading subprocess output deadlock, and why does piping stderr as well make the problem harder?

#### Summary

A child process has independent memory, descriptors, and lifetime. Pass an argument vector, never shell text. Drain every piped stream concurrently with execution and under a limit, then wait and reap. Launch failure, nonzero exit, and signal death are different outcomes. Swift tasks have their own structured lifetimes, and their cancellation is cooperative; neither replaces process termination. Week 15 adds isolation and event loops.

#### Sources

- [Swift Subprocess upstream](https://github.com/swiftlang/swift-subprocess): Read the process-management package's design. Not bundled or verified by this course.
- [Linux man-pages: posix_spawn(3)](https://man7.org/linux/man-pages/man3/posix_spawn.3.html): Read how spawning combines fork and exec. Compare local Darwin man pages.

<a id="week-14"></a>
### Week 14 — TCP streams and incremental HTTP

**You will be able to:**
- Explain why a TCP read is not a message.
- Write an incremental parser that keeps partial input between reads.
- Distinguish "need more data", "invalid", and "connection closed early".
- Explain why ambiguous framing is a security problem.

#### Why this topic matters

TCP delivers an ordered stream of bytes. It does not preserve the boundaries of the sender's writes. One read can return half a request; another can return the end of one request and the start of the next. HTTP defines where messages begin and end within the stream, and a server must apply those rules to accumulated input rather than to whatever one read happened to return.

#### Key definitions

##### Byte stream

An ordered sequence of bytes with no message boundaries attached to individual reads.

##### Framing

The rules that decide where a message or field begins and ends.

##### Incremental parser

A parser that keeps state when input is incomplete and resumes when more arrives.

##### CRLF

Carriage return followed by line feed (bytes 13, 10), the line ending in HTTP/1.1 syntax. A blank line (CRLF CRLF) ends the header section.

#### How the idea works

An incremental parser has three answers for any input so far: **complete** (here is a message, plus leftover bytes), **need more** (keep the bytes, read again), or **invalid** (reject). The parser must give the same final interpretation for every possible way the network splits the same byte sequence. EOF is a fourth event: if it arrives while a message is incomplete, the message is truncated, not valid.

Limits are part of framing. Without a maximum header size, a client that never sends the blank line makes the server buffer forever. HTTP/1.1 also defines how body length is determined; when `Content-Length` and `Transfer-Encoding` disagree, different servers can disagree about where a message ends, which is how request smuggling works. A small teaching server must reject framing it does not implement.

#### Worked example

```text
A request line arrives in three reads:
  "GET /he"
  "llo HTTP/1.1\r"
  "\n"

After read 1: need more.  After read 2: need more (CR without LF yet).  After read 3: complete.
```

Neither of the first two reads is malformed. Premature EOF after read 2 would be a truncation.

#### Swift example — Accumulate a bounded header

This helper finds the end of the header section only. It is not an HTTP parser: it does not parse fields, bodies, or conflicting length headers.

```swift
enum HeaderError: Error { case tooLarge }

struct HeaderAccumulator {
    private var pending: [UInt8] = []
    private var scanned = 0          // bytes already searched without a match
    let limit: Int

    init(limit: Int = 8192) {
        precondition(limit >= 0)
        self.limit = limit
    }

    /// Returns a complete header (including the final CRLF CRLF), or nil if more input is needed.
    /// Call again with an empty chunk to extract a further header already buffered.
    mutating func append(_ chunk: [UInt8]) throws -> [UInt8]? {
        // Bound memory before buffering: `limit - pending.count` can't overflow, `pending.count + chunk.count` could.
        guard chunk.count <= limit - pending.count else { throw HeaderError.tooLarge }
        pending.append(contentsOf: chunk)
        // `end` is the index of the LAST byte of a candidate "\r\n\r\n" (13 10 13 10).
        // Resume where the last search stopped; the 3-byte look-back still catches a
        // delimiter that was split across chunks. It can't be smaller than 3.
        var end = max(scanned, 3)
        while end < pending.count {
            if pending[end - 3] == 13, pending[end - 2] == 10,
               pending[end - 1] == 13, pending[end] == 10 {
                let header = Array(pending[...end])   // the header, including the blank line
                pending.removeFirst(end + 1)          // keep anything after it: body or next request
                scanned = 0                           // the remaining bytes haven't been searched yet
                return header
            }
            end += 1
        }
        scanned = pending.count                       // everything so far searched; need more input
        return nil
    }
}
```

##### Walk through the program

`end` is the index of the last byte of a possible delimiter. Each search starts where the previous one stopped, so bytes are not rescanned, yet a delimiter split across two chunks is still found because the check looks back three bytes. When a header is found, bytes after it stay in `pending`; they may be a body or the next request, and a higher-level state machine decides which. The limit bounds memory; this simple version bounds total buffered bytes, so it can reject a large chunk even if a short header appears early in it.

#### Swift example — Parse one request line

```swift
enum Week14 {
    enum Parse: Equatable { case incomplete, invalid, get(String) }

    static func requestLine(_ bytes: [UInt8], limit: Int = 8192) -> Parse {
        guard bytes.count <= limit else { return .invalid }   // too long to ever become valid
        // Find the first CRLF. `dropLast()` so that `$0 + 1` is always in bounds.
        guard let end = bytes.indices.dropLast().first(where: { bytes[$0] == 13 && bytes[$0 + 1] == 10 }) else {
            return .incomplete                                 // no line ending yet: wait, don't reject
        }
        // Split on single spaces, keeping empty parts so "GET  /x" (two spaces) is rejected.
        let parts = String(decoding: bytes[..<end], as: UTF8.self)
            .split(separator: " ", omittingEmptySubsequences: false)
        // Accept only what we implement: method GET, an absolute path, version HTTP/1.1.
        guard parts.count == 3, parts[0] == "GET", parts[1].first == "/", parts[2] == "HTTP/1.1" else {
            return .invalid
        }
        return .get(String(parts[1]))
    }
}

let partial = Array("GET /hi HTTP/1.1".utf8)
print(Week14.requestLine(partial))              // incomplete
print(Week14.requestLine(partial + [13, 10]))   // get("/hi")
```

##### Walk through the program

Without CRLF the line is incomplete, not invalid. With it, the line must have exactly three space-separated parts: the supported method, a path starting with `/`, and the supported version. Anything else is rejected rather than guessed. `String(decoding:as:)` replaces invalid UTF-8; a strict parser would reject non-ASCII bytes in the request line instead.

#### Program structure

The socket adapter supplies chunks and close/error events. The parser owns framing state. A connection controller manages timeouts, backpressure (Week 15), and the switch from headers to body. Handlers receive validated requests, never raw socket buffers. This split lets tests feed the parser every possible split of a message without opening a socket.

#### Verify it

- Split each test message at every byte position and assert identical results.
- Test two messages in one chunk, a delimiter split across chunks, a header just under and just over the limit, and EOF mid-header.
- Test conflicting `Content-Length` and `Transfer-Encoding` headers and assert rejection.

#### Check your understanding

1. Split the four-byte delimiter across two chunks and trace `scanned` and `end`.
2. Two headers arrive in one chunk. How does the caller get the second one?
3. Why do leftover bytes belong to protocol state rather than being discarded?

#### Common misunderstandings

- "One recv is one request." Reads have no message boundaries.
- "Incomplete means invalid." Only EOF or a limit makes incomplete input an error.
- "Permissive parsing is friendlier." Disagreement about framing enables smuggling.

#### Discussion question

What state must survive between reads when a line ending is split across them?

#### Summary

TCP is a byte stream; framing rules find messages in it. Keep partial input, answer complete, need-more, or invalid, enforce limits, and treat early EOF as truncation. Reject framing you do not implement. Week 15 schedules many such connections on one event loop.

#### Sources

- [RFC 9112: HTTP/1.1](https://www.rfc-editor.org/rfc/rfc9112): Read message framing, body length (Section 6), and request smuggling (Section 11.2).
- [SwiftNIO upstream](https://github.com/apple/swift-nio): Read how a production framework structures channel handlers and decoders. Not a dependency of the seed code.

<a id="week-15"></a>
### Week 15 — Reactors, backpressure, and event loops

**You will be able to:**
- Explain what a readiness notification does and does not promise.
- Model backpressure with high and low watermarks.
- Bound per-connection memory and per-turn work.
- Reason about actor reentrancy, Sendable, async streams, and continuations.

#### Why this topic matters

One thread per connection is simple but does not scale to many connections. An event loop serves many connections from one thread by doing only the work each connection can make right now, then moving on. That requires three ideas: **readiness** (when to try), **backpressure** (when to stop accepting more work), and **fairness** (how long any one connection may run).

#### Key definitions

##### Readiness

A notification that an operation may make progress now, not that a whole request can finish.

##### Reactor

An event-loop design that waits for readiness events and advances each connection's state machine.

##### Backpressure

Slowing or stopping upstream work when downstream capacity is exhausted.

##### Watermarks

Two thresholds: above the high watermark, pause producing; below the low watermark, resume. The gap prevents rapid toggling.

##### Fairness budget

A limit on how much work one connection may do per turn before others get a chance.

#### How the idea works

A readable socket may yield part of a message; a writable socket may accept part of a buffer. The connection records partial progress and returns to the loop. Readiness can also go stale between notification and attempt, so the nonblocking call's result is authoritative, and `EAGAIN` simply means "wait for the next event".

Without backpressure, a slow client turns output into unbounded memory. With watermarks, crossing the high mark pauses reading from that client (so it stops producing requests), and falling below the low mark resumes it. A budget per turn stops one busy connection from starving the rest. Interest in writable events should follow state: register it only while output is queued, or the loop wakes constantly for nothing.

#### Worked example

```text
Watermarks: high 100, low 40.
Queue 120 bytes → 120 ≥ 100 → pause reads.
Send 50        →  70 > 40  → still paused.
Send 30        →  40 ≤ 40  → resume reads.

Connection A has 6 KiB queued and a 2 KiB budget per turn.
After 2 KiB the loop keeps A's remaining 4 KiB queued and serves B.
```

#### Swift example — Model output pressure

```swift
struct OutputPressure {
    let highWatermark: Int
    let lowWatermark: Int
    private(set) var queuedBytes = 0
    private(set) var shouldPauseReads = false

    init(high: Int, low: Int) {
        precondition(0 <= low && low < high)
        highWatermark = high
        lowWatermark = low
    }

    // Call when bytes are added to the outgoing queue.
    mutating func queued(_ count: Int) {
        precondition(count >= 0 && count <= Int.max - queuedBytes)   // no negative or overflowing counts
        queuedBytes += count
        // At or above the high mark: stop reading from this client so it stops producing work.
        if queuedBytes >= highWatermark { shouldPauseReads = true }
    }

    // Call with the number of bytes the socket actually accepted (not the number attempted).
    mutating func sent(_ count: Int) {
        precondition(0 <= count && count <= queuedBytes)
        queuedBytes -= count
        // Resume only at the LOW mark. The gap between the marks stops reads
        // flapping on and off with every small send.
        if queuedBytes <= lowWatermark { shouldPauseReads = false }
    }
}
```

##### Walk through the program

The initializer enforces `low < high`. Queuing can cross the high mark and pause input; sending reduces the queue, but input resumes only at the low mark. The counters reflect bytes actually queued and actually sent. This is a pure state model: its caller must also enforce a hard maximum queue size, because pausing input does not stop other producers, such as background tasks, from appending.

#### Swift example — A fixed-capacity ring buffer

```swift
struct ByteRing {
    private var storage: [UInt8]
    private var head = 0
    private(set) var count = 0

    init(capacity: Int) {
        precondition(capacity > 0)
        storage = Array(repeating: 0, count: capacity)
    }

    var capacity: Int { storage.count }

    // All or nothing: either every byte fits, or nothing is added and the caller is told.
    mutating func enqueue(_ incoming: [UInt8]) -> Bool {
        guard incoming.count <= capacity - count else { return false }   // full: the producer must back off
        for byte in incoming {
            // The next free slot is `count` positions after `head`, wrapping past the end.
            storage[(head + count) % capacity] = byte
            count += 1
        }
        return true
    }

    // Removes up to `limit` bytes from the front: one turn's budget for this connection.
    mutating func drain(_ limit: Int) -> [UInt8] {
        precondition(limit >= 0)
        let n = min(limit, count)
        var out: [UInt8] = []
        out.reserveCapacity(n)
        for _ in 0..<n {
            out.append(storage[head])
            head = (head + 1) % capacity   // advance the front; no elements are shifted
            count -= 1
        }
        return out
    }
}

var ring = ByteRing(capacity: 4)
print(ring.enqueue([1, 2, 3]))   // true
print(ring.enqueue([4, 5]))      // false: only one slot free
print(ring.drain(2))             // [1, 2]
print(ring.enqueue([4, 5]))      // true: wraps around
print(ring.drain(10))            // [3, 4, 5]
```

##### Walk through the program

The buffer never grows, so memory per connection is bounded by construction. A rejected enqueue leaves existing bytes intact and returns `false`; the producer must react to that signal rather than drop it. Indices wrap with `%`, so draining is O(n) in the bytes drained, unlike `removeFirst` on an array, which shifts every remaining element.

#### Program structure

A connection object owns its parser, output queue, readiness registration, and pressure state, and all of it is mutated serially on one event loop or another explicit isolation boundary. Keep expensive work out of readiness callbacks; blocking there delays every connection on the loop. Unregister closed descriptors, and guard against stale events for a reused descriptor number with a generation counter.

#### Verify it

- Drive the pressure model with scripted queue and send sequences and assert pause/resume transitions.
- Load-test with a deliberately slow client and assert server memory stays bounded.
- Measure wakeups per second with an idle connection to catch permanent writable interest.

#### Structured concurrency — isolation and event lifetimes

Continue here after the task-tree supplement in Week 13. Task structure answers who owns work and when it ends. Isolation answers who may touch mutable state. A program can be free of data races and still have stale results, leaks, or wrong ordering.

##### Actor isolation and reentrancy

An actor protects its state by running isolated code one piece at a time. It does **not** hold the actor for the whole duration of an async method: at each `await`, other calls may run on the actor and change its state. Never assume a value read before a suspension is still current after it. Actor scheduling is not a FIFO contract for independent calls.

This actor uses a revision check to discard results invalidated while loading. Only the actor mutates its dictionary; the value crossing the boundary is an immutable Sendable type.

```swift
struct LessonSummary: Sendable {
    let title: String
}

actor SummaryCache {
    private var revision: UInt64 = 0                 // bumped on every invalidation
    private var values: [Int: LessonSummary] = [:]   // only code inside the actor touches this

    func invalidate() {
        revision += 1                                // anything loading right now is now stale
        values.removeAll()
    }

    func summary(
        id: Int,
        load: @Sendable (Int) async throws -> LessonSummary
    ) async throws -> LessonSummary? {
        if let existing = values[id] { return existing }
        let startedAt = revision                     // remember which "version" this load belongs to
        // Suspension point: while we wait, other calls (including invalidate) may run on the actor.
        let fetched = try await load(id)
        try Task.checkCancellation()                 // the caller may have given up meanwhile
        // Re-check after the await: if the cache was invalidated, this result is stale.
        guard revision == startedAt else { return nil }
        values[id] = fetched                         // no await between the check and the write
        return fetched
    }
}
```

The revision check and the store have no `await` between them, so nothing can interleave. If `invalidate()` ran during the load, the stale result is not stored, and `nil` tells the caller so. The example does not coalesce simultaneous requests for the same ID; that needs shared task handles, removal on failure, and a policy for one caller's cancellation. Revision overflow traps rather than wrapping; choose a generation policy for the expected lifetime.

##### MainActor and Sendable

`@MainActor` describes who owns UI state; it does not make long synchronous work cheap. A `Task { ... }` created in a main-actor context inherits that context, so putting a loop inside it does not move the loop off the main thread.

`Sendable` marks types that are safe to transfer across concurrency boundaries. Immutable structs with Sendable fields make good transfer types. A `let` reference to a mutable class does not make the class immutable. `@Sendable` closures restrict their captures; they do not copy object graphs or change threads. Swift 6 can also prove some transfers safe with region-based isolation and `sending`: that is an ownership-transfer argument, not permission for concurrent aliases. Do not silence diagnostics with `@unchecked Sendable` or `nonisolated(unsafe)`; identify the owner and the boundary value first. The academy's Fluent compatibility exception is specific to operation-local model ownership, not a general pattern.

##### AsyncSequence and a bounded AsyncStream

Use an async function for one eventual result and an `AsyncSequence` for values over time. `for await` consumes a sequence; `for try await` also handles errors. Breaking out of a loop does not necessarily cancel an external subscription; own and close it explicitly.

```swift
func recentReadings() -> AsyncStream<Int> {
    // Holds at most 2 values the consumer hasn't taken yet; older ones are DROPPED, not delayed.
    AsyncStream(bufferingPolicy: .bufferingNewest(2)) { continuation in
        // This closure runs immediately, before anyone starts iterating.
        continuation.yield(10)                       // buffer: [10]
        continuation.yield(20)                       // buffer: [10, 20]
        continuation.yield(30)                       // buffer full: 10 is dropped → [20, 30]
        continuation.finish()                        // no more values; buffered ones still drain
    }
}

func collectReadings() async -> [Int] {
    var result: [Int] = []
    for await value in recentReadings() {            // suspends until a value arrives or the stream ends
        result.append(value)
    }
    return result                                    // [20, 30]
}
```

This producer emits synchronously while the stream is built, before anyone iterates. The policy keeps only the newest two pending values, so 10 is dropped and the consumer sees 20 and 30. `finish()` lets buffered values drain before iteration ends.

`.bufferingNewest` bounds memory by **dropping** values; it does not slow a push producer. For lossless flow control, use a pull-based sequence or a producer that can suspend. A live adapter should inspect `yield`'s result when drops matter, finish on completion, and use `AsyncThrowingStream` to forward failure. `onTermination` connects early termination to unsubscription; it is Sendable and may run outside the actor that created the stream.

##### Checked continuations bridge one callback result

A checked continuation suspends the current task until resumed; it does not create a task. Resume **exactly once** on every path: never resuming leaves the caller suspended forever, and resuming twice violates the contract.

```swift
// A callback API (here it calls back synchronously, before returning).
func legacyReading(completion: (Int) -> Void) {
    completion(42)
}

func reading() async -> Int {
    // Suspends this task until the continuation is resumed. It does NOT start a new task.
    await withCheckedContinuation { continuation in
        legacyReading { value in
            // Must happen exactly once on every path: never → the caller hangs forever;
            // twice → a runtime error ("checked" continuations detect it).
            continuation.resume(returning: value)
        }
    }
}
```

This callback completes synchronously, showing that completion may happen before registration returns. A real adapter must handle registration failure, concurrent callbacks, and cancellation racing with completion; continuation cancellation is not automatic. Use a stream for repeated events, and never block a cooperative thread with a semaphore to turn async work back into sync work.

##### Applied design exercise

Design a screen that loads summaries with a concurrency limit, invalidates cached data, and listens to progress updates. Separate the view's task owner, the cache actor, the Sendable values, the cancellation token, and the stream subscription. Define how a new search stops an older response from replacing newer UI state; check staleness after each suspension as well as cancellation.

##### Interview practice — diagnose before changing code

1. Two callers each read an actor's balance, await approval, then write a new balance. Why does serial actor execution not preserve the invariant? Propose a reservation or revalidation policy.
2. A `let` array holds mutable class instances. Which parts have value semantics, and which identities remain shared? Would a capture list make them Sendable?
3. A UI-owned task strongly captures its owner across a long await. What does weak capture change, and what still needs cancellation?
4. An AsyncStream drops values while the consumer is slow. Distinguish bounded buffering, backpressure, and lossless delivery.
5. A legacy request can call completion twice, and cancellation can also complete it. Draw the states and who wins each transition before writing the bridge.
6. A test passes because a task sleeps briefly before checking actor state. Replace the timing assumption with controlled suspension and explicit signals.

##### Primary reading — isolation and bridging

- [Swift language guide: Concurrency](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Concurrency.md)
- [SE-0306: Actors](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0306-actors.md)
- [SE-0302: Sendable and @Sendable closures](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0302-concurrent-value-and-concurrent-closures.md)
- [SE-0314: AsyncStream and AsyncThrowingStream](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0314-async-stream.md)
- [SE-0300: Continuations](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0300-continuation.md)

#### Check your understanding

1. With high 100 and low 40, queue 120, send 50, send 30. When do reads pause and resume?
2. What rule stops a single producer from appending a million bytes before the watermark takes effect?
3. Which limit protects memory, and which protects other clients' turn to run?

#### Common misunderstandings

- "Nonblocking I/O bounds memory." Only queue limits and backpressure do.
- "Readiness means the operation will succeed." It means try now; the result decides.
- "An actor runs each method to completion." It can interleave at every await.

#### Discussion question

Which limit protects memory, and which separate limit protects other clients' opportunity to run?

#### Summary

Readiness says when to try; the nonblocking result says what happened. Backpressure with watermarks and hard limits bounds memory; per-turn budgets provide fairness. Actors serialize access but interleave at suspension points, so revalidate after `await`. Streams and continuations bridge callbacks, with explicit buffering and exactly-once resumption. Phase IV moves to language boundaries.

#### Sources

- [Linux man-pages: poll(2)](https://man7.org/linux/man-pages/man2/poll.2.html): Read readiness, event flags, and failure cases. Compare local OS documentation.
- [SwiftNIO upstream](https://github.com/apple/swift-nio): Read event-loop, channel, and backpressure concepts from maintainers. Not a dependency of the seed code.

## Phase IV — C, C++, ABI, and Embedded

<a id="week-16"></a>
### Week 16 — C modules, callbacks, and ownership contracts

**You will be able to:**
- Read a C declaration and list the ownership questions it does not answer.
- Pass Swift strings and buffers to C without letting pointers escape.
- Carry Swift state through a C callback with a context pointer.
- Choose between unretained and retained context based on when callbacks can run.

#### Why this topic matters

A C function that links and returns something plausible can still be wrong: it may keep a pointer you thought was temporary, free memory you still use, or call your callback after you have gone. Swift imports C declarations, but not the documentation that says who owns what. The adapter you write around a C library is where that contract becomes code.

#### Key definitions

##### ABI

Application Binary Interface: the low-level agreement for calling functions and laying out values.

##### Pointer/count pair

An address and a length. Together they describe a region, but not who owns it or how long it stays valid.

##### Callback

A function that another component calls, either during an operation or later.

##### Context pointer

An opaque `void *` that a C API passes back to your callback, used to reconnect the callback to Swift state.

##### Unmanaged

A Swift type for moving a class reference through an opaque pointer while managing its retain count by hand.

#### How the idea works

For each pointer parameter or result, a C API answers (in documentation, not in the type) three questions: is it borrowed only for this call, retained by the library, or returned for the caller to free? Swift's scoped APIs, such as `withCString` and `withUnsafeBytes`, provide pointers that are valid only inside a closure, which matches "borrowed for this call" exactly.

A C callback is a plain function pointer: it cannot capture Swift variables. Libraries pass state through a context pointer instead. If the callback runs only during the registering call, the context can be **borrowed** (unretained) as long as the object stays alive through that call. If callbacks can run **later**, the context must be **retained** at registration and released exactly once, after the library guarantees no further callbacks.

```text
Synchronous:  register(cb, ctx) ──▶ cb(ctx) … cb(ctx) ──▶ returns        unretained ctx is enough
Delayed:      register(cb, ctx) ──▶ returns … cb(ctx) … unregister() ──▶ release ctx once
```

#### Worked example

```text
A C operation takes a callback and a context pointer.
Case 1: it calls the callback before returning → borrow the context for the call.
Case 2: it stores the callback for later        → retain at registration; release after unregister completes.

Keeping only the numeric pointer does not keep the object alive.
Retaining without a matching release keeps it alive forever.
```

#### Swift example — Keep a C string scoped

```swift
import Darwin

func cByteLength(of text: String) -> Int {
    // `pointer` is a NUL-terminated UTF-8 copy that exists only inside this closure.
    text.withCString { pointer in
        Int(strlen(pointer))   // bytes up to the first 0 byte, converted to an owned Int before the scope ends
    }
}

print(cByteLength(of: "Swift"))   // 5
print(cByteLength(of: "é"))       // 2 UTF-8 bytes
```

##### Walk through the program

`withCString` provides a temporary null-terminated UTF-8 copy, valid only inside the closure. `strlen` counts bytes up to the first zero byte, not characters, so "é" counts as 2. The result is converted to an owned `Int` before the scope ends; no pointer escapes. A Swift string containing an embedded zero character would be cut short by C string functions, which is why APIs that take a pointer and an explicit length are better for arbitrary data.

#### Swift example — Carry Swift state through a C callback

```swift
// A C function pointer type: (void *context, int32_t value) -> void. It can't capture anything.
typealias VisitCallback = @convention(c) (UnsafeMutableRawPointer?, Int32) -> Void

// Stands in for a C function: void visit_values(visit_callback cb, void *context);
// It calls back synchronously, before returning, and passes our context through untouched.
func visitValues(_ callback: VisitCallback, _ context: UnsafeMutableRawPointer?) {
    for value: Int32 in [3, 5, 8] { callback(context, value) }
}

final class Collector {
    var values: [Int32] = []
}

func collect() -> [Int32] {
    let collector = Collector()
    // Object reference → raw pointer, WITHOUT a retain: we only lend it for this call.
    let context = Unmanaged.passUnretained(collector).toOpaque()
    // Borrowing is safe only if the object stays alive through every callback,
    // so pin it for the duration of the C call.
    withExtendedLifetime(collector) {
        // A closure that captures nothing converts to a C function pointer.
        visitValues({ context, value in
            // Raw pointer → object reference, again without retaining (we didn't retain it either).
            let collector = Unmanaged<Collector>.fromOpaque(context!).takeUnretainedValue()
            collector.values.append(value)
        }, context)
    }   // every callback has run by now; the borrowed context is no longer used
    return collector.values
}

print(collect())   // [3, 5, 8]
```

##### Walk through the program

`@convention(c)` declares a C function pointer type. The closure literal captures nothing, so Swift can convert it to that type; all state arrives through `context`. `passUnretained(...).toOpaque()` turns the object reference into a raw pointer without changing its retain count, and `fromOpaque(...).takeUnretainedValue()` turns it back. That is correct here only because every callback happens inside `visitValues`, and `withExtendedLifetime` guarantees the collector lives through that call.

If the library stored the callback for later, registration would use `passRetained`, and the unregister path would call `Unmanaged<Collector>.fromOpaque(context).release()` exactly once, after the library confirms no callback is running or pending. Releasing twice is as dangerous as never releasing.

#### Program structure

A Swift package exposes C headers through a C target or a module map. Keep the import and all unsafe conversions in one adapter target, and present Swift values and errors to the rest of the program. For each foreign function, write down who creates and releases objects, which threads may call it, and how failures are reported. Copy transient callback data into owned Swift values before returning, and hop to the right actor before touching isolated state: a C callback's thread is not automatically the main actor.

#### Verify it

- Count retains and releases in tests by wrapping the context in a class with a `deinit` probe (Week 02's weak probe works well).
- Run callback tests under the Address and Thread Sanitizers.
- Read the C library's documentation for every pointer parameter; if it is silent, treat that as an open question, not as "borrowed".

#### Check your understanding

1. Why would returning the `withCString` pointer be invalid?
2. Draw the retain and release for a context whose callbacks can run until an explicit unregister completes.
3. What goes wrong if `collect` used `passUnretained` but the library called back after `collect` returned?

#### Common misunderstandings

- "It links, so the contract is right." Linking checks names, not ownership or calling convention.
- "A Swift closure is a C function pointer." Only non-capturing closures convert, and state must travel through a context.
- "The callback runs on the thread I registered from." The library decides.

#### Discussion question

What changes in the ownership contract when a callback may run after the original call returns?

#### Summary

C interfaces carry types and symbols, not ownership. Scoped Swift APIs match borrowed pointers; context pointers carry state to C callbacks. Use unretained context for synchronous callbacks and retained context, released exactly once, for delayed ones. Keep unsafe conversions in one adapter. Week 17 adds C++ object lifetimes.

#### Sources

- [Swift: Mixing Swift and C++](https://www.swift.org/documentation/cxx-interop/): Read supported types and lifetime constraints; much of it applies to C imports too.
- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Read the guarantees an adapter must preserve. Primary language guide.

<a id="week-17"></a>
### Week 17 — C++ value types and RAII boundaries

**You will be able to:**
- Explain RAII and how it maps onto Swift ownership.
- Identify operations that invalidate C++ references while the container survives.
- Design a narrow boundary that returns owned snapshots instead of borrowed internals.
- Set up a package target for C++ interoperability.

#### Why this topic matters

C++ manages resources with constructors and destructors, and exposes internals through references and iterators whose validity depends on what happens to the container next. Swift can import much of C++, but a reference copied into Swift is still a C++ reference with C++ rules. The safest boundaries expose small operations and owned results instead of handing internal storage across.

#### Key definitions

##### Constructor

An operation that initializes a C++ object and may acquire resources.

##### Destructor

An operation that ends an object's lifetime and releases its resources.

##### RAII

Tying cleanup to the lifetime of an owning object, the same idea as Week 06's noncopyable owner.

##### Invalidated reference

A reference or iterator that no longer designates a valid element because the container's storage changed.

#### How the idea works

A container and its element storage have different lifetimes. `std::vector` keeps elements in a heap buffer; when it grows beyond capacity, it allocates a new buffer, moves the elements, and frees the old one. The vector object still exists, but every reference into the old buffer now dangles. Crossing into Swift does not change that.

A boundary that returns **copies** (a count, a sum, a Swift array) has no such dependency. A boundary that returns **views** (references, iterators, spans) must state when they become invalid and must be used within that window.

#### Worked example

```text
A C++ vector holds {1, 2} with capacity 2.
A reference `first` refers to element 0.
push_back(3) exceeds capacity → new buffer, elements moved, old buffer freed.
`first` now refers to freed memory, even though the vector still exists.
```

#### Pitfall — A reference that outlives its storage (C++)

```cpp
#include <vector>

int danglingRead() {
    std::vector<int> values {1, 2};
    int& first = values[0];
    values.push_back(3);   // may reallocate
    return first;          // undefined behavior if it did
}
```

Whether this "works" depends on capacity, allocator, and luck. Exposing `int&` or an iterator to Swift carries the same hazard into Swift code.

#### Swift example — Place a value boundary around an import

The two declarations below form one interoperability example. Put the header in an exported C++ target, and enable C++ interoperability in the Swift target that imports it.

```cpp
// Counter.hpp — exported by the C++ target named CxxSupport
#pragma once
#include <cstdint>

// A plain C++ value type: imported into Swift as a struct that copies like a Swift value.
struct Counter {
    std::int32_t value;                                    // imported as Int32
    // `const`: doesn't modify the object. Imported as a non-mutating Swift method.
    // Signed overflow is undefined behavior in C++, so callers must keep `value` small.
    std::int32_t doubled() const { return value * 2; }
};
```

```swift
// CounterAdapter.swift — requires the CxxSupport module
import CxxSupport

// A pure Swift type: code that uses it needs no C++ at all.
struct CounterSnapshot {
    let doubledValue: Int32
}

// The only place that touches the C++ type. It reads while `counter` is alive and returns
// an owned Swift value: nothing in the result points back into C++ memory.
func snapshot(_ counter: Counter) -> CounterSnapshot {
    CounterSnapshot(doubledValue: counter.doubled())
}
```

##### Walk through the program

The C++ struct is a small value with a `const` method. The Swift adapter calls it while the argument is alive and returns a plain Swift value that borrows nothing. The boundary stays simple even if the C++ side later grows.

C++ signed overflow is undefined behavior, and crossing a language boundary does not make it safe. `doubled()` assumes inputs small enough not to overflow; a production wrapper validates ranges or uses checked arithmetic. Generated Swift names and import rules depend on the compiler and declarations; inspect the generated interface rather than guessing bindings.

#### Program structure

Keep exported headers in the C++ target's public include directory, implementations in its sources, and Swift-facing wrappers in an adapter module. Enable `.interoperabilityMode(.Cxx)` in the Swift target's settings. Domain code should use snapshots or deliberate owner types, not imported templates or borrowed references. Copy data into Swift collections at a clear boundary when Swift must keep it.

#### Verify it

- Inspect the generated Swift interface for the C++ module to see exactly what was imported.
- Test boundary functions under the Address Sanitizer, including after mutations that could invalidate views.
- Check exception behavior, unsupported templates, and thread safety against the official interoperability documentation for your toolchain.

#### Check your understanding

1. Which part of the example needs the C++ target, and which part is ordinary Swift?
2. If `Counter` returned a pointer to an internal array, what new lifetime obligation would callers have?
3. Which C++ operations can invalidate a reference without destroying the container?

#### Common misunderstandings

- "A C++ reference becomes a safe Swift value." It keeps C++ validity rules.
- "C++ exceptions unwind through Swift." Do not assume they do; catch them on the C++ side.
- "`std::vector` assignment is as cheap as Swift `Array` assignment." C++ copies elements eagerly.

#### Discussion question

Which operation can invalidate an element reference without destroying the container, and how would your API prevent misuse?

#### Summary

RAII ties cleanup to object lifetime. Container mutations can invalidate references while the container survives. Prefer boundaries that return owned snapshots; when views are necessary, document their validity window. Configure C++ interop per target and inspect what was imported. Week 18 looks at the compiled output of all this.

#### Sources

- [Swift: Mixing Swift and C++](https://www.swift.org/documentation/cxx-interop/): Read supported types and lifetime and ownership constraints.
- [Swift: mixed-language build setup](https://www.swift.org/documentation/cxx-interop/project-build-setup/): Read SwiftPM C++ interoperability mode and header layout.

<a id="week-18"></a>
### Week 18 — SIL, LLVM IR, and ABI evidence

**You will be able to:**
- Say which compiler representation answers which question.
- Produce SIL, LLVM IR, and assembly for a function and find that function in the output.
- Run a controlled compiler experiment that changes one variable.
- Distinguish ABI stability, source compatibility, and library evolution.

#### Why this topic matters

When someone claims "this generic is specialized" or "this copy is removed", compiler output is the evidence. Each stage of the compiler shows different information, and each listing describes one compiler, one target, and one set of flags. Knowing which stage to read, and what one listing can and cannot prove, turns compiler output from trivia into evidence.

#### Key definitions

##### SIL

Swift Intermediate Language: Swift's own representation, which shows ownership operations, dispatch, and specialization explicitly.

##### LLVM IR

A lower-level, language-neutral representation used for optimization and code generation.

##### Assembly

Target-specific machine instructions.

##### ABI stability

Binaries compiled against one version of a library keep working with later versions of it.

##### Library evolution (resilience)

A build mode in which a library can change internal details, such as adding stored properties, without breaking compiled clients. Clients then cannot rely on the library's layouts or bodies unless the library opts in with `@frozen` or `@inlinable`.

#### How the idea works

```text
Swift source ──▶ SIL (raw) ──▶ SIL (optimized) ──▶ LLVM IR ──▶ assembly
                 ownership, dispatch, specialization     │          target instructions
                                                         └ low-level operations, calls, memory
```

| Question | Read |
|---|---|
| Was this generic specialized? Is this call direct or a witness lookup? Is there a retain? | Optimized SIL |
| What memory operations and calls remain after Swift-specific lowering? | LLVM IR |
| Which instructions run on this CPU? Is it vectorized? | Assembly |

Early stages represent every source operation; later stages may remove or merge them. An operation disappearing from optimized output does not mean its semantics vanished: inlining moves a callee's work into the caller.

Library evolution adds a boundary. In a library built for evolution, clients access public structs through accessors and do not know their layout. `@frozen` promises a fixed layout, and `@inlinable` publishes a function body so clients can inline and specialize it. Both trade future flexibility for client performance.

#### Worked example

```text
A source assignment `let b = a` of a class reference.
Raw SIL: a copy (retain) of the reference.
Optimized SIL: the copy is gone, because the optimizer proved `a` is not used afterward.
Observable behavior is unchanged.
```

#### Swift example — A function worth inspecting

```swift
// Things to look for in the compiler output are noted next to each line.
public struct Scale {
    public let factor: Int
    public init(factor: Int) { self.factor = factor }
    public func apply(_ input: Int) -> Int {
        input * factor   // checked multiply: look for an overflow check and a trap branch
    }
}

public func transformed(_ values: [Int], scale: Scale) -> [Int] {
    // The closure captures `scale` by value. Questions for the output: does a closure
    // context remain, is `apply` inlined into the loop, is `map` specialized for Int?
    // Across a library-evolution boundary, clients can't inline this without @inlinable.
    values.map { scale.apply($0) }
}
```

##### Walk through the program

`Scale` is a small immutable value, and `transformed` returns a new array. Ordinary `*` checks for overflow and traps; look for that check in the output. The closure captures `scale` by value. Whether a closure context remains in optimized output, whether `apply` is inlined into the loop, and whether overflow checks survive are exactly the questions SIL and IR answer for a specific build. Built as part of a library with library evolution enabled, a client calling `transformed` could not inline it unless it were `@inlinable`.

#### Swift example — An inspection boundary

```swift
enum Week18 {
    // Keep `dot` as its own function so it's easy to find in SIL, IR and assembly.
    // This controls inlining only; it doesn't choose instructions.
    @inline(never)
    static func dot(_ a: SIMD4<Float>, _ b: SIMD4<Float>) -> Float {
        let p = a * b                    // lane-wise multiply: may become one vector instruction
        return p.x + p.y + p.z + p.w     // horizontal sum: 4 + 6 + 6 + 4 = 20
    }
}

print(Week18.dot(SIMD4(1, 2, 3, 4), SIMD4(4, 3, 2, 1)))   // 20.0
```

##### Walk through the program

The products are 4, 6, 6, and 4, which sum to 20. `@inline(never)` keeps `dot` as a separate function, so it is easy to find in the output. It does not choose instructions: whether the multiplication becomes one vector instruction depends on the target, so check the assembly for each target you care about.

#### Program structure

Save the declaration in a scratch file, generate output with the installed compiler, and keep the source revision, compiler version, target triple, and flags next to it. Typical commands:

```text
swiftc -O -emit-sil Scale.swift -o Scale.sil      # optimized SIL
swiftc -O -emit-ir  Scale.swift -o Scale.ll       # LLVM IR
swiftc -O -S        Scale.swift -o Scale.s        # assembly
```

Search for the function, follow its calls, and look for allocations, retains and releases, overflow checks, and direct versus indirect calls. Confirm a hypothesis with one small source or flag change. These are suggested local steps; the academy does not run compilers.

#### Verify it

- Change one variable at a time (optimization level, module boundary, `@inlinable`) and regenerate.
- Assert observable behavior in tests, not incidental IR text, which changes between compiler releases.
- A visible symbol does not prove a hand-written foreign declaration uses the right calling convention; the C header is the contract (Week 16).

#### Check your understanding

1. Why does an inlined call disappearing from SIL not mean the operation vanished?
2. Compare the same function in a single-module build and in a separately compiled library with evolution enabled. Which difference does your evidence support?
3. Which representation would you read to check a retain, and which to check vectorization?

#### Common misunderstandings

- "This listing shows what Swift does." It shows what one compiler did for one target and flag set.
- "ABI stable means struct layouts never change." Under library evolution, non-frozen layouts can change.
- "Fewer instructions means faster." Measure (Week 03, Week 35).

#### Discussion question

Which representation would help explain an ownership question, and which would show target-specific instructions?

#### Summary

SIL shows ownership, dispatch, and specialization; LLVM IR shows lowered operations; assembly shows instructions. Each listing is evidence for one build. Library evolution hides layouts and bodies from clients unless `@frozen` or `@inlinable` opts in. Run controlled experiments and test behavior, not output text. Week 19 moves to hardware boundaries.

#### Sources

- [Swift compiler: SIL documentation](https://raw.githubusercontent.com/swiftlang/swift/main/docs/SIL/SIL.md): Find ownership and dispatch instructions. Compiler-owned document.
- [Swift compiler: Library Evolution](https://raw.githubusercontent.com/swiftlang/swift/main/docs/LibraryEvolution.rst): Read resilience, `@frozen`, and `@inlinable`. Compiler-owned document.

<a id="week-19"></a>
### Week 19 — Embedded state machines and hardware boundaries

**You will be able to:**
- Model device behavior as a pure state machine with explicit events and outputs.
- Handle stale timer events with generations.
- Separate host-testable logic from target-only evidence.
- Explain why ordinary pointer access is not a hardware register contract.

#### Why this topic matters

Embedded programs combine application logic with hardware: pins, timers, interrupts, and registers. The logic can be written and tested on a laptop if it is kept pure. The hardware parts can only be verified on the board. Mixing them makes both harder: logic bugs hide behind timing, and hardware bugs hide behind logic.

#### Key definitions

##### State machine

A model where events cause transitions between named states and may produce outputs.

##### Debounce

Filtering rapid electrical transitions so one physical press is reported once.

##### Generation

A counter attached to an event source so that late events from an earlier request can be recognized and ignored.

##### Memory-mapped I/O

Device registers exposed at addresses where reads and writes have hardware effects.

##### Volatile access

An access the compiler must perform exactly as written, without merging, reordering, or removing it.

#### How the idea works

A pure controller takes events (press, release, timer fired) and returns outputs (start a timer, report a confirmed press). An adapter turns hardware into events and outputs into hardware actions. Time enters as events, not as calls to a clock, so tests can script any timing.

Timers create a subtle problem: a timer started for one press can fire after that press was released and a new press began. Without a way to tell timers apart, the old timer confirms the new press early. A generation number fixes this: each started timer carries the generation that started it, and the controller ignores timers whose generation is not current.

On the hardware side, a register access must not be optimized away or merged. An ordinary Swift pointer load can be; register access needs a volatile mechanism provided by the target's toolchain or support library.

#### Worked example

```text
Ticks:   press@100 (start timer gen 1)   release@102   press@104 (start timer gen 2)
         timer gen 1 fires@110  → ignore: stale
         timer gen 2 fires@114  → confirmed press
```

A host test establishes exactly this logic. It does not establish interrupt latency, real switch bounce, or correct register addresses.

#### Pitfall — A debouncer without generations

```swift
enum NaiveState { case idle, waiting, held }

// Bug: `waiting` doesn't record which timer it is waiting for.
struct NaiveButton {
    private(set) var state: NaiveState = .idle
    mutating func pressed() { if state == .idle { state = .waiting } }
    mutating func released() { state = .idle }
    mutating func timerExpired() -> Bool {
        guard state == .waiting else { return false }
        state = .held
        return true
    }
}
```

Press, release, press again, then the first press's timer fires: the controller is `waiting`, so it confirms the second press immediately, without a full debounce interval.

#### Swift example — A debouncer with timer generations

```swift
// Pure logic: events in, commands out. No clock, no hardware, so tests can script any timing.
struct ButtonController {
    // `waiting` remembers WHICH timer it is waiting for.
    enum State: Equatable { case idle, waiting(generation: UInt32), held }
    // Commands for the hardware adapter to carry out.
    enum Output: Equatable { case none, startTimer(generation: UInt32), confirmedPress }

    private(set) var state: State = .idle
    private var generation: UInt32 = 0           // tag for the most recently started timer

    mutating func pressed() -> Output {
        guard state == .idle else { return .none }   // bounce while already waiting or held: ignore
        generation &+= 1                         // new timer, new tag (wraps after 2^32 presses)
        state = .waiting(generation: generation)
        return .startTimer(generation: generation)   // adapter starts a timer carrying this tag
    }

    mutating func released() {
        state = .idle                            // any pending timer is now stale
    }

    // The adapter passes back the tag the timer was started with.
    mutating func timerExpired(generation fired: UInt32) -> Output {
        // Honor the timer only if we are still waiting for THIS generation;
        // a timer left over from an earlier press is ignored.
        guard case .waiting(let expected) = state, expected == fired else { return .none }
        state = .held
        return .confirmedPress
    }
}

var button = ButtonController()
print(button.pressed())                         // startTimer(generation: 1)
button.released()
print(button.pressed())                         // startTimer(generation: 2)
print(button.timerExpired(generation: 1))       // none (stale)
print(button.timerExpired(generation: 2))       // confirmedPress
```

##### Walk through the program

Each press from idle increments the generation and asks the adapter to start a timer tagged with it. Release returns to idle. A timer is honored only if the controller is waiting **for that generation**, so the stale timer from the first press is ignored. The generation wraps with `&+=`; after 2³² presses an old timer could collide with a new one, which is acceptable here but worth stating. The outputs are commands for the adapter, so the controller never touches hardware.

#### Program structure

Keep the state machine in a platform-independent file. A board adapter reads pins, schedules timers, and applies outputs; the entry point wires them together. Hardware access belongs to the adapter, with documented register widths, ordering, and interrupt synchronization. Embedded Swift is a constrained compilation mode: available runtime features, allocation, startup code, and linker setup depend on the target.

#### Verify it

- On the host: script event sequences, including stale timers and repeated presses, and assert outputs.
- On the target: build with the selected toolchain and board example, check memory fit, and measure timing with an oscilloscope or logic analyzer.
- Record host results and device results separately. A host pass is not a firmware pass.

#### Check your understanding

1. Trace press, release, timer(1) with `ButtonController`. What is the final state?
2. Which properties can a host test establish, and which need a board?
3. Why is an ordinary pointer write not enough for a device register?

#### Common misunderstandings

- "The simulation passes, so the firmware works." Startup, linking, interrupts, and electrical behavior are untested.
- "Any timer event means time has passed for the current press." Use generations.
- "A pointer store to a register address will happen." Without volatile semantics the compiler may remove or merge it.

#### Discussion question

Which part of a blink, button, and UART demonstration cannot be established by a host-only test?

#### Summary

Model devices as pure state machines with explicit events and outputs, and tag timers with generations to reject stale events. Keep hardware in an adapter with volatile register access. Host tests and device evidence answer different questions; record both. Phase V moves to WebAssembly hosts.

#### Sources

- [Embedded Swift documentation](https://docs.swift.org/latest/documentation/embeddedswift/): Read the supported subset and target requirements for your toolchain.
- [Embedded Swift upstream examples](https://github.com/swiftlang/swift-embedded-examples): Pick one board-specific example and pin a commit.

## Phase V — WebAssembly

<a id="week-20"></a>
### Week 20 — Wasm modules, linear memory, and WAT

**You will be able to:**
- Describe a module's interface as imports, exports, and memory.
- Read a small WAT function.
- Validate an offset and length against linear memory without overflow.
- Explain why in-bounds access is not the same as correct access.

#### Why this topic matters

WebAssembly (Wasm) is a portable instruction format run by a host: a browser, a standalone runtime, or a server. A module cannot do anything the host does not provide. Everything that crosses the boundary is explicit: functions the module imports, functions it exports, and a linear memory both sides can read. Understanding that boundary is the basis for every later Wasm lecture.

#### Key definitions

##### Module

A validated collection of functions, memories, tables, and interface declarations.

##### Import

A function or other facility the host provides to the module.

##### Export

A definition the module makes available to the host.

##### Linear memory

A contiguous, byte-addressed array that the module reads and writes by offset. Accesses outside it trap.

##### WAT

WebAssembly Text format, a readable form of a module.

#### How the idea works

A module that only computes needs no imports. To log, read a file, or draw, it needs a host function. The host instantiates the module by supplying imports, then calls its exports.

Linear memory is bounds-checked as a whole: an access outside the memory traps. But inside the memory, everything is one flat byte array. A wrong offset that stays in bounds silently reads or overwrites another object. Wasm protects the host from the module, not the module from itself.

Wasm integer instructions also have fixed widths and wrap on overflow. A 32-bit `i32` add of `0xFFFF_FFFF + 1` gives 0, while Swift's ordinary `+` traps on overflow.

#### Worked example

```text
A module exports add(i32, i32) -> i32 and imports log(i32).
The host supplies log, instantiates the module, and calls add(2, 3) → 5.
The existence of these functions grants the module no file or network access.
```

#### Swift example — Validate a region of linear memory

The Swift code models offset validation on the host side. It is ordinary Swift, not a Wasm runtime.

```swift
enum RegionError: Error { case outsideMemory }

struct LinearRegion {
    let offset: Int
    let count: Int

    // Validates a region the module claims to use, before the host touches those bytes.
    func checked(in memorySize: Int) throws -> Range<Int> {
        guard offset >= 0, count >= 0,           // negative values are never valid
              offset <= memorySize,              // the start lies inside (or exactly at the end of) memory
              count <= memorySize - offset else { // compare with what remains: offset + count could overflow
            throw RegionError.outsideMemory
        }
        return offset..<(offset + count)         // safe to compute now that the checks passed
    }
}

let region = LinearRegion(offset: 4, count: 3)
print(try region.checked(in: 16))   // 4..<7
```

A minimal WAT module that exports addition and imports nothing:

```wat
;; Exports one function, imports nothing: it can compute, but it can't do I/O.
(module
  (func (export "add") (param i32 i32) (result i32)
    local.get 0    ;; push the first parameter on the operand stack
    local.get 1    ;; push the second parameter
    i32.add))      ;; pop both, push their sum mod 2^32: the function's result
```

##### Walk through the program

The check rejects negative values, an offset beyond the memory, and a count larger than what remains after the offset, using subtraction so a huge count cannot overflow. Once those hold, `offset + count` is safe. In a real binding, Wasm `i32` values arrive as 32-bit integers and must be converted to `Int` deliberately.

In the WAT, `local.get 0` and `local.get 1` push the two parameters, and `i32.add` replaces them with their wrapped 32-bit sum, which becomes the result.

#### Pitfall — Different overflow semantics

```swift
enum Week20 {
    // `&+` wraps around on overflow, exactly like Wasm's i32.add.
    static func i32add(_ a: UInt32, _ b: UInt32) -> UInt32 { a &+ b }   // matches Wasm i32.add
}

print(Week20.i32add(UInt32.max, 1))   // 0
// UInt32.max + 1 with ordinary `+` would trap.
```

When comparing a native Swift reference implementation with Wasm output, match the arithmetic contract. Otherwise a "mismatch" may just be overflow semantics.

#### Program structure

Put deterministic algorithms in a Swift core, Wasm exports and byte encodings in a boundary layer, and file or browser access in host adapters. Document export names, argument widths, ownership of returned memory regions, and how failures are represented. If memory can grow, host-side views of it may need to be reacquired (Week 22).

#### Verify it

- Inspect a built module's imports and exports with a Wasm toolkit before writing host code against assumed names.
- Test the host's region checks with offsets at 0, at the end, and just beyond.
- A native Swift build of the core proves nothing about the Wasm artifact's exports.

#### Check your understanding

1. Why can a valid memory range still contain a malformed message?
2. Which parts of the example are portable Swift, and which are WebAssembly text?
3. What does `i32.add` return for 2³¹ + 2³¹?

#### Common misunderstandings

- "In-bounds means correct." A wrong in-bounds offset corrupts another object.
- "WASI is Wasm." WASI is a host interface; the core format has no system calls.
- "Wasm integers behave like Swift integers." Wasm wraps; Swift traps by default.

#### Discussion question

Which capability must the host provide explicitly, and which calculation can the module perform alone?

#### Summary

A Wasm module's interface is its imports, exports, and linear memory. The host grants every capability. Linear memory bounds protect the host, not the module's own objects. Wasm integer arithmetic wraps. Validate host-side regions with overflow-safe checks. Week 21 compiles Swift to WASI.

#### Sources

- [WebAssembly core specification](https://webassembly.github.io/spec/core/): Read structure, validation, execution, and text format.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Read installation and build steps. Match SDK and compiler exactly.

<a id="week-21"></a>
### Week 21 — Swift to WASI and capability-oriented I/O

**You will be able to:**
- Explain what a Swift SDK provides for cross-compilation.
- Structure a command so its core runs on any target and only adapters touch I/O.
- Explain capability-based access in a WASI runtime.
- Distinguish bytes from characters in portable text processing.

#### Why this topic matters

Cross-compiling builds a program for an environment other than the one running the compiler. A native build passing tells you the code is correct Swift for your Mac; it tells you nothing about whether the Wasm artifact links, starts, or can open the files it needs. WASI runtimes also grant access deliberately: a module sees only the directories and streams it was given.

#### Key definitions

##### Host and target

The host runs the build tools; the target is where the artifact runs.

##### Swift SDK

The target-specific libraries and configuration the compiler needs to build for that target. Its version must match the toolchain.

##### WASI

WebAssembly System Interface: standards-track APIs that runtimes implement to give modules system capabilities.

##### Capability

A specific permission the runtime grants, such as access to one preopened directory.

#### How the idea works

The build combines three pieces that must agree: the compiler, the Swift SDK for the target, and the runtime that will execute the artifact. `swift sdk list` shows installed SDKs; a build selects one with `swift build --swift-sdk <id>`, using an ID from that list. The runtime then decides what the module can reach. Standalone runtimes typically grant directories with a command-line option; a module asking for anything else gets an error, not the native machine's ambient permissions.

Design follows from this: keep the computation pure and portable, and put every capability-dependent step in an adapter that can differ per target.

#### Worked example

```text
The same input bytes enter a native executable and a Wasm module.
Both compute: line count, UTF-8 byte count.
The runtime grants the module one input directory.

Equal outputs validate the shared calculation.
They do not show that the module cannot read outside its directory.
```

#### Swift example — A portable core with injected input

```swift
struct LineSummary {
    let nonemptyLines: Int
    let utf8Bytes: Int
}

// The portable core: takes text, returns a value. No files, no runtime, no capabilities,
// so it builds and behaves the same natively and on Wasm.
func summarize(_ text: String) -> LineSummary {
    // Keep empty pieces, so "nonempty" is decided explicitly below rather than by split.
    let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
    return LineSummary(nonemptyLines: lines.filter { !$0.isEmpty }.count,   // "   " counts as nonempty
                       utf8Bytes: text.utf8.count)    // bytes, not Characters
}

// Presentation stays separate from the calculation.
func present(_ summary: LineSummary) -> String {
    "\(summary.nonemptyLines) nonempty lines, \(summary.utf8Bytes) UTF-8 bytes"
}

print(present(summarize("one\n\ntwo\n")))   // 2 nonempty lines, 9 UTF-8 bytes
```

##### Walk through the program

`summarize` takes a string and returns a value; it knows nothing about files or runtimes. Splitting keeps empty pieces so "nonempty" is explicit: `"one\n\ntwo\n"` splits into `one`, empty, `two`, empty, which gives 2 nonempty lines. A line of spaces counts as nonempty under this contract. The byte count is UTF-8 bytes, not characters. A native adapter could read a file; a WASI adapter could read granted standard input or a preopened directory. Neither changes the core.

#### Swift example — Bytes versus characters

```swift
enum Week21 {
    // Defined over bytes, so every platform computes the same value for the same input.
    static func checksum(_ bytes: [UInt8]) -> UInt32 {
        bytes.reduce(0) { $0 &+ UInt32($1) }   // widen each byte, wrap explicitly on overflow
    }
}

let message = Array("café".utf8)
print("café".count, message.count)    // 4 5
print(Week21.checksum(message))       // 662
```

##### Walk through the program

"café" has four characters but five UTF-8 bytes: 99, 97, 102, 195, 169, which sum to 662. Portable formats should specify bytes. When text is read in chunks, a multibyte character can straddle two chunks, so decode incrementally rather than turning each chunk into a string.

#### Program structure

Use a library target for the core, an executable target for each command adapter, and tests for text edge cases. Record the SDK ID, toolchain, target, runtime and its version, and granted capabilities in build notes. Put input size limits in the adapter, before reading a stream into memory.

#### Verify it

- Run core tests natively; they need no runtime.
- Build the Wasm artifact with the matching SDK and run it in the chosen runtime with only the intended directory granted.
- Test that a path outside the granted directory fails, and record that as runtime evidence.

#### Check your understanding

1. Predict `summarize` for an empty string and for `"\n"`.
2. Which tests need no WASI runtime at all?
3. What evidence would support the claim that the command reads only its preopened directory?

#### Common misunderstandings

- "Installing a compiler installs every target." Each target needs a matching SDK.
- "A denied file access is a parser bug." It may be a missing capability.
- "The macOS SDK can build Wasm." It cannot; use a Wasm Swift SDK.

#### Discussion question

Which artifact and runtime facts are needed beyond a native test pass?

#### Summary

Cross-compiling needs a matching toolchain, SDK, and runtime. WASI runtimes grant explicit capabilities. Keep a pure core and per-target adapters, count bytes rather than characters in formats, and record build and runtime facts. Week 22 adds the browser.

#### Sources

- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Read installation and build steps. Use the installed SDK ID; never guess it.
- [WASI](https://wasi.dev/): Read what WASI is and which preview versions exist.

<a id="week-22"></a>
### Week 22 — Browser hosts and JavaScript lifetimes

**You will be able to:**
- Identify the object graphs that a browser callback connects.
- Tear down a callback registration completely.
- Explain why a typed-array view can become unusable after memory grows.
- Validate JavaScript numbers before converting them to Swift integers.

#### Why this topic matters

A browser-hosted Swift module lives in two worlds: JavaScript's garbage-collected objects and event loop, and the module's linear memory and Swift ownership. Calls cross through a bridge, but lifetimes do not merge. A registered callback can keep a stopped engine alive, and a cached view of memory can stop working after the module allocates more.

#### Key definitions

##### DOM

Document Object Model: the browser's representation of the page.

##### Bridge

A mechanism, such as a binding library, for calls and values to cross between JavaScript and Swift.

##### Typed-array view

A JavaScript object, such as `Uint8Array`, interpreting a region of an `ArrayBuffer`.

##### Callback ownership

Which objects keep a callback, and everything it captures, alive.

#### How the idea works

When Swift registers a JavaScript event listener, the browser holds a JavaScript function that refers to Swift state. That state stays reachable until the listener is removed and the bridge releases its closure. Setting a Swift flag to "stopped" does neither.

JavaScript sees Wasm memory as `memory.buffer`, an `ArrayBuffer`. Growing the memory detaches the previous buffer, so every view created from it becomes unusable; hosts must re-read `memory.buffer` after growth. Pointer-and-length pairs from Swift must be interpreted against the current buffer.

JavaScript numbers are doubles. A value such as 3.5, `NaN`, or 2⁵³ + 2 is a valid number but not a valid Swift `Int` coordinate.

#### Worked example

```text
A canvas host registers an animation-frame callback that refers to the engine.
The engine stores a handle to the host.
Stop must: cancel future frames, remove the callback, and release the bridge closure.
Otherwise the browser keeps calling into, or keeping alive, a "stopped" engine.
```

#### Swift example — Validate a message before using it

```swift
struct HostCommand {
    let x: Int
    let y: Int
}

enum CommandError: Error { case invalidNumber, invalidCoordinates }

// JavaScript numbers are Doubles. `Int(exactly:)` is nil for 3.5, NaN, ±infinity
// and anything outside Int's range: every way a number can fail to be an integer.
func exactInt(_ value: Double) throws -> Int {
    guard let result = Int(exactly: value) else { throw CommandError.invalidNumber }
    return result
}

// Runs at the boundary: untrusted browser values in, a validated Swift value out.
func decodeHostCommand(x: Double, y: Double, width: Int, height: Int) throws -> HostCommand {
    let x = try exactInt(x), y = try exactInt(y)   // 1. are they integers at all?
    // 2. are they inside a real (positive-sized) grid? Upper bounds are exclusive.
    guard width > 0, height > 0, x >= 0, x < width, y >= 0, y < height else {
        throw CommandError.invalidCoordinates
    }
    return HostCommand(x: x, y: y)                 // from here on, the engine can trust it
}

// Row-major index y * width + x, returning nil instead of trapping if it overflows.
func linearIndex(_ command: HostCommand, width: Int) -> Int? {
    let row = command.y.multipliedReportingOverflow(by: width)
    guard !row.overflow else { return nil }
    let index = row.partialValue.addingReportingOverflow(command.x)
    return index.overflow ? nil : index.partialValue
}

print(try decodeHostCommand(x: 3, y: 2, width: 10, height: 10))   // HostCommand(x: 3, y: 2)
// decodeHostCommand(x: 3.5, ...) throws invalidNumber
```

##### Walk through the program

`Int(exactly:)` returns `nil` for fractions, infinities, `NaN`, and values outside `Int`'s range, so one call covers every way a JavaScript number can fail to be an integer. Coordinates are then checked against a positive grid. `linearIndex` guards its own arithmetic. This is the portable Swift side of an adapter, not a specific binding library's API: the browser callback converts its event into these values and passes them on, rather than storing JavaScript objects or pointers.

#### Swift example — Model a registration lifecycle

```swift
enum Week22 {
    struct CallbackRegistry {
        private var next = 0
        private var active: Set<Int> = []
        var count: Int { active.count }

        // Each registration gets its own ID, so an owner can remove exactly its subscription.
        // In a real adapter, this is also where the bridged closure is retained and the
        // browser listener registered.
        mutating func add() -> Int {
            next += 1
            active.insert(next)
            return next
        }

        // Real adapter: unregister from the browser first, then release the closure, once.
        mutating func remove(_ id: Int) {
            active.remove(id)
        }
    }
}

var callbacks = Week22.CallbackRegistry()
let subscription = callbacks.add()
print(callbacks.count)   // 1
callbacks.remove(subscription)
print(callbacks.count)   // 0
```

##### Walk through the program

Each registration returns an identifier, so an owner removes exactly its own subscription. The model shows the bookkeeping a real adapter needs. In a browser, `add` would also retain the bridged closure and register the listener, and `remove` would unregister and then release it. A count of zero in the model does not prove the browser removed a listener or that no callback is already in flight.

#### Program structure

Put browser imports and listener registration in a host module, and simulation state and validation in a portable core. An application controller owns subscription tokens and removes them when a component is disposed; "the callback is weak" does not unregister a listener. When bulk data crosses, specify its byte layout and whether the receiver copies it immediately. Long synchronous Wasm work blocks the browser's event loop, so batch work in bounded pieces.

#### Verify it

- Test teardown: after stop, trigger the event and assert no Swift code runs, then check in the browser's memory tools that the engine is collectable.
- Test memory growth: grow memory between creating a view and using it, and assert the host re-reads `memory.buffer`.
- Pin the binding library version and compile the host target; the pure Swift examples do not verify browser integration.

#### Check your understanding

1. Distinguish an invalid browser message from a valid command that the simulation rejects.
2. Draw a registered callback's lifetime from registration through teardown.
3. Why is caching a `Uint8Array` across frames risky?

#### Common misunderstandings

- "The bridge handles lifetimes." It handles calls; teardown is still your job.
- "A JavaScript number is an integer if it looks like one." Validate with `Int(exactly:)`.
- "A typed-array view stays valid." Memory growth detaches its buffer.

#### Discussion question

Which retained relationship could keep a stopped browser engine alive?

#### Summary

Browser callbacks connect JavaScript and Swift object graphs; teardown must cancel, unregister, and release. Memory growth detaches old buffers, so re-read views. Convert JavaScript numbers with exact checks and pass validated values into a portable core. Week 23 designs that core.

#### Sources

- [MDN: WebAssembly.Memory](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/Memory): Read how growing memory detaches the previous buffer.
- [JavaScriptKit upstream README](https://raw.githubusercontent.com/swiftwasm/JavaScriptKit/main/README.md): Read the bridge overview; BridgeJS is labeled experimental. Pin an API version.

<a id="week-23"></a>
### Week 23 — A deterministic portable engine core

**You will be able to:**
- List every input a state transition depends on.
- Drive a fixed-step simulation from variable host frame times.
- Encode state canonically for exact comparison.
- Separate exact integer replay from approximate floating-point similarity.

#### Why this topic matters

A deterministic core produces the same states from the same initial state and the same ordered inputs. That makes bugs reproducible, replays possible, and native and Wasm builds comparable. It only works if the core has no hidden inputs: no clock, no global random generator, no file reads, no dependence on frame rate.

#### Key definitions

##### State

All information needed to compute the next result.

##### Tick

One logical simulation step with a defined input and update rule.

##### Determinism

Same initial state + same ordered inputs + same numeric contract → same results.

##### Canonical serialization

A specified byte encoding of state, independent of in-memory layout.

#### How the idea works

The core exposes `step(input)`; the host decides when to call it. Real frame times vary, so the host accumulates elapsed time and runs zero or more fixed steps per frame. The simulation then advances in identical increments regardless of display speed, and rendering reads a snapshot.

A fixed step is necessary but not sufficient. Random numbers need an explicit seeded generator in the state. Iteration over dictionaries or sets has no guaranteed order, so it must not affect results. Floating-point results can differ across targets or optimization choices, so exact replay is easiest with integer or fixed-point state, while floating-point state is compared with justified tolerances (Week 39).

#### Worked example

```text
Initial position 0. Inputs for three ticks: +2, −1, +4.
States: 0 → 2 → 1 → 5.

Host frames with step 0.25 s: elapsed 0.6 s → run 2 steps, carry 0.1 s.
Next frame 0.2 s → 0.3 s accumulated → run 1 step, carry 0.05 s.
```

If an update also read the clock, the input record would be incomplete, and replay would diverge.

#### Swift example — Advance a small simulation

```swift
struct Body: Equatable {
    var position: Double
    var velocity: Double
}

struct Simulation {
    private(set) var body: Body
    init(body: Body) { self.body = body }

    // Everything the step depends on arrives as a parameter: no clock, no randomness.
    mutating func step(acceleration: Double, seconds: Double) {
        precondition(seconds.isFinite && seconds > 0)   // reject NaN, infinity and non-positive steps
        precondition(acceleration.isFinite)
        body.velocity += acceleration * seconds      // 1. update velocity first...
        body.position += body.velocity * seconds     // 2. ...then move with the NEW velocity (semi-implicit Euler)
    }
}

var world = Simulation(body: Body(position: 0, velocity: 1))
world.step(acceleration: 2, seconds: 0.5)
print(world.body)   // Body(position: 1.0, velocity: 2.0)
```

##### Walk through the program

Velocity updates first, then position uses the new velocity: this is semi-implicit Euler integration. Swapping the two lines defines a different integrator with different results. With these inputs, velocity becomes 1 + 2 × 0.5 = 2 and position 0 + 2 × 0.5 = 1. `private(set)` lets callers read state while all changes go through `step`. Fixed-step determinism is not accuracy: two steps of 0.25 give a different position than one step of 0.5.

#### Swift example — Turn variable frames into fixed steps

```swift
struct FixedStepper {
    let step: Double
    let maxStepsPerFrame: Int
    private(set) var accumulator = 0.0

    init(step: Double, maxStepsPerFrame: Int) {
        precondition(step.isFinite && step > 0 && maxStepsPerFrame > 0)
        self.step = step
        self.maxStepsPerFrame = maxStepsPerFrame
    }

    /// Returns how many fixed steps the host should run this frame.
    mutating func advance(elapsed: Double) -> Int {
        precondition(elapsed.isFinite && elapsed >= 0)
        accumulator += elapsed                   // real time that hasn't been simulated yet
        var steps = 0
        // Spend whole steps only; a partial step stays in the accumulator for next frame.
        while accumulator >= step && steps < maxStepsPerFrame {
            accumulator -= step
            steps += 1
        }
        if accumulator >= step {
            // Policy: drop excess time after a very slow frame instead of spiraling.
            // (Catching up would make the next frame even slower.)
            accumulator = accumulator.truncatingRemainder(dividingBy: step)
        }
        return steps                             // the host calls Simulation.step this many times
    }
}

var stepper = FixedStepper(step: 0.25, maxStepsPerFrame: 4)
print(stepper.advance(elapsed: 0.6))   // 2  (about 0.1 carried)
print(stepper.advance(elapsed: 0.2))   // 1  (about 0.05 carried)
print(stepper.advance(elapsed: 5.0))   // 4  (capped; excess dropped)
```

##### Walk through the program

Elapsed time accumulates, and each full step's worth produces one step. The cap prevents a slow frame from triggering so many catch-up steps that the next frame is even slower. Dropping the excess is a documented policy: the simulation stays reproducible as a function of its steps but falls behind wall-clock time after a stall. The carried values are approximate because 0.6 is not exactly representable in binary.

#### Pitfall — Comparing in-memory structs instead of canonical bytes

```swift
enum Week23 {
    struct Snapshot: Equatable {
        private(set) var position: Int32 = 0
        mutating func tick(velocity: Int32) { position &+= velocity }

        // A specified encoding that every build produces identically.
        var canonicalBytes: [UInt8] {
            let bits = UInt32(bitPattern: position)   // same bits, read as unsigned: -1 → 0xFFFFFFFF
            // Byte i is bits shifted right by 8*i, keeping the low 8 bits.
            return (0..<4).map { UInt8(truncatingIfNeeded: bits >> ($0 * 8)) }   // little-endian
        }
    }
}

var state = Week23.Snapshot()
state.tick(velocity: -1)
print(state.canonicalBytes)   // [255, 255, 255, 255]
```

Two builds can only compare state meaningfully through a specified encoding. Here `-1` is reinterpreted as `UInt32` (all bits set) and emitted low byte first. Dumping struct memory instead would include padding and the machine's byte order (Week 01). The wrapping `&+=` is part of the arithmetic contract and must be the same in every build being compared.

#### Program structure

Put state types and update rules in a core library with no platform imports. Native, browser, and command-line hosts supply ordered inputs and call `step`. Rendering reads snapshots and never advances the simulation. A replay record contains the initial state, the input sequence, the core version, and the numeric policy.

#### Verify it

- Record a replay, run it twice in one build, and compare canonical bytes exactly.
- Run the same replay in native and Wasm builds; compare exactly for integer state and with documented tolerances for floating-point state.
- Search the core for clock, random, file, and global-state access; there should be none.

#### Check your understanding

1. Compare two 0.25 steps with one 0.5 step from the same start. Why are they different, and why is that not a determinism failure?
2. Which hidden inputs would break replay if added inside `step`?
3. What does a replay record need to explain every transition?

#### Common misunderstandings

- "A fixed frame rate makes a simulation deterministic." Hidden inputs still break it.
- "A seeded generator fixes all nondeterminism." Iteration order and float differences remain.
- "Equal structs across builds prove equal state." Compare canonical encodings.

#### Discussion question

What information must a replay record contain to explain every state transition?

#### Summary

A deterministic core takes explicit inputs and owns all state. Hosts convert variable frame times into capped fixed steps. Control randomness, ordering, and arithmetic, and compare state through canonical encodings. Week 24 measures the cost of crossing into this core.

#### Sources

- [Glenn Fiedler: Fix Your Timestep!](https://gafferongames.com/post/fix_your_timestep/): Read the fixed-timestep accumulator and interpolation.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Read how the same core is built for Wasm.

<a id="week-24"></a>
### Week 24 — Wasm costs, batching, and measurement

**You will be able to:**
- Model total cost as crossings × overhead + useful work.
- Explain the throughput, latency, and memory trade-offs of batching.
- Separate download, startup, steady-state compute, and presentation measurements.
- Report timing results honestly.

#### Why this topic matters

A Wasm function can be fast while the application is slow, because it is called across the JavaScript boundary once per element. Each crossing has a fixed cost before any useful work. Batching amortizes that cost, but it also delays results and needs bigger buffers. Choosing a batch size is a measurement question.

#### Key definitions

##### Crossing overhead

Work needed to enter another runtime or interface before useful work starts.

##### Batch

A group of items transferred or processed in one crossing.

##### Latency

Time from a request or event to its result.

##### Throughput

Completed work per unit time under stated conditions.

#### How the idea works

```text
total time ≈ crossings × overhead + items × work per item + packing/copying costs
crossings  = ceil(items / batch size)
```

Larger batches reduce the first term and add packing, copying, and waiting: the first item's result is not available until its batch finishes. The model is a hypothesis to test, not a description of any particular bridge. Download size, module startup, steady-state compute, and rendering are separate costs; combining them into one number hides which change helped.

#### Worked example

```text
Illustrative model only, not a measurement:
1,000 items, 5 µs overhead per crossing.
Batch size 1:   1,000 crossings → 5,000 µs of overhead.
Batch size 64:  16 crossings    →    80 µs of overhead, plus packing cost,
                and each result waits for its batch.
```

#### Swift example — Batch a pure operation and summarize samples

```swift
// One boundary crossing handles a whole array instead of one value per call.
func transformBatch(_ inputs: [Float], gain: Float) -> [Float] {
    precondition(gain.isFinite)
    return inputs.map { $0 * gain }   // allocates a new array: part of the cost being measured
}

struct TimingSummary {
    let sortedMilliseconds: [Double]

    init(samples: [Double]) {
        precondition(!samples.isEmpty)
        precondition(samples.allSatisfy { $0.isFinite && $0 >= 0 })
        sortedMilliseconds = samples.sorted()
    }

    var medianMilliseconds: Double {
        let middle = sortedMilliseconds.count / 2
        if sortedMilliseconds.count.isMultiple(of: 2) {
            // Even count: average the two middle samples. Halve each before adding,
            // so two huge values can't overflow to infinity.
            return sortedMilliseconds[middle - 1] / 2 + sortedMilliseconds[middle] / 2
        }
        return sortedMilliseconds[middle]   // odd count: the single middle sample
    }
}
```

##### Walk through the program

`transformBatch` processes a whole collection per crossing. It allocates a new array, which is part of its real cost; a variant writing into a caller-provided buffer would need explicit lifetime and aliasing rules. A finite gain does not guarantee finite products for very large inputs.

`TimingSummary` summarizes samples you actually measured; it never produces data. For an even count it averages the two middle samples, dividing before adding to avoid overflow with extreme values. Week 35 adds percentiles, because a median hides stalls.

#### Swift example — Count crossings without overflow

```swift
enum Week24 {
    // Number of batches needed = ceil(items / batch), computed without overflow.
    static func crossings(items: Int, batch: Int) -> Int {
        precondition(items >= 0 && batch > 0)
        // Full batches, plus one more for any leftover items.
        // (items + batch - 1) / batch would overflow when items is near Int.max.
        return items / batch + (items % batch == 0 ? 0 : 1)
    }
}

print(Week24.crossings(items: 1000, batch: 64))   // 16
print(Week24.crossings(items: 0, batch: 64))      // 0
```

Fifteen full batches cover 960 items, and a sixteenth covers the remaining 40. Quotient and remainder avoid the common `(items + batch - 1) / batch`, which overflows for huge counts. Week 32 uses the same formula for GPU dispatch.

#### Program structure

Separate the kernel, the host adapter, and the benchmark harness. Measure the kernel with input already in place, then end-to-end including transfer, and state which allocations and conversions each measurement includes. Use the same workload, warm-up policy, build mode, and result validation for every compared build.

#### Verify it

- Sweep several batch sizes and report throughput **and** the latency users feel at each.
- Keep raw samples with environment details; browser timer resolution, throttling, JIT compilation, and garbage collection all add variance.
- Keep planned measurements and observed measurements visibly separate; never fill a results table with model numbers.

#### Check your understanding

1. Why does reducing crossings not prove the algorithm itself improved?
2. Design an experiment that separates transfer cost from computation.
3. At what point would a larger batch make an interactive app feel worse?

#### Common misunderstandings

- "A smaller compressed download means less memory at runtime." Compression changes transfer size only.
- "A vendor's speedup is my speedup." Measure your workload.
- "Comparing a cold native process with a warm browser loop is fair." Match warm-up states.

#### Discussion question

Which cost can batching reduce, and which user-visible delay might it increase?

#### Summary

Crossings have fixed overhead; batching amortizes it at the cost of latency and buffer memory. Measure download, startup, compute, and presentation separately; sweep batch sizes; keep raw samples. Week 25 integrates the module into a deployable app.

#### Sources

- [JavaScriptKit upstream README](https://raw.githubusercontent.com/swiftwasm/JavaScriptKit/main/README.md): Read how calls cross the JavaScript bridge. Pin an API version.
- [WebAssembly core specification](https://webassembly.github.io/spec/core/): Read the execution model the costs come from.

<a id="week-25"></a>
### Week 25 — Wasm project integration and deployment gates

**You will be able to:**
- Define a host-module contract with a version.
- Reject incompatible versions before interpreting any data.
- List the deployment checks a Wasm app needs, including MIME type.
- Tie release evidence to a specific artifact.

#### Why this topic matters

A module that builds can still fail when deployed: the host expects other exports, a cached old module meets a new host, the server sends the wrong content type, or a required capability is missing. Each component can be reasonable on its own while the combination fails. Integration is the process of checking the combination.

#### Key definitions

##### Interface version

A number identifying the agreed meaning of calls, messages, and memory layouts.

##### Host contract

The imports, data formats, lifetime rules, and errors expected between module and host.

##### MIME type

The media type a server declares for a resource. Streaming Wasm compilation in browsers requires `application/wasm`.

##### Deployment gate

A concrete requirement verified before a deployment claim is made.

#### How the idea works

The host checks the module's interface version first, before reading any shared memory or message, because a different version may lay out the same bytes differently. Then it checks that required exports exist with the expected signatures. Deployment adds more gates: correct paths and MIME types, cache policy that never mixes a new host with an old module, and documented runtime requirements.

A host can support a **range** of versions, which allows rolling upgrades: a new host accepts old modules for a while, and modules report the version they implement.

#### Worked example

```text
Host supports interface versions 2…3. A cached module reports version 1.
Safe: report incompatibility before reading any version-2 layout.
Unsafe: read the buffer as version 2, then discover the mismatch from a broken image.
```

#### Swift example — Validate a manifest

```swift
struct ModuleManifest {
    let protocolVersion: Int
    let exports: Set<String>
}

enum IntegrationError: Error {
    case versionMismatch(expected: Int, actual: Int)
    case missingExport(String)
}

// `manifest` must describe what inspecting the BUILT module found, not a hand-typed list.
func validate(_ manifest: ModuleManifest) throws {
    // Gate 1: the version decides how every shared byte is laid out, so check it first.
    guard manifest.protocolVersion == 1 else {
        throw IntegrationError.versionMismatch(expected: 1, actual: manifest.protocolVersion)
    }
    // Gate 2: every function the host will call must exist.
    // (Names only; real validation also compares parameter and result types.)
    for name in ["initialize", "update", "snapshot"] {
        guard manifest.exports.contains(name) else {
            throw IntegrationError.missingExport(name)   // a different repair from a version mismatch
        }
    }
}
```

##### Walk through the program

The manifest describes what an inspection of the actual artifact found. A version mismatch and a missing export are separate errors because they need different repairs. A set of names does not check signatures; real validation also compares parameter and result types and required memory exports. The manifest must come from inspecting the built module; typing expected names on both sides would only test that two lists match.

#### Swift example — Negotiate a supported range

```swift
enum Week25 {
    enum Handshake: Equatable { case accepted(UInt32), unsupported }

    // A host that accepts a range of versions can be upgraded before every module is.
    static func negotiate(hostSupports range: ClosedRange<UInt32>, moduleReports version: UInt32) -> Handshake {
        // Return the accepted version so the host can pick the matching decoder.
        range.contains(version) ? .accepted(version) : .unsupported
    }
}

print(Week25.negotiate(hostSupports: 2...3, moduleReports: 3))   // accepted(3)
print(Week25.negotiate(hostSupports: 2...3, moduleReports: 1))   // unsupported
```

##### Walk through the program

The host refuses an unknown version before interpreting anything. Returning the accepted version lets the host select the matching decoder. This is one gate; it does not inspect a compiled artifact or prove that cached host and module files belong to the same release.

#### Program structure

Keep the core library, Wasm boundary, browser adapter, and deployment configuration separate. Version the protocol alongside its test fixtures. Release output records the source revision, toolchain, SDK, artifact hash, supported runtimes, and required capabilities. Content-hashed filenames prevent a browser from combining a new host with an old module.

#### Verify it

- Inspect the built artifact's exports and compare them with the manifest.
- Serve the app through the intended server and confirm the `.wasm` response's content type; a local `file://` URL behaves differently from HTTP.
- Load a small known input and compare the output before running large scenes; check the browser console.
- Treat offline support as its own feature with its own test.

#### Check your understanding

1. A new host sends version-2 commands to a cached version-1 module. Which check should fail, and before what?
2. Distinguish a build check, a protocol check, and a deployment check.
3. Why must interface compatibility be established before reading a shared memory layout?

#### Common misunderstandings

- "It built, so it deploys." Exports, MIME types, caching, and capabilities are separate gates.
- "A JavaScript-only demo shows the Swift module works." It shows the JavaScript works.
- "A static upload succeeding means the app loads." Check the browser.

#### Discussion question

Why must interface compatibility be established before reading a shared memory layout?

#### Summary

Integration is a contract between a versioned core, a compiled module, and a host. Check versions first, then exports and signatures, then deployment facts such as MIME type and caching. Tie evidence to an artifact hash. Threading needs its own browser isolation design and is outside the first milestone. Phase VI moves to graphics math.

#### Sources

- [MDN: WebAssembly.instantiateStreaming()](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/instantiateStreaming_static): Read the `application/wasm` MIME requirement and failure behavior.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Read build and packaging steps.

## Phase VI — Graphics math and software rendering

<a id="week-26"></a>
### Week 26 — Vectors, bases, and coordinate conventions

**You will be able to:**
- State what a vector means in a given basis and unit system.
- Normalize safely, with a deliberate policy for zero length.
- Use dot and cross products and explain what handedness changes.
- Use types to stop points and directions from being mixed up.

#### Why this topic matters

Three numbers can be a position, a direction, a surface normal, or a color, and each follows different rules. Most graphics bugs that "look almost right" come from mixing them, or from mixing conventions: left-handed versus right-handed axes, degrees versus radians, row versus column vectors. Declaring meanings and conventions up front turns those bugs into compile errors or obvious test failures.

#### Key definitions

##### Vector

A displacement or direction, written as components along a chosen basis.

##### Basis

The reference directions used to express components, usually the x, y, and z axes.

##### Dot product

`a·b = |a||b|cos θ`. For unit vectors it measures alignment: 1 aligned, 0 perpendicular, −1 opposite.

##### Cross product

A vector perpendicular to both inputs, with length `|a||b|sin θ`. Its formula is fixed; which way the result appears to point depends on the coordinate system's handedness.

##### Normalization

Scaling a nonzero vector to length 1.

#### How the idea works

A point is a location and depends on the origin; a direction is a displacement and does not. Point minus point gives a direction; point plus direction gives a point; point plus point has no geometric meaning. Translation moves points but not directions (Week 27 encodes this with w = 1 and w = 0).

The dot product of a vector with itself is its squared length. Normalizing divides by the square root of that, which fails for zero and loses precision for tiny lengths, so the policy for near-zero vectors must be explicit. In a right-handed system, x × y = z; in a left-handed system the same arithmetic gives the same numbers, but the z axis points the other way relative to the viewer, so cross-product-derived normals can appear flipped if conventions are mixed.

#### Worked example

```text
Euclidean dot products of unit vectors:
(1,0,0)·(0,1,0) = 0   perpendicular
(1,0,0)·(1,0,0) = 1   aligned

Normalize (3,4,0): length = √(9+16) = 5 → (0.6, 0.8, 0)
Projection onto x: (0.6, 0.8, 0)·(1,0,0) = 0.6
Cross: (1,0,0) × (0,1,0) = (0,0,1)
```

#### Swift example — Normalize and project a direction

```swift
import simd

// Returns a length-1 vector pointing the same way, or nil when there is no direction.
func unitDirection(_ value: SIMD3<Float>) -> SIMD3<Float>? {
    let squaredLength = simd_dot(value, value)        // v·v = x² + y² + z², no square root yet
    // Zero vector: no direction exists. Infinite/NaN: the input was already broken.
    guard squaredLength.isFinite, squaredLength > 0 else { return nil }
    let result = value / squaredLength.squareRoot()   // divide every component by the length
    // A tiny (subnormal) length can still blow up the division; reject a non-finite result.
    guard result.x.isFinite, result.y.isFinite, result.z.isFinite else { return nil }
    return result
}

let right = SIMD3<Float>(1, 0, 0)
let motion = SIMD3<Float>(3, 4, 0)
if let direction = unitDirection(motion) {
    print(simd_dot(direction, right))   // approximately 0.6
}
```

##### Walk through the program

The squared length avoids a square root until it is needed. A zero vector has no direction, so the function returns `nil` instead of dividing by zero; nonfinite intermediate results are rejected too. Extremely large or small inputs can still lose precision; a robust version scales by the largest component first. The final dot product is a scalar projection, the x component of the unit direction, not a new position.

#### Swift example — Let the type system separate points and directions

```swift
// Same three floats, different meaning: a location vs. a displacement.
struct Point3 { var v: SIMD3<Float> }
struct Direction3 { var v: SIMD3<Float> }

// Only the geometrically meaningful operations are defined:
func + (p: Point3, d: Direction3) -> Point3 { Point3(v: p.v + d.v) }      // point moved by a direction
func - (a: Point3, b: Point3) -> Direction3 { Direction3(v: a.v - b.v) }  // the displacement from b to a
// No `Point3 + Point3`: adding two locations has no meaning, so it can't compile.

let start = Point3(v: SIMD3(1, 2, 3))
let end = Point3(v: SIMD3(4, 6, 3))
let offset = end - start                  // Direction3 (3, 4, 0)
let moved = start + offset                // Point3 (4, 6, 3)
// let nonsense = start + end             // does not compile: no Point3 + Point3
print(offset.v, moved.v)
```

##### Walk through the program

Both wrappers store the same SIMD components, but only meaningful operations exist. Subtracting points yields a direction; adding a direction to a point yields a point; adding two points does not compile. The wrappers cost nothing at runtime in optimized builds and turn a class of visual bugs into compile errors.

#### Pitfall — A magic epsilon

```swift
// Rejects any vector shorter than 1e-6 — fine in meters, wrong in a model measured in kilometers.
// guard squaredLength > 1e-12 else { return nil }
```

A threshold encodes a numerical policy tied to your coordinate scale. Choose it from the scene's units and document it, rather than copying one value into every algorithm.

#### Program structure

Keep vector helpers in a math module with no windowing or GPU imports. Declare conventions in one place: handedness, axis directions, units, angle units, and matrix order. Use wrapper types where mixing quantities is likely.

#### Verify it

- Test invariants, not only examples: normalized outputs are finite and have length within a tolerance of 1; zero input returns `nil`.
- Use approximate comparisons with tolerances justified by magnitude; exact equality is only for exact fixtures.
- Render a coordinate-axes gizmo early to confirm handedness visually and in tests.

#### Check your understanding

1. Why does normalizing zero return no result rather than a default axis?
2. Flip the sign of `motion.x` and predict the projection.
3. How could a handedness mismatch make a correct dot product produce wrong lighting?

#### Common misunderstandings

- "Three floats say what they are." Meaning comes from the declared type and convention.
- "Cross product handedness changes the formula." The formula is fixed; interpretation changes.
- "One epsilon fits everything." Tolerances depend on scale.

#### Discussion question

Why does a normalizing function need a deliberate zero-length policy?

#### Summary

Vectors have meaning only with a basis, units, and a kind (point, direction, normal, color). Dot products measure alignment; cross products give perpendiculars whose apparent direction depends on handedness. Normalize with an explicit near-zero policy and use types to separate points from directions. Week 27 transforms these between spaces.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read Metal's coordinate conventions in the local SDK documentation.
- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Read how vector math becomes edge functions (preview of Week 28).

<a id="week-27"></a>
### Week 27 — Transforms, projection, and homogeneous clipping

**You will be able to:**
- Compose transforms in the correct order for a stated convention.
- Use w = 1 for points and w = 0 for directions.
- Build a perspective projection for Metal's 0-to-1 depth range and check it.
- Explain why clipping happens before perspective division.

#### Why this topic matters

A vertex passes through several coordinate spaces before it becomes a pixel: model, world, view, clip, normalized device, and viewport. Each step is a transform, and the order matters. A projection matrix copied from another API can be internally consistent and still wrong for Metal's depth range, producing images that look nearly right.

#### Key definitions

##### Homogeneous coordinates

Four-component coordinates (x, y, z, w) that let one matrix represent translation and projection.

##### Clip space

The space after projection, where geometry is tested against the view volume: for Metal, −w ≤ x ≤ w, −w ≤ y ≤ w, 0 ≤ z ≤ w.

##### Perspective divide

Dividing x, y, z by w to get normalized device coordinates (NDC).

##### Clipping

Cutting geometry at the view-volume boundaries, creating new vertices where edges cross them.

#### How the idea works

With column vectors, a transform applies as `M * v`, and composition reads right to left: `projection * view * model * vertex` applies model first. Matrix multiplication does not commute, so order changes the result.

A translation matrix puts the offset in its last column. Because a point has w = 1, the offset is added; because a direction has w = 0, it is ignored.

A perspective projection makes w proportional to distance from the camera. Clipping uses the clip-space inequalities above, which are valid for every vertex. After clipping, every remaining vertex has w > 0 and can be divided safely. Dividing first fails for vertices at or behind the camera, where w ≤ 0, producing flipped or exploding coordinates.

#### Worked example

```text
1D: point x = 1.
Scale by 2, then translate by +3: 1 × 2 + 3 = 5.
Translate by +3, then scale by 2: (1 + 3) × 2 = 8.

Metal-style perspective (right-handed view, camera looks down −z), near n, far f:
  z_clip = f·(z + n)/(n − f),  w_clip = −z
  At z = −n: z_clip = 0 → depth 0.   At z = −f: z_clip = f, w = f → depth 1.
```

#### Swift example — Translate a point and a direction

```swift
import simd

// Built column by column (column vectors: result = matrix * vector).
let translation = simd_float4x4(columns: (
    SIMD4<Float>(1, 0, 0, 0),    // column 0: where x goes (unchanged)
    SIMD4<Float>(0, 1, 0, 0),    // column 1: where y goes (unchanged)
    SIMD4<Float>(0, 0, 1, 0),    // column 2: where z goes (unchanged)
    SIMD4<Float>(2, 3, 4, 1)     // column 3: the offset, multiplied by the vector's w
))
let point = SIMD4<Float>(1, 1, 1, 1)        // w = 1: a location, so the offset applies
let direction = SIMD4<Float>(1, 1, 1, 0)    // w = 0: a displacement, so the offset × 0 vanishes
print(translation * point)       // (3, 4, 5, 1)
print(translation * direction)   // (1, 1, 1, 0)
```

##### Walk through the program

The matrix is built column by column, and the fourth column holds the translation. Multiplying a point adds it; multiplying a direction does not, because its w is 0. A row-vector convention would put the translation in the last row and multiply `vector * matrix`; switching conventions requires changing both, consistently.

#### Swift example — A perspective projection for 0-to-1 depth

```swift
import Foundation
import simd

func perspectiveRightHanded(fovY: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
    precondition(fovY > 0 && fovY < .pi && aspect > 0 && near > 0 && far > near)
    let ys = 1 / tan(fovY * 0.5)   // vertical scale: the frustum's top and bottom map to ±1 after dividing by w
    let xs = ys / aspect           // horizontal scale, corrected for a non-square viewport
    let zs = far / (near - far)    // depth scale that sends z = -near → 0 and z = -far → 1
    return simd_float4x4(columns: (
        SIMD4<Float>(xs, 0, 0, 0),
        SIMD4<Float>(0, ys, 0, 0),
        SIMD4<Float>(0, 0, zs, -1),        // the -1 puts -z into w: farther points get a larger w
        SIMD4<Float>(0, 0, zs * near, 0)   // depth offset; w of the result gets no constant term
    ))
}

let projection = perspectiveRightHanded(fovY: .pi / 2, aspect: 1, near: 1, far: 10)
let nearPoint = projection * SIMD4<Float>(0, 0, -1, 1)
let farPoint = projection * SIMD4<Float>(0, 0, -10, 1)
print(nearPoint.z / nearPoint.w, farPoint.z / farPoint.w)   // approximately 0 and 1
```

##### Walk through the program

The field of view is in radians. `xs` and `ys` scale x and y so the view frustum's sides map to ±1 after division. The third column's −1 copies −z into w, which creates the perspective effect. The z terms map the near plane to depth 0 and the far plane to depth 1, as the worked example derives. An OpenGL-style matrix maps depth to −1…1; used with Metal, half the depth range is wasted or clipped incorrectly.

#### Swift example — Map NDC to a viewport

```swift
enum Week27 {
    static func viewport(_ ndc: SIMD2<Float>, width: Int, height: Int) -> SIMD2<Float> {
        precondition(width > 0 && height > 0)
        // x: -1…1 → 0…width.  y: flipped, because NDC y points up but image rows count down.
        return SIMD2((ndc.x + 1) * 0.5 * Float(width), (1 - ndc.y) * 0.5 * Float(height))
    }
}

print(Week27.viewport(.zero, width: 100, height: 80))   // SIMD2<Float>(50.0, 40.0)
```

The x mapping shifts −1…1 to 0…width; y also flips, because image rows count down from the top. The far edge maps to `width` itself, which is a boundary, not a valid pixel index; coverage rules (Week 28) decide which samples exist.

#### Program structure

Write separate helpers for model, view, projection, clipping, and viewport mapping, and state the matrix convention, handedness, angle units, and depth range in one place. Normals under nonuniform scale need the inverse-transpose of the model matrix (Week 36).

#### Verify it

- Test identity, pure translation, the near and far planes (depths 0 and 1), and points exactly on clip boundaries.
- Test a triangle crossing the near plane and assert clipping produces vertices with w > 0.
- Compare a matrix copied from elsewhere against these tests before using it.

#### Check your understanding

1. Why does translation leave the direction unchanged?
2. Write the order of model, view, and projection for column vectors.
3. What can go wrong when dividing by w before clipping a triangle that crosses the camera plane?

#### Common misunderstandings

- "A plausible image proves the matrices are right." Depth-range and handedness errors can look plausible.
- "Clamping divided coordinates is clipping." Clipping creates new vertices in clip space.
- "Matrix storage order and multiplication convention are the same decision." They are separate.

#### Discussion question

What information is lost by dividing by w before clipping?

#### Summary

Transforms compose right to left with column vectors; order matters. w = 1 points translate, w = 0 directions do not. Metal maps depth to 0…1, so projections must match. Clip in homogeneous space, then divide. Week 28 rasterizes the result.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read Metal's normalized device coordinate and depth conventions.
- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Read how post-viewport coordinates feed rasterization.

<a id="week-28"></a>
### Week 28 — Triangle coverage and barycentric interpolation

**You will be able to:**
- Use edge functions to test whether a sample lies inside a triangle.
- Compute barycentric weights and reconstruct a point from them.
- Explain why shared edges need a tie-breaking rule.
- Separate coverage from interpolation when debugging.

#### Why this topic matters

A rasterizer turns a continuous triangle into a set of pixel samples and computes values, such as color or texture coordinates, at each one. Two questions are involved: **which samples are covered**, and **what value each sample gets**. Getting the first wrong produces cracks or double-drawn pixels between triangles; getting the second wrong produces smeared or distorted surfaces.

#### Key definitions

##### Edge function

For an edge from a to b and a point p, `E(a, b, p) = (b.x − a.x)(p.y − a.y) − (b.y − a.y)(p.x − a.x)`. Its sign tells which side of the edge p is on; its value is twice the signed area of triangle (a, b, p).

##### Barycentric weights

Three weights (wa, wb, wc) summing to 1 such that `p = wa·a + wb·b + wc·c`. All three are nonnegative exactly when p is inside or on the triangle.

##### Sample position

Where coverage is evaluated, commonly pixel centers (x + 0.5, y + 0.5).

##### Shared-edge rule

A tie-break that decides which of two adjacent triangles owns samples exactly on their shared edge. The top-left rule is a common choice.

#### How the idea works

Each barycentric weight is the area of the sub-triangle opposite its vertex, divided by the whole area: `wa = E(b, c, p) / E(a, b, c)`, and so on. A zero-area (degenerate) triangle has no unique weights and is skipped.

For a sample exactly on an edge shared by two triangles, accepting "≥ 0" for both draws it twice; accepting "> 0" for both draws it zero times, leaving a crack. A shared-edge rule accepts the edge for exactly one of the two triangles, based on the edge's orientation, so every sample along a mesh is drawn exactly once.

#### Worked example

```text
Triangle a = (0,0), b = (2,0), c = (0,2). Point p = (0.5, 0.5).

Total  E(a,b,c) = 2·2 − 0·0 = 4
E(b,c,p) = (−2)(0.5) − (2)(−1.5) = 2   → wa = 0.5
E(c,a,p) = (0)(−1.5) − (−2)(0.5) = 1   → wb = 0.25
wc = 1 − 0.5 − 0.25 = 0.25

Check: 0.5·(0,0) + 0.25·(2,0) + 0.25·(0,2) = (0.5, 0.5) ✓
Interpolating vertex values (0, 0, 1): 0.5·0 + 0.25·0 + 0.25·1 = 0.25
```

#### Swift example — Compute barycentric weights

```swift
struct Point2 { let x: Double; let y: Double }

// 2D cross product of (b - a) and (p - a): twice the signed area of triangle a-b-p.
// Positive on one side of the line a→b, negative on the other, zero on it.
func edge(_ a: Point2, _ b: Point2, _ p: Point2) -> Double {
    (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
}

func weights(at p: Point2, a: Point2, b: Point2, c: Point2) -> (Double, Double, Double)? {
    let area = edge(a, b, c)                 // twice the whole triangle's signed area
    guard area.isFinite, area != 0 else { return nil }   // degenerate (flat) triangle: no unique weights
    let wa = edge(b, c, p) / area            // area of the sub-triangle OPPOSITE a, as a fraction
    let wb = edge(c, a, p) / area            // ... opposite b
    return (wa, wb, 1 - wa - wb)             // the three always sum to 1 (up to rounding)
    // A negative weight means p is outside; deciding coverage is the rasterizer's job.
}

let result = weights(at: Point2(x: 0.5, y: 0.5),
                     a: Point2(x: 0, y: 0),
                     b: Point2(x: 2, y: 0),
                     c: Point2(x: 0, y: 2))
print(result as Any)   // Optional((0.5, 0.25, 0.25))
```

##### Walk through the program

The denominator is the triangle's doubled signed area; a zero-area triangle returns `nil`. Each numerator is the doubled area of the sub-triangle opposite one vertex. The third weight is derived so the sum is 1, up to rounding. A negative weight means the point is outside; the function computes weights but does not decide coverage, which needs the shared-edge rule.

#### Swift example — The same computation with SIMD

```swift
enum Week28 {
    static func edge(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ p: SIMD2<Float>) -> Float {
        (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
    }

    static func weights(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ c: SIMD2<Float>,
                        _ p: SIMD2<Float>) -> SIMD3<Float>? {
        let area = edge(a, b, c)
        // Threshold for "too small to rasterize", in pixel units: a policy, not a universal constant.
        guard area.isFinite, abs(area) > 1e-8 else { return nil }
        // All three edge functions, divided by the area in one SIMD operation.
        return SIMD3(edge(b, c, p), edge(c, a, p), edge(a, b, p)) / area
    }
}

print(Week28.weights(.zero, SIMD2(2, 0), SIMD2(0, 2), SIMD2(0.5, 0.5)) as Any)
// approximately (0.5, 0.25, 0.25)
```

This version computes all three weights directly, which is what a rasterizer does when it steps edge functions incrementally across a row. Its area threshold is a policy for tiny triangles in pixel units; Week 26's warning about magic epsilons applies.

#### Program structure

Organize the pipeline as clipping, viewport mapping, triangle setup (compute edge coefficients once), bounding box clamped to the framebuffer, per-sample coverage with the shared-edge rule, interpolation, and depth and color writes. Reject nonfinite coordinates before converting to integers. Perspective-correct interpolation (Week 29) is a separate stage from coverage.

#### Verify it

- Render two triangles sharing an edge into a counting buffer and assert every covered sample has count exactly 1.
- Test degenerate triangles, points exactly on edges and vertices, and very thin triangles.
- Confirm weights reconstruct the sample point within a tolerance.

#### Check your understanding

1. Verify the example's weights by reconstructing p.
2. What should happen for a sample exactly on an edge shared by two triangles?
3. Which results come from the math helper and which from the rasterizer's coverage rule?

#### Common misunderstandings

- "If each triangle looks right, the mesh is right." Cracks and double coverage appear only between triangles.
- "Accept ≥ 0 on every edge to be safe." That double-covers shared edges.
- "Screen-space weights interpolate everything correctly." Not under perspective (Week 29).

#### Discussion question

Why can individually plausible inside tests produce a crack between adjacent triangles?

#### Summary

Edge functions give signed areas; their ratios are barycentric weights that reconstruct points and interpolate values. Coverage needs a defined sample position and a shared-edge rule so meshes have neither cracks nor overlaps. Week 29 adds depth and perspective-correct interpolation.

#### Sources

- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Read edge functions, incremental evaluation, and the top-left rule.
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Compare with the GPU rasterizer's documented rules.

<a id="week-29"></a>
### Week 29 — Depth, textures, and a software renderer

**You will be able to:**
- Implement a depth test with a stated convention and clear value.
- Interpolate attributes with perspective correction, and compute an example by hand.
- Name the policies a texture sampler needs.
- Test coverage, depth, and interpolation separately.

#### Why this topic matters

A software renderer makes every convention inspectable: no driver, no window, no hidden state. That is exactly why it is a good place to learn depth testing and interpolation. When the GPU version disagrees later, the software renderer is the reference that says which one is wrong.

#### Key definitions

##### Depth buffer

One stored depth per sample, used to keep the nearest surface.

##### Depth convention

The clear value, comparison, and range, for example "clear to 1, smaller is nearer, accept if less".

##### Perspective-correct interpolation

Interpolating `attribute / w` and `1 / w` linearly in screen space, then dividing, which recovers the value that is linear on the 3D surface.

##### Texture coordinates

Coordinates (u, v) that select a location in a texture, plus rules for addressing outside the texture and filtering between texels.

#### How the idea works

For each covered sample, compute its depth, compare with the stored value, and write depth and color only if it passes. With a consistent convention, the result does not depend on draw order for opaque geometry.

Screen-space barycentric weights are linear on the screen, but perspective makes distant parts of a surface smaller, so attributes are not linear on the screen. The fix is that `attribute / w` and `1 / w` **are** linear on the screen. Interpolate both, then divide.

Texture sampling then needs policies: addressing (clamp, repeat), filtering (nearest, bilinear), and color space (sRGB textures are decoded to linear before lighting, Week 36).

#### Worked example

```text
Two fragments at one sample, smaller depth wins, clear to infinity:
submit 0.7 → stored 0.7 ✓;  submit 0.2 → stored 0.2 ✓;  submit 0.5 → rejected.

Perspective correction along an edge, halfway in screen space (weights 0.5, 0.5):
endpoint A: u = 0, w = 1;   endpoint B: u = 1, w = 3
affine:       0.5·0 + 0.5·1 = 0.5
perspective:  (0.5·0/1 + 0.5·1/3) / (0.5·1/1 + 0.5·1/3) = (1/6) / (2/3) = 0.25
```

The farther endpoint (w = 3) covers less screen distance per unit of u, so at the screen midpoint the surface value is only a quarter of the way along.

#### Swift example — A small depth surface

```swift
struct DepthSurface {
    let width: Int
    let height: Int
    private(set) var depths: [Float]

    init(width: Int, height: Int) {
        precondition(width > 0 && height > 0)
        let area = width.multipliedReportingOverflow(by: height)   // width × height must fit in Int
        precondition(!area.overflow)
        self.width = width
        self.height = height
        // Clear to "infinitely far", so the first valid depth at each sample always wins.
        depths = Array(repeating: .infinity, count: area.partialValue)
    }

    // Returns true if the fragment is visible; the caller then writes its color too.
    mutating func testAndWrite(x: Int, y: Int, depth: Float) -> Bool {
        // Reject out-of-bounds samples and NaN, infinite or out-of-range depths
        // (a NaN stored here would make every later comparison fail).
        guard x >= 0, x < width, y >= 0, y < height,
              depth.isFinite, (0...1).contains(depth) else { return false }
        let index = y * width + x                // row-major: in bounds thanks to the checks above
        // Smaller is nearer. Strict `<`: an equal depth doesn't overwrite (a documented policy).
        guard depth < depths[index] else { return false }
        depths[index] = depth
        return true
    }
}
```

##### Walk through the program

Dimensions are validated and their product checked before allocation, so every valid coordinate gives an in-bounds row-major index. The clear value infinity lets any valid depth win first. Rejecting nonfinite and out-of-range depths keeps `NaN` from poisoning the buffer. The comparison is strict, so equal depths do not overwrite; that is one policy, and it must match how the color is written. The Boolean result tells the caller whether to write color for the same fragment.

#### Swift example — Perspective-correct interpolation

```swift
// attribute/w and 1/w ARE linear in screen space, so interpolate those, then divide.
func perspectiveCorrect(weights: SIMD3<Float>, attributes: SIMD3<Float>, w: SIMD3<Float>) -> Float {
    let inverseW = 1 / w                                       // per vertex; w > 0 after clipping
    let numerator = (weights * attributes * inverseW).sum()    // Σ weight · attribute / w
    let denominator = (weights * inverseW).sum()               // Σ weight / w
    return numerator / denominator                             // equal w's cancel out: plain affine interpolation
}

print(perspectiveCorrect(weights: SIMD3(0.5, 0.5, 0),
                         attributes: SIMD3(0, 1, 0),
                         w: SIMD3(1, 3, 1)))   // approximately 0.25
```

##### Walk through the program

This is the worked example as code: weighted `attribute/w` divided by weighted `1/w`. With all w equal, the w terms cancel and the result equals affine interpolation, which is why errors only appear under perspective. In a real rasterizer, `1/w` and `attribute/w` are computed once per vertex during setup, and w must be positive, which clipping guarantees (Week 27).

#### Program structure

Keep framebuffer storage, rasterization, interpolation, depth testing, texture sampling, and image export as separate components. A simple portable output, such as the PPM image format, lets you check pixels before any window exists. Opaque depth testing does not handle transparency; blending needs ordering and a separate depth-write policy.

#### Verify it

- Overlap two triangles with known depths and assert the visible one at specific pixels; submit them in both orders.
- Render a textured plane at a steep angle with a checkerboard; affine interpolation visibly bends the lines.
- Compare tiny analytical scenes rather than busy screenshots; each test should isolate coverage, depth, or interpolation.

#### Check your understanding

1. Submit depths 0.7, 0.2, 0.5 to one pixel. What is stored?
2. What changes if the projection becomes greater-is-nearer, and why must the clear value change too?
3. Recompute the perspective example with w = (1, 1, 1).

#### Common misunderstandings

- "An attractive image means correct depth and interpolation." Small errors hide in busy scenes.
- "Depth testing clips geometry." It only compares; clipping is separate.
- "Affine UVs are a small approximation." Under perspective they distort visibly.

#### Discussion question

Which independent tests could distinguish a depth error from a coverage error?

#### Summary

A depth buffer resolves visibility independent of draw order when the convention is consistent. Interpolate `attribute/w` and `1/w`, then divide, for perspective correctness. Texture sampling adds addressing, filtering, and color-space policies. Test each stage in isolation. Phase VII moves this pipeline to the GPU.

#### Sources

- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Read edge setup and interpolation in practice.
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Compare with depth-stencil state and sampler descriptors.

## Phase VII — Metal and GPU

<a id="week-30"></a>
### Week 30 — Metal devices, queues, and compute

**You will be able to:**
- Name the Metal objects involved in one compute dispatch and what each is for.
- Distinguish encoding, committing, and completion.
- Wait for completion, check for errors, and read results safely.
- Compare GPU output with a CPU reference.

#### Why this topic matters

Metal makes GPU work explicit: you create a device, compile a pipeline, record commands, submit them, and later learn whether they finished. Each step is a separate event. Reading results after submitting but before completion, or treating a successful submit as a successful result, are the most common first bugs.

#### Key definitions

##### Device

The `MTLDevice` representing a GPU; it creates resources and pipelines.

##### Command queue

An object that creates command buffers and submits them in order.

##### Command buffer

A unit of encoded work submitted to the GPU, with a status and an error.

##### Compute pipeline state

A compiled, ready-to-run compute function.

##### Compute kernel

A GPU function run once per item in a dispatched grid.

#### How the idea works

```text
CPU: create device, queue, pipeline (once) → make command buffer → encode → commit
GPU:                                                            execute → complete
CPU:                                       wait or handle completion → check status → read
```

Encoding records commands; nothing runs yet. Commit submits them. Completion is reported later through `waitUntilCompleted()` or a completed handler. Only then may the CPU read GPU-written results, and only from storage the CPU can access (Week 31).

#### Worked example

```text
Input [1, 2, 3] in a shared buffer. Kernel doubles each element.
After commit, the buffer may still read [1, 2, 3] or a mix: the GPU may not have run yet.
After completion with status .completed, it reads [2, 4, 6].
```

#### Swift example — Encode and submit a bounded compute kernel

This macOS declaration requires a buffer with at least `count` floats.

```swift
import Metal

enum ComputeError: Error { case unavailable, failed((any Error)?) }

func encodeScale(device: any MTLDevice, buffer: any MTLBuffer,
                 count: Int) throws -> any MTLCommandBuffer {
    // The buffer must hold at least `count` floats, or the kernel would write past its end.
    precondition(count > 0 && count <= buffer.length / MemoryLayout<Float>.stride)
    // Metal Shading Language: one GPU thread per element, each doubling its own value.
    let source = """
    #include <metal_stdlib>
    using namespace metal;
    kernel void scale(device float* values [[buffer(0)]],
                      uint id [[thread_position_in_grid]]) {
        values[id] *= 2.0f;
    }
    """
    // Compile at run time for readability; real apps compile shaders at build time.
    let library = try device.makeLibrary(source: source, options: nil)
    guard let function = library.makeFunction(name: "scale"),
          let queue = device.makeCommandQueue(),        // create once and reuse in real code
          let command = queue.makeCommandBuffer(),      // an empty list of GPU work
          let encoder = command.makeComputeCommandEncoder() else {
        throw ComputeError.unavailable
    }
    let pipeline = try device.makeComputePipelineState(function: function)   // compiled, ready-to-run kernel
    // Encoding only RECORDS commands; nothing runs on the GPU yet.
    encoder.setComputePipelineState(pipeline)
    encoder.setBuffer(buffer, offset: 0, index: 0)      // index 0 ↔ [[buffer(0)]] in the shader
    let group = min(pipeline.maxTotalThreadsPerThreadgroup, count)
    // Exactly `count` threads, so every `id` is a valid index (no bounds check needed in the kernel).
    encoder.dispatchThreads(MTLSize(width: count, height: 1, depth: 1),
                            threadsPerThreadgroup: MTLSize(width: group, height: 1, depth: 1))
    encoder.endEncoding()                               // close this pass
    command.commit()                                    // SUBMIT; the GPU runs it later, not now
    return command                                      // the caller waits on it and checks for errors
}
```

##### Walk through the program

The shader is compiled from source at runtime for readability; applications usually compile it at build time. Buffer index 0 in Swift matches `[[buffer(0)]]` in the shader. `dispatchThreads` requests exactly `count` threads, so every `id` is a valid index; a rounded-up dispatch would need a bounds guard in the kernel (Week 32). `endEncoding()` closes the pass, and `commit()` submits. Returning the command buffer lets the caller wait and check errors.

#### Swift example — Wait, check, and read back

```swift
func scaleOnGPU(_ input: [Float]) throws -> [Float] {
    guard !input.isEmpty, let device = MTLCreateSystemDefaultDevice() else {
        throw ComputeError.unavailable
    }
    // Copy the input into a buffer that both CPU and GPU can access (.storageModeShared).
    guard let buffer = input.withUnsafeBytes({ bytes in
        device.makeBuffer(bytes: bytes.baseAddress!, length: bytes.count, options: .storageModeShared)
    }) else { throw ComputeError.unavailable }

    let command = try encodeScale(device: device, buffer: buffer, count: input.count)
    command.waitUntilCompleted()                 // block until the GPU has finished (fine in a tool, not in a frame loop)
    // Finished isn't the same as succeeded: check the status before trusting the contents.
    guard command.status == .completed else { throw ComputeError.failed(command.error) }

    // Only now is it safe for the CPU to read what the GPU wrote. Copy into an owned array.
    let values = buffer.contents().bindMemory(to: Float.self, capacity: input.count)
    return Array(UnsafeBufferPointer(start: values, count: input.count))
}

// print(try scaleOnGPU([1, 2, 3]))   // [2.0, 4.0, 6.0] on a Mac with a Metal device
```

##### Walk through the program

`makeBuffer(bytes:length:options:)` copies the input into a shared buffer the CPU can read later. `waitUntilCompleted()` blocks until the GPU finishes, which is acceptable in a validation tool but not in a frame loop (Week 34). The status check distinguishes success from a GPU error. Only then are the contents read and copied into an owned array.

#### Swift example — A CPU reference

```swift
enum Week30 {
    static func scaled(_ values: [Float]) -> [Float] { values.map { $0 * 2 } }
}

print(Week30.scaled([1, 2, 3]))   // [2.0, 4.0, 6.0]
```

Comparing GPU output with a simple CPU reference is the first correctness test for any kernel. Passing the reference on the CPU says nothing about the GPU path; it defines what the GPU result should be.

#### Program structure

The example builds everything in one function. In an application, a renderer owns the device, a long-lived queue, and cached pipelines created at setup. Per-frame code only encodes and commits. Completion handlers return resources to an isolated owner, and UI updates hop to the main actor.

#### Verify it

- Enable Metal API validation and shader validation during development; they catch many misuse errors at their source.
- Check `command.status` and `command.error` for every submission whose result you use.
- Compare GPU results with the CPU reference for empty-adjacent sizes (1 element), odd sizes, and large sizes.

#### Check your understanding

1. What is the difference between creating a command buffer and committing it?
2. Match the buffer indices across Swift and the shader.
3. What must the caller wait for before reading GPU-written values, and what else must it check?

#### Common misunderstandings

- "Committed means done." It means submitted.
- "Pipeline creation succeeded, so the kernel works." Compilation is not execution.
- "CPU submit time is GPU time." They are different measurements (Week 35).

#### Discussion question

Which event establishes that the CPU may examine a completed GPU result?

#### Summary

Device, queue, pipeline, command buffer, encoder: create long-lived objects once, encode per job, commit, then wait or handle completion, check status, and read from CPU-accessible storage. Always compare against a CPU reference. Week 31 covers the bytes in between.

#### Sources

- [Apple: Performing calculations on a GPU](https://developer.apple.com/documentation/metal/performing-calculations-on-a-gpu): Read Apple's compute walkthrough. The course companion is independently written.
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read command buffer status and error handling; use local SDK interfaces too.

<a id="week-31"></a>
### Week 31 — CPU/GPU layout and resource storage

**You will be able to:**
- Make a Swift struct and a Metal struct agree byte for byte, and test it.
- Explain the `SIMD3`/`float3`/`packed_float3` sizes.
- Choose a storage mode from access patterns.
- Explain why shared storage still needs synchronization.

#### Why this topic matters

A GPU buffer is just bytes read by two compilers' ideas of a struct. If Swift and the Metal shading language disagree on one field's offset or the element stride, the first element may look fine and every later one is corrupt. Separately, CPU and GPU run at the same time, so even perfectly laid-out bytes can be overwritten while in use.

#### Key definitions

##### Field offset

A field's byte position in a record (Week 01).

##### Element stride

The distance between consecutive records in a buffer.

##### Storage mode

Where a Metal resource lives and who may access it: `shared` (CPU and GPU), `private` (GPU only), or `managed` (separate copies with explicit synchronization, on some Macs).

##### Data race

Conflicting accesses to the same memory without the ordering that makes them valid.

#### How the idea works

Both sides must agree on scalar formats, field offsets, and stride. Four-component vectors make this easy: Swift's `SIMD4<Float>` and Metal's `float4` are both 16 bytes with 16-byte alignment. Three-component vectors are where mismatches happen: `SIMD3<Float>` and Metal's `float3` are 16 bytes with 16-byte alignment (one padding lane), while Metal's `packed_float3` is 12 bytes. A Swift `SIMD3<Float>` array therefore does not match a `packed_float3` array.

Storage mode decides access, not timing. Shared memory lets the CPU address the same bytes the GPU uses, but writing them while a submitted command reads them is a race. Private memory is fastest for GPU-only data and needs a blit or staging buffer for uploads and readback.

#### Worked example

```text
Host writes two records with stride 16. Shader reads them with stride 12.
Record 0: both start at byte 0 → looks correct.
Record 1: host wrote it at byte 16; shader reads from byte 12 → garbage.
```

One correct element is weak evidence. Distinct sentinel values in several records expose stride and offset mismatches immediately.

#### Swift example — A matching upload record

```swift
import Metal
import simd

// Must match the Metal struct field for field: same types, same order.
struct GPUPoint {
    var position: SIMD4<Float>   // 16 bytes, 16-byte aligned, like float4 → offset 0
    var color: SIMD4<Float>      // → offset 16
}

// Layout contract with the shader, checked in tests and at startup.
// If anyone adds or reorders a field, these fail before the GPU reads garbage.
precondition(MemoryLayout<GPUPoint>.stride == 32)
precondition(MemoryLayout<GPUPoint>.offset(of: \.color) == 16)

func makePointBuffer(device: any MTLDevice, points: [GPUPoint]) -> (any MTLBuffer)? {
    guard !points.isEmpty else { return nil }   // Metal can't make a zero-length buffer
    return points.withUnsafeBytes { bytes in    // a pointer that is only valid inside this closure...
        guard let start = bytes.baseAddress else { return nil }
        // ...but makeBuffer COPIES the bytes into a new allocation the MTLBuffer owns,
        // so nothing points back into the array after we return.
        return device.makeBuffer(bytes: start, length: bytes.count, options: .storageModeShared)
    }
}
```

The corresponding Metal declaration:

```metal
struct GPUPoint {
    float4 position;   // offset 0, 16 bytes: matches SIMD4<Float>
    float4 color;      // offset 16; struct stride 32: matches the Swift preconditions
};
```

##### Walk through the program

The preconditions turn the layout contract into a checked fact: 32-byte stride, color at offset 16, matching two `float4` fields. If someone adds a field, the check fails before the GPU reads garbage. `makeBuffer(bytes:...)` copies the array's bytes into a new Metal allocation, so the temporary pointer does not need to outlive the call. Shared storage lets the CPU update the buffer later, but only when no submitted command is reading it (Week 34).

#### Swift example — Align an offset within a buffer

```swift
enum Week31 {
    // Rounds `offset` up to the next multiple of `alignment` (unchanged if it already is one).
    static func alignedOffset(_ offset: Int, alignment: Int) -> Int? {
        guard offset >= 0, alignment > 0 else { return nil }
        let remainder = offset % alignment
        if remainder == 0 { return offset }              // already aligned
        // Add just enough to reach the next boundary: 257 + (256 - 1) = 512.
        let (value, overflow) = offset.addingReportingOverflow(alignment - remainder)
        return overflow ? nil : value
    }
}

print(Week31.alignedOffset(257, alignment: 256) as Any)   // Optional(512)
print(Week31.alignedOffset(512, alignment: 256) as Any)   // Optional(512)
```

When several regions share one buffer, each binding offset must meet the device's alignment requirement for that kind of binding. This is Week 01's round-up rule with overflow checking. Look up the actual requirement for your device and binding type; 256 is an example value.

#### Program structure

Keep CPU model types separate from GPU record types; an upload adapter converts between them. The renderer owns buffers and controls reuse. The shader source owns the matching declaration; a shared header used by both sides, or layout assertions like the ones above, keep them in step.

#### Verify it

- Write sentinel values to several records, run a kernel that copies fields to an output buffer, and compare on the CPU.
- Assert stride and offsets in tests for every GPU record type.
- Measure upload, render, and readback separately when choosing storage modes; no mode is universally fastest.

#### Check your understanding

1. Why is returning the temporary array pointer invalid, while returning the copied Metal buffer is fine?
2. A scalar `flag` is inserted between the two vectors. What happens to the offsets and stride, on each side?
3. How can a CPU overwrite race with the GPU even when both can address shared storage?

#### Common misunderstandings

- "Shared storage means I can write any time." It means both can access; timing still needs synchronization.
- "`SIMD3<Float>` is 12 bytes." It is 16; `packed_float3` is 12.
- "Use size for arrays of records." Use stride.

#### Discussion question

Why might the first element look correct while later elements reveal a layout mismatch?

#### Summary

CPU and GPU must agree on offsets, stride, and formats; assert them. Watch three-component vectors. Storage modes decide access, not timing; shared memory still needs completion-based reuse. Week 32 dispatches kernels over these buffers.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read resource storage modes and the Metal Shading Language type sizes.
- [Swift ABI: Type Layout](https://raw.githubusercontent.com/swiftlang/swift/main/docs/ABI/TypeLayout.rst): Read how Swift lays out the host-side struct.

<a id="week-32"></a>
### Week 32 — Dispatch geometry, bounds, and reductions

**You will be able to:**
- Compute a dispatch that covers a logical count, and guard the extra threads.
- Explain the scope of a threadgroup barrier.
- Write a threadgroup reduction where out-of-range lanes still participate.
- Test with sizes that expose partial-group bugs.

#### Why this topic matters

GPUs run threads in groups of fixed size. When the data size is not a multiple of the group size, the last group has extra threads with no data. Simple elementwise kernels just skip them. Cooperative kernels, such as reductions, cannot simply skip them, because every thread must reach every barrier. Getting this right is the difference between a kernel that works on 1024 elements and one that works on 1000.

#### Key definitions

##### Grid

All work items requested by one dispatch.

##### Threadgroup

A group of threads that can share threadgroup memory and synchronize with barriers.

##### Barrier

A synchronization point within a threadgroup; all threads in the group must reach it, and memory written before it is visible after it.

##### Reduction

Combining many values into fewer, such as summing an array.

##### Identity value

A value that does not change a reduction's result: 0 for sums, 1 for products.

#### How the idea works

Rounding up the grid to whole groups creates extra threads. An elementwise kernel can return early for them. A reduction instead has every thread load either its element or the identity value, so extra threads contribute nothing but still reach each barrier. Within a group, threads repeatedly add pairs of values in threadgroup memory, halving the active count each round, with a barrier between rounds. One result per group remains. A threadgroup barrier synchronizes only its own group, so combining group results needs another pass or a CPU step.

```text
Group of 8 lanes, values a…h:
round 1 (stride 4): lane i += lane i+4   → 4 partial sums     barrier
round 2 (stride 2): lane i += lane i+2   → 2 partial sums     barrier
round 3 (stride 1): lane 0 += lane 1     → 1 group sum        barrier
```

#### Worked example

```text
Logical count 17, group width 8.
Groups = ceil(17/8) = 3 → 24 threads, indices 0…23.
Indices 0…16 have data; 17…23 are extra (7 threads).
Elementwise kernel: extra threads return.
Reduction: extra threads load 0 and take part in every round.
```

#### Swift example — Plan a rounded dispatch

```swift
struct DispatchShape {
    let groups: Int
    let threadsPerGroup: Int
}

func dispatchShape(count: Int, groupWidth: Int) -> DispatchShape {
    precondition(count >= 0 && groupWidth > 0)
    // ceil(count / groupWidth) without the overflow risk of (count + groupWidth - 1) / groupWidth.
    let groups = count / groupWidth + (count % groupWidth == 0 ? 0 : 1)
    // groups × groupWidth may exceed count: the kernel must handle those extra threads.
    return DispatchShape(groups: groups, threadsPerGroup: groupWidth)
}

print(dispatchShape(count: 1000, groupWidth: 256))
// DispatchShape(groups: 4, threadsPerGroup: 256)
```

A matching elementwise kernel guards the logical count:

```metal
kernel void doubleValues(device float* values [[buffer(0)]],
                         constant uint& count [[buffer(1)]],
                         uint id [[thread_position_in_grid]]) {
    if (id >= count) { return; }   // an extra thread from rounding up: no element to touch
    values[id] *= 2.0f;            // safe to leave early: no other thread waits for this one
}
```

##### Walk through the program

Quotient plus remainder avoids the overflow-prone `count + groupWidth - 1` (Week 24). Four groups of 256 create 1024 threads for 1000 values, and the last 24 return. A zero count gives zero groups; skip encoding entirely. The count is passed as a 32-bit `uint` to match the shader; the host must convert it from `Int` deliberately.

#### Swift example — A threadgroup reduction kernel

```metal
// Requires a power-of-two threadgroup size.
kernel void partialSums(device const float* input   [[buffer(0)]],
                        device float*       partial [[buffer(1)]],
                        constant uint&      count   [[buffer(2)]],
                        threadgroup float*  scratch [[threadgroup(0)]],
                        uint gid       [[thread_position_in_grid]],
                        uint lid       [[thread_position_in_threadgroup]],
                        uint groupSize [[threads_per_threadgroup]],
                        uint group     [[threadgroup_position_in_grid]]) {
    // Every lane fills its slot; extra lanes write 0, which leaves the sum unchanged.
    scratch[lid] = gid < count ? input[gid] : 0.0f;          // identity for extra lanes
    threadgroup_barrier(mem_flags::mem_threadgroup);          // all slots written before anyone reads
    // Halve the number of active lanes each round: 8 → 4 → 2 → 1 partial sums.
    for (uint stride = groupSize / 2; stride > 0; stride /= 2) {
        if (lid < stride) { scratch[lid] += scratch[lid + stride]; }   // fold the upper half into the lower
        threadgroup_barrier(mem_flags::mem_threadgroup);      // every lane reaches every barrier
    }
    if (lid == 0) { partial[group] = scratch[0]; }            // one result per group; combine them in another pass
}
```

##### Walk through the program

No thread returns early. Extra lanes load 0, so they do not change the sum, and every lane executes every barrier, which the execution model requires. Each round halves the active lanes; the barrier makes the round's writes visible before the next round reads them. Lane 0 writes the group's sum. The host sets the scratch size with `setThreadgroupMemoryLength(groupSize * MemoryLayout<Float>.stride, index: 0)`, dispatches whole groups, and sums `partial` on the CPU or in a second pass. Floating-point addition is not associative, so the GPU sum can differ slightly from a sequential CPU sum.

#### Program structure

A host planner chooses legal group sizes (within `maxTotalThreadsPerThreadgroup`) and encodes counts with matching widths. The shader owns element access, threadgroup memory, barriers, and the reduction tree. A collector waits for completion before reading. Keep dispatch arithmetic out of scene and UI code.

#### Verify it

- Test sizes 0, 1, groupWidth − 1, groupWidth, groupWidth + 1, and a large irregular size; perfectly divisible inputs hide partial-group bugs.
- Compare reductions with a CPU sum using a tolerance justified by count and magnitude.
- Run with shader validation enabled to catch out-of-bounds access.

#### Check your understanding

1. For 257 elements and group width 256, count valid and extra threads.
2. Why can't the elementwise early return be copied into the reduction?
3. Which test would expose a missing barrier?

#### Common misunderstandings

- "A threadgroup barrier synchronizes the whole grid." It covers one group.
- "Extra threads can always just return." Not if peers wait for them at a barrier.
- "The GPU sum must equal the CPU sum exactly." Summation order differs.

#### Discussion question

Why is an early return that is safe for elementwise work potentially wrong in a barrier-based reduction?

#### Summary

Round dispatches up and guard the logical count. Barriers synchronize one threadgroup, and every lane must reach them, so cooperative kernels use identity values instead of early returns. Multi-group reductions need a second stage. Test irregular sizes. Week 33 moves from compute to rendering.

#### Sources

- [Apple: Performing calculations on a GPU](https://developer.apple.com/documentation/metal/performing-calculations-on-a-gpu): Read dispatch sizing in Apple's compute walkthrough.
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read threadgroup memory, barriers, and dispatch APIs; use local SDK interfaces.

<a id="week-33"></a>
### Week 33 — Render pipelines and offscreen triangles

**You will be able to:**
- Name the stages from vertices to pixels and the object that configures each.
- Set up an offscreen render target and pass with explicit load and store actions.
- Read back a private render target for testing.
- Debug a black image one stage at a time.

#### Why this topic matters

Rendering involves more configuration than compute: vertex and fragment functions, attachment formats, load and store actions, viewports, and culling. A mismatch anywhere usually produces the same symptom, a black or empty image. Rendering offscreen, into a texture you read back, removes windows and display timing so each piece can be tested.

#### Key definitions

##### Vertex stage

Processes each vertex and outputs a clip-space position plus values to interpolate.

##### Rasterization

Determines which samples a primitive covers (Week 28, now in hardware).

##### Fragment stage

Computes the output color for each covered sample.

##### Attachment

A render-pass target, such as a color or depth texture, with a pixel format and load and store actions.

##### Load and store actions

What happens to an attachment at the start of a pass (clear, load previous contents, or don't care) and at the end (store or discard).

#### How the idea works

Two objects must agree. The **pipeline state** fixes the shader functions and the attachment pixel formats. The **render pass descriptor** names the actual textures and their load and store actions. A pipeline built for `.bgra8Unorm` cannot draw into an `.rgba8Unorm` target. Clearing establishes known starting contents; storing keeps results for later use. A private texture must be copied to a CPU-readable buffer with a blit before a test can inspect it.

#### Worked example

```text
Clear a 4×4 target to black, draw one triangle covering the top-left half in red.
Pixel (3, 3), outside the triangle → black: the clear worked.
Pixel (0, 0), inside              → red:   the draw worked.
```

Two pixels distinguish a failed clear from a failed draw. A screenshot alone cannot reveal a format conversion or a missing store.

#### Swift example — Create an offscreen target and pass

```swift
import Metal

enum RenderSetupError: Error { case allocationFailed }

func makeTarget(device: any MTLDevice, width: Int, height: Int) throws -> any MTLTexture {
    precondition(width > 0 && height > 0)
    // 4 bytes per pixel (R, G, B, A), each 0…255 mapped to 0…1. The pipeline must declare this same format.
    let description = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .rgba8Unorm, width: width, height: height, mipmapped: false)
    description.usage = [.renderTarget, .shaderRead]   // drawn into now, sampled later
    description.storageMode = .private                 // GPU-only memory: the CPU needs a blit to read it
    guard let texture = device.makeTexture(descriptor: description) else {
        throw RenderSetupError.allocationFailed        // don't pretend an image exists
    }
    return texture
}

func makePass(target: any MTLTexture) -> MTLRenderPassDescriptor {
    let pass = MTLRenderPassDescriptor()
    let color = pass.colorAttachments[0]!              // color slot 0, matching the pipeline's attachment 0
    color.texture = target                             // the ACTUAL texture this pass draws into
    color.loadAction = .clear                          // start from known contents...
    color.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)   // ...opaque black
    color.storeAction = .store                         // keep the result after the pass (needed for readback)
    return pass
}
```

##### Walk through the program

The texture can be rendered into and later sampled. Private storage keeps it GPU-only. Allocation can fail, so the function throws rather than pretending an image exists. The pass attaches the texture to color slot 0, clears it to opaque black, and stores the result. The pipeline used with this pass must declare `.rgba8Unorm` for color attachment 0; a mismatch is a configuration error, not a geometry problem.

#### Swift example — Copy a private target into a readable buffer

```swift
func encodeReadback(of texture: any MTLTexture, into buffer: any MTLBuffer,
                    command: any MTLCommandBuffer) {
    let bytesPerRow = texture.width * 4   // rgba8Unorm: 4 bytes per pixel
    precondition(buffer.length >= bytesPerRow * texture.height)   // room for every row
    // Encoded after the render pass in the SAME command buffer, so it copies the finished image.
    guard let blit = command.makeBlitCommandEncoder() else { return }
    // Copy the whole private texture (slice 0, mip level 0) into the shared buffer, row by row.
    blit.copy(from: texture, sourceSlice: 0, sourceLevel: 0,
              sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
              sourceSize: MTLSize(width: texture.width, height: texture.height, depth: 1),
              to: buffer, destinationOffset: 0,
              destinationBytesPerRow: bytesPerRow,
              destinationBytesPerImage: bytesPerRow * texture.height)
    blit.endEncoding()
}
```

##### Walk through the program

The blit copies the private texture into a shared buffer after the render pass in the same command buffer. After the command buffer completes with `.completed` status, the test reads four bytes per pixel, in RGBA order for this format, from the buffer's contents. This step turns "it looks black" into specific pixel values a test can assert.

#### Swift example — A CPU reference for interpolated color

```swift
enum Week33 {
    // Vertex colors red, green, blue, blended by the barycentric weights.
    // With these colors the output simply equals the weights, which makes errors easy to spot.
    static func color(_ w: SIMD3<Float>) -> SIMD3<Float> {
        SIMD3<Float>(1, 0, 0) * w.x + SIMD3<Float>(0, 1, 0) * w.y + SIMD3<Float>(0, 0, 1) * w.z
    }
}

print(Week33.color(SIMD3(0.5, 0.25, 0.25)))   // SIMD3<Float>(0.5, 0.25, 0.25)
```

With red, green, and blue vertices, a fragment's color equals its barycentric weights, which makes interpolation directly visible in a readback test. The reference ignores perspective correction and sRGB conversion; a real comparison must apply the same conventions as the pipeline.

#### Program structure

A setup component creates the device, queue, library, and pipeline once. A target manager recreates textures when size changes. A frame encoder binds the pipeline and inputs, draws, ends encoding, and commits. A readback component copies, waits, and decodes for tests.

#### Verify it

Debug a black image one stage at a time:

1. Clear to a distinctive color and read it back: tests the pass, format, and store action.
2. Draw a full-screen triangle with a constant color: tests the pipeline and viewport.
3. Draw a small triangle with known clip-space vertices: tests winding, culling, and coverage.
4. Output interpolated colors: tests interpolation.

#### Check your understanding

1. Why does `.store` matter if the image is sampled later?
2. Which object chooses the attachment format, and which chooses the actual texture?
3. What steps are needed before a CPU test can read a private texture?

#### Common misunderstandings

- "The shader compiles, so the pipeline matches the pass." Formats and sample counts must also agree.
- "Black means the shader is broken." It may be the viewport, culling, format, or store action.
- "A screenshot is a test." Assert specific pixels.

#### Discussion question

Which result would help distinguish a failed clear operation from a failed draw?

#### Summary

A pipeline fixes shaders and formats; a pass names textures and load and store actions; they must agree. Render offscreen, read back with a blit, and assert specific pixels. Debug stage by stage. Week 34 overlaps many frames safely.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read render pipeline descriptors, render pass descriptors, and blit encoders.
- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Compare the hardware rasterizer with Week 28's software one.

<a id="week-34"></a>
### Week 34 — Frames in flight and synchronization

**You will be able to:**
- Explain why per-frame resources need one copy per frame in flight.
- Release a resource slot from completion, not from a counter.
- Implement the semaphore-based pacing pattern and know where it may block.
- Handle error paths so slots are never leaked.

#### Why this topic matters

To keep both processors busy, the CPU prepares frame N+1 while the GPU draws frame N. Any resource the CPU writes each frame, such as uniforms, must therefore exist in several copies, one per frame in flight. Reusing a copy before the GPU finishes with it corrupts a frame. Knowing when a copy is free is a synchronization question, answered by completion events.

#### Key definitions

##### Frame in flight

A frame that has been submitted but has not completed.

##### Resource slot

A set of per-frame resources reserved for one frame in flight.

##### Ring buffer

Slots reused in a repeating order, each only after its previous user completed.

##### Completion

The event that a command buffer finished, after which its slot may be reused.

#### How the idea works

The CPU acquires a free slot, writes only that slot, encodes, and commits. A completion handler releases the slot when the GPU finishes. With N slots, the CPU can run at most N frames ahead; when all are busy, it waits.

A ring index such as `frame % N` picks a **candidate** slot. It is safe only if something guarantees the candidate's previous frame has completed. The classic Metal pattern uses a counting semaphore initialized to N: wait before encoding, signal from the completion handler. Then the modulo index is safe, because at most N frames are ever outstanding.

#### Worked example

```text
Three slots. Frames A, B, C use slots 0, 1, 2.
Frame D's candidate is slot 0.
D may write slot 0 only after A completes, even if the CPU finished C long ago.
If the GPU is slow, the CPU waits here instead of overwriting A's uniforms.
```

#### Swift example — Model slot ownership

```swift
struct FrameSlots {
    private var available: [Bool]

    init(count: Int) {
        precondition(count > 0)
        available = Array(repeating: true, count: count)
    }

    // Hands out a free slot for the CPU to write, or nil when the GPU still owns all of them.
    mutating func acquire() -> Int? {
        guard let index = available.firstIndex(of: true) else { return nil }   // all busy: caller must wait
        available[index] = false                       // now owned by this frame until it completes
        return index
    }

    // Called when the GPU has finished the frame that used `index`.
    mutating func release(_ index: Int) {
        // Releasing a slot that is already free would let two frames share it: a bug, so trap.
        precondition(available.indices.contains(index) && !available[index])
        available[index] = true
    }
}

var slots = FrameSlots(count: 2)
let first = slots.acquire()
let second = slots.acquire()
print(first as Any, second as Any, slots.acquire() as Any)   // Optional(0) Optional(1) nil
```

##### Walk through the program

Acquire marks a slot busy; when all are busy, the caller gets `nil` and must wait, skip, or apply another pacing policy. Releasing a slot that is already free is a programming error, because it would let two frames share resources. This model has no timers and is not thread-safe; a real renderer serializes it through one owner, and completion handlers, which can run on other threads, notify that owner safely.

#### Swift example — The semaphore pacing pattern

```swift
import Dispatch
import Metal

final class FramePacer {
    let maxFramesInFlight: Int
    private let inFlight: DispatchSemaphore
    private var frameIndex = 0

    init(maxFramesInFlight: Int) {
        precondition(maxFramesInFlight > 0)
        self.maxFramesInFlight = maxFramesInFlight
        inFlight = DispatchSemaphore(value: maxFramesInFlight)
    }

    /// Call from the render thread. `encode` receives the slot index it may write.
    func renderFrame(queue: any MTLCommandQueue,
                     encode: (_ slot: Int, _ command: any MTLCommandBuffer) -> Void) {
        inFlight.wait()                                  // blocks only when all slots are busy
        guard let command = queue.makeCommandBuffer() else {
            inFlight.signal()                            // error path returns the slot
            return
        }
        // Safe only because of the wait above: at most N frames are in flight,
        // so the frame that last used this slot has already completed.
        let slot = frameIndex
        frameIndex = (frameIndex + 1) % maxFramesInFlight
        let semaphore = inFlight                         // capture the semaphore, not self
        // Runs on some other thread when the GPU finishes: hand the slot back.
        command.addCompletedHandler { _ in semaphore.signal() }
        encode(slot, command)                            // the caller writes only `slot`'s resources
        command.commit()
    }
}
```

##### Walk through the program

The semaphore starts at the number of slots. Each frame waits (decrement) before touching a slot, and the GPU's completion handler signals (increment) when the frame finishes. Because at most `maxFramesInFlight` frames are outstanding, the slot chosen by the modulo index is guaranteed to be free. If no command buffer can be made, the slot is returned immediately, so a failure cannot leak capacity.

`wait()` blocks a thread. That is the intended behavior on a dedicated render thread, and Apple's samples use this pattern there. It is not acceptable on Swift's cooperative thread pool or in async code; there, use an actor-owned slot model like `FrameSlots` and suspend instead of blocking.

#### Program structure

Each slot owns its per-frame mutable resources. Encoding acquires a slot, fills only that slot, attaches completion, and commits. Completion releases the slot whether the GPU work succeeded or failed, and separately reports failures. Shutdown stops submitting, waits for outstanding frames, then releases resources.

#### Verify it

- Slow the GPU artificially (a heavier shader) and verify the CPU waits rather than overwriting in-flight data, for example by writing a frame number into uniforms and checking it in the output.
- Inject failures before commit and assert the semaphore count recovers.
- Remove the wait in a debug experiment to see the corruption it prevents; never ship that.

#### Check your understanding

1. Draw two overlapping frames using separate slots.
2. Show how cycling an index without waiting for completion can overwrite an in-use slot.
3. How could an early error leak a slot and eventually stop all rendering?

#### Common misunderstandings

- "Triple buffering is a synchronization mechanism." It is a resource count; completion tracking is the synchronization.
- "A modulo index proves the slot is free." Only completion does.
- "Waiting every frame is the safe choice." It removes overlap and can hide synchronization bugs.

#### Discussion question

What event, rather than a modulo calculation, permits a slot to be reused?

#### Summary

Frames in flight need one copy of per-frame resources each. Completion, not counting, releases slots. A semaphore initialized to the slot count makes a modulo index safe on a render thread; async code should use an owner that suspends. Return slots on every error path. Week 35 measures the result.

#### Sources

- [Apple: Synchronizing CPU and GPU work](https://developer.apple.com/documentation/metal/synchronizing-cpu-and-gpu-work): Read how multiple resource instances avoid CPU/GPU stalls.
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read command buffer completion handlers.

<a id="week-35"></a>
### Week 35 — GPU profiling and evidence-led optimization

**You will be able to:**
- Name the stages that make up frame time and measure them separately.
- Use percentiles rather than averages for frame-time distributions.
- Read GPU execution time from a command buffer.
- Run an A/B comparison that holds the workload constant.

#### Why this topic matters

A frame can be slow because of CPU encoding, data transfer, vertex work, fragment work, memory bandwidth, synchronization, or presentation pacing. Total frame time cannot tell you which. Optimizing the wrong stage wastes effort and can make things worse. Evidence-led optimization starts by measuring the stage that limits the workload.

#### Key definitions

##### Frame budget

The time available per frame: about 16.7 ms at 60 Hz, 8.3 ms at 120 Hz.

##### Percentile

The value below which a given share of samples falls; the 95th percentile is exceeded by 5% of samples.

##### Bottleneck

The stage currently limiting progress.

##### A/B comparison

Comparing a baseline and a change under the same conditions and workload.

#### How the idea works

CPU encoding time, GPU execution time, and end-to-end frame latency are different measurements. A fast `commit()` only shows that work was queued quickly. Each command buffer reports when the GPU started and finished it (`gpuStartTime` and `gpuEndTime`, in seconds), which gives GPU execution time per submission. The platform profiler shows per-pass costs and hardware counters.

Frame times form a distribution. The mean hides stutter; percentiles and the maximum expose it. Hypotheses such as "bandwidth-bound" or "low occupancy" need counter evidence from the device, not intuition.

#### Worked example

```text
Illustrative samples in ms: 5, 5, 5, 5, 30.
Mean = 10 → suggests a steady 10 ms.
Median = 5, maximum = 30 → four smooth frames and one visible hitch.
```

These are teaching numbers, not results.

#### Swift example — Summarize measured distributions

```swift
struct MeasurementSet {
    let milliseconds: [Double]

    init(_ values: [Double]) {
        precondition(!values.isEmpty)
        precondition(values.allSatisfy { $0.isFinite && $0 > 0 })
        milliseconds = values.sorted()
    }

    var median: Double {
        let i = milliseconds.count / 2
        return milliseconds.count.isMultiple(of: 2)
            ? milliseconds[i - 1] / 2 + milliseconds[i] / 2
            : milliseconds[i]
    }

    /// Nearest-rank percentile, p in (0, 1].
    func percentile(_ p: Double) -> Double {
        precondition(p > 0 && p <= 1)
        // Rank = ceil(p × n), counting from 1. For 5 samples, p 0.95 → 4.75 → rank 5 (the largest).
        let rank = Int((p * Double(milliseconds.count)).rounded(.up))
        return milliseconds[max(0, rank - 1)]   // ranks start at 1, array indices at 0
    }
}

// > 1 means the candidate is faster at the median. Says nothing about tails, memory or image correctness.
func relativeSpeedup(baseline: MeasurementSet, candidate: MeasurementSet) -> Double {
    baseline.median / candidate.median
}

let sample = MeasurementSet([5, 5, 5, 5, 30])
print(sample.median, sample.percentile(0.95))   // 5.0 30.0
```

##### Walk through the program

The type accepts measured positive durations; it never invents data. The median handles odd and even counts. The nearest-rank percentile takes the ceiling of p × n as a rank: for five samples, 0.95 × 5 = 4.75 rounds up to rank 5, the largest sample. Other percentile definitions interpolate; state which one a report uses. A speedup ratio above 1 means the candidate is faster, but says nothing about image correctness, memory, or tail latency.

#### Swift example — Record GPU execution time

```swift
import Metal

func attachGPUTiming(to command: any MTLCommandBuffer,
                     record: @escaping @Sendable (Double) -> Void) {
    // Runs after the GPU finishes, possibly on another thread (hence @Sendable on `record`).
    command.addCompletedHandler { buffer in
        guard buffer.status == .completed else { return }   // a failed buffer isn't a "fast frame"
        // GPU start and end timestamps of this command buffer, in seconds.
        // This is GPU execution only: not CPU encoding, not time until the frame was on screen.
        record((buffer.gpuEndTime - buffer.gpuStartTime) * 1000)   // milliseconds
    }
}
```

##### Walk through the program

The handler runs after the GPU finishes, possibly on another thread, so `record` must be safe to call from there; marking it `@Sendable` makes the compiler check that. Failed command buffers are skipped rather than recorded as fast frames. This measures GPU execution of one command buffer, not CPU encoding and not time until the frame appeared on screen.

#### Program structure

Keep benchmark scene generation separate from renderer setup and capture. Warm up before steady-state sampling, keep raw samples, and label which boundary each measurement covers. Do not wait synchronously after each frame while measuring a pipelined renderer: that removes the overlap you are measuring.

#### Verify it

- Hold scene, resolution, quality settings, device, build mode, and thermal state constant across A and B; report them.
- Validate the image (Week 39) for both versions; a faster version that renders less is not an optimization.
- Label runs with validation or frame capture enabled separately; they change timing.
- Repeat when variance could change the conclusion; one favorable run is not evidence.

#### Check your understanding

1. How can a faster median coexist with worse responsiveness?
2. What evidence would you need before calling a pass bandwidth-bound?
3. How would you verify that an optimization preserved the same image?

#### Common misunderstandings

- "CPU submit time is GPU time." Read GPU timestamps.
- "The average describes the experience." Tails do.
- "An improvement on one GPU applies to all." Architectures differ.

#### Discussion question

Which missing measurement would make a claim about GPU speed unsupported?

#### Summary

Frame time has stages; measure each. Use medians, percentiles, and maxima, not means. Command-buffer timestamps give GPU execution time; profilers give per-pass evidence. Compare A and B on identical, validated workloads. Phase VIII adds lighting and acceleration structures.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read command buffer GPU timestamps and the Metal debugger and profiling tools.
- [Apple: Performing calculations on a GPU](https://developer.apple.com/documentation/metal/performing-calculations-on-a-gpu): Use as a simple, measurable baseline workload.

## Phase VIII — Advanced graphics

<a id="week-36"></a>
### Week 36 — Lighting, normals, and color space

**You will be able to:**
- Compute a Lambertian diffuse term with correctly normalized vectors in one space.
- Transform normals correctly under nonuniform scale.
- Convert between sRGB-encoded and linear values, and say where each belongs.
- Detect double encoding and lighting done in the wrong space.

#### Why this topic matters

Lighting formulas only mean something when their inputs agree: a normal and a light direction in the same space, both unit length, and colors in linear light. Each mistake produces an image that is plausible but wrong: too dark, too bright, oddly shaded on scaled objects. These errors survive casual inspection, so they need explicit conventions and tests.

#### Key definitions

##### Surface normal

A unit vector perpendicular to the surface at a point.

##### Lambertian diffuse term

`max(0, n·l)` for unit normal n and unit direction l toward the light.

##### Linear color

Values proportional to physical light intensity; adding and averaging them is physically meaningful.

##### Transfer function

The conversion between linear values and an encoded representation such as sRGB, which spends more precision on dark tones.

#### How the idea works

For unit vectors, `n·l` is the cosine of the angle between the surface normal and the light direction: 1 facing the light, 0 edge-on, negative facing away. Clamping at 0 makes surfaces facing away receive no diffuse light.

Normals are not transformed like positions. A normal must stay perpendicular to the surface's tangents. Under nonuniform scale, transforming the normal with the model matrix breaks that; transforming it with the **inverse transpose** of the model matrix's upper 3×3 keeps it, after which it is renormalized.

Display images are usually sRGB-encoded. Lighting math belongs in linear space: decode sRGB textures to linear, compute, then encode once at the output. A render target with an sRGB pixel format encodes automatically when written; encoding manually as well makes the image too bright.

#### Worked example

```text
Diffuse:
n = (0,0,1), l = (0,0,1) → 1        n = (0,0,1), l = (1,0,0) → 0

Normal under scale (2, 1, 1):
surface tangent t = (1, −1, 0), normal n = (1, 1, 0)/√2   (n·t = 0)
scaled tangent       M·t = (2, −1, 0)
wrong: M·n           = (1.414, 0.707, 0)  → (M·n)·(M·t) ≈ 2.12   not perpendicular
right: M⁻ᵀ·n         = (0.354, 0.707, 0)  → (M⁻ᵀ·n)·(M·t) = 0    perpendicular

Averaging black and white:
in linear space: 0.5 linear → encodes to ≈ 0.735 (the correct mid-gray)
in encoded space: 0.5 encoded → decodes to ≈ 0.214 linear (too dark)
```

#### Swift example — Diffuse term and sRGB conversions

```swift
import Foundation
import simd

// Lambert diffuse: cos(angle between the normal and the direction TO the light), clamped to 0…1.
// Both vectors must be in the same coordinate space.
func diffuse(normal: SIMD3<Float>, towardLight: SIMD3<Float>) -> Float? {
    let n2 = simd_length_squared(normal)
    let l2 = simd_length_squared(towardLight)
    guard n2.isFinite, l2.isFinite, n2 > 0, l2 > 0 else { return nil }   // no direction, no answer
    let n = normal / n2.squareRoot()             // normalize: the dot product is a cosine only for unit vectors
    let l = towardLight / l2.squareRoot()
    // Negative means the surface faces away: no diffuse light. The upper clamp absorbs rounding.
    return max(0, min(1, simd_dot(n, l)))
}

// Encode a LINEAR intensity for display (do this once, at output).
func linearToSRGB(_ value: Float) -> Float {
    precondition(value.isFinite)
    let x = max(0, min(1, value))
    // Straight line near black, power curve (exponent 1/2.4) above it.
    return x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
}

// Decode an sRGB-ENCODED value back to linear (do this on input, before any lighting math).
func srgbToLinear(_ value: Float) -> Float {
    precondition(value.isFinite)
    let x = max(0, min(1, value))
    return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)   // exact inverse of the curve above
}

print(diffuse(normal: SIMD3(0, 0, 1), towardLight: SIMD3(0, 0, 1)) as Any)   // Optional(1.0)
print(linearToSRGB(0.5), srgbToLinear(0.5))                                  // about 0.735 and 0.214
```

##### Walk through the program

`diffuse` rejects zero and nonfinite lengths, normalizes both vectors, and clamps the dot product to 0…1 so tiny rounding excursions stay in range. It computes one intensity term, not a complete material model. The two conversions are the standard piecewise sRGB transfer functions, with a short linear segment near black and a power curve elsewhere. Use them at boundaries only: decode color textures on input, encode once on output.

#### Swift example — Transform a normal with the inverse transpose

```swift
import simd

let model = simd_float3x3(diagonal: SIMD3(2, 1, 1))   // non-uniform scale: stretch x by 2
let normalMatrix = model.inverse.transpose            // what normals must be multiplied by instead
let normal = simd_normalize(SIMD3<Float>(1, 1, 0))   // perpendicular to the tangent below
let tangent = model * SIMD3<Float>(1, -1, 0)          // tangents DO transform like positions

print(simd_dot(model * normal, tangent))          // about 2.12: no longer perpendicular
print(simd_dot(normalMatrix * normal, tangent))   // about 0: still perpendicular
```

##### Walk through the program

This reproduces the worked example. The model matrix stretches x by 2. Applying it to the normal tilts the normal toward x, so it no longer meets the stretched surface at a right angle. The inverse transpose scales x by 0.5 instead, which keeps the normal perpendicular. For rotations and uniform scale, the inverse transpose equals the model matrix up to scale, which is why the bug only appears on nonuniformly scaled objects. Renormalize after transforming.

#### Program structure

Keep mesh normals and transforms in geometry code, material parameters in values, lighting in a shading layer, and encoding in the output path. Document per texture whether it stores color (sRGB, decode before lighting) or data such as normals, roughness, or masks (linear, never color-converted). Apply the same conventions in the software reference renderer and the GPU shader before comparing them.

#### Verify it

- Render a gradient from black to white and check the midpoint's encoded value; double encoding makes it too bright, missing encoding too dark.
- Render a nonuniformly scaled sphere; with the wrong normal transform, its shading band visibly shifts.
- Compare a pixel's value from the software renderer and GPU with the same encoding settings.

#### Check your understanding

1. Flip the light direction and predict the diffuse result.
2. Why is adding two sRGB-encoded colors directly not the same as adding light?
3. Where should output encoding happen in a renderer with an sRGB attachment?

#### Common misunderstandings

- "Normals transform like positions." Use the inverse transpose under nonuniform scale.
- "sRGB values can be averaged." Average in linear space.
- "A normal map is a color texture." It is data; color conversion corrupts it.

#### Discussion question

Why must a normal and a light direction be expressed in compatible coordinate spaces?

#### Summary

Diffuse lighting uses `max(0, n·l)` with unit vectors in the same space. Transform normals with the inverse transpose and renormalize. Light in linear space; decode sRGB inputs and encode outputs exactly once. Week 37 speeds up the scene queries that feed lighting.

#### Sources

- [Apple Metal documentation](https://developer.apple.com/documentation/metal): Read sRGB pixel formats and automatic conversion on read and write.
- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Review the interpolation that delivers per-pixel normals.

<a id="week-37"></a>
### Week 37 — Spatial acceleration and robustness

**You will be able to:**
- Intersect a ray with an axis-aligned box using slabs, including parallel rays.
- Build conservative bounds for a hierarchy node and test the property.
- Explain why a false miss is worse than a false hit.
- Validate an accelerated query against a brute-force oracle.

#### Why this topic matters

Testing every ray against every triangle is too slow for any real scene. An acceleration structure groups objects inside simple bounding volumes so whole groups can be rejected with one cheap test. That speedup is only valid if the bounds are conservative and the box test is robust: a box test that wrongly says "miss" hides everything inside it.

#### Key definitions

##### AABB

Axis-aligned bounding box: a box whose faces are perpendicular to the coordinate axes, stored as minimum and maximum corners.

##### BVH

Bounding volume hierarchy: a tree in which each node's box encloses all boxes and primitives below it.

##### Ray parameter

The value t in `point = origin + t × direction`; t ≥ 0 is in front of the origin.

##### Slab

The region between two parallel planes, such as `minimum.x ≤ x ≤ maximum.x`. A box is the intersection of three slabs.

#### How the idea works

For each axis, the ray is inside that slab for an interval of t. The ray hits the box exactly when the three intervals, together with t ≥ 0, overlap. If the ray's direction along an axis is zero, it never enters or leaves that slab: it is either always inside (if the origin is between the planes) or never inside. Handling that case explicitly avoids dividing by zero and comparing `NaN`s.

A hierarchy is correct only if each parent's box contains its children's boxes. If a bound is too small, the box test misses rays that hit a child, and those primitives silently disappear. Extra size only costs extra tests. So false negatives are correctness bugs; false positives are performance costs.

#### Worked example

```text
Box from (−1,−1,−1) to (1,1,1). Ray origin (2,0,0), direction (0,1,0).
x-axis: direction 0, origin 2 is outside [−1, 1] → miss, no division needed.

Ray origin (−3,0,0), direction (1,0,0):
x: t ∈ [(−1+3)/1, (1+3)/1] = [2, 4];  y and z: direction 0, origin inside → no constraint.
Overlap with t ≥ 0: [2, 4] → hit, entering at t = 2.
```

#### Swift example — Ray versus box with explicit parallel handling

```swift
func intersects(origin: SIMD3<Double>, direction: SIMD3<Double>,
                minimum: SIMD3<Double>, maximum: SIMD3<Double>) -> Bool {
    // The range of t (distance along the ray) that is inside every slab checked so far.
    var near = 0.0                       // start at 0: only the forward half of the ray counts
    var far = Double.infinity
    for axis in 0..<3 {
        let o = origin[axis], d = direction[axis]
        let lo = minimum[axis], hi = maximum[axis]
        guard o.isFinite, d.isFinite, lo.isFinite, hi.isFinite, lo <= hi else { return false }
        if d == 0 {
            // Parallel to this slab: the coordinate never changes, so it is inside for all t or for none.
            if o < lo || o > hi { return false }   // never inside: miss, with no division by zero
            continue                               // always inside: this axis adds no constraint
        }
        // t where the ray crosses each of the two planes (in either order if d is negative).
        let a = (lo - o) / d, b = (hi - o) / d
        near = max(near, min(a, b))      // the latest entry over all axes
        far = min(far, max(a, b))        // the earliest exit over all axes
        if near > far { return false }   // the intervals no longer overlap: miss
    }
    return true                          // a non-empty [near, far] with t ≥ 0: hit
}

print(intersects(origin: SIMD3(2, 0, 0), direction: SIMD3(0, 1, 0),
                 minimum: SIMD3(-1, -1, -1), maximum: SIMD3(1, 1, 1)))    // false
print(intersects(origin: SIMD3(-3, 0, 0), direction: SIMD3(1, 0, 0),
                 minimum: SIMD3(-1, -1, -1), maximum: SIMD3(1, 1, 1)))    // true
```

##### Walk through the program

`near` starts at 0, limiting the query to the forward ray. For each axis, `a` and `b` are where the ray crosses the two planes; `min` and `max` order them for negative directions. Intersecting intervals narrows `[near, far]`; an empty interval is a miss. A zero direction component skips division and applies the containment rule. An all-zero direction becomes a point-containment test; reject it separately if your API requires a real ray. Extreme coordinates can still overflow intermediate values, so production code bounds the scene's numeric range.

#### Swift example — Conservative bounds for a hierarchy node

```swift
struct AABB: Equatable {
    var minimum: SIMD3<Double>
    var maximum: SIMD3<Double>

    // Smallest box that encloses both: per-axis min of the minimums and max of the maximums.
    func union(_ other: AABB) -> AABB {
        AABB(minimum: pointwiseMin(minimum, other.minimum),
             maximum: pointwiseMax(maximum, other.maximum))
    }

    // The invariant every BVH parent must satisfy for each child. `.<=` compares lane by lane,
    // and `all` requires every lane to be true.
    func contains(_ other: AABB) -> Bool {
        all(minimum .<= other.minimum) && all(other.maximum .<= maximum)
    }
}

let a = AABB(minimum: SIMD3(0, 0, 0), maximum: SIMD3(1, 1, 1))
let b = AABB(minimum: SIMD3(2, -1, 0), maximum: SIMD3(3, 0, 1))
let parent = a.union(b)
print(parent.contains(a), parent.contains(b))   // true true
```

##### Walk through the program

A parent's box is the union of its children's boxes: the componentwise minimum of minimums and maximum of maximums. `contains` checks the property every BVH node must satisfy, and a test can assert it for every node after construction or after an update. Here the parent spans (0, −1, 0) to (3, 1, 1), which contains both children.

#### Program structure

Use separate types for geometry, boxes, hierarchy nodes, and queries. Build a brute-force query first and keep it as an oracle. Measure construction and query time separately; a hierarchy that is expensive to rebuild may not suit moving geometry. Bound traversal stacks or recursion depth.

#### Verify it

- Compare accelerated and brute-force results on many random rays per scene, including rays parallel to faces, origins on faces, and degenerate (flat) boxes.
- Assert `parent.contains(child)` for every node after every build or refit.
- Define and test tie-breaking for equal-distance hits.

#### Check your understanding

1. Trace a ray parallel to one face with its origin outside that slab. Why is no division needed?
2. Which test detects a node bound that accidentally excludes a child?
3. Why is a false negative from a box test worse than a false positive?

#### Common misunderstandings

- "Fewer tests on average means correct." Degenerate and parallel cases need their own tests.
- "Division by zero gives infinity, so it works out." `0/0` gives `NaN`, and comparisons with `NaN` are false.
- "Recursion depth is bounded by the scene." Bound it explicitly.

#### Discussion question

What should an axis test conclude when a ray is parallel and its origin lies outside the slab?

#### Summary

A box is three slabs; a ray hits it when the slab intervals and t ≥ 0 overlap, with explicit handling for zero direction components. Parent bounds must contain children, because false misses hide geometry. Validate accelerated queries against a brute-force oracle. Phase IX integrates everything.

#### Sources

- [Physically Based Rendering (3rd ed.): Ray–Bounds Intersections](https://pbr-book.org/3ed-2018/Shapes/Basic_Shape_Interface): Read the slab method and its robustness discussion in Section 3.1.2.
- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Compare robustness concerns in rasterization.

## Phase IX — Integrated capstone

<a id="week-38"></a>
### Week 38 — Capstone architecture and protocol contracts

**You will be able to:**
- Define a boundary by what crosses it, who owns it, and how it fails.
- Choose when a protocol is justified and when a concrete type is enough.
- Keep platform dependencies at the edges of the dependency graph.
- Plan a vertical slice that exercises every hard boundary early.

#### Why this topic matters

The capstone connects input, simulation, rendering, Wasm, and native hosts. Each piece can work alone while the combination fails. Architecture here means writing down every boundary's contract and proving the contracts early with one thin end-to-end path, before building many disconnected modules.

#### Key definitions

##### Boundary

A point where responsibility or representation changes between components.

##### Contract

The inputs, outputs, state transitions, errors, and lifetime rules a boundary promises.

##### Vertical slice

A small behavior that crosses every important boundary end to end.

##### Adapter

A component translating between a platform interface and the core's interface.

##### Composition root

The one place where concrete implementations are created and connected.

#### How the idea works

Dependencies point toward the core. The core holds values and algorithms and imports no platform frameworks. Adapters (native window, browser, Metal, software renderer) depend on the core, never the reverse. A composition root picks implementations.

A protocol belongs at a boundary with more than one real implementation (a Metal and a software renderer) or a test double that matters. Data crosses boundaries as immutable snapshots. For a renderer, the contract must also say whether returning from `submit` means "accepted" or "finished", because resource reuse depends on it (Week 34).

```text
           ┌──────────── Application (composition root) ────────────┐
           │                                                         │
  Native host ─┐        Browser host ─┐        Metal renderer ─┐   Software renderer ─┐
               ▼                      ▼                        ▼                       ▼
               └──────────────────────▶   Core (values, rules, snapshots)   ◀─────────┘
```

#### Worked example

```text
Slice: one scene record → one input tick → one canonical state snapshot → one rendered image.
Each arrow documents: version, representation, owner, failure policy.
```

The slice gives a concrete acceptance path. A component diagram without inspectable data at each arrow does not show integration.

#### Swift example — A renderer-facing snapshot and contract

```swift
// What crosses the boundary: plain immutable values, safe to hand to another task.
// No Metal buffers, JavaScript objects or pointers, so any renderer can consume it.
struct FrameSnapshot: Sendable {
    let sequence: UInt64              // lets a renderer detect dropped or reordered frames
    let positions: [SIMD2<Float>]
}

struct RenderStatistics: Sendable {
    let submittedPoints: Int
}

// The substitution point: Metal, software and test renderers all conform.
// @MainActor makes the calling rule visible at every call site.
@MainActor
protocol FrameRenderer {
    /// Returns when the frame is accepted for rendering, not when it is finished.
    func submit(_ frame: FrameSnapshot) throws -> RenderStatistics
}

// Test double: counts what it was given. It draws nothing and proves nothing about pixels.
@MainActor
final class CountingRenderer: FrameRenderer {
    func submit(_ frame: FrameSnapshot) throws -> RenderStatistics {
        RenderStatistics(submittedPoints: frame.positions.count)
    }
}
```

##### Walk through the program

The snapshot contains only values and declares `Sendable`; it holds no Metal buffer, JavaScript object, database model, or pointer. The protocol is main-actor-isolated, so its access rule is visible at every call site; a real backend may choose a different isolation, but should state it as clearly. The doc comment states the completion semantics. `CountingRenderer` is a test double: its statistic counts submitted points, not pixels or completed GPU work, and its name says so.

#### Swift example — Validate input at the composition root

```swift
enum Week38 {
    struct Scene {
        let version: Int
        let ticks: Int
        // The whole input contract in one place: a supported version AND a bounded amount of work.
        // Checked before any renderer resources are allocated.
        var isValid: Bool { version == 1 && (0...10_000).contains(ticks) }
    }
}

print(Week38.Scene(version: 1, ticks: 10).isValid)   // true
print(Week38.Scene(version: 2, ticks: 10).isValid)   // false
```

The input contract combines a supported version with a bounded tick count. The composition root validates input before allocating renderer resources or starting simulation work, so invalid input fails fast and cheaply.

#### Program structure

A useful package layout: `Core` (values and algorithms), `HostNative` and `HostBrowser` (adapters), `RenderMetal` and `RenderSoftware` (backends), and `App` (composition root). Version every message exchanged with Wasm or a browser: widths, byte encoding, limits, errors, and ownership. `Sendable` protects Swift isolation boundaries; it does not define a wire format. Split a service when its parts have different lifetimes, platforms, or reasons to change.

#### Verify it

- Check that `Core` builds with no platform imports, for example by building it for a Wasm target.
- Run the vertical slice in each host and record what each step produced.
- Test each adapter against the core with fakes at the other boundaries.

#### Check your understanding

1. Why does `CountingRenderer` help a submission test but prove nothing about Metal output?
2. Which layer chooses the concrete renderer?
3. What protocol change is needed if `submit` returns before its resources can be reused?

#### Common misunderstandings

- "Every type needs a protocol." Only real substitution points do.
- "All modules compile, so the app works." Integration is shown by the slice.
- "Sendable defines the wire format." It defines Swift transfer safety only.

#### Discussion question

Which observation would demonstrate that two modules actually agree on a shared contract?

#### Summary

Point dependencies at the core, keep platforms in adapters, and connect them in one composition root. Pass immutable snapshots and state completion semantics in contracts. Prove the hardest boundaries with a vertical slice first; scope a full engine as explicitly deferred work. Week 39 tests the slice across backends.

#### Sources

- [Swift language: Concurrency](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Concurrency.md): Read actor isolation and Sendable for boundary design. Primary language guide.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Use a Wasm build of `Core` as a check that it has no platform dependencies.

<a id="week-39"></a>
### Week 39 — Cross-backend testing and release evidence

**You will be able to:**
- Choose exact or approximate comparison for each kind of output.
- Write a numeric comparator with absolute and relative tolerances.
- Compare images by worst-case error, not only by averages.
- Build a release evidence matrix that never marks unrun checks as passed.

#### Why this topic matters

The capstone has several backends: native and Wasm cores, software and Metal renderers. Some outputs should match exactly; others legitimately differ in the last bits. A test strategy must say which is which, justify every tolerance, and record exactly what was run where. Otherwise a broad tolerance hides a real bug, or a skipped GPU test looks like a pass.

#### Key definitions

##### Differential test

Running two implementations on the same input and comparing results.

##### Oracle

An independent reference that decides whether a result is right.

##### Tolerance

The accepted difference for a comparison, tied to the quantity measured.

##### Artifact manifest

A record linking built outputs to source revision, toolchain, environment, inputs, and results.

#### How the idea works

Integer state with a canonical encoding (Week 23) should match exactly across backends. Floating-point results need tolerances: an **absolute** tolerance for values near zero and a **relative** tolerance that scales with magnitude. Images need more: per-channel worst-case error, a count of pixels outside tolerance, and the same color space, resolution, and alpha interpretation on both sides. A mean error can hide one badly wrong pixel.

Two implementations agreeing does not make both right; they can share a bug. Analytical cases, where the answer is known independently, are the strongest oracles.

#### Worked example

```text
Two backends report identical canonical state bytes, and images differing by at most 1 on 3 edge pixels.
Report: state exact match ✓; image max channel error 1, 3 pixels over tolerance 0, within documented tolerance 1 ✓.
Do not merge these into one vague "pass".
```

#### Swift example — Compare finite numbers

```swift
func approximatelyEqual(_ a: Double, _ b: Double, absolute: Double, relative: Double) -> Bool {
    precondition(absolute.isFinite && relative.isFinite && absolute >= 0 && relative >= 0)
    guard a.isFinite, b.isFinite else { return false }   // NaN or infinity never "matches"
    if a == b { return true }                            // also covers 0 == 0 before any division
    let difference = abs(a - b)
    guard difference.isFinite else { return false }      // e.g. huge values of opposite sign overflowed
    let scale = max(abs(a), abs(b))                      // > 0 here, because a != b
    // Absolute tolerance handles values near zero; relative tolerance scales with magnitude.
    return difference <= absolute || difference / scale <= relative
}

print(approximatelyEqual(1, 1.000001, absolute: 0.00001, relative: 0.00001))   // true
print(approximatelyEqual(0, 1e-9, absolute: 0, relative: 0.01))                // false
```

##### Walk through the program

Nonfinite inputs are rejected, so `NaN` never matches. The exact-equality check also handles two zeros before any division. The absolute tolerance covers values near zero; the relative tolerance scales with magnitude. The second call shows why relative tolerance alone fails near zero: 0 and 10⁻⁹ differ by 100% of the larger value. Differences that overflow are rejected rather than compared.

#### Swift example — Compare two RGBA8 images

```swift
struct ImageComparison {
    let maxChannelError: Int
    let pixelsOverTolerance: Int
}

func compareRGBA8(_ a: [UInt8], _ b: [UInt8], tolerance: Int) -> ImageComparison? {
    // Different sizes aren't "a big difference", they're a broken comparison.
    guard a.count == b.count, a.count % 4 == 0, tolerance >= 0 else { return nil }
    var maxError = 0                                     // worst channel difference in the whole image
    var over = 0                                         // how many pixels exceed the tolerance
    for pixel in stride(from: 0, to: a.count, by: 4) {   // 4 bytes per pixel: R, G, B, A
        var pixelMax = 0
        for channel in 0..<4 {
            // Widen to Int before subtracting: UInt8 subtraction would trap below zero.
            pixelMax = max(pixelMax, abs(Int(a[pixel + channel]) - Int(b[pixel + channel])))
        }
        maxError = max(maxError, pixelMax)
        if pixelMax > tolerance { over += 1 }
    }
    // Report the worst case and the count, not a mean that could hide one badly wrong pixel.
    return ImageComparison(maxChannelError: maxError, pixelsOverTolerance: over)
}

let reference: [UInt8] = [0, 0, 0, 255, 10, 10, 10, 255]
let candidate: [UInt8] = [0, 0, 0, 255, 13, 10, 10, 255]
if let result = compareRGBA8(reference, candidate, tolerance: 2) {
    print(result.maxChannelError, result.pixelsOverTolerance)   // 3 1
}
```

##### Walk through the program

Mismatched sizes are an error, not a difference. Each pixel's worst channel error is computed, and the image's maximum and the number of pixels exceeding the tolerance are reported. Here the second pixel's red channel differs by 3, above the tolerance of 2. Both images must be in the same pixel format and color space before comparison; comparing an sRGB-encoded image with a linear one produces large meaningless errors.

#### Program structure

Keep shared fixtures in a backend-independent format. Each backend adapter takes the same inputs and returns owned, comparable outputs. A harness records artifact revision, environment, procedure, and results in a release matrix with separate rows for native CPU, Metal, Wasm runtime, and browser. Include analytical cases, differential cases, and boundary and error cases.

#### Verify it

- Justify each tolerance from a named source: rasterization rules, floating-point precision, color quantization.
- Mark unavailable hardware as **not run**, with the test definition retained.
- Label a native fallback as a fallback in the matrix, never as the backend it replaces.

#### Check your understanding

1. Why is relative tolerance alone weak near zero?
2. Which graphics bug could a mean pixel error hide?
3. What minimum evidence supports "this revision produced equivalent output on this CPU and this GPU"?

#### Common misunderstandings

- "A broad tolerance makes tests robust." It makes them blind.
- "Two backends agree, so both are correct." They may share a bug.
- "A skipped test is a pass." It is not run.

#### Discussion question

Which results can be compared exactly, and what justifies each approximate comparison?

#### Summary

Compare integer state exactly and floating-point results with justified absolute and relative tolerances. Compare images by worst-case channel error and outlier count in matching formats. Use independent oracles, and record evidence per backend, with unrun checks marked as such. Week 40 turns this evidence into a defense.

#### Sources

- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Review the guarantees each backend adapter must preserve.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Read how to produce the Wasm artifact under test.

<a id="week-40"></a>
### Week 40 — Defense, reproducibility, and maintenance

**You will be able to:**
- State a completion claim that a counterexample could disprove.
- Assemble evidence another developer can reproduce.
- Represent "not run" honestly in a release record.
- Write a maintenance plan that names what must be rechecked after changes.

#### Why this topic matters

A technical defense connects understanding to evidence. It shows that you can explain the system, change it under constraints, and reproduce its results from a documented state. A claim without reproducible evidence is an opinion; evidence without a precise claim proves nothing in particular.

#### Key definitions

##### Reproducibility

Repeating a defined procedure from recorded inputs and environment, and assessing the result.

##### Evidence claim

A statement whose scope is tied to specific observations or tests.

##### Invariant

A property that must remain true across all allowed state changes.

##### Maintenance risk

A condition that makes future changes unreliable, such as unclear ownership or undocumented platform assumptions.

##### Unaided explanation

An explanation produced without the notes or assistance an assessment excludes.

#### How the idea works

A strong claim names an invariant, shows where code enforces it, identifies how it could fail, and points to evidence from the exact revision under review. It distinguishes what is done from what is planned. A release is a bounded statement about one revision, build, and set of tested environments; toolchain updates, new hardware, or new inputs require re-verification.

#### Worked example

```text
Claim:    The parser rejects every input truncated before a required field is complete.
Evidence: <revision hash>; fixtures = every prefix of each valid message in <fixture set>;
          command `swift test --filter TruncationTests`; observed: <rejected count>/<total>;
          environment: <OS, architecture, toolchain version>.
Counterexample that would disprove it: any prefix that decodes successfully.
```

The claim does not say "the parser has no bugs". It names behavior a single counterexample could disprove. A live change, such as adding one bounded field while keeping every check, tests whether the reasoning is understood.

#### Swift example — A release record that cannot fake results

```swift
import Foundation

struct CheckRecord: Codable, Sendable {
    // Three outcomes, not two: "not run" is neither a pass nor a failure, and it needs
    // its own next action (go and run it).
    enum Status: String, Codable, Sendable {
        case passed, failed, notRun
    }
    let name: String
    let status: Status
    let evidenceLocation: String?    // where the log or artifact lives; nil when nothing was produced
}

struct ReleaseRecord: Codable, Sendable {
    let sourceRevision: String       // the exact commit these results belong to
    let environment: String          // toolchain, OS, device: results only hold for this
    let checks: [CheckRecord]

    var hasUnresolvedChecks: Bool {
        // An empty list counts as unresolved, so "all checks passed" can't be vacuously true.
        // Anything other than .passed (failed OR not run) blocks the release.
        checks.isEmpty || checks.contains { $0.status != .passed }
    }
}

let plan = ReleaseRecord(sourceRevision: "replace-with-actual-revision",
                         environment: "record actual toolchain and device",
                         checks: [CheckRecord(name: "GPU image comparison",
                                              status: .notRun,
                                              evidenceLocation: nil)])
print(plan.hasUnresolvedChecks)   // true
```

##### Walk through the program

`notRun` and `failed` are different statuses because they lead to different next actions, but both are unresolved. An empty check list counts as unresolved, so "every listed check passed" cannot be vacuously true. The sample is a plan with no invented evidence. `Codable` serializes the record; it does not verify that referenced files exist or belong to the named revision. A production report adds artifact hashes and a list of required checks.

#### Swift example — Report readiness without inventing completion

```swift
enum Week40 {
    static func readiness(passed: Int, required: Int) -> Double? {
        // Zero required checks is "nothing defined", not 100%: return nil instead of a fake score.
        guard required > 0, passed >= 0, passed <= required else { return nil }
        return Double(passed) / Double(required)   // computed from the numbers given; it can't verify them
    }
}

print(Week40.readiness(passed: 0, required: 8) as Any)   // Optional(0.0)
print(Week40.readiness(passed: 0, required: 0) as Any)   // nil
```

Zero of eight is a valid ratio of 0. Zero required checks returns `nil` rather than 100%. The function only computes from supplied numbers; it cannot verify them. The academy does not use it to award grades or turn reading activity into completion.

#### Program structure

Organize the release bundle into source and build instructions, architecture notes, user guidance, raw evidence, summarized results, and known limitations. Identify binaries by hash and platform. During a defense, walk one end-to-end path: the data entering, the owner of each resource, the invariant at each boundary, and the error path. Keep failing examples and what they taught you.

#### Verify it

- Have another person reproduce one claim from the bundle alone, without this chat or your memory.
- Check that every evidence file matches the revision and environment it claims.
- After any toolchain or dependency update, rerun the checks the maintenance plan lists.

#### Check your understanding

1. Pick a claim from your project and name a counterexample that would disprove it.
2. What exactly would another developer need to reproduce that check?
3. Why must a required hardware check stay "not run" when hardware is unavailable, even if the CPU model passes?

#### Common misunderstandings

- "An old passing log covers the current revision." It covers its own run.
- "Passing the provided tests proves correctness." It proves the properties those tests check.
- "Self-rated confidence or an agent's approval is independent review." It is not.

#### Discussion question

What would another developer need to reproduce your strongest completion claim?

#### Summary

Mastery shows in explaining a system, changing it under constraints, and reproducing evidence. Make claims falsifiable, tie evidence to revisions and environments, record unrun checks honestly, and plan the rechecks that maintenance will require.

#### Sources

- [Swift compiler: SIL documentation](https://raw.githubusercontent.com/swiftlang/swift/main/docs/SIL/SIL.md): Use compiler evidence, labeled with its build, in a defense.
- [Embedded Swift documentation](https://docs.swift.org/latest/documentation/embeddedswift/): An example of documenting toolchain-specific support as a maintenance assumption.

## Phase X — SwiftUI internals

This phase applies the course's habits to SwiftUI: name the owner of every value, find the identity that state is attached to, and measure before optimizing. The examples target the course toolchain with the iOS 18 / macOS 15 SDKs or later; APIs that need newer systems say so. SwiftUI's internal data structures are not public, so statements about how it works internally are labeled as observed behavior or as the documented model, never as a contract.

<a id="week-41"></a>
### Week 41 — View values, identity, and lifetime

**You will be able to:**
- Explain why a SwiftUI view is a short-lived value while its state is long-lived.
- Distinguish structural identity from explicit identity and predict which one a piece of code uses.
- Predict when state survives an update and when it is destroyed.
- Explain what `AnyView` costs and when a `@ViewBuilder` keeps more information.

#### Why this topic matters

Most surprising SwiftUI behavior has one cause: state is attached to an *identity*, not to the view struct you wrote. A text field that forgets what you typed after rotation, an animation that fades instead of moving, a list row that shows another row's state: each is an identity question. Once you can point at the identity, these stop being mysteries.

#### Key definitions

##### View value

An instance of a type conforming to `View`. It is a cheap, immutable description that SwiftUI creates, compares, and discards many times. It is not the thing on screen and it is not where state lives.

##### Identity

What SwiftUI uses to decide that a view in the new description is "the same view" as one in the previous description. State, lifetime, and animations attach to identity.

##### Structural identity

Identity derived from a view's position in the type structure of `body`. `if`/`else` produces a conditional container whose two branches are different positions, so they are different identities even when both branches create the same type.

##### Explicit identity

Identity supplied by a value: `ForEach` element IDs and the `.id(_:)` modifier. A new ID is a new view.

##### Lifetime

The span during which an identity exists. `@State` storage is created when an identity first appears and destroyed when it disappears.

#### How the idea works

`body` returns a value whose *type* encodes the structure: `VStack<TupleView<(Toggle<Text>, _ConditionalContent<A, B>)>>`. SwiftUI keeps its own long-lived graph of nodes for the views it has seen, keyed by identity; the details of that graph are private. On every update it evaluates the bodies it needs, walks the new value alongside the stored nodes, and matches them by identity. A matched node keeps its state and receives the new property values; an unmatched new node is created with fresh state; an old node with no match is destroyed, which ends the lifetime of its state.

Because identity comes from structure, *where* you put a condition matters. A condition that chooses between two views creates two identities. A condition inside a modifier's argument (`.opacity(hidden ? 0 : 1)`) keeps one identity and only changes a value. Inert modifiers do not change identity; `.id(_:)` does, on purpose.

`AnyView` erases the wrapped type. SwiftUI can still compare two `AnyView`s, but when the wrapped type changes it cannot match the subtrees and replaces the whole content, and it loses the static structure it would otherwise use. A `@ViewBuilder` function returns a concrete type such as `_ConditionalContent`, which keeps both facts.

#### Worked example

```text
A Counter view with @State count is shown in two parents. The user taps it 3 times, then flips a toggle.

Parent A:  if compact { Counter().font(.caption) } else { Counter().font(.title) }
           toggle → the other branch → a new identity → new State → count shows 0

Parent B:  Counter().font(compact ? .caption : .title)
           toggle → same position, same identity → count still shows 3

Parent C:  Counter().id(generation); button increments generation
           press → new explicit identity → count shows 0, on purpose
```

#### Swift example — Where state survives

```swift
import SwiftUI

enum Week41 {
    struct Counter: View {
        // Storage for `count` lives in SwiftUI's graph, attached to this view's identity.
        // The struct only holds a handle to it, so recreating the struct doesn't reset it.
        @State private var count = 0

        var body: some View {
            Button("Taps: \(count)") { count += 1 }
        }
    }

    /// Two branches = two identities: flipping `compact` destroys one Counter and creates another.
    struct BranchingParent: View {
        @State private var compact = false

        var body: some View {
            VStack {
                Toggle("Compact", isOn: $compact)
                if compact {
                    Counter().font(.caption)   // identity: "first branch of the conditional"
                } else {
                    Counter().font(.title)     // identity: "second branch": a different view
                }
            }
        }
    }

    /// One position = one identity: only the font value changes; the count survives.
    struct ModifierParent: View {
        @State private var compact = false

        var body: some View {
            VStack {
                Toggle("Compact", isOn: $compact)
                Counter().font(compact ? .caption : .title)
            }
        }
    }

    /// Explicit identity used deliberately: a new id means a new view with fresh state.
    struct ResettingParent: View {
        @State private var generation = 0

        var body: some View {
            VStack {
                Button("Start Over") { generation += 1 }
                Counter().id(generation)   // also resets everything inside, and plays transitions
            }
        }
    }
}
```

##### Walk through the program

`Counter` is recreated every time a parent's body runs, yet its count persists, because `@State` is a handle to storage that SwiftUI keeps for the identity. `BranchingParent` writes the same `Counter` twice, but in two branches of an `if`; the conditional's type has two slots, so toggling moves from one identity to the other and the first counter's storage is discarded. `ModifierParent` has a single slot, so the toggle only changes the environment value the font modifier writes. `ResettingParent` uses `.id` as a reset button: a new ID is a new identity, so the old state, any `.task` running inside, and any focus are all dropped, and insertion/removal transitions apply.

#### Pitfall — Erasing structure with AnyView

```swift
extension Week41 {
    // Avoid: the return type hides which branch was taken, and a type change replaces the subtree.
    static func erasedBadge(_ isNew: Bool) -> AnyView {
        isNew ? AnyView(Text("New").bold()) : AnyView(Image(systemName: "circle"))
    }

    // Prefer: the builder keeps the structure (`_ConditionalContent<Text, Image>`) in the type.
    @ViewBuilder
    static func badge(_ isNew: Bool) -> some View {
        if isNew {
            Text("New").bold()
        } else {
            Image(systemName: "circle")
        }
    }
}
```

`AnyView` is sometimes the right tool, for example a heterogeneous plug-in list. As a default for "my function returns different views", it discards the information SwiftUI uses to match identities cheaply.

#### Program structure

Keep long-lived values in a model or in the `@State` of the view that owns them, and keep view structs cheap to create: no work in initializers, no reference types created per initialization. Put conditions in modifier arguments when you want one identity, and in `if`/`switch` when you mean "a different view". Reserve `.id` for deliberate resets.

#### Verify it

- Add `let _ = Self._printChanges()` at the top of a body during debugging. It prints which inputs caused the body to run, and `@self`/`@identity` when the view itself is new. It is an underscored debugging aid, not API to ship.
- Write the three parents above, tap the counter, flip the toggle, and observe which counts survive.
- A UI test can assert that an entered value survives a size-class or Dynamic Type change.

#### Check your understanding

1. Why does `BranchingParent` reset the count while `ModifierParent` keeps it, although both create a `Counter` every time?
2. When is resetting state with `.id(_:)` the right tool, and what else does it reset besides `@State`?
3. Why does returning `AnyView` from a helper make identity harder to preserve than returning `some View` from a `@ViewBuilder`?

#### Common misunderstandings

- "SwiftUI keeps my view struct alive." It keeps nodes keyed by identity; the struct is recreated constantly.
- "Recreating a view resets its state." Only a change of identity does.
- "`.id` is a harmless way to force a refresh." It destroys and recreates the subtree, including tasks and focus.

#### Discussion question

A view struct may be created many times per second. Where does its `@State` live, and what decides when that storage is discarded?

#### Summary

Views are values; state lives with identity. Structural identity comes from position in the body's type, explicit identity from IDs. Conditions that choose views create identities; conditions inside modifier arguments do not. Prefer `@ViewBuilder` to `AnyView`, and use `.id` only for deliberate resets. Weeks 42 to 44 build on this: state, observation, and updates all attach to identity.

#### Sources

- [Apple: Demystify SwiftUI (WWDC21)](https://developer.apple.com/videos/play/wwdc2021/10022/): Identity, lifetime, and dependencies, the model this lecture follows.
- [Apple: State](https://developer.apple.com/documentation/swiftui/state): State storage and its lifetime.
- [Apple: id(_:)](https://developer.apple.com/documentation/swiftui/view/id%28_:%29): Explicit identity.

<a id="week-42"></a>
### Week 42 — State, Binding, and sources of truth

**You will be able to:**
- Name the single source of truth for each value on a screen.
- Explain why `@State` ignores later initial values, and design around it.
- Use bindings, including computed bindings and bindings into collections, without creating a second copy of the truth.

#### Why this topic matters

Duplicated truth is the most common SwiftUI bug: a child copies a value into its own `@State`, the parent changes the original, and the screen now shows two answers. Bindings exist so that a child can read and write a value without owning it.

#### Key definitions

##### Source of truth

The one storage location that owns a value. Everything else reads it, derives from it, or writes it through a binding.

##### `@State`

View-owned storage for a value (or a reference to an `@Observable` object), kept by SwiftUI for the view's identity. Its initial value is used only when the identity first appears.

##### `Binding`

A read-write reference to a value owned elsewhere: a getter and a setter, plus the transaction a write happens in. `$name` projects a binding from `@State`, `@Binding`, or `@Bindable`.

##### Derived value

A value computed from the truth (a filtered list, a formatted price). It should be computed, not stored, unless measurement shows the computation is too expensive.

#### How the idea works

`@State var count = 0` gives the struct a handle. The first time the identity appears, SwiftUI allocates storage and copies `0` into it. Every later struct created for the same identity evaluates `= 0` again, but that value is thrown away; the stored value wins. The same applies to `_count = State(initialValue: x)` in an initializer, which is why seeding state from a parameter only works once.

A binding does not store a value; it forwards. `$model.name` builds a binding from a binding by key path. `$items[i]` binds to an index, which goes stale if the array shrinks. `ForEach($items) { $item in }` binds by element identity instead. `Binding(get:set:)` adapts a value, for example a unit conversion, and `.constant(_:)` is a binding that ignores writes, useful in previews. Writing through a binding mutates the owner, which invalidates every view that read it, including the one that wrote.

#### Worked example

```text
Parent passes initial = 5 to Child, which does: _value = State(initialValue: initial)

1. Child appears      → storage created with 5        → shows 5
2. Parent sets 9      → Child struct recreated with 9 → storage already exists, keeps 5 → shows 5
3. Child taps +1      → storage becomes 6             → shows 6, parent still holds 9

Two values for one concept. Fixes: pass a Binding (one truth), or key the child with .id(initial)
when "a new initial value means start over" is the intended rule.
```

#### Swift example — One truth, several views

```swift
import SwiftUI

enum Week42 {
    struct TodoItem: Identifiable {
        let id: UUID
        var title: String
        var isDone = false
    }

    struct TaskList: View {
        // The single source of truth for the list: owned by this view.
        @State private var tasks = [TodoItem(id: UUID(), title: "Read Week 42")]

        var body: some View {
            List {
                // Bindings by identity: `$task` follows the element even if others are deleted.
                ForEach($tasks) { $task in
                    TaskRow(task: $task)
                }
                .onDelete { tasks.remove(atOffsets: $0) }
            }
        }
    }

    struct TaskRow: View {
        @Binding var task: TodoItem   // reads and writes the parent's element; owns nothing

        var body: some View {
            Toggle(isOn: $task.isDone) {          // binding derived by key path
                TextField("Title", text: $task.title)
            }
        }
    }

    struct Thermostat: View {
        @State private var celsius = 21.0   // the truth is stored in Celsius only

        // A computed binding: Fahrenheit is derived on read and converted back on write.
        private var fahrenheit: Binding<Double> {
            Binding(
                get: { celsius * 9 / 5 + 32 },
                set: { celsius = ($0 - 32) * 5 / 9 }
            )
        }

        var body: some View {
            VStack {
                Slider(value: $celsius, in: 10...30) { Text("Celsius") }
                Slider(value: fahrenheit, in: 50...86) { Text("Fahrenheit") }
                Text(celsius, format: .number.precision(.fractionLength(1)))
            }
        }
    }
}
```

##### Walk through the program

`TaskList` owns the array; rows own nothing. `ForEach($tasks)` hands each row a binding that locates its element by `id`, so deleting another row cannot make a row write into the wrong element. `TaskRow` derives `$task.isDone` and `$task.title` from its binding; every write goes straight into the parent's array, which invalidates the list and the row. `Thermostat` stores one number; the Fahrenheit slider reads and writes through a computed binding, so the two sliders can never disagree. Rounding happens only in the displayed text, never in the stored value.

#### Pitfall — Binding by index into a shrinking array

```swift
extension Week42 {
    struct FragileList: View {
        @State private var tasks: [TodoItem] = []

        var body: some View {
            List {
                // Avoid: an index is a position, not an identity. After a deletion, a row that
                // is still on screen can read or write `tasks[i]` past the new end and crash.
                ForEach(tasks.indices, id: \.self) { i in
                    TextField("Title", text: $tasks[i].title)
                }
            }
        }
    }
}
```

#### Program structure

For each screen, list the values and their owners before writing views. View-local UI state (expanded, focused, draft text) is `@State`. Shared or persisted data lives in a model (Week 43). Children receive plain values to display and bindings for what they edit. Editing forms that need Cancel keep a draft copy deliberately, as a named second value with an explicit commit.

#### Verify it

- For every `@State`, ask "who else has this value?" If the answer is not "nobody", there are two truths.
- Test deletion in lists while a row is being edited.
- In previews, `Binding.constant` shows a view whose writes go nowhere; use a small wrapper with `@State` to preview editing.

#### Check your understanding

1. Trace the worked example: what does the child show after the parent changes `initial` from 5 to 9, and why?
2. In `Thermostat`, where is the truth, and what happens to precision when the user drags the Fahrenheit slider?
3. Why is `ForEach($tasks)` safer than `ForEach(tasks.indices)` with `$tasks[i]`?

#### Common misunderstandings

- "`State(initialValue:)` in `init` updates the state." It seeds it once.
- "A binding is a copy." It is a getter and a setter pointing at someone else's storage.
- "Derived values should be cached in `@State`." That creates a second truth that can go stale.

#### Discussion question

For a form that edits an existing model, should the truth while editing be a draft in the form's `@State` or a binding to the model? Name what each choice makes easy and what it makes hard.

#### Summary

Every value needs exactly one owner. `@State` owns view-local values and keeps the first initial value for the identity's lifetime. Bindings let children read and write without owning; build them by key path, by element identity, or with `Binding(get:set:)` for derived forms. Avoid index bindings into collections that can shrink.

#### Sources

- [Apple: Managing user interface state](https://developer.apple.com/documentation/swiftui/managing-user-interface-state): Sources of truth and `@State`.
- [Apple: Binding](https://developer.apple.com/documentation/swiftui/binding): Bindings, projected values, and transactions.
- [Apple: Data Essentials in SwiftUI (WWDC20)](https://developer.apple.com/videos/play/wwdc2020/10040/): Designing sources of truth.

<a id="week-43"></a>
### Week 43 — Observation: dependency tracking and Observations

**You will be able to:**
- Explain how `@Observable` records which properties a view read, and which mutations invalidate it.
- Use `@State`, `@Bindable`, and the environment with observable models correctly.
- Observe changes outside views with `withObservationTracking` and the `Observations` sequence.

#### Why this topic matters

Observation replaced `ObservableObject` as the default model technology. It is faster mainly because it is more precise: a view updates when a property *it read* changes, not when anything in the object changes. That precision also changes which bugs you can have.

#### Key definitions

##### `@Observable`

A macro (Observation module, Swift 5.9+) that rewrites a class's stored properties into computed properties backed by an *observation registrar*. Reads report an access; writes report a mutation.

##### Tracked property

A property read during a tracking scope. Only tracked properties of the specific instance can trigger the scope's change handler. `@ObservationIgnored` opts a property out.

##### `withObservationTracking(_:onChange:)`

Runs a closure, records every observable property it reads, and calls `onChange` once, *before* the first of those properties changes. It is a one-shot registration.

##### `@Bindable`

A property wrapper that makes bindings (`$model.name`) to the properties of an observable object you do not own.

##### `Observations`

An `AsyncSequence` (SE-0475, Swift 6.2, iOS 26 / macOS 26 and later) that emits the value of a closure, first immediately and then after changes, coalescing changes made within one transaction.

#### How the idea works

SwiftUI evaluates `body` inside a tracking scope. Each read of a tracked property on an `@Observable` instance is recorded as a dependency of that view. When one of those properties is about to change, the view is marked for update. Properties the body did not read are not dependencies, so changing them does not update this view. Granularity is *per property per instance*: reading `library.books.count` reads the `books` property, so any mutation of `books`, including changing one element in place, invalidates the view. If the elements were observable classes, changing an element's property would invalidate only views that read that property of that element.

`ObservableObject` is coarser: any `@Published` change sends `objectWillChange`, and every view observing the object updates, whether or not it used that property.

Ownership is separate from observation. A view that *creates* a model owns it with `@State`. A view that receives a model uses a plain property (or `@Bindable` when it needs bindings) and observes it automatically. Models shared down the tree can be placed with `.environment(model)` and read with `@Environment(Model.self)`.

Outside views, `withObservationTracking` gives the same mechanism by hand; because `onChange` fires once and before the new value is stored, code must re-register and read the value later. `Observations { model.filter }` packages this into an async sequence that yields the closure's value after each transaction.

#### Worked example

```text
@Observable class Library { books: [Book]; filter: String; @ObservationIgnored cache }
A view's body reads library.filter and library.books.count.

Mutation                               Invalidates this view?
library.filter = "swift"               yes: filter was read
library.books.append(book)             yes: books was read (count reads the books property)
library.books[0].title = "New"         yes: Book is a struct, so this mutates the books property
library.cache = [:]                    no: ignored by observation
anotherLibrary.filter = "x"            no: dependencies are per instance
```

#### Swift example — Owning, passing, binding, and observing a model

```swift
import Observation
import SwiftUI

enum Week43 {
    struct Book: Identifiable { let id: Int; var title: String }

    @MainActor
    @Observable
    final class Library {
        var books: [Book] = [Book(id: 1, title: "The Swift Programming Language")]
        var filter = ""
        @ObservationIgnored var lookups = 0   // bookkeeping that no view should react to

        var visibleBooks: [Book] {            // computed: tracks `books` and `filter` through its reads
            filter.isEmpty ? books : books.filter { $0.title.localizedStandardContains(filter) }
        }
    }

    struct LibraryScreen: View {
        @State private var library = Library()   // this view owns the model's lifetime

        var body: some View {
            VStack {
                FilterField(library: library)
                List(library.visibleBooks) { Text($0.title) }   // dependencies: books, filter
            }
            .environment(library)                                // available to the whole subtree
        }
    }

    struct FilterField: View {
        @Bindable var library: Library   // does not own it; only needs `$library.filter`

        var body: some View {
            TextField("Filter", text: $library.filter)
        }
    }

    struct CountBadge: View {
        @Environment(Library.self) private var library   // read from the environment

        var body: some View {
            Text("\(library.books.count) books")         // dependency: books only, not filter
        }
    }

    /// Observation outside a view, by hand. `onChange` is one-shot and runs before the change.
    @MainActor
    static func watchFilter(of library: Library) {
        _ = withObservationTracking {
            library.filter                                // read = register a dependency
        } onChange: {
            Task { @MainActor in
                print("filter changed to:", library.filter)   // read after the change has landed
                watchFilter(of: library)                      // register again for the next change
            }
        }
    }

    /// The same idea as an async sequence (OS 26 and later).
    @available(iOS 26, macOS 26, *)
    @MainActor
    static func logFilters(of library: Library) async {
        for await filter in Observations({ library.filter }) {   // first value at once, then per transaction
            print("filter:", filter)
        }
    }
}
```

##### Walk through the program

`LibraryScreen` creates the model once per identity with `@State`. `FilterField` does not own it; `@Bindable` only adds the ability to form `$library.filter`. `List` reads `visibleBooks`, a computed property, so the view's dependencies are whatever that property read: `filter` and `books`. `CountBadge` reads only `books`, so typing in the filter does not update it. `lookups` is ignored, so incrementing it never invalidates anything. `watchFilter` shows the raw mechanism: `onChange` runs once, before the value changes, so it hops to the main actor, reads the new value there, and registers again. `logFilters` gets the same effect from `Observations`, which also coalesces several changes made in one transaction into one emitted value.

#### Pitfall — Taking ownership of a model you were given

```swift
extension Week43 {
    struct Detail: View {
        // Avoid: `@State` keeps the FIRST Library it ever receives for this identity. If the
        // parent later passes a different instance, this view keeps showing the old one.
        @State var library: Library

        var body: some View { Text(library.filter) }
    }
}
```

A received model should be a plain `let`/`var` property (or `@Bindable`). Only the creator owns it with `@State`. A related trap: `@State private var model = Model()` evaluates `Model()` every time the view struct is created, then discards it; keep model initializers cheap and free of side effects, or create the model in a `.task`.

#### Program structure

Make models `@MainActor @Observable final class` when they drive UI. Own them at the highest view that needs them, pass them down as plain properties or through the environment, and use `@Bindable` only where bindings are needed. Keep derived values as computed properties so their dependencies are tracked automatically. Mark caches, counters, and other bookkeeping `@ObservationIgnored`.

#### Verify it

- Use `Self._printChanges()` in two sibling views and change one property: only the view that read it should print.
- Count body evaluations in a test harness while mutating unrelated properties.
- For `Observations`, check the deployment target: it requires OS 26 or later.

#### Check your understanding

1. A body reads `library.books.count` and `library.filter`. Which of these invalidate it: appending a book, changing the filter, setting an `@ObservationIgnored` property, changing one book's title in place?
2. Why must `withObservationTracking`'s `onChange` re-register, and why is the new value not visible when it is called?
3. When would you use `Observations` instead of `onChange(of:)` in a view?

#### Common misunderstandings

- "Observation updates every view that uses the object." It updates views that read the changed property.
- "`@Bindable` owns the model." It only creates bindings.
- "`@State` with a class behaves like `@StateObject`." Its initial expression is evaluated on every view initialization; only the first result is kept.

#### Discussion question

What changes in update behavior when an app migrates from `ObservableObject` to `@Observable`, and which bugs can the migration expose or create?

#### Summary

`@Observable` makes dependencies precise: per property, per instance, recorded from what a body actually reads. Ownership stays explicit: the creator holds the model in `@State`, others receive it plainly, `@Bindable` adds bindings, and the environment shares it. Outside views, `withObservationTracking` is one-shot and fires before the change; `Observations` turns changes into an async sequence on OS 26 and later.

#### Sources

- [SE-0395: Observation](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0395-observability.md): The macro, the registrar, and tracking semantics.
- [SE-0475: Transactional observation of values](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0475-observed.md): The `Observations` async sequence.
- [Apple: Migrating from the ObservableObject protocol to the Observable macro](https://developer.apple.com/documentation/swiftui/migrating-from-the-observable-object-protocol-to-the-observable-macro): Ownership and wrappers after migration.

<a id="week-44"></a>
### Week 44 — View updates, invalidation, and measuring them

**You will be able to:**
- Describe the update cycle from a state change to pixels.
- Predict which bodies run after a change, and why some children skip.
- Move expensive work out of `body` and measure the effect with the right tools.

#### Why this topic matters

A slow SwiftUI screen is rarely slow because SwiftUI is slow. It is slow because a body does too much work, or because too many bodies depend on a value that changes often. Both are visible once you know what an update does.

#### Key definitions

##### Invalidation

Marking a view as needing a new body because one of its dependencies changed: a property of its struct, a state or observed property it read, or an environment value it read.

##### Body evaluation

Running `body` to produce a new description. It should be cheap and free of side effects.

##### Input comparison

Before running a child's body, SwiftUI compares the child's new view value with the previous one. When it judges them equal, it can skip the child's body. Values it cannot compare reliably, such as closures, make skipping less likely. `Equatable` conformance plus `.equatable()` supplies a comparison explicitly.

##### Hitch

A frame delivered late because the main thread was busy, for example evaluating bodies or laying out.

#### How the idea works

A change, such as a tap or a network result, writes to a source of truth. Views that depend on it are invalidated. At the next update, SwiftUI runs the invalidated bodies, compares the resulting child values with the previous ones, and continues only into children whose inputs changed or that are themselves invalidated. Then it lays out what changed and renders. All of this runs on the main actor, within a frame budget of about 8 ms at 120 Hz or 16 ms at 60 Hz.

Two consequences follow. First, the *width* of a dependency matters: a parent that reads a frequently changing value re-runs its body on every change, and every child whose inputs it rebuilds may be compared or re-run too. Narrow dependencies by moving reads into the smallest view that needs them. Second, the *cost* of a body matters: sorting, filtering, formatting with a new formatter, or decoding inside `body` happens on every evaluation. Compute derived data where its inputs change, and reuse formatters.

#### Worked example

```text
A list of 1,000 products and a search field. The parent's body reads `query`, filters and sorts all
1,000 items, and builds rows.

Typing "s", "sw", "swi" → 3 parent body runs → 3 × (filter + sort 1,000 items) on the main thread.
Rows whose name and price are unchanged compare equal and skip their bodies.

Moving the filtered, sorted result into the model, recomputed when `query` or the data changes,
keeps the parent's body to "read the result and build rows".
```

#### Swift example — Narrow dependencies and cheap bodies

```swift
import SwiftUI

enum Week44 {
    struct Product: Identifiable, Equatable {
        let id: Int
        var name: String
        var price: Decimal
    }

    @MainActor
    @Observable
    final class Catalog {
        var products: [Product] = []
        var query = "" { didSet { recompute() } }      // derived data is recomputed where it changes...
        private(set) var visible: [Product] = []        // ...and stored once, not rebuilt in every body

        func replaceProducts(_ new: [Product]) {
            products = new
            recompute()
        }

        private func recompute() {
            visible = products
                .filter { query.isEmpty || $0.name.localizedStandardContains(query) }
                .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }

    struct ProductRow: View, Equatable {
        let product: Product   // plain, comparable inputs: equal values let SwiftUI skip this body

        var body: some View {
            HStack {
                Text(product.name)
                Spacer()
                Text(product.price, format: .currency(code: "USD"))   // format styles are cached; no formatter per call
            }
        }
    }

    struct ProductList: View {
        @Bindable var catalog: Catalog

        var body: some View {
            // let _ = Self._printChanges()   // uncomment while debugging: prints why this body ran
            List(catalog.visible) { product in
                ProductRow(product: product).equatable()   // compare with ==, then decide whether to re-run
            }
            .searchable(text: $catalog.query)
        }
    }
}
```

##### Walk through the program

Filtering and sorting move into `Catalog.recompute()`, which runs when `query` or the products change, not every time a body runs. `ProductList` reads only `visible` and `query`. `ProductRow` takes a single `Equatable` value and is wrapped in `.equatable()`, so SwiftUI compares rows with `==` and skips unchanged ones. The price uses a format style rather than a new `NumberFormatter` per body. Whether this is worth it is a measurement question: for 20 rows the original version is fine.

#### Pitfall — Work and side effects in body

```swift
extension Week44 {
    struct SlowDate: View {
        let date: Date

        var body: some View {
            // Avoid: a new DateFormatter on every evaluation, and a side effect during an update.
            let formatter = DateFormatter()
            formatter.dateStyle = .full
            print("rendering")             // runs an unpredictable number of times
            return Text(formatter.string(from: date))
        }
    }
}
```

Use `Text(date, format: .dateTime...)` or a static formatter, and keep side effects in actions, `.task`, or `onChange`.

#### Program structure

Keep bodies declarative: read values, build views. Put derived data in models with clear recompute points. Split a large view where dependencies differ, so a fast-changing value is read only in the small view that displays it. Pass children the data they display, not the whole model, when that keeps their inputs simple and comparable.

#### Verify it

- `Self._printChanges()` shows why a body ran.
- Instruments' SwiftUI template (recent Xcode versions) shows body evaluations, long updates, and what caused them; the Time Profiler shows where main-thread time goes; the Hitches instrument shows late frames.
- Profile a release build on a device with realistic data sizes, and compare before and after a change.

#### Check your understanding

1. Which inputs of a child view can SwiftUI compare, and why does a closure property make skipping less likely?
2. In the original version of the worked example, list what runs when the user types one character.
3. Where does the sort run in the improved version, and how often?

#### Common misunderstandings

- "Every state change re-renders the whole screen." Only dependent views are invalidated, and unchanged children can skip.
- "Body evaluation is expensive in itself." Building small structs is cheap; the work you put inside is what costs.
- "`.equatable()` makes everything faster." It helps when comparison is cheaper than the body and inputs often stay equal.

#### Discussion question

How do you decide whether an extra body evaluation matters, and what evidence would show that it does?

#### Summary

A change invalidates dependent views; SwiftUI re-runs their bodies, compares children, and lays out and renders what changed, all on the main actor within a frame budget. Keep dependencies narrow and bodies cheap: derive data where it changes, reuse formatters, keep side effects out. Measure with `_printChanges`, the SwiftUI instrument, and hitch tools before and after.

#### Sources

- [Apple: Demystify SwiftUI performance (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10160/): Dependencies, body cost, and identity in lists.
- [Apple: Optimize SwiftUI performance with Instruments (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/306/): The SwiftUI instrument.
- [Apple: Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance): Measuring updates.

<a id="week-45"></a>
### Week 45 — The layout protocol: proposals, sizes, and placement

**You will be able to:**
- Explain SwiftUI layout as propose, choose, place.
- Predict how stacks divide space and what `frame`, `fixedSize`, and `layoutPriority` change.
- Write a custom `Layout`.

#### Why this topic matters

SwiftUI layout looks like magic until you see its single rule: *the parent proposes, the child decides, the parent places*. Every "why is this view that size?" question is answered by following proposals down and sizes back up.

#### Key definitions

##### Proposal

A `ProposedViewSize` sent from parent to child: an optional width and height. `nil` means "your ideal size", `0` asks for the minimum, `.infinity` asks for the maximum, and a number is a concrete offer.

##### Size choice

The child returns its size for that proposal. A child may ignore the proposal: a non-resizable `Image` reports its image size, and `Text` reports the size its wrapped lines need.

##### Placement

The parent positions each child in its own coordinate space. A child cannot position itself.

##### Flexibility

How much a view's size changes between its minimum and maximum. Stacks use it to decide which children get space first.

##### `Layout`

A protocol for custom containers: `sizeThatFits(proposal:subviews:cache:)` and `placeSubviews(in:proposal:subviews:cache:)`. `HStackLayout`, `VStackLayout`, `ZStackLayout`, and `GridLayout` are system types that conform to it.

#### How the idea works

The root view is proposed the window or scene size. Each container turns its proposal into proposals for its children, asks each for a size, chooses its own size, and finally places the children. Modifiers are layout containers too: `.padding(16)` proposes 16 points less on each side and reports 16 more; `.frame(width: 100)` proposes 100 to its child and reports 100 regardless of the child's answer, centering the child by default; `.frame(maxWidth: .infinity)` reports as much as it is offered; `.fixedSize()` proposes `nil`, the ideal size, so text stops wrapping or truncating.

Stacks are documented in Apple's talks and observable as follows. An `HStack` subtracts spacing, then offers space to children in order of increasing flexibility, each receiving an equal share of what remains, and children with a higher `layoutPriority` are served first. The exact algorithm is behavior to measure, not a contract, but the model predicts real results well.

#### Worked example

```text
An HStack proposed 300 pt wide with spacing 8 holds:
  Image (fixed 100 pt)  and  Text("A long lesson title that needs wrapping") (ideal width 260)

Available for children: 300 − 8 = 292
The least flexible child goes first: Image, offered 292 / 2 = 146 → takes 100
Remaining 192 goes to Text → wraps to fit 192 pt, then reports its width and height
HStack size: 100 + 8 + 192 = 300 wide; height = the taller of the two
```

#### Swift example — A custom equal-width layout

```swift
import SwiftUI

enum Week45 {
    /// Lays out children in a row, each as wide as the widest child's ideal width.
    struct EqualWidthHStack: Layout {
        var spacing: CGFloat = 8

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            guard !subviews.isEmpty else { return .zero }
            // Ask each child for its ideal size (a nil proposal), then size every cell to the largest.
            let ideal = subviews.map { $0.sizeThatFits(.unspecified) }
            let cellWidth = ideal.map(\.width).max() ?? 0
            let height = ideal.map(\.height).max() ?? 0
            let gaps = spacing * CGFloat(subviews.count - 1)
            // This layout reports its ideal size and ignores narrower proposals; the parent decides
            // what to do if it doesn't fit (clip, scroll, or choose another layout: Week 46).
            return CGSize(width: cellWidth * CGFloat(subviews.count) + gaps, height: height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard !subviews.isEmpty else { return }
            let cellWidth = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
            // Propose the cell size to each child so flexible children (buttons, frames) fill it.
            let cell = ProposedViewSize(width: cellWidth, height: bounds.height)
            var x = bounds.minX
            for subview in subviews {
                subview.place(at: CGPoint(x: x + cellWidth / 2, y: bounds.midY), anchor: .center, proposal: cell)
                x += cellWidth + spacing
            }
        }
    }

    struct Choices: View {
        var body: some View {
            EqualWidthHStack {
                Button("Yes") {}.frame(maxWidth: .infinity)   // flexible: fills the cell it is proposed
                Button("Maybe later") {}.frame(maxWidth: .infinity)
                Button("No") {}.frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}
```

##### Walk through the program

`sizeThatFits` asks every child for its ideal size by proposing `.unspecified`, picks the largest width as the cell width, and reports the total. `placeSubviews` proposes the cell size back to each child and places it by its center. The buttons use `.frame(maxWidth: .infinity)`, so the frame reports the full cell width it is offered and the button backgrounds line up. Computing sizes twice is fine for three buttons; a layout with many or expensive children can store measurements in `cache` (`makeCache(subviews:)`).

#### Pitfall — Expecting a frame to resize an image

```swift
extension Week45 {
    struct Avatar: View {
        var body: some View {
            // Avoid: a non-resizable Image keeps its own size; the frame just centers it in 40×40,
            // so a large image overflows and a small one leaves gaps.
            Image(systemName: "person.circle").frame(width: 40, height: 40)

            // Prefer: make it resizable, choose how it fits, then constrain it.
            Image(systemName: "person.circle")
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
        }
    }
}
```

#### Program structure

Reach for stacks, grids, `frame`, `padding`, and `layoutPriority` first. Write a `Layout` when the rule is genuinely about sizes and positions (equal widths, flow, radial). Keep layout code free of state changes; geometry-dependent state belongs in Week 47's tools.

#### Verify it

- Add `.border(.red)` to see each view's reported frame.
- Preview at several widths and Dynamic Type sizes.
- Unit-test a custom `Layout` by checking `sizeThatFits` results against expected numbers.

#### Check your understanding

1. Redo the worked example for a 200 pt proposal. What width does the text get?
2. `EqualWidthHStack` ignores a proposal narrower than its ideal width. What happens on screen, and whose job is it to fix that?
3. What is the difference between `.fixedSize()` and `.frame(width:)` for a long `Text`?

#### Common misunderstandings

- "A parent sets its child's size." It proposes; the child decides.
- "`frame` resizes content." It is a container that proposes and reports a size; content may ignore it.
- "Layout runs once." It runs whenever proposals or inputs change, often several times per update.

#### Discussion question

Who decides a view's size in SwiftUI, and what can a parent do when a child's choice does not fit?

#### Summary

Layout is propose, choose, place. Modifiers are containers that transform proposals and sizes. Stacks give space to the least flexible children first, adjusted by layout priority. Custom `Layout` types implement the same two steps, measuring children with proposals and placing them in bounds.

#### Sources

- [Apple: Layout](https://developer.apple.com/documentation/swiftui/layout): The protocol and its two required methods.
- [Apple: Compose custom layouts with SwiftUI (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10056/): Proposals, `Layout`, and `AnyLayout`.
- [Apple: Building custom views in SwiftUI (WWDC19)](https://developer.apple.com/videos/play/wwdc2019/237/): The propose, choose, place model and stack behavior.

<a id="week-46"></a>
### Week 46 — AnyLayout and ViewThatFits: adaptive layout without losing state

**You will be able to:**
- Explain why switching between `HStack` and `VStack` with `if` loses state, and how `AnyLayout` avoids it.
- Predict which child `ViewThatFits` chooses for a given proposal.
- Choose between container-driven adaptation (`AnyLayout`) and content-driven adaptation (`ViewThatFits`).

#### Why this topic matters

Adaptive layout is where Week 41 and Week 45 meet. The obvious code, "horizontal when wide, vertical when narrow", silently resets text fields, restarts tasks, and replaces animations with cross-fades, because it changes identity. `AnyLayout` and `ViewThatFits` are the two tools designed for this job, and they behave very differently.

#### Key definitions

##### `AnyLayout`

A type-erased `Layout`. Wrapping `HStackLayout()` or `VStackLayout()` in `AnyLayout` lets one container keep its identity while its layout algorithm changes.

##### Layout-conforming stacks

`HStackLayout`, `VStackLayout`, `ZStackLayout`, and `GridLayout` are `Layout` types that behave like their view counterparts and can be called like containers: `layout { ... }`.

##### `ViewThatFits`

A container that evaluates its children in order and displays the first whose *ideal size* fits the proposal along the constrained axes. If none fits, it displays the last one.

##### Ideal size

The size a view reports for a `nil` proposal (Week 45): for text, its single-line width.

#### How the idea works

`HStack { a; b }` and `VStack { a; b }` are different types. Choosing between them with `if` produces a conditional with two branches, so `a` and `b` in the horizontal branch are not the same identities as `a` and `b` in the vertical branch. Switching branches destroys one set and creates the other. You cannot use a ternary either, because the two types differ; wrapping both in `AnyView` compiles but still replaces the subtree when the wrapped type changes.

With `AnyLayout`, the container is a single view whose layout *value* changes. Its children stay at the same positions, so they keep their identity, state, and running tasks. Because the children persist, a change inside `withAnimation` animates their positions from the old arrangement to the new one.

`ViewThatFits` instead measures alternatives. For each child, in order, it compares the child's ideal size with the proposal on the axes you pass (`.horizontal`, `.vertical`, or both) and shows the first that fits. Each alternative is a different child, so when the choice changes, the old one disappears and the new one appears; state inside an alternative does not carry over. It suits content whose best form depends on its own size: full label, short label, icon.

#### Worked example

```text
ViewThatFits(in: .horizontal) with children of ideal width 200, 120, and 50 pt:

proposed 250 → first fits (200 ≤ 250)          → shows child 1
proposed 150 → first doesn't fit, second does  → shows child 2
proposed  90 → only the third fits             → shows child 3
proposed  40 → none fits                       → shows the last child anyway (child 3), which
                                                 then truncates, wraps, or overflows
```

#### Swift example — Switching layouts, keeping state

```swift
import SwiftUI

enum Week46 {
    struct NameField: View {
        @State private var name = ""   // must survive layout switches
        var body: some View {
            TextField("Your name", text: $name).textFieldStyle(.roundedBorder)
        }
    }

    /// Container-driven: the arrangement depends on the environment, not on the content.
    struct ProfileRow: View {
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            // One container whose layout value changes, so its children keep their identity.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(spacing: 12))

            layout {
                Image(systemName: "person.crop.circle").font(.largeTitle)
                NameField()                                   // typed text survives the switch
            }
            .animation(.snappy, value: typeSize)              // children move instead of cross-fading
        }
    }

    /// Content-driven: the best form depends on how much room the text needs.
    struct PriceLabel: View {
        let price: String

        var body: some View {
            ViewThatFits(in: .horizontal) {
                Text("Total price including tax: \(price)")   // preferred, if it fits on one line
                Text("Total: \(price)")
                Text(price)                                   // last resort: shown even if it doesn't fit
            }
            .lineLimit(1)
        }
    }

    /// Width-driven with an explicit threshold: measure the container, choose a layout.
    struct ActionBar: View {
        @State private var width: CGFloat = 0

        var body: some View {
            let layout = width > 420 ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout())
            layout {
                Button("Mark as Studied") {}
                Button("Next Lesson") {}
            }
            .buttonStyle(.bordered)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }   // Week 47
        }
    }
}
```

##### Walk through the program

`ProfileRow` builds the layout value from the Dynamic Type size and calls it like a container. The image and `NameField` occupy the same positions in both arrangements, so `NameField`'s `@State` and the text field's focus survive the switch, and `.animation(_:value:)` animates the move. `PriceLabel` lets `ViewThatFits` try three texts; with `.lineLimit(1)`, each text's ideal width is its single-line width, and the first that fits the proposed width wins. `ActionBar` switches on its own measured width with `AnyLayout`, so the buttons keep their identity too.

#### Pitfall — Branching between stacks

```swift
extension Week46 {
    struct ResettingRow: View {
        let compact: Bool

        var body: some View {
            // Avoid: two branches, two identities. NameField's text is lost on every switch,
            // and the change cross-fades instead of moving.
            if compact {
                VStack { Image(systemName: "person"); NameField() }
            } else {
                HStack { Image(systemName: "person"); NameField() }
            }
        }
    }
}
```

The same loss happens inside `ViewThatFits` when the alternatives contain state: keep stateful views outside it, or make alternatives stateless.

#### Program structure

Decide what drives the adaptation. If it is the container (size class, measured width, Dynamic Type), keep the children fixed and switch an `AnyLayout`. If it is the content (a label that must fit), offer `ViewThatFits` alternatives that are stateless. Keep thresholds in one place, and test at the boundaries.

#### Verify it

- Type into the field, then change Dynamic Type or resize the window: the text must remain.
- Preview `PriceLabel` at several widths and confirm which alternative appears.
- Wrap a change in `withAnimation` and confirm children move rather than fade.

#### Check your understanding

1. When switching from horizontal to vertical, what does `AnyLayout` preserve that `if`/`else` does not?
2. For ideal widths 200, 120, and 50, which child does `ViewThatFits(in: .horizontal)` show at proposals of 150, 90, and 40?
3. When would you choose `ViewThatFits` over `AnyLayout`, and the other way round?

#### Common misunderstandings

- "`compact ? HStack {} : VStack {}` works." The branches have different types; it doesn't compile, and `AnyView` would still reset state.
- "`ViewThatFits` picks the best-looking option." It picks the first whose ideal size fits, in your order.
- "`ViewThatFits` preserves state between options." Each option is a separate child.

#### Discussion question

Why can't you switch between `HStack` and `VStack` with a ternary, and what exactly does `AnyLayout` change to make the switch preserve identity?

#### Summary

`AnyLayout` changes a container's algorithm while keeping its children's identity, so state survives and changes animate. `ViewThatFits` chooses the first child whose ideal size fits, falling back to the last; its alternatives are separate identities. Use `AnyLayout` for container-driven adaptation and `ViewThatFits` for content-driven alternatives without state.

#### Sources

- [Apple: AnyLayout](https://developer.apple.com/documentation/swiftui/anylayout): Type-erased layouts that preserve identity.
- [Apple: ViewThatFits](https://developer.apple.com/documentation/swiftui/viewthatfits): The selection rule.
- [Apple: Compose custom layouts with SwiftUI (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10056/): `AnyLayout` and `ViewThatFits` in context.

<a id="week-47"></a>
### Week 47 — Geometry: GeometryReader, onGeometryChange, and preferences

**You will be able to:**
- Explain how `GeometryReader` participates in layout and why it often changes the layout it measures.
- Read sizes and frames with `onGeometryChange` without feedback loops.
- Pass measurements up the tree with preferences, and size views relative to containers without measuring.

#### Why this topic matters

Measuring a view is the most common reason people reach for `GeometryReader`, and the most common source of layout bugs: views that expand to fill the screen, content stuck in the top-leading corner, and "modifying state during view update" warnings. Modern SwiftUI offers narrower tools for each job.

#### Key definitions

##### `GeometryReader`

A container view that accepts the entire proposal (it is fully flexible), places its content at its top-leading corner, and passes a `GeometryProxy` with its size, safe-area insets, and `frame(in:)` for coordinate conversions.

##### Coordinate space

A frame of reference for positions: `.local`, `.global`, `.named("name")`, or `.scrollView`.

##### `onGeometryChange(for:of:action:)`

A modifier that reads geometry of the view it is attached to, transforms it into an `Equatable` value, and calls `action` when that value changes. It does not change layout. It is available from iOS 18 / macOS 15 and back-deployed to iOS 16 / macOS 13.

##### Preference

Data flowing *up* the tree: children set values for a `PreferenceKey`, the key's `reduce` combines them, and an ancestor reads the result with `onPreferenceChange`.

##### `containerRelativeFrame`

A modifier that sizes a view relative to its nearest container (a scroll view's visible area, a window) without reading geometry.

#### How the idea works

A `GeometryReader` is a layout container like any other (Week 45), but an unusual one: it reports the full size it was proposed. Wrapping a `Text` in one inside a `VStack` therefore makes that row take all available height; the text is placed at the top-leading corner rather than centered. Measuring by wrapping changes what you measure. The old workaround, a `GeometryReader` in a `.background`, takes the background's proposal (the view's size) and avoids that, but storing the value usually happened in `onAppear`, missing later changes, or directly in the body, which writes state during an update.

`onGeometryChange` runs after layout. It evaluates your transform on the geometry, compares the result with the previous one, and calls the action only when it changes. Writing to `@State` there is safe because it is not part of evaluating a body. It can still create a loop if the measured size depends on the state you write, so measure something that doesn't.

Preferences invert the direction: a child declares a value, ancestors receive the reduced result. Anchor preferences (`anchorPreference`) carry positions that an ancestor resolves in its own coordinate space through a `GeometryProxy`; this is how highlight overlays and custom tab indicators are built.

`containerRelativeFrame` and `visualEffect` cover two frequent reasons to measure without measuring: sizing items as a fraction of the visible area, and changing appearance (scale, blur, offset) based on position without affecting layout.

#### Worked example

```text
VStack in a 400 × 800 area containing Text("Title") and GeometryReader { Text("Body") }:

Text("Title") takes its ideal height, about 20 pt.
GeometryReader accepts all remaining height (about 780 pt) and the full 400 pt width.
Text("Body") is placed at the reader's top-leading corner, not centered.

The same measurement with .onGeometryChange on Text("Body"): the layout doesn't change,
and the action receives the text's actual size whenever it changes.
```

#### Swift example — Measure, relate, and report geometry

```swift
import SwiftUI

enum Week47 {
    /// An underline exactly as wide as its title, measured without changing layout.
    struct UnderlinedTitle: View {
        let title: String
        @State private var titleWidth: CGFloat = 0

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.title2.bold())
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.width                 // reduce the geometry to the one value we need
                    } action: { newWidth in
                        titleWidth = newWidth            // runs after layout, only when the width changes
                    }
                Capsule().frame(width: titleWidth, height: 3)   // depends on the title, not the other way round
            }
        }
    }

    /// Cards sized relative to the scroll view's visible width, with no measuring at all.
    struct Carousel: View {
        var body: some View {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 12) {
                    ForEach(0..<10, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.tint)
                            // Two thirds of the visible width: 3 columns, each card spans 2.
                            .containerRelativeFrame(.horizontal, count: 3, span: 2, spacing: 12)
                            .frame(height: 140)
                            // Position-dependent appearance that doesn't affect layout.
                            .visualEffect { content, proxy in
                                let minX = proxy.frame(in: .scrollView).minX
                                return content.opacity(minX < 0 ? 0.6 : 1)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)       // snaps to cards
        }
    }

    /// Reporting a value up the tree: the tallest card's height, for an ancestor to use.
    struct TallestHeightKey: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = max(value, nextValue())              // combine children's values: keep the maximum
        }
    }

    struct EqualHeightCards: View {
        @State private var tallest: CGFloat = 0

        var body: some View {
            HStack(alignment: .top) {
                ForEach(["Short", "A much longer description that wraps"], id: \.self) { text in
                    Text(text)
                        .padding()
                        .frame(width: 140, alignment: .topLeading)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { _ in }
                        .background(GeometryReader { proxy in
                            Color.clear.preference(key: TallestHeightKey.self, value: proxy.size.height)
                        })
                        .frame(minHeight: tallest, alignment: .topLeading)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .onPreferenceChange(TallestHeightKey.self) { tallest = $0 }
        }
    }
}
```

##### Walk through the program

`UnderlinedTitle` attaches `onGeometryChange` to the text, reduces the proxy to a width, and stores it; the underline reads the stored width. Because the underline's width never feeds back into the title's width, there is no loop. `Carousel` never measures: `containerRelativeFrame` divides the scroll view's visible width into three columns and gives each card two of them, and `visualEffect` fades cards based on their position in the scroll view without changing layout. `EqualHeightCards` reports each card's natural height with a background `GeometryReader` (which takes the card's size as its proposal, so it doesn't change the layout) and a preference; the `HStack` receives the maximum and applies it as a minimum height to every card.

#### Pitfall — Measuring by wrapping

```swift
extension Week47 {
    struct ExpandingRow: View {
        @State private var width: CGFloat = 0

        var body: some View {
            // Avoid: the reader takes all the space it is offered, so this row stretches to fill
            // the available height, and its content sits in the top-leading corner.
            GeometryReader { proxy in
                Text("Width: \(Int(proxy.size.width))")
            }
        }
    }
}
```

`GeometryReader` is the right tool when a view should fill its space *and* draw based on that size, such as a chart or a custom gauge.

#### Program structure

Prefer layout tools first (`frame`, `Layout`, `containerRelativeFrame`). Measure with `onGeometryChange` when a value must be stored, preferences when an ancestor needs a child's measurement, `visualEffect` for position-based appearance, and `GeometryReader` when a view draws to fill its space. Keep measured values out of the inputs of the view being measured.

#### Verify it

- Add borders to see what each reader occupies.
- Watch the console for "Modifying state during view update" and for repeating geometry actions, which indicate a loop.
- Rotate, resize, and change Dynamic Type; the stored measurements must follow.

#### Check your understanding

1. A `GeometryReader` wraps a `Text` inside a `VStack` that is proposed 400 × 800. What size does the reader take, and where does the text appear?
2. Why is writing a measured size into state from inside `body` a problem, and how does `onGeometryChange` avoid it?
3. When would you pass a child's size to a parent with a preference instead of with `onGeometryChange`?

#### Common misunderstandings

- "`GeometryReader` measures its content." It reports its own proposed size.
- "Reading geometry is free." Every measurement that feeds state can trigger another update; keep the chain one-directional.
- "Relative sizing needs a `GeometryReader`." `containerRelativeFrame` and `Layout` handle most cases.

#### Discussion question

When should a view *not* know its own size, and what does it gain by letting its container decide?

#### Summary

`GeometryReader` is a greedy container that exposes its size; wrapping content in it changes layout. `onGeometryChange` measures after layout and calls you only on change. Preferences carry measurements up the tree; `containerRelativeFrame` and `visualEffect` remove many reasons to measure at all. Keep measurement chains one-directional to avoid loops.

#### Sources

- [Apple: GeometryReader](https://developer.apple.com/documentation/swiftui/geometryreader): The container and its proxy.
- [Apple: onGeometryChange(for:of:action:)](https://developer.apple.com/documentation/swiftui/view/ongeometrychange%28for:of:action:%29): Measuring without changing layout.
- [Apple: containerRelativeFrame(_:alignment:)](https://developer.apple.com/documentation/swiftui/view/containerrelativeframe%28_:alignment:%29): Sizing relative to a container.
- [Apple: PreferenceKey](https://developer.apple.com/documentation/swiftui/preferencekey): Values that flow up the tree.

<a id="week-48"></a>
### Week 48 — Lazy containers, ForEach identity, and scrolling

**You will be able to:**
- Explain what "lazy" means for `LazyVStack`, `LazyVGrid`, and `List`, and what it doesn't promise.
- Choose stable, unique identities for `ForEach`, and predict the bugs unstable ones cause.
- Control and observe scroll position by identity.

#### Why this topic matters

Lists are where scale meets identity. A `VStack` of 10,000 rows builds 10,000 rows before showing anything; a lazy container builds a screenful. And because every row's state, animation, and scroll position are keyed by its ID, a careless ID choice moves state between rows or makes deletions animate the wrong row.

#### Key definitions

##### Lazy container

`LazyVStack`, `LazyHStack`, `LazyVGrid`, and `LazyHGrid` create a row's view when it approaches the visible region. They estimate the size of rows not yet created. They do not promise to destroy rows that scroll away or to reuse them.

##### `List`

A container backed by the platform's collection and table views, which reuse cells. Row state still follows row identity, not cells.

##### `ForEach` identity

Each element's ID, from `Identifiable` or `id:`. It must be stable (the same element keeps it) and unique (no two elements share it).

##### Scroll target and position

`scrollTargetLayout()` marks a container's children as scroll targets; `scrollPosition(id:)` binds the ID of the target at the scroll position, for reading and for scrolling.

#### How the idea works

An eager `VStack` inside a `ScrollView` asks every child for its size, so every body runs up front. A lazy stack asks only for rows near the viewport and uses estimates for the rest, so content size and the scroll indicator adjust as real rows are measured. That is why indicators can jump in long lazy lists with varied row heights.

`ForEach` compares the old and new ID lists to decide which rows were inserted, removed, or moved, and keys each row's state by ID. If IDs are positions (array offsets), deleting the first element shifts every ID: every row now inherits its neighbour's state, and the removal animates at the end of the list. If IDs are regenerated (`UUID()` created in `body` or in a computed property), every update looks like "remove all, insert all". If IDs collide, behavior is undefined and SwiftUI logs a warning.

Rows that scroll away may keep their state or have it released, depending on the container and platform. Don't depend on either: anything durable belongs in the model.

#### Worked example

```text
10,000 messages, about 15 visible at once.

ScrollView + VStack:      10,000 row bodies and layouts before the first frame.
ScrollView + LazyVStack:  roughly the visible rows plus a margin, then more as the user scrolls.

Deleting the first of three rows with @State "expanded" flags:
  id: \.offset            → IDs 0,1,2 become 0,1: row "B" inherits row "A"'s expanded flag
  id: \.id (stable)       → row "A" is removed; "B" and "C" keep their own flags
```

#### Swift example — A chat log with stable identity and scroll control

```swift
import SwiftUI

enum Week48 {
    struct Message: Identifiable, Hashable {
        let id: UUID            // assigned once when the message is created, never in body
        var text: String
    }

    struct ChatLog: View {
        let messages: [Message]
        @State private var scrolledID: Message.ID?   // the message currently at the scroll position

        var body: some View {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(messages) { message in       // identity = message.id, stable and unique
                        MessageRow(message: message)
                    }
                }
                .scrollTargetLayout()                    // rows are the targets scrollPosition refers to
            }
            .scrollPosition(id: $scrolledID, anchor: .bottom)
            .onAppear { scrolledID = messages.last?.id } // start at the newest message
            .onChange(of: messages.last?.id) { _, newest in
                withAnimation { scrolledID = newest }    // follow new messages
            }
        }
    }

    struct MessageRow: View {
        let message: Message
        @State private var isExpanded = false           // keyed by message.id, not by position

        var body: some View {
            Text(message.text)
                .lineLimit(isExpanded ? nil : 2)
                .onTapGesture { isExpanded.toggle() }
        }
    }
}
```

##### Walk through the program

Each `Message` gets its ID when it is created, so the ID travels with the message through insertions and deletions. `ForEach(messages)` uses it, so each `MessageRow`'s `isExpanded` stays with its message. `scrollTargetLayout()` makes the rows targets, and `scrollPosition(id:anchor:)` both reports which message is at the bottom and scrolls to a message when the binding is set. Setting it in `onAppear` starts at the newest message, and `onChange` follows new arrivals.

#### Pitfall — Positions as identities

```swift
extension Week48 {
    struct ShiftingList: View {
        @State private var names = ["A", "B", "C"]

        var body: some View {
            List {
                // Avoid: offsets are positions. Deleting "A" gives "B" the ID that "A" had,
                // so per-row state and animations attach to the wrong rows.
                ForEach(Array(names.enumerated()), id: \.offset) { _, name in
                    Text(name)
                }
                .onDelete { names.remove(atOffsets: $0) }
            }
        }
    }
}
```

`id: \.self` has the same problem when values change (an edited name is a new identity) or repeat (duplicates collide).

#### Program structure

Give model types a stored, stable `id`, created with the data rather than in views. Use lazy containers for long or unbounded content, `List` when you want platform list behavior (selection, swipe actions, separators), and eager stacks for short, fixed content. Keep per-row durable state in the model.

#### Verify it

- Add `let _ = Self._printChanges()` to the row and scroll: only rows near the viewport should print.
- Delete, insert, and move rows while some are expanded; state must follow its row.
- Watch the console for duplicate-ID warnings.

#### Check your understanding

1. With `id: \.offset`, what happens to row state and animation when the first element is deleted?
2. Why does the scroll indicator of a long `LazyVStack` sometimes jump?
3. When would you choose `List` over `ScrollView` + `LazyVStack`?

#### Common misunderstandings

- "Lazy means rows are recycled." Lazy stacks create on demand; reuse is a `List` implementation detail.
- "`id: \.self` is always fine." Not for values that change or repeat.
- "Wrapping the list in `.id(refreshToken)` refreshes it." It destroys and rebuilds every row and resets the scroll position.

#### Discussion question

Why must `ForEach` identities be both stable and unique, and what does each requirement protect?

#### Summary

Lazy containers create rows on demand and estimate the rest; they don't promise reuse or destruction. `ForEach` keys row state, animation, and scroll position by ID, so IDs must be stable and unique and come from the data. Scroll position is controlled by identity through `scrollTargetLayout` and `scrollPosition(id:)`.

#### Sources

- [Apple: LazyVStack](https://developer.apple.com/documentation/swiftui/lazyvstack): On-demand creation.
- [Apple: ForEach](https://developer.apple.com/documentation/swiftui/foreach): Identified data.
- [Apple: scrollPosition(id:anchor:)](https://developer.apple.com/documentation/swiftui/view/scrollposition%28id:anchor:%29): Scroll position by identity.
- [Apple: Demystify SwiftUI performance (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10160/): Identity and laziness in lists.

<a id="week-49"></a>
### Week 49 — Environment, size classes, and Dynamic Type

**You will be able to:**
- Explain how environment values flow down the tree and how reading one creates a dependency.
- Define custom environment values with `@Entry`.
- Adapt layouts to size classes and Dynamic Type, and test them.

#### Why this topic matters

The environment is SwiftUI's implicit parameter system: color scheme, locale, size class, Dynamic Type size, and your own values reach every view without being passed by hand. Adaptive UI depends on reading the right ones, and on understanding that they describe the *window*, not the device.

#### Key definitions

##### Environment value

A value in `EnvironmentValues`, written by a modifier for its subtree and read with `@Environment(\.key)`. Reading a key creates a dependency on that key only.

##### `@Entry`

A macro that declares a custom environment value with a default: `extension EnvironmentValues { @Entry var accent: Color = .blue }`.

##### Size class

`horizontalSizeClass` and `verticalSizeClass` are `.compact` or `.regular`, a coarse description of the space available to the window or scene on iPhone, iPad, and visionOS. They change when the window changes.

##### Dynamic Type size

The user's text size, from `.xSmall` to `.xxxLarge` plus five accessibility sizes; `isAccessibilitySize` is true for those five. `@ScaledMetric` scales your own numbers along with it.

#### How the idea works

Environment values are inherited down the tree: a modifier such as `.environment(\.cardStyle, .compact)` or `.font(.caption)` sets a value for everything below it, overriding what came from above. A view that reads a key depends on it like it depends on state (Week 44): when the value changes for that subtree, readers update, and views that didn't read it don't. Observable models placed with `.environment(model)` follow the same propagation, with property-level dependencies (Week 43).

Size classes describe the window. On iPhone in portrait, width is compact and height regular; in landscape, most iPhones are compact in both, and the largest models are regular width. On iPad, a full-screen app is regular in both, but Slide Over, narrow Split View, and small Stage Manager windows are compact width, so an iPad layout must handle compact too. On the Mac, design for the window's actual width instead.

Dynamic Type affects text automatically when you use text styles (`.body`, `.headline`). Your own spacing and icon sizes stay fixed unless you scale them with `@ScaledMetric`, and at accessibility sizes horizontal layouts often need to become vertical (Week 46).

#### Worked example

```text
Horizontal size class:
  iPhone portrait                            compact
  iPhone landscape (most models)             compact      (largest models: regular)
  iPad full screen                           regular
  iPad Split View, narrow side / Slide Over  compact
  iPad Split View, half and half             depends on the iPad model and orientation

A layout keyed to "is this an iPad?" is wrong in Slide Over; a layout keyed to the
horizontal size class is right in all of these.
```

#### Swift example — Custom environment, size classes, and scaled metrics

```swift
import SwiftUI

extension EnvironmentValues {
    // A custom environment value with a default, readable anywhere below where it is set.
    // (Extensions must be declared at file scope.)
    @Entry var cardStyle: Week49.CardStyle = .standard
}

enum Week49 {
    enum CardStyle: Sendable { case standard, compact }

    struct LessonCard: View {
        let title: String
        @Environment(\.cardStyle) private var style                 // dependency on this key only
        @ScaledMetric(relativeTo: .body) private var iconSize = 24.0 // grows with Dynamic Type

        var body: some View {
            HStack(spacing: style == .compact ? 6 : 12) {
                Image(systemName: "book.closed")
                    .resizable().scaledToFit()
                    .frame(width: iconSize, height: iconSize)
                Text(title).font(style == .compact ? .subheadline : .body)
            }
        }
    }

    struct LessonGrid: View {
        let titles: [String]
        @Environment(\.horizontalSizeClass) private var sizeClass   // describes the window, not the device

        var body: some View {
            let columns = Array(repeating: GridItem(.flexible()), count: sizeClass == .regular ? 3 : 1)
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(titles, id: \.self) { LessonCard(title: $0) }
                }
                .padding()
            }
            // Everything below gets the compact style in narrow windows.
            .environment(\.cardStyle, sizeClass == .regular ? .standard : .compact)
        }
    }
}
```

##### Walk through the program

`@Entry` declares `cardStyle` with a default, so any view can read it even if no ancestor sets it. `LessonCard` reads only `cardStyle` and scales its icon with `@ScaledMetric`, so the icon keeps its proportion to the text at every Dynamic Type size. `LessonGrid` reads the horizontal size class, chooses one or three columns, and sets `cardStyle` for everything below it. When the user moves the app into Slide Over, the size class changes, the grid's body runs, the environment value for the subtree changes, and only the views that read it update.

#### Pitfall — Adapting to the device instead of the window

```swift
#if os(iOS)
import UIKit

extension Week49 {
    struct DeviceBasedGrid: View {
        var body: some View {
            // Avoid: an iPad in Slide Over or a narrow Stage Manager window is still an iPad,
            // but it has a compact width. Three columns won't fit.
            let columns = UIDevice.current.userInterfaceIdiom == .pad ? 3 : 1
            Text("\(columns) columns")
        }
    }
}
#endif
```

#### Program structure

Read environment values in the smallest views that need them. Define app-wide styling and configuration as `@Entry` values set near the root, and override them for subtrees. Key layouts to size classes, measured widths, or Dynamic Type, never to device type. Keep spacing and icon sizes in `@ScaledMetric` or derive them from text styles.

#### Verify it

- Preview with `.environment(\.horizontalSizeClass, .compact)` and `.dynamicTypeSize(.accessibility3)`.
- On iPad, test Split View, Slide Over, and Stage Manager window sizes.
- Run with the largest accessibility text size and check that nothing truncates or overlaps.

#### Check your understanding

1. What are the horizontal and vertical size classes of a typical iPhone in landscape, and of an iPad app in Slide Over?
2. Why does changing `dynamicTypeSize` not invalidate a sibling view that never read it?
3. What does `@ScaledMetric` give you that a fixed constant doesn't?

#### Common misunderstandings

- "Size class means device type." It describes the window and changes with it.
- "Text styles are enough for accessibility." Fixed spacing, icons, and horizontal layouts still need to adapt.
- "Environment values are global." They are inherited per subtree and can be overridden anywhere.

#### Discussion question

Why are size classes defined for the window rather than the device, and what follows for testing an iPad app?

#### Summary

The environment carries values down the tree, set by modifiers for subtrees and read with `@Environment`, creating per-key dependencies. `@Entry` declares custom values. Size classes describe the window and change with multitasking; Dynamic Type changes text, and `@ScaledMetric` and adaptive layouts carry it to the rest of the design.

#### Sources

- [Apple: EnvironmentValues](https://developer.apple.com/documentation/swiftui/environmentvalues): Built-in values and `@Entry`.
- [Apple: horizontalSizeClass](https://developer.apple.com/documentation/swiftui/environmentvalues/horizontalsizeclass): Size classes in SwiftUI.
- [Apple: ScaledMetric](https://developer.apple.com/documentation/swiftui/scaledmetric): Scaling values with Dynamic Type.
- [Apple Human Interface Guidelines: Layout](https://developer.apple.com/design/human-interface-guidelines/layout): Size classes on each device.

<a id="week-50"></a>
### Week 50 — Async work in views: task, cancellation, and isolation

**You will be able to:**
- Tie asynchronous work to a view's lifetime with `.task` and `.task(id:)`.
- Explain where code inside a view's task runs and when it is cancelled.
- Debounce input, avoid stale results, and move CPU-heavy work off the main actor.

#### Why this topic matters

Views start network requests, decode images, and react to input as it is typed. If that work isn't owned by the view, it outlives it: results arrive for screens that are gone, older responses overwrite newer ones, and the main thread stalls on work that should run elsewhere. Week 13's structured concurrency applies directly; `.task` is how a view owns a task.

#### Key definitions

##### `.task`

Starts an async closure when the view appears and cancels it when the view disappears. The closure inherits the view's isolation, which is the main actor.

##### `.task(id:)`

Like `.task`, and additionally cancels and restarts the closure whenever the `id` value changes.

##### Stale result

A result that arrives after the request that produced it has been superseded, for example a search for "sw" finishing after the search for "swift".

##### `@concurrent`

A Swift 6.2 attribute that makes a `nonisolated async` function run on the concurrent executor rather than on the caller's actor.

#### How the idea works

`View` is main-actor isolated, so a `.task` closure starts on the main actor. Each `await` suspends it and frees the main actor for other work; the code after the `await` resumes on the main actor, so writing to `@State` there is safe. Network calls suspend without blocking. CPU-heavy synchronous work, such as parsing or image decoding, does block if it runs in the closure, so it belongs in a function that runs elsewhere, such as an `@concurrent` function or a separate actor.

Cancellation is cooperative (Week 13). When the view disappears or the `id` changes, SwiftUI cancels the task; `Task.sleep` throws `CancellationError` and `URLSession` throws `URLError(.cancelled)`, but your own loops must check. A cancelled task can still reach the line that writes its result if the API it awaited ignored cancellation, so check before writing.

`onAppear { Task { ... } }` creates an unstructured task that SwiftUI doesn't own: it isn't cancelled on disappear, and every reappearance starts another.

#### Worked example

```text
Search with .task(id: query) and a 300 ms debounce sleep. The user types "s", "sw", "swi" 100 ms apart.

t=0    query "s"   → task 1 starts, sleeps
t=100  query "sw"  → task 1 cancelled during sleep (throws), task 2 starts, sleeps
t=200  query "swi" → task 2 cancelled, task 3 starts, sleeps
t=500  task 3 wakes, sends one request for "swi", writes results if not cancelled

One request instead of three, and no older response can overwrite a newer one.
```

#### Swift example — Debounced search and off-main work

```swift
import SwiftUI

enum Week50 {
    struct SearchScreen: View {
        let search: @Sendable (String) async throws -> [String]   // injected: real or test double
        @State private var query = ""
        @State private var results: [String] = []

        var body: some View {
            List(results, id: \.self) { Text($0) }
                .searchable(text: $query)
                .task(id: query) {                                // restarted on every change of query
                    guard !query.isEmpty else { results = []; return }
                    do {
                        try await Task.sleep(for: .milliseconds(300)) // debounce: cancelled if query changes
                        let found = try await search(query)          // suspends; the main actor stays free
                        try Task.checkCancellation()                 // search may have ignored cancellation
                        results = found                              // back on the main actor
                    } catch is CancellationError {
                        // superseded by a newer query: leave the results alone
                    } catch {
                        results = []
                    }
                }
        }
    }

    struct WordCount: View {
        let text: String
        @State private var count: Int?

        var body: some View {
            Text(count.map { "\($0) words" } ?? "Counting…")
                .task(id: text) {
                    count = await Self.countWords(in: text)   // the heavy part runs off the main actor
                }
        }

        // `@concurrent` runs this on the concurrent executor, not the caller's main actor.
        @concurrent
        nonisolated static func countWords(in text: String) async -> Int {
            text.split(whereSeparator: \.isWhitespace).count
        }
    }
}
```

##### Walk through the program

`SearchScreen` keys its task to `query`, so each keystroke cancels the previous task, usually while it is still sleeping. Only a query that stays unchanged for 300 ms sends a request. After the request returns, the task checks cancellation before writing, so a slow response for an old query can never replace newer results. The search function is injected, which makes the screen testable with a fake. `WordCount` keeps the main actor free by calling an `@concurrent` function; the `String` it passes and the `Int` it gets back are `Sendable`.

#### Pitfall — Unowned tasks from onAppear

```swift
extension Week50 {
    struct LeakyLoader: View {
        @State private var items: [String] = []

        var body: some View {
            List(items, id: \.self) { Text($0) }
                .onAppear {
                    // Avoid: nobody owns this task. It keeps running after the view disappears,
                    // and each reappearance starts another one, racing to write `items`.
                    Task { items = await Self.load() }
                }
        }

        static func load() async -> [String] { [] }
    }
}
```

#### Program structure

Let views own only work whose lifetime matches the view: loading what the screen shows, reacting to input. Work that must finish regardless, such as saving, belongs to a model or service that owns its own tasks. Inject async dependencies so tests can control timing (Week 13). Keep CPU-heavy work in `@concurrent` functions or actors, and pass only `Sendable` values across.

#### Verify it

- Type quickly with a fake search that records calls: there should be one call per pause.
- Make the fake return in reverse order of requests and check that the newest results win.
- Navigate away during loading and confirm, with a breakpoint or log, that the task is cancelled.
- Use the Time Profiler to confirm heavy work no longer runs on the main thread.

#### Check your understanding

1. Trace the worked example: how many requests are sent, and which tasks were cancelled where?
2. On which executor does the code after `await search(query)` run, and why can it write `@State` directly?
3. Why check for cancellation after `search` returns, even though the task is cancelled when `query` changes?

#### Common misunderstandings

- "`async` means background." Code in a view's task runs on the main actor; only awaited work may run elsewhere.
- "Cancellation stops the request." It requests a stop; APIs that observe it throw, others finish.
- "`onAppear` + `Task {}` is the same as `.task`." Only `.task` is cancelled with the view.

#### Discussion question

Who owns asynchronous work started by a view, and what should end it? Give one kind of work that should *not* be owned by the view.

#### Summary

`.task` gives a view structured ownership of async work: started on appear, cancelled on disappear, restarted by `.task(id:)`. Its code runs on the main actor between suspensions, so heavy work goes to `@concurrent` functions or actors. Debounce with a cancellable sleep, and check cancellation before writing results so stale responses cannot win.

#### Sources

- [Apple: task(id:)](https://developer.apple.com/documentation/swiftui/view/task%28id:name:priority:file:line:_:%29): Lifetime and restart rules.
- [SE-0461: Async function isolation and @concurrent](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0461-async-function-isolation.md): Where nonisolated async functions run.
- [Apple: Discover concurrency in SwiftUI (WWDC21)](https://developer.apple.com/videos/play/wwdc2021/10019/): Tasks tied to views.

<a id="week-51"></a>
### Week 51 — Image loading, decoding, and memory

**You will be able to:**
- Compute the memory a decoded image needs and explain why it differs from the file size.
- Downsample images to their displayed pixel size off the main thread.
- Explain what `AsyncImage` does and doesn't do, and design a loading pipeline for lists.

#### Why this topic matters

Images are the largest objects most apps hold. A 2 MB photo on disk becomes nearly 50 MB once decoded, and decoding on the main thread at first display causes scrolling hitches. Getting images right is mostly arithmetic and choosing where decoding happens.

#### Key definitions

##### Encoded and decoded image

The file (JPEG, HEIC, PNG) is compressed. Drawing needs a decoded bitmap: width × height pixels, typically 4 bytes each (RGBA, 8 bits per channel), regardless of the file's size.

##### Downsampling

Decoding directly to a smaller pixel size. ImageIO's thumbnail API reads the file and produces a bitmap at the requested maximum dimension without first decoding the full image.

##### Display scale

Pixels per point (`displayScale`: 2 or 3 on most iPhones). A 100 pt square needs 300 × 300 pixels at 3×.

##### `AsyncImage`

A SwiftUI view that loads an image from a URL with `URLSession` and shows phases (empty, success, failure). Responses can be stored in the URL cache, but it doesn't downsample and doesn't keep decoded images in memory between views.

#### How the idea works

Memory follows pixels, not bytes on disk. Creating `UIImage(data:)` is cheap because decoding is deferred, but the first time it is drawn, the decode happens, usually on the main thread during a frame, at full size. A full-size photo in a thumbnail wastes memory and time.

The fix has three parts. Decide the pixel size from the layout: displayed points × display scale. Decode at that size, off the main thread, with `CGImageSourceCreateThumbnailAtIndex` and `kCGImageSourceThumbnailMaxPixelSize`, asking for an immediate decode (`kCGImageSourceShouldCacheImmediately`) so drawing doesn't decode again. Cache decoded results by URL and pixel size in memory (`NSCache` evicts under pressure), and let the URL cache keep the encoded bytes on disk.

In lists, tie each load to the row with `.task(id:)` (Week 50), so loads for rows that scroll away are cancelled, and show a placeholder of the final size so layout doesn't jump.

#### Worked example

```text
A 4032 × 3024 photo (about 3 MB as HEIC) shown as a 120 pt square thumbnail on a 3× display.

Full decode:   4032 × 3024 × 4 bytes = 48,771,072 bytes ≈ 46.5 MiB
Needed pixels: 120 pt × 3 = 360 px on the longest side → 360 × 270
Downsampled:   360 × 270 × 4 bytes   =    388,800 bytes ≈ 0.37 MiB

About 125 times less memory, and the decode runs once, off the main thread.
A grid of 30 thumbnails: about 1.4 GB decoded at full size versus about 11 MB downsampled.
```

#### Swift example — A downsampling thumbnail view

```swift
import ImageIO
import SwiftUI

enum Week51 {
    enum Downsampler {
        /// Decodes `data` so that its longest side is at most `maxPixelSize`, applying EXIF orientation.
        static func image(from data: Data, maxPixelSize: Int) -> CGImage? {
            // Don't decode the full image when creating the source.
            let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
            guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,   // ignore small embedded thumbnails
                kCGImageSourceCreateThumbnailWithTransform: true,     // rotate according to EXIF orientation
                kCGImageSourceShouldCacheImmediately: true,           // decode now, on this (background) thread
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,    // the longest side, in pixels
            ] as [CFString: Any] as CFDictionary
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        }
    }

    struct Thumbnail: View {
        let url: URL
        let side: CGFloat                                  // displayed size in points
        @Environment(\.displayScale) private var scale     // pixels per point on this display
        @State private var image: CGImage?

        var body: some View {
            ZStack {
                Color.secondary.opacity(0.15)                  // placeholder with the final size: no layout jump
                if let image {
                    Image(decorative: image, scale: scale)     // scale makes 360 px draw as 120 pt
                        .resizable()
                        .scaledToFill()
                }
            }
            .frame(width: side, height: side)
            .clipped()
            .task(id: url) {                                   // cancelled if the row scrolls away
                image = await Self.load(url, maxPixelSize: Int((side * scale).rounded(.up)))
            }
        }

        /// Downloads and decodes off the main actor; only the small, decoded result comes back.
        @concurrent
        nonisolated static func load(_ url: URL, maxPixelSize: Int) async -> CGImage? {
            guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
            try? Task.checkCancellation()
            return Downsampler.image(from: data, maxPixelSize: maxPixelSize)
        }
    }
}
```

##### Walk through the program

`Thumbnail` computes the pixel size from its point size and the display scale, so the same view loads 240 px images on 2× displays and 360 px images on 3×. The load runs in an `@concurrent` function: the download suspends, the decode runs on a background thread, and only the small `CGImage` returns to the main actor. `Image(decorative:scale:)` tells SwiftUI the image's scale, so 360 pixels draw as 120 points. The placeholder has the final frame, so rows don't change height when images arrive. A production version adds an in-memory cache keyed by URL and pixel size, so scrolling back doesn't decode again.

#### Pitfall — Full-size images in small frames

```swift
#if os(iOS)
import UIKit

extension Week51 {
    struct HeavyThumbnail: View {
        let data: Data

        var body: some View {
            // Avoid: decodes the full photo (tens of megabytes) on the main thread at first draw,
            // and does it again for every row that shows the same photo.
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill().frame(width: 60, height: 60).clipped()
            }
        }
    }
}
#endif
```

`AsyncImage` has the same cost for large remote images; it suits small images whose server already sizes them correctly.

#### Program structure

Put image loading in a small service: fetch bytes (URL cache), decode at a requested pixel size (ImageIO), cache decoded images (`NSCache`), and expose an `async` API. Views request the size they display and tie requests to their lifetime with `.task(id:)`. Ask servers for appropriately sized images when you control them.

#### Verify it

- Use Xcode's memory report and the Allocations instrument while scrolling an image grid; compare before and after downsampling.
- Use the Hitches instrument or Time Profiler to confirm no image decoding runs on the main thread.
- Test with large originals and with slow networks (Network Link Conditioner).

#### Check your understanding

1. How much memory does a 3000 × 2000 photo need fully decoded, and how much when shown at 100 × 100 pt on a 2× display?
2. Why should decoding happen before the image reaches the main actor, and what does `kCGImageSourceShouldCacheImmediately` change?
3. What does `AsyncImage` cache, and what doesn't it cache?

#### Common misunderstandings

- "A 2 MB JPEG costs 2 MB." Decoded, it costs width × height × 4 bytes.
- "`.resizable().frame(...)` makes the image smaller in memory." It only scales the drawing.
- "`AsyncImage` is an image cache." It relies on the URL cache for bytes; it doesn't keep decoded images.

#### Discussion question

Where should a decoded-image cache live, what should its key contain, and what should happen to it under memory pressure?

#### Summary

Decoded images cost width × height × 4 bytes. Decode at the displayed pixel size with ImageIO, off the main thread, and cache decoded results by URL and size. Tie loads to rows with `.task(id:)`, keep placeholders the final size, and treat `AsyncImage` as a convenience for small, server-sized images.

#### Sources

- [Apple: CGImageSourceCreateThumbnailAtIndex](https://developer.apple.com/documentation/imageio/cgimagesourcecreatethumbnailatindex%28_:_:_:%29): Downsampling with ImageIO.
- [Apple: Image and graphics best practices (WWDC18)](https://developer.apple.com/videos/play/wwdc2018/219/): Decoded image memory and downsampling.
- [Apple: AsyncImage](https://developer.apple.com/documentation/swiftui/asyncimage): Phases and limitations.

<a id="week-52"></a>
### Week 52 — Video with AVKit: players, lifetimes, and observation

**You will be able to:**
- Decide who owns an `AVPlayer` and its observers, and when each is released.
- Distinguish `status` from `timeControlStatus`, and observe them safely.
- Play video in SwiftUI with `VideoPlayer`, and avoid per-row players in feeds.

#### Why this topic matters

Video combines everything before it: a long-lived reference type, asynchronous loading, observers that must be removed, and hardware decoders that are a limited resource. Creating a player in `body` or forgetting an observer token leaks memory, keeps audio playing after a screen closes, or exhausts decoders in a scrolling feed.

#### Key definitions

##### `AVPlayer`, `AVPlayerItem`, `AVAsset`

The player controls playback of one current item; the item holds the timing and presentation state for one asset; the asset describes the media. Items load asynchronously.

##### `status`

Whether an item (or player) can play: `.unknown`, `.readyToPlay`, or `.failed`. It is about loading, not about playing.

##### `timeControlStatus`

What the player is doing now: `.paused`, `.waitingToPlayAtSpecifiedRate` (for example buffering), or `.playing`.

##### Periodic time observer

A closure the player calls at an interval while time advances, registered with `addPeriodicTimeObserver`; it returns a token that must be passed to `removeTimeObserver`.

##### `VideoPlayer`

The AVKit SwiftUI view that shows a player's video with system playback controls.

#### How the idea works

A player is a state machine with a lifetime longer than any body evaluation, so it lives in a model or in `@State`, never in a computed property or `body`. Loading is asynchronous: replacing the current item starts loading, and `status` moves from `.unknown` to `.readyToPlay` or `.failed`. Calling `play()` sets the rate; `timeControlStatus` then reports whether the player is actually playing or waiting for data. Both properties are KVO-observable; the observation object returned by `observe(_:options:changeHandler:)` stops observing when it is released, and its handler can run on any thread, so it hops to the main actor before touching UI state. A periodic time observer's token must be removed before the player goes away.

Each playing item holds decoding resources, so feeds share one player (or a small pool) and attach it to the visible cell instead of creating a player per row. On iOS, the audio session category decides whether audio mixes with other apps and continues in the background.

#### Worked example

```text
Load and play a remote video:

replaceCurrentItem(with: item)   item.status .unknown          timeControlStatus .paused
item finishes loading            item.status .readyToPlay
play()                                                         .waitingToPlayAtSpecifiedRate (buffering)
enough data buffered                                           .playing
network stalls                                                 .waitingToPlayAtSpecifiedRate
item reaches its end             .AVPlayerItemDidPlayToEndTime notification; rate drops to 0

Screen closes: pause, remove the periodic observer token, release the KVO observation,
release the player. Skipping the first step keeps audio playing; skipping the second leaks.
```

#### Swift example — A playback model that owns its observers

```swift
import AVKit
import SwiftUI

enum Week52 {
    @MainActor
    @Observable
    final class Playback {
        let player = AVPlayer()                 // one player for the screen's lifetime
        private(set) var isReady = false
        private(set) var isPlaying = false
        private(set) var seconds = 0.0

        @ObservationIgnored private var statusObservation: NSKeyValueObservation?
        @ObservationIgnored private var playingObservation: NSKeyValueObservation?
        @ObservationIgnored private var timeToken: Any?

        func load(_ url: URL) {
            let item = AVPlayerItem(url: url)
            // KVO handlers can run on any thread: read the value there, then hop to the main actor.
            statusObservation = item.observe(\.status, options: [.initial, .new]) { [weak self] item, _ in
                let ready = item.status == .readyToPlay
                Task { @MainActor in self?.isReady = ready }
            }
            playingObservation = player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
                let playing = player.timeControlStatus == .playing
                Task { @MainActor in self?.isPlaying = playing }
            }
            player.replaceCurrentItem(with: item)
            // Delivered on the main queue, so the closure may assume main-actor isolation.
            timeToken = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] time in
                MainActor.assumeIsolated { self?.seconds = time.seconds }
            }
        }

        func stop() {
            player.pause()
            if let timeToken { player.removeTimeObserver(timeToken) }   // the token must be removed
            timeToken = nil
            statusObservation = nil                                      // releasing ends KVO observation
            playingObservation = nil
            player.replaceCurrentItem(with: nil)                         // frees the item's decoding resources
        }
    }

    struct PlayerScreen: View {
        let url: URL
        @State private var playback = Playback()     // the screen owns the model, the model owns the player

        var body: some View {
            VStack {
                VideoPlayer(player: playback.player)
                    .aspectRatio(16 / 9, contentMode: .fit)
                Text(playback.isReady ? "\(Int(playback.seconds)) s" : "Loading…")
                    .monospacedDigit()
            }
            .task(id: url) { playback.load(url) }
            .onDisappear { playback.stop() }
        }
    }
}
```

##### Walk through the program

`PlayerScreen` owns one `Playback` for its identity, and `Playback` owns the player and every observer, so their lifetimes match the screen's. `load` creates the item, observes its `status` and the player's `timeControlStatus` with KVO, copying the value before hopping to the main actor, and registers a periodic observer on the main queue, which is why `MainActor.assumeIsolated` is valid there. `stop` reverses everything in order: pause, remove the time observer with its token, release the KVO observations, and drop the item. `VideoPlayer` displays the same player instance on every body evaluation.

#### Pitfall — A player created in body

```swift
extension Week52 {
    struct LeakyPlayer: View {
        let url: URL

        var body: some View {
            // Avoid: every body evaluation creates a new player and a new item, restarting loading
            // and leaving earlier players to be released at unpredictable times.
            VideoPlayer(player: AVPlayer(url: url))
        }
    }
}
```

#### Program structure

Put playback in a main-actor model that owns the player, item, and observers, with explicit `load` and `stop`. Views read published state (`isReady`, `isPlaying`, `seconds`) and call intents. In feeds, keep one shared player or a small pool and hand it to the visible cell. Configure the audio session once, at the app level, on iOS.

#### Verify it

- Close the screen during playback: audio must stop and the memory graph must show no surviving `AVPlayer`.
- Simulate slow networks and confirm the UI distinguishes loading, buffering, and playing.
- In a feed, scroll quickly and watch memory and the number of `AVPlayer` instances.

#### Check your understanding

1. Why must a periodic time observer be removed, and which object should own its token?
2. What is the difference between `status` and `timeControlStatus`, and which one tells you that the user sees moving video?
3. Why should a scrolling feed not create one player per row?

#### Common misunderstandings

- "`readyToPlay` means it's playing." It means it can play.
- "Releasing the view releases the player." Only if nothing else holds it; observers and tasks can keep it alive.
- "KVO handlers run on the main thread." They run where the change happened.

#### Discussion question

Map the lifetimes of the view, the model, the player, the item, and each observer. Which one ends first when the user closes the screen, and what must happen at that moment?

#### Summary

A player is a long-lived reference type: own it in a model held by `@State`, never create it in `body`. Observe `status` for loading and `timeControlStatus` for playing, hop to the main actor from KVO handlers, and remove periodic observers by token. Share players in feeds, and stop and release everything when the screen closes.

#### Sources

- [Apple: AVPlayer](https://developer.apple.com/documentation/avfoundation/avplayer): Playback, status, and time observation.
- [Apple: VideoPlayer](https://developer.apple.com/documentation/avkit/videoplayer): The SwiftUI view.
- [Apple: Observing the playback state](https://developer.apple.com/documentation/avfoundation/observing-playback-state-in-swiftui): Status, time control, and SwiftUI.

<a id="week-53"></a>
### Week 53 — Animation, transactions, and transitions

**You will be able to:**
- Explain what happens between the start and end of a SwiftUI animation, and how often `body` runs.
- Make a custom shape animatable.
- Predict whether a change interpolates or transitions, and control animation per change with transactions.

#### Why this topic matters

SwiftUI animations are declarative: you describe the end state and SwiftUI interpolates. That only works if the same view exists before and after (identity again), and if the values being animated can be interpolated. Knowing the mechanism explains why some changes animate smoothly, some cross-fade, and some jump.

#### Key definitions

##### Transaction

The context of a state change, including the animation to use. `withAnimation` sets it for the changes in its closure; `.animation(_:value:)` sets it for a subtree when a value changes; `.transaction` modifies or disables it.

##### Interpolation

Animating a property of a view that exists before and after the change, from its old rendered value to its new one.

##### Transition

What happens when a view is inserted or removed (a new or ended identity): fade, slide, scale, or a custom transition.

##### `Animatable`

A protocol whose `animatableData` SwiftUI interpolates. Shapes and many modifiers conform; your own shapes conform by exposing the values to interpolate.

#### How the idea works

When state changes inside an animated transaction, SwiftUI runs the affected bodies once, with the final values. It then compares the old and new render values of views that kept their identity. For animatable properties (frames, offsets, opacity, colors, `animatableData`), it creates animations that interpolate from the old value to the new one over the animation's timing curve, updating render values on every frame without running `body` again. Your custom shape's `path(in:)` is called on every frame with intermediate `animatableData`.

Views whose identity is new are inserted with their transition, and views whose identity ended are removed with theirs, staying on screen until the removal transition finishes. So the same visual change can interpolate (one identity whose position changes) or cross-fade (an `if` that swaps two identities, Weeks 41 and 46).

Transactions flow down the tree. `.animation(.snappy, value: x)` animates changes in its subtree caused by changes to `x`. `withAnimation` animates everything its state changes affect. `.transaction { $0.animation = nil }` removes animation for a subtree. Since Swift 5.9, `PhaseAnimator` and `KeyframeAnimator` describe multi-step animations as data.

#### Worked example

```text
withAnimation(.easeInOut(duration: 1)) { progress = 1 } with progress going from 0 to 1, on a 120 Hz display:

body runs:        1 time, producing ProgressArc(progress: 1)
path(in:) runs:   about 120 times, with animatableData 0.0, 0.01, …, 1.0 along the curve
Interruption:     a new change mid-flight starts from the current presentation value
                  (springs blend velocity), not from the old target.

if done { Label("Done") } flipping to true inside the same transaction:
the label is inserted with its transition (for example .scale.combined(with: .opacity)).
```

#### Swift example — An animatable shape and a transition

```swift
import SwiftUI

enum Week53 {
    /// A ring that draws `progress` of a full circle. Animatable through `animatableData`.
    struct ProgressArc: Shape {
        var progress: Double

        // SwiftUI interpolates this value and calls path(in:) on every frame with it.
        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                        radius: min(rect.width, rect.height) / 2,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(-90 + 360 * progress),
                        clockwise: false)
            return path
        }
    }

    struct LessonProgress: View {
        @State private var done = false

        var body: some View {
            VStack(spacing: 16) {
                ProgressArc(progress: done ? 1 : 0)            // same identity: interpolates
                    .stroke(.tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 80, height: 80)

                if done {                                       // new identity: transitions in and out
                    Label("Studied", systemImage: "checkmark.seal.fill")
                        .transition(.scale.combined(with: .opacity))
                }

                Button(done ? "Undo" : "Mark as Studied") {
                    withAnimation(.snappy) { done.toggle() }   // one transaction for both changes
                }

                Text(done ? "Great work" : "Not yet")
                    .transaction { $0.animation = nil }        // this text changes instantly
            }
        }
    }
}
```

##### Walk through the program

`ProgressArc` exposes `progress` as `animatableData`, so when `done` flips inside `withAnimation`, SwiftUI runs `body` once and then calls `path(in:)` on every frame with intermediate values, drawing the ring from 0 to a full circle. The label lives inside an `if`, so it is inserted with a scale-and-fade transition, and removed with the reverse when `done` flips back. The status text removes the animation from its transaction, so its content changes immediately while everything else animates.

#### Pitfall — Animating by changing identity

```swift
extension Week53 {
    struct JumpingBadge: View {
        @State private var count = 0

        var body: some View {
            // Avoid (unless a cross-fade is what you want): a new id is a new view, so this
            // transitions between two texts instead of animating one, and resets any state inside.
            Text("\(count)")
                .id(count)
                .onTapGesture { withAnimation { count += 1 } }

            // Prefer: keep one identity and let SwiftUI animate the content change.
            Text("\(count)")
                .contentTransition(.numericText(value: Double(count)))
                .onTapGesture { withAnimation { count += 1 } }
        }
    }
}
```

#### Program structure

Animate state changes at the point of intent (`withAnimation` in actions), or scope animation to a value with `.animation(_:value:)`. Avoid the deprecated, unscoped `.animation(_:)`. Keep identities stable for things that should move, and use `if` or `.id` only where a transition is the intended effect. Put geometric animation in `Shape` or `Animatable` types rather than in timers.

#### Verify it

- Count `body` and `path(in:)` calls during one animation with a debug counter.
- Use Slow Animations in the Simulator (Debug menu) to inspect transitions.
- Interrupt animations mid-flight and confirm they retarget smoothly.

#### Check your understanding

1. During one animated change of `progress`, how many times does `body` run, and how many times does `path(in:)` run?
2. Why does flipping an `if` produce a transition rather than an interpolation?
3. How do you change a value without animation while the rest of the same transaction animates?

#### Common misunderstandings

- "Animation re-runs body every frame." Body runs once; render values are interpolated.
- "Everything animates if I wrap it in `withAnimation`." Only animatable properties of views that keep identity interpolate; inserted and removed views transition.
- "`.animation(.default)` on a container is harmless." The unscoped form animates every change below it, including ones you didn't intend.

#### Discussion question

Why is identity the deciding factor between interpolation and transition, and how would you make a list reorder animate as movement rather than fades?

#### Summary

An animated transaction runs bodies once with final values; SwiftUI interpolates animatable render values per frame for views that keep identity, and applies transitions to inserted and removed identities. Expose `animatableData` for custom shapes, scope animations to values, and disable them per subtree with `.transaction`.

#### Sources

- [Apple: Animatable](https://developer.apple.com/documentation/swiftui/animatable): Interpolating custom values.
- [Apple: Transaction](https://developer.apple.com/documentation/swiftui/transaction): The context of a change.
- [Apple: Explore SwiftUI animation (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10156/): The animation model, transactions, and springs.

<a id="week-54"></a>
### Week 54 — UIKit and AppKit interop with representables

**You will be able to:**
- Describe the lifecycle of a `UIViewRepresentable` or `NSViewRepresentable`.
- Keep SwiftUI state and UIKit state in sync without feedback loops.
- Use a coordinator for delegates, and clean up in `dismantle`.

#### Why this topic matters

Every large SwiftUI app wraps something: a text view with custom behavior, a map with overlays, a camera preview. The wrapper is a boundary between a declarative system that recreates values and an imperative one that keeps objects, and most wrapper bugs come from treating one like the other.

#### Key definitions

##### Representable

A SwiftUI view that creates and updates a platform view: `UIViewRepresentable` on iOS, `NSViewRepresentable` on macOS (and `…ControllerRepresentable` for view controllers).

##### `makeUIView` / `updateUIView` / `dismantleUIView`

Create the platform view once per identity; update it whenever SwiftUI's inputs change, possibly many times; clean up when the identity ends.

##### Coordinator

An object created by `makeCoordinator()` before the view and kept for the identity's lifetime. It acts as delegate, target, or data source and carries SwiftUI bindings into callbacks.

##### `sizeThatFits(_:uiView:context:)`

An optional method that answers SwiftUI's layout proposal for the wrapped view (iOS 16 / macOS 13 and later); otherwise SwiftUI uses the view's intrinsic content size.

#### How the idea works

The representable struct is a view value like any other (Week 41): SwiftUI creates it often. The platform view and the coordinator are created once per identity and kept. `updateUIView` is called after `make` and again whenever any input changes: a property of the struct, a binding's value, or an environment value. It must therefore be idempotent and cheap, applying only what differs.

Data flows both ways. SwiftUI to UIKit happens in `update`. UIKit to SwiftUI happens in delegate callbacks on the coordinator, which write through bindings. That creates a loop: typing calls the delegate, which writes the binding, which triggers `update`, which sets the text again. Setting the same text unconditionally resets the cursor and the undo stack, so `update` compares before writing. The coordinator's stored binding must also be refreshed in `update`, because the representable may receive a different binding over time.

#### Worked example

```text
A wrapped UITextView bound to `text`. The user types "a" at the end of "Swift".

1. UITextView changes its text to "Swifta"     → delegate textViewDidChange
2. Coordinator writes binding: text = "Swifta" → SwiftUI state changes
3. SwiftUI calls updateUIView with "Swifta"
   unconditional: uiView.text = "Swifta"       → cursor jumps, undo history is lost
   guarded:       uiView.text == text, skip    → cursor stays where the user typed
```

#### Swift example — A wrapped text view with a binding

```swift
#if os(iOS)
import SwiftUI
import UIKit

enum Week54 {
    struct NotesEditor: UIViewRepresentable {
        @Binding var text: String

        func makeCoordinator() -> Coordinator {
            Coordinator(text: $text)                       // created once, before makeUIView
        }

        func makeUIView(context: Context) -> UITextView {
            let view = UITextView()                        // created once per identity
            view.font = .preferredFont(forTextStyle: .body)
            view.adjustsFontForContentSizeCategory = true  // follows Dynamic Type (Week 49)
            view.delegate = context.coordinator
            return view
        }

        func updateUIView(_ uiView: UITextView, context: Context) {
            context.coordinator.text = $text               // the representable may carry a new binding
            if uiView.text != text {                       // apply only real changes: keeps cursor and undo
                uiView.text = text
            }
        }

        static func dismantleUIView(_ uiView: UITextView, coordinator: Coordinator) {
            uiView.delegate = nil                          // end callbacks before the identity goes away
        }

        final class Coordinator: NSObject, UITextViewDelegate {
            var text: Binding<String>
            init(text: Binding<String>) { self.text = text }

            func textViewDidChange(_ textView: UITextView) {
                text.wrappedValue = textView.text          // UIKit → SwiftUI
            }
        }
    }
}
#endif
```

##### Walk through the program

`makeCoordinator` runs first and captures the binding; `makeUIView` builds and configures the text view once and makes the coordinator its delegate. Each later update refreshes the coordinator's binding and writes the text only if it differs, so the round trip from typing never resets the cursor. `dismantleUIView` detaches the delegate when the identity ends. On macOS, the same shape uses `NSViewRepresentable`, `NSTextView` (usually inside an `NSScrollView`), and `makeNSView` / `updateNSView`.

#### Pitfall — Creating or storing UIKit objects in the wrong place

```swift
#if os(iOS)
extension Week54 {
    struct ResettingLabel: UIViewRepresentable {
        let title: String
        func makeUIView(context: Context) -> UILabel { UILabel() }

        func updateUIView(_ uiView: UILabel, context: Context) {
            // Avoid: creating views or gesture recognizers here adds a new one on every update.
            // uiView.addGestureRecognizer(UITapGestureRecognizer())
            uiView.text = title          // fine: idempotent and cheap
        }
    }
}
#endif
```

Configuration that should happen once belongs in `make`; per-update work must be idempotent. State must not be stored in the representable struct itself, which is recreated constantly.

#### Program structure

Keep the representable thin: translate inputs to view properties in `update` and callbacks to bindings in the coordinator. Put platform-specific behavior in the platform view or a subclass, and app logic in models. Provide `sizeThatFits` when the wrapped view's intrinsic size doesn't answer SwiftUI's proposals well.

#### Verify it

- Type in the middle of existing text: the cursor must stay put and undo must work.
- Log calls to `make`, `update`, and `dismantle` while toggling and scrolling to see their frequency.
- Use the memory graph to check that coordinators and platform views are released when the view goes away.

#### Check your understanding

1. In what order are `makeCoordinator`, `makeUIView`, and `updateUIView` called, and which of them run more than once?
2. Why does `updateUIView` compare before setting the text?
3. Why does the coordinator's binding need refreshing in `updateUIView`?

#### Common misunderstandings

- "`updateUIView` runs when my binding changes." It runs when any input changes, often.
- "The representable struct can hold state." It is recreated constantly; state belongs to the coordinator, the platform view, or SwiftUI.
- "UIKit and SwiftUI can both own the value." One side must be the source of truth (Week 42); the other mirrors it.

#### Discussion question

Where should the boundary between SwiftUI state and UIKit state be drawn in a wrapped text editor, and which side owns the text, the selection, and the scroll position?

#### Summary

A representable makes its platform view and coordinator once per identity, updates them whenever inputs change, and dismantles them at the end. Updates must be idempotent and compare before writing, callbacks write through bindings held by the coordinator, and the coordinator's binding is refreshed on update. One side owns each value; the other mirrors it.

#### Sources

- [Apple: UIViewRepresentable](https://developer.apple.com/documentation/swiftui/uiviewrepresentable): Lifecycle methods and coordinators.
- [Apple: NSViewRepresentable](https://developer.apple.com/documentation/swiftui/nsviewrepresentable): The macOS counterpart.
- [Apple: Use SwiftUI with UIKit (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10072/): Hosting and representables in both directions.

<a id="week-55"></a>
### Week 55 — Navigation as data: stacks, paths, and destinations

**You will be able to:**
- Model a navigation stack as an array of values and change it programmatically.
- Place `navigationDestination` correctly and explain what goes wrong otherwise.
- Implement deep links, "replace the current screen", and state restoration with paths.

#### Why this topic matters

Navigation bugs, such as screens pushed twice, a Back button that skips, or a link that stops working after going back, are state bugs. Value-based navigation turns the screen stack into data you own, which makes these bugs visible and testable. This app's own Mac navigation fixes followed exactly this model.

#### Key definitions

##### `NavigationStack(path:)`

A stack whose pushed screens are a function of a bound collection of `Hashable` values: the path.

##### `navigationDestination(for:destination:)`

Declares which view to show for values of a type in the path. It must be inside the stack, outside lazy containers.

##### Value-based link

`NavigationLink(value:)`, which appends a value to the path when activated, instead of embedding a destination view.

##### `NavigationPath`

A type-erased path for mixed value types, with a `Codable` representation for state restoration.

#### How the idea works

With `NavigationStack(path: $path)`, the screens on the stack are `path` mapped through the destinations: append to push, `removeLast()` to pop, assign an array to jump anywhere, and replace the last element to swap the top screen in place. The Back button and swipe gestures edit the same array. Because the stack is data, a deep link is an assignment, restoration is decoding a saved path, and tests can assert the path after an action without driving the UI.

Destinations are looked up by type from the stack's view hierarchy. Declaring them on the stack's root (or on views that are always present) works. Declaring them inside a lazy container fails, because the row that declares them may not exist when the value is pushed, and SwiftUI warns about it. Declaring destinations, or `navigationDestination(item:)`, inside each pushed screen creates destinations that come and go with those screens, which can push duplicates and break Back. On macOS, `NavigationLink`s inside a `List` drive navigation through list selection, so a row that stays selected after Back may not react to a second click; making rows buttons that append to the path avoids that.

#### Worked example

```text
path: [Route], Route = .lesson(Int) | .reference(URL)

tap lesson 6 in the list              path = [.lesson(6)]
Next (replace the top screen)         path = [.lesson(7)]                    Back returns to the list
tap a reference link in lesson 7      path = [.lesson(7), .reference(url)]
Back                                  path = [.lesson(7)]
deep link "open lesson 12"            path = [.lesson(12)]                   one assignment
```

#### Swift example — A stack driven by a path

```swift
import SwiftUI

enum Week55 {
    enum Route: Hashable, Codable {
        case lesson(Int)
        case reference(URL)
    }

    @MainActor
    @Observable
    final class Navigator {
        var path: [Route] = []

        func open(_ route: Route) { path.append(route) }            // push

        /// Next/Previous: swap the top screen so Back still returns to the list.
        func replaceTop(with route: Route) {
            if path.isEmpty { path = [route] } else { path[path.count - 1] = route }
        }

        func handleDeepLink(lesson: Int) { path = [.lesson(lesson)] } // jump: one assignment
    }

    struct Course: View {
        @State private var navigator = Navigator()

        var body: some View {
            NavigationStack(path: $navigator.path) {
                List(1...55, id: \.self) { week in
                    Button("Week \(week)") { navigator.open(.lesson(week)) }  // works on every click, also on macOS
                }
                .navigationTitle("Deep Dive")
                // Declared once, on the stack's root, outside any lazy container.
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .lesson(let week):
                        LessonScreen(week: week, navigator: navigator)
                    case .reference(let url):
                        Text(url.absoluteString)
                    }
                }
            }
        }
    }

    struct LessonScreen: View {
        let week: Int
        let navigator: Navigator

        var body: some View {
            VStack(spacing: 12) {
                Text("Week \(week)").font(.largeTitle)
                Button("Next") { navigator.replaceTop(with: .lesson(week + 1)) }
                Button("Open reference") {
                    if let url = URL(string: "https://www.swift.org/documentation/") {
                        navigator.open(.reference(url))
                    }
                }
            }
        }
    }
}
```

##### Walk through the program

The `Navigator` owns the path; every navigation action is a method that edits it. The list's rows append lessons; `LessonScreen` replaces the top for Next and appends for references, exactly the worked example. The destination is declared once on the stack's root list, which always exists, and maps each `Route` to a screen. Because `Route` is `Codable`, saving `navigator.path` with `JSONEncoder` and restoring it at launch reopens the same screens.

#### Pitfall — Destinations inside lazy rows or pushed screens

```swift
extension Week55 {
    struct BrokenList: View {
        var body: some View {
            NavigationStack {
                List(1...55, id: \.self) { week in
                    NavigationLink("Week \(week)", value: Route.lesson(week))
                        // Avoid: this row may not exist when the value is pushed (lazy container),
                        // and every row declares the same destination. SwiftUI warns about it.
                        .navigationDestination(for: Route.self) { _ in Text("Lesson") }
                }
            }
        }
    }
}
```

#### Program structure

Give each stack one path in a model, one route type (an enum of `Hashable`, ideally `Codable`, cases), and one place where destinations are declared. Expose intents (`open`, `replaceTop`, `pop`) rather than letting views edit arrays ad hoc. Route deep links and notifications through the same methods. Use `NavigationSplitView` for sidebar and detail layouts, with a stack inside the detail column when needed.

#### Verify it

- Unit-test the navigator: start from `[]`, perform actions, assert the path.
- Encode and decode a path to test restoration.
- Check the console for navigation warnings, and test Back after every kind of push on both iOS and macOS.

#### Check your understanding

1. Starting from an empty path, what is the path after: open lesson 3, Next, open a reference, Back?
2. Why does Next replace the top element instead of appending, and what would Back do if it appended?
3. Why must `navigationDestination` not be declared inside a lazy container?

#### Common misunderstandings

- "Navigation state lives in the views." With a path, it is data you own.
- "Each screen should declare its own destinations." Declare them where they are always present, once per type.
- "`NavigationLink` and a button that appends are the same." On macOS inside a `List`, links go through selection.

#### Discussion question

What does treating navigation as data buy you for deep links, state restoration, and tests, and what does it cost?

#### Summary

A `NavigationStack` bound to a path shows the path's values through destinations declared once per type, outside lazy containers. Push by appending, pop by removing, swap the top by replacing, deep link by assigning. A `Codable` route type gives restoration for free, and a navigator model makes navigation testable.

#### Sources

- [Apple: NavigationStack](https://developer.apple.com/documentation/swiftui/navigationstack): Paths and destinations.
- [Apple: navigationDestination(for:destination:)](https://developer.apple.com/documentation/swiftui/view/navigationdestination%28for:destination:%29): Where destinations may be declared.
- [Apple: The SwiftUI cookbook for navigation (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10054/): Value-based navigation and restoration.

## Phase XI — RealityKit

This phase builds 3D scenes with RealityKit, Apple's Swift-native engine for rendering, animation, physics, spatial audio, and AR. It reuses earlier phases: the coordinate conventions and transforms of Weeks 26–27, the Metal resources of Weeks 30–34, and the SwiftUI identity and observation model of Weeks 41–44. RealityKit is organized as an entity-component-system (ECS): entities are identities in a scene graph, components are the data attached to them, and systems are the code that runs every frame over entities with given components. The examples target iOS 18 and macOS 15 or later, where `RealityView` is available on both; APIs introduced in iOS 26 / macOS 26 or iOS 27 / macOS 27 are marked with `@available`. AR camera tracking exists only on iPhone and iPad and is guarded with `#if os(iOS)`. RealityKit's renderer and scheduler are private; statements about them follow Apple's documentation and WWDC sessions and are labeled as such.

<a id="week-56"></a>
### Week 56 — Entities, transforms, and coordinate spaces

**You will be able to:**
- Build an entity hierarchy and predict each entity's position in world space.
- Explain RealityKit's units and axis conventions and relate them to Week 26.
- Convert positions and directions between entity spaces instead of doing the math by hand.
- Explain why an `Entity` is a main-actor reference type and what that means for your code.

#### Why this topic matters

Every RealityKit bug that looks like "my object is in the wrong place" is a coordinate-space question: a position set relative to the parent when you meant the world, a scale inherited from an ancestor, a rotation applied around the wrong origin. The scene graph is the first thing to get right, because components, physics, and gestures all report values in some entity's space.

#### Key definitions

##### Entity

A node in RealityKit's scene graph. It has an identity, a name, a parent, children, and a set of components. `Entity` is a class isolated to the main actor; you create, modify, and query it on the main thread.

##### Transform

A component holding `scale`, `rotation` (a quaternion), and `translation`, applied in that order. It is always relative to the entity's parent. `position`, `orientation`, and `scale` on `Entity` are shortcuts for its parts.

##### Coordinate space

The frame a value is expressed in. Each entity defines one; `nil` in RealityKit's `relativeTo:` and `from:` parameters means world space, the root of the scene.

##### ModelEntity

An `Entity` subclass that comes with a `ModelComponent` (mesh plus materials) and convenience properties for collision and physics. Any entity can draw if you add a `ModelComponent`; the subclass is a convenience.

#### How the idea works

RealityKit uses meters, a right-handed coordinate system, +Y up, and +X to the right; a camera with no rotation looks down −Z. These are the conventions of Week 26 with a unit attached: a sphere with radius 0.1 is ten centimeters, which matters in AR where the world is real.

An entity's world transform is its parent's world transform multiplied by its own local transform, all the way to the root: `world(child) = world(parent) × local(child)`. Moving a parent moves every descendant; scaling a parent scales descendants' positions as well as their size. Rotating a parent rotates children *around the parent's origin*, which is how an empty "pivot" entity produces an orbit.

Reading `position` gives the local value. To work in another space, ask the entity: `position(relativeTo:)`, `setPosition(_:relativeTo:)`, `convert(position:from:)`, `convert(direction:from:)`, and `look(at:from:relativeTo:)`. They multiply the right chain of matrices for you, including non-uniform scale, which is easy to get wrong by hand.

#### Worked example

```text
root (world)
└── sun        position (0, 0, -1)          scale 1
    └── pivot  position (0, 0, 0)           rotated 90° about +Y
        └── planet  position (0.4, 0, 0)    scale 0.5

planet in pivot space:   (0.4, 0, 0)
rotate 90° about +Y:     +X turns into −Z, so (0.4, 0, 0) → (0, 0, -0.4)
add the sun's position:  (0, 0, -1) + (0, 0, -0.4) = (0, 0, -1.4)

planet.position                  == (0.4, 0, 0)       local, unchanged by the rotation
planet.position(relativeTo: nil) == (0, 0, -1.4)      world
planet's visual radius            = 0.5 × mesh radius  (scale applies to the mesh, not to the pivot)
```

#### Swift example — A small solar system

```swift
import RealityKit
import simd

enum Week56 {
    /// Builds a sun with a rotating pivot and a planet. Everything here runs on the main actor,
    /// because Entity and its subclasses are main-actor isolated.
    @MainActor
    static func makeSolarSystem() -> Entity {
        let sun = ModelEntity(
            mesh: .generateSphere(radius: 0.15),                 // meters: a 30 cm ball
            materials: [SimpleMaterial(color: .orange, isMetallic: false)]
        )
        sun.name = "sun"
        sun.position = [0, 0, -1]                                // one meter in front of a default camera

        // An empty entity used only for its transform: rotating it orbits its children.
        let pivot = Entity()
        pivot.name = "pivot"
        sun.addChild(pivot)

        let planet = ModelEntity(
            mesh: .generateSphere(radius: 0.05),
            materials: [SimpleMaterial(color: .blue, isMetallic: false)]
        )
        planet.name = "planet"
        planet.position = [0.4, 0, 0]                           // relative to pivot
        planet.scale = [0.5, 0.5, 0.5]                           // halves the drawn size only
        pivot.addChild(planet)

        // Rotate the pivot a quarter turn about +Y. Right-handed: +X swings toward −Z.
        pivot.orientation = simd_quatf(angle: .pi / 2, axis: [0, 1, 0])
        return sun
    }

    @MainActor
    static func report(_ root: Entity) {
        guard let planet = root.findEntity(named: "planet") else { return }
        print("local:", planet.position)                          // (0.4, 0.0, 0.0)
        print("world:", planet.position(relativeTo: nil))         // ≈ (0.0, 0.0, -1.4)

        // Place a marker 10 cm above the planet in world space, whatever its ancestors do.
        let marker = Entity()
        root.addChild(marker)
        let above = planet.convert(position: [0, 0.1, 0], to: nil)
        marker.setPosition(above, relativeTo: nil)
    }
}
```

##### Walk through the program

The sun sits one meter in front of the origin. The pivot has no mesh; its only job is to carry a rotation. The planet is offset 0.4 m along the pivot's +X axis, so rotating the pivot swings the planet around the sun without touching the planet's own transform. `findEntity(named:)` searches the subtree, which is fine once at setup but is a linear search; Week 58 replaces per-frame lookups with queries. `convert(position:to:)` maps a point from the planet's space into world space, and `setPosition(_:relativeTo: nil)` writes a world position into the marker's local transform, whatever its parent is.

Notice the scale: the planet's offset is in the pivot's space (unscaled), but the vector `[0, 0.1, 0]` passed to `convert` is in the planet's space, which is scaled by 0.5. The marker therefore ends up 5 cm above the planet's center in world units. That is the kind of detail the conversion functions get right and hand math gets wrong.

#### Pitfall — Writing a world position into a local property

```swift
extension Week56 {
    @MainActor
    static func moveToWorldOrigin(_ entity: Entity) {
        // Avoid: `position` is relative to the parent. Under a moved parent this is not the world origin.
        // entity.position = .zero

        // Prefer: say which space the value is in.
        entity.setPosition(.zero, relativeTo: nil)
    }
}
```

The same rule applies to orientation (`setOrientation(_:relativeTo:)`), to `transform` (`setTransformMatrix(_:relativeTo:)`), and to reading values back. A habit that prevents most bugs: whenever a value crosses from one entity to another, name both spaces.

#### Program structure

Build hierarchies that mirror how things move: a pivot for every independent rotation, a container per logical object, and meshes as leaves. Keep scale on leaves when you can; non-uniform scale on an ancestor distorts everything below it, including physics shapes. Give entities stable names for debugging, but do not use names as your data model. Because `Entity` is main-actor isolated, scene construction belongs in main-actor code: a `RealityView` closure, a system, or a `@MainActor` function.

#### Verify it

- Print `position` and `position(relativeTo: nil)` for every entity after building a hierarchy, and check them against a hand calculation like the worked example.
- Add a small axis gizmo (three thin boxes colored red, green, blue for X, Y, Z) as a child of an entity to see its space on screen.
- Unit-test the math without rendering: entity creation and transforms work in a test target that imports RealityKit; run the test on the main actor.

#### Check your understanding

1. The pivot is rotated 180° about +Y instead of 90°. What are the planet's local and world positions?
2. Why does `planet.convert(position: [0, 0.1, 0], to: nil)` place the marker 5 cm above the planet, not 10 cm?
3. Why is an empty pivot entity a better way to orbit than updating the planet's position with sine and cosine every frame?

#### Common misunderstandings

- "`position` is where the entity is in the world." It is relative to the parent.
- "Scale only changes size." An ancestor's scale also multiplies the offsets of everything below it.
- "Entities are values I can build on a background thread." `Entity` is a main-actor class; build entities on the main actor and load heavy assets asynchronously (Week 60).

#### Discussion question

A designer hands you a model whose root has a scale of 0.01 because it was authored in centimeters. You need to attach a 10 cm label above it and a physics collider to it. Where in the hierarchy do you put each, and why?

#### Summary

Entities form a tree of local transforms; the world transform is the product down the tree. Units are meters, +Y is up, and a default camera looks down −Z. Use pivots for rotations, keep scale on leaves, and use the `relativeTo:`, `from:`, and `to:` APIs whenever a value changes space.

#### Sources

- [Apple: RealityKit documentation](https://developer.apple.com/documentation/realitykit): Framework overview and API reference.
- [Apple: Entity](https://developer.apple.com/documentation/realitykit/entity): Hierarchy, transforms, and coordinate conversion.
- [Apple: Transform](https://developer.apple.com/documentation/realitykit/transform): Scale, rotation, and translation relative to the parent.

<a id="week-57"></a>
### Week 57 — RealityView: the bridge between SwiftUI and the scene

**You will be able to:**
- Explain when `RealityView`'s `make` and `update` closures run and what belongs in each.
- Drive a scene from SwiftUI state without duplicating entities.
- Load a model asynchronously behind a placeholder, and configure the camera on iOS and macOS.
- Keep heavy loading out of SwiftUI's update path.

#### Why this topic matters

`RealityView` is where two update models meet. SwiftUI re-evaluates views from state; RealityKit renders a long-lived scene every frame. Code that confuses the two creates entities on every state change, reads stale state, or blocks the main thread while a model loads. Getting the closure contract right makes the rest of the phase straightforward.

#### Key definitions

##### RealityView

A SwiftUI view that hosts a RealityKit scene. On iOS and macOS its content is a `RealityViewCameraContent`, which has entities, a camera mode, an environment, and event subscriptions.

##### make closure

An `async` closure that SwiftUI runs once for the view's identity (Week 41) to build the initial scene. It may `await` loading.

##### update closure

A synchronous closure that SwiftUI runs after `make` and again whenever SwiftUI state that it reads changes. It mutates the existing scene to match the current state.

##### Placeholder

A SwiftUI view that `RealityView` shows until its `make` closure returns. It covers asynchronous loading without blocking the UI.

`Model3D`, a simpler view that only displays one model, exists on visionOS but is unavailable on iOS and macOS in the current SDKs. On those platforms, a `RealityView` that loads the model in `make` is the equivalent.

#### How the idea works

`RealityView` follows the same contract as the representables of Week 54: create once, update many times. `make` runs when the view's identity first appears. It is `async`, so loading a USD file with `await Entity(named:)` does not block the UI, and the optional placeholder is shown until `make` returns. `update` runs after `make` and then whenever a dependency changes. SwiftUI records which observable or `@State` values the closure *reads*; changing any of them schedules another `update`. Values read only in `make` are not dependencies, because `make` runs only once.

The scene outlives every body evaluation. Entities you add in `make` remain until removed, so `update` must find and modify them, never re-create them. Keep a reference to the entities you will change, or look them up by a component or a name.

On iOS and macOS, the camera is part of the content. `.virtual` renders the scene from a virtual camera (the default on macOS, and the only choice there); `.spatialTracking` uses the device camera and world tracking (iPhone and iPad only, Week 66). The `.realityViewCameraControls(_:)` modifier adds built-in orbit, pan, tilt, or dolly gestures for a virtual camera. Size follows SwiftUI layout: by default a `RealityView` takes all the space it is offered.

#### Worked example

```text
State: tint = .blue, spinning = false

first appearance:  make  → creates the cube and adds it to content
                   update → reads tint, spinning → sets material blue, no spin
user picks red:    update → reads tint = .red → replaces the cube's material
user flips a toggle that update never reads: no update
view leaves the hierarchy and comes back with a new identity:
                   make runs again → a new scene is built
```

#### Swift example — Driving a scene from state

```swift
import RealityKit
import SwiftUI

enum Week57 {
    struct TintedCube: View {
        @State private var isRed = false
        @State private var size: Float = 0.2

        var body: some View {
            VStack {
                RealityView { content in
                    // make: runs once per identity. Build the scene and keep it.
                    let cube = ModelEntity(
                        mesh: .generateBox(size: 1, cornerRadius: 0.05),
                        materials: [SimpleMaterial(color: .blue, isMetallic: false)]
                    )
                    cube.name = "cube"
                    content.add(cube)

                    // A light so the material is shaded; the virtual camera looks down −Z from the origin.
                    let light = DirectionalLight()
                    light.look(at: .zero, from: [1, 2, 2], relativeTo: nil)
                    content.add(light)

                    content.camera = .virtual
                } update: { content in
                    // update: runs after make and whenever `isRed` or `size` change, because it reads them.
                    guard let cube = content.entities.first(where: { $0.name == "cube" }) as? ModelEntity
                    else { return }
                    cube.model?.materials = [SimpleMaterial(color: isRed ? .red : .blue, isMetallic: false)]
                    cube.scale = SIMD3(repeating: size)
                    cube.position = [0, 0, -1]
                } placeholder: {
                    ProgressView()                                // shown until make returns
                }
                .realityViewCameraControls(.orbit)                // drag to orbit the virtual camera

                Toggle("Red", isOn: $isRed)
                Slider(value: $size, in: 0.05...0.5)
            }
            .padding()
        }
    }

    /// Display-only model on iOS and macOS: load in make, show a placeholder meanwhile.
    struct ModelPreview: View {
        let url: URL

        var body: some View {
            RealityView { content in
                // `try?` keeps the sketch short; production code shows an error state instead.
                guard let model = try? await Entity(contentsOf: url) else { return }
                // Fit the model into a 40 cm box in front of the camera, whatever units it was authored in.
                let bounds = model.visualBounds(relativeTo: nil)
                let largest = max(bounds.extents.x, bounds.extents.y, bounds.extents.z)
                if largest > 0 { model.scale *= SIMD3(repeating: 0.4 / largest) }
                model.position = [0, 0, -1]
                content.add(model)
            } placeholder: {
                ProgressView()
            }
            .realityViewCameraControls(.orbit)
        }
    }
}
```

##### Walk through the program

`make` builds a unit cube, names it, adds a light, and selects the virtual camera. It does not read `isRed` or `size`, so changing them does not rerun it. `update` reads both, so SwiftUI reruns it when either changes. It finds the existing cube among the top-level entities and changes its material, scale, and position; it never creates a cube. The placeholder covers the moment between the view appearing and `make` finishing, which matters once `make` awaits a real asset. `.realityViewCameraControls(.orbit)` lets the user drag to orbit; the code does not handle any gesture itself. `ModelPreview` is the display-only case: `make` awaits the file, scales it to fit using its visual bounds (Week 56's units: a model authored in centimeters would otherwise be 100 times too large), and the placeholder shows until it is ready.

#### Pitfall — Building the scene in update

```swift
extension Week57 {
    struct DuplicatingView: View {
        @State private var isRed = false

        var body: some View {
            RealityView { _ in
            } update: { content in
                // Avoid: update runs again on every change of isRed, adding another cube each time.
                let cube = ModelEntity(mesh: .generateBox(size: 0.2),
                                       materials: [SimpleMaterial(color: isRed ? .red : .blue, isMetallic: false)])
                content.add(cube)
            }
            Toggle("Red", isOn: $isRed)
        }
    }
}
```

After five toggles there are six overlapping cubes. The symptoms are subtle (z-fighting, rising memory, slower frames) because the cubes occupy the same space. Create in `make`, modify in `update`.

#### Program structure

Treat `make` as scene construction and `update` as reconciliation from state to scene: idempotent, cheap, and free of creation. Keep references to entities you will modify (in a model object, or found by a component, Week 58). Put long-lived game state in an `@Observable` model rather than in the view (Week 59). For display-only models on iOS and macOS, a small `RealityView` that loads in `make` is enough; on visionOS, `Model3D` does the same with less code.

#### Verify it

- Log in `make` and `update` and check that `make` logs once while `update` logs once per relevant state change.
- Count top-level entities (`content.entities.count`) in `update`; it must stay constant as state changes.
- Toggle a value that `update` does not read and confirm that `update` does not run.

#### Check your understanding

1. Why does changing `isRed` rerun `update` but not `make`?
2. What would happen if `make` read `isRed` to choose the cube's first color and `update` did not exist?
3. Why does `ModelPreview` load the model in `make` rather than in `update`, and what does the placeholder show while it loads?

#### Common misunderstandings

- "`update` is a render loop." It runs on SwiftUI state changes, not every frame; per-frame work belongs in a system (Week 58).
- "Values captured in `make` stay current." `make` runs once; it sees the state at that moment.
- "A `RealityView` sizes itself to its content." It takes the space SwiftUI layout offers it.

#### Discussion question

Your `make` loads a 40 MB model, and the user navigates away and back quickly. Using Week 41's identity rules and Week 50's task cancellation, describe what happens to the first load and how you would avoid loading the same model twice.

#### Summary

`RealityView` builds the scene once in an async `make` and reconciles it with state in `update`, which reruns only when values it reads change. Never create entities in `update`. On iOS and macOS the camera is part of the content, and display-only models load in `make` behind a placeholder.

#### Sources

- [Apple: RealityView](https://developer.apple.com/documentation/realitykit/realityview): The make, update, and placeholder closures.
- [Apple: RealityViewCameraContent](https://developer.apple.com/documentation/realitykit/realityviewcameracontent): Camera modes and content on iOS and macOS.
- [Apple: Better together: SwiftUI and RealityKit (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/274/): How state flows between the two frameworks.

<a id="week-58"></a>
### Week 58 — Components and systems: the ECS loop

**You will be able to:**
- Define custom components and register them.
- Write a system that updates matching entities every frame using `deltaTime`.
- Explain why ECS separates data from behavior and what that buys over subclassing `Entity`.
- Order systems with dependencies and avoid per-frame searches.

#### Why this topic matters

Anything that changes over time (spinning, following, steering, cooldowns) needs code that runs every frame. RealityKit's answer is the system: a type the engine calls once per frame, which processes every entity carrying certain components. Writing behavior this way keeps per-frame work in one place, makes it easy to add the behavior to any entity, and avoids the class hierarchies that make game code hard to change.

#### Key definitions

##### Component

A value type conforming to `Component`, stored on an entity. An entity holds at most one component of each type; setting a component of a type the entity already has replaces it.

##### System

A type conforming to `System`. RealityKit creates one instance per scene with `init(scene:)` and calls `update(context:)` on the main actor every frame.

##### EntityQuery

A description of which entities a system wants, built from a `QueryPredicate` such as `.has(SpinComponent.self)`. RealityKit can answer it without walking the whole tree.

##### deltaTime

The time in seconds since the previous update, from `SceneUpdateContext`. Movement scaled by it is independent of frame rate.

#### How the idea works

An entity is an identity with a bag of components. A component is plain data: a spin speed, a target, a health value. A system holds the behavior: each frame it asks the scene for entities matching its query and updates them. To give an object a behavior, you add a component; to remove the behavior, you remove the component. No subclass is needed, and one entity can combine any set of behaviors.

Custom components and systems must be registered before they are used: `SpinComponent.registerComponent()` and `SpinSystem.registerSystem()`, typically once at app launch. Registering a component tells RealityKit its type (so it can be loaded from Reality Composer Pro scenes when it is `Codable`); registering a system makes RealityKit create an instance for every scene.

Components are values. Reading `entity.components[SpinComponent.self]` returns a copy; to change it, modify the copy and set it back, or assign through the optional subscript, which does the same. In return, a component carries no references to other objects by default, so it cannot form retain cycles unless you add a reference yourself.

`context.entities(matching:updatingSystemWhen:)` returns the matching entities. With `.rendering`, the system runs every rendered frame. Systems run in an order you can constrain with `dependencies`: `[.after(PhysicsSystem.self)]` and similar. Per-frame code must be cheap: no `findEntity(named:)` searches, no allocations that could be done once, no SwiftUI state writes on every frame (Week 59).

The same accumulator idea from Week 23 applies when behavior must be deterministic: `deltaTime` varies from frame to frame, so simulations that must be reproducible should step in fixed increments.

#### Worked example

```text
Entities:  A [Spin(speed: π, axis: +Y)]
           B [Spin(speed: π/2, axis: +X)]
           C [ ]                              (no Spin component)

Frame at 60 Hz: deltaTime ≈ 0.0167 s
  A turns π × 0.0167 ≈ 0.052 rad about +Y
  B turns π/2 × 0.0167 ≈ 0.026 rad about +X
  C is not in the query and costs nothing

Frame at 120 Hz: deltaTime ≈ 0.0083 s → half the angle per frame, the same angle per second
```

#### Swift example — A spin component and system

```swift
import RealityKit
import simd

enum Week58 {
    /// Data only: how fast and around which axis an entity spins.
    struct SpinComponent: Component, Codable {
        var speed: Float = .pi                    // radians per second
        var axis: SIMD3<Float> = [0, 1, 0]
    }

    /// Behavior: every frame, rotate each entity that has a SpinComponent.
    struct SpinSystem: System {
        // Built once; describes "entities that have SpinComponent".
        static let query = EntityQuery(where: .has(SpinComponent.self))

        init(scene: RealityKit.Scene) {}

        mutating func update(context: SceneUpdateContext) {
            let dt = Float(context.deltaTime)
            for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
                guard let spin = entity.components[SpinComponent.self] else { continue }
                // Rotate by speed × time: the same angular speed at 60 Hz and at 120 Hz.
                let step = simd_quatf(angle: spin.speed * dt, axis: normalize(spin.axis))
                entity.orientation = step * entity.orientation
            }
        }
    }

    /// Call once, for example from the App initializer, before any scene uses these types.
    @MainActor
    static func register() {
        SpinComponent.registerComponent()
        SpinSystem.registerSystem()
    }

    @MainActor
    static func makeSpinningCube() -> ModelEntity {
        let cube = ModelEntity(mesh: .generateBox(size: 0.2),
                               materials: [SimpleMaterial(color: .green, isMetallic: false)])
        cube.components.set(SpinComponent(speed: .pi / 2))
        return cube
    }

    @MainActor
    static func slowDown(_ entity: Entity) {
        // Components are values: this reads a copy, changes it, and writes it back.
        entity.components[SpinComponent.self]?.speed *= 0.5
    }
}
```

##### Walk through the program

`SpinComponent` is a small `Codable` struct, so it can also be authored in Reality Composer Pro once registered. `SpinSystem` builds its query once as a static constant. Its initializer spells `RealityKit.Scene` because SwiftUI also declares a `Scene` protocol, and in a file that imports both the bare name is ambiguous. In `update`, it converts `deltaTime` to `Float`, iterates the matching entities, and composes a small rotation onto each entity's orientation. Multiplying the step on the left applies it in the parent's space; multiplying on the right would apply it in the entity's own rotated space, which matters when an entity is already tilted. `register()` runs once; without it, the system never runs and nothing reports an error. `slowDown` shows the value semantics of components: the optional-chained assignment reads, modifies, and sets the component back.

#### Pitfall — Searching by name every frame

```swift
extension Week58 {
    struct SlowFollowSystem: System {
        init(scene: RealityKit.Scene) {}

        mutating func update(context: SceneUpdateContext) {
            // Avoid: two depth-first searches of the whole scene, sixty or more times per second.
            guard let player = context.scene.findEntity(named: "player"),
                  let camera = context.scene.findEntity(named: "follow-camera") else { return }
            camera.position = mix(camera.position, player.position, t: 0.1)
        }
    }
}
```

Mark the participants with components (`PlayerComponent`, `FollowComponent(target:)`) and query for them, or resolve them once and keep the result. Note also that `t: 0.1` per frame is frame-rate dependent: at 120 Hz the camera catches up twice as fast. Use `1 - pow(0.9, dt * 60)` or a spring so the motion is the same at any frame rate.

#### Program structure

Put data in components and behavior in systems. Keep components small and focused, so they combine: `SpinComponent` and `BobComponent` on the same entity just work. Register everything once at launch. Give each system one responsibility and one query, scale every change by `deltaTime`, and declare dependencies when one system's output is another's input. Prefer a component over subclassing `Entity`: subclasses cannot be mixed, and entities loaded from files are never your subclass.

#### Verify it

- Run the spinning cube at 60 Hz and 120 Hz (ProMotion, or a Mac with a 120 Hz display) and check that one revolution takes the same time.
- Count how many entities the query returns each frame and confirm it matches what you expect.
- Profile with Instruments' RealityKit Trace template (Week 67) and check that the system's time per frame stays small as entity count grows.

#### Check your understanding

1. Why does the spin stay at the same speed when the frame rate doubles?
2. What happens if you forget to call `SpinSystem.registerSystem()`? How would you notice?
3. Why is `entity.components[SpinComponent.self]?.speed *= 0.5` safe even though components are value types?

#### Common misunderstandings

- "A component is an object that does things." It is data; systems do things.
- "I need an `Entity` subclass for each kind of object." Subclasses don't compose and aren't produced by loaded assets; components do and are.
- "`update(context:)` runs at a fixed rate." It runs per frame with a variable `deltaTime`.

#### Discussion question

A designer wants enemies that patrol, some that also shoot, and some that also flee at low health. Sketch the components and systems, and explain how adding a fourth behavior later affects existing code compared with a class hierarchy.

#### Summary

RealityKit is an ECS: components hold data, systems run per frame over entities matched by queries, and entities combine behaviors by combining components. Register components and systems once, scale by `deltaTime`, avoid per-frame searches, and prefer components to subclasses.

#### Sources

- [Apple: Understanding the RealityKit modular architecture](https://developer.apple.com/documentation/visionos/understanding-the-realitykit-modular-architecture): Entities, components, and systems.
- [Apple: System](https://developer.apple.com/documentation/realitykit/system): Registration, queries, and the update loop.
- [Apple: Build spatial experiences with RealityKit (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10080/): Components, systems, and `RealityView`.

<a id="week-59"></a>
### Week 59 — State flow: SwiftUI, Observation, and entities

**You will be able to:**
- Decide where each piece of state lives: SwiftUI, an observable model, or a component.
- Send state from SwiftUI into the scene and report scene events back without update loops.
- Observe entity properties from SwiftUI with `Entity.observable` on iOS 26 and macOS 26.
- Animate entity changes with SwiftUI animations.

#### Why this topic matters

Real apps need both directions: a SwiftUI control changes the scene, and something in the scene (a score, a selection, a collision) updates a SwiftUI label. Done naively, the scene writes to observable state every frame, which re-evaluates SwiftUI bodies sixty or more times per second, or the two sides write to each other in a loop. Week 42's question, "who owns this value?", decides the design.

#### Key definitions

##### Scene state

Values the renderer and systems need every frame: transforms, components, materials. They live on entities.

##### App state

Values the UI shows or the user controls: scores, selection, settings. They live in SwiftUI `@State` or an `@Observable` model (Week 43).

##### Entity.observable

On iOS 26, macOS 26, and later, an entity exposes an observable view of its name, enabled state, transform parts, children, and components. SwiftUI views that read it update when those values change.

##### Entity.animate

On iOS 26, macOS 26, and later, `Entity.animate(_:body:completion:)` applies a SwiftUI `Animation` to transform and supported component changes made in its body.

#### How the idea works

**SwiftUI to scene.** The `update` closure of `RealityView` reads app state and writes scene state (Week 57). Because SwiftUI tracks what `update` reads, this direction is automatic.

**Scene to SwiftUI.** A system or event handler writes app state when something meaningful happens: a goal is scored, an object is selected. The rule is to write *events, not frames*. A system that writes `model.playerPosition = entity.position` every frame invalidates every view that reads it every frame. Write only when the value changes in a way the UI shows (the score changed, the selection changed), or derive the UI from a coarser value.

**Observing entities directly.** For UI that genuinely tracks an entity, such as an inspector showing a position, read `entity.observable.position` in a SwiftUI view on iOS 26 or macOS 26. Observation (Week 43) then tracks that read, and the view updates when the entity moves. This replaces hand-written bridges that copied entity values into a model.

**Avoiding loops.** If `update` writes scene state from app state, and a system writes the same app state back from scene state, the two can chase each other. Make each value flow in one direction: the slider owns the target size; the system owns the animated current size; the UI shows the target.

**Animation.** `Entity.animate(.spring) { entity.position = target }` animates the change using SwiftUI's animation types, which keeps timing consistent between 2D and 3D parts of the interface.

#### Worked example

```text
Model: score (app state), selectedID (app state)

user taps a cube       → gesture handler sets model.selectedID = cube.id      (event: one write)
update closure          → reads selectedID → highlights that cube             (SwiftUI → scene)
ball enters goal        → collision handler: model.score += 1                 (event: one write)
SwiftUI score label     → reads score → re-evaluates once                     (scene → SwiftUI)

Bad: ScoreSystem sets model.ballHeight = ball.position.y every frame
     → every view reading ballHeight re-evaluates 60–120 times per second
```

#### Swift example — One-directional state flow

```swift
import Observation
import RealityKit
import SwiftUI

enum Week59 {
    /// App state shown by SwiftUI. Written by the UI and by scene events, never per frame.
    @MainActor @Observable
    final class GameModel {
        var score = 0
        var highlightTargets = false
    }

    struct GameView: View {
        @State private var model = GameModel()
        @State private var subscription: EventSubscription?

        var body: some View {
            VStack {
                Text("Score: \(model.score)")
                Toggle("Highlight targets", isOn: $model.highlightTargets)

                RealityView { content in
                    let target = ModelEntity(mesh: .generateSphere(radius: 0.1),
                                             materials: [SimpleMaterial(color: .gray, isMetallic: false)])
                    target.name = "target"
                    target.position = [0, 0, -1]
                    target.generateCollisionShapes(recursive: false)
                    content.add(target)

                    // Scene → app state: one write per collision event, not one per frame.
                    let model = self.model
                    subscription = content.subscribe(to: CollisionEvents.Began.self, on: target) { _ in
                        model.score += 1
                    }
                } update: { content in
                    // App state → scene: reads highlightTargets, so it reruns when it changes.
                    guard let target = content.entities.first(where: { $0.name == "target" }) as? ModelEntity
                    else { return }
                    let color: SimpleMaterial.Color = model.highlightTargets ? .yellow : .gray
                    target.model?.materials = [SimpleMaterial(color: color, isMetallic: false)]
                }
            }
        }
    }

    /// iOS 26 / macOS 26: SwiftUI observes the entity itself; no copying into a model.
    @available(iOS 26.0, macOS 26.0, *)
    struct PositionInspector: View {
        let entity: Entity

        var body: some View {
            let p = entity.observable.position            // tracked by Observation
            Text(String(format: "x %.2f  y %.2f  z %.2f", p.x, p.y, p.z))
                .monospacedDigit()
        }
    }

    /// iOS 26 / macOS 26: SwiftUI animation applied to an entity change.
    @available(iOS 26.0, macOS 26.0, *)
    @MainActor
    static func lift(_ entity: Entity) {
        Entity.animate(.spring(duration: 0.4)) {
            entity.position.y += 0.2
        }
    }
}
```

##### Walk through the program

`GameModel` is app state. The toggle writes `highlightTargets`; `update` reads it and changes the target's material, so SwiftUI to scene is a single tracked read. The collision subscription runs once per contact and increments `score`, so the label re-evaluates once per point, not per frame. The subscription is kept in `@State`, as in Apple's samples: `EventSubscription` is a value with a `cancel()` method, and keeping it is what lets you stop the handler later, for example when the round ends. `PositionInspector` reads `entity.observable.position`; Observation records the read, and the text updates when the entity moves, at whatever rate the entity actually changes. `lift` uses a SwiftUI spring for an entity move, so a 3D lift and a 2D panel can share one animation style.

#### Pitfall — Mirroring scene state into the model every frame

```swift
extension Week59 {
    @MainActor @Observable
    final class MirrorModel {
        var ballHeight: Float = 0
    }

    struct MirrorSystem: System {
        nonisolated(unsafe) static var model: MirrorModel?   // a global hand-off: a smell in itself

        init(scene: RealityKit.Scene) {}

        mutating func update(context: SceneUpdateContext) {
            // Avoid: one observable write per frame invalidates every view that reads ballHeight.
            guard let ball = context.scene.findEntity(named: "ball") else { return }
            Self.model?.ballHeight = ball.position.y
        }
    }
}
```

Either show the value with `entity.observable` (the view updates when the entity changes, and only that view), or write a coarser value only when it changes (`isAboveNet` flips a few times per rally). The global static hand-off is a second problem: systems are created by RealityKit, so pass shared state through components (Week 58) or through the scene rather than through mutable globals.

#### Program structure

Classify every value: app state in SwiftUI or an `@Observable` model, scene state in components. Let `update` carry app state into the scene, and let event handlers and systems report *changes* back. Keep event subscriptions where you can cancel them, and cancel them when the handler should stop. On iOS 26 and macOS 26, prefer `entity.observable` for UI that mirrors entity values, and `Entity.animate` for animated changes that should match SwiftUI's timing.

#### Verify it

- Add `let _ = Self._printChanges()` (Week 44) to the score view and play for a minute; it should print once per score change.
- Use the SwiftUI instrument to confirm that body evaluations do not scale with frame rate.
- Call `cancel()` on the stored subscription (for example from a "Pause" button) and confirm that goals no longer change the score.

#### Check your understanding

1. Why is the collision subscription stored in `@State`, and how would you stop counting points when a round ends?
2. The UI must show the ball's height continuously. Compare mirroring it from a system with reading `entity.observable.position` in a view.
3. How can a SwiftUI slider and a system that animates toward the slider's value avoid writing to each other?

#### Common misunderstandings

- "Observable models are free to write." Every write invalidates every reader; frequency matters.
- "RealityKit state should live in SwiftUI." Per-frame scene values belong on entities; SwiftUI reads them when it must.
- "The update closure sees scene changes." It runs on SwiftUI state changes; scene changes reach SwiftUI only through observation or events.

#### Discussion question

Design the state for a 3D chess app: the board model, the selected piece, legal-move highlights, piece animations, and the move list. Which values live in SwiftUI, which in components, and which direction does each flow?

#### Summary

Keep app state in SwiftUI or observable models and scene state on entities. Send app state into the scene through `update`, and report scene events back as single writes, not per-frame mirrors. On iOS 26 and macOS 26, `entity.observable` and `Entity.animate` connect the two models directly.

#### Sources

- [Apple: Better together: SwiftUI and RealityKit (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/274/): Observable entities, animation, and state flow.
- [Apple: Entity](https://developer.apple.com/documentation/realitykit/entity): The `observable` property and `animate(_:body:completion:)`.
- [Apple: EventSubscription](https://developer.apple.com/documentation/realitykit/eventsubscription): Keeping and cancelling event handlers.

<a id="week-60"></a>
### Week 60 — Assets: USD, loading, cloning, and resource lifetime

**You will be able to:**
- Load USD and Reality Composer Pro content asynchronously, with errors and cancellation handled.
- Explain the difference between an entity and the resources it references.
- Clone loaded content cheaply instead of loading it again.
- Find parts of a loaded model and normalize its scale.

#### Why this topic matters

Real scenes are authored in tools, not code. Models arrive as USD files or Reality Composer Pro packages, often large, often in unexpected units, with names chosen by an artist. Loading them on the main thread freezes the UI; loading the same file for every copy wastes memory and time; and code that assumes a particular hierarchy breaks when the artist re-exports. This week makes asset handling deliberate.

#### Key definitions

##### USD

Universal Scene Description, the scene format RealityKit loads natively (`.usdz` packages, `.usda`/`.usdc` files). A file can contain meshes, materials, skeletons, animations, and a hierarchy.

##### Reality Composer Pro package

A Swift package created by Reality Composer Pro that bundles scenes, materials, and custom component data. Its content is loaded by name from the package's bundle.

##### Resource

Shared, immutable-by-default data an entity refers to: `MeshResource`, `TextureResource`, `AnimationResource`, `EnvironmentResource`, materials. Many entities can reference one resource.

##### Clone

`entity.clone(recursive: true)` creates new entities with copied components. Resources are shared, not copied, so a clone is cheap.

#### How the idea works

`Entity(named:in:)` and `Entity(contentsOf:)` are `async` initializers. They read and decode the file, create GPU resources, and return a root entity whose children mirror the file's hierarchy. Calling them from `RealityView`'s `make` or from a `.task` keeps the main thread responsive. They throw on missing files and invalid content; the error should reach the user or the log, not disappear in a `try?`.

Loading is the expensive step; cloning is not. A forest of a hundred trees should load one tree and clone it ninety-nine times. Each clone has its own transform and components, so it can move independently, but all clones reference the same mesh and textures in memory. Changing a component on a clone does not affect the original; changing a *resource* shared by both (for example, replacing a texture's contents) affects every user.

A loaded hierarchy is the artist's, not yours. Find the parts you need once after loading, by name or (better) by a custom component authored in Reality Composer Pro, and keep references. Normalize scale at the root using `visualBounds(relativeTo:)`, as in Week 57.

Loading obeys Swift concurrency. If the view disappears, the `.task` that started a load is cancelled (Week 50); check for cancellation after the `await` before adding the result to the scene. To share loads across views, put a small cache in a main-actor model keyed by asset name.

#### Worked example

```text
Goal: 100 trees from tree.usdz (mesh 2 MB, textures 12 MB)

Load 100 times:  100 × (decode + upload) ≈ 100 × 14 MB of GPU data, seconds of loading
Load once, clone 99 times:
                 1 × 14 MB shared + 100 small entities (transform + component copies)

Changing tree #7's material:  set a new material on clone #7 → only #7 changes
Changing the shared texture's contents: every tree changes
```

#### Swift example — A loader with a cache and clones

```swift
import RealityKit
import SwiftUI

enum Week60 {
    /// Loads each asset once and hands out clones. Main-actor, because entities are main-actor.
    @MainActor
    final class AssetCache {
        private var prototypes: [URL: Entity] = [:]

        func instance(of url: URL) async throws -> Entity {
            if let prototype = prototypes[url] {
                return prototype.clone(recursive: true)          // cheap: shares meshes and textures
            }
            let loaded = try await Entity(contentsOf: url)        // expensive: decode and upload
            try Task.checkCancellation()                          // the caller may have gone away
            prototypes[url] = loaded
            return loaded.clone(recursive: true)
        }
    }

    struct Forest: View {
        let treeURL: URL
        @State private var cache = AssetCache()
        @State private var loadError: String?

        var body: some View {
            RealityView { content in
                do {
                    for i in 0..<100 {
                        let tree = try await cache.instance(of: treeURL)
                        // A 10 × 10 grid with one meter spacing.
                        tree.position = [Float(i % 10) - 4.5, 0, -Float(i / 10) - 2]
                        content.add(tree)
                    }
                } catch is CancellationError {
                    // The view went away during loading: nothing to show, nothing to report.
                } catch {
                    loadError = error.localizedDescription
                }
            } placeholder: {
                ProgressView("Loading trees…")
            }
            .overlay {
                if let loadError { Text(loadError).foregroundStyle(.red) }
            }
        }
    }

    /// Find a named part once after loading and keep it, instead of searching every frame.
    @MainActor
    static func door(in house: Entity) -> Entity? {
        house.findEntity(named: "Door")
    }
}
```

##### Walk through the program

`AssetCache` keeps one prototype per URL. The first request awaits `Entity(contentsOf:)`, checks for cancellation, stores the result, and returns a clone; later requests return clones immediately. The prototype itself is never added to the scene, so callers can't move or modify it by accident. `Forest` asks for one hundred instances; only the first one loads from disk. Errors are separated: cancellation is normal when the user navigates away, and any other error is shown. `door(in:)` shows the one acceptable use of a name search: once, after loading.

#### Pitfall — Loading per instance and ignoring errors

```swift
extension Week60 {
    @MainActor
    static func badForest(url: URL, into root: Entity) async {
        for i in 0..<100 {
            // Avoid: one hundred full loads, and a missing file silently produces an empty forest.
            guard let tree = try? await Entity(contentsOf: url) else { continue }
            tree.position = [Float(i % 10), 0, -Float(i / 10)]
            root.addChild(tree)
        }
    }
}
```

Each iteration decodes the file again and allocates its own GPU copies, multiplying load time and memory by one hundred. The `try?` turns a misspelled file name into a blank screen with no message. Load once, clone, and report errors.

#### Program structure

Keep asset loading in one place: a cache or asset store owned by a main-actor model, injected through the environment (Week 49). Load in `make` or `.task`, check cancellation after each `await`, and show a placeholder and errors. Clone prototypes instead of reloading. Resolve the parts you need once after loading and store references or mark them with components. Normalize units at the root.

#### Verify it

- Measure load time for one load versus one load plus 99 clones with `ContinuousClock` (Week 03).
- Watch memory in Xcode's memory gauge: 100 clones should cost little more than one tree.
- Rename the file and confirm the error message appears instead of an empty scene.

#### Check your understanding

1. Why is cloning cheap? What is copied and what is shared?
2. Why does the cache check `Task.checkCancellation()` after the `await`, and what would happen without it?
3. Tree #7 should be red. Which is correct: changing its material or changing the texture resource it uses? Why?

#### Common misunderstandings

- "A clone duplicates the model's memory." It shares resources; only entities and component values are copied.
- "`try?` is fine for assets." It hides missing and corrupt files.
- "The loaded hierarchy is stable." It is whatever the artist exported; resolve parts once and fail loudly if they are missing.

#### Discussion question

Your app shows a catalog of 500 furniture models, each 5–30 MB. Design the loading strategy: when to load, what to cache, when to evict, and how to keep scrolling smooth. Relate your answer to Week 51's image decoding.

#### Summary

Load USD and Reality Composer Pro content asynchronously, handle errors and cancellation, and load each asset once. Clone for more instances: clones share resources and copy components. Resolve parts once after loading, and normalize scale at the root.

#### Sources

- [Apple: Entity](https://developer.apple.com/documentation/realitykit/entity): Asynchronous loading initializers and `clone(recursive:)`.
- [Apple: Loading entities from a file](https://developer.apple.com/documentation/realitykit/loading-entities-from-a-file): Loading USD files and Reality Composer content.
- [Apple: Reality Composer Pro](https://developer.apple.com/documentation/realitycomposerpro): Authoring scenes, materials, and components for RealityKit.

<a id="week-61"></a>
### Week 61 — Materials, lighting, and shadows

**You will be able to:**
- Choose between physically based, simple, and unlit materials.
- Light a scene with image-based lighting and directional lights, and add shadows.
- Explain how roughness and metallic interact with lighting, using Week 36's model.
- Recognize when a shader graph material is needed.

#### Why this topic matters

The same mesh can look like plastic, brushed steel, or a flat sticker depending on its material and the light around it. Scenes that look "off" usually have one of a few causes: no environment light, a material with the wrong color space, missing shadows that make objects float, or an unlit material where a lit one was meant. Knowing what each material expects turns tuning into reasoning.

#### Key definitions

##### PhysicallyBasedMaterial

A lit material with base color, roughness, metallic, normal map, emissive, clearcoat, and more. Its parameters follow the physically based rendering model used across modern engines.

##### UnlitMaterial

A material that shows its color or texture without lighting. Used for UI, video, and stylized content.

##### Image-based lighting (IBL)

Lighting from an environment image: every direction around the object contributes light. It provides reflections and soft ambient light. In RealityKit, an `ImageBasedLightComponent` provides the light, and an `ImageBasedLightReceiverComponent` says which entities receive it.

##### Directional light

A light with a direction and no position, like the sun. `DirectionalLight` is an entity carrying a `DirectionalLightComponent`; it can cast shadows.

#### How the idea works

A physically based material describes the *surface*; the light describes the *world*; the renderer combines them. Roughness controls how blurred reflections are: 0 is a mirror, 1 is chalk. Metallic switches between a dielectric (colored diffuse plus white specular, like plastic) and a metal (no diffuse, colored specular). Week 36's Lambert and specular terms are the simplest version of this model.

Because metals have no diffuse term, a metal under a single directional light looks nearly black except for one highlight. Metals need an environment to reflect. That is why image-based lighting matters more than the number of lights: it supplies the "everything around" that reflections show. On iOS and macOS, `RealityView`'s content has a default environment; for control, load an `EnvironmentResource` from an HDR image and attach it with `ImageBasedLightComponent`.

Shadows ground objects. A directional light casts shadows when you give it a `DirectionalLightComponent.Shadow`; the shadow covers a limited depth range, so set it to the scene's size. A `GroundingShadowComponent` adds a cheap contact shadow under an object, which is often enough for a single model on a surface.

Color matters at the edges: textures that hold color (base color, emissive) are sRGB; textures that hold data (roughness, metallic, normals) are linear. A normal map loaded as color data produces lighting that looks subtly wrong everywhere.

When parameters are not enough (animated patterns, dissolve effects, custom blending), a `ShaderGraphMaterial` authored in Reality Composer Pro exposes node-based shading with parameters you set from code. On iOS 27 and macOS 27, baked lightmaps (`LightmapComponent`, baked in Reality Composer Pro 3) add precomputed indirect light and ambient occlusion for static scenes.

#### Worked example

```text
Same sphere, three materials, one directional light, no environment:

plastic   (metallic 0, roughness 0.5) → blue diffuse shading + soft white highlight
chrome    (metallic 1, roughness 0.05) → almost black, one sharp highlight
unlit     (blue)                       → flat blue disc, no shading at all

Add image-based lighting:
plastic → softer, ambient-filled shading
chrome  → shows the environment's reflection, looks like metal
unlit   → unchanged (it ignores light)
```

#### Swift example — Three materials under environment light

```swift
import RealityKit
import SwiftUI

enum Week61 {
    @MainActor
    static func materialSamples() -> Entity {
        let root = Entity()

        var plastic = PhysicallyBasedMaterial()
        plastic.baseColor = .init(tint: .systemBlue)
        plastic.roughness = 0.5
        plastic.metallic = 0.0

        var chrome = PhysicallyBasedMaterial()
        chrome.baseColor = .init(tint: .white)
        chrome.roughness = 0.05
        chrome.metallic = 1.0

        let unlit = UnlitMaterial(color: .systemBlue)

        let materials: [any RealityKit.Material] = [plastic, chrome, unlit]
        for (index, material) in materials.enumerated() {
            let sphere = ModelEntity(mesh: .generateSphere(radius: 0.1), materials: [material])
            sphere.position = [Float(index - 1) * 0.3, 0, 0]
            // A soft contact shadow under each sphere, cheaper than a shadow-casting light.
            sphere.components.set(GroundingShadowComponent(castsShadow: true))
            root.addChild(sphere)
        }

        // The sun: a directional light that casts shadows over a 2 m depth range.
        let sun = DirectionalLight()
        sun.light.intensity = 3000
        sun.shadow = DirectionalLightComponent.Shadow(maximumDistance: 2, depthBias: 1)
        sun.look(at: .zero, from: [1, 2, 1], relativeTo: nil)
        root.addChild(sun)
        return root
    }

    /// Environment lighting from an HDR image in the app bundle (an .exr or .hdr file named "studio").
    @MainActor
    static func addEnvironment(to root: Entity) async throws {
        let environment = try await EnvironmentResource(named: "studio")
        root.components.set(ImageBasedLightComponent(source: .single(environment), intensityExponent: 0))
        // Entities receive IBL only if they point at an entity with ImageBasedLightComponent.
        for child in root.children {
            child.components.set(ImageBasedLightReceiverComponent(imageBasedLight: root))
        }
    }

    struct Showcase: View {
        var body: some View {
            RealityView { content in
                let samples = materialSamples()
                samples.position = [0, 0, -1]
                try? await addEnvironment(to: samples)            // keep the scene if the HDR is missing
                content.add(samples)
            }
            .realityViewCameraControls(.orbit)
        }
    }
}
```

##### Walk through the program

The three spheres share one mesh shape and differ only in material. The plastic and chrome materials set the two parameters that matter most: roughness and metallic. The unlit material ignores every light in the scene. `GroundingShadowComponent` gives each sphere a contact shadow. The directional light is positioned by `look(at:from:relativeTo:)`, the same helper as Week 56, and its shadow covers two meters, enough for this small scene; a larger range would spread the shadow map's resolution thinner. `addEnvironment` loads an HDR environment, attaches it to the root, and points every sphere at it with a receiver component. Without the receivers, the environment would light nothing.

#### Pitfall — Metal without an environment

```swift
extension Week61 {
    @MainActor
    static func blackChrome() -> ModelEntity {
        var chrome = PhysicallyBasedMaterial()
        chrome.metallic = 1.0
        chrome.roughness = 0.0
        // Avoid relying on point and directional lights alone for metals:
        // with nothing to reflect, a perfect mirror shows almost nothing.
        return ModelEntity(mesh: .generateSphere(radius: 0.1), materials: [chrome])
    }
}
```

Add image-based lighting, or raise roughness if a stylized look is acceptable. Adding more point lights only adds more small highlights.

#### Program structure

Decide the lighting setup first (environment, key light, shadows), then tune materials under it; tuning materials under bad light produces materials that look wrong once the light is fixed. Keep material creation in one place so variants share parameters. Use unlit materials for anything that should not react to light, such as labels or video. Reach for shader graph materials and baked lightmaps only when parameters and real-time lights are not enough.

#### Verify it

- Render the three spheres with and without the environment and compare them with the worked example.
- Toggle the shadow and the grounding shadow and see which one your scene actually needs.
- Load a normal map as color data and as data, and compare the shading on a rotating object.

#### Check your understanding

1. Why does a perfectly smooth metal look almost black under a single directional light?
2. What happens to the spheres if you attach the `ImageBasedLightComponent` but forget the receivers?
3. Why does a larger `maximumDistance` on a directional light's shadow make shadows blurrier?

#### Common misunderstandings

- "More lights make a scene look better." Environment light and shadows matter more than light count.
- "Unlit means bright." Unlit means the color is shown as is, regardless of light.
- "All textures are colors." Roughness, metallic, and normal maps are data and must stay linear.

#### Discussion question

A product viewer shows a gold watch on a white table. Describe the lighting setup and materials, including what you would bake, what stays real time, and how the setup changes when the same watch is placed in AR on the user's real table (Week 66).

#### Summary

Physically based materials describe surfaces with base color, roughness, and metallic; lights and the environment describe the world. Metals need an environment to reflect. Shadows ground objects; grounding shadows are cheap. Keep color textures sRGB and data textures linear. Shader graphs and baked lightmaps handle what parameters and real-time lights can't.

#### Sources

- [Apple: PhysicallyBasedMaterial](https://developer.apple.com/documentation/realitykit/physicallybasedmaterial): Parameters of the lit material.
- [Apple: ImageBasedLightComponent](https://developer.apple.com/documentation/realitykit/imagebasedlightcomponent): Environment lighting and receivers.
- [Apple: DirectionalLightComponent](https://developer.apple.com/documentation/realitykit/directionallightcomponent): Directional lights and shadows.

<a id="week-62"></a>
### Week 62 — Procedural meshes: MeshDescriptor and LowLevelMesh

**You will be able to:**
- Generate a mesh from positions, normals, and indices with `MeshDescriptor`.
- Lay out vertex data for `LowLevelMesh`, relating it to Week 31's CPU/GPU layout rules.
- Update a mesh's vertices every frame without reallocating.
- Decide when GPU compute should write a mesh instead of the CPU.

#### Why this topic matters

Not every shape comes from a file. Terrain, graphs, water, trails, and anything driven by data or simulation are generated in code. RealityKit offers two levels: `MeshDescriptor` for meshes built once, and `LowLevelMesh` for meshes whose vertex buffers you own and update, from the CPU or from a Metal compute shader. The second is where Phase VII's knowledge meets RealityKit.

#### Key definitions

##### MeshDescriptor

A description of a mesh as arrays: positions, normals, texture coordinates, and primitives (triangle indices). `MeshResource.generate(from:)` turns it into a resource. Simple, but each change means generating a new resource.

##### LowLevelMesh

A mesh whose vertex and index buffers have a layout you declare. You write into its buffers directly, from Swift or from Metal, and RealityKit draws the new contents without regenerating anything.

##### Vertex attribute

One piece of per-vertex data (position, normal, UV), described by its semantic, its Metal vertex format, and its byte offset within a vertex.

##### Part

A range of indices drawn with one material and topology, with bounds used for culling.

#### How the idea works

A mesh is vertices plus indices that group them into triangles, as in Week 28. Counter-clockwise winding (seen from the front) marks the front face; normals give lighting its direction (Week 36).

`MeshDescriptor` takes Swift arrays and does the layout for you. It suits meshes built once, like a generated terrain tile. Changing it later means building a new `MeshResource` and assigning it, which allocates.

`LowLevelMesh` takes the layout from you. You declare attributes (`position` as `.float3` at offset 0, `normal` as `.float3` at offset 16) and layouts (buffer index and stride), then write bytes. The layout must match the memory of your Swift vertex type exactly, which is Week 31's lesson: `SIMD3<Float>` holds 12 bytes of data, but Swift gives it a size, stride, and alignment of 16, so a struct of two `SIMD3<Float>` values has normal at offset 16 and a stride of 32 (checked with `MemoryLayout` on the course toolchain). The `.float3` vertex format reads the first 12 bytes of each 16-byte slot. Use `MemoryLayout` to compute offsets instead of writing numbers.

To update, call `withUnsafeMutableBytes(bufferIndex:)` and write new vertex values. The buffers keep their size, so nothing is reallocated. Update the part's bounds when the shape grows, or the mesh may be culled while still visible. For large meshes, `replace(bufferIndex:using:)` returns a Metal buffer that a compute kernel can write in a command buffer, so the CPU never touches the vertices (Weeks 30–34).

#### Worked example

```text
Grid of N × N vertices, N = 4:
  vertices: 16
  quads:    (N − 1)² = 9, two triangles each → 18 triangles → 54 indices

Vertex layout:
  struct Vertex { position: SIMD3<Float>; normal: SIMD3<Float> }
  MemoryLayout<Vertex>.offset(of: \.normal) == 16
  MemoryLayout<Vertex>.stride == 32
  vertex buffer size = 16 × 32 = 512 bytes

Indices for the quad at (x, z), with i = z × N + x:
  (i, i + N, i + 1)  and  (i + 1, i + N, i + N + 1)  → counter-clockwise seen from +Y
```

#### Swift example — A wave surface updated every frame

```swift
import RealityKit
import simd

enum Week62 {
    struct Vertex {
        var position: SIMD3<Float> = .zero
        var normal: SIMD3<Float> = [0, 1, 0]
    }

    /// Creates an N × N grid, `size` meters wide, as a LowLevelMesh with 32-bit indices.
    @MainActor
    static func makeGrid(n: Int, size: Float) throws -> LowLevelMesh {
        var descriptor = LowLevelMesh.Descriptor()
        descriptor.vertexCapacity = n * n
        descriptor.indexCapacity = (n - 1) * (n - 1) * 6
        descriptor.indexType = .uint32
        descriptor.vertexAttributes = [
            .init(semantic: .position, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.position)!),
            .init(semantic: .normal, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.normal)!),
        ]
        descriptor.vertexLayouts = [.init(bufferIndex: 0, bufferStride: MemoryLayout<Vertex>.stride)]

        let mesh = try LowLevelMesh(descriptor: descriptor)

        // Indices never change: write them once.
        mesh.withUnsafeMutableIndices { raw in
            let indices = raw.bindMemory(to: UInt32.self)
            var k = 0
            for z in 0..<(n - 1) {
                for x in 0..<(n - 1) {
                    let i = UInt32(z * n + x), row = UInt32(n)
                    for index in [i, i + row, i + 1, i + 1, i + row, i + row + 1] {
                        indices[k] = index
                        k += 1
                    }
                }
            }
        }

        let half = size / 2
        let bounds = BoundingBox(min: [-half, -0.1, -half], max: [half, 0.1, half])
        mesh.parts.replaceAll([LowLevelMesh.Part(indexCount: descriptor.indexCapacity,
                                                 topology: .triangle, bounds: bounds)])
        updateWave(mesh, n: n, size: size, time: 0)
        return mesh
    }

    /// Rewrites positions and normals in place: no allocation, no new MeshResource.
    @MainActor
    static func updateWave(_ mesh: LowLevelMesh, n: Int, size: Float, time: Float) {
        let amplitude: Float = 0.05, k: Float = 6
        mesh.withUnsafeMutableBytes(bufferIndex: 0) { raw in
            let vertices = raw.bindMemory(to: Vertex.self)
            for z in 0..<n {
                for x in 0..<n {
                    let u = Float(x) / Float(n - 1) * size - size / 2
                    let v = Float(z) / Float(n - 1) * size - size / 2
                    let phase = k * u + time * 2
                    let height = amplitude * sin(phase)
                    // Normal of y = A·sin(k·u + t): (−dy/du, 1, 0), normalized.
                    let slope = amplitude * k * cos(phase)
                    vertices[z * n + x] = Vertex(position: [u, height, v],
                                                 normal: normalize([-slope, 1, 0]))
                }
            }
        }
    }

    /// Data for the system: which mesh to animate and how it was built.
    struct WaveComponent: Component {
        var mesh: LowLevelMesh
        var n: Int
        var size: Float
        var time: Float = 0
    }

    struct WaveSystem: System {
        static let query = EntityQuery(where: .has(WaveComponent.self))
        init(scene: RealityKit.Scene) {}

        mutating func update(context: SceneUpdateContext) {
            for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
                guard var wave = entity.components[WaveComponent.self] else { continue }
                wave.time += Float(context.deltaTime)
                updateWave(wave.mesh, n: wave.n, size: wave.size, time: wave.time)
                entity.components.set(wave)
            }
        }
    }

    @MainActor
    static func makeWaveEntity() throws -> ModelEntity {
        let lowLevel = try makeGrid(n: 64, size: 1)
        let resource = try MeshResource(from: lowLevel)          // wraps the buffers; no copy per frame
        var water = PhysicallyBasedMaterial()
        water.baseColor = .init(tint: .systemTeal)
        water.roughness = 0.2
        let entity = ModelEntity(mesh: resource, materials: [water])
        entity.components.set(WaveComponent(mesh: lowLevel, n: 64, size: 1))
        return entity
    }
}
```

##### Walk through the program

`Vertex` is the Swift side of the layout, and the descriptor is computed from it with `MemoryLayout`, so the two cannot disagree. The indices are written once: two counter-clockwise triangles per grid cell, as in the worked example. The part covers all indices and declares bounds a little taller than the wave's amplitude, so culling never hides a visible crest. `updateWave` overwrites positions and normals in the existing buffer; normals come from the derivative of the height function, which is cheaper and more exact than averaging face normals. `MeshResource(from:)` wraps the low-level mesh once; afterwards RealityKit reads the updated buffer contents each frame. `WaveSystem` advances time by `deltaTime` and rewrites the vertices: about 4,000 vertices per frame here, comfortably cheap on the CPU. `WaveSystem` must be registered once, as in Week 58.

#### Pitfall — Regenerating the resource every frame

```swift
extension Week62 {
    @MainActor
    static func regenerate(_ entity: ModelEntity, positions: [SIMD3<Float>], indices: [UInt32]) throws {
        var descriptor = MeshDescriptor(name: "wave")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.primitives = .triangles(indices)
        // Avoid in a per-frame path: allocates and uploads a whole new mesh resource every call.
        entity.model?.mesh = try MeshResource.generate(from: [descriptor])
    }
}
```

`MeshDescriptor` is the right tool for meshes built once. For meshes that change every frame, keep a `LowLevelMesh` and write into its buffers.

#### Program structure

Separate topology (indices, written once) from geometry (vertices, written when they change). Derive layout numbers from `MemoryLayout` of a vertex struct. Keep bounds accurate. Put per-frame mesh updates in a system and keep the low-level mesh in a component. Move the work to a Metal compute kernel when the vertex count makes the CPU loop show up in profiles (Week 35), using `replace(bufferIndex:using:)` with the frame's command buffer.

#### Verify it

- Print `MemoryLayout<Vertex>.offset(of: \.normal)` and `.stride` and compare them with the descriptor's numbers.
- Render with a wireframe or debug material and check the winding: back faces should be culled from below.
- Profile `WaveSystem` at n = 64, 256, and 1024 and find where the CPU path stops being cheap.

#### Check your understanding

1. Why is the normal at offset 16 and the stride 32, not 12 and 24?
2. What goes wrong if the part's bounds are smaller than the wave's actual extent?
3. When would you move `updateWave` to a Metal compute kernel, and what does `replace(bufferIndex:using:)` give you?

#### Common misunderstandings

- "A vertex is 24 bytes because it has six floats." Its layout follows the Swift type's alignment.
- "Updating a mesh means creating a new one." `LowLevelMesh` buffers are written in place.
- "Normals can be left at (0, 1, 0)." Lighting then ignores the shape entirely.

#### Discussion question

You need a 3D chart of 100,000 data points that updates once per second. Would you use `MeshDescriptor`, `LowLevelMesh` written from the CPU, `LowLevelMesh` written by a compute kernel, or instancing (Week 67)? Justify your choice with numbers.

#### Summary

`MeshDescriptor` builds meshes from arrays once; `LowLevelMesh` gives you buffers with a declared layout that you write in place, from Swift or Metal. Derive the layout from `MemoryLayout`, write indices once and vertices when they change, keep bounds correct, and move large updates to the GPU.

#### Sources

- [Apple: LowLevelMesh](https://developer.apple.com/documentation/realitykit/lowlevelmesh): Descriptors, attributes, parts, and buffer updates.
- [Apple: MeshDescriptor](https://developer.apple.com/documentation/realitykit/meshdescriptor): Building meshes from arrays.
- [Apple: Build a spatial drawing app with RealityKit (WWDC24)](https://developer.apple.com/videos/play/wwdc2024/10104/): `LowLevelMesh` and GPU-written geometry.

<a id="week-63"></a>
### Week 63 — Animation: transforms, animation resources, and playback

**You will be able to:**
- Animate transforms with `move(to:)` and with `FromToByAnimation`.
- Play animations authored in USD and control them with an `AnimationPlaybackController`.
- React to animation completion with events.
- Choose between authored animations, code animations, and system-driven motion.

#### Why this topic matters

Motion communicates: a door that swings, a character that walks, a button that bounces. RealityKit offers three ways to move things (authored clips, generated animations, and systems that compute motion every frame), and choosing the wrong one creates fights: a system overwriting a transform that an animation is also driving, or an animation restarted on every SwiftUI update.

#### Key definitions

##### AnimationResource

A playable animation: loaded from a file (`entity.availableAnimations`) or generated from a definition such as `FromToByAnimation`.

##### AnimationPlaybackController

The handle returned when an animation starts. It pauses, resumes, stops, seeks, and changes speed, and reports whether playback is complete.

##### FromToByAnimation

An animation definition that interpolates a value (for example a `Transform`) from a start to an end or by an offset, with a duration, timing function, and repeat mode.

##### Bind target

What an animation drives: the entity's transform, a joint, or a component property. Two animations on the same bind target compete; the most recent wins unless blended.

#### How the idea works

**Code animations.** `entity.move(to:relativeTo:duration:timingFunction:)` animates the transform to a target and returns a controller. For more control, build a `FromToByAnimation<Transform>`, wrap it in an `AnimationResource`, and `playAnimation` it. Repeat modes (`.repeat`, `.autoReverse`), delays, and speed are properties of the definition or the controller.

**Authored animations.** USD files can contain skeletal and transform animations. After loading, `entity.availableAnimations` lists them; play one with `playAnimation(_:transitionDuration:startsPaused:)`. A transition duration blends from the current pose, which avoids pops when switching from idle to walk.

**Completion.** Subscribe to `AnimationEvents.PlaybackCompleted` to chain steps (open the door, then turn on the light). Keep the subscription so you can cancel it, as in Week 59.

**System-driven motion.** Physics-like or reactive motion (follow the player, steer around obstacles) is computed every frame in a system (Week 58). Don't combine it with an animation on the same transform: both write the transform, and the result depends on which runs last. Animate a child and let the system move the parent, or stop the animation before the system takes over.

**From SwiftUI.** Don't start animations in the `update` closure unconditionally: `update` runs on every relevant state change, and each call would restart the animation. Start animations from events, or compare against the last state you animated to.

#### Worked example

```text
Door hinge: rotate 0° → 90° about +Y in 0.8 s, ease in and out

t = 0.0 s   0°
t = 0.4 s   45°  (ease-in-out: slow, fast, slow; halfway in time is halfway in angle by symmetry)
t = 0.8 s   90°  → PlaybackCompleted → start the light animation

User taps again during the swing:
  move(to: closed) from the current pose → no jump, it reverses from wherever it is
```

#### Swift example — A door with chained animations

```swift
import Combine          // Scene.subscribe returns a Combine Cancellable
import RealityKit
import simd

enum Week63 {
    @MainActor
    final class DoorController {
        let hinge: Entity                       // the door mesh is a child, offset so the hinge is the pivot
        private var completion: (any Cancellable)?
        private(set) var isOpen = false

        init(hinge: Entity) {
            self.hinge = hinge
        }

        /// Animates toward the target from the current pose, so repeated taps never jump.
        func toggle(then onFinished: @escaping @MainActor () -> Void = {}) {
            isOpen.toggle()
            var target = hinge.transform
            target.rotation = simd_quatf(angle: isOpen ? .pi / 2 : 0, axis: [0, 1, 0])
            let controller = hinge.move(to: target, relativeTo: hinge.parent,
                                        duration: 0.8, timingFunction: .easeInOut)

            // One completion handler at a time: cancel the previous subscription explicitly.
            completion?.cancel()
            guard let scene = hinge.scene else { return }
            completion = scene.subscribe(to: AnimationEvents.PlaybackCompleted.self, on: hinge) { event in
                guard event.playbackController == controller else { return }
                onFinished()
            }
        }
    }

    /// A looping bob generated in code: up 5 cm and back, forever.
    @MainActor
    static func addBob(to entity: Entity) throws -> AnimationPlaybackController {
        var up = entity.transform
        up.translation.y += 0.05
        let bob = FromToByAnimation<Transform>(
            from: entity.transform, to: up, duration: 1,
            timing: .easeInOut, bindTarget: .transform, repeatMode: .autoReverse
        )
        return entity.playAnimation(try AnimationResource.generate(with: bob))
    }

    /// Plays the first authored clip of a loaded model, blending from the current pose.
    @MainActor
    static func playFirstClip(of model: Entity) -> AnimationPlaybackController? {
        guard let clip = model.availableAnimations.first else { return nil }
        return model.playAnimation(clip.repeat(), transitionDuration: 0.25, startsPaused: false)
    }
}
```

##### Walk through the program

The door mesh is a child of a hinge entity placed at the door's edge, so rotating the hinge swings the door around the edge: Week 56's pivot again. `toggle` builds a target transform from the current one, changing only the rotation, and `move(to:)` animates from wherever the hinge is now, so a second tap mid-swing reverses smoothly. The completion handler compares controllers so a stale animation's completion doesn't trigger the next step, and the previous subscription is cancelled before a new one is stored. `addBob` generates an auto-reversing animation of the transform. `playFirstClip` plays an authored clip on repeat with a quarter-second blend.

#### Pitfall — Starting animations in update

```swift
import SwiftUI

extension Week63 {
    struct RestartingDoor: View {
        @State private var isOpen = false
        @State private var highlighted = false

        var body: some View {
            RealityView { content in
                let hinge = ModelEntity(mesh: .generateBox(width: 0.8, height: 2, depth: 0.05))
                hinge.name = "hinge"
                content.add(hinge)
            } update: { content in
                guard let hinge = content.entities.first(where: { $0.name == "hinge" }) as? ModelEntity
                else { return }
                hinge.model?.materials = [SimpleMaterial(color: highlighted ? .yellow : .white, isMetallic: false)]
                var target = hinge.transform
                target.rotation = simd_quatf(angle: isOpen ? .pi / 2 : 0, axis: [0, 1, 0])
                // Avoid: update also reruns when `highlighted` changes, so toggling the highlight
                // restarts the 0.8 s swing toward the same target.
                hinge.move(to: target, relativeTo: hinge.parent, duration: 0.8)
            }
            Toggle("Open", isOn: $isOpen)
            Toggle("Highlight", isOn: $highlighted)
        }
    }
}
```

Start the animation from the event that changes the state (the toggle's action), or remember the last target in a controller and animate only when it differs.

#### Program structure

Give each animated thing one owner: an authored clip, a code animation, or a system. Use hinge and pivot entities so animations rotate around the right point. Keep controllers and subscriptions in a small main-actor controller object per animated feature. Trigger animations from events, not from `update`. Use transition durations when switching clips.

#### Verify it

- Tap the door rapidly and confirm it never jumps: each tap reverses from the current angle.
- Log `PlaybackCompleted` events and confirm that stale animations don't trigger the next step.
- Add a system that writes the hinge's transform and observe the fight; then move the system to the parent and observe that it stops.

#### Check your understanding

1. Why does building the target from `hinge.transform` make repeated taps smooth?
2. Why does the completion handler compare `event.playbackController` with `controller`?
3. Why does the pitfall view restart the swing when the user toggles the highlight?

#### Common misunderstandings

- "Animations and systems can both drive a transform." They overwrite each other; give each transform one owner.
- "`update` is a good place to start animations." It reruns on unrelated state changes.
- "Switching clips needs no blending." Without a transition, the pose jumps.

#### Discussion question

A character walks to where the user taps, playing walk and idle clips. Which parts are authored animation, which are code animation, and which belong in a system? How does Week 68's navigation API change the design?

#### Summary

Animate transforms with `move(to:)` or generated `FromToByAnimation`s, and play authored clips from `availableAnimations` with blending. Control playback through controllers and chain steps with completion events. Give each transform one owner, and start animations from events, not from SwiftUI updates.

#### Sources

- [Apple: AnimationResource](https://developer.apple.com/documentation/realitykit/animationresource): Generating and playing animations.
- [Apple: AnimationPlaybackController](https://developer.apple.com/documentation/realitykit/animationplaybackcontroller): Controlling playback.
- [Apple: FromToByAnimation](https://developer.apple.com/documentation/realitykit/fromtobyanimation): Interpolated animations of transforms and other values.

<a id="week-64"></a>
### Week 64 — Physics and collision

**You will be able to:**
- Give entities collision shapes and physics bodies, and choose static, kinematic, or dynamic modes.
- Move dynamic bodies with impulses and velocities instead of transforms.
- Filter collisions with groups and masks, and react to collision events.
- Explain why simple collision shapes beat mesh-accurate ones.

#### Why this topic matters

Physics makes a scene feel physical with little code: things fall, stack, bounce, and collide. It also brings its own rules. A body you move by setting its position teleports through walls; a collision shape generated from a detailed mesh makes the simulation slow and unstable; and without filtering, every object tests against every other. This week applies Week 37's ideas (bounding volumes and robust intersection) to a real engine.

#### Key definitions

##### CollisionComponent

The shapes an entity uses for hit testing, gestures, and collision detection. Without it, an entity is invisible to physics and to entity-targeted gestures.

##### PhysicsBodyComponent

Makes an entity take part in the simulation, with a mode, mass properties, and a material (friction and restitution).

##### Body modes

`.static` never moves (floors, walls). `.kinematic` is moved by your code and pushes dynamic bodies but is not pushed back (moving platforms). `.dynamic` is moved by the simulation: gravity, collisions, forces.

##### Collision filter

A collision group (what this entity is) and a mask (what it collides with). Two entities collide only if each one's group is in the other's mask.

#### How the idea works

Collision detection works on simple shapes (boxes, spheres, capsules, convex hulls) because their intersection tests are cheap and stable: the slab test and sphere tests of Week 37 are the kind of math involved. `generateCollisionShapes(recursive:)` builds shapes from a model's bounds, which is convenient; for gameplay, choose shapes deliberately and approximate.

The simulation owns dynamic bodies. Each step it integrates velocities, detects contacts, and resolves them. If you set a dynamic body's position directly, you bypass that: the body teleports, possibly into another body, and the solver pushes them apart violently. To move a dynamic body, apply an impulse (`applyLinearImpulse`), set its velocity through `PhysicsMotionComponent`, or switch it to kinematic while your code drives it.

Mass and material give physical behavior. Restitution near 1 bounces; near 0 thuds. Friction stops sliding. Mass matters when bodies collide: a heavy ball moves a light box.

Collision events (`CollisionEvents.Began`, `.Updated`, `.Ended`) report contacts with the two entities involved. Use them for gameplay (score a goal) and keep the handlers short. Filtering with groups and masks removes pairs you never need, such as bullets hitting other bullets, which is cheaper than ignoring them in a handler.

Units are SI: meters, kilograms, seconds, so gravity is −9.81 m/s² along Y. A small object in AR falls at the real-world rate, which is a good check that your scene's scale is right.

#### Worked example

```text
A 0.1 kg ball dropped from 1 m onto a static floor, restitution 0.8:

impact speed  v = √(2 g h) = √(2 × 9.81 × 1) ≈ 4.43 m/s
rebound speed ≈ 0.8 × 4.43 ≈ 3.54 m/s
rebound height = v² / 2g ≈ 3.54² / 19.62 ≈ 0.64 m     (0.8² of the drop)

Impulse to throw it forward at 2 m/s:  J = m Δv = 0.1 × 2 = 0.2 N·s along −Z

Groups:  ball ∈ "balls", mask = "floor" + "goal"
         floor ∈ "floor", mask = all
         two balls never collide with each other: neither has "balls" in its mask
```

#### Swift example — A ball, a floor, and a goal

```swift
import Combine
import RealityKit
import SwiftUI

enum Week64 {
    // CollisionGroup isn't Sendable, so Swift 6 requires these constants to be actor-isolated.
    @MainActor static let floorGroup = CollisionGroup(rawValue: 1 << 0)
    @MainActor static let ballGroup = CollisionGroup(rawValue: 1 << 1)
    @MainActor static let goalGroup = CollisionGroup(rawValue: 1 << 2)

    @MainActor
    static func makeFloor() -> ModelEntity {
        let floor = ModelEntity(mesh: .generatePlane(width: 4, depth: 4),
                                materials: [SimpleMaterial(color: .gray, isMetallic: false)])
        let shape = ShapeResource.generateBox(width: 4, height: 0.02, depth: 4)
        floor.components.set(CollisionComponent(shapes: [shape],
                                                filter: CollisionFilter(group: floorGroup, mask: .all)))
        floor.components.set(PhysicsBodyComponent(shapes: [shape], mass: 0, mode: .static))
        return floor
    }

    @MainActor
    static func makeBall() -> ModelEntity {
        let radius: Float = 0.05
        let ball = ModelEntity(mesh: .generateSphere(radius: radius),
                               materials: [SimpleMaterial(color: .red, isMetallic: false)])
        let shape = ShapeResource.generateSphere(radius: radius)
        let bouncy = PhysicsMaterialResource.generate(staticFriction: 0.5, dynamicFriction: 0.4, restitution: 0.8)
        ball.components.set(CollisionComponent(
            shapes: [shape],
            filter: CollisionFilter(group: ballGroup, mask: floorGroup.union(goalGroup))  // balls ignore balls
        ))
        ball.components.set(PhysicsBodyComponent(shapes: [shape], mass: 0.1, material: bouncy, mode: .dynamic))
        ball.position = [0, 1, -1]
        return ball
    }

    /// A trigger volume: it reports contacts but does not push anything.
    @MainActor
    static func makeGoal() -> Entity {
        let goal = Entity()
        goal.name = "goal"
        goal.components.set(CollisionComponent(
            shapes: [.generateBox(width: 0.6, height: 0.4, depth: 0.1)],
            mode: .trigger,
            filter: CollisionFilter(group: goalGroup, mask: ballGroup)
        ))
        goal.position = [0, 0.2, -3]
        return goal
    }

    @MainActor
    static func throwBall(_ ball: ModelEntity) {
        // Change momentum, don't teleport: J = m Δv = 0.1 kg × 2 m/s along −Z.
        ball.applyLinearImpulse([0, 0.05, -0.2], relativeTo: nil)
    }

    struct Pitch: View {
        @State private var goals = 0
        @State private var subscription: EventSubscription?
        @State private var ball: ModelEntity?

        var body: some View {
            VStack {
                Text("Goals: \(goals)")
                RealityView { content in
                    let ball = makeBall()
                    let goal = makeGoal()
                    content.add(makeFloor())
                    content.add(ball)
                    content.add(goal)
                    self.ball = ball
                    subscription = content.subscribe(to: CollisionEvents.Began.self, on: goal) { _ in
                        goals += 1                                // an event, not a per-frame write
                    }
                }
                Button("Throw") { if let ball { throwBall(ball) } }
            }
        }
    }
}
```

##### Walk through the program

The floor is static and has a thin box shape that matches its plane. The ball is dynamic with a sphere shape, a mass of 100 g, and a bouncy material; its mask includes the floor and the goal but not other balls. The goal is a trigger: it detects the ball without stopping it. `throwBall` applies an impulse, so the solver changes the ball's velocity and keeps contacts consistent. The `Pitch` view retains the event subscription and counts goals, one state write per goal.

#### Pitfall — Moving a dynamic body by setting its position

```swift
extension Week64 {
    struct PushSystem: System {
        static let query = EntityQuery(where: .has(PhysicsBodyComponent.self))
        init(scene: RealityKit.Scene) {}

        mutating func update(context: SceneUpdateContext) {
            for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
                // Avoid: teleporting a dynamic body every frame. It tunnels through thin walls and
                // makes the solver separate overlapping bodies with large, unphysical velocities.
                entity.position.z -= 0.01
            }
        }
    }
}
```

Apply forces or impulses, set velocity through `PhysicsMotionComponent`, or make the body kinematic while code drives it.

#### Program structure

Choose shapes deliberately: primitives for gameplay objects, convex hulls for irregular props, static mesh shapes only for static level geometry. Decide groups and masks up front as a small table. Move dynamic bodies only through the physics API; use kinematic bodies for scripted motion. Keep collision handlers short and turn them into state changes (Week 59).

#### Verify it

- Drop the ball from 1 m and measure the rebound height; it should be close to 0.64 m.
- Spawn two balls and confirm they pass through each other but not the floor.
- Enable physics debug visualization if your tooling provides it, or attach semi-transparent meshes matching each shape, and check that shapes match what you expect.

#### Check your understanding

1. Why is the goal a trigger instead of a normal collider?
2. Two balls with the filters above touch. Why don't they collide?
3. Why is `applyLinearImpulse` correct where `position.z -= 0.01` is not?

#### Common misunderstandings

- "Collision shapes should match the mesh exactly." Simple shapes are faster and more stable; players can't tell.
- "Mass doesn't matter if gravity is the same for everything." It decides who moves whom in collisions.
- "Setting position is just a faster way to move." For dynamic bodies it bypasses the simulation.

#### Discussion question

You're building a bowling game. Which entities are static, kinematic, and dynamic? What shapes, masses, and materials would you start with, and which values would you tune by measurement rather than by feel?

#### Summary

Collision components give entities shapes; physics bodies make them simulated. Static, kinematic, and dynamic modes decide who moves an entity. Move dynamic bodies with impulses or velocities, filter pairs with groups and masks, and keep shapes simple. Units are SI, so real-world numbers check the scene's scale.

#### Sources

- [Apple: PhysicsBodyComponent](https://developer.apple.com/documentation/realitykit/physicsbodycomponent): Modes, mass, and materials.
- [Apple: CollisionComponent](https://developer.apple.com/documentation/realitykit/collisioncomponent): Shapes, modes, and filters.
- [Apple: CollisionEvents](https://developer.apple.com/documentation/realitykit/collisionevents): Contact events.

<a id="week-65"></a>
### Week 65 — Interaction: gestures, hit testing, and rays

**You will be able to:**
- Make entities respond to taps and drags with SwiftUI gestures targeted at entities.
- Convert a 2D touch or click into a 3D ray and intersect it with geometry.
- Drag an object along a plane without it jumping.
- Explain what an entity needs before it can receive input.

#### Why this topic matters

Users touch, click, and drag in 2D; the scene is 3D. Every interaction is a conversion between the two: which entity is under the finger, where on the floor did the user point, how far should a drag move an object. Get the conversion wrong and objects jump toward the camera or slide off at an angle. The math is Week 27's projection run in reverse, plus Week 37's ray intersection.

#### Key definitions

##### Entity-targeted gesture

A SwiftUI gesture modified with `.targetedToAnyEntity()` or `.targetedToEntity(_:)`. Its value includes the entity hit and the gesture's own value.

##### InputTargetComponent

Marks an entity as able to receive input. Together with a `CollisionComponent`, it lets targeted gestures find the entity.

##### Ray

An origin and a direction. `content.ray(through:in:to:)` turns a 2D point in the view into a ray in scene space.

##### Hit test

Finding the entities whose collision shapes a ray intersects. `content.hitTest(point:in:)` and `scene.raycast(origin:direction:)` return hits sorted by distance.

#### How the idea works

**Targeted gestures.** Attach a gesture to the `RealityView` and target it at entities: `SpatialTapGesture().targetedToAnyEntity()`. RealityKit casts a ray through the touch point and finds the nearest entity with both a `CollisionComponent` and an `InputTargetComponent`. No collision shape means no hit, which is the most common reason a tap does nothing.

**Rays.** A 2D point corresponds to a ray from the camera through the image plane: Week 27's projection, inverted. `ray(through:in:to: .scene)` gives the ray's origin and direction in scene space.

**Dragging on a plane.** A drag moves in 2D, but the object should stay on a surface. Intersect the ray with the plane: for a plane with normal `n` through point `p₀`, the ray `o + t·d` hits it at `t = dot(p₀ − o, n) / dot(d, n)` when the denominator is not zero. To avoid a jump at the start, record the offset between the hit point and the object's position when the drag begins, and keep that offset during the drag.

**On iOS 26 and macOS 26**, a `GestureComponent` attaches a SwiftUI gesture directly to an entity, so the entity carries its own interaction instead of the view routing gestures by name.

#### Worked example

```text
Camera at (0, 1, 0). A touch maps to the ray direction d = normalize(0, −0.5, −1) ≈ (0, −0.447, −0.894).
Floor plane: p₀ = (0, 0, 0), n = (0, 1, 0)

t = dot(p₀ − o, n) / dot(d, n) = (0 − 1) / −0.447 ≈ 2.236
hit = o + t·d ≈ (0, 1, 0) + 2.236 × (0, −0.447, −0.894) ≈ (0, 0, −2)

Drag start: object at (0.1, 0, −2), hit at (0, 0, −2) → offset (0.1, 0, 0)
Every drag update: object = newHit + offset → no jump at the start
If dot(d, n) ≈ 0, the ray is parallel to the floor: keep the last position
```

#### Swift example — Tap to select, drag along the floor

```swift
import RealityKit
import SwiftUI

enum Week65 {
    /// Ray–plane intersection (Week 37): returns nil when the ray is parallel or points away.
    static func intersect(origin: SIMD3<Float>, direction: SIMD3<Float>,
                          planePoint: SIMD3<Float>, planeNormal: SIMD3<Float>) -> SIMD3<Float>? {
        let denominator = dot(direction, planeNormal)
        guard abs(denominator) > 1e-5 else { return nil }
        let t = dot(planePoint - origin, planeNormal) / denominator
        guard t >= 0 else { return nil }
        return origin + t * direction
    }

    struct Board: View {
        @State private var selected: Entity?
        @State private var dragOffset: SIMD3<Float>?

        var body: some View {
            RealityView { content in
                for i in 0..<3 {
                    let piece = ModelEntity(mesh: .generateBox(size: 0.15),
                                            materials: [SimpleMaterial(color: .white, isMetallic: false)])
                    piece.position = [Float(i - 1) * 0.3, 0.075, -1.5]
                    piece.generateCollisionShapes(recursive: false)       // needed for hit testing
                    piece.components.set(InputTargetComponent())         // needed for targeted gestures
                    content.add(piece)
                }
            }
            .gesture(
                SpatialTapGesture()
                    .targetedToAnyEntity()
                    .onEnded { value in
                        selected = value.entity
                    }
            )
            .gesture(
                DragGesture()
                    .targetedToAnyEntity()
                    .onChanged { value in
                        guard let ray = value.ray(through: value.location, in: .local, to: .scene),
                              let hit = intersect(origin: ray.origin, direction: ray.direction,
                                                  planePoint: .zero, planeNormal: [0, 1, 0])
                        else { return }
                        let entity = value.entity
                        // Record the grab offset once, so the piece doesn't jump to the pointer.
                        let offset = dragOffset ?? (entity.position(relativeTo: nil) - hit)
                        dragOffset = offset
                        entity.setPosition(hit + offset, relativeTo: nil)
                    }
                    .onEnded { _ in
                        dragOffset = nil
                    }
            )
        }
    }
}
```

##### Walk through the program

Each piece gets collision shapes and an input target, the two requirements for targeted gestures. The tap gesture stores the entity hit. The drag gesture converts the current 2D location into a scene-space ray through the gesture value, which knows the view and camera, intersects it with the floor plane, and records the offset on the first change, so the piece moves with the pointer instead of snapping its center to it. Writing with `setPosition(_:relativeTo: nil)` keeps the result correct if pieces are later parented to a board entity (Week 56). The intersection function rejects rays parallel to the plane and hits behind the camera.

#### Pitfall — An entity that can't be hit

```swift
extension Week65 {
    @MainActor
    static func untappable() -> ModelEntity {
        // Avoid: visible but invisible to input. Without a CollisionComponent no ray can hit it,
        // and without an InputTargetComponent targeted gestures skip it.
        ModelEntity(mesh: .generateSphere(radius: 0.1),
                    materials: [SimpleMaterial(color: .blue, isMetallic: false)])
    }
}
```

When a tap does nothing, check these two components first, then check that the collision shape is where the mesh is (a shape generated before scaling a model, for instance, won't match).

#### Program structure

Mark interactive entities with both components, ideally through one factory so none are missed. Keep interaction state (selection, drag offset) in SwiftUI or a model; keep geometry in entities. Use plane intersection for drags on surfaces and hit tests for selection. Make drags relative to the grab point. Consider `GestureComponent` on iOS 26 and macOS 26 when entities should carry their own interaction.

#### Verify it

- Unit-test `intersect` with the worked example's numbers and with a parallel ray.
- Grab a piece near its edge and drag: it should keep the grab point under the pointer.
- Remove `InputTargetComponent` from one piece and confirm that taps pass through it.

#### Check your understanding

1. Which two components must an entity have for `targetedToAnyEntity()` to find it, and what does each contribute?
2. Using the worked example's camera, where does the ray with direction `normalize(0, −1, −1)` hit the floor?
3. Why record a drag offset instead of setting the entity's position to the hit point?

#### Common misunderstandings

- "A visible entity is tappable." Input uses collision shapes, not meshes.
- "Dragging in 3D needs a 3D input device." A ray and a plane turn 2D movement into constrained 3D movement.
- "Hit tests return one entity." They return every hit along the ray, nearest first.

#### Discussion question

How would you let users drag a piece onto the board's surface when the board is tilted 20°? What changes in the plane intersection, and in which space would you compute it?

#### Summary

Targeted SwiftUI gestures find entities that have collision shapes and input targets. A 2D point becomes a 3D ray; intersecting that ray with a plane turns drags into constrained movement. Keep the grab offset, write positions in world space, and check the two components first when input fails.

#### Sources

- [Apple: InputTargetComponent](https://developer.apple.com/documentation/realitykit/inputtargetcomponent): Making entities receive input.
- [Apple: targetedToAnyEntity()](https://developer.apple.com/documentation/swiftui/gesture/targetedtoanyentity%28%29): Entity-targeted gestures.
- [Apple: RealityViewCameraContent](https://developer.apple.com/documentation/realitykit/realityviewcameracontent): Rays, projection, and hit tests on iOS and macOS.

<a id="week-66"></a>
### Week 66 — AR on iPhone and iPad: tracking and anchors

**You will be able to:**
- Switch a `RealityView` to the device camera with world tracking.
- Place content on real surfaces with anchors, and explain what tracking does to coordinates.
- Request tracking capabilities with `SpatialTrackingSession` and handle unavailable ones.
- Design AR content around real-world scale, lighting, and failure.

#### Why this topic matters

AR turns the scene's units into the room's units: a 10 cm cube must look 10 cm wide on a real table. It also adds things you don't control: the camera permission, tracking quality, available surfaces, and the device's capabilities. Apps that assume tracking is perfect place objects in midair or under the floor; apps that ignore permissions show a black screen.

#### Key definitions

##### World tracking

The device estimates its own position and orientation in the room from camera images and motion sensors. The scene's origin is fixed where tracking started.

##### Anchor

An entity whose transform is kept attached to something in the real world: a detected plane, an image, an object, or a fixed world position. `AnchorEntity` places its children relative to that target.

##### SpatialTrackingSession

A RealityKit API (iOS 18 and later) that requests tracking capabilities such as planes and images, and reports those that are unavailable, so anchor transforms become available to your code.

##### Plane anchor

An anchor that attaches to a detected horizontal or vertical surface, optionally filtered by classification (table, floor, wall) and minimum size.

#### How the idea works

On iPhone and iPad, setting `content.camera = .spatialTracking` makes `RealityView` show the camera feed and run world tracking. The scene's coordinate system now corresponds to the room: meters are real meters, +Y is up against gravity, and the origin is where the session started. The app needs a camera usage description in its Info.plist, and the user may deny access.

Content placed directly in the scene stays at fixed coordinates in the room. Content placed under an `AnchorEntity(.plane(.horizontal, classification: .table, minimumBounds: [0.3, 0.3]))` appears when a suitable surface is detected and follows the surface as the estimate improves. Until then, its children aren't shown, so design the waiting state ("Move your iPhone to find a table").

By default, anchors position content but don't expose their transforms to your code. Running a `SpatialTrackingSession` configured for planes, images, or objects makes the anchors' transforms available, so you can read where a table is, and its `run` result tells you which capabilities the device or the user's settings can't provide.

Real-world content raises the bar on Week 61's topics: lighting should match the room (a fixed studio HDR looks wrong in a dim kitchen, so test in both bright and dim rooms), grounding shadows make objects sit on surfaces, and scale errors are obvious.

On iOS 27, ARKit's object tracking comes to iPhone and iPad using the same reference objects as visionOS, and anchors can target trained objects. Treat new tracking types as capabilities that may be unavailable, like the rest.

#### Worked example

```text
Session starts with the phone held 1.4 m above the floor.
World origin = the phone's starting pose; the floor is at y ≈ −1.4.

A plane anchor for a table is found at y ≈ −0.65 (75 cm tall table).
A 10 cm cube as the anchor's child at (0, 0.05, 0) sits on the tabletop:
  its world center ≈ (x, −0.60, z), its bottom ≈ −0.65 = the table surface

Before detection: the cube isn't shown. Tracking limited (dark room, fast motion):
  anchors may drift; show guidance instead of pretending.
```

#### Swift example — Place a model on a table

```swift
import RealityKit
import SwiftUI

enum Week66 {
    #if os(iOS)
    struct TableAR: View {
        @State private var unavailable: String?

        var body: some View {
            RealityView { content in
                // The device camera with world tracking: scene meters are room meters.
                content.camera = .spatialTracking

                // Ask for plane tracking so anchor transforms are available to code;
                // the result lists what this device or the user's settings can't provide.
                let session = SpatialTrackingSession()
                let configuration = SpatialTrackingSession.Configuration(tracking: [.plane])
                if let missing = await session.run(configuration) {
                    unavailable = "Plane tracking unavailable: \(missing)"
                }

                // Content appears once a table at least 30 × 30 cm is detected.
                let table = AnchorEntity(.plane(.horizontal, classification: .table, minimumBounds: [0.3, 0.3]))
                let cube = ModelEntity(mesh: .generateBox(size: 0.1),
                                       materials: [SimpleMaterial(color: .orange, isMetallic: false)])
                cube.position = [0, 0.05, 0]                           // half its height: rests on the surface
                cube.components.set(GroundingShadowComponent(castsShadow: true))
                table.addChild(cube)
                content.add(table)
            }
            .overlay(alignment: .bottom) {
                Text(unavailable ?? "Point your iPhone at a table")
                    .padding()
                    .background(.thinMaterial, in: .capsule)
            }
        }
    }
    #endif
}
```

##### Walk through the program

The `#if os(iOS)` guard matters: `.spatialTracking`, plane anchoring, and `SpatialTrackingSession` exist on iPhone and iPad, not on macOS. Setting the camera mode starts world tracking. The session requests plane tracking and reports missing capabilities instead of failing silently; production code would keep the session in a model so it can be stopped. The anchor targets a horizontal table at least 30 cm on each side, and the cube is raised by half its height so its base sits on the surface. A grounding shadow visually attaches it to the real table. The overlay shows guidance until the user finds a surface, or explains why tracking can't run.

#### Pitfall — Fixed coordinates for real-world content

```swift
extension Week66 {
    #if os(iOS)
    @MainActor
    static func floatingCube(in content: RealityViewCameraContent) {
        let cube = ModelEntity(mesh: .generateBox(size: 0.1))
        // Avoid: one meter in front of wherever the session happened to start. On a table, in midair,
        // or inside a wall, depending on how the user held the phone.
        cube.position = [0, 0, -1]
        content.add(cube)
    }
    #endif
}
```

Anchor real-world content to what it relates to: a plane, an image, an object. Use fixed world positions only for content that is meant to float.

#### Program structure

Guard AR code with `#if os(iOS)` and provide a non-AR fallback (a virtual camera with orbit controls, Week 57) for macOS and for users who deny camera access. Add the camera usage description. Keep the tracking session in a model so it can be stopped. Design for the waiting state and for limited tracking, and use real-world units throughout.

#### Verify it

- Run on a device (the simulator has no camera tracking): place the cube on a table and measure it with a ruler.
- Deny camera access in Settings and confirm the app explains what happened.
- Walk around the table and check that the cube stays attached to the surface.

#### Check your understanding

1. Why does the cube's position under the anchor use y = 0.05 instead of 0?
2. What does `SpatialTrackingSession` add when anchors already place content without it?
3. Why does a cube at a fixed scene position end up in a different place each time the app starts?

#### Common misunderstandings

- "AR works in the simulator." Camera tracking needs a device.
- "The scene origin is the floor." It is where tracking started.
- "Anchored content is always visible." It appears only after the target is detected, and it can drift when tracking is limited.

#### Discussion question

A furniture app lets users place a sofa in their living room. List the failure states (permission denied, no floor found, poor light, sofa larger than the room) and the UI for each, and decide which of them should block placement.

#### Summary

On iPhone and iPad, `.spatialTracking` turns scene meters into room meters. Anchor content to planes, images, or objects; request capabilities with `SpatialTrackingSession` and handle missing ones. Guard AR code by platform, provide a non-AR fallback, and design for waiting, limited tracking, and denial.

#### Sources

- [Apple: AnchorEntity](https://developer.apple.com/documentation/realitykit/anchorentity): Anchoring to planes, images, objects, and world positions.
- [Apple: SpatialTrackingSession](https://developer.apple.com/documentation/realitykit/spatialtrackingsession): Requesting tracking capabilities.
- [Apple: What's new in visionOS 27 (WWDC26)](https://developer.apple.com/wwdc26/guides/visionos/): Object tracking shared between visionOS and iOS.

<a id="week-67"></a>
### Week 67 — Performance: instancing, level of detail, and profiling

**You will be able to:**
- Explain where a RealityKit frame's time goes: systems, physics, animation, and rendering.
- Draw thousands of copies of a mesh with `MeshInstancesComponent`.
- Reduce distant detail with `LevelOfDetailComponent` on iOS 27 and macOS 27.
- Profile a scene with Instruments and decide from evidence (Week 35).

#### Why this topic matters

A scene that runs well with ten objects can collapse with a thousand. The costs hide in different places: per-entity overhead in systems, draw calls in rendering, triangles on distant objects nobody can see, and physics pairs. Week 35's rule applies unchanged: measure first, change one thing, measure again.

#### Key definitions

##### Frame budget

The time per frame: 16.7 ms at 60 Hz, 8.3 ms at 120 Hz. Systems, physics, animation, and rendering all share it.

##### Draw call

One request to the GPU to draw a mesh with a material. Each separate entity with a model typically costs at least one; many small draw calls are often slower than a few large ones.

##### Instancing

Drawing one mesh many times in a single draw, with a transform per instance. `MeshInstancesComponent` (iOS 26, macOS 26) provides it with transforms in a `LowLevelInstanceData` buffer.

##### Level of detail (LOD)

Swapping a model for simpler versions as it gets smaller on screen. `LevelOfDetailComponent` (iOS 27, macOS 27) switches between levels by camera distance, screen area, or resolution.

#### How the idea works

Each entity costs something even when idle: a transform to propagate, components for systems to visit, a draw call if it has a model. A field of 5,000 grass tufts as 5,000 `ModelEntity`s pays all of that 5,000 times. As instances of one entity, it pays it once and uploads 5,000 matrices.

Distant objects cover few pixels but may still have thousands of triangles. Level of detail trades triangles for distance: the full mesh up close, a simpler mesh farther away, and nothing or an impostor beyond that. The switch points should be tuned on the target device.

Profiling tells you which cost dominates. Instruments' RealityKit Trace template shows frame time split into CPU work (systems, animation, physics) and GPU work, plus counts of entities, draw calls, and triangles. Xcode's Metal tools capture a frame's draws. If the CPU is the bottleneck, reduce entities and per-frame work; if the GPU is, reduce draw calls, triangles, overdraw (transparent layers), and expensive materials.

#### Worked example

```text
Grass: 5,000 tufts, 200 triangles each

As entities:   5,000 entities → ~5,000 draw calls, 1,000,000 triangles
As instances:  1 entity       → ~1 draw call,      1,000,000 triangles, 5,000 × 64 B = 320 KB of matrices

With LOD (distance thresholds 5 m and 15 m):
  level 0 (≤ 5 m, 200 tris): 400 tufts  →  80,000
  level 1 (≤ 15 m, 40 tris): 1,600      →  64,000
  level 2 (> 15 m, 8 tris):  3,000      →  24,000
  total ≈ 168,000 triangles, a sixth of the original

Measure each step: the numbers above are estimates; the device decides.
```

#### Swift example — Instanced grass

```swift
import RealityKit
import simd

enum Week67 {
    /// One entity, one mesh, thousands of instances (iOS 26 / macOS 26).
    @available(iOS 26.0, macOS 26.0, *)
    @MainActor
    static func makeGrass(count: Int, area: Float) throws -> Entity {
        let blade = MeshResource.generateBox(width: 0.02, height: 0.15, depth: 0.002)
        let instances = try LowLevelInstanceData(instanceCount: count)

        instances.withMutableTransforms { transforms in
            var generator = SystemRandomNumberGenerator()
            for i in 0..<count {
                let x = Float.random(in: -area / 2...area / 2, using: &generator)
                let z = Float.random(in: -area / 2...area / 2, using: &generator)
                let yaw = Float.random(in: 0..<(2 * .pi), using: &generator)
                let scale = Float.random(in: 0.7...1.3, using: &generator)
                let transform = Transform(scale: [1, scale, 1],
                                          rotation: simd_quatf(angle: yaw, axis: [0, 1, 0]),
                                          translation: [x, 0.075 * scale, z])
                transforms[i] = transform.matrix
            }
        }

        let grass = Entity()
        grass.components.set(ModelComponent(mesh: blade,
                                            materials: [SimpleMaterial(color: .green, isMetallic: false)]))
        grass.components.set(try MeshInstancesComponent(mesh: blade, instances: instances))
        return grass
    }

    /// Three detail levels chosen by camera distance (iOS 27 / macOS 27).
    @available(iOS 27.0, macOS 27.0, *)
    @MainActor
    static func addDetailLevels(to tree: Entity, high: Entity, medium: Entity, low: Entity) {
        LevelOfDetailComponent.addByCameraDistance(to: tree, levels: [
            (entities: [high], maxDistance: 5),
            (entities: [medium], maxDistance: 15),
            (entities: [low], maxDistance: .infinity),
        ])
    }
}
```

##### Walk through the program

`makeGrass` creates one blade mesh and a `LowLevelInstanceData` buffer with one 4×4 matrix per instance. The transforms are written once, in place, through `withMutableTransforms`; each blade gets a random position, rotation about Y, and height, with Y offset so it stands on the ground. The entity carries a model component for the material and a `MeshInstancesComponent` that tells the renderer to draw the mesh once per matrix. `addDetailLevels` uses the iOS 27 convenience that installs a `LevelOfDetailComponent` choosing among three child entities by distance from the camera; the thresholds are starting points to tune on the device.

#### Pitfall — One entity per tiny object

```swift
extension Week67 {
    @MainActor
    static func grassAsEntities(count: Int, area: Float) -> Entity {
        let root = Entity()
        let blade = MeshResource.generateBox(width: 0.02, height: 0.15, depth: 0.002)
        let material = SimpleMaterial(color: .green, isMetallic: false)
        for _ in 0..<count {
            // Avoid for thousands of identical objects: each one is an entity to update and a draw call.
            let entity = ModelEntity(mesh: blade, materials: [material])
            entity.position = [Float.random(in: -area / 2...area / 2), 0.075, Float.random(in: -area / 2...area / 2)]
            root.addChild(entity)
        }
        return root
    }
}
```

Sharing the mesh and material (as this code does) saves memory but not per-entity or per-draw costs. Use instancing when objects are identical apart from their transforms; keep entities when each one needs its own behavior, physics, or interaction.

#### Program structure

Profile before optimizing, on the slowest device you support, and record frame time, draw calls, and triangle counts with each change. Use instancing for many identical static objects, level of detail for detailed models seen at a distance, and simpler materials for small objects. Keep per-frame systems proportional to the entities that need them (Week 58), and keep physics pairs down with filters (Week 64).

#### Verify it

- Compare frame time and draw calls for 5,000 blades as entities and as instances in the RealityKit Trace template.
- Move the camera away from an LOD model and log or display which level is active.
- Find the instance count at which your target device drops below its frame rate, and record it.

#### Check your understanding

1. Why does instancing reduce CPU time as well as draw calls?
2. In the worked example, why does LOD reduce triangles by so much even though most tufts are still drawn?
3. Your profile shows the GPU is idle half of every frame and the frame rate is still low. Where do you look first?

#### Common misunderstandings

- "Sharing a mesh resource is instancing." It saves memory; each entity is still drawn and updated separately.
- "Fewer triangles always helps." If the CPU is the bottleneck, triangle counts don't matter.
- "Performance work can wait until the end." Architecture (entities versus instances) is hard to change late.

#### Discussion question

A city scene has 2,000 buildings, 500 animated cars, and 50 interactive characters. Which would you instance, which would get LOD, and which stay individual entities? What would you measure to confirm each decision?

#### Summary

Every entity costs update time and usually a draw call. Instance identical objects, reduce distant detail with LOD, and keep systems and physics proportional to what needs them. Profile with Instruments on real devices, and change one thing at a time.

#### Sources

- [Apple: MeshInstancesComponent](https://developer.apple.com/documentation/realitykit/meshinstancescomponent): Instanced drawing with per-instance transforms.
- [Apple: Improving the performance of a RealityKit app](https://developer.apple.com/documentation/realitykit/improving-the-performance-of-a-realitykit-app): Profiling RealityKit apps with Instruments.
- [Apple: What's new in RealityKit (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/287/): Mesh instances and other RealityKit 26 additions.

<a id="week-68"></a>
### Week 68 — Navigation meshes and agents: RealityKit 27

**You will be able to:**
- Build a navigation mesh from walkable geometry and explain what its configuration controls.
- Compute a path for an agent and move the agent along it.
- Relate navigation meshes to Week 37's spatial structures and to A* search.
- Survey RealityKit 27's other additions and decide which to adopt.

#### Why this topic matters

Characters that walk somewhere need to know how to get there without walking through walls or off ledges. Before iOS 27, that meant writing pathfinding yourself or bringing in a library. RealityKit 27 includes navigation meshes, the standard technique in game engines. Knowing how they work lets you configure them correctly instead of tuning numbers until the character stops getting stuck.

#### Key definitions

##### Navigation mesh (navmesh)

A set of convex polygons covering the surfaces an agent can stand on. Paths are searched over the polygon graph, then smoothed into straight segments.

##### Agent configuration

Character height, radius, maximum climb, and maximum slope. The navmesh is shrunk by the radius so paths keep the agent's body clear of walls, and steps higher than the climb are excluded.

##### Off-mesh connection

A link between two points that aren't connected by walkable surface, such as a jump or a ladder.

##### NavigationController

The iOS 27 / macOS 27 API that plans paths for an entity carrying a `NavigationComponent`, over navigation meshes in its scene.

#### How the idea works

Building a navmesh starts from geometry: the floor, ramps, and obstacles. The geometry is rasterized into cells (`cellSize` horizontally, `cellHeight` vertically), walkable cells are kept according to slope and climb limits, the walkable area is eroded by the agent's radius, and the remaining regions are turned into convex polygons. Smaller cells give more accurate meshes and take longer to build; that trade-off is the same as a grid's resolution in Week 37.

Pathfinding runs A* over the polygons: each polygon is a node, shared edges are connections, and the cost is distance, optionally weighted by area costs (mud is expensive, roads are cheap). The result is a corridor of polygons, smoothed into a short list of points. Because there are far fewer polygons than grid cells, searches are fast enough for many agents.

In RealityKit 27, you build a `NavigationMeshResource` from a mesh or triangles with a configuration, attach it to the level with a `NavigationMeshComponent`, give each agent a `NavigationComponent`, and ask a `NavigationController` for a path. `computePath(to:)` is `async` and returns path nodes; moving along them is your job, as a system or chained animations (Week 63). Physics agents can use `CharacterControllerComponent` to follow the path while respecting collisions.

**Other RealityKit 27 additions** in the current SDK, worth knowing about before you need them: cloth simulation (`ClothBodyComponent`, in the RealityFoundationCloth module), Gaussian splat rendering (`GaussianSplatComponent`), baked lightmaps (`LightmapComponent`, Week 61), level of detail (Week 67), mesh deformers, render layers, bloom and tone mapping components, and a `BehaviorTreeComponent` for AI. Most are new this year: check availability, test on your slowest device, and keep a fallback.

#### Worked example

```text
Floor 10 × 10 m with a 2 × 4 m crate in the middle. Agent radius 0.3 m, height 1.8 m.

Walkable area: floor minus the crate, eroded by 0.3 m:
  the crate's no-go zone becomes 2.6 × 4.6 m; the floor's edges shrink by 0.3 m.

Path from (−4, 0, 0) to (4, 0, 0):
  a straight line would cross the crate
  the path goes around a corner of the eroded zone: 3 nodes, start → corner → goal
  the agent's center passes 0.3 m from the crate, so its body just clears it

Agent radius 0.6 m instead: a 1 m gap between the crate and a wall (minus 2 × 0.6) closes.
```

#### Swift example — Walk to a target

```swift
import RealityKit

enum Week68 {
    @available(iOS 27.0, macOS 27.0, *)
    @MainActor
    static func makeLevel(floor: ModelEntity) throws {
        // Agent dimensions in meters, slope in degrees: what the walkable area is eroded and filtered by.
        let configuration = NavigationMeshResource.Configuration(
            cellSize: 0.1, cellHeight: 0.05, walkableSlopeAngle: 40,
            characterHeight: 1.8, walkableClimb: 0.3, characterRadius: 0.3
        )
        guard let mesh = floor.model?.mesh else { return }
        let navigationMesh = try NavigationMeshResource(mesh: mesh, configuration: configuration)
        floor.components.set(NavigationMeshComponent(navigationMeshes: [navigationMesh]))
    }

    @available(iOS 27.0, macOS 27.0, *)
    @MainActor
    static func walk(_ agent: Entity, to target: SIMD3<Float>, speed: Float = 1.2) async throws {
        agent.components.set(NavigationComponent())
        let controller = try NavigationController(entity: agent)
        guard let path = await controller.computePath(to: target), !path.isEmpty else { return }

        // Walk the path segment by segment, at a constant speed (distance / speed = duration).
        for node in path {
            try Task.checkCancellation()
            let from = agent.position(relativeTo: nil)
            let distance = simd_distance(from, node.position)
            guard distance > 0.01 else { continue }
            var transform = agent.transform
            transform.translation = node.position
            agent.move(to: transform, relativeTo: nil, duration: TimeInterval(distance / speed), timingFunction: .linear)
            try await Task.sleep(for: .seconds(Double(distance / speed)))
        }
    }
}
```

##### Walk through the program

`makeLevel` builds a navigation mesh from the floor's own mesh with the agent's dimensions and attaches it to the floor. In a real level, you would build it from a dedicated, simplified walkable mesh rather than the render mesh. `walk` gives the agent a `NavigationComponent`, asks a controller for a path, and moves along each node at constant speed. The duration of each segment is its length divided by speed, so the agent doesn't speed up on long segments. Checking cancellation lets a new tap cancel the walk in progress (Week 50). Sleeping for each segment's duration is a simple way to chain moves; a system that advances along the path with `deltaTime` (Week 58) is more precise and handles pausing.

#### Pitfall — Ignoring the agent's size

```swift
extension Week68 {
    @available(iOS 27.0, macOS 27.0, *)
    static func pointAgent() -> NavigationMeshResource.Configuration {
        // Avoid: a zero radius builds a navmesh that touches every wall. Paths hug corners,
        // and an agent with a real body clips into walls or gets stuck in gaps it can't fit through.
        NavigationMeshResource.Configuration(
            cellSize: 0.1, cellHeight: 0.05, walkableSlopeAngle: 40,
            characterHeight: 1.8, walkableClimb: 0.3, characterRadius: 0
        )
    }
}
```

Build one navmesh per agent size class (person, vehicle), with each class's real radius and height.

#### Program structure

Build navmeshes from simplified walkable geometry, once, at load time or offline, not every frame. Use one configuration per agent size. Plan paths asynchronously and move along them in a system or cancellable task. Recompute paths when the goal or the level changes, not every frame. Treat the other RealityKit 27 features as opt-in: adopt them behind availability checks with a fallback for earlier systems.

#### Verify it

- Draw the path nodes as small spheres and check that they keep the agent's radius from walls.
- Narrow a gap below twice the agent's radius and confirm that no path goes through it.
- Time navmesh builds at cell sizes 0.2, 0.1, and 0.05 m and choose the largest that keeps paths correct.

#### Check your understanding

1. Why is the walkable area eroded by the agent's radius, and what goes wrong without it?
2. Why does A* over navmesh polygons need far fewer nodes than A* over a grid of the same area?
3. Why does `walk` compute each segment's duration from its length?

#### Common misunderstandings

- "Pathfinding finds the shortest path through the geometry." It finds one through the navmesh, which depends on the configuration.
- "A navmesh should be built from the render mesh." Render meshes are detailed; walkable geometry should be simple.
- "Paths should be recomputed every frame." Recompute when the goal or the world changes.

#### Discussion question

You're adding enemies that chase the player through a level with doors that open and close. How do you keep their paths valid as doors change? Compare rebuilding the navmesh, marking areas with costs or flags, and off-mesh connections.

#### Summary

Navigation meshes cover walkable space with convex polygons, eroded by the agent's size; A* over them finds paths quickly. RealityKit 27 builds navmeshes, plans paths asynchronously, and leaves movement to you. Its other additions (cloth, Gaussian splats, lightmaps, LOD, behavior trees) are worth adopting behind availability checks, after testing on your slowest device.

#### Sources

- [Apple: Explore advances in RealityKit (WWDC26)](https://developer.apple.com/videos/play/wwdc2026/279/): Navigation meshes, cloth, lightmaps, level of detail, and Gaussian splats.
- [Apple: What's new in visionOS 27 (WWDC26)](https://developer.apple.com/wwdc26/guides/visionos/): Platform overview including RealityKit features shared with iOS and macOS.
- [Apple: RealityKit updates](https://developer.apple.com/documentation/updates/realitykit): The current list of RealityKit API changes.

<a id="reference-catalog"></a>
## References

Original entries checked 2026-10-28; entries added in this edition checked 2026-11-26 by web retrieval. No reference text is bundled. Lessons, code, exercises, and diagrams are independently authored. Links to moving upstream branches should be pinned to the revision you study when reproducibility matters.

#### Swift language and evolution

- [Swift language: Memory Safety](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/MemorySafety.md): Access conflicts and exclusivity. Weeks 05, 08, 09.
- [Swift language: Automatic Reference Counting](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/AutomaticReferenceCounting.md): Ownership graphs, weak and unowned references, closure cycles. Weeks 02, 04.
- [Swift language: Closures](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Closures.md): Capture semantics and escaping closures. Week 02.
- [Swift language: Structures and Classes](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/ClassesAndStructures.md): Value and reference types. Weeks 01, 02.
- [Swift language: Opaque and Boxed Protocol Types](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/OpaqueTypes.md): `some` versus `any`. Week 03. *(added)*
- [Swift language: Concurrency](https://raw.githubusercontent.com/swiftlang/swift-book/main/TSPL.docc/LanguageGuide/Concurrency.md): Tasks, actors, Sendable. Weeks 13, 15, 38.
- [SE-0335: Introduce existential any](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0335-existential-any.md): Explicit existential syntax; universal requirement gated behind `ExistentialAny`. Week 03. *(added)*
- [SE-0352: Implicitly Opened Existentials](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0352-implicit-open-existentials.md): Passing `any P` to generic parameters; Swift 5.7. Week 03. *(added)*
- [SE-0377: borrowing and consuming parameter modifiers](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0377-parameter-ownership-modifiers.md): Parameter ownership conventions; Swift 5.9. Week 05. *(added)*
- [SE-0366: consume operator](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0366-move-function.md): Ending a binding's lifetime; Swift 5.9. Week 05. *(added)*
- [SE-0390: Noncopyable structs and enums](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0390-noncopyable-structs-and-enums.md): Noncopyable ownership, `deinit`, `discard self`. Weeks 05, 06.
- [SE-0107: UnsafeRawPointer API](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0107-unsaferawpointer.md): Memory binding, initialization states, strict aliasing. Week 08. *(added)*
- [SE-0447: Span](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0447-span-access-shared-contiguous-storage.md): Owner and view lifetimes. Weeks 07, 09.
- [SE-0453: InlineArray](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0453-vector.md): Fixed-size inline storage; historic filename says vector. Week 07.
- Concurrency proposals [SE-0300](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0300-continuation.md), [SE-0302](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0302-concurrent-value-and-concurrent-closures.md), [SE-0304](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0304-structured-concurrency.md), [SE-0306](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0306-actors.md), [SE-0314](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0314-async-stream.md), [SE-0317](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0317-async-let.md), [SE-0461](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0461-async-function-isolation.md). Weeks 13, 15.

#### Swift compiler

- [SIL documentation](https://raw.githubusercontent.com/swiftlang/swift/main/docs/SIL/SIL.md): Ownership and dispatch instructions. Weeks 03, 18, 40.
- [Optimization Tips](https://raw.githubusercontent.com/swiftlang/swift/main/docs/OptimizationTips.rst): Dispatch, `final`, whole-module optimization, specialization, copy-on-write. Weeks 03, 04. *(added)*
- [Type Layout](https://raw.githubusercontent.com/swiftlang/swift/main/docs/ABI/TypeLayout.rst): Struct layout, size versus stride. Weeks 01, 31. *(added)*
- [Library Evolution](https://raw.githubusercontent.com/swiftlang/swift/main/docs/LibraryEvolution.rst): Resilience, `@frozen`, `@inlinable`. Week 18. *(added)*

#### Platform and systems

- [Linux man-pages: read(2)](https://man7.org/linux/man-pages/man2/read.2.html): Short counts, EOF, errno. Weeks 06, 10, 12.
- [Linux man-pages: close(2)](https://man7.org/linux/man-pages/man2/close.2.html): Close errors and why not to retry after `EINTR` on Linux. Week 06. *(added)*
- [Linux man-pages: stat(2)](https://man7.org/linux/man-pages/man2/stat.2.html): `stat`, `lstat`, `fstat`. Week 11. *(added)*
- [Linux man-pages: mmap(2)](https://man7.org/linux/man-pages/man2/mmap.2.html): Mapping lifetime, flags, truncation. Week 12.
- [Linux man-pages: posix_spawn(3)](https://man7.org/linux/man-pages/man3/posix_spawn.3.html): Spawning child processes. Week 13. *(added)*
- [Linux man-pages: poll(2)](https://man7.org/linux/man-pages/man2/poll.2.html): Readiness events. Week 15.
- [RFC 9112: HTTP/1.1](https://www.rfc-editor.org/rfc/rfc9112): Message framing, body length, request smuggling. Week 14. *(added)*
- [Swift System upstream](https://github.com/apple/swift-system): Typed system-call wrappers. Weeks 10, 11.
- [Swift Subprocess upstream](https://github.com/swiftlang/swift-subprocess): Process management. Week 13.
- [SwiftNIO upstream](https://github.com/apple/swift-nio): Event loops and channel pipelines. Weeks 14, 15.

#### Interoperability and Embedded

- [Swift: Mixing Swift and C++](https://www.swift.org/documentation/cxx-interop/): Supported types and lifetime constraints. Weeks 16, 17.
- [Swift: mixed-language build setup](https://www.swift.org/documentation/cxx-interop/project-build-setup/): SwiftPM C++ interop mode. Week 17.
- [Embedded Swift documentation](https://docs.swift.org/latest/documentation/embeddedswift/): Supported subset and targets. Weeks 19, 40.
- [Embedded Swift upstream examples](https://github.com/swiftlang/swift-embedded-examples): Board-specific examples; pin a commit. Week 19.

#### WebAssembly and browsers

- [WebAssembly core specification](https://webassembly.github.io/spec/core/): Structure, validation, execution, text format. Weeks 20, 24.
- [Swift SDKs for WebAssembly: getting started](https://www.swift.org/documentation/articles/wasm-getting-started.html): Installing and using the Wasm SDK. Weeks 20, 21, 23, 25, 38, 39.
- [WASI](https://wasi.dev/): WebAssembly System Interface overview and preview versions. Week 21. *(added)*
- [MDN: WebAssembly.Memory](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/Memory): Memory growth detaches old buffers. Week 22. *(added)*
- [MDN: WebAssembly.instantiateStreaming()](https://developer.mozilla.org/en-US/docs/WebAssembly/JavaScript_interface/instantiateStreaming_static): `application/wasm` requirement. Week 25. *(added)*
- [JavaScriptKit upstream README](https://raw.githubusercontent.com/swiftwasm/JavaScriptKit/main/README.md): Swift–JavaScript bridge; BridgeJS labeled experimental. Weeks 22, 24.

#### Graphics and GPU

- [Fabian Giesen: Triangle rasterization in practice](https://fgiesen.wordpress.com/2013/02/08/triangle-rasterization-in-practice/): Edge functions and the top-left rule. Weeks 26–29, 33, 36, 37.
- [Physically Based Rendering (3rd ed.): Ray–Bounds Intersections](https://pbr-book.org/3ed-2018/Shapes/Basic_Shape_Interface): The slab method. Week 37. *(added)*
- [Glenn Fiedler: Fix Your Timestep!](https://gafferongames.com/post/fix_your_timestep/): Fixed-timestep accumulator. Week 23. *(added)*
- [Apple Metal documentation](https://developer.apple.com/documentation/metal): API entry point. Weeks 26, 27, 29–36.
- [Apple: Performing calculations on a GPU](https://developer.apple.com/documentation/metal/performing-calculations-on-a-gpu): Compute walkthrough. Weeks 30, 32, 35.
- [Apple: Synchronizing CPU and GPU work](https://developer.apple.com/documentation/metal/synchronizing-cpu-and-gpu-work): Multiple resource instances to avoid stalls. Week 34. *(added)*

#### SwiftUI

- [Apple: SwiftUI documentation](https://developer.apple.com/documentation/swiftui): API reference for every view, modifier, and protocol in Phase X. Weeks 41–55.
- [Apple: Demystify SwiftUI (WWDC21)](https://developer.apple.com/videos/play/wwdc2021/10022/): Identity, lifetime, and dependencies. Weeks 41, 42, 44.
- [Apple: Demystify SwiftUI performance (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10160/): Dependencies, body cost, and identity in lists. Weeks 44, 48.
- [Apple: Compose custom layouts with SwiftUI (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10056/): `Layout`, `AnyLayout`, and `ViewThatFits`. Weeks 45, 46.
- [SE-0395: Observation](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0395-observability.md): The `@Observable` macro and tracking. Week 43.
- [SE-0475: Transactional observation of values](https://raw.githubusercontent.com/swiftlang/swift-evolution/main/proposals/0475-observed.md): The `Observations` sequence. Week 43.
- [Apple: Image and graphics best practices (WWDC18)](https://developer.apple.com/videos/play/wwdc2018/219/): Decoded image memory and downsampling. Week 51.
- [Apple: AVPlayer](https://developer.apple.com/documentation/avfoundation/avplayer): Playback state and time observation. Week 52.
- [Apple: Explore SwiftUI animation (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10156/): Transactions and interpolation. Week 53.
- [Apple: The SwiftUI cookbook for navigation (WWDC22)](https://developer.apple.com/videos/play/wwdc2022/10054/): Value-based navigation. Week 55.

#### RealityKit

- [Apple: RealityKit documentation](https://developer.apple.com/documentation/realitykit): API reference for every entity, component, and system in Phase XI. Weeks 56–68.
- [Apple: Understanding the RealityKit modular architecture](https://developer.apple.com/documentation/visionos/understanding-the-realitykit-modular-architecture): Entities, components, and systems. Week 58.
- [Apple: Build spatial experiences with RealityKit (WWDC23)](https://developer.apple.com/videos/play/wwdc2023/10080/): `RealityView`, components, and systems. Weeks 57, 58.
- [Apple: Better together: SwiftUI and RealityKit (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/274/): Observable entities, animation, and state flow. Weeks 57, 59.
- [Apple: What's new in RealityKit (WWDC25)](https://developer.apple.com/videos/play/wwdc2025/287/): Mesh instances and other RealityKit 26 additions. Week 67.
- [Apple: Build a spatial drawing app with RealityKit (WWDC24)](https://developer.apple.com/videos/play/wwdc2024/10104/): `LowLevelMesh` and GPU-written geometry. Week 62.
- [Apple: Explore advances in RealityKit (WWDC26)](https://developer.apple.com/videos/play/wwdc2026/279/): Navigation meshes, cloth, lightmaps, level of detail, and Gaussian splats. Weeks 61, 67, 68.
- [Apple: Loading entities from a file](https://developer.apple.com/documentation/realitykit/loading-entities-from-a-file): Asynchronous loading of USD content. Week 60.
- [Apple: Improving the performance of a RealityKit app](https://developer.apple.com/documentation/realitykit/improving-the-performance-of-a-realitykit-app): Profiling with Instruments. Week 67.
- [Apple: Reality Composer Pro](https://developer.apple.com/documentation/realitycomposerpro): Authoring scenes, materials, and components. Weeks 60, 61.

#### Verification cautions

The Swift book's rendered pages returned JavaScript shells, so their upstream Markdown sources were inspected instead. The SIL documentation lives at `docs/SIL/SIL.md`, not the older `docs/SIL.rst` path. Swift System's reachable upstream is `apple/swift-system`. An Open Group `read` reference returned 403, so it is not labeled content-verified; the maintainer-authored Linux manual is used with OS-specific cautions.

Apple Metal pages, including the newly added synchronization article, were reachable, but their article bodies are rendered by JavaScript and were not extracted; the synchronization entry's description is taken from the page's summary. Read them in a browser or the local SDK. A Metal Shading Language PDF was too large to retrieve and is not relied on as content-verified; type sizes stated in Week 31 should be confirmed against it.

The official Embedded overview and release announcements can differ in maturity phrasing. Use the selected board example and exact toolchain requirements as the executable contract. New Swift 6.4 types such as UniqueArray, UniqueBox, Ref, MutableRef, and newer span variants remain exploration topics until their installed APIs are compiled.

Code examples in this edition were derived by hand and were **not compiled** while the edition was prepared, because no Swift toolchain was available in the editing environment. Compile each example with the course toolchain, and replace "expected" comments with observed output, before treating them as verified.

Phase X (Weeks 41–55) was added on 2026-12-05. Unlike the earlier lectures, its Swift code was compiled with the course toolchain against the iOS and macOS SDKs before publication; it was not run on devices, so behavior described as observed should still be checked on yours. Statements about SwiftUI's internal mechanisms follow Apple's published model (WWDC sessions and documentation) and are labeled as such; SwiftUI's private implementation is not a contract.

Phase XI (Weeks 56–68) was added on 2026-12-09. Its Swift code was type-checked with the course toolchain against the iOS 27.2 and macOS 27.2 SDKs (Swift 6 language mode, deployment targets iOS 18 and macOS 15) before publication; it was not run on devices, and AR code needs a physical iPhone or iPad. APIs introduced in iOS 26 / macOS 26 and iOS 27 / macOS 27 are marked with `@available`; the RealityKit 27 features in Week 68 are new and should be tested on your slowest supported device. Statements about RealityKit's renderer and scheduling follow Apple's documentation and WWDC sessions; its implementation is private.
