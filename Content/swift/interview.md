# Swift Interview Guide

Questions you are likely to be asked in Swift interviews, from screening calls to senior iOS and systems rounds, with model answers. Targets **Swift 6.4** in the Swift 6 language mode, and **iOS 27** where platform APIs come up.

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, write the code in a scratch package and run it, or its tests, before reading the solution.

A good spoken answer has three parts: the one-sentence definition, *why* Swift does it that way, and a short example or trade-off. The **Cheat Sheet** track has the longer explanations behind most answers.

## Contents

- [Part I — Core language](#part-i-core-language) (§1–8)
- [Part II — Types, protocols and generics](#part-ii-types-protocols-and-generics) (§9–14)
- [Part III — Memory and performance](#part-iii-memory-and-performance) (§15–20)
- [Part IV — Concurrency](#part-iv-concurrency) (§21–25)
- [Part V — Apps, platform and coding rounds](#part-v-apps-platform-and-coding-rounds) (§26–30)

## Part I — Core language

### 1. Values and references

#### What is the difference between a value type and a reference type?

<details>
<summary>Answer</summary>

Value types (`struct`, `enum`, tuples) are copied on assignment, so each copy is independent. Reference types (`class`, `actor`, closures) are shared: every reference sees the same mutable object. Choose structs by default for local reasoning and thread safety; choose classes for identity, shared mutable state, inheritance, or Objective-C interop.

</details>

#### What does `let` mean for a struct versus a class?

<details>
<summary>Answer</summary>

`let` fixes the binding. For a value type the entire value becomes immutable; for a class only the reference is fixed and the object can still change.

```swift
let numbers = [1, 2, 3]
// numbers.append(4)                 // error: the array itself is immutable
let counter = Counter()              // a class
counter.value += 1                   // fine: same reference, mutated object
```

</details>

#### What happens when you call `append` on a `let` array?

<details>
<summary>Answer</summary>

It does not compile. `append` is a `mutating` method, and mutating methods cannot be called on constants.

</details>

#### What does this print, and why?

```swift
struct Cart { var items: [String] = [] }
var cart = Cart()
var copy = cart
copy.items.append("book")
print(cart.items.count)
```

<details>
<summary>Answer</summary>

`0`. `Cart` is a struct, so `copy` is an independent value. Appending to `copy.items` triggers copy-on-write on the array buffer, and `cart` keeps its empty array. The same surprise appears in `for var item in order.items { item.quantity += 1 }`, which changes a copy per iteration; to change in place, loop over `order.items.indices`.

</details>

### 2. Optionals

#### What is an optional, and how is it implemented?

<details>
<summary>Answer</summary>

`T?` is sugar for `Optional<T>`, an enum with `.none` and `.some(T)`. A non-optional type can never be `nil`, so the compiler forces you to handle absence before using a value. Because it is a plain enum, you can `switch` on it and use `map` and `flatMap`.

</details>

#### List the ways to unwrap an optional and when you'd use each.

<details>
<summary>Answer</summary>

- `if let` / `guard let`: bind the value when present; `guard` keeps the happy path unindented and the binding in scope after it.
- `??`: supply a default.
- `?.`: optional chaining; the whole expression becomes optional.
- `map` / `flatMap`: transform without unwrapping.
- `!`: force unwrap; crashes on `nil`. Only where `nil` is a programmer error.
- `switch` with `.some` / `.none` patterns.

</details>

#### Why is force unwrapping dangerous, and what are the other crash-prone operators?

<details>
<summary>Answer</summary>

`!` traps at run time if the value is `nil`, taking the whole app down. The same goes for `as!`, `try!`, implicitly unwrapped optionals (`String!`), `array.first!` and `dictionary[key]!`. Prefer `guard let … else { fatalError("explanation") }` when a missing value really is a bug, so the crash says why.

</details>

#### What does `flatMap` on an optional do that `map` doesn't?

<details>
<summary>Answer</summary>

`map` with a closure that itself returns an optional gives a nested optional (`Int??`). `flatMap` flattens it: `Optional("5").flatMap { Int($0) }` is `Optional(5)`, not `Optional(Optional(5))`.

</details>

### 3. Strings and collections

#### Why can't you index a Swift `String` with an integer?

<details>
<summary>Answer</summary>

Strings are collections of `Character`s, each an extended grapheme cluster of variable length in UTF-8. Finding the n-th character means walking from the start, which is O(n). Swift exposes that cost through `String.Index` instead of hiding it behind an O(1)-looking subscript. Use `s.index(s.startIndex, offsetBy: n)`, iteration, `prefix`, or convert once with `Array(s)` for random access.

</details>

#### Why is `String.count` O(n)?

<details>
<summary>Answer</summary>

It counts grapheme clusters, which requires scanning the UTF-8 bytes and applying Unicode segmentation rules. `utf8.count` is O(1) for native strings.

</details>

#### What is a `Substring` and why does it exist?

<details>
<summary>Answer</summary>

A slice of a string that shares the original's storage, so slicing is O(1) and doesn't allocate. The downside is that a small substring keeps a large original alive, so convert with `String(sub)` before storing it long term.

</details>

#### Array, Set or Dictionary: what are the complexities and when do you choose each?

<details>
<summary>Answer</summary>

`Array`: ordered, duplicates allowed, O(1) index access and amortized O(1) append, O(n) search and insert at the front. `Set`: unordered, unique, average O(1) insert and membership. `Dictionary`: key-value lookup in average O(1). Set elements and dictionary keys must be `Hashable`.

</details>

### 4. Functions and closures

#### What is the difference between an escaping and a non-escaping closure?

<details>
<summary>Answer</summary>

A non-escaping closure (the default) runs before the function returns and cannot be stored. An `@escaping` closure may be stored or run later, so it can outlive the call; in classes it requires explicit `self` (or `[weak self]`) and is where retain cycles come from. Non-escaping closures can be optimized more, for example their context can live on the stack.

</details>

#### How do closures capture variables?

<details>
<summary>Answer</summary>

By reference: the closure and the enclosing scope share the variable, and the closure keeps it alive. A capture list copies the value at creation time instead: `{ [count] in print(count) }`. For objects, a capture list can also make the capture `weak` or `unowned`.

</details>

#### What does `inout` actually do?

<details>
<summary>Answer</summary>

Copy-in, copy-out: the argument is copied in, the function mutates its local copy, and the result is written back when the function returns. The optimizer usually passes a reference instead, but the semantics are copy-in, copy-out, and the law of exclusivity forbids overlapping accesses to the same variable during the call.

</details>

#### What are `@autoclosure` and result builders used for?

<details>
<summary>Answer</summary>

`@autoclosure` wraps an argument expression in a closure so it is evaluated lazily, which is how `assert(condition())` and `??` avoid evaluating their right side when not needed. Result builders (`@resultBuilder`) transform a closure's statements into calls that build a value, which is how SwiftUI's `ViewBuilder` turns a list of views, `if`s and `for`s into one view.

</details>

### 5. Enums and pattern matching

#### Why are Swift enums more powerful than C enums?

<details>
<summary>Answer</summary>

Each case can carry associated values of different types, enums can have methods, computed properties, initializers and protocol conformances, and switches over them must be exhaustive. That makes them sum types: you can model "exactly one of these states, with exactly this data", and the compiler finds every switch to update when a case is added.

</details>

#### When would you use `indirect`?

<details>
<summary>Answer</summary>

For recursive enums, such as an expression tree: `indirect case add(Expr, Expr)`. A value-type enum can't contain itself directly because its size would be infinite; `indirect` stores the payload in a heap box.

</details>

#### What is `@unknown default` for?

<details>
<summary>Answer</summary>

Enums from libraries built with library evolution (such as Apple's SDKs) may gain cases later. Switching over them requires a default, and `@unknown default` handles future cases while still warning you at compile time when a known case isn't handled explicitly.

</details>

#### Show three places pattern matching works besides `switch`.

<details>
<summary>Answer</summary>

```swift
if case .failure(let error) = result { print(error) }
guard case let .loaded(items) = state else { return }
for case let .circle(radius) in shapes { print(radius) }
for case let value? in optionals { print(value) }      // skip nils
```

</details>

### 6. Error handling

#### How does Swift error handling differ from exceptions in other languages?

<details>
<summary>Answer</summary>

Errors are ordinary values conforming to `Error`, thrown with `throw` and propagated through functions marked `throws`. Every throwing call is marked `try`, so the possible exits are visible in the source. There is no stack unwinding through unmarked code and no hidden cost on the success path: a thrown error is returned through a dedicated register.

</details>

#### What is typed throws for?

<details>
<summary>Answer</summary>

`throws(E)` declares the exact error type. It gives exhaustive `catch` handling within a module, lets generic code propagate a caller's error type (`rethrows` generalized), and avoids boxing errors in an existential, which matters in Embedded Swift. It is not recommended for evolving public APIs, because adding an error case would break clients.

</details>

#### When do you throw, return an optional, or trap?

<details>
<summary>Answer</summary>

Throw when the caller needs to know why and might recover. Return an optional when there is one obvious failure and "no value" says everything (parsing, lookups). Trap (`precondition`, `fatalError`) when the failure means a bug in the program and continuing would be unsafe.

</details>

#### What is the difference between `assert`, `precondition` and `fatalError`?

<details>
<summary>Answer</summary>

`assert` is checked only in debug builds (`-Onone`). `precondition` is checked in debug and `-O` release builds, but not under `-Ounchecked`. `fatalError` always traps, in every build mode. Use `precondition` for API contract checks that must hold in production.

</details>

### 7. Collection APIs and functional style

#### Explain `map`, `compactMap` and `flatMap`.

<details>
<summary>Answer</summary>

```swift
let input = ["1", "two", "3"]
input.map { Int($0) }               // [Optional(1), nil, Optional(3)]   transform every element
input.compactMap { Int($0) }        // [1, 3]                            transform, drop nils, unwrap
[[1, 2], [3]].flatMap { $0 }        // [1, 2, 3]                         transform to sequences, flatten one level
```

</details>

#### What is a `lazy` collection, and when does it help?

<details>
<summary>Answer</summary>

`array.lazy.map { … }.filter { … }` builds a view that computes elements on demand instead of allocating intermediate arrays. It helps when you only need a few results (`.first`) or chain many steps over a large input. Beware that a lazy closure runs again every time an element is accessed.

</details>

#### What is the difference between `reduce` and `reduce(into:)`?

<details>
<summary>Answer</summary>

`reduce(_:_:)` passes the accumulator by value and returns a new one each step, which copies collections. `reduce(into:)` passes it `inout`, so building a dictionary or array mutates in place: `words.reduce(into: [:]) { $0[$1, default: 0] += 1 }`.

</details>

#### Is it safe to remove elements while iterating over an array?

<details>
<summary>Answer</summary>

The `for` loop iterates over a copy, so the loop itself won't crash, but indices computed from the original shift as you remove, giving wrong results or an out-of-range trap.

```swift
numbers.removeAll { $0.isMultiple(of: 2) }                                     // correct
for index in numbers.indices.reversed() where numbers[index] > 2 { numbers.remove(at: index) }   // also correct
```

</details>

### 8. Language pitfalls

#### What happens on integer overflow, and how do you get wrapping arithmetic?

<details>
<summary>Answer</summary>

`Int.max + 1` traps at run time (and is a compile-time error when the operands are constants). Use the wrapping operators `&+`, `&-`, `&*`, or `addingReportingOverflow` to detect overflow without trapping.

</details>

#### Why is `0.1 + 0.2 == 0.3` false?

<details>
<summary>Answer</summary>

Neither 0.1 nor 0.2 is exactly representable in binary floating point, so the sum is `0.30000000000000004`. Compare with a tolerance (`abs(a - b) < 1e-9`), or use `Decimal` for money.

</details>

#### What is wrong with `Task.detached { await self.model.update() }` in a view model?

<details>
<summary>Answer</summary>

`Task.detached` inherits nothing: not the main actor, not the priority, not task-local values. The work runs off the main actor, `self` must be `Sendable`, and the call hops back anyway. `Task { await model.update() }` is almost always what was meant.

</details>

#### Name three ways an array access can crash, and the safe alternatives.

<details>
<summary>Answer</summary>

`items[i]` out of range, `items.first!` on an empty array, and `items.removeFirst()` on an empty array. Safe alternatives: `items.indices.contains(i)`, `items.first` (optional), `popLast()`, and `prefix`/`dropFirst`, which never trap.

</details>

## Part II — Types, protocols and generics

### 9. Protocols and protocol extensions

#### What is protocol-oriented programming, compared with class inheritance?

<details>
<summary>Answer</summary>

Protocols with extensions let unrelated types share behaviour without a common base class, work with value types, and allow many conformances per type. Inheritance couples subclasses to one base implementation and only works for classes. Swift's standard library is built this way: `Collection` has a few requirements and hundreds of methods in extensions.

</details>

#### Why isn't my protocol extension method overridden by the conforming type?

<details>
<summary>Answer</summary>

A method that exists only in a protocol extension, not as a protocol requirement, is statically dispatched: the static type of the expression picks the implementation. Through `any Animal` you get the extension's version even if `Cat` defines its own. Declare the method in the protocol so it goes through the witness table if conformers must be able to customize it.

</details>

#### What is an associated type, and why can't you always use a protocol with one as a type?

<details>
<summary>Answer</summary>

A placeholder type that each conformer fills in (`Collection.Element`). Before Swift 5.7 such protocols could only be generic constraints. Now `any Collection<Int>` works using primary associated types, but you can't call methods that take `Self` or the associated type as input on an `any` value without opening it, because the compiler doesn't know the concrete type.

</details>

#### What does `AnyObject` in `protocol Delegate: AnyObject` do?

<details>
<summary>Answer</summary>

It restricts conformance to classes, which allows `weak var delegate: Delegate?`. `weak` only makes sense for reference types.

</details>

### 10. Generics: some and any

#### What is the difference between `some` and `any`?

<details>
<summary>Answer</summary>

`some P` is one fixed concrete type hidden from the caller: static dispatch, no boxing, and the compiler can specialize. `any P` is an existential box that can hold any conforming type and can change at run time: dynamic dispatch through a witness table, possible heap allocation. Use `some` by default and `any` for heterogeneous storage.

</details>

#### How big is an `any P` value, and why can it allocate?

<details>
<summary>Answer</summary>

On 64-bit platforms an existential is 40 bytes: a 3-word inline buffer, a pointer to type metadata, and one witness-table pointer per protocol. Values larger than 3 words are moved to a heap box. Class-constrained existentials are smaller (a reference plus witness tables).

</details>

#### How do generics perform compared with C++ templates?

<details>
<summary>Answer</summary>

Swift compiles a generic function once, passing type metadata and witness tables at run time, so it works across module boundaries and with separate compilation. The optimizer then **specializes** generic code for concrete types when it can see both, which removes the overhead. Cross-module specialization needs `@inlinable` or whole-module/cross-module optimization.

</details>

#### What are parameter packs?

<details>
<summary>Answer</summary>

Variadic generics (Swift 5.9): `func all<each T: Equatable>(_ a: repeat each T, _ b: repeat each T) -> Bool`. They let one function or type abstract over any number of type parameters, which is how SwiftUI and the standard library avoid writing overloads for 1, 2, … 10 arguments.

</details>

### 11. Equatable, Hashable and Codable

#### Explain `Equatable`, `Hashable` and `Comparable`.

<details>
<summary>Answer</summary>

`Equatable` provides `==`. `Hashable` adds `hash(into:)` and is required for set elements and dictionary keys; equal values must produce equal hashes. `Comparable` adds `<` and enables `sorted()`, `min()` and ranges. The compiler synthesizes `Equatable` and `Hashable` for structs and enums whose members conform, and `Comparable` for enums whose cases have no associated values or only `Comparable` ones (ordered by declaration).

</details>

#### What goes wrong if `==` and `hash(into:)` disagree?

<details>
<summary>Answer</summary>

If two equal values hash differently, sets and dictionaries put them in different buckets and lookups fail or duplicates appear. Always hash exactly the properties that `==` compares (or a subset of them).

</details>

#### How do you customize JSON keys and decoding with `Codable`?

<details>
<summary>Answer</summary>

Add a `CodingKeys` enum to rename keys, use `JSONDecoder.keyDecodingStrategy = .convertFromSnakeCase` for a global mapping, set `dateDecodingStrategy` for dates, and write `init(from:)` for anything structural (defaults for missing keys, flattening nested containers, polymorphic payloads).

</details>

### 12. Property wrappers, result builders and macros

#### What is a property wrapper?

<details>
<summary>Answer</summary>

A type marked `@propertyWrapper` with a `wrappedValue` that intercepts reads and writes of a property, for example clamping, persisting to `UserDefaults` or SwiftUI's `@State` and `@Binding`. An optional `projectedValue` is exposed with `$`, which is how `$name` gives a `Binding`.

</details>

#### What are Swift macros, and how do they differ from C macros?

<details>
<summary>Answer</summary>

Macros (5.9) are compiler plug-ins written in Swift with SwiftSyntax that expand code at compile time. Unlike C macros they are type-checked, hygienic, operate on syntax trees rather than text, and their expansion can be viewed in Xcode. Freestanding macros look like `#stringify(x)`; attached macros annotate declarations, such as `@Observable`.

</details>

#### What does `@Observable` generate?

<details>
<summary>Answer</summary>

It rewrites stored properties into computed ones that report reads (`access`) and writes (`withMutation`) to an `ObservationRegistrar`, and conforms the class to `Observable`. SwiftUI tracks which properties a view's body actually read, so only views that read a changed property are invalidated, unlike `ObservableObject`, which invalidated on any `@Published` change.

</details>

### 13. Access control and API design

#### List Swift's access levels.

<details>
<summary>Answer</summary>

`private` (the enclosing declaration and its extensions in the same file), `fileprivate` (the file), `internal` (the module, the default), `package` (all modules in the same package, Swift 5.9), `public` (visible outside the module, not subclassable or overridable outside it), and `open` (subclassable and overridable outside).

</details>

#### What makes a good Swift API, according to the API design guidelines?

<details>
<summary>Answer</summary>

Clarity at the point of use over brevity; name by role, not type; use argument labels so calls read as English phrases (`insert(x, at: 0)`); mutating/non-mutating pairs (`sort` / `sorted`); Boolean properties read as assertions (`isEmpty`); document every declaration with a summary line.

</details>

#### What is library evolution, and what do `@frozen` and `@inlinable` do?

<details>
<summary>Answer</summary>

ABI stability (Swift 5.0) lets binaries built by different compilers interoperate with the OS runtime; module stability (5.1) adds textual `.swiftinterface` files. With library evolution enabled, a binary framework can add stored properties or enum cases without recompiling clients, because layout is resolved at run time. `@frozen` promises the layout will never change, and `@inlinable` exposes a function body to clients, both trading future flexibility for speed.

</details>

### 14. Modern Swift

#### What changed between Swift 5 and Swift 6?

<details>
<summary>Answer</summary>

The Swift 6 language mode turns data-race safety from warnings into compile errors: values crossing isolation domains must be `Sendable` or provably transferred (`sending`, region-based isolation). It is opt-in per module and interoperates with Swift 5-mode modules. Swift 6 also brought typed throws, `Mutex` and `Atomic` in the `Synchronization` module, noncopyable generics, and Swift Testing.

</details>

#### What problem does "approachable concurrency" (Swift 6.2) solve?

<details>
<summary>Answer</summary>

Most app code is single-threaded, but Swift 6 made it annotate everything. Default `MainActor` isolation removes the annotations; `nonisolated(nonsending)` stops async functions from silently hopping off the caller's actor (fewer `Sendable` errors); `@concurrent` makes real parallelism an explicit choice.

</details>

#### What are `if` and `switch` expressions?

<details>
<summary>Answer</summary>

Since Swift 5.9 `if` and `switch` can be used as expressions when each branch is a single expression: `let label = if score > 50 { "pass" } else { "fail" }`. They replace the immediately-called closure and the `let x: T` followed by assignments in each branch.

</details>

#### How do you test with Swift Testing, compared with XCTest?

<details>
<summary>Answer</summary>

`@Test` functions (free or in `@Suite` types) replace `test`-prefixed methods; `#expect(a == b)` captures the sub-expressions and shows their values on failure, replacing the family of `XCTAssert` functions; `try #require(x)` stops the test; `arguments:` parameterizes; traits add tags, time limits and conditions. Tests run in parallel by default. XCTest is still needed for UI and performance tests.

</details>

## Part III — Memory and performance

### 15. ARC and retain cycles

#### How does ARC work?

<details>
<summary>Answer</summary>

Every class instance has a reference count. The compiler inserts retain and release operations as strong references are created and destroyed; when the count reaches zero, `deinit` runs and the memory is freed immediately. It is deterministic and has no collector pauses, but it can't free cycles, and retain/release traffic has a cost (atomic operations).

</details>

#### What is the difference between `weak` and `unowned`?

<details>
<summary>Answer</summary>

Neither keeps the object alive. `weak` is optional and becomes `nil` automatically when the object is freed; `unowned` is non-optional and traps if used after the object is gone. Use `weak` unless the referenced object is guaranteed to outlive the reference (a child pointing to its owner).

</details>

#### When does `[weak self]` *not* matter?

<details>
<summary>Answer</summary>

In non-escaping closures (`map`, `forEach`, `withAnimation`), which can't outlive the call. In escaping closures that are not stored by `self` or anything `self` owns, such as a one-shot `DispatchQueue.main.async { }`, which only delays deallocation. It matters when the closure is stored by the object (directly or through something it owns), or when an unbounded task keeps running.

</details>

#### How do you avoid retain cycles in an MVVM app?

<details>
<summary>Answer</summary>

- The view owns the view model strongly; the view model never holds the view (or holds it `weak`).
- Closures stored by the view model or its services capture `[weak self]`.
- Delegates are `weak var` and their protocols are `AnyObject`-constrained.
- Long-running `Task`s are stored and cancelled in `deinit`, and loop bodies capture `self` weakly.
- With `@Observable` and SwiftUI the view just reads properties, so no callback closures are needed.
- Verify with a `deinit` log and the Memory Graph Debugger.

</details>

### 16. Copy-on-write and value types

#### How does copy-on-write work?

<details>
<summary>Answer</summary>

The struct holds a reference to a heap buffer. Copying the struct copies the reference and increments the buffer's reference count. Before a mutation, the type asks `isKnownUniquelyReferenced`; if another copy shares the buffer, it first duplicates the buffer, then mutates. Unshared values mutate in place. The result is value semantics with O(1) copies.

</details>

#### Do your own structs get copy-on-write automatically?

<details>
<summary>Answer</summary>

No. A struct of plain stored properties is copied field by field, which is cheap for small structs. Fields that are standard collections bring their own copy-on-write. A struct wrapping a class reference shares the object unless you implement copy-on-write yourself with `isKnownUniquelyReferenced` in every mutating accessor.

</details>

#### Name three ways Swift allocates on the heap without a `class` in sight.

<details>
<summary>Answer</summary>

Growing an `Array`, `String` or `Dictionary` buffer; boxing a large value in an `any P` existential; escaping closures that capture variables (the context is heap-allocated); `indirect` enum payloads; and variables captured by escaping closures that are promoted to boxes.

</details>

### 17. Dispatch and optimization

#### How do static, v-table, witness-table and message dispatch differ?

<details>
<summary>Answer</summary>

Static dispatch calls a known function directly and allows inlining (structs, enums, `final`, `private`, extension methods). V-table dispatch looks up overridable class methods in the class's table. Witness-table dispatch looks up protocol requirements through the conformance's table, used for `any P` and unspecialized generics. Message dispatch (`objc_msgSend`) is for `@objc dynamic` members and allows runtime swizzling.

</details>

#### How would you speed up a hot path?

<details>
<summary>Answer</summary>

Measure first with Instruments (Time Profiler, Allocations). Then: make classes `final`, prefer generics or `some` over `any`, avoid unnecessary existential and closure allocations, reserve collection capacity, use `ContiguousArray` or `Span` for tight loops, enable whole-module optimization, mark cross-module generics `@inlinable`, and check the result in SIL or assembly.

</details>

#### What do `-Onone`, `-O`, `-Osize`, `-Ounchecked` and WMO mean?

<details>
<summary>Answer</summary>

`-Onone` is the unoptimized debug build. `-O` optimizes for speed and keeps safety checks. `-Osize` optimizes for code size. `-Ounchecked` removes overflow and `precondition` checks (unsafe). Whole-module optimization compiles all files of a module together so the optimizer can inline, specialize and devirtualize across files; it is the default for release builds in SwiftPM and Xcode.

</details>

#### How would you find out whether a call is inlined, dynamically dispatched or allocating?

<details>
<summary>Answer</summary>

`swiftc -O -emit-sil` and look for `function_ref` versus `class_method`/`witness_method`, and `alloc_ref`/`alloc_box`; or `-emit-assembly`; then confirm with Instruments Allocations at run time.

</details>

### 18. Ownership and noncopyable types

#### What do `borrowing`, `consuming` and `inout` mean?

<details>
<summary>Answer</summary>

A read-only loan, an ownership transfer, and an exclusive mutable loan. They control where copies and retains happen, and they are mandatory for noncopyable parameters.

</details>

#### What does `~Copyable` give you?

<details>
<summary>Answer</summary>

Unique ownership: resources with deterministic `deinit`, no reference counting, and compile-time prevention of use after consume. A noncopyable `FileDescriptor` struct can close itself in `deinit` and offer `consuming func close()`. `~Copyable` on a generic parameter means "copyability not required", so generic code can accept both kinds.

</details>

#### What does `consume` do, and what happens if you use the variable afterwards?

<details>
<summary>Answer</summary>

`consume x` ends the variable's lifetime and moves its value out, which can avoid a copy or retain. Using `x` afterwards is a compile-time error unless it is reassigned first.

</details>

#### What does `discard self` do?

<details>
<summary>Answer</summary>

Inside a `consuming` method of a noncopyable type, it ends `self`'s lifetime without running `deinit`, for example when `close()` has already released the resource and reported an error. It is only allowed in types whose stored properties are trivially destroyed.

</details>

### 19. Memory layout, Span and InlineArray

#### What are size, stride and alignment?

<details>
<summary>Answer</summary>

`MemoryLayout<T>.size` is the bytes the value occupies, `alignment` is the address multiple it needs, and `stride` is the distance between consecutive elements in an array (size rounded up to alignment). Field order affects padding: `struct { a: Bool; b: Int64; c: Bool }` has size 17 and stride 24, while putting both `Bool`s after the `Int64` gives size 10 and stride 16.

</details>

#### What is the size of `Optional<Int>` and of `Optional<AnyObject>`, and why?

<details>
<summary>Answer</summary>

`Int?` has size 9 (stride 16): every bit pattern of `Int` is valid, so an extra tag byte is needed. `AnyObject?` has size 8: a reference can never be null, so `nil` uses the null pointer's spare bit pattern. This is the "extra inhabitant" optimization.

</details>

#### What is `Span`, and why not just use `UnsafeBufferPointer`?

<details>
<summary>Answer</summary>

Same machine representation (pointer plus count), but `Span` is `~Escapable`: the compiler guarantees it can't outlive or alias a mutation of its owner, and accesses are bounds-checked. It gives safe, zero-overhead access to contiguous memory from `Array`, `InlineArray`, `Data` and others.

</details>

#### `Array` versus `InlineArray` versus `UniqueArray`?

<details>
<summary>Answer</summary>

`Array`: heap storage, copy-on-write, dynamic size. `InlineArray<N, T>`: fixed size stored inline (on the stack or within its parent), copied eagerly, no allocation. `UniqueArray`: heap storage, dynamic size, noncopyable, so there are no copy-on-write uniqueness checks and it can hold noncopyable elements.

</details>

### 20. Unsafe code, C interop and the toolchain

#### How does Swift call C, and how does C call Swift?

<details>
<summary>Answer</summary>

The Clang importer reads C headers through module maps and maps types: `int` to `Int32`, pointers to `UnsafePointer`, structs to Swift structs. In the other direction, mark functions `@c` (or use a generated header), or pass a `@convention(c)` closure without captures plus a `void *` context made with `Unmanaged`.

</details>

#### How do you pass a Swift object through a C `void *` and get it back?

<details>
<summary>Answer</summary>

`Unmanaged.passRetained(object).toOpaque()` gives a raw pointer with a +1 retain; in the callback, `Unmanaged<MyType>.fromOpaque(ptr).takeUnretainedValue()` gets it back, and `takeRetainedValue()` balances the retain when the C side is done. Getting the retain count wrong leaks or crashes.

</details>

#### What is strict memory safety?

<details>
<summary>Answer</summary>

An opt-in checking mode (Swift 6.2) where every use of an unsafe construct needs an `unsafe` marker and unsafe APIs are annotated `@unsafe`, so the remaining risk is visible and auditable by searching the code.

</details>

#### Why can't you store `os_unfair_lock` as a struct property and lock it with `&`?

<details>
<summary>Answer</summary>

Swift values have no stable address; `&` may pass a pointer to a temporary copy, so the lock state lives in the wrong place. Use `Mutex`, `OSAllocatedUnfairLock`, or manually allocated storage.

</details>

## Part IV — Concurrency

### 21. async/await and tasks

#### Does `await` block the thread?

<details>
<summary>Answer</summary>

No. It suspends the task and frees the thread; the continuation is rescheduled later, possibly on another thread.

</details>

#### What is the difference between `Task { }` and `Task.detached { }`?

<details>
<summary>Answer</summary>

`Task` inherits priority, task-local values and actor isolation from its context; `Task.detached` inherits nothing. Neither is cancelled when the creating scope ends: both are unstructured.

</details>

#### Why is the cooperative thread pool limited to the number of cores, and what follows from it?

<details>
<summary>Answer</summary>

To avoid thread explosion and context-switch overhead. The consequence: never block a pool thread with a semaphore, a lock held across a long operation, or synchronous I/O; use `await`, or move blocking work to a dedicated thread.

</details>

#### How do you wrap a callback-based API in async/await?

<details>
<summary>Answer</summary>

With a continuation, resumed exactly once:

```swift
func load() async throws -> Data {
    try await withCheckedThrowingContinuation { continuation in
        legacyLoad { result in continuation.resume(with: result) }
    }
}
```

To make it cancellable, wrap it in `withTaskCancellationHandler` and cancel the underlying request in `onCancel`.

</details>

### 22. Structured concurrency and cancellation

#### What is structured concurrency and why does it matter?

<details>
<summary>Answer</summary>

Child tasks (`async let`, task groups) are bound to a lexical scope, so lifetime, error propagation, cancellation and priority all follow the call tree. A function can't return while its children are still running, so there is no orphaned work.

</details>

#### What happens to `async let` children that are never awaited?

<details>
<summary>Answer</summary>

They are cancelled and then implicitly awaited when the scope exits.

</details>

#### How does cancellation work?

<details>
<summary>Answer</summary>

Cooperatively: cancelling a task sets a flag that propagates to its child tasks (not to unstructured tasks it created). Code must check `Task.isCancelled` or call `Task.checkCancellation()`; many system APIs stop early and throw: `Task.sleep` throws `CancellationError`, while `URLSession` throws `URLError(.cancelled)`. Code that never checks keeps running.

</details>

#### How would you limit concurrency to N requests at a time?

<details>
<summary>Answer</summary>

Seed a task group with N children, then add one new child each time `next()` returns a result:

```swift
try await withThrowingTaskGroup(of: Data.self) { group in
    var pending = urls.makeIterator()
    for _ in 0..<limit { if let url = pending.next() { group.addTask { try await fetch(url) } } }
    while let data = try await group.next() {
        handle(data)
        if let url = pending.next() { group.addTask { try await fetch(url) } }
    }
}
```

</details>

#### Implement a debounced search with cancellation.

<details>
<summary>Answer</summary>

```swift
@MainActor @Observable
final class SearchModel {
    private(set) var results: [String] = []
    private var searchTask: Task<Void, Never>?

    func search(_ query: String) {
        searchTask?.cancel()                                   // 1. cancel the previous request
        searchTask = Task {
            do {
                try await Task.sleep(for: .milliseconds(300))  // 2. debounce; throws if cancelled
                let found = try await api.search(query)        // 3. URLSession observes cancellation
                try Task.checkCancellation()                   // 4. do not show stale results
                results = found
            } catch is CancellationError {
                // expected: a newer search replaced this one
            } catch let error as URLError where error.code == .cancelled {
                // URLSession reports cancellation as URLError, not CancellationError
            } catch {
                results = []
            }
        }
    }
}
```

Cancellation is cooperative, and cancellation errors (`CancellationError` from `Task.sleep`, `URLError(.cancelled)` from `URLSession`) are not shown to the user, so a stale search never clears the newer one's results. SwiftUI's `.task(id:)` does steps 1 and 2 for you.

</details>

### 23. Actors

#### What is the difference between a class and an actor?

<details>
<summary>Answer</summary>

Both are reference types. An actor serializes access to its mutable state, so calls from outside are `await`ed and data races are prevented by the compiler. A class offers no protection; you add locks or confine it to one actor. Actors don't support inheritance.

</details>

#### What is actor reentrancy, and how do you handle it?

<details>
<summary>Answer</summary>

While an actor method is suspended at an `await`, other calls can run on the actor and change its state. Design each synchronous stretch to leave invariants intact, re-check state after every `await`, and de-duplicate concurrent work by storing in-flight `Task`s in a dictionary so a second caller awaits the first one's task.

</details>

#### Can actors deadlock?

<details>
<summary>Answer</summary>

Not in the classic lock sense, because they suspend instead of blocking. You can still hang by awaiting something that never resumes (a continuation never resumed), or deadlock by mixing semaphores or locks into actor code.

</details>

#### Actor or `Mutex`?

<details>
<summary>Answer</summary>

Actor: async access, may suspend, reentrant at awaits. `Mutex`: synchronous, non-reentrant, never held across `await`. Use `Mutex` for small state touched from synchronous code or to make a class `Sendable`; use an actor when the operations themselves await.

</details>

#### How would you design a thread-safe cache?

<details>
<summary>Answer</summary>

```swift
actor Cache<Key: Hashable & Sendable, Value: Sendable> {
    private var storage: [Key: Value] = [:]
    func value(for key: Key) -> Value? { storage[key] }
    func insert(_ value: Value, for key: Key) { storage[key] = value }
}

// Synchronous alternative:
import Synchronization
final class SyncCache<Key: Hashable & Sendable, Value: Sendable>: Sendable {
    private let storage = Mutex<[Key: Value]>([:])
    func value(for key: Key) -> Value? { storage.withLock { $0[key] } }
    func insert(_ value: Value, for key: Key) { storage.withLock { $0[key] = value } }
}
```

Then discuss eviction (LRU with a dictionary plus a doubly linked list), memory pressure (`NSCache` evicts automatically), cost limits, de-duplicating concurrent loads of the same key with stored `Task`s, and actor reentrancy.

</details>

### 24. Sendable and data-race safety

#### How does Swift achieve data-race safety?

<details>
<summary>Answer</summary>

Isolation domains (actors, global actors such as the main actor, and nonisolated code) plus the rule that only `Sendable` values, or values that are provably handed off (`sending`), may cross between them. In the Swift 6 language mode violations are compile errors.

</details>

#### What is the difference between `Sendable` and `sending`?

<details>
<summary>Answer</summary>

`Sendable` is a property of a *type*: its values are always safe to share. `sending` is a property of one *value at one hand-off*: it is safe because the sender gives it up and can't use it again.

</details>

#### What makes a class `Sendable`?

<details>
<summary>Answer</summary>

It must be `final` with only immutable (`let`) stored properties of `Sendable` types, or protect its mutable state internally (for example with a `Mutex`) and be marked `@unchecked Sendable` only if you are sure, or be isolated to a global actor such as `@MainActor`.

</details>

#### Compare `nonisolated`, `nonisolated(nonsending)` and `@concurrent`.

<details>
<summary>Answer</summary>

`nonisolated` synchronous functions run wherever they are called. For async functions, `nonisolated(nonsending)` runs on the caller's actor, and `@concurrent` always switches to the concurrent pool. With the `NonisolatedNonsendingByDefault` feature (part of approachable concurrency), a plain `nonisolated async` function means nonsending.

</details>

#### How do you run code on the main thread in modern Swift?

<details>
<summary>Answer</summary>

Annotate the type or function with `@MainActor`; callers from other isolation domains must `await`. Use `MainActor.run { }` for a one-off block and `MainActor.assumeIsolated { }` for synchronous code you know is already on the main thread (it traps if not).

</details>

### 25. AsyncSequence, streams and migration

#### What is an `AsyncSequence`, and how do you create one from a callback API?

<details>
<summary>Answer</summary>

A sequence whose elements arrive over time, consumed with `for await`. Wrap a callback or delegate API with `AsyncStream`: yield values from the callback, call `finish()` at the end, and clean up the source in `onTermination`, which also runs when the consumer's task is cancelled.

</details>

#### AsyncStream, AsyncChannel or a Combine subject?

<details>
<summary>Answer</summary>

`AsyncStream`: buffered (with a buffering policy), no back-pressure, a single consumer. `AsyncChannel` (swift-async-algorithms): back-pressure, the sender suspends until the value is consumed. Combine subjects: many subscribers and rich operators, but not integrated with task cancellation or structured concurrency.

</details>

#### How would you migrate `DispatchGroup` plus a serial queue to Swift concurrency?

<details>
<summary>Answer</summary>

Replace the group with a task group that returns results (no shared mutable array to protect); replace the serial queue that guards state with an actor or a `Mutex`; replace completion handlers with `async` functions via continuations at the boundary; and turn on Swift 6 mode per module to let the compiler find the remaining races.

</details>

#### How do you test async code that depends on time?

<details>
<summary>Answer</summary>

Inject a `Clock` (production uses `ContinuousClock`, tests use a manual or immediate clock) instead of calling `Task.sleep` directly, so debounce and timeout logic can be advanced deterministically. Mark tests `async`, and use `confirmation` in Swift Testing to check that an event happened a given number of times.

</details>

## Part V — Apps, platform and coding rounds

### 26. SwiftUI and state

#### What is `@MainActor`, and why are view models annotated with it?

<details>
<summary>Answer</summary>

A global actor that represents the main thread. Annotating a type makes the compiler guarantee its code runs on the main thread, and callers elsewhere must `await`. UI state must only change on the main thread, so view models are `@MainActor`; heavy work goes into `@concurrent` functions or other actors and is awaited.

</details>

#### `@State`, `@Binding`, `@Bindable` and `@Environment`: when do you use each?

<details>
<summary>Answer</summary>

`@State` owns a value (or an `@Observable` object) for a view's lifetime. `@Binding` is read-write access to state owned elsewhere. `@Bindable` creates bindings to properties of an `@Observable` object you were given. `@Environment` reads values or objects injected higher up the hierarchy.

</details>

#### What is view identity in SwiftUI, and why does it matter?

<details>
<summary>Answer</summary>

SwiftUI decides whether a view is "the same" across updates by its structural position and explicit `id`. Same identity keeps `@State`, animations and tasks; a new identity destroys and recreates them. Unstable `id`s in `ForEach` or `if`/`else` branches that swap views reset state and break animations.

</details>

#### Why is a view's `body` called so often, and is that a problem?

<details>
<summary>Answer</summary>

`body` is recomputed whenever a dependency it read changes; views are cheap value descriptions, and SwiftUI diffs the results. It is only a problem when `body` does expensive work (formatting, sorting, decoding) or reads more state than it needs. Move work out of `body` and narrow dependencies (smaller subviews, `@Observable`).

</details>

### 27. App architecture and data

#### Walk through MVVM in a SwiftUI app. What goes where?

<details>
<summary>Answer</summary>

The view is a function of state and sends user intents. The view model (`@MainActor @Observable`) holds screen state, turns intents into calls to services, and maps results into display values. Services and repositories (often actors) do networking and persistence and are injected, so view models can be tested with fakes. Keep navigation as data (a path of values) so it can be tested too.

</details>

#### How do you share data between an app, its widgets and its App Intents?

<details>
<summary>Answer</summary>

Through an App Group container: a shared database or files, `UserDefaults(suiteName:)`, and a shared Keychain access group. After the app changes data, it calls `WidgetCenter.shared.reloadTimelines(ofKind:)` so widgets refresh.

</details>

#### How would you design offline support for a list that syncs with a server?

<details>
<summary>Answer</summary>

Treat the local store (SwiftData or SQLite) as the source of truth for the UI; record user changes as pending operations; sync in the background with retries and exponential backoff; resolve conflicts with server timestamps or per-field merge; and show sync state in the UI. Make operations idempotent with client-generated IDs.

</details>

### 28. App Intents, widgets and Live Activities

#### App Intents versus SiriKit intents?

<details>
<summary>Answer</summary>

SiriKit: fixed system domains, intent definition files, extension handlers. App Intents: any action, defined purely in Swift, with one definition reused by Siri, Shortcuts, Spotlight, widgets, controls, Live Activities and Apple Intelligence. Siri's newer AI features integrate only through App Intents, and several SiriKit intents are deprecated.

</details>

#### What is an `AppEntity`, and why not expose your model objects directly?

<details>
<summary>Answer</summary>

A snapshot with a stable ID and display representation that the system can store, show in pickers, and pass back later. Model objects aren't `Sendable`, may not exist when the intent runs, and leak persistence details.

</details>

#### Why can't a widget update every second, and what do you do instead?

<details>
<summary>Answer</summary>

Widget timelines are pre-rendered and reloads are budgeted for battery. Use date-relative `Text` styles (timers and countdowns render live), several timeline entries, or a Live Activity for real-time events.

</details>

#### Widget, Live Activity or notification?

<details>
<summary>Answer</summary>

Widget: a persistent, periodically refreshed glance. Live Activity: a time-boxed event with real-time updates and a clear end, such as a delivery or a game score. Notification: a moment that needs the user's attention now.

</details>

#### How do you update a Live Activity when the app isn't running?

<details>
<summary>Answer</summary>

With ActivityKit push notifications: each activity has a push token, the server sends a `liveactivity` push with `content-state` JSON matching the `ContentState` type, and push-to-start can begin an activity remotely. Keep the static `ActivityAttributes` and the dynamic `ContentState` small (4 KB total).

</details>

### 29. Apple Intelligence and Foundation Models

#### What is the Foundation Models framework?

<details>
<summary>Answer</summary>

A Swift API to language models. Since iOS 26 it exposes Apple's on-device model through `LanguageModelSession`; since iOS 27 the same session API also drives Apple's server model on Private Cloud Compute and third-party models that conform to `LanguageModel`.

</details>

#### How do you get structured data from a model?

<details>
<summary>Answer</summary>

Declare `@Generable` types with `@Guide` constraints and call `respond(to:generating:)`. The framework constrains decoding to the schema, so the result is always a valid Swift value rather than text you have to parse.

</details>

#### What is tool calling, and what are its risks?

<details>
<summary>Answer</summary>

The model asks to call a `Tool` you defined, with generated arguments; the framework runs it and feeds the result back. Risks: wrong or malicious arguments (validate them and confirm destructive actions), repeated or parallel calls (make tools idempotent and thread-safe), and growth of the context window.

</details>

#### Why might the model be unavailable, and what should the app do?

<details>
<summary>Answer</summary>

The device may not be eligible, the model assets may not be downloaded yet, Apple Intelligence may be turned off, or the language may be unsupported. Check `SystemLanguageModel.default.availability`, hide or replace the feature, explain when the user can act, and consider a fallback model.

</details>

#### How do you test a feature built on a non-deterministic model?

<details>
<summary>Answer</summary>

Stub the model for logic tests; for model tests use property-based assertions (valid structure, constraints met) and greedy sampling; and keep an evaluation data set that you rerun for each model version, because the on-device model changes with OS updates.

</details>

### 30. Coding round

#### Implement an LRU cache with O(1) `get` and `put`.

<details>
<summary>Answer</summary>

A dictionary from key to node plus a doubly linked list ordered by recency:

```swift
final class LRUCache<Key: Hashable, Value> {
    private final class Node {
        let key: Key
        var value: Value
        weak var prev: Node?     // weak: next links own the nodes, so no cycles
        var next: Node?
        init(key: Key, value: Value) { self.key = key; self.value = value }
    }

    private let capacity: Int
    private var nodes: [Key: Node] = [:]
    private var head: Node?      // most recent
    private var tail: Node?      // least recent

    init(capacity: Int) { precondition(capacity > 0); self.capacity = capacity }

    func get(_ key: Key) -> Value? {
        guard let node = nodes[key] else { return nil }
        moveToFront(node)
        return node.value
    }

    func put(_ key: Key, _ value: Value) {
        if let node = nodes[key] {
            node.value = value
            moveToFront(node)
            return
        }
        let node = Node(key: key, value: value)
        nodes[key] = node
        insertAtFront(node)
        if nodes.count > capacity, let last = tail {
            remove(last)
            nodes[last.key] = nil
        }
    }

    private func moveToFront(_ node: Node) { remove(node); insertAtFront(node) }

    private func insertAtFront(_ node: Node) {
        node.next = head
        node.prev = nil
        head?.prev = node
        head = node
        if tail == nil { tail = node }
    }

    private func remove(_ node: Node) {
        node.prev?.next = node.next
        node.next?.prev = node.prev
        if head === node { head = node.next }
        if tail === node { tail = node.prev }
        node.prev = nil
        node.next = nil
    }
}
```

Mention why `prev` is `weak`: with strong links in both directions, every pair of neighbours forms a retain cycle, so the nodes still in the list would leak when the cache itself is freed (removing evicted nodes only frees those). Wrap it in an actor or a `Mutex` for concurrent use.

</details>

#### Implement a generic stack and a queue with amortized O(1) operations.

<details>
<summary>Answer</summary>

```swift
struct Stack<Element> {
    private var items: [Element] = []
    mutating func push(_ x: Element) { items.append(x) }
    mutating func pop() -> Element? { items.popLast() }
    var peek: Element? { items.last }
    var isEmpty: Bool { items.isEmpty }
}

struct Queue<Element> {
    private var inbox: [Element] = []
    private var outbox: [Element] = []
    mutating func enqueue(_ x: Element) { inbox.append(x) }
    mutating func dequeue() -> Element? {
        if outbox.isEmpty { outbox = inbox.reversed(); inbox.removeAll() }
        return outbox.popLast()
    }
}
```

`Array.removeFirst()` is O(n), which is why the queue uses two stacks: each element is moved at most once.

</details>

#### Find the first non-repeating character in a string.

<details>
<summary>Answer</summary>

```swift
func firstUnique(_ s: String) -> Character? {
    let counts = s.reduce(into: [Character: Int]()) { $0[$1, default: 0] += 1 }
    return s.first { counts[$0] == 1 }
}
```

Two passes, O(n) time and O(k) space for k distinct characters. Iterating `Character`s handles emoji and accented letters correctly, which is worth saying out loud.

</details>

#### Write a `withTimeout` helper for an async operation.

<details>
<summary>Answer</summary>

```swift
struct TimeoutError: Error {}

func withTimeout<T: Sendable>(_ duration: Duration,
                              _ operation: @escaping @Sendable () async throws -> T) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await operation() }
        group.addTask {
            try await Task.sleep(for: duration)
            throw TimeoutError()
        }
        defer { group.cancelAll() }
        return try await group.next()!
    }
}
```

The first child to finish wins and the other is cancelled. It returns at the deadline only if the operation honours cancellation; the group still waits for the cancelled child before returning.

</details>

## References

- [The Swift Programming Language](https://docs.swift.org/swift-book/): the language guide and reference.
- [Swift Evolution](https://www.swift.org/swift-evolution/): the proposals behind typed throws, ownership, `Span`, approachable concurrency and more.
- [Migrating to Swift 6](https://www.swift.org/migration/documentation/migrationguide/): data-race safety in practice.
- [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/).
- [Apple: SwiftUI documentation](https://developer.apple.com/documentation/swiftui), [App Intents](https://developer.apple.com/documentation/appintents), [ActivityKit](https://developer.apple.com/documentation/activitykit) and [Foundation Models](https://developer.apple.com/documentation/foundationmodels).
- The **Cheat Sheet** track (§30, §72, §86, §95 and §106) has more questions and daily drills.
