# Swift Cheat Sheet

> Interview-focused, daily-practice cheatsheet for **Swift 6.4** and **iOS 27** (September 2026, Xcode 27).
> Best for: iOS/macOS interviews, algorithm rounds, senior mobile interviews, systems-level Swift, and quick revision.
>
> **Revision 3 (17 Nov 2026):** Parts I and II rewritten with fuller explanations and examples; new Part VIII on Apple Intelligence, Foundation Models, Siri AI, and on-device models; every previously flagged API checked against the Swift 6.4 sources, Swift Evolution proposals, and Apple's documentation.
>
> Legend: `[6.2]` or `[iOS 26]` = first version that has a feature. `SE-0413` = Swift Evolution proposal number. **Interview:** = a short answer worth being able to say out loud.

---

### How To Use This Daily

One block per day, 20–30 minutes. Read the section, close the file, then do the drill from memory in a scratch file (`swift scratch.swift`, or an Xcode playground for the iOS parts). Ten blocks, so a full pass takes two working weeks.

| # | Read | Drill (from memory, no peeking) |
|---|---|---|
| 1 | Part I §1–9 (overview, variables, types, strings, collections, functions, closures, errors) | Frequency map, two pointers, sliding window; a function that throws a custom error and a caller that handles each case |
| 2 | Part I §10–15 (types, protocols, generics, enums, pattern matching, ARC) | Explain `some` vs `any` out loud; write a generic `Stack`; create and fix a retain cycle |
| 3 | Part I §16–20 (concurrency basics, streams, I/O, files, networking) | An async fetch-and-decode function with status-code handling; an `AsyncStream` countdown |
| 4 | Part I §21–31 (runtime, layout, interop, packages, testing, performance, templates) | Binary search, BFS, DFS from memory; one property wrapper |
| 5 | Part II §32–39 (modern Swift, typed throws, packs, macros, Observation, Swift 6.x concurrency, Swift Testing) | Convert a `throws` API to typed throws; a parameterized `@Test`; `mapConcurrently(limit:)` |
| 6 | Part III §40–56 (ownership, `~Copyable`, `Span`, unsafe, atomics, bits, layout, C interop, OS) | A `~Copyable` file handle; checksum over `Span<UInt8>`; predict three `MemoryLayout`s |
| 7 | Part IV §57–70 (compiler and toolchain) + Part V quiz | Emit SIL/IR/assembly for a 10-line file; build `-O` vs `-Onone` and compare with `size` |
| 8 | Part VI §75–86 (concurrency deep dive) | One drill from §86: `withTimeout`, de-duplicating loader actor, or delegate → `AsyncStream` |
| 9 | Part VII §87–95 (App Intents, widgets, Live Activities, push, background) | An intent + entity query, or Live Activity start/update/end + the APNs payload |
| 10 | Part VIII §96–106 (Foundation Models, Siri AI, system intelligence, on-device models) | Availability switch + streaming session; a `@Generable` type; one `Tool` |

Rules that make it stick:

- Type every snippet; never paste. Compile it (`swiftc -typecheck file.swift`).
- After each drill, say the *why* out loud in one sentence, as you would to an interviewer.
- Keep a `mistakes.md` next to this file; redo last round's mistakes before starting the next round.
- Once a week, inspect one snippet with `swiftc -O -emit-assembly` or `-emit-sil` (§59).

### Contents

- **Part I — Core Language** (§1–31): overview, variables, primitive types, strings, collections, iteration, functions, closures, errors, OOP, protocols, generics, enums, pattern matching, memory management, concurrency basics, async streams, standard I/O, files, networking, reflection, memory layout, unsafe basics, interop, platform APIs, SwiftPM, testing, performance, Swift-specific features, interview topics, summary and templates
- **Part II — Modern Swift 5.9 → 6.4** (§32–39): version map, syntax upgrades, typed throws, generics upgrades, macros, Observation, concurrency in Swift 6.x, Swift Testing
- **Part III — Systems Programming** (§40–56): memory model, ownership, noncopyable types, lifetimes, `Span`, `InlineArray`, 6.4 ownership types, unsafe pointers, strict memory safety, atomics and locks, integers and bits, layout, dispatch and optimization attributes, C/C++ interop, OS interfaces, Embedded Swift, performance checklist
- **Part IV — Compiler & Toolchain Commands** (§57–70)
- **Part V — Style, Drills & Interview Q&A** (§71–74)
- **Part VI — Swift Concurrency Deep Dive** (§75–86): mental model, tasks, structured concurrency, cancellation, actors, `Sendable`, `AsyncSequence`, continuations, UI patterns, GCD migration, pitfalls, debugging and testing, Q&A
- **Part VII — iOS Platform Features** (§87–95): App Intents, entities and queries, App Shortcuts and Siri, WidgetKit and controls, Live Activities, ActivityKit push, notifications, background execution, Q&A
- **Part VIII — Apple Intelligence, Foundation Models & On-Device AI** (§96–106): the landscape, models and availability, sessions and streaming, guided generation, tool calling, iOS 27 additions (images, Private Cloud Compute, third-party models, dynamic profiles), Siri AI integration, ready-made features, custom models, design and privacy, Q&A

---

## Part I — Core Language

How to read this part: every section starts with the idea in plain words, then shows code you can paste into a scratch file, then lists the traps. Lines marked **Interview:** are short answers worth being able to say out loud.

### 1. Language Overview

#### Design Goals

Swift is a compiled, statically typed language built around three promises:

- **Safe by default.** Variables are initialized before use, array access is bounds-checked, integers trap on overflow, `nil` is modelled in the type system (`Optional`), and Swift 6 checks data races at compile time.
- **Fast.** It compiles to native code through LLVM, uses value types and generics that are specialized at compile time, and has no garbage collector (it uses ARC, automatic reference counting).
- **Expressive.** Type inference, closures, enums with payloads, protocols with default implementations, and `async`/`await` keep code short without hiding what it does.

Swift mixes several styles, and idiomatic code uses all of them:

| Style | What it looks like in Swift |
|---|---|
| Value-oriented | `struct` and `enum` for most models; copies are independent |
| Protocol-oriented | Describe capabilities with `protocol`, share code with protocol extensions |
| Object-oriented | `class` with single inheritance when you need identity or shared mutable state |
| Functional | `map`, `filter`, `reduce`, closures, immutability with `let` |
| Structured concurrency | `async`/`await`, task groups, actors |

#### Compilation Model

Swift source goes through the Swift compiler front end (parsing, type checking, SIL optimization) and then LLVM (machine code). There is no interpreter or JIT in a shipped app.

```bash
swift --version          # which toolchain am I using?
swift file.swift         # compile and run in one step (script mode)
swiftc file.swift -o app # compile to an executable
./app
```

Swift Package Manager (SwiftPM) is the standard build tool outside Xcode:

```bash
swift package init --type executable
swift build              # debug build into .build/
swift run                # build + run
swift test               # build + run tests
```

Full command reference: Part IV (§57–70).

Two build configurations matter in practice: **debug** (`-Onone`, fast to compile, easy to debug) and **release** (`-O`, optimized, whole-module). Always measure performance in release.

#### Runtime Model

A small runtime library ships with the OS (Apple platforms) or with your binary (Linux, Windows). It provides:

- **ARC**: retain/release for class instances, closures, and other heap objects.
- **Type metadata**: used by generics that were not specialized, `as?` casts, `Mirror`, and existentials (`any P`).
- **Dispatch**: how a call finds its implementation.

| Dispatch | Used for | Cost |
|---|---|---|
| Static (direct call) | Struct/enum methods, `final` or `private` members, specialized generics | Cheapest, can be inlined |
| V-table | Overridable class methods | One indirect jump |
| Witness table | Calls through a protocol-typed value (`any P`) or unspecialized generic | One indirect jump |
| Objective-C message send | `@objc dynamic` members, Objective-C classes | Slowest, most dynamic |

#### Memory Model

Swift has **value types** and **reference types**, and the difference drives most design decisions.

```swift
struct Point { var x: Int; var y: Int }       // value type
final class Box { var value = 0 }             // reference type

var p1 = Point(x: 1, y: 2)
var p2 = p1          // independent copy
p2.x = 99
print(p1.x)          // 1

let b1 = Box()
let b2 = b1          // second reference to the SAME object
b2.value = 99
print(b1.value)      // 99
```

- Value types (`struct`, `enum`, tuples) are copied on assignment. Each variable owns its own value, so there is no "spooky action at a distance".
- Reference types (`class`, `actor`, closures) are shared. Their lifetime is managed by ARC: the object is freed when the last strong reference goes away.
- `Array`, `Dictionary`, `Set`, and `String` are structs with **copy-on-write**: copying is O(1), and the real copy happens only when one of the copies is mutated.

#### Type System

| Property | Meaning |
|---|---|
| Static | Every expression has a type known at compile time |
| Strong | No implicit conversions between unrelated types (`Int` + `Double` does not compile) |
| Inferred | You rarely write types for locals; the compiler works them out |
| Nominal | Types are identified by name, not by shape (two structs with the same fields are different types) |
| Generic | Types and functions can be parameterized (`Array<Element>`) |
| Protocol-based | Capabilities are described by protocols; a type can adopt many |

```swift
let count = 3              // Int
let ratio = 0.5            // Double
// let bad = count * ratio // error: Int and Double don't mix
let ok = Double(count) * ratio   // conversions are explicit
```

#### Platform Support

- **Apple**: iOS, iPadOS, macOS, watchOS, tvOS, visionOS (Xcode toolchain).
- **Server and desktop**: Linux, Windows, FreeBSD.
- **Other targets**: WebAssembly, Android (official SDK since 6.3), microcontrollers through Embedded Swift (§55).

Code that must differ per platform uses compile-time conditions: `#if os(Linux)`, `#if canImport(UIKit)`.

**Interview:** "Swift is a statically typed, compiled language that defaults to value semantics and compile-time safety, uses ARC instead of a garbage collector, and since Swift 6 also proves data-race freedom at compile time."

---

### 2. Variables & Constants

#### Declaration

```swift
let maxRetries = 3                 // constant: bound exactly once
var attempt = 0                    // variable: can be reassigned

let name: String = "Bekir"         // explicit type annotation
var scores: [Int] = []             // annotation needed: an empty literal has no type on its own
let (width, height) = (390, 844)   // destructure a tuple
```

A `let` constant does not need its value on the same line; it must simply be assigned exactly once before it is read:

```swift
let label: String
if attempt == 0 { label = "first try" } else { label = "retry" }
```

#### Mutability

`let` vs `var` controls whether the *binding* can change. What that means for the data depends on whether the type is a value or a reference type.

```swift
struct User { var name: String }
final class Session { var token = "" }

let user = User(name: "A")
// user.name = "B"        // error: `user` is a let constant AND a value type, so the whole value is frozen

let session = Session()
session.token = "abc"      // OK: the reference is constant, the object it points to is still mutable
// session = Session()     // error: cannot rebind a let
```

**Rule of thumb:** start with `let`. The compiler warns when a `var` is never mutated. Immutable values are easier to reason about and are automatically safe to share across threads.

Methods that change a struct must be marked `mutating`, and can only be called on a `var`:

```swift
struct Counter {
    private(set) var value = 0          // readable everywhere, writable only inside the type
    mutating func increment() { value += 1 }
}
var counter = Counter()
counter.increment()
```

#### Type Inference

The compiler infers the type from the initial value. Literals have default types: integer literals become `Int`, floating-point literals become `Double`, string literals become `String`.

```swift
let a = 42          // Int
let b = 3.14        // Double (not Float)
let c = [1, 2, 3]   // [Int]
let d = ["a": 1]    // [String: Int]
let e: Float = 3.14 // annotation overrides the default
let f = 1 + 2.5     // Double: the literal 1 is inferred as Double here
```

Add an annotation when the default is not what you want, when a literal is empty (`[]`, `[:]`), or to speed up type checking of a long expression.

#### Scope Rules

A name is visible from its declaration to the end of the enclosing `{ }`. Inner scopes can **shadow** outer names, which is idiomatic for unwrapping optionals.

```swift
let value: Int? = 10

if let value {             // shadows the optional with the unwrapped Int inside this block
    print(value + 1)
}

func process(_ input: String?) {
    guard let input else { return }   // from here on, `input` is a non-optional String
    print(input.count)
}
```

Global variables and `static` properties are initialized lazily and thread-safely on first access.

#### Lifetime

- A local value type lives until its scope ends (the optimizer may end it earlier, after its last use).
- A class instance lives until its last strong reference disappears; then `deinit` runs.
- `defer` runs code when the current scope exits, however it exits. Use it for cleanup placed right next to the setup.

```swift
func readConfig(at path: String) throws -> String {
    let file = try openFile(path)
    defer { file.close() }             // runs on return AND on throw
    return try file.readAll()
}
```

Several `defer` blocks in one scope run in reverse order (last registered, first executed).

**Interview:** "`let` means the binding can't change. For a struct that freezes the whole value; for a class it only freezes the reference, and the object can still mutate."

---

### 3. Primitive Types

"Primitive" types in Swift are ordinary structs defined in the standard library. They have methods, conform to protocols, and can be extended.

#### Integer Types

| Type | Size | Use |
|---|---|---|
| `Int` | Word size (64-bit on all current platforms) | The default for counts, indices, loop variables |
| `UInt` | Word size, unsigned | Bit patterns, C interop; avoid for ordinary counts |
| `Int8`…`Int64`, `UInt8`…`UInt64` | Fixed | Binary formats, networking, C interop |
| `Int128`, `UInt128` | 128-bit `[6.0]` | Large IDs, wide arithmetic |

```swift
let million = 1_000_000            // underscores are just for readability
let hex = 0xFF, binary = 0b1010, octal = 0o17
Int.max                            // 9223372036854775807
UInt8.min ... UInt8.max            // 0...255

let small: UInt8 = 200
// let sum = small + 100           // runtime trap: overflow is checked, never silent
let wrapped = small &+ 100         // 44: explicit wrapping arithmetic
let (partial, didOverflow) = small.addingReportingOverflow(100)   // (44, true)

let wide = Int(small)              // widening still needs an explicit conversion
let narrowed = UInt8(exactly: 300) // nil: does not fit
let clamped = UInt8(clamping: 300) // 255

7 / 2                              // 3  (integer division truncates toward zero)
7 % 2                              // 1
-7 % 2                             // -1 (sign follows the dividend)
10.isMultiple(of: 5)               // true; clearer than % 5 == 0
```

Why `Int` everywhere: mixing integer types requires conversions at every step, and the standard library uses `Int` for `count` and indices. Use sized or unsigned types only when the *format* demands it.

#### Floating Point Types

```swift
let price: Double = 19.99          // 64-bit, about 15–17 significant decimal digits; the default
let ratio: Float = 0.25            // 32-bit, about 6–7 digits; graphics, large buffers
import CoreGraphics
let width: CGFloat = 320           // UI geometry; converts to and from Double implicitly on 64-bit

0.1 + 0.2 == 0.3                   // false: binary floating point cannot represent 0.1 exactly
abs((0.1 + 0.2) - 0.3) < 1e-9      // compare with a tolerance instead

(2.5).rounded()                    // 3.0  (.toNearestOrAwayFromZero)
(2.5).rounded(.toNearestOrEven)    // 2.0  (banker's rounding)
(2.7).rounded(.down)               // 2.0
Int(2.9)                           // 2    (truncates toward zero)
Double.pi, Double.infinity, Double.nan
Double.nan == Double.nan           // false; test with .isNaN
```

For money, use `Decimal` (Foundation) or store integer minor units (cents). Never `Double`.

#### Boolean

`Bool` is `true` or `false`. There is no implicit truthiness: `if count { }` does not compile, you write `if count > 0`.

```swift
var isEnabled = false
isEnabled.toggle()                    // true

let canSubmit = isEnabled && !name.isEmpty    // && and || short-circuit left to right
let allValid = [3, 5, 8].allSatisfy { $0 > 0 }
let anyEven  = [3, 5, 8].contains { $0.isMultiple(of: 2) }
```

#### Character

A `Character` is one **user-perceived character** (an extended grapheme cluster). It may be built from several Unicode scalars, which is why Swift strings behave correctly with emoji and accents.

```swift
let letter: Character = "A"
let flag: Character = "🇹🇷"          // two Unicode scalars, ONE Character
let accented: Character = "é"        // may be "e" + combining accent: still one Character

letter.isLetter; letter.isNumber; letter.isWhitespace; letter.isUppercase
letter.asciiValue                    // Optional(65); nil for non-ASCII
Character("7").wholeNumberValue      // Optional(7)
letter.lowercased()                  // "a" (returns String: case mapping can change length)

// Letter arithmetic for algorithm problems goes through scalars or ASCII
let offset = Int(Character("c").asciiValue! - Character("a").asciiValue!)   // 2
let shifted = Character(UnicodeScalar(UInt8(ascii: "a") + 3))               // "d"
```

#### Optional Types

`Optional<Wrapped>` is an enum with two cases: `.none` (written `nil`) and `.some(value)`. `T?` is shorthand for `Optional<T>`. It forces every "might be missing" situation to be handled before the value is used.

```swift
var nickname: String? = nil
nickname = "Beko"

// 1. Optional binding: unwrap into a new constant for a scope
if let nickname {                      // shorthand for `if let nickname = nickname`
    print(nickname.count)
}

// 2. guard: unwrap or leave early; the unwrapped value stays available afterwards
func greet(_ name: String?) -> String {
    guard let name, !name.isEmpty else { return "Hello, guest" }
    return "Hello, \(name)"
}

// 3. Nil-coalescing: provide a default
let display = nickname ?? "Anonymous"

// 4. Optional chaining: the whole chain becomes nil if any link is nil
let length = nickname?.count              // Int?
let upper = nickname?.uppercased().first  // Character?

// 5. Transform without unwrapping
let shout = nickname.map { $0.uppercased() }   // String?  (closure runs only for .some)
let number = Optional("42").flatMap(Int.init)  // Int?     (flatMap avoids Int??)

// 6. Force unwrap: crashes on nil. Only when nil is a programmer error.
let url = URL(string: "https://swift.org")!

// 7. Pattern matching
switch nickname {
case .some(let value) where value.count > 10: print("long")
case let value?: print(value)             // `value?` is sugar for .some(value)
case nil: print("none")
}
```

Implicitly unwrapped optionals (`String!`) behave like optionals that are force-unwrapped on every use. They exist for two-phase initialization such as `@IBOutlet`; avoid them in new code.

Comparing and collecting optionals:

```swift
let values: [Int?] = [1, nil, 3]
values.compactMap { $0 }        // [1, 3]  drops nils and unwraps
nickname == "Beko"              // works: the right side is promoted to Optional
```

**Interview:** "An optional is an enum, not a null pointer. The compiler makes me unwrap it, so 'forgot to check for nil' becomes a compile error instead of a crash."

---

### 4. Strings & Text Processing

#### String Basics

`String` is a value type (copy-on-write) storing UTF-8. It is a collection of `Character`s.

```swift
let greeting = "Hello"
var message = greeting + ", world"     // concatenation creates a new string
message += "!"                         // append in place
let name = "Bekir", age = 30
let line = "\(name) is \(age) years old"          // interpolation: any expression inside \( )

let multiline = """
    Dear \(name),
      indentation relative to the closing delimiter is kept.
    """                                 // leading whitespace up to the closing """ is stripped

let raw = #"A raw string keeps \n and "quotes" literally; interpolate with \#(name)"#

message.isEmpty; message.count          // count is O(n): it walks grapheme clusters
message.uppercased(); message.lowercased()
message.hasPrefix("Hello"); message.hasSuffix("!")
```

#### Unicode Support

The same string can be viewed at different levels. Pick the view that matches the task.

```swift
let word = "café 🇹🇷"
word.count                   // 6   Characters (what a user sees)
word.unicodeScalars.count    // 7   Unicode scalars (the flag is two)
word.utf16.count             // 9   UTF-16 code units (what NSString / JavaScript count)
word.utf8.count              // 14  bytes

// Canonical equivalence: different scalar sequences, same text
let precomposed = "\u{00E9}"           // é
let decomposed = "e\u{0301}"           // e + combining acute accent
precomposed == decomposed              // true
```

#### Indexing

Characters have variable width, so a string cannot be indexed by `Int` in O(1). You move a `String.Index` instead.

```swift
let text = "Swift"
text.first                                     // Optional("S")
text.last                                      // Optional("t")
text[text.startIndex]                          // "S"
// text[text.endIndex]                         // crash: endIndex is one PAST the last character

let third = text.index(text.startIndex, offsetBy: 2)
text[third]                                    // "i"
let safe = text.index(text.startIndex, offsetBy: 10, limitedBy: text.endIndex)   // nil instead of crashing
text.index(before: text.endIndex)              // index of the last character
text.firstIndex(of: "f")                       // String.Index?
```

When you need random access by integer (most algorithm problems), convert once:

```swift
let chars = Array(text)       // [Character], O(n) once, then chars[i] is O(1)
let bytes = Array(text.utf8)  // [UInt8], fastest when the input is ASCII
```

#### Slicing

```swift
let sentence = "The quick brown fox"
sentence.prefix(3)                        // "The"
sentence.suffix(3)                        // "fox"
sentence.dropFirst(4)                     // "quick brown fox"
sentence.dropLast(4)                      // "The quick brown"

let start = sentence.index(sentence.startIndex, offsetBy: 4)
let end = sentence.index(start, offsetBy: 5)
sentence[start..<end]                     // "quick"
sentence[start...]                        // "quick brown fox" (one-sided range)
```

#### Substrings

Slicing returns `Substring`, a view that **shares the original string's storage**. That makes slicing cheap, but a small substring keeps the whole original alive.

```swift
let slice = sentence.prefix(3)            // Substring
let owned = String(slice)                 // copy into its own storage before storing long-term

func shout(_ s: some StringProtocol) -> String { s.uppercased() }   // accepts String and Substring
```

Rule: use `Substring` for short-lived intermediate work, convert to `String` before storing it in a property or returning it from an API.

#### Prefix / Suffix

```swift
let path = "/users/42/profile.json"
path.hasPrefix("/users")                             // true
path.hasSuffix(".json")                              // true
path.prefix(while: { $0 != "." })                    // "/users/42/profile"
path.drop(while: { $0 == "/" })                      // "users/42/profile.json"
path.commonPrefix(with: "/users/43")                 // "/users/4" (Foundation)

var id = "user_42"
if id.hasPrefix("user_") { id.removeFirst("user_".count) }   // "42"
```

#### Search

```swift
let log = "ERROR: disk full at /dev/sda1"
log.contains("disk")                                  // true
log.contains { $0.isNumber }                          // true
log.firstIndex(of: ":")                               // String.Index?
log.range(of: "disk")                                 // Range<String.Index>?
log.localizedCaseInsensitiveContains("error")         // true (Foundation): use for user-facing search
log.firstRange(of: "full")                            // standard library, no Foundation needed
log.ranges(of: "/")                                   // all occurrences
```

#### Replace

```swift
let cleaned = log.replacingOccurrences(of: "ERROR", with: "E")    // Foundation
let masked = log.replacing(/\d+/, with: "#")                      // regex, standard library
var mutable = "a-b-c"
mutable.replace("-", with: "+")                                   // in place
mutable.removeAll { $0 == "+" }                                   // "abc"
let trimmed = "  padded \n".trimmingCharacters(in: .whitespacesAndNewlines)
```

#### Splitting

```swift
let csv = "a,b,,c"
csv.split(separator: ",")                                  // ["a", "b", "c"]      [Substring], empty parts dropped
csv.split(separator: ",", omittingEmptySubsequences: false)// ["a", "b", "", "c"]
csv.split(separator: ",", maxSplits: 1)                    // ["a", "b,,c"]
csv.components(separatedBy: ",")                           // ["a", "b", "", "c"]   [String] (Foundation)
"one two\tthree".split(whereSeparator: \.isWhitespace)     // ["one", "two", "three"]
"line1\nline2".split(separator: "\n")                      // lines
```

#### Joining

```swift
["a", "b", "c"].joined(separator: ", ")           // "a, b, c"
[1, 2, 3].map(String.init).joined(separator: "-") // "1-2-3"
String(repeating: "ab", count: 3)                 // "ababab"
String("hello".reversed())                        // "olleh"
```

#### Regex

Swift has first-class regular expressions `[5.7]`: literals are checked at compile time and captures are strongly typed.

```swift
let input = "Order #1042 shipped on 2026-11-16"

// Regex literal: the output type is a tuple (whole match, capture 1, …)
if let match = input.firstMatch(of: /#(\d+)/) {
    let orderID = Int(match.1)                     // match.1 is Substring
    print(orderID ?? 0)                            // 1042
}

// Named captures
let datePattern = /(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})/
if let m = input.firstMatch(of: datePattern) {
    print(m.year, m.month, m.day)                  // 2026 11 16
}

input.contains(/shipped|delivered/)                // true
input.matches(of: /\d+/).map { String($0.0) }      // ["1042", "2026", "11", "16"]
"a1b22c".split(separator: /\d+/)                   // ["a", "b", "c"]
let looksLikeEmail = "me@site.com".wholeMatch(of: /\w+@\w+\.\w+/) != nil   // whole-string validation

// RegexBuilder: readable, composable, typed transforms
import RegexBuilder
let orderRegex = Regex {
    "#"
    Capture { OneOrMore(.digit) } transform: { Int($0)! }
}
if let m = input.firstMatch(of: orderRegex) { print(m.1 + 1) }   // 1043: already an Int
```

#### Formatting

```swift
import Foundation

// FormatStyle (iOS 15+): type-safe and locale-aware. Prefer it for anything users see.
1234567.89.formatted()                                      // "1,234,567.89" (depends on locale)
0.256.formatted(.percent.precision(.fractionLength(1)))     // "25.6%"
19.99.formatted(.currency(code: "TRY"))                     // "₺19.99"
42.formatted(.number.precision(.integerLength(5)))          // "00042"
Date.now.formatted(date: .abbreviated, time: .shortened)    // "16 Nov 2026 at 23:01"
Date.now.formatted(.iso8601)                                // "2026-11-16T20:01:00Z"
["a", "b", "c"].formatted(.list(type: .and))                // "a, b, and c"
Measurement(value: 5, unit: UnitLength.kilometers).formatted()

// Fixed formats for logs and algorithm output
String(format: "%.2f", 3.14159)                             // "3.14"
String(format: "%05d", 42)                                  // "00042"
String(255, radix: 16)                                      // "ff"
String(5, radix: 2)                                         // "101"
Int("ff", radix: 16)                                        // Optional(255)

// Padding without Foundation
let padded = String(repeating: "0", count: max(0, 5 - "42".count)) + "42"
```

Machine-readable dates (APIs, files) should use `.iso8601` or a fixed `en_US_POSIX` locale, never the user's locale.

#### Performance Notes

- `count`, `index(_:offsetBy:)`, and `String(text.reversed())` are **O(n)**. Calling them inside a loop makes the loop O(n²).
- Convert to `Array(text)` or `Array(text.utf8)` once when you need integer indexing.
- Build long strings with `append` or `joined()`, and call `reserveCapacity` when the size is known. Repeated `+` in a loop reallocates.
- Strings of up to 15 UTF-8 bytes are stored inline with no heap allocation.
- `==` compares by canonical equivalence; comparing `utf8` views is a faster byte comparison when you know both sides are normalized.

**Interview:** "Swift strings are collections of grapheme clusters, so indexing is O(n) and uses `String.Index`. That is the price of always being Unicode-correct; for algorithms I convert to an array once."

---

### 5. Collections

Three core collections, all generic structs with value semantics and copy-on-write.

| | `Array<Element>` | `Dictionary<Key, Value>` | `Set<Element>` |
|---|---|---|---|
| Order | Ordered, by index | Unordered | Unordered |
| Duplicates | Allowed | Keys unique | Unique |
| Requirement | None | `Key: Hashable` | `Element: Hashable` |
| Typical use | Sequences, stacks | Lookup by key, counting | Membership tests, de-duplication |

#### Arrays

##### Declaration

```swift
var numbers = [1, 2, 3]                          // [Int], inferred
var names: [String] = []                         // empty: annotation required
let zeros = [Int](repeating: 0, count: 5)        // [0, 0, 0, 0, 0]
let grid = [[Int]](repeating: [Int](repeating: 0, count: 3), count: 2)   // 2 rows × 3 columns
let range = Array(1...5)                         // [1, 2, 3, 4, 5]
let letters = Array("abc")                       // ["a", "b", "c"]  [Character]
let squares = (1...4).map { $0 * $0 }            // [1, 4, 9, 16]
```

##### Access

```swift
let items = ["a", "b", "c", "d"]
items[0]                       // "a"   (crashes if out of range)
items.first                    // Optional("a")  safe for empty arrays
items.last                     // Optional("d")
items.count; items.isEmpty     // prefer isEmpty over count == 0
items.indices                  // 0..<4
items.contains("c")            // true, O(n)
items.firstIndex(of: "c")      // Optional(2)
items.first { $0 > "b" }       // Optional("c")
items.randomElement()          // Optional
items.min(); items.max()       // Optional

// Safe subscript helper worth knowing
extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
items[safe: 10]                // nil instead of a crash
```

##### Mutation

```swift
var stack = [1, 2, 3]
stack.append(4)                        // amortized O(1)
stack.append(contentsOf: [5, 6])
stack += [7]
stack.insert(0, at: 0)                 // O(n): shifts everything
stack.removeLast()                     // O(1), returns the element, crashes when empty
stack.popLast()                        // O(1), returns Optional
stack.removeFirst()                    // O(n)
stack.remove(at: 1)                    // O(n)
stack.removeAll { $0.isMultiple(of: 2) }
stack.swapAt(0, 1)
stack.reverse()                        // in place;  reversed() returns a view
stack.shuffle()
stack.reserveCapacity(1_000)           // avoid repeated reallocation when the size is known
stack.removeAll(keepingCapacity: true) // empty it but reuse the buffer
```

##### Slicing

A slice (`ArraySlice`) is a view into the original array that **keeps the original indices**.

```swift
let data = [10, 20, 30, 40, 50]
let middle = data[1...3]         // ArraySlice [20, 30, 40]
middle.startIndex                // 1, NOT 0
middle[1]                        // 20
let copy = Array(middle)         // re-based to 0 and independently owned

data.prefix(2)                   // [10, 20]
data.suffix(2)                   // [40, 50]
data.dropFirst()                 // [20, 30, 40, 50]
data.prefix(while: { $0 < 30 })  // [10, 20]
data[2...]                       // [30, 40, 50]
```

##### Sorting

```swift
var nums = [3, 1, 2]
nums.sort()                                // in place, ascending
nums.sort(by: >)                           // descending
let sorted = nums.sorted()                 // returns a new array

struct Player { let name: String; let score: Int }
let players = [Player(name: "B", score: 10), Player(name: "A", score: 10), Player(name: "C", score: 7)]

players.sorted { $0.score > $1.score }                            // by one key
players.sorted { ($0.score, $1.name) > ($1.score, $0.name) }      // score descending, then name ascending
players.sorted(using: [KeyPathComparator(\.score, order: .reverse), KeyPathComparator(\.name)])   // Foundation
players.max { $0.score < $1.score }                               // best player without sorting, O(n)
```

`sort` is O(n log n). The current implementation is stable (equal elements keep their order), although the documentation does not promise it. The closure must be a strict weak ordering: return `false` for equal elements.

##### Filtering / Mapping / Reducing

```swift
let values = [1, 2, 3, 4, 5, 6]
values.filter { $0.isMultiple(of: 2) }            // [2, 4, 6]
values.map { $0 * 10 }                            // [10, 20, …]
values.reduce(0, +)                               // 21
values.reduce(into: [:]) { counts, n in           // build a collection without copying on every step
    counts[n % 3, default: 0] += 1
}                                                 // [1: 2, 2: 2, 0: 2]
["1", "x", "3"].compactMap(Int.init)              // [1, 3]: map + drop nils
[[1, 2], [3]].flatMap { $0 }                      // [1, 2, 3]: map + flatten one level
values.allSatisfy { $0 > 0 }                      // true
values.count(where: { $0 > 3 })                   // 3  [6.0]
values.first(where: { $0 > 3 })                   // Optional(4)
zip(values, values.dropFirst()).map { $1 - $0 }   // differences between neighbours
values.enumerated().map { "\($0.offset):\($0.element)" }
values.lazy.filter { $0 > 2 }.map { $0 * 2 }.first    // lazy: stops as soon as one result exists
```

##### Common Interview Patterns

```swift
// Two pointers: is the string a palindrome, ignoring non-alphanumerics?
func isPalindrome(_ s: String) -> Bool {
    let chars = Array(s.lowercased().filter { $0.isLetter || $0.isNumber })
    var left = 0, right = chars.count - 1
    while left < right {
        if chars[left] != chars[right] { return false }
        left += 1; right -= 1
    }
    return true
}

// Sliding window: longest substring without repeating characters
func lengthOfLongestSubstring(_ s: String) -> Int {
    var lastSeen = [Character: Int]()
    var start = 0, best = 0
    for (i, ch) in s.enumerated() {
        if let previous = lastSeen[ch], previous >= start { start = previous + 1 }
        lastSeen[ch] = i
        best = max(best, i - start + 1)
    }
    return best
}

// Prefix sums: answer many range-sum queries in O(1) each
let source = [3, 1, 4, 1, 5]
let prefix = source.reduce(into: [0]) { $0.append($0.last! + $1) }   // [0, 3, 4, 8, 9, 14]
let sum1to3 = prefix[4] - prefix[1]                                   // 1 + 4 + 1 = 6

// Two sum with a dictionary: O(n)
func twoSum(_ nums: [Int], _ target: Int) -> (Int, Int)? {
    var indexByValue = [Int: Int]()
    for (i, n) in nums.enumerated() {
        if let j = indexByValue[target - n] { return (j, i) }
        indexByValue[n] = i
    }
    return nil
}
```

#### Dictionaries

##### Declaration

```swift
var ages = ["Ada": 36, "Linus": 54]                  // [String: Int]
var cache: [URL: Data] = [:]
let byID = Dictionary(uniqueKeysWithValues: players.map { ($0.name, $0) })   // crashes on duplicate keys
let merged = Dictionary([("a", 1), ("a", 2)], uniquingKeysWith: +)            // ["a": 3]
let grouped = Dictionary(grouping: players, by: \.score)                      // [Int: [Player]]
```

##### Access

A subscript lookup returns an **optional**, because the key may be missing.

```swift
ages["Ada"]                       // Optional(36)
ages["Nobody"]                    // nil
ages["Nobody", default: 0]        // 0: non-optional
ages.keys.sorted()                // keys/values are views; sort for a stable order
ages.count; ages.isEmpty
ages.contains { $0.value > 50 }
ages.first { $0.value > 50 }?.key
```

##### Mutation

```swift
ages["Grace"] = 85                           // insert or update
ages["Ada"] = nil                            // remove
let old = ages.updateValue(55, forKey: "Linus")   // returns the previous value (Optional)
ages.removeValue(forKey: "Grace")            // returns the removed value (Optional)
ages["Ada", default: 0] += 1                 // read-modify-write in ONE hash lookup
ages.merge(["Ken": 81, "Ada": 37]) { current, new in new }    // resolve conflicts with a closure
let adults = ages.filter { $0.value >= 18 }  // still a dictionary
let doubled = ages.mapValues { $0 * 2 }      // keys kept, values transformed
let parsed = ["a": "1", "b": "x"].compactMapValues(Int.init)   // ["a": 1]
```

##### Iteration

Dictionary order is **not defined** and can change between runs. Sort when order matters.

```swift
for (name, age) in ages { print(name, age) }
for name in ages.keys.sorted() { print(name, ages[name]!) }
for (name, age) in ages.sorted(by: { $0.value > $1.value }) { print(name, age) }
```

##### Frequency Map

```swift
let word = "mississippi"
let counts = word.reduce(into: [Character: Int]()) { $0[$1, default: 0] += 1 }
// ["m": 1, "i": 4, "s": 4, "p": 2]
let mostCommon = counts.max { $0.value < $1.value }?.key

// Anagram check
func isAnagram(_ a: String, _ b: String) -> Bool {
    a.count == b.count && Dictionary(a.map { ($0, 1) }, uniquingKeysWith: +)
                       == Dictionary(b.map { ($0, 1) }, uniquingKeysWith: +)
}

// Group anagrams
let words = ["eat", "tea", "tan", "ate", "nat"]
let groups = Dictionary(grouping: words) { String($0.sorted()) }.values   // [["eat","tea","ate"], ["tan","nat"]]
```

#### Sets

```swift
var seen: Set<Int> = [1, 2, 3]
seen.insert(3)                      // (inserted: false, memberAfterInsert: 3): no duplicates
seen.contains(2)                    // O(1) average
seen.remove(1)                      // returns the removed element (Optional)

let a: Set = [1, 2, 3, 4], b: Set = [3, 4, 5]
a.union(b)                          // {1, 2, 3, 4, 5}: sets are unordered, so printing may show any order
a.intersection(b)                   // {3, 4}
a.subtracting(b)                    // {1, 2}
a.symmetricDifference(b)            // {1, 2, 5}
a.isSubset(of: b); a.isSuperset(of: [1, 2]); a.isDisjoint(with: [9])

let unique = Array(Set([3, 1, 3, 2]))                    // de-duplicate, order lost
var order = Set<Int>()
let uniqueInOrder = [3, 1, 3, 2].filter { order.insert($0).inserted }   // [3, 1, 2] order kept
```

To put your own type in a `Set` or use it as a dictionary key, make it `Hashable`. For structs and enums whose members are all `Hashable`, the conformance is synthesized: just write `: Hashable`.

#### Collection Complexity

| Operation | Array | Dictionary / Set |
|---|---|---|
| Access by index / key | O(1) | O(1) average |
| Search by value | O(n) | O(1) average (`contains` on a set, key lookup) |
| Append | O(1) amortized | — |
| Insert / remove at end | O(1) | O(1) average |
| Insert / remove at front or middle | O(n) | — |
| Iterate | O(n) | O(n) |
| Sort | O(n log n) | — |

"Amortized O(1)" means an occasional append is O(n) (the buffer doubles), but the average over many appends is constant.

Other collections worth naming in an interview: `ContiguousArray`, `ArraySlice`, `Range`, `ClosedRange`, `Substring`, `KeyValuePairs`, and from the **swift-collections** package `Deque`, `OrderedSet`, `OrderedDictionary`, `Heap`.

**Interview:** "All three are value types with copy-on-write. I pick by access pattern: index → array, key → dictionary, membership → set."

---

### 6. Iteration & Ranges

#### For Loops

`for`-`in` works on anything that conforms to `Sequence`.

```swift
for n in [10, 20, 30] { print(n) }
for i in 0..<3 { print(i) }                    // 0, 1, 2
for ch in "abc" { print(ch) }
for (key, value) in ["a": 1] { print(key, value) }
for _ in 1...3 { print("tick") }               // `_` when the value is not needed

for n in 1...10 where n.isMultiple(of: 3) { print(n) }   // filter in the loop header
for case let n? in [1, nil, 3] { print(n) }              // only the non-nil elements

outer: for i in 0..<3 {                        // labelled loop: break/continue an outer loop
    for j in 0..<3 {
        if j == 2 { continue outer }
        if i == 2 { break outer }
        print(i, j)
    }
}
```

#### While Loops

Use `while` when the number of iterations is not known up front.

```swift
var remaining = 3
while remaining > 0 {
    remaining -= 1
}

var stack = [1, 2, 3]
while let top = stack.popLast() {              // loop until the optional is nil
    print(top)
}

var queue = [0], head = 0
while head < queue.count {                     // index-based queue: O(1) "dequeue" without removeFirst
    let current = queue[head]; head += 1
    if current < 3 { queue.append(current + 1) }
}
```

#### Repeat While

The body runs at least once; the condition is checked afterwards.

```swift
var attempts = 0
repeat {
    attempts += 1
} while attempts < 3 && !tryConnect()
```

#### Ranges

```swift
1...5                         // ClosedRange: 1, 2, 3, 4, 5
1..<5                         // Range (half-open): 1, 2, 3, 4
...5; ..<5; 5...              // one-sided ranges, mainly for subscripts: array[2...]
(1...5).contains(3)           // true
(1..<5).count                 // 4
(1...5).reversed()            // 5, 4, 3, 2, 1
(0..<10).randomElement()
Int.random(in: 1...6)
"a"..."z" ~= "k"              // true: ranges of Comparable values work for matching, not iteration

stride(from: 0, to: 10, by: 2)          // 0, 2, 4, 6, 8        (excludes 10)
stride(from: 10, through: 0, by: -5)    // 10, 5, 0             (includes 0)
stride(from: 0.0, to: 1.0, by: 0.25)    // works with floating point

(0..<5).clamped(to: 2..<10)             // 2..<5
(1...3).overlaps(3...5)                 // true
```

A range like `5...1` crashes at run time (lower bound must be ≤ upper bound). Guard first or use `stride`.

#### Enumerated Iteration

```swift
let fruits = ["apple", "banana"]
for (index, fruit) in fruits.enumerated() {     // (offset, element) pairs
    print(index, fruit)
}
```

`enumerated()` produces offsets starting at 0, which equal the indices only for zero-based arrays. For slices or other collections, pair real indices instead:

```swift
let slice = fruits[1...]
for (index, fruit) in zip(slice.indices, slice) { print(index, fruit) }   // 1 banana
for index in fruits.indices { print(index, fruits[index]) }
```

#### Functional Iteration

```swift
fruits.forEach { print($0) }      // cannot break/continue; `return` only skips the current element
let lengths = fruits.map(\.count) // key path as a function
zip(fruits, [3, 5]).forEach { print($0, $1) }       // walk two sequences together; stops at the shorter

// sequence(first:next:) builds a sequence from a rule
let powers = sequence(first: 1) { $0 < 100 ? $0 * 2 : nil }      // 1, 2, 4, …, 128
for node in sequence(first: listHead, next: \.next) { print(node.value) }   // walk a linked list
```

Prefer `for`-`in` when you need `break`, `continue`, `return`, `await`, or `try`; prefer `map`/`filter`/`reduce` when you are transforming data into a new value.

---

### 7. Functions

#### Declaration

```swift
func area(width: Double, height: Double) -> Double {
    width * height                 // a single expression is returned implicitly
}

func log(_ message: String) {      // no arrow: returns Void, which is the empty tuple ()
    print("[LOG] \(message)")
}

func minMax(of values: [Int]) -> (min: Int, max: Int)? {     // labelled tuple for multiple results
    guard let first = values.first else { return nil }
    return values.dropFirst().reduce((first, first)) { (Swift.min($0.0, $1), Swift.max($0.1, $1)) }
}
if let bounds = minMax(of: [3, 1, 4]) { print(bounds.min, bounds.max) }
```

#### Parameters

Each parameter has an **argument label** (used by the caller) and a **parameter name** (used inside). By default they are the same.

```swift
func move(from start: Int, to end: Int) { }      // label `from`, name `start`
move(from: 1, to: 5)                             // reads like a sentence

func square(_ x: Int) -> Int { x * x }           // `_` removes the label
square(4)

func send(_ message: String, to recipient: String, retries: Int = 3) { }
send("hi", to: "Ada")
```

Parameters are constants inside the function. Labels are part of the function's name: `move(from:to:)` and `move(by:)` are different functions (overloads).

#### Default Values

```swift
func fetch(page: Int = 1, pageSize: Int = 20, sortedBy key: String = "date") { }
fetch()
fetch(pageSize: 50)                  // skip any defaulted parameter by name
```

Defaults are evaluated at the **call site**, each time the function is called without that argument. That is how `#file`, `#line`, and `#function` capture the caller's location:

```swift
func assertPositive(_ n: Int, file: StaticString = #file, line: UInt = #line) {
    precondition(n > 0, "not positive", file: file, line: line)
}
```

#### Variadic Arguments

```swift
func total(_ numbers: Int...) -> Int { numbers.reduce(0, +) }   // `numbers` is [Int] inside
total(1, 2, 3)
total()                                                          // empty array
```

You cannot pass an existing array to a variadic parameter; offer an array overload when both are useful.

#### Inout Parameters

`inout` lets a function modify the caller's variable. Semantically the value is copied in, modified, and copied back when the function returns (the compiler usually optimizes this to in-place access).

```swift
func increment(_ value: inout Int, by amount: Int = 1) { value += amount }

var score = 10
increment(&score)                 // `&` marks the mutation at the call site
increment(&score, by: 5)

var pair = [1, 2]
// swap(&pair[0], &pair[1])       // error: overlapping accesses to `pair`
pair.swapAt(0, 1)                 // the supported way
```

The commented line shows the **law of exclusivity**: two simultaneous modifying accesses to the same variable are not allowed.

#### Function References

Functions are first-class values with types like `(Int, Int) -> Int`.

```swift
func add(_ a: Int, _ b: Int) -> Int { a + b }

let operation: (Int, Int) -> Int = add
operation(2, 3)                                  // 5: labels are not part of the function type

let scale = Double.init(_:) as (Int) -> Double   // disambiguate an overload with `as`
["1", "2"].compactMap(Int.init)                  // initializers are functions too
[1, 2, 3].reduce(0, +)                           // operators are functions too
let lengths = ["a", "bb"].map(\.count)           // key path used as (String) -> Int

struct Greeter { func greet(_ name: String) -> String { "Hi \(name)" } }
let greet = Greeter().greet                      // method bound to an instance: (String) -> String
```

#### Higher Order Functions

A higher-order function takes or returns another function.

```swift
func makeMultiplier(_ factor: Int) -> (Int) -> Int {
    { $0 * factor }                              // returns a closure that captured `factor`
}
let triple = makeMultiplier(3)
triple(7)                                        // 21

// `throws`, not `rethrows`: a rethrows function may only throw errors thrown by its closure,
// and this one throws the error it saved itself
func retry<T>(times: Int, _ work: () throws -> T) throws -> T {
    var lastError: Error?
    for _ in 0..<times {
        do { return try work() } catch { lastError = error }
    }
    throw lastError!
}

func compose<A, B, C>(_ f: @escaping (A) -> B, _ g: @escaping (B) -> C) -> (A) -> C {
    { g(f($0)) }
}
let parseThenDouble = compose({ Int($0) ?? 0 }, { $0 * 2 })
parseThenDouble("21")                            // 42
```

Other function features in one place:

```swift
@discardableResult func save() -> Bool { true }  // caller may ignore the result without a warning
func crash() -> Never { fatalError("unreachable") }   // never returns
func outer() { func helper() { }; helper() }     // nested functions can capture outer locals
```

**Interview:** "Argument labels are part of the function name, defaults are evaluated at the call site, and `inout` is copy-in copy-out with exclusive access."

---

### 8. Closures

A closure is an unnamed function that can **capture** variables from the place where it was created. Functions and closures have the same types and are interchangeable.

#### Syntax

Swift lets you shorten a closure step by step. All of these are equivalent:

```swift
let numbers = [3, 1, 2]

numbers.sorted(by: { (a: Int, b: Int) -> Bool in return a < b })   // full form
numbers.sorted(by: { a, b in return a < b })                        // types inferred from context
numbers.sorted(by: { a, b in a < b })                               // implicit return (single expression)
numbers.sorted(by: { $0 < $1 })                                     // shorthand argument names
numbers.sorted { $0 < $1 }                                          // trailing closure
numbers.sorted(by: <)                                               // an operator is already a function
```

Readability rule: use `$0` for short, obvious closures; name the parameters when the body has more than one line or nests another closure.

```swift
// Multiple trailing closures: the first is unlabelled, the rest are labelled
UIView.animate(withDuration: 0.3) {
    view.alpha = 0
} completion: { _ in
    view.removeFromSuperview()
}

// A closure stored in a variable and called immediately to build a value
let formatter: DateFormatter = {
    let f = DateFormatter()
    f.dateStyle = .medium
    return f
}()
```

#### Capturing

A closure keeps the variables it uses alive, and it captures **variables, not values**: it sees later changes and its own changes are visible outside.

```swift
func makeCounter() -> () -> Int {
    var count = 0                       // lives on the heap because the closure escapes with it
    return {
        count += 1
        return count
    }
}
let next = makeCounter()
next(); next()                          // 1, 2: state persists between calls
let other = makeCounter()
other()                                 // 1: each call to makeCounter has its own `count`

var x = 1
let readX = { print(x) }
x = 2
readX()                                 // 2: the variable was captured, not the value 1
```

#### Capture List

A capture list `[ ... ]` copies a value at creation time, or changes how a reference is held.

```swift
var y = 1
let readY = { [y] in print(y) }         // captures the VALUE of y now
y = 2
readY()                                 // 1

final class Downloader {
    var onFinish: (() -> Void)?
    var progress = 0.0

    func start() {
        // self → onFinish → closure → self would be a retain cycle. Break it with weak.
        onFinish = { [weak self] in
            guard let self else { return }      // the object may be gone by the time this runs
            self.progress = 1.0
        }
    }
}
```

| Capture | Keeps object alive? | If the object is gone |
|---|---|---|
| (default) strong | Yes | — |
| `[weak self]` | No | `self` is `nil`; handle it |
| `[unowned self]` | No | Crash; use only when the closure cannot outlive the object |

You only need `weak` when a cycle is possible: the object (directly or indirectly) stores the closure. A closure passed to `map`, `UIView.animate`, or `Task { }` that finishes on its own does not create a permanent cycle.

#### Escaping Closures

A closure parameter is **non-escaping** by default: it must be called before the function returns and cannot be stored. Mark it `@escaping` when it is stored or called later.

```swift
func transform(_ values: [Int], with f: (Int) -> Int) -> [Int] { values.map(f) }   // non-escaping

final class EventBus {
    private var handlers: [(String) -> Void] = []
    func subscribe(_ handler: @escaping (String) -> Void) {      // stored → must be @escaping
        handlers.append(handler)
    }
}
```

Why the distinction matters: non-escaping closures can be allocated on the stack and may use `self` implicitly. In an escaping closure inside a **class**, you must write `self.` explicitly (or capture `[self]`), so that the possibility of a retain cycle is visible in the code. Structs and enums do not need it.

#### Autoclosure

`@autoclosure` wraps an argument expression in a closure automatically, so it is evaluated only if and when the function calls it.

```swift
func logDebug(_ message: @autoclosure () -> String) {
    #if DEBUG
    print(message())                 // the string is built only in debug builds
    #endif
}
logDebug("State: \(expensiveDescription())")     // call site looks like a normal argument

// The standard library uses it for short-circuiting: the right side of && and ?? is an autoclosure
func or(_ lhs: Bool, _ rhs: @autoclosure () -> Bool) -> Bool { lhs ? true : rhs() }
```

#### Async Closures

```swift
let load: () async throws -> Data = {
    try await URLSession.shared.data(from: endpoint).0
}
let data = try await load()

func measure<T>(_ work: () async throws -> T) async rethrows -> (T, Duration) {
    let clock = ContinuousClock()
    let start = clock.now
    let result = try await work()
    return (result, clock.now - start)
}

Task { @MainActor in title = "Loaded" }         // closure annotated to run on the main actor
let handler: @Sendable (Int) -> Void = { print($0) }   // safe to call from any thread: captures must be Sendable
```

**Interview:** "Closures capture variables by reference, so I use a capture list to snapshot values or to hold `self` weakly when the object stores the closure. `@escaping` marks closures that outlive the call."

---

### 9. Error Handling

Swift separates three kinds of failure. Choosing the right one is an API design decision.

| Mechanism | Use when |
|---|---|
| `Optional` (`nil`) | Absence is normal and needs no explanation: `Int("abc")`, `dict[key]` |
| `throws` | The operation can fail for reasons the caller should know and handle |
| `precondition` / `fatalError` | A programmer error; continuing would be wrong |

#### Throwing Errors

Any type conforming to `Error` can be thrown. Enums are the usual choice because callers can switch over the cases.

```swift
enum ValidationError: Error, Equatable {
    case empty(field: String)
    case tooShort(field: String, minimum: Int)
    case invalidEmail
    case invalidPort
}

func validate(username: String) throws -> String {
    guard !username.isEmpty else { throw ValidationError.empty(field: "username") }
    guard username.count >= 3 else { throw ValidationError.tooShort(field: "username", minimum: 3) }
    return username.lowercased()
}

// A readable message for the UI
extension ValidationError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .empty(let field): "\(field) is required"
        case .tooShort(let field, let minimum): "\(field) needs at least \(minimum) characters"
        case .invalidEmail: "Enter a valid email address"
        case .invalidPort: "Port must be between 1 and 65535"
        }
    }
}
```

#### Do / Try / Catch

Every call that can throw is marked with `try`, so you can see the possible exit points when reading code.

```swift
do {
    let name = try validate(username: input)
    try save(name)                                   // if the first call throws, this never runs
    print("saved")
} catch ValidationError.empty(let field) {           // match one case and bind its payload
    print("\(field) is missing")
} catch let error as ValidationError {               // any other ValidationError
    print(error.localizedDescription)
} catch is CancellationError {
    // nothing to show
} catch {                                            // catch-all: implicit constant `error`
    print("Unexpected: \(error)")
}

// Propagate instead of handling: mark the function `throws` and just `try`
func register(_ input: String) throws -> User {
    let name = try validate(username: input)
    return User(name: name)
}
```

`rethrows` means "this function only throws if the closure passed to it throws" (`map`, `filter`, and `retry` above are examples). `[6.0]` typed throws, `throws(ValidationError)`, gives `catch` a concrete error type; see §34.

Throwing is cheap: it is implemented as a normal return with an error value, not stack unwinding like C++ exceptions.

#### Optional Try

`try?` converts a thrown error into `nil`. Use it when *why* it failed does not matter.

```swift
let name = try? validate(username: input)                    // String?
let config = (try? loadConfig()) ?? .default
if let data = try? Data(contentsOf: cacheURL) { use(data) }
```

Do not use `try?` to hide errors you should report or log.

#### Forced Try

`try!` crashes if an error is thrown. Reserve it for cases where failure is a bug in the program itself.

```swift
let pattern = try! NSRegularExpression(pattern: "[0-9]+")    // a hard-coded pattern that is known to be valid
let bundled = try! Data(contentsOf: Bundle.main.url(forResource: "seed", withExtension: "json")!)
```

#### Result Type

`Result<Success, Failure>` stores either a value or an error. It is useful when an outcome must be stored, passed around, or delivered through a callback.

```swift
func parsePort(_ text: String) -> Result<Int, ValidationError> {
    guard let port = Int(text), (1...65_535).contains(port) else { return .failure(.invalidPort) }
    return .success(port)
}

switch parsePort("8080") {
case .success(let port): print(port)
case .failure(let error): print(error)
}

let outcome = Result { try validate(username: input) }       // capture a throwing call:  Result<String, any Error>
let name = try outcome.get()                                 // convert back to throwing
let length = outcome.map(\.count)                            // transform the success value
let fallback = (try? outcome.get()) ?? "guest"

var results: [Result<Data, Error>] = []                      // e.g. collect per-item outcomes of a batch
```

With `async`/`await`, prefer `async throws` functions over completion handlers taking `Result`. `[6.4]` `Result` also has an async `init(catching:)`.

#### Assertions

```swift
assert(index >= 0, "negative index")                 // checked in debug builds only
precondition(!items.isEmpty, "items must not be empty")   // checked in debug AND release
fatalError("Unhandled state")                        // always stops; return type is Never
```

**Interview:** "I throw typed domain errors from the lowest layer, let them propagate with `try`, and handle them at the boundary where I can do something useful, usually the view model. `try?` only when the reason is irrelevant, `try!` only for invariants."

---

### 10. Object Oriented Programming

Swift has four kinds of named types. Start with a struct and move to something else only when you have a reason.

| | `struct` | `class` | `enum` | `actor` |
|---|---|---|---|---|
| Semantics | Value (copied) | Reference (shared) | Value | Reference |
| Inheritance | No | Single | No | No |
| `deinit` | No (yes if `~Copyable`) | Yes | No | Yes |
| Thread safety | Each copy is independent | Your responsibility | Independent | Built in (isolated state) |
| Use for | Models, state, small utilities | Identity, shared mutable state, UIKit/ObjC | One-of-several choices | Shared mutable state across tasks |

#### Structs

```swift
struct Money: Equatable, Hashable, Codable {
    var amount: Decimal
    let currency: String

    // Computed property: no storage, recalculated on each access
    var isZero: Bool { amount == 0 }

    // Methods that modify self must be marked mutating
    mutating func add(_ other: Money) {
        precondition(currency == other.currency)
        amount += other.amount
    }

    // Non-mutating variant returns a new value
    func adding(_ other: Money) -> Money {
        var copy = self
        copy.add(other)
        return copy
    }

    static let zeroLira = Money(amount: 0, currency: "TRY")     // type property
}

var wallet = Money(amount: 10, currency: "TRY")     // memberwise initializer is generated for free
wallet.add(Money(amount: 5, currency: "TRY"))
```

What structs give you automatically: a memberwise initializer, and synthesized `Equatable`, `Hashable`, `Codable`, and `Sendable` when all stored properties support them.

Property features (also available on classes):

```swift
struct Thermostat {
    var celsius: Double = 20 {
        willSet { print("about to change to \(newValue)") }
        didSet { if celsius > 30 { celsius = 30 } }       // observers run on every set, not during init
    }
    var fahrenheit: Double {                               // computed, read-write
        get { celsius * 9 / 5 + 32 }
        set { celsius = (newValue - 32) * 5 / 9 }
    }
    lazy var history: [Double] = []                        // created on first use (makes the getter mutating)
    private(set) var changeCount = 0                       // read anywhere, write only inside
}
```

#### Classes

```swift
class Account {
    let id: UUID                       // classes get NO memberwise initializer
    private(set) var balance: Decimal

    init(id: UUID = UUID(), balance: Decimal = 0) {
        self.id = id
        self.balance = balance
    }

    func deposit(_ amount: Decimal) { balance += amount }    // no `mutating` keyword for classes

    deinit { print("Account \(id) deallocated") }            // runs when the last strong reference goes away
}

let a = Account()
let b = a                  // same object
a === b                    // true: identity comparison (only for class instances)
```

Choose a class when you need **identity** (two variables must refer to the same thing), a `deinit`, inheritance, or Objective-C interop.

#### Inheritance

```swift
class Vehicle {
    var wheels: Int
    init(wheels: Int) { self.wheels = wheels }           // designated initializer

    convenience init() { self.init(wheels: 4) }          // convenience: must call another init of the same class
    func describe() -> String { "\(wheels) wheels" }
}

class Truck: Vehicle {
    var payload: Double

    init(payload: Double) {
        self.payload = payload          // 1. initialize own stored properties first
        super.init(wheels: 6)           // 2. then call the superclass
        // 3. only now may `self` be used freely
    }

    override func describe() -> String {                 // `override` is mandatory
        super.describe() + ", payload \(payload) t"
    }
}

let vehicle: Vehicle = Truck(payload: 12)
vehicle.describe()                    // "6 wheels, payload 12.0 t": dynamic dispatch picks Truck's version
if let truck = vehicle as? Truck { print(truck.payload) }    // conditional downcast
vehicle is Truck                      // true
```

Two-phase initialization exists so that no method can ever observe an uninitialized property. A `required init` must be implemented by every subclass (you meet it as `required init?(coder:)` in UIKit).

#### Final Classes

```swift
final class ImageCache { }            // cannot be subclassed
class Base { final func id() -> Int { 1 } }     // just this method cannot be overridden
```

`final` documents intent, lets the compiler use direct calls instead of v-table dispatch, and makes it easier to reason about `Sendable`. Make classes `final` by default and open them up deliberately.

#### Composition

Prefer building behaviour out of small parts over deep inheritance trees. Parts can be swapped, mocked, and reused independently.

```swift
protocol Engine { func start() -> String }
struct ElectricEngine: Engine { func start() -> String { "silent hum" } }
struct DieselEngine: Engine { func start() -> String { "rumble" } }

struct Car {
    let engine: any Engine            // "has-a" instead of "is-a"
    let navigation: Navigator?

    func start() -> String { engine.start() }
}

let car = Car(engine: ElectricEngine(), navigation: nil)
let testCar = Car(engine: MockEngine(), navigation: nil)      // trivial to test
```

**Interview:** "I default to structs for value semantics and thread safety. I reach for a class when I need identity or shared mutable state, and for an actor when that shared state is touched from concurrent code."

---

### 11. Protocols

A protocol is a contract: a list of requirements (methods, properties, initializers, associated types) with no storage. Any struct, class, enum, or actor can conform.

#### Protocol Definition

```swift
protocol Identifiable {
    associatedtype ID: Hashable
    var id: ID { get }                          // read-only requirement: a let or a var satisfies it
}

protocol Persistable {
    var storageKey: String { get }
    static var version: Int { get }             // type-level requirement
    init(data: Data) throws                     // initializer requirement
    func encoded() throws -> Data
    mutating func markDirty()                   // `mutating` so value types may modify self
}

protocol ViewModelDelegate: AnyObject {         // class-only protocol: can be held weakly
    func didUpdate()
}
```

#### Conformance

```swift
struct Note: Persistable {
    var text: String
    var isDirty = false

    var storageKey: String { "note" }
    static let version = 1

    init(text: String) { self.text = text }
    init(data: Data) throws { text = String(decoding: data, as: UTF8.self) }
    func encoded() throws -> Data { Data(text.utf8) }
    mutating func markDirty() { isDirty = true }
}

// Conformance in an extension keeps each capability in its own block
extension Note: CustomStringConvertible {
    var description: String { "Note(\(text.prefix(20)))" }
}

// Conditional conformance: an array is Describable whenever its elements are
protocol Describable { var text: String { get } }
extension Array: Describable where Element: Describable {
    var text: String { map(\.text).joined(separator: ", ") }
}
```

Standard protocols you get for free on structs and enums by just declaring them: `Equatable`, `Hashable`, `Codable`, `Sendable`, and `CaseIterable` (enums without payloads). `Comparable` needs one `<` function (synthesized for enums without raw values).

#### Default Implementations

Protocol extensions add behaviour to every conforming type. This is the core of protocol-oriented programming.

```swift
protocol Summarizable {
    var title: String { get }
    var summary: String { get }                 // requirement WITH a default below
}

extension Summarizable {
    var summary: String { "Summary of \(title)" }          // default: conformers may override
    func shortTitle(max: Int = 10) -> String {              // extension-only helper: NOT a requirement
        String(title.prefix(max))
    }
}

struct Article: Summarizable {
    let title: String
    var summary: String { "Article: \(title)" }             // customizes the default
}
```

The important trap: only **requirements** are dispatched dynamically.

```swift
extension Article { func shortTitle(max: Int = 10) -> String { "custom" } }

let article = Article(title: "Swift 6.4 released")
article.shortTitle()                      // "custom"            static type is Article
let item: any Summarizable = article
item.shortTitle()                         // "Swift 6.4 "        static type is the protocol → extension version
item.summary                              // "Article: …"        requirement → always the conformer's version
```

If conformers should be able to customize a method, declare it in the protocol body.

#### Protocol Composition

```swift
typealias Model = Identifiable & Codable & Sendable

func cache(_ value: some Codable & Sendable) { }
func show(_ item: any Summarizable & CustomStringConvertible) { }

protocol Shape { func area() -> Double }
protocol Drawable: Shape { func draw() }                 // protocol inheritance: Drawable requires Shape
```

#### Associated Types

An associated type is a placeholder that each conforming type fills in. It makes a protocol generic.

```swift
protocol Container<Element> {                // <Element> declares the PRIMARY associated type
    associatedtype Element
    var count: Int { get }
    mutating func append(_ item: Element)
    subscript(index: Int) -> Element { get }
}

struct IntStack: Container {
    private var items: [Int] = []
    var count: Int { items.count }
    mutating func append(_ item: Int) { items.append(item) }     // Element is inferred to be Int
    subscript(index: Int) -> Int { items[index] }
}

func sum(_ c: some Container<Int>) -> Int {          // constrain the primary associated type
    (0..<c.count).reduce(0) { $0 + c[$1] }
}
```

`Self` in a protocol means "the conforming type": `static func == (lhs: Self, rhs: Self) -> Bool`.

#### Existentials: `any`

`any P` is a box that can hold a value of **any** conforming type, decided at run time. You need it for heterogeneous storage.

```swift
struct Circle: Shape { var radius: Double; func area() -> Double { .pi * radius * radius } }
struct Square: Shape { var side: Double; func area() -> Double { side * side } }

let shapes: [any Shape] = [Circle(radius: 1), Square(side: 2)]      // different concrete types together
let total = shapes.reduce(0) { $0 + $1.area() }                      // dynamic dispatch per element

var current: any Shape = Circle(radius: 1)
current = Square(side: 3)                                            // the stored type can change
```

Cost: an existential is a 5-word box, large values are heap-allocated inside it, and calls go through a witness table. `[6.4]` `any Shape?` now means `(any Shape)?`.

#### Opaque Types: `some`

`some P` means "one specific conforming type that the compiler knows, but the reader does not need to". No box, static dispatch, full optimization.

```swift
func makeDefaultShape() -> some Shape {          // caller sees "some Shape"; the compiler knows it is Circle
    Circle(radius: 1)
}

func printArea(of shape: some Shape) {           // sugar for func printArea<S: Shape>(of shape: S)
    print(shape.area())
}

var body: some View { Text("Hello") }            // SwiftUI: hides enormous concrete types
```

A function returning `some Shape` must return the same concrete type from every `return`.

#### `some` vs `any`

| | `some P` | `any P` |
|---|---|---|
| Concrete type | Fixed, known at compile time | Can vary at run time |
| Dispatch | Static (can inline) | Dynamic (witness table) |
| Storage | Inline, no box | Existential box, may allocate |
| Heterogeneous collection | No | Yes: `[any P]` |
| Works with `Self`/associated-type requirements | Yes, fully | Yes, with limits on what you can call |

```swift
func process(_ shape: some Shape) { }
for shape in shapes { process(shape) }     // an `any Shape` is opened automatically into a `some Shape`
```

**Interview:** "Reach for `some` first: it is a generic in disguise with zero overhead. Use `any` only when I truly need to store or pass different concrete types through one variable."

---

### 12. Generics

Generics let you write code once for many types while keeping full type safety. The compiler **specializes** generic code for the concrete types it is used with, so there is normally no runtime cost.

#### Generic Functions

```swift
func swapValues<T>(_ a: inout T, _ b: inout T) {
    (a, b) = (b, a)
}

func firstIndex<T: Equatable>(of target: T, in items: [T]) -> Int? {     // T must be Equatable to use ==
    for (i, item) in items.enumerated() where item == target { return i }
    return nil
}

func largest<T: Comparable>(_ items: [T]) -> T? {
    guard var best = items.first else { return nil }
    for item in items.dropFirst() where item > best { best = item }
    return best
}

largest([3, 7, 2])          // T inferred as Int
largest(["b", "a"])         // T inferred as String
```

#### Generic Types

```swift
struct Stack<Element> {
    private var storage: [Element] = []

    var isEmpty: Bool { storage.isEmpty }
    var count: Int { storage.count }
    var top: Element? { storage.last }

    mutating func push(_ element: Element) { storage.append(element) }
    @discardableResult mutating func pop() -> Element? { storage.popLast() }
}

var history = Stack<String>()
history.push("home")
var numbers = Stack<Int>()              // a private stored property hides the memberwise initializer, so use init()

enum Loadable<Value> {                  // generic enum: the standard shape for async UI state
    case idle
    case loading
    case loaded(Value)
    case failed(Error)
}
```

#### Constraints

```swift
func encode<T: Encodable & Sendable>(_ value: T) throws -> Data { try JSONEncoder().encode(value) }
func describe<T: AnyObject>(_ object: T) -> ObjectIdentifier { ObjectIdentifier(object) }   // classes only
func uniqued<T: Hashable>(_ items: [T]) -> [T] {
    var seen = Set<T>()
    return items.filter { seen.insert($0).inserted }
}
```

#### Where Clauses

`where` expresses requirements that do not fit in the angle brackets, especially on associated types.

```swift
func allEqual<S: Sequence>(_ sequence: S) -> Bool where S.Element: Equatable {
    var iterator = sequence.makeIterator()
    guard let first = iterator.next() else { return true }
    while let next = iterator.next() { if next != first { return false } }
    return true
}

func merge<A: Collection, B: Collection>(_ a: A, _ b: B) -> [A.Element]
    where A.Element == B.Element, A.Element: Comparable {
    (Array(a) + Array(b)).sorted()
}

// The same idea with modern shorthand: `some` + primary associated types
func total(_ numbers: some Sequence<Int>) -> Int { numbers.reduce(0, +) }
```

#### Generic Extensions

```swift
extension Stack where Element: Equatable {              // methods that exist only for some Elements
    func contains(_ element: Element) -> Bool { storage.contains(element) }
}

extension Stack: Equatable where Element: Equatable { } // conditional conformance, synthesized
extension Stack: Sendable where Element: Sendable { }

extension Collection where Element: Numeric {
    var sum: Element { reduce(0, +) }
}
[1.5, 2.5].sum                                          // 4.0

extension Optional where Wrapped: Collection {
    var isNilOrEmpty: Bool { self?.isEmpty ?? true }
}
```

Generics vs existentials in one line: `func f<T: P>(_ x: T)` decides the type at **compile time** (fast, specialized); `func f(_ x: any P)` decides at **run time** (flexible, boxed). Newer generic features (parameter packs, integer generic parameters, noncopyable generics) are in §35.

**Interview:** "Generics give static polymorphism: one implementation, specialized per type, no boxing. Constraints say what the type must be able to do; `where` clauses constrain associated types."

---

### 13. Enumerations

An enum models "exactly one of these cases". Swift enums can carry data, have methods, and conform to protocols, which makes them the main tool for modelling state.

#### Basic Enums

```swift
enum CompassPoint: CaseIterable {
    case north, south, east, west

    var opposite: CompassPoint {            // enums can have computed properties and methods
        switch self {
        case .north: .south
        case .south: .north
        case .east: .west
        case .west: .east
        }
    }
}

var heading = CompassPoint.north
heading = .east                             // type is known, so the short form is enough
CompassPoint.allCases.count                 // 4 (from CaseIterable)
```

#### Associated Values

Each case can carry its own payload. This makes impossible states unrepresentable.

```swift
// Instead of: var isLoading: Bool; var user: User?; var error: Error?  (8 combinations, most invalid)
enum ProfileState {
    case idle
    case loading(progress: Double)
    case loaded(User)
    case failed(message: String, canRetry: Bool)
}

func render(_ state: ProfileState) -> String {
    switch state {
    case .idle: "Tap to load"
    case .loading(let progress): "Loading \(Int(progress * 100))%"
    case .loaded(let user): "Hello, \(user.name)"
    case .failed(let message, canRetry: true): "\(message). Tap to retry"
    case .failed(let message, canRetry: false): message
    }
}

// Recursive data needs `indirect`
indirect enum Expression {
    case number(Double)
    case add(Expression, Expression)
    case multiply(Expression, Expression)

    func evaluate() -> Double {
        switch self {
        case .number(let value): value
        case .add(let l, let r): l.evaluate() + r.evaluate()
        case .multiply(let l, let r): l.evaluate() * r.evaluate()
        }
    }
}
Expression.add(.number(2), .multiply(.number(3), .number(4))).evaluate()    // 14
```

Enums with associated values get `Equatable`/`Hashable`/`Codable` synthesized when all payloads conform.

#### Raw Values

A raw value is one fixed constant per case, all of the same type. It gives you conversion in both directions.

```swift
enum HTTPMethod: String { case get = "GET", post = "POST", delete = "DELETE" }
enum Planet: Int { case mercury = 1, venus, earth }          // venus = 2, earth = 3 (auto-increment)
enum Suit: String, CaseIterable, Codable { case hearts, spades }   // raw value defaults to the case name

HTTPMethod.post.rawValue                // "POST"
HTTPMethod(rawValue: "PATCH")           // nil: the initializer is failable
Planet(rawValue: 3)                     // Optional(.earth)
```

An enum has either raw values or associated values, not both.

#### Pattern Matching

`switch` over an enum must be exhaustive, so adding a case later makes the compiler show you every place to update. Avoid `default` on your own enums for that reason.

```swift
let state = ProfileState.loading(progress: 0.4)

if case .loading(let progress) = state, progress > 0.3 { print("almost there") }
guard case .loaded(let user) = state else { return }

// Enums from frameworks that may gain cases
switch authorizationStatus {
case .authorized: start()
case .denied, .restricted: showSettingsHint()
@unknown default: break                 // warns when the SDK adds a case you did not list
}
```

**Interview:** "Enums with associated values are sum types. I use them for screen state, results, and navigation routes so that invalid combinations cannot be constructed."

---

### 14. Pattern Matching

Patterns appear in `switch`, `if case`, `guard case`, `for case`, and `catch`. A pattern both **tests** a value's shape and **binds** parts of it.

#### Switch

```swift
func classify(_ value: Int) -> String {
    switch value {
    case 0: "zero"
    case 1, 2, 3: "small"                       // several patterns in one case
    case 4..<10: "medium"                       // range pattern
    case let n where n < 0: "negative \(n)"     // binding + condition
    default: "large"
    }
}
```

Facts: cases do not fall through (no `break` needed; `fallthrough` exists but is rare); the switch must be exhaustive; a `switch` can be used as an expression (§33).

#### Tuple Matching

```swift
func describe(point: (x: Int, y: Int)) -> String {
    switch point {
    case (0, 0): "origin"
    case (let x, 0): "on the x-axis at \(x)"        // bind one part, match the other
    case (0, _): "on the y-axis"                    // `_` matches anything
    case (-2...2, -2...2): "near the origin"
    case let (x, y) where x == y: "on the diagonal at \(x)"
    case let (x, y): "at (\(x), \(y))"
    }
}

// FizzBuzz as a tuple switch
for i in 1...15 {
    switch (i.isMultiple(of: 3), i.isMultiple(of: 5)) {
    case (true, true): print("FizzBuzz")
    case (true, false): print("Fizz")
    case (false, true): print("Buzz")
    case (false, false): print(i)
    }
}
```

#### If Case

Match a single pattern without writing a full `switch`.

```swift
let result: Result<Int, Error> = .success(42)

if case .success(let value) = result { print(value) }
if case .success(let value) = result, value > 40 { print("big") }     // extra conditions after a comma
if case 1...9 = digitCount { print("single digit count") }

let optionalAge: Int? = 30
if case let age? = optionalAge, age >= 18 { print("adult") }          // `age?` matches .some(age)
```

#### Guard Case

Same patterns, but exits early and keeps the binding for the rest of the scope.

```swift
func handle(_ response: Result<Data, Error>) {
    guard case .success(let data) = response else {
        showError()
        return
    }
    process(data)                       // `data` is available here
}
```

#### Where

`where` adds a boolean condition to a pattern.

```swift
for case let .loaded(user) in states where user.isActive { print(user.name) }
for n in 1...20 where n.isMultiple(of: 7) { print(n) }

switch (temperature, isRaining) {
case let (t, false) where t > 25: "beach"
case (_, true): "museum"
default: "walk"
}
```

Other patterns:

```swift
switch value as Any {                           // type-casting patterns
case let text as String: print(text.count)
case is Int: print("an integer")
default: break
}

for case let number? in [1, nil, 3] { print(number) }          // skip nils

// Expression pattern: `~=` decides whether a pattern matches; you can overload it
func ~= (pattern: Regex<Substring>, value: String) -> Bool { value.contains(pattern) }
switch "order-42" {
case /order-\d+/: print("an order id")
default: break
}
```

---

### 15. Memory Management

#### ARC

Swift uses **automatic reference counting** for reference types (classes, actors, closures). Every strong reference adds one to an object's count; when a reference goes away the count drops; at zero the object is destroyed immediately and `deinit` runs.

```swift
final class Resource {
    let name: String
    init(name: String) { self.name = name; print("\(name) created") }
    deinit { print("\(name) destroyed") }
}

var first: Resource? = Resource(name: "A")     // count 1    → "A created"
var second = first                             // count 2
first = nil                                    // count 1
second = nil                                   // count 0    → "A destroyed" right here
```

ARC is deterministic (no GC pauses), happens at compile time (the compiler inserts retain/release calls), and does not apply to value types, which are simply copied and dropped.

#### Strong References

The default. A strong reference keeps its target alive. Ownership should form a **tree**: parents own children strongly; references back up the tree must not be strong.

```swift
final class Library {
    var books: [Book] = []            // strong: the library owns its books
}
```

#### Weak References

A `weak` reference does not keep the object alive and automatically becomes `nil` when the object is destroyed. It must therefore be an optional `var` (or a `weak let` `[6.3]`).

```swift
protocol ListViewDelegate: AnyObject { func didSelect(row: Int) }

final class ListView {
    weak var delegate: ListViewDelegate?       // the owner holds the view; the view must not hold the owner
    func tap(row: Int) { delegate?.didSelect(row: row) }
}
```

Use for: delegates, parent pointers, observers, caches, and `[weak self]` in stored closures.

#### Unowned References

`unowned` also does not keep the object alive, but it is **not** optional and is not cleared. Using it after the object died is a guaranteed crash.

```swift
final class Customer {
    var card: CreditCard?
}
final class CreditCard {
    unowned let owner: Customer        // a card never outlives its customer
    init(owner: Customer) { self.owner = owner }
}
```

| | `strong` | `weak` | `unowned` |
|---|---|---|---|
| Keeps object alive | Yes | No | No |
| Type | `T` | `T?` | `T` |
| After object is destroyed | — | becomes `nil` | crash on access |
| Use when | You own it | It may disappear first | It is guaranteed to outlive you |

When unsure, use `weak`. `unowned` saves an optional check, not meaningful performance.

#### Reference Cycles

Two objects that hold each other strongly never reach count zero: a leak.

```swift
final class Parent { var child: Child? }
final class Child { var parent: Parent? }            // BUG: strong in both directions

var parent: Parent? = Parent()
parent?.child = Child()
parent?.child?.parent = parent
parent = nil                                          // neither deinit runs
// Fix: `weak var parent: Parent?` in Child
```

The most common cycle in app code goes through a closure:

```swift
final class SearchViewModel {
    var onResults: (([String]) -> Void)?
    private let service = SearchService()
    private var timer: Timer?

    func bind() {
        // self → service.handler → closure → self   (cycle)
        service.handler = { [weak self] results in
            self?.onResults?(results)
        }

        // Timer retains its block until invalidated
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    deinit { timer?.invalidate() }
}
```

Finding leaks: Xcode's **Memory Graph Debugger** (purple "!" marks cycles), Instruments **Leaks** and **Allocations**, and a `print` in `deinit` while developing.

#### Copy-On-Write

Standard collections and `String` share storage between copies and copy the buffer only when a shared copy is mutated.

```swift
var a = [1, 2, 3]
var b = a               // no copy yet: both point at the same buffer
b.append(4)             // buffer is shared → copy now, then append
// a == [1, 2, 3], b == [1, 2, 3, 4]

var c = [1, 2, 3]
c.append(4)             // uniquely referenced → mutated in place, no copy
```

Your own structs are **not** copy-on-write automatically; they are copied member by member (which is cheap when members are small or are COW types themselves). A hand-written COW type is shown in §51.

#### Value vs Reference Semantics

```swift
struct Settings { var theme = "light" }
final class Store { var settings = Settings() }

func tweak(_ settings: Settings) -> Settings {      // receives a copy; the caller's value is untouched
    var copy = settings
    copy.theme = "dark"
    return copy
}

let store = Store()
let snapshot = store.settings        // a copy: later changes to the store do not affect it
store.settings.theme = "dark"
snapshot.theme                       // "light"
```

Be aware of mixing: a struct that contains a class reference copies the *reference*, so both copies share that object.

**Interview:** "ARC counts strong references and frees objects deterministically. Cycles leak, so back-references and stored closures capture weakly. `weak` is optional and zeroing; `unowned` is non-optional and traps if the object is gone."

---

### 16. Concurrency

This section is the working summary. Part II §38 lists what each Swift 6.x release changed, and Part VI (§75–86) is the complete model with patterns and pitfalls.

#### Async / Await

An `async` function can **suspend**: pause without blocking its thread and resume later. Every possible suspension point is marked with `await`.

```swift
struct User: Decodable, Sendable { let id: Int; let name: String }

func fetchUser(id: Int) async throws -> User {
    let url = URL(string: "https://api.example.com/users/\(id)")!
    let (data, response) = try await URLSession.shared.data(from: url)     // suspends here, thread is free
    guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    return try JSONDecoder().decode(User.self, from: data)
}

// Calling async code
func showProfile() async {
    do {
        let user = try await fetchUser(id: 1)
        print(user.name)
    } catch {
        print("failed: \(error)")
    }
}

// From synchronous code, start a task
Task { await showProfile() }
```

Code after an `await` reads like normal sequential code, including `try`, `defer`, and loops. That is the main win over completion handlers.

#### Structured Concurrency

`async let` starts child tasks that run in parallel and are tied to the current scope: they cannot outlive it, and they are cancelled if the scope exits early.

```swift
func loadDashboard() async throws -> Dashboard {
    async let user = fetchUser(id: 1)            // starts immediately
    async let orders = fetchOrders()             // runs concurrently with the first
    async let offers = fetchOffers()

    return try await Dashboard(user: user, orders: orders, offers: offers)   // wait for all three
}
```

Sequential `await`s take the sum of the durations; `async let` takes about the longest one.

#### Task Groups

Use a task group when the number of child tasks is only known at run time.

```swift
func fetchUsers(ids: [Int]) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        for id in ids {
            group.addTask { try await fetchUser(id: id) }
        }
        var users: [User] = []
        for try await user in group {            // results arrive in COMPLETION order
            users.append(user)
        }
        return users.sorted { $0.id < $1.id }
    }
}
```

If any child throws and the error leaves the group, the remaining children are cancelled automatically.

#### Cancellation

Cancellation is **cooperative**: cancelling sets a flag, and the running code decides when to stop.

```swift
let task = Task {
    for page in 1...100 {
        try Task.checkCancellation()             // throws CancellationError if cancelled
        try await download(page: page)
    }
}
task.cancel()

func crunch(_ items: [Item]) async -> [Output] {
    var results: [Output] = []
    for item in items {
        if Task.isCancelled { break }            // or: return partial results
        results.append(process(item))
    }
    return results
}
```

Most system APIs (`URLSession`, `Task.sleep`) already check and throw `CancellationError`.

#### MainActor

UI state must be touched from the main thread. `@MainActor` makes the compiler enforce that.

```swift
@MainActor @Observable
final class ProfileViewModel {
    private(set) var name = ""
    private(set) var isLoading = false

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let user = try await fetchUser(id: 1)    // the network call does not block the main thread
            name = user.name                         // back on the main actor after the await
        } catch {
            name = "Unavailable"
        }
    }
}

await MainActor.run { updateUI() }                   // hop to the main actor for a small block
```

#### Actors

An actor protects its mutable state: only one task at a time can run code inside it. Calls from outside are asynchronous.

```swift
actor ImageCache {
    private var storage: [URL: Data] = [:]

    func data(for url: URL) -> Data? { storage[url] }
    func insert(_ data: Data, for url: URL) { storage[url] = data }
    var count: Int { storage.count }
}

let cache = ImageCache()
await cache.insert(data, for: url)                   // `await`: we may have to wait our turn
let cached = await cache.data(for: url)
```

Remember **reentrancy**: while an actor method is suspended at an `await`, other calls can run on the actor and change its state. Re-check assumptions after each `await` (§38 shows the standard fix).

#### Sendable

`Sendable` marks types that are safe to pass between concurrency domains. The compiler checks it.

```swift
struct Message: Sendable { let id: UUID; let text: String }      // value type with Sendable members: automatic

final class Config: Sendable {                                   // final class with only immutable state
    let baseURL: URL
    init(baseURL: URL) { self.baseURL = baseURL }
}

final class Counter: @unchecked Sendable {                       // "trust me": you supply the locking
    private let lock = NSLock()
    private var value = 0
    func increment() { lock.withLock { value += 1 } }
}

func run(_ work: @escaping @Sendable () async -> Void) { Task { await work() } }
```

Actors are `Sendable` automatically. Classes with unprotected mutable state are not.

#### Detached Tasks

```swift
Task {                    // inherits priority, task-local values, and the current actor
    await refresh()
}

Task.detached(priority: .background) {       // inherits nothing
    await rebuildSearchIndex()
}
```

Prefer `Task { }` or structured concurrency. `Task.detached` is for work that really must be independent of where it was started.

#### Swift 6 / 6.2 Concurrency Notes

- **Swift 6 language mode** turns data-race diagnostics into errors.
- **Swift 6.2** made the single-threaded default easier: a module can be main-actor-isolated by default, `nonisolated async` functions can stay on the caller's actor, and `@concurrent` requests the thread pool explicitly.
- **Swift 6.3** added `weak let`; **Swift 6.4** added `await` inside `defer`, task cancellation shields, and `~Sendable`.

Details and code: Part II §38; full deep dive: Part VI (§75–86).

**Interview:** "`async`/`await` gives sequential-looking non-blocking code; structured concurrency ties child tasks to scopes so cancellation and errors propagate; actors and `Sendable` make data-race safety a compile-time property."

---

### 17. Async Streams

#### AsyncSequence

An `AsyncSequence` is a sequence whose elements arrive over time. You consume it with `for await`.

```swift
let url = URL(string: "https://example.com/log.txt")!

for try await line in url.lines {                    // downloads and yields line by line
    if line.contains("ERROR") { print(line) }
}

for await notification in NotificationCenter.default.notifications(named: UIApplication.didBecomeActiveNotification) {
    refresh()
}

// The usual operators exist, lazily
let firstError = try await url.lines.first { $0.hasPrefix("ERROR") }
let lengths = url.lines.map(\.count).filter { $0 > 80 }
```

The loop suspends between elements, ends when the sequence finishes, and exits early (cancelling the producer) on `break`, `return`, or task cancellation.

#### AsyncStream

`AsyncStream` turns callback- or delegate-based events into an `AsyncSequence`.

```swift
func countdown(from start: Int) -> AsyncStream<Int> {
    AsyncStream { continuation in
        let task = Task {
            for value in stride(from: start, through: 0, by: -1) {
                continuation.yield(value)                      // emit a value
                try? await Task.sleep(for: .seconds(1))
            }
            continuation.finish()                              // end the stream
        }
        continuation.onTermination = { _ in task.cancel() }    // consumer stopped listening: clean up
    }
}

for await value in countdown(from: 3) { print(value) }         // 3, 2, 1, 0

// When the producer lives elsewhere (a delegate object), create both ends up front
let (stream, continuation) = AsyncStream.makeStream(of: String.self, bufferingPolicy: .bufferingNewest(10))
continuation.yield("hello")
```

#### AsyncThrowingStream

The same, for sources that can fail.

```swift
func events(from socket: WebSocket) -> AsyncThrowingStream<Event, Error> {
    AsyncThrowingStream { continuation in
        socket.onMessage = { continuation.yield($0) }
        socket.onClose = { continuation.finish() }
        socket.onError = { continuation.finish(throwing: $0) }
        continuation.onTermination = { _ in socket.disconnect() }
    }
}

do {
    for try await event in events(from: socket) { handle(event) }
} catch {
    print("stream failed: \(error)")
}
```

#### Cancellation

```swift
let listener = Task {
    for await value in countdown(from: 60) {
        print(value)
    }
    print("loop ended")                 // reached when the stream finishes OR the task is cancelled
}
listener.cancel()                       // ends the loop; onTermination runs with .cancelled
```

Rules: always call `finish()`; always release resources in `onTermination`; an `AsyncStream` supports **one** consumer; choose a buffering policy when the producer can be faster than the consumer. More in §81.

---

### 18. Standard Input / Output

#### Output

```swift
print("Hello")                                   // adds a newline
print("a", "b", "c", separator: "-", terminator: "\n")     // a-b-c
print(1, 2, 3)                                   // "1 2 3"
debugPrint("text")                               // "\"text\"": shows quotes and escapes
dump(user)                                       // prints the full structure of a value, for debugging

import Foundation
FileHandle.standardError.write(Data("warning: slow path\n".utf8))    // errors and logs go to stderr
```

In apps, use `Logger` from `os` instead of `print`: it has levels, categories, and privacy controls.

```swift
import os
let logger = Logger(subsystem: "com.example.app", category: "network")
logger.info("Fetched \(count) items")
logger.error("Request failed: \(error.localizedDescription, privacy: .public)")
```

#### Input

```swift
if let line = readLine() {                       // nil at end of input
    print("You typed \(line)")
}

while let line = readLine() {                    // read every line until EOF
    print(line.uppercased())
}

let keepNewline = readLine(strippingNewline: false)
```

#### Parse Input

```swift
// "5"
let n = Int(readLine()!)!

// "3 1 4 1 5"
let numbers = readLine()!.split(separator: " ").map { Int($0)! }

// "10 20"
let parts = readLine()!.split(separator: " ").compactMap { Int($0) }
let (a, b) = (parts[0], parts[1])

// n lines, each "name score"
var scores: [String: Int] = [:]
for _ in 0..<n {
    let fields = readLine()!.split(separator: " ")
    scores[String(fields[0])] = Int(fields[1])!
}

// a grid of characters
let grid = (0..<n).map { _ in Array(readLine()!) }
```

Force unwraps are acceptable for contest input with a guaranteed format; in real tools validate and report errors.

#### Command Line Arguments

```swift
let arguments = CommandLine.arguments            // [0] is the program path
guard arguments.count >= 2 else {
    FileHandle.standardError.write(Data("usage: tool <file>\n".utf8))
    exit(64)                                     // non-zero exit code signals failure
}
let filePath = arguments[1]
let verbose = arguments.contains("--verbose")
```

For real command-line tools use the **swift-argument-parser** package: it generates parsing, validation, and `--help` from a struct.

#### Environment Variables

```swift
import Foundation
let environment = ProcessInfo.processInfo.environment
let home = environment["HOME"] ?? "/"
let apiBase = environment["API_BASE_URL"] ?? "https://api.example.com"
let isCI = environment["CI"] != nil
ProcessInfo.processInfo.processorCount
ProcessInfo.processInfo.isLowPowerModeEnabled
```

---

### 19. File System & I/O

Foundation works with `URL`s for file locations. Almost every call can throw.

#### Read Text File

```swift
import Foundation

let fileURL = URL(filePath: "/tmp/notes.txt")
do {
    let text = try String(contentsOf: fileURL, encoding: .utf8)      // whole file into memory
    let lines = text.split(separator: "\n")
    print(lines.count)
} catch {
    print("read failed: \(error.localizedDescription)")
}

// Large files: read lazily, line by line
for try await line in fileURL.lines { process(line) }
```

#### Write Text File

```swift
try "Hello\n".write(to: fileURL, atomically: true, encoding: .utf8)
// atomically: writes to a temporary file, then renames → no half-written file after a crash

// Append
let handle = try FileHandle(forWritingTo: fileURL)
defer { try? handle.close() }
try handle.seekToEnd()
try handle.write(contentsOf: Data("more\n".utf8))
```

#### Data

`Data` is a byte buffer (value type, copy-on-write).

```swift
let data = try Data(contentsOf: fileURL)
try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
let text = String(decoding: data, as: UTF8.self)        // never fails (invalid bytes become U+FFFD)
let strict = String(data: data, encoding: .utf8)        // Optional: nil for invalid UTF-8
let bytes = Data("abc".utf8)
bytes.base64EncodedString()
let mapped = try Data(contentsOf: fileURL, options: .mappedIfSafe)   // memory-map big files

// JSON file ↔ model
struct Settings: Codable { var theme: String; var fontSize: Int }
let settings = try JSONDecoder().decode(Settings.self, from: Data(contentsOf: settingsURL))
try JSONEncoder().encode(settings).write(to: settingsURL, options: .atomic)
```

#### FileManager

```swift
let fm = FileManager.default
fm.fileExists(atPath: fileURL.path())
var isDirectory: ObjCBool = false
fm.fileExists(atPath: fileURL.path(), isDirectory: &isDirectory)

try fm.copyItem(at: fileURL, to: backupURL)             // throws if the destination exists
try fm.moveItem(at: fileURL, to: newURL)                // also used for renaming
try fm.removeItem(at: backupURL)
let attributes = try fm.attributesOfItem(atPath: fileURL.path())
let size = attributes[.size] as? Int
let modified = try fileURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
```

#### Directories

```swift
let folder = URL.documentsDirectory.appending(path: "Exports", directoryHint: .isDirectory)
try fm.createDirectory(at: folder, withIntermediateDirectories: true)     // no error if it already exists

let contents = try fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.fileSizeKey],
                                          options: .skipsHiddenFiles)
let jsonFiles = contents.filter { $0.pathExtension == "json" }

if let enumerator = fm.enumerator(at: folder, includingPropertiesForKeys: nil) {   // recursive walk
    for case let url as URL in enumerator { print(url.lastPathComponent) }
}

// URL building blocks
let file = folder.appending(path: "report.pdf")
file.lastPathComponent              // "report.pdf"
file.pathExtension                  // "pdf"
file.deletingPathExtension().lastPathComponent    // "report"
file.deletingLastPathComponent()    // the folder
```

#### Temporary Directory

```swift
let tempFile = URL.temporaryDirectory.appending(path: UUID().uuidString).appendingPathExtension("tmp")
try Data().write(to: tempFile)
defer { try? fm.removeItem(at: tempFile) }
```

The system may purge the temporary directory when your app is not running.

#### iOS Paths

Each iOS app lives in a sandbox. Pick the directory by who owns the data and whether it can be recreated.

| Directory | Use for | Backed up | System may delete |
|---|---|---|---|
| `URL.documentsDirectory` | User-created content; visible in Files if enabled | Yes | No |
| `URL.applicationSupportDirectory` | App-managed data: databases, downloaded content you need | Yes | No |
| `URL.cachesDirectory` | Re-creatable data: image cache | No | Yes, when space is low |
| `URL.temporaryDirectory` | Short-lived scratch files | No | Yes |
| `Bundle.main` | Files shipped in the app (read-only) | — | — |
| App Group container | Data shared with widgets and extensions | Yes | No |

```swift
let seedURL = Bundle.main.url(forResource: "seed", withExtension: "json")!
let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.example.app")
var cacheFile = URL.cachesDirectory.appending(path: "thumb.jpg")
var values = URLResourceValues(); values.isExcludedFromBackup = true
try cacheFile.setResourceValues(values)
```

Small preferences belong in `UserDefaults`, secrets in the Keychain, structured data in SwiftData/Core Data. Do file I/O off the main actor.

---

### 20. Networking

#### URLSession Async Request

```swift
import Foundation

struct Post: Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let body: String
}

enum APIError: Error {
    case invalidResponse
    case http(status: Int)
    case decoding(Error)
}

func fetchPosts() async throws -> [Post] {
    var components = URLComponents(string: "https://jsonplaceholder.typicode.com/posts")!
    components.queryItems = [URLQueryItem(name: "_limit", value: "10")]       // handles percent-encoding

    var request = URLRequest(url: components.url!)
    request.timeoutInterval = 15
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    let (data, response) = try await URLSession.shared.data(for: request)

    guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
    guard (200..<300).contains(http.statusCode) else { throw APIError.http(status: http.statusCode) }

    do {
        return try JSONDecoder().decode([Post].self, from: data)
    } catch {
        throw APIError.decoding(error)
    }
}
```

Three things to remember: `URLSession` does **not** throw for 4xx/5xx status codes (you must check), the call is cancelled automatically when the surrounding task is cancelled, and it never blocks the calling thread.

#### Codable JSON

`Codable` = `Encodable & Decodable`. The compiler writes the conversion for you when all stored properties are `Codable`.

```swift
struct Order: Codable {
    let id: UUID
    let items: [String]
    let total: Decimal
    let createdAt: Date
    let note: String?               // optional: the key may be missing or null
    var status: Status = .pending   // a default alone does NOT make the key optional when decoding

    enum Status: String, Codable { case pending, shipped, delivered }
}

let decoder = JSONDecoder()
decoder.dateDecodingStrategy = .iso8601
decoder.keyDecodingStrategy = .convertFromSnakeCase          // created_at → createdAt

let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .iso8601
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

let order = try decoder.decode(Order.self, from: json)
let payload = try encoder.encode(order)
print(String(decoding: payload, as: UTF8.self))
```

Reading decoding failures: `DecodingError` tells you the coding path (`[3].address.city`) and what was expected. `[6.3]` prints these in a readable form.

#### Custom Coding Keys

```swift
struct Product: Codable {
    let id: Int
    let name: String
    let priceInCents: Int
    let tags: [String]

    enum CodingKeys: String, CodingKey {
        case id
        case name = "product_name"             // JSON key differs from the property name
        case priceInCents = "price"
        case tags
    }

    // Custom decoding for defaults and tolerant parsing
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        priceInCents = try container.decode(Int.self, forKey: .priceInCents)
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []    // missing key → default
    }
}
```

#### POST Request

```swift
struct NewPost: Encodable { let title: String; let body: String; let userId: Int }

func createPost(_ post: NewPost, token: String) async throws -> Post {
    var request = URLRequest(url: URL(string: "https://jsonplaceholder.typicode.com/posts")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    request.httpBody = try JSONEncoder().encode(post)

    let (data, response) = try await URLSession.shared.data(for: request)
    guard let http = response as? HTTPURLResponse, http.statusCode == 201 else {
        throw APIError.invalidResponse
    }
    return try JSONDecoder().decode(Post.self, from: data)
}
```

A small, testable client (the usual interview follow-up):

```swift
protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}
extension URLSession: HTTPClient { }           // the real implementation already matches

struct API: Sendable {
    let client: any HTTPClient
    let baseURL: URL
    var decoder = JSONDecoder()

    func get<T: Decodable>(_ path: String, as type: T.Type = T.self) async throws -> T {
        let request = URLRequest(url: baseURL.appending(path: path))
        let (data, response) = try await client.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.invalidResponse
        }
        return try decoder.decode(T.self, from: data)
    }
}

let posts: [Post] = try await API(client: URLSession.shared, baseURL: base).get("posts")
```

Other `URLSession` tools to mention: `download(for:)` (to a file), `upload(for:from:)`, `bytes(for:)` (streaming), `URLSessionConfiguration.background` (transfers that continue when the app is suspended), `waitsForConnectivity`, `URLCache`, and App Transport Security (HTTPS required by default).

**Interview:** "I check the HTTP status myself because URLSession only throws for transport errors, decode with `Codable`, map failures to a typed error, and hide URLSession behind a protocol so tests can inject a stub."

---

### 21. Runtime & Reflection

Swift is mostly static, but it keeps enough type information at run time for casts, limited reflection, and dynamic dispatch.

#### Type Introspection

```swift
let value: Any = 42

type(of: value)                    // Int (the dynamic type, even through `Any`)
value is Int                       // true: type check
value as? String                   // nil: conditional cast
let number = value as! Int         // forced cast: crashes when wrong

let types: [Any.Type] = [Int.self, String.self]       // metatypes: types as values
String(describing: type(of: value))                   // "Int"
String(reflecting: type(of: value))                   // "Swift.Int" (module-qualified)

func make<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {    // pass a type as an argument
    try JSONDecoder().decode(type, from: data)
}
```

| Cast | Meaning |
|---|---|
| `as` | Checked at compile time: upcast, literal coercion, bridging (`"a" as NSString`) |
| `as?` | Run-time check, returns an optional |
| `as!` | Run-time check, crashes on failure |
| `is` | Run-time check, returns `Bool` |

`Any` can hold a value of any type; `AnyObject` any class instance. Both discard static type information, so use them only at boundaries (JSON, Objective-C APIs).

#### Mirror

`Mirror` gives read-only reflection: the names and values of a value's stored properties.

```swift
struct Credentials { let user: String; let token: String; let attempts: Int }

let mirror = Mirror(reflecting: Credentials(user: "ada", token: "s3cret", attempts: 2))
mirror.displayStyle                                  // Optional(.struct)
for child in mirror.children {
    print(child.label ?? "?", "=", child.value)      // user = ada, token = s3cret, attempts = 2
}

// Practical use: a generic debug description that hides sensitive fields
func redactedDescription(of value: Any, hiding secrets: Set<String>) -> String {
    Mirror(reflecting: value).children
        .map { "\($0.label ?? "?"): \(secrets.contains($0.label ?? "") ? "•••" : "\($0.value)")" }
        .joined(separator: ", ")
}
```

Limits: no mutation, no method listing, no calling by name, and it is slow. For code generation use macros (§36); for dynamic access to known properties use key paths.

#### Dynamic Dispatch

How a call is resolved (see also §52):

```swift
struct Calculator { func add(_ a: Int, _ b: Int) -> Int { a + b } }      // static: struct method

class Animal { func speak() -> String { "…" } }                           // v-table: overridable
final class Dog: Animal { override func speak() -> String { "Woof" } }
let pet: Animal = Dog()
pet.speak()                                                               // "Woof", chosen at run time

protocol Speaker { func speak() -> String }
extension Dog: Speaker { }
let speaker: any Speaker = Dog()
speaker.speak()                                                           // witness table

import Foundation
class Legacy: NSObject {
    @objc dynamic var title = ""            // Objective-C message send: enables KVO and swizzling
    @objc func refresh() { }                // visible to Objective-C: selectors, target-action
}
let selector = #selector(Legacy.refresh)
```

Dynamic features that are syntax, not reflection:

```swift
@dynamicMemberLookup
struct JSON {
    let storage: [String: Any]
    subscript(dynamicMember key: String) -> Any? { storage[key] }
}
JSON(storage: ["name": "Ada"]).name          // looks like a property, calls the subscript

@dynamicCallable
struct Command {
    func dynamicallyCall(withArguments args: [String]) -> String { args.joined(separator: " ") }
}
Command()("git", "status")                   // "git status"
```

---

### 22. Memory Layout

`MemoryLayout<T>` reports how a type is laid out in memory. It matters for performance tuning, binary formats, and C interop.

| Term | Meaning |
|---|---|
| `size` | Bytes the value itself occupies |
| `alignment` | The address must be a multiple of this |
| `stride` | Distance between consecutive elements in an array: `size` rounded up to `alignment` |

```swift
MemoryLayout<Int>.size             // 8
MemoryLayout<Bool>.size            // 1
MemoryLayout<Double>.alignment     // 8
MemoryLayout<String>.size          // 16
MemoryLayout<[Int]>.size           // 8   (one pointer to the heap buffer)
MemoryLayout<Int?>.size            // 9   (8 + 1 tag byte), stride 16
MemoryLayout<AnyObject?>.size      // 8   (nil reuses the null pointer: no extra byte)

struct Loose { var a: Bool; var b: Int64; var c: Bool }     // 1 + 7 padding + 8 + 1 = 17, stride 24
struct Tight { var b: Int64; var a: Bool; var c: Bool }     // 8 + 1 + 1          = 10, stride 16
MemoryLayout<Loose>.stride         // 24
MemoryLayout<Tight>.stride         // 16
MemoryLayout<Loose>.offset(of: \.b)        // Optional(8)

final class Node { var value = 0 }
MemoryLayout<Node>.size            // 8: a class variable is just a reference
class_getInstanceSize(Node.self)   // 24: 16-byte object header + the stored Int (needs Foundation/ObjC runtime)

MemoryLayout.size(ofValue: 3.14)   // from a value instead of a type
```

Takeaways: order stored properties from largest to smallest alignment to remove padding; a million `Loose` values cost 24 MB while `Tight` costs 16 MB. Swift does not promise the layout of ordinary structs as stable ABI; for a guaranteed C layout, define the struct in a C header. More in §51.

---

### 23. Unsafe Memory & Pointers

"Unsafe" means the compiler stops checking lifetime, bounds, and types for you. You need these APIs for C interop and for the lowest-level performance work. Prefer the safe replacements when they fit: `Span` (§44) and `InlineArray` (§45).

#### Unsafe Pointer

```swift
UnsafePointer<Int>                 // read-only pointer to an Int            (C: const int *)
UnsafeMutablePointer<Int>          // read-write                             (C: int *)
UnsafeRawPointer                   // untyped bytes                          (C: const void *)
UnsafeMutableRawPointer            //                                        (C: void *)
UnsafeBufferPointer<Int>           // pointer + count: a collection          (no direct C type)
UnsafeMutableBufferPointer<Int>
UnsafeRawBufferPointer             // bytes + count
```

#### With Unsafe Pointer

The safest way to get a pointer is a **scoped** `withUnsafe…` call. The pointer is valid only inside the closure.

```swift
var number = 42
withUnsafePointer(to: number) { pointer in
    print(pointer.pointee)                          // 42
}
withUnsafeMutablePointer(to: &number) { pointer in
    pointer.pointee += 1                            // number is now 43
}
withUnsafeBytes(of: number) { bytes in              // look at the raw bytes of any value
    print(bytes.map { String($0, radix: 16) })      // ["2b", "0", "0", "0", "0", "0", "0", "0"] on little-endian
}

// Never do this: the pointer escapes the closure and dangles
// let leaked = withUnsafePointer(to: number) { $0 }
```

#### Unsafe Mutable Pointer

Manual allocation follows a strict life cycle: **allocate → initialize → use → deinitialize → deallocate**.

```swift
let pointer = UnsafeMutablePointer<Int>.allocate(capacity: 3)     // uninitialized memory for 3 Ints
pointer.initialize(repeating: 0, count: 3)                        // now initialized
defer {
    pointer.deinitialize(count: 3)                                // required for non-trivial types (Strings, classes)
    pointer.deallocate()
}

pointer[0] = 10                 // subscript = pointer arithmetic + dereference
pointer[1] = 20
(pointer + 2).pointee = 30
pointer.successor().pointee     // 20
```

Nothing stops `pointer[99]`, a double `deallocate()`, or use after free. Those are undefined behaviour.

#### Buffer Pointer

A buffer pointer is a pointer plus a count, and it is a `Collection`, so loops and algorithms work.

```swift
let values = [1, 2, 3, 4]

let total = values.withUnsafeBufferPointer { buffer in          // direct access to the array's storage
    buffer.reduce(0, +)
}

var pixels = [UInt8](repeating: 0, count: 16)
pixels.withUnsafeMutableBufferPointer { buffer in
    for i in buffer.indices { buffer[i] = UInt8(i) }            // bounds-checked in debug builds only
}

pixels.withUnsafeBytes { raw in                                  // untyped view of the same memory
    let firstWord = raw.loadUnaligned(as: UInt32.self)           // reinterpret 4 bytes as a UInt32
    print(firstWord)
}

// Calling C: arrays and strings convert to pointers automatically for the duration of the call
import Foundation
var buffer = [CChar](repeating: 0, count: 64)
strlcpy(&buffer, "hello", buffer.count)
```

Interview warning: unsafe APIs bypass Swift's safety guarantees. Keep them in one small, well-tested place and expose a safe API. Prefer `Span` (§44) where possible; the full pointer rules are in §47, and `-strict-memory-safety` (§48) can flag every unsafe use.

---

### 24. Native Interoperability

#### Objective-C Interop

On Apple platforms Swift and Objective-C live in the same binary and call each other directly.

```swift
import Foundation

@objc protocol Refreshable { func refresh() }                 // usable from Objective-C

final class Controller: NSObject {
    @objc func handleTap(_ sender: Any?) { }                  // target-action needs an Objective-C selector
    @objc dynamic var progress = 0.0                          // KVO-observable

    func setUp(button: UIButton) {
        button.addTarget(self, action: #selector(handleTap(_:)), for: .touchUpInside)
    }
}

// Key-value observing from Swift
let observation = controller.observe(\.progress, options: [.new]) { _, change in
    print(change.newValue ?? 0)
}
```

- Objective-C code reaches Swift through the generated header `ModuleName-Swift.h`; Swift reaches Objective-C through a bridging header or a module.
- Only Objective-C-compatible features cross the boundary: classes derived from `NSObject`, `@objc` protocols, and integer-backed enums. Structs, generics, and enums with payloads do not.
- Nullability annotations in Objective-C headers decide whether you see `String`, `String?`, or `String!`.

#### NSObject Subclassing

Subclass `NSObject` when a framework requires it: delegates of older APIs, KVO, `NSCoding`, selectors, or `NSCopying`.

```swift
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    override init() {
        super.init()                       // NSObject subclasses must call super.init()
        manager.delegate = self
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { }

    override var description: String { "LocationService" }     // NSObject's hooks instead of Swift protocols
    override func isEqual(_ object: Any?) -> Bool { object is LocationService }
}
```

`NSObject` subclasses get `Equatable` and `Hashable` through `isEqual(_:)` and `hash`, not through `==`.

#### C Interop

Swift imports C headers directly: functions, structs, enums, and constants become Swift declarations. Module maps, the type mapping table, callbacks, and `@c` (exporting Swift to C) are covered in §53.

```swift
import Foundation                        // re-exports the C standard library (Darwin / Glibc)

let length = strlen("hello")             // a Swift String is passed as const char *
var now = time(nil)
let random = arc4random_uniform(10)
qsort(&numbers, numbers.count, MemoryLayout<Int32>.stride) { a, b in      // C callback: a closure with no captures
    let (x, y) = (a!.load(as: Int32.self), b!.load(as: Int32.self))
    return x < y ? -1 : (x > y ? 1 : 0)
}
```

#### C++ Interop

Swift 5.9+ can import C++ directly when the target opts in (`.interoperabilityMode(.Cxx)`): classes, methods, templates such as `std::vector` and `std::string`, and (6.4) `std::span` as `Span`. Before 5.9 you needed an Objective-C++ (`.mm`) wrapper. Details in §53.

#### Bridging Types

Foundation value types bridge to their Objective-C class counterparts at API boundaries.

| Swift | Objective-C | Notes |
|---|---|---|
| `String` | `NSString` | `NSString` counts UTF-16 units; `String` counts Characters |
| `Array` / `Dictionary` / `Set` | `NSArray` / `NSDictionary` / `NSSet` | Bridging can copy; watch it in hot loops |
| `Data`, `Date`, `URL`, `UUID` | `NSData`, `NSDate`, `NSURL`, `NSUUID` | |
| `Int`, `Double`, `Bool` | `NSNumber` | When stored in `Any` collections |
| `Error` | `NSError` | `error as NSError` gives `domain` and `code` |
| `Any` | `id` | |

```swift
let ns = "héllo" as NSString
ns.length                                   // 5 UTF-16 units
let range = NSRange("héllo".startIndex..., in: "héllo")       // convert Swift ranges for NS* APIs
let back = Range(range, in: "héllo")
let nsError = URLError(.timedOut) as NSError
print(nsError.domain, nsError.code)         // NSURLErrorDomain -1001
```

---

### 25. Platform APIs

#### Timers

```swift
import Foundation

// Foundation Timer: runs on a run loop, normally the main one
let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
    print("tick")
    if shouldStop { timer.invalidate() }          // a repeating timer runs until invalidated
}
timer.tolerance = 0.1                             // lets the system batch wake-ups: saves battery

// Swift Concurrency: a loop with sleep; cancellation stops it
let ticker = Task {
    while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(1))
        await refresh()
    }
}
ticker.cancel()

// Delay once
try await Task.sleep(for: .milliseconds(300))

// Measure elapsed time with a monotonic clock (never Date for durations)
let clock = ContinuousClock()
let elapsed = clock.measure { doWork() }
print(elapsed)                                    // e.g. 0.012 seconds
```

A `Timer` created on a background thread without a run loop never fires. In SwiftUI, prefer `.task { }` with a sleep loop or `TimelineView`.

#### DispatchQueue

Grand Central Dispatch is the pre-`async`/`await` concurrency API. You still meet it in existing code and some system callbacks.

```swift
import Dispatch

DispatchQueue.global(qos: .userInitiated).async {
    let result = heavyComputation()
    DispatchQueue.main.async {                    // hop back to the main thread for UI
        label.text = result
    }
}

DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showHint() }

// A private serial queue used as a lock
final class SafeCounter: @unchecked Sendable {
    private let queue = DispatchQueue(label: "com.example.counter")
    private var value = 0
    func increment() { queue.sync { value += 1 } }
    var current: Int { queue.sync { value } }
}

// Wait for several callbacks
let group = DispatchGroup()
for url in urls {
    group.enter()
    download(url) { _ in group.leave() }
}
group.notify(queue: .main) { print("all done") }
```

Quality-of-service levels, highest first: `.userInteractive`, `.userInitiated`, `.default`, `.utility`, `.background`. Two classic bugs: `DispatchQueue.main.sync` called from the main thread (deadlock), and `queue.sync` from inside the same serial queue (deadlock). The mapping from GCD to Swift Concurrency is in §84.

#### Main Thread

All UIKit/AppKit/SwiftUI state must be used on the main thread.

```swift
@MainActor func updateTitle(_ text: String) { titleLabel.text = text }   // preferred: compiler-checked

Task { @MainActor in titleLabel.text = "Done" }
await MainActor.run { titleLabel.text = "Done" }
DispatchQueue.main.async { titleLabel.text = "Done" }                     // legacy style

Thread.isMainThread                           // run-time check
MainActor.assertIsolated()                    // debug assertion
dispatchPrecondition(condition: .onQueue(.main))
```

Xcode's **Main Thread Checker** reports UI access from background threads at run time.

Other everyday platform APIs:

```swift
// UserDefaults: small preferences (not secrets, not large data)
UserDefaults.standard.set(true, forKey: "hasOnboarded")
let hasOnboarded = UserDefaults.standard.bool(forKey: "hasOnboarded")

// NotificationCenter: in-process broadcast
extension Notification.Name { static let didLogOut = Notification.Name("didLogOut") }
NotificationCenter.default.post(name: .didLogOut, object: nil)
for await _ in NotificationCenter.default.notifications(named: .didLogOut) { resetUI() }

// Dates
let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now)!
let isToday = Calendar.current.isDateInToday(tomorrow)
let age = Calendar.current.dateComponents([.year], from: birthDate, to: .now).year
```

---

### 26. Package Management

Swift Package Manager is built into the toolchain and Xcode. A package is a folder with a `Package.swift` manifest.

#### Create Package

```bash
mkdir MyLibrary && cd MyLibrary
swift package init --type library        # or: executable, tool, macro, empty
swift build
swift test
```

```
MyLibrary/
├── Package.swift                 manifest
├── Package.resolved              exact dependency versions (generated)
├── Sources/
│   └── MyLibrary/                one folder per target; folder name = module name
│       └── MyLibrary.swift
└── Tests/
    └── MyLibraryTests/
        └── MyLibraryTests.swift
```

#### Package.swift

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MyLibrary",
    platforms: [.iOS(.v17), .macOS(.v14)],                    // minimum deployment targets
    products: [
        .library(name: "MyLibrary", targets: ["MyLibrary"])   // what other packages can import
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-collections", from: "1.1.0"),
        .package(url: "https://github.com/apple/swift-algorithms", .upToNextMinor(from: "1.2.0")),
    ],
    targets: [
        .target(
            name: "MyLibrary",
            dependencies: [
                .product(name: "Collections", package: "swift-collections"),
                .product(name: "Algorithms", package: "swift-algorithms"),
            ],
            resources: [.process("Resources")],               // bundled files, accessed with Bundle.module
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(name: "MyLibraryTests", dependencies: ["MyLibrary"]),
    ]
)
```

The vocabulary: a **package** contains **targets** (modules that are built) and exposes some of them as **products**; **dependencies** are other packages.

| Version requirement | Allows |
|---|---|
| `from: "1.2.0"` | 1.2.0 up to, not including, 2.0.0 |
| `.upToNextMinor(from: "1.2.0")` | 1.2.0 up to, not including, 1.3.0 |
| `exact: "1.2.3"` | Only 1.2.3 |
| `"1.0.0"..<"1.5.0"` | A custom range |
| `branch: "main"`, `revision: "abc123"` | Unversioned; fine for development |

`Package.resolved` pins the exact versions. Commit it for apps and tools so every build is identical.

#### Import Module

```swift
import Collections                     // module from a dependency
import struct Foundation.URL           // import a single declaration
@testable import MyLibrary             // tests only: see `internal` declarations
internal import Algorithms             // [6.0] implementation detail: not exposed to your clients

var queue = Deque<Int>()
queue.append(1)
queue.prepend(0)                       // O(1) at both ends
let first = queue.popFirst()
```

`public` is the module boundary: everything is `internal` (module-private) unless you mark it `public`. More commands, settings, and flags: §66 and §67.

---

### 27. Testing

#### XCTest

The original test framework. Test classes inherit from `XCTestCase`; test methods start with `test`.

```swift
import XCTest
@testable import MyLibrary

final class PriceCalculatorTests: XCTestCase {
    private var calculator: PriceCalculator!

    override func setUp() {                     // runs before EVERY test
        calculator = PriceCalculator(taxRate: 0.2)
    }
    override func tearDown() { calculator = nil }

    func testTotalIncludesTax() {
        XCTAssertEqual(calculator.total(for: 100), 120, accuracy: 0.001)
    }

    func testNegativeAmountThrows() {
        XCTAssertThrowsError(try calculator.validated(-1)) { error in
            XCTAssertEqual(error as? PriceError, .negativeAmount)
        }
    }

    func testDiscountCodeExists() throws {
        let code = try XCTUnwrap(calculator.discount(named: "WELCOME"))    // fails the test instead of crashing
        XCTAssertTrue(code.isActive)
    }
}
```

#### Async XCTest

```swift
func testFetchUser() async throws {                       // async test methods are supported directly
    let service = UserService(client: StubClient(json: #"{"id":1,"name":"Ada"}"#))
    let user = try await service.user(id: 1)
    XCTAssertEqual(user.name, "Ada")
}

func testCallbackAPI() {                                  // callback-based code: expectations
    let done = expectation(description: "completion called")
    legacyLoad { result in
        XCTAssertNotNil(result)
        done.fulfill()
    }
    wait(for: [done], timeout: 2)
}
```

#### Swift Testing

The modern framework `[6.0]`: plain functions, one `#expect` macro that shows the values of a failing expression, parameterized tests, and parallel execution by default. Full reference in §39.

```swift
import Testing
@testable import MyLibrary

@Suite("Price calculator")
struct PriceCalculatorSuite {
    let calculator = PriceCalculator(taxRate: 0.2)        // a fresh instance per test: no shared state

    @Test func totalIncludesTax() {
        #expect(calculator.total(for: 100) == 120)
    }

    @Test("Tax is applied to every amount", arguments: [0.0, 9.99, 100, 1_000_000])
    func taxApplied(amount: Double) {
        #expect(calculator.total(for: amount) == amount * 1.2)
    }

    @Test func negativeAmountThrows() {
        #expect(throws: PriceError.negativeAmount) { try calculator.validated(-1) }
    }

    @Test func discountExists() throws {
        let code = try #require(calculator.discount(named: "WELCOME"))     // unwrap or stop the test
        #expect(code.isActive)
    }
}
```

#### Mocking with Protocols

Swift has no runtime mocking. You make code testable by depending on a protocol (or a closure) and passing a test double.

```swift
protocol UserFetching: Sendable {
    func user(id: Int) async throws -> User
}

struct LiveUserService: UserFetching {
    func user(id: Int) async throws -> User { try await fetchUser(id: id) }
}

// A stub returns canned answers; a spy also records how it was called
final class UserServiceSpy: UserFetching, @unchecked Sendable {
    var result: Result<User, Error> = .failure(URLError(.badURL))
    private(set) var requestedIDs: [Int] = []

    func user(id: Int) async throws -> User {
        requestedIDs.append(id)
        return try result.get()
    }
}

@MainActor @Observable
final class ProfileModel {
    private(set) var title = ""
    private let service: any UserFetching
    init(service: any UserFetching) { self.service = service }      // dependency injection

    func load() async {
        title = (try? await service.user(id: 1).name) ?? "Unavailable"
    }
}

@Test @MainActor func showsUserName() async {
    let spy = UserServiceSpy()
    spy.result = .success(User(id: 1, name: "Ada"))
    let model = ProfileModel(service: spy)

    await model.load()

    #expect(model.title == "Ada")
    #expect(spy.requestedIDs == [1])
}
```

What makes a good unit test: fast, deterministic (no real network, clock, or disk), one behaviour per test, and a name that reads as a sentence. Structure each test as arrange, act, assert.

---

### 28. Performance

Measure before optimizing: build in release mode and use Instruments. Most real problems are algorithmic (an accidental O(n²)) or come from doing work on the main thread.

#### Allocation Costs

Heap allocation and reference counting are the two hidden costs in Swift code.

| Cheap | Costs an allocation and/or reference counting |
|---|---|
| Structs and enums of plain values (stack or inline) | Class instances |
| Passing a struct by value (often in registers) | Escaping closures that capture variables |
| `some P`, specialized generics | `any P` holding a value larger than 3 words |
| Short strings (≤ 15 UTF-8 bytes) | Longer strings; growing arrays and dictionaries |

```swift
var result = [Int]()
result.reserveCapacity(items.count)             // one allocation instead of ~log2(n) regrowths
for item in items { result.append(item.id) }

var scratch = [Int]()
for batch in batches {
    scratch.removeAll(keepingCapacity: true)    // reuse the buffer between iterations
    scratch.append(contentsOf: batch)
}

struct Pixel { var r, g, b, a: UInt8 }          // 4 bytes inline in the array, no per-element allocation
final class PixelObject { var r, g, b, a: UInt8; init() { (r, g, b, a) = (0, 0, 0, 0) } }   // 16-byte header + malloc each
```

#### Collection Performance

```swift
// O(n²): `contains` on an array inside a loop
let duplicatesSlow = a.filter { b.contains($0) }
// O(n): build a set once
let lookup = Set(b)
let duplicatesFast = a.filter { lookup.contains($0) }

queue.removeFirst()                // O(n) on Array: use an index, or Deque from swift-collections
array.insert(x, at: 0)             // O(n): append and reverse once at the end instead

counts[key, default: 0] += 1       // one hash lookup, in place
if let old = counts[key] { counts[key] = old + 1 } else { counts[key] = 1 }     // two lookups

array.sort()                       // in place: no second buffer
let copy = array.sorted()          // allocates a new array
```

Copy-on-write surprise: mutating an array while another variable still references the same buffer triggers a full copy.

#### Avoid Repeated String Offset Indexing

```swift
let text = String(repeating: "abc", count: 10_000)

// O(n²): every offsetBy walks from the start
for i in 0..<text.count {
    _ = text[text.index(text.startIndex, offsetBy: i)]
}

// O(n): iterate directly
for character in text { _ = character }

// O(n): convert once when random access is needed
let characters = Array(text)
for i in characters.indices { _ = characters[i] }

// O(n): walk an index forward
var index = text.startIndex
while index < text.endIndex {
    _ = text[index]
    index = text.index(after: index)
}
```

#### Lazy Sequences

Eager `map`/`filter` chains create an intermediate array at every step. `lazy` computes elements on demand.

```swift
let firstMatch = (1...1_000_000)
    .lazy
    .map { $0 * $0 }
    .filter { $0.isMultiple(of: 7) }
    .first                               // stops after 49: about 7 elements processed, nothing allocated

let firstFive = Array(hugeArray.lazy.filter(isInteresting).prefix(5))
```

Use `lazy` when you consume only part of the result or the collection is large. Do not use it when you iterate the result several times: the closures run again each time.

#### Profiling Tools

| Tool | Finds |
|---|---|
| Instruments: Time Profiler | Where CPU time goes |
| Instruments: Allocations / Leaks | Memory growth, leaked objects |
| Instruments: SwiftUI, Hangs, Animation Hitches | Slow view updates, main-thread stalls |
| Instruments: Swift Concurrency | Task states, actor contention |
| Xcode Memory Graph Debugger | Retain cycles |
| Xcode Organizer / MetricKit | Launch time, hangs, energy, crashes from real users |
| `os_signpost` / `OSSignposter` | Your own intervals inside Instruments |
| `XCTest` `measure { }` | Regression tests for performance |

```swift
let clock = ContinuousClock()
let duration = clock.measure { _ = hugeArray.sorted() }
print("sorted in \(duration)")
```

Compiler-level tuning (ownership, `Span`, inlining attributes, dispatch) is in Part III; the checklist is §56.

**Interview:** "First I fix the algorithm, then allocations and copies, then dispatch. And I only trust numbers from a release build measured with Instruments."

---

### 29. Swift-Specific Features

#### Extensions

An extension adds methods, computed properties, initializers, subscripts, nested types, and protocol conformances to an existing type, including types you do not own. It cannot add stored properties or override existing methods.

```swift
extension Int {
    var isEven: Bool { isMultiple(of: 2) }
    func clamped(to range: ClosedRange<Int>) -> Int { Swift.min(Swift.max(self, range.lowerBound), range.upperBound) }
}
12.isEven                            // true
150.clamped(to: 0...100)             // 100

extension Array where Element: Hashable {              // constrained extension
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension Date {
    init?(iso8601 string: String) {                    // extra initializer
        guard let date = try? Date(string, strategy: .iso8601) else { return nil }
        self = date
    }
}

extension User: Identifiable { }                       // retroactive conformance
```

Use extensions to organize your own types too: one extension per protocol conformance.

#### Property Wrappers

A property wrapper moves repeated get/set logic into a reusable type. `@Name var x` stores an instance of the wrapper and routes access through `wrappedValue`.

```swift
@propertyWrapper
struct Clamped<Value: Comparable> {
    private var value: Value
    private let range: ClosedRange<Value>

    var wrappedValue: Value {
        get { value }
        set { value = min(max(newValue, range.lowerBound), range.upperBound) }
    }
    var projectedValue: ClosedRange<Value> { range }           // exposed as $propertyName

    init(wrappedValue: Value, _ range: ClosedRange<Value>) {
        self.range = range
        self.value = min(max(wrappedValue, range.lowerBound), range.upperBound)
    }
}

struct AudioSettings {
    @Clamped(0...100) var volume = 50
}

var settings = AudioSettings()
settings.volume = 150
settings.volume                 // 100
settings.$volume                // 0...100 (the projected value)
```

Wrappers you use daily: SwiftUI's `@State`, `@Binding`, `@Environment`, `@AppStorage`; SwiftData's `@Query`; App Intents' `@Parameter`. Newer APIs increasingly use macros (`@Observable`, `@Model`) for the same job.

#### Result Builders

A result builder turns a block of statements into one value. It is the mechanism behind SwiftUI's `body`, `RegexBuilder`, and Swift Testing's argument lists.

```swift
@resultBuilder
enum HTMLBuilder {
    static func buildBlock(_ parts: String...) -> String { parts.joined(separator: "\n") }
    static func buildOptional(_ part: String?) -> String { part ?? "" }             // `if` without else
    static func buildEither(first part: String) -> String { part }                  // if / else, switch
    static func buildEither(second part: String) -> String { part }
    static func buildArray(_ parts: [String]) -> String { parts.joined(separator: "\n") }   // for … in
    static func buildExpression(_ value: Int) -> String { "<span>\(value)</span>" } // accept other types
    static func buildExpression(_ value: String) -> String { value }
}

func div(@HTMLBuilder _ content: () -> String) -> String { "<div>\n\(content())\n</div>" }

let showFooter = true
let html = div {
    "<h1>Report</h1>"
    for n in 1...2 { "<p>Row \(n)</p>" }
    42
    if showFooter { "<footer>end</footer>" }
}
```

Each statement becomes an argument to a `build…` function; the compiler writes the calls.

#### Macros

Macros generate code at compile time and are type-checked like hand-written code. They only add code; they never change yours.

```swift
#expect(total == 120)                         // freestanding expression macro
#Preview { ContentView() }                    // freestanding declaration macro

@Observable final class Store { var count = 0 }       // attached macro: adds observation code to the class
@Model final class Trip { var name = "" }             // SwiftData: persistence
```

Swift supports macros for compile-time code generation (kinds and how to write one: §36). In Xcode, right-click a macro and choose **Expand Macro** to see what it produced.

#### Access Control

Five levels, from most to least restrictive. The default is `internal`.

| Level | Visible to |
|---|---|
| `private` | The enclosing declaration and its extensions in the same file |
| `fileprivate` | The whole source file |
| `internal` | The whole module (default) |
| `package` `[5.9]` | All modules in the same Swift package |
| `public` | Other modules; classes cannot be subclassed and members cannot be overridden outside |
| `open` | Other modules, and subclassing/overriding is allowed |

```swift
public struct Account {
    public let id: UUID
    public private(set) var balance: Decimal            // public getter, private setter
    private var history: [Decimal] = []
    package var auditTag: String?                       // other modules of this package only

    public init(id: UUID = UUID(), balance: Decimal = 0) {      // memberwise init is internal: write a public one
        self.id = id
        self.balance = balance
    }

    public mutating func deposit(_ amount: Decimal) {
        balance += amount
        history.append(amount)
    }
}
```

Start with `private`, widen only when something outside needs it. A smaller public surface is easier to change and compiles faster.

#### Defer

`defer` schedules code to run when the current scope exits, on every path: normal return, early return, or a thrown error.

```swift
func withLock<T>(_ lock: NSLock, _ body: () throws -> T) rethrows -> T {
    lock.lock()
    defer { lock.unlock() }            // placed right after the acquisition: impossible to forget
    return try body()
}

func load() async {
    isLoading = true
    defer { isLoading = false }
    await fetch()
}

func order() {
    defer { print("1") }
    defer { print("2") }
    print("0")                         // prints 0, 2, 1: defers run in reverse order
}
```

`[6.4]` a `defer` body inside an async function may contain `await`.

#### Guards

`guard` checks a requirement and forces an exit from the scope when it fails. Values it unwraps stay available afterwards, which keeps the main path of a function unindented.

```swift
func checkout(cart: Cart?, user: User?) throws -> Receipt {
    guard let user else { throw CheckoutError.notLoggedIn }
    guard let cart, !cart.items.isEmpty else { throw CheckoutError.emptyCart }
    guard user.balance >= cart.total else { throw CheckoutError.insufficientFunds }

    return Receipt(user: user, total: cart.total)       // the "happy path" at the top level
}
```

The `else` block must leave the scope: `return`, `throw`, `break`, `continue`, or a call to a `Never` function such as `fatalError()`. Use `guard` for preconditions and `if` for branching logic where both paths continue.

#### Typealiases

A type alias gives an existing type another name. It does **not** create a new type.

```swift
typealias UserID = String
typealias Completion<T> = (Result<T, Error>) -> Void          // generic alias
typealias JSONObject = [String: Any]
typealias Model = Codable & Identifiable & Sendable           // name a protocol composition

func load(id: UserID, completion: @escaping Completion<User>) { }
```

Because `UserID` *is* `String`, the compiler will not stop you from passing an `OrderID` alias. For real type safety wrap the value:

```swift
struct OrderID: Hashable, Codable, RawRepresentable { let rawValue: String }
```

#### Key Paths

A key path is a typed, storable reference to a property (not to its value): `\Root.property`.

```swift
struct City { var name: String; var population: Int; var mayor: Person }
struct Person { var name: String }

let nameKeyPath = \City.name                         // KeyPath<City, String> (WritableKeyPath, in fact)
var city = City(name: "İzmir", population: 4_400_000, mayor: Person(name: "A"))

city[keyPath: nameKeyPath]                           // read
city[keyPath: \.mayor.name] = "B"                    // write through a nested, writable key path

let cities = [city]
cities.map(\.name)                                   // key path used as a function (City) -> String
cities.sorted { $0[keyPath: \.population] > $1[keyPath: \.population] }
cities.filter(\.name.isEmpty)                        // Bool key path as a predicate

func sorted<T, V: Comparable>(_ items: [T], by keyPath: KeyPath<T, V>) -> [T] {
    items.sorted { $0[keyPath: keyPath] < $1[keyPath: keyPath] }
}
sorted(cities, by: \.population)
```

Where you see them: SwiftUI (`\.dismiss`, `ForEach(items, id: \.id)`), `@Bindable` and bindings, KVO (`observe(\.progress)`), `SortDescriptor(\.name)`, and `@dynamicMemberLookup` with key paths.

Kinds: `KeyPath` (read-only), `WritableKeyPath` (read-write on a `var`), `ReferenceWritableKeyPath` (write through a class reference), `PartialKeyPath` / `AnyKeyPath` (type-erased).

---

### 30. Interview Topics

#### Common Questions

##### Value type vs reference type

Value types (`struct`, `enum`, tuples) are copied on assignment; each copy is independent. Reference types (`class`, `actor`, closures) are shared; all references see the same mutable object. Choose structs by default for local reasoning and thread safety; choose classes for identity, shared mutable state, inheritance, or Objective-C interop.

##### `let` vs `var`

`let` fixes the binding. For a value type the entire value becomes immutable; for a class only the reference is fixed and the object can still change.

```swift
let numbers = [1, 2, 3]
// numbers.append(4)                 // error: the array itself is immutable
let view = UIView()
view.alpha = 0.5                     // fine: same reference, mutated object
```

##### `some` vs `any`

`some P` is one fixed concrete type hidden from the caller: static dispatch, no boxing. `any P` is a box that can hold any conforming type and can change at run time: dynamic dispatch, possible allocation. Use `some` by default, `any` for heterogeneous storage.

##### Weak vs unowned

Neither keeps the object alive. `weak` is optional and becomes `nil` automatically; `unowned` is non-optional and crashes if used after the object is gone. Use `weak` unless the referenced object is guaranteed to outlive the reference.

##### Class vs actor

Both are reference types. An actor serializes access to its mutable state, so calls from outside are `await`ed and data races are prevented by the compiler. A class offers no protection; you add locks or confine it to one actor. Actors do not support inheritance.

##### `map` vs `compactMap` vs `flatMap`

```swift
let input = ["1", "two", "3"]
input.map { Int($0) }               // [Optional(1), nil, Optional(3)]   transform every element
input.compactMap { Int($0) }        // [1, 3]                            transform, drop nils, unwrap
[[1, 2], [3]].flatMap { $0 }        // [1, 2, 3]                         transform to sequences, flatten one level
Optional("5").flatMap { Int($0) }   // Optional(5)                       on Optional: avoids Int??
```

##### Escaping vs non-escaping closure

A non-escaping closure (the default) runs before the function returns and cannot be stored. An `@escaping` closure may be stored or run later, so it can outlive the call; in classes it requires explicit `self` and is where retain cycles come from.

##### `@MainActor`

A global actor that represents the main thread. Annotating a type or function with it makes the compiler guarantee that the code runs on the main thread, and callers from elsewhere must `await`. Use it for UI state and view models.

##### `struct` + protocol vs class inheritance

Protocols with extensions let unrelated types share behaviour without a common base class, work with value types, and allow multiple conformances. Inheritance couples subclasses to one base class implementation.

##### `Equatable`, `Hashable`, `Comparable`

`Equatable` provides `==`. `Hashable` adds `hash(into:)` and is required for set elements and dictionary keys; equal values must produce equal hashes. `Comparable` adds `<` and enables `sorted()`, `min()`, and ranges. The compiler synthesizes the first two for structs and enums whose members conform.

##### What happens when you call `array.append` on a `let` array?

It does not compile. `append` is a `mutating` method, and mutating methods cannot be called on constants.

#### Senior-Level Questions

##### How does Copy-On-Write work?

The struct holds a reference to a heap buffer. Copying the struct copies the reference and increments the buffer's reference count. Before a mutation, the type asks `isKnownUniquelyReferenced`; if another copy shares the buffer, it first duplicates the buffer, then mutates. Unshared values mutate in place. The result: value semantics with O(1) copies. Implementation in §51.

##### How would you design a thread-safe cache?

```swift
// Option 1: actor. Simple; callers await.
actor Cache<Key: Hashable & Sendable, Value: Sendable> {
    private var storage: [Key: Value] = [:]
    private let limit: Int

    init(limit: Int = 100) { self.limit = limit }

    func value(for key: Key) -> Value? { storage[key] }

    func insert(_ value: Value, for key: Key) {
        if storage.count >= limit, let victim = storage.keys.first { storage[victim] = nil }   // naive eviction
        storage[key] = value
    }
}

// Option 2: Mutex [6.0]. Synchronous access, usable from non-async code.
import Synchronization
final class SyncCache<Key: Hashable & Sendable, Value: Sendable>: Sendable {
    private let storage = Mutex<[Key: Value]>([:])
    func value(for key: Key) -> Value? { storage.withLock { $0[key] } }
    func insert(_ value: Value, for key: Key) { storage.withLock { $0[key] = value } }
}
```

Discuss: eviction policy (LRU with a dictionary plus doubly linked list), memory pressure (`NSCache` evicts automatically), cost limits, de-duplicating concurrent loads of the same key (store the in-flight `Task`, §38), and actor reentrancy.

##### How do you avoid retain cycles in MVVM?

- The view owns the view model strongly; the view model never holds the view (or holds it `weak`).
- Closures stored by the view model or its services capture `[weak self]`.
- Delegates are `weak var` and their protocols are `AnyObject`-constrained.
- Long-running `Task`s are stored and cancelled in `deinit`, and loop bodies capture `self` weakly.
- With `@Observable` and SwiftUI the view just reads properties, so no callback closures are needed.
- Verify with a `deinit` log and the Memory Graph Debugger.

##### How do you handle cancellation?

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
            } catch {
                results = []
            }
        }
    }
}
```

Points to make: cancellation is cooperative; it propagates automatically to child tasks but not to unstructured tasks you created; `CancellationError` is not shown to the user; SwiftUI's `.task(id:)` does steps 1 and 2 for you.

##### Explain method dispatch and how you would speed up a hot path

Static dispatch for structs, `final`, and `private`; v-table for classes; witness tables for protocol existentials; message send for `@objc dynamic`. To speed up: make classes `final`, prefer generics or `some` over `any`, enable whole-module optimization, and mark cross-module generics `@inlinable`.

##### How does Swift achieve data-race safety?

Isolation domains (actors, global actors, nonisolated code) plus the rule that only `Sendable` values, or values that are provably handed off (`sending`), may cross between them. In Swift 6 mode violations are compile errors.

#### Language Pitfalls

##### Array index out of range

```swift
let items = [1, 2, 3]
// items[3]                               // crash
if items.indices.contains(3) { print(items[3]) }
let first = items.first                   // Optional: safe on empty arrays
let slice = items.prefix(10)              // prefix/suffix/dropFirst never crash
```

##### Force unwrap crash

```swift
let text: String? = nil
// text!.count                            // crash: unexpectedly found nil
let count = text?.count ?? 0
guard let text else { return }
```

Also dangerous: `as!`, `try!`, `first!`, implicitly unwrapped optionals, and `dictionary[key]!`.

##### String integer indexing does not work

```swift
let word = "Swift"
// word[0]                                // compile error
word[word.index(word.startIndex, offsetBy: 1)]     // "w", O(n)
Array(word)[1]                                     // "w", after one O(n) conversion
```

##### Mutating while iterating

```swift
var numbers = [1, 2, 3, 4]
for (index, n) in numbers.enumerated() where n.isMultiple(of: 2) {
    numbers.remove(at: index)             // BUG: indices shift; wrong elements removed or a crash
}

numbers.removeAll { $0.isMultiple(of: 2) }                 // correct
for index in numbers.indices.reversed() where numbers[index] > 2 { numbers.remove(at: index) }   // also correct
```

The `for` loop iterates over a copy of the array, so the loop itself is safe; the stale indices are the problem.

##### Capturing `self` in escaping closure

```swift
final class Screen {
    var onClose: (() -> Void)?
    func setUp() {
        onClose = { self.dismiss() }                  // retain cycle: self → onClose → closure → self
        onClose = { [weak self] in self?.dismiss() }  // fixed
    }
    func dismiss() { }
}
```

##### Detached task misuse

```swift
Task.detached { await self.model.update() }     // loses the main actor, priority, and task-locals; may need Sendable
Task { await model.update() }                   // usually what you wanted
```

##### Value type copied when you expected sharing

```swift
struct Cart { var items: [String] = [] }
var cart = Cart()
var copy = cart
copy.items.append("book")
cart.items.isEmpty                        // true: `copy` is independent

for var item in order.items { item.quantity += 1 }      // modifies a copy per iteration; `order` is unchanged
for index in order.items.indices { order.items[index].quantity += 1 }     // modifies in place
```

##### Floating-point comparison and integer overflow

`0.1 + 0.2 != 0.3`; compare with a tolerance. `Int.max + 1` traps at run time; use `&+` or `addingReportingOverflow` when wrapping is intended.

##### Protocol extension method is not overridden

A method that exists only in a protocol extension is statically dispatched (§11). Declare it in the protocol if conformers must be able to customize it.

---

### 31. Cheat Sheet Summary

#### Most Common Syntax

```swift
// Bindings
let constant = 1
var variable = 2
let optional: Int? = nil

// Unwrapping
if let optional { }
guard let optional else { return }
let value = optional ?? 0
let length = text?.count

// Control flow
if a > b { } else if a == b { } else { }
let label = a > b ? "big" : "small"
let grade = switch score {
case 90...: "A"
case 80..<90: "B"
default: "C"
}
for i in 0..<n { }
for (index, item) in items.enumerated() { }
for i in stride(from: n - 1, through: 0, by: -1) { }
while condition { }
repeat { } while condition

// Functions and closures
func add(_ a: Int, to b: Int = 0) -> Int { a + b }
let double: (Int) -> Int = { $0 * 2 }
items.map { $0 * 2 }.filter { $0 > 2 }.reduce(0, +)

// Types
struct Point: Hashable { var x = 0, y = 0 }
final class Node { var value: Int; var next: Node?; init(_ value: Int) { self.value = value } }
enum State { case idle, loading, loaded([Int]), failed(Error) }
protocol Shape { func area() -> Double }
extension Point: CustomStringConvertible { var description: String { "(\(x), \(y))" } }

// Errors
enum AppError: Error { case notFound }
func load() throws -> Int { throw AppError.notFound }
do { _ = try load() } catch { print(error) }
let maybe = try? load()

// Concurrency
func fetch() async throws -> Data { try await URLSession.shared.data(from: url).0 }
async let a = fetch(); async let b = fetch()
let both = try await (a, b)
Task { @MainActor in update() }
actor Counter { var value = 0; func increment() { value += 1 } }

// Collections
var array = [Int](); array.append(1); array.removeLast()
var dict = [String: Int](); dict["a", default: 0] += 1
var set = Set<Int>(); set.insert(1); set.contains(1)
let sortedItems = items.sorted { $0 > $1 }
let chars = Array("text")
```

#### Common Patterns

##### Frequency Counter

```swift
func frequencies<S: Sequence>(_ sequence: S) -> [S.Element: Int] where S.Element: Hashable {
    sequence.reduce(into: [:]) { $0[$1, default: 0] += 1 }
}
frequencies("hello")                       // ["h": 1, "e": 1, "l": 2, "o": 1]
frequencies([1, 1, 2]).max { $0.value < $1.value }?.key      // 1: most frequent element
```

##### Stack

LIFO. An array is already a stack: `append` pushes and `popLast` pops, both O(1).

```swift
// Valid parentheses
func isBalanced(_ text: String) -> Bool {
    let pairs: [Character: Character] = [")": "(", "]": "[", "}": "{"]
    var stack: [Character] = []
    for ch in text {
        if pairs.values.contains(ch) {
            stack.append(ch)
        } else if let opening = pairs[ch] {
            guard stack.popLast() == opening else { return false }
        }
    }
    return stack.isEmpty
}
```

##### Queue

FIFO. `removeFirst()` on an array is O(n), so use one of these.

```swift
// 1. Index-based queue: simplest for BFS
var queue = [start]
var head = 0
while head < queue.count {
    let current = queue[head]; head += 1
    // queue.append(neighbour)
}

// 2. Two-stack queue: amortized O(1) enqueue and dequeue
struct Queue<Element> {
    private var inbox: [Element] = []
    private var outbox: [Element] = []

    var isEmpty: Bool { inbox.isEmpty && outbox.isEmpty }
    var count: Int { inbox.count + outbox.count }

    mutating func enqueue(_ element: Element) { inbox.append(element) }

    mutating func dequeue() -> Element? {
        if outbox.isEmpty {
            outbox = inbox.reversed()          // each element is moved at most once
            inbox.removeAll(keepingCapacity: true)
        }
        return outbox.popLast()
    }
}

// 3. Production code: Deque from swift-collections
```

##### Binary Search

O(log n) on sorted data. The half-open form `[low, high)` avoids most off-by-one mistakes.

```swift
func binarySearch<T: Comparable>(_ items: [T], _ target: T) -> Int? {
    var low = 0, high = items.count              // search in [low, high)
    while low < high {
        let mid = low + (high - low) / 2         // avoids overflow of (low + high)
        if items[mid] == target { return mid }
        if items[mid] < target { low = mid + 1 } else { high = mid }
    }
    return nil
}

// Lower bound: first index whose element is >= target (the insertion point)
func lowerBound<T: Comparable>(_ items: [T], _ target: T) -> Int {
    var low = 0, high = items.count
    while low < high {
        let mid = low + (high - low) / 2
        if items[mid] < target { low = mid + 1 } else { high = mid }
    }
    return low
}
```

##### BFS

Breadth-first search explores level by level and finds the shortest path in an unweighted graph.

```swift
func shortestPath(in graph: [Int: [Int]], from start: Int, to goal: Int) -> Int? {
    var distance = [start: 0]                    // doubles as the visited set
    var queue = [start], head = 0

    while head < queue.count {
        let node = queue[head]; head += 1
        if node == goal { return distance[node] }
        for next in graph[node, default: []] where distance[next] == nil {
            distance[next] = distance[node]! + 1
            queue.append(next)
        }
    }
    return nil
}

// Grid BFS: 4-directional neighbours
let directions = [(0, 1), (1, 0), (0, -1), (-1, 0)]
func neighbours(of cell: (row: Int, col: Int), rows: Int, cols: Int) -> [(Int, Int)] {
    directions.map { (cell.row + $0.0, cell.col + $0.1) }
              .filter { (0..<rows).contains($0.0) && (0..<cols).contains($0.1) }
}
```

##### DFS

Depth-first search goes as deep as possible before backtracking. Use it for connectivity, cycle detection, topological order, and backtracking problems.

```swift
// Recursive
func dfs(_ node: Int, in graph: [Int: [Int]], visited: inout Set<Int>) {
    guard visited.insert(node).inserted else { return }
    for next in graph[node, default: []] {
        dfs(next, in: graph, visited: &visited)
    }
}

// Iterative with an explicit stack: no recursion-depth limit
func reachable(from start: Int, in graph: [Int: [Int]]) -> Set<Int> {
    var visited: Set<Int> = []
    var stack = [start]
    while let node = stack.popLast() {
        guard visited.insert(node).inserted else { continue }
        stack.append(contentsOf: graph[node, default: []])
    }
    return visited
}

// Count islands in a grid
func countIslands(_ grid: [[Character]]) -> Int {
    var grid = grid, count = 0
    func sink(_ r: Int, _ c: Int) {
        guard grid.indices.contains(r), grid[r].indices.contains(c), grid[r][c] == "1" else { return }
        grid[r][c] = "0"
        sink(r + 1, c); sink(r - 1, c); sink(r, c + 1); sink(r, c - 1)
    }
    for r in grid.indices {
        for c in grid[r].indices where grid[r][c] == "1" {
            count += 1
            sink(r, c)
        }
    }
    return count
}
```

##### More Templates

```swift
// Linked list reversal
func reverse(_ head: Node?) -> Node? {
    var previous: Node? = nil, current = head
    while let node = current {
        current = node.next
        node.next = previous
        previous = node
    }
    return previous
}

// Binary tree traversal
final class TreeNode { var value: Int; var left: TreeNode?; var right: TreeNode?; init(_ v: Int) { value = v } }
func inorder(_ node: TreeNode?, _ visit: (Int) -> Void) {
    guard let node else { return }
    inorder(node.left, visit); visit(node.value); inorder(node.right, visit)
}

// Memoized recursion (dynamic programming)
func fibonacci(_ n: Int, _ memo: inout [Int: Int]) -> Int {
    if n < 2 { return n }
    if let cached = memo[n] { return cached }
    let value = fibonacci(n - 1, &memo) + fibonacci(n - 2, &memo)
    memo[n] = value
    return value
}

// Min-heap: use Heap from swift-collections in real code; in interviews know the idea
// insert: append, then sift up while smaller than parent (index - 1) / 2
// pop: swap first and last, removeLast, sift down toward the smaller child (2i + 1, 2i + 2)
```

#### Interview Revision Notes

- **Start by restating the problem**, ask about input size and edge cases (empty, one element, duplicates, negatives, Unicode), then state the brute force and its complexity before optimizing.
- **Pick the data structure out loud**: dictionary for lookups and counts, set for membership, array plus two pointers or sliding window for contiguous ranges, stack for nesting, queue for level order, heap for "top k".
- **Swift specifics that save time**: `Array(string)` for indexing; `dict[key, default: 0] += 1`; `reduce(into:)`; `stride` for reverse loops; `popLast()` instead of `removeLast()` when the array may be empty; `swapAt`; `Set.insert(_:).inserted`.
- **Complexity you should know without thinking**: array append O(1) amortized, insert/remove at front O(n), dictionary/set operations O(1) average, sort O(n log n), `String.count` O(n).
- **Language answers to have ready**: value vs reference, COW, ARC and cycles, `weak` vs `unowned`, `some` vs `any`, static vs dynamic dispatch, actor vs class, `Sendable`, structured concurrency and cancellation, `@MainActor`.
- **Senior signals**: talk about API boundaries, error types, testability (protocol plus injection), cancellation, and what you would measure.
- **Close** by walking through one example by hand, then name the time and space complexity.

---

## Part II — Modern Swift (5.9 → 6.4)

Everything here was checked against the Swift 6.4 sources and the Swift Evolution proposal statuses. Tags like `[6.2]` give the first release that has the feature; `SE-xxxx` is the proposal number, useful when you want the full rationale.

### 32. Version Map

Interviewers use "what's new" questions to see how current you are. Know the headline of each release and one sentence on why it mattered.

| Version | Date | Theme | Headline features |
|---|---|---|---|
| 5.9 | Sep 2023 | Expressiveness | Macros, `if`/`switch` expressions, parameter packs, noncopyable types (`~Copyable`), `consume`, `borrowing`/`consuming`, Observation, `package` access |
| 5.10 | Mar 2024 | Concurrency checking complete | Full data-race checking available as an opt-in, `nonisolated(unsafe)`, nested protocols |
| 6.0 | Sep 2024 | Data-race safety by default | Swift 6 language mode, typed throws, region-based isolation, `sending`, noncopyable generics, `Synchronization` (`Atomic`, `Mutex`), `Int128`, access-level imports, Swift Testing, Embedded Swift preview |
| 6.1 | Mar 2025 | Polish | Trailing commas everywhere, `nonisolated` on types and extensions, task-group type inference, package traits, `-Werror <Group>` |
| 6.2 | Sep 2025 | Approachable concurrency, safe systems code | Default main-actor isolation, `nonisolated(nonsending)`, `@concurrent`, `InlineArray`, `Span` family, strict memory safety, `Task.immediate`, task names, `Observations`, raw identifiers, exit tests |
| 6.3 | Mar 2026 | Interop and control | `@c`, module selectors (`Module::name`), `weak let`, `@specialized`, `@inline(always)`, `@export`, `@section`/`@used`, readable `DecodingError`, official Android SDK, `Test.cancel`, issue severity |
| 6.4 | Sep 2026 | Ownership and ergonomics | `@diagnose`, `anyAppleOS`, `await` in `defer`, cancellation shields, `~Sendable`, `any P?`, memberwise init fix, `borrow`/`mutate` accessors, `Iterable`, `UniqueBox`, `UniqueArray`, `Ref`/`MutableRef`, noncopyable `Continuation`, async `Result(catching:)`, Swift Build as the default SwiftPM engine, Subprocess 1.0, XCTest interop in Swift Testing |

Already merged for the next release (6.5): `InlineArray: Hashable`, `@section` on functions, tag-based test filtering, SwiftPM compilation caching. Accepted but **not** shipped in 6.4: `Dictionary.mapKeyedValues` (SE-0510), `withDeadline` (SE-0526), `FilePath` in the standard library (SE-0529).

Two version numbers are independent: the **compiler version** (6.4) and the **language mode** (5 or 6). A 6.4 compiler builds Swift 5-mode code and gives it almost every new feature; language mode 6 only changes what is an error (mainly data-race checking).

---

### 33. Syntax & Everyday Upgrades

Small features you will use daily. Each one removes a workaround you used to need.

#### `if` / `switch` Expressions `[5.9]` (SE-0380)

**Before:** to initialize a constant from a condition you needed a `var`, a ternary chain, or an immediately-called closure. **Now** `if` and `switch` produce a value.

```swift
// Before
let label: String
if score >= 90 { label = "A" } else if score >= 80 { label = "B" } else { label = "C" }

// Now
let grade = if score >= 90 { "A" } else if score >= 80 { "B" } else { "C" }

let icon = switch status {
case .delivered: "checkmark.circle"
case .shipped: "shippingbox"
case .cancelled: "xmark.circle"
}

// Works for returns and property getters too
var title: String {
    switch self {
    case .home: "Home"
    case .settings: "Settings"
    }
}

// A branch may throw or trap instead of producing a value
let port = if let p = Int(text) { p } else { throw ConfigError.invalidPort }
```

Rules: every branch is a single expression, all branches have the same type, an `if` needs a final `else`, and the expression must be the whole right-hand side (you cannot write `1 + if …`).

#### Trailing Commas Everywhere `[6.1]` (SE-0439)

Previously only array and dictionary literals allowed a trailing comma. Now any comma-separated list between brackets does: parameters, arguments, tuples, generic parameters, and capture lists. Diffs get smaller because adding a line no longer touches the previous one.

```swift
func configure(
    title: String,
    subtitle: String,
    isEnabled: Bool,          // ← allowed
) { }

let point = (
    x: 1,
    y: 2,
)

struct Pair<
    First,
    Second,
> { }
```

#### Raw Identifiers `[6.2]` (SE-0451)

Backticks can now wrap any text, including spaces. The main use is readable test names and names that start with a digit.

```swift
@Test func `empty cart shows the placeholder`() { }

enum HTTPStatus: Int {
    case `200` = 200
    case `404` = 404
}
let status = HTTPStatus.`404`
```

#### Interpolating Optionals With a Default `[6.2]` (SE-0477)

`"\(optional ?? "none")"` only compiles when both sides have the same type. The new `default:` parameter accepts a string for any optional.

```swift
let age: Int? = nil
// print("Age: \(age ?? "unknown")")        // error: Int and String don't match
print("Age: \(age, default: "unknown")")    // "Age: unknown"
```

#### Optional Existentials Without Parentheses `[6.4]` (SE-0521)

`any P?` used to be an error ("optional of what?"). It now means what everyone expected.

```swift
var delegate: any PaymentDelegate?          // was: (any PaymentDelegate)?
func makePreview() -> some View? { nil as Text? }
var handler: (any Sendable & Codable)?      // compositions still need parentheses
```

#### Module Selectors `[6.3]` (SE-0491)

`Module.Name` can be hijacked: if any visible type is also called `Module`, the lookup goes into that type. `Module::Name` always means "the top-level declaration `Name` in module `Module`".

```swift
import SwiftUI
import MyDesignSystem                        // also declares a `View` protocol

struct ProfileScreen: SwiftUI::View {        // unambiguous
    var body: some SwiftUI::View { Text("Hi") }
}

let data = "text".Foundation::data(using: .utf8)    // pick one module's extension member
let task = Swift::Task { }                           // concurrency and Regex types are reachable through `Swift`
```

Use it to work around collisions you cannot fix. If your own API forces callers to write a selector, rename the API instead.

#### Availability: `anyAppleOS` `[6.4]`

Apple's platforms share version numbers since the 26 releases, so one spelling can cover all of them.

```swift
@available(anyAppleOS 27, *)
func showSmartSummary() { }

if #available(anyAppleOS 26, macOS 26.4, *) {    // a specific platform listed alongside takes precedence
    useNewAPI()
}

@available(anyAppleOS 27, *)
@available(tvOS, unavailable)                    // carve out one platform
func startWorkout() { }

#if os(anyAppleOS)
import Darwin
#endif
```

`anyAppleOS` works for versions 26.0 and later. For older versions keep listing platforms individually.

#### Per-Declaration Warning Control: `@diagnose` `[6.4]` (SE-0522)

Compiler flags apply to a whole module. `@diagnose` changes how one **diagnostic group** behaves inside one declaration: silence a known warning without hiding it everywhere, or make a group an error in critical code.

```swift
@diagnose(DeprecatedDeclaration, as: ignored, reason: "Legacy login is removed in 4.0")
func signInWithLegacyToken() {
    LegacyAuth.signIn()                 // no deprecation warning in this function only
}

@diagnose(StrictMemorySafety, as: error)
struct PacketParser { }                 // unsafe constructs inside this type must be acknowledged

@diagnose(DeprecatedDeclaration, as: warning)
extension Checkout { }                  // keep these as warnings even under -warnings-as-errors
```

Behaviours: `ignored`, `warning`, `error`. It attaches to functions, types, extensions, properties, and imports. The group name is what the compiler prints in brackets with `-print-diagnostic-groups`, for example `[#DeprecatedDeclaration]` (§62).

#### Memberwise Initializers and Private Properties `[6.4]` (SE-0502)

**Before:** one `private` stored property made the whole synthesized memberwise initializer `private`, so you had to write the initializer by hand. **Now** private properties that already have a value are simply left out.

```swift
struct Session {
    var userID: String
    var token: String
    private var retryCount = 0          // has a default value → excluded from the initializer
    private var lastError: Error?       // optionals default to nil → excluded
}

let session = Session(userID: "42", token: "abc")     // internal init(userID:token:)
```

#### Access Control Additions

```swift
package struct SharedModel { }          // [5.9] SE-0386: visible to every module in the same package, not outside
internal import Algorithms              // [6.0] SE-0409: an implementation detail; cannot appear in your public API
public import Foundation                //        types from it MAY appear in your public API
private import Logging                  //        visible in this file only
```

Access-level imports shorten build times (fewer transitive dependencies) and stop internal dependencies leaking to your clients. The upcoming feature `InternalImportsByDefault` makes plain `import` mean `internal import`.

#### Small Standard-Library Wins

```swift
[1, 2, 3, 4].count(where: { $0.isMultiple(of: 2) })         // [6.0] SE-0220: no intermediate array
let big: Int128 = 170_141_183_460_469_231_731_687_303_715_884_105_727     // [6.0] SE-0425
let indexed = ["a", "b"].enumerated()                       // [6.2] SE-0459: now a Collection (count, subscripts, reversed())

let result = await Result { try await fetchUser(id: 1) }    // [6.4] SE-0530: async closure in Result(catching:)

Task { try await sync() }       // [6.4] SE-0520 warning: a throwing task whose result is never used
_ = Task { try await sync() }   //       silence it explicitly, or handle the error inside the task
```

---

### 34. Typed Throws `[6.0]` (SE-0413)

A plain `throws` function can throw any `Error`, so `catch` always receives `any Error` and needs a cast. Typed throws lets a function declare exactly one error type.

```swift
enum ParseError: Error {
    case empty
    case invalidCharacter(Character, position: Int)
}

func parseDigits(_ text: String) throws(ParseError) -> [Int] {
    guard !text.isEmpty else { throw .empty }                    // the type is known: leading dot works
    return try text.enumerated().map { (offset, ch) throws(ParseError) in
        guard let digit = ch.wholeNumberValue else { throw .invalidCharacter(ch, position: offset) }
        return digit
    }
}

do {
    print(try parseDigits("12a4"))
} catch {
    // `error` is ParseError here, not `any Error`: the switch is exhaustive, no default needed
    switch error {
    case .empty: print("nothing to parse")
    case .invalidCharacter(let ch, let position): print("'\(ch)' at \(position)")
    }
}
```

The three spellings form one system:

| Declaration | Meaning |
|---|---|
| `func f() throws` | Same as `throws(any Error)` |
| `func f() throws(ParseError)` | Throws only `ParseError` |
| `func f() throws(Never)` | Cannot throw; same as no `throws` |

That makes error types work with generics. A generic function can forward whatever its closure throws, including "nothing":

```swift
extension Sequence {
    func mapAll<T, E: Error>(_ transform: (Element) throws(E) -> T) throws(E) -> [T] {
        var output: [T] = []
        for element in self { output.append(try transform(element)) }
        return output
    }
}

let doubled = [1, 2].mapAll { $0 * 2 }                 // E == Never: no `try` needed
let parsed = try ["1", "x"].mapAll { text throws(ParseError) in try parseDigits(text) }
```

Combining different error types in one `do` block falls back to `any Error`; wrap them in your own enum if you need precision:

```swift
enum LoadError: Error { case parse(ParseError), network(URLError) }
```

**When to use it**

- Inside a module where the set of errors is closed and you want exhaustive handling.
- Generic code that forwards errors (`throws(E)`).
- Embedded Swift and other allocation-sensitive code: `any Error` needs an existential box, a typed error does not.

**When not to:** public APIs of libraries that evolve. Adding a new failure later would be a source-breaking change, which is why the standard library and most frameworks keep plain `throws`.

**Interview:** "Typed throws makes the error part of the function's type. It gives exhaustive `catch` and zero-allocation errors, at the cost of flexibility, so I use it internally and keep untyped `throws` at public boundaries."

---

### 35. Generics Upgrades

#### Primary Associated Types `[5.7]` (SE-0346)

Protocols can name their most important associated types in angle brackets, so constraints read like generic types.

```swift
// Before: func total<S: Sequence>(_ xs: S) -> Int where S.Element == Int
func total(_ numbers: some Sequence<Int>) -> Int { numbers.reduce(0, +) }

let names: any Collection<String> = ["a", "b"]          // constrained existential
func makeIDs() -> some Collection<UUID> { [UUID(), UUID()] }

protocol Repository<Model> {                            // declare your own
    associatedtype Model: Identifiable
    func all() async throws -> [Model]
}
func show(_ repository: some Repository<User>) async throws { print(try await repository.all()) }
```

#### Parameter Packs `[5.9]` (SE-0393), Pack Iteration `[6.0]` (SE-0408)

Generics used to abstract over types but not over the **number** of types, which is why APIs had overloads for 2, 3, 4… arguments. A parameter pack is a list of type parameters of any length.

```swift
// `each T` declares a pack; `repeat` expands an expression once per element
func describeAll<each T>(_ values: repeat each T) {
    repeat print(type(of: each values), each values)
}
describeAll(1, "two", 3.0)          // Int 1 / String two / Double 3.0

// Return a tuple with one result per input: run several async operations and keep their types
func firstElements<each C: Collection>(_ collections: repeat each C) -> (repeat (each C).Element?) {
    (repeat (each collections).first)
}
let (number, letter) = firstElements([1, 2], ["a"])       // (Int?, String?)

// Pack iteration: a normal for-loop over the pack, with early exit
func allEqual<each T: Equatable>(_ lhs: repeat each T, to rhs: repeat each T) -> Bool {
    for (left, right) in repeat (each lhs, each rhs) {
        if left != right { return false }
    }
    return true
}
allEqual(1, "a", to: 1, "a")        // true
```

Where you benefit without writing packs yourself: SwiftUI views with more than 10 children, `#expect` with any argument count, tuple `Equatable` comparisons.

#### Integer Generic Parameters `[6.2]` (SE-0452)

A generic parameter can be a compile-time integer. That is what lets `InlineArray` put its size in the type.

```swift
struct Matrix<let Rows: Int, let Columns: Int> {
    var storage: InlineArray<Rows, InlineArray<Columns, Double>>

    var rowCount: Int { Rows }                      // the parameter is usable as a value
}

let identity = Matrix<2, 2>(storage: [[1, 0], [0, 1]])
// A Matrix<2, 3> cannot be passed where Matrix<3, 2> is expected: sizes are checked by the type system
```

#### Noncopyable Generics `[6.0]` (SE-0427)

Every generic parameter is implicitly `Copyable`. Writing `~Copyable` removes that assumption so the generic code also accepts move-only types.

```swift
struct Box<Value: ~Copyable>: ~Copyable {          // Value may or may not be copyable
    var value: Value
    init(_ value: consuming Value) { self.value = value }
}

extension Box: Copyable where Value: Copyable { }  // Box is copyable whenever its content is

func inspect<T: ~Copyable>(_ value: borrowing T) { }      // works for every type; cannot copy `value` inside
```

Read `T: ~Copyable` as "I do not require copying", not "T is noncopyable". `[6.4]` extends this to protocols: associated types can be `~Copyable` (SE-0503) and `Equatable`, `Comparable`, `Hashable` work for noncopyable types (SE-0499). Ownership itself is covered in §41 and §42.

#### Implicitly Opened Existentials `[5.7]` (SE-0352)

You can pass an `any P` value to a function that takes `some P` or a generic `T: P`. The compiler unwraps ("opens") the box and calls the generic code with the real type inside.

```swift
func render(_ shape: some Shape) -> String { "area \(shape.area())" }

let shapes: [any Shape] = [Circle(radius: 1), Square(side: 2)]
for shape in shapes {
    print(render(shape))            // each element is opened to its concrete type for this call
}
```

This is the bridge between the dynamic world (`any`) and the static world (generics), and it is why you can keep most of your code generic and use `any` only at storage points.

---

### 36. Macros `[5.9]`

A macro is a compile-time function from source code to source code. It runs in a separate sandboxed process, receives the syntax tree of what it is attached to, and returns new syntax that the compiler then type-checks like hand-written code. Macros can only **add** code.

#### Kinds

| Kind | You write | It produces | Examples |
|---|---|---|---|
| Freestanding expression | `#name(args)` | A value | `#expect(a == b)`, `#Predicate { … }`, `#selector`-style helpers |
| Freestanding declaration | `#name(args)` | Declarations | `#Preview { … }` |
| Attached peer | `@Name` | New declarations next to this one | Async wrapper for a completion-handler function |
| Attached member | `@Name` | New members inside the type | Storage and registrar in `@Observable` |
| Attached accessor | `@Name` | `get`/`set` for a property | Property tracking in `@Observable` |
| Attached memberAttribute | `@Name` | Attributes on each member | `@Observable` marks every stored property |
| Attached extension | `@Name` | An extension, usually a conformance | `@Observable` adds `Observable` |
| Attached body `[6.0]` | `@Name` | The function's body | Tracing, remote calls |

One macro can play several roles at once; `@Observable` is member + memberAttribute + extension.

#### Using Macros

```swift
import Testing
#expect(cart.total == 120)                  // on failure shows both sides: "cart.total → 100 == 120"

import SwiftData
@Model final class Trip {                   // expands into persistence-aware storage for each property
    var name: String
    var startDate: Date
    init(name: String, startDate: Date) { self.name = name; self.startDate = startDate }
}

let upcoming = #Predicate<Trip> { $0.startDate > .now }     // type-checked query, translated to a fetch predicate
```

See what a macro generated: in Xcode right-click → **Expand Macro**; on the command line `swiftc -dump-macro-expansions` (§59).

#### Writing a Macro

A macro has two halves in two targets: the **declaration** (what users call) and the **implementation** (a compiler plugin that uses the swift-syntax library). `swift package init --type macro` creates both.

```swift
// 1. Declaration, in your library target
@freestanding(expression)
public macro stringify<T>(_ value: T) -> (T, String) =
    #externalMacro(module: "MyMacrosPlugin", type: "StringifyMacro")

// 2. Implementation, in the macro (plugin) target
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct StringifyMacro: ExpressionMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> ExprSyntax {
        guard let argument = node.arguments.first?.expression else {
            throw MacroExpansionErrorMessage("#stringify needs one argument")
        }
        return "(\(argument), \(literal: argument.description))"
    }
}

@main
struct MyMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [StringifyMacro.self]
}

// 3. Use
let (value, source) = #stringify(2 + 3)      // (5, "2 + 3")
```

Test expansions with `assertMacroExpansion` from `SwiftSyntaxMacrosTestSupport`: you give input source and the exact expected output.

#### Trade-offs

- **For:** removes boilerplate, errors appear at compile time with your own diagnostics, generated code is visible and debuggable.
- **Against:** a dependency on swift-syntax (prebuilt binaries since 6.2 remove most of the build-time cost), harder to read for people who do not expand them, and a macro cannot see anything outside the syntax it is given (no type information about other declarations).
- Prefer a function, generic, protocol extension, or property wrapper when one of those can do the job.

**Interview:** "Macros are type-checked, additive, compile-time code generation. I use the system ones constantly; I write my own only for boilerplate that the type system cannot remove."

---

### 37. Observation `[5.9]` (SE-0395)

The Observation framework tracks **which properties were actually read** and notifies only when those change. It replaced `ObservableObject`/`@Published` for SwiftUI state.

```swift
import Observation

@Observable
final class CartModel {
    var items: [Item] = []
    var couponCode = ""
    @ObservationIgnored var analyticsSession = UUID()      // not tracked

    var total: Decimal { items.reduce(0) { $0 + $1.price } }     // computed properties track what they read
}

struct CartBadge: View {
    let cart: CartModel                    // a plain property: no wrapper needed to observe
    var body: some View {
        Text("\(cart.items.count)")        // this view re-renders only when `items` changes,
    }                                      // not when `couponCode` changes
}
```

| | `ObservableObject` (old) | `@Observable` (new) |
|---|---|---|
| Declare | `class M: ObservableObject` + `@Published` per property | `@Observable class M` |
| Granularity | Any `@Published` change invalidates every observing view | Per property, per reader |
| In a view | `@StateObject`, `@ObservedObject`, `@EnvironmentObject` | `@State`, plain `let`, `@Environment`, `@Bindable` for bindings |
| Nested models and collections | Manual forwarding | Work automatically |
| Requires | Combine | Nothing extra |

#### Observing Outside SwiftUI

```swift
// One-shot: fires once, the next time any property read in the first closure changes
withObservationTracking {
    render(cart.total)                     // properties read here are tracked
} onChange: {
    Task { @MainActor in scheduleRender() }        // called BEFORE the change is applied (willSet)
}

// [6.2] SE-0475: an AsyncSequence of values, re-evaluated after each change
let totals = Observations { cart.total }
for await total in totals {
    print("total is now \(total)")         // several synchronous changes are coalesced into one element
}
```

`[6.4]` SE-0506 adds finer control: `withObservationTracking(options:_:onChange:)` lets you choose `.willSet`, `.didSet`, or both, and `withContinuousObservationTracking(options:)` keeps observing after the first change and returns a token that owns the observation.

Notes: `@Observable` works on classes only; it does not make the class thread-safe (combine it with `@MainActor` for UI models); and `@ObservationIgnored` is required for properties that use property wrappers.

**Interview:** "Observation tracks property reads at run time, so a view depends on exactly the properties its body used. That is why it invalidates less than `ObservableObject`, where any published change refreshes every observer."

---

### 38. Concurrency in Swift 6.x

This section is the release-by-release delta. The complete model (tasks, structured concurrency, cancellation, actors, `Sendable`, streams, pitfalls) is Part VI.

#### Swift 6 Language Mode `[6.0]`

In Swift 5 mode, data-race problems are warnings you can ignore. In Swift 6 mode they are **errors**: if the compiler cannot prove that mutable state is accessed from one place at a time, the program does not build.

```swift
// Package.swift, per target
swiftSettings: [.swiftLanguageMode(.v6)]
// Preview the diagnostics while staying in Swift 5 mode
swiftSettings: [.enableUpcomingFeature("StrictConcurrency")]      // or the flag -strict-concurrency=complete
```

Migration is per module, and modules in different modes link together.

#### Isolation Vocabulary

| Term | Plain meaning |
|---|---|
| Isolation domain | The "owner" of some mutable state: an actor instance, a global actor such as `@MainActor`, or nothing (nonisolated) |
| `Sendable` | A type whose values can safely be shared between domains |
| `sending` `[6.0]` | A single value being handed over: the sender promises not to touch it again |
| Region-based isolation `[6.0]` | The compiler's proof that a non-`Sendable` value is not used after it was passed elsewhere |
| `nonisolated` | A declaration that does not belong to the surrounding actor |
| `nonisolated(unsafe)` `[5.10]` | "Do not check this variable; I guarantee safety myself" |
| `@unchecked Sendable` | The same promise for a whole type |
| `@preconcurrency import` | Treat a not-yet-annotated module leniently |

```swift
final class Draft { var text = "" }                 // mutable class: NOT Sendable

func upload(_ draft: sending Draft) async { }       // SE-0430: takes ownership of the value

func compose() async {
    let draft = Draft()
    draft.text = "Hello"
    await upload(draft)            // OK: region analysis (SE-0414) sees `draft` is never used again
    // draft.text = "edited"       // error: `draft` was sent, using it here could race
}
```

Region-based isolation is why far fewer types need to be `Sendable` in Swift 6 than people expect: creating a value, configuring it, and passing it on is accepted as long as you let go of it.

#### Inheriting the Caller's Isolation

```swift
// SE-0420: `#isolation` evaluates to the actor the CALLER is running on
func track(_ event: String, isolation: isolated (any Actor)? = #isolation) async {
    // runs on the caller's actor: no hop, and non-Sendable arguments are fine
}
```

#### Approachable Concurrency `[6.2]`

Swift 6.0 was strict in a way that hurt ordinary app code: most apps are single-threaded by design, but every type had to be annotated. Swift 6.2 changed the defaults you can opt into.

```swift
// 1. Default isolation (SE-0466): everything in the module is @MainActor unless marked otherwise
//    Package.swift: .defaultIsolation(MainActor.self)        Xcode: "Default Actor Isolation = MainActor"
final class SettingsModel {                    // implicitly @MainActor in such a module
    var theme = "light"
}

// 2. Async functions stay on the caller's actor (SE-0461)
//    Upcoming feature NonisolatedNonsendingByDefault; explicit spelling:
nonisolated(nonsending) func loadSettings() async throws -> Settings {
    try await store.read()                     // runs on whoever called it: no hop, no Sendable requirement
}

// 3. Leaving the actor is explicit (SE-0461)
@concurrent
nonisolated func decodeThumbnail(_ data: Data) async throws -> Image {
    try Image(decoding: data)                  // always on the concurrent thread pool
}
```

The mental model after 6.2: **code runs where it was called from until you write `@concurrent`** (or use a task group, `async let` across actors, or `Task.detached`). Xcode's "Approachable Concurrency" build setting turns on the related upcoming features together.

Other 6.2 additions:

```swift
// Isolated conformance (SE-0470): a @MainActor type satisfies a protocol, usable on the main actor only
extension ProfileModel: @MainActor Equatable {
    static func == (lhs: ProfileModel, rhs: ProfileModel) -> Bool { lhs.name == rhs.name }
}

// Task.immediate (SE-0472): starts running synchronously on the current actor, up to its first suspension
Task.immediate { await model.refresh() }       // no "one runloop turn later" flicker

// Task names (SE-0469): visible in the debugger and Instruments
Task(name: "thumbnail-prefetch") { await prefetch() }

// Isolated deinit (SE-0371): the deinitializer runs on the type's actor
@MainActor final class PlayerController {
    isolated deinit { removeObservers() }
}
```

#### Swift 6.3 and 6.4 Additions

```swift
// [6.3] weak let (SE-0481): an immutable weak reference, so a final class can be checked Sendable
final class Session: Sendable {
    weak let delegate: (any SessionDelegate)?
    init(delegate: any SessionDelegate) { self.delegate = delegate }
}

// [6.4] await inside defer (SE-0493): asynchronous cleanup on every exit path
func withConnection<T>(_ body: (Connection) async throws -> T) async throws -> T {
    let connection = try await pool.acquire()
    defer { await pool.release(connection) }       // the defer body has the isolation of the enclosing function
    return try await body(connection)
}

// [6.4] Task cancellation shields (SE-0504): a region in which cancellation is not observed
func save(_ document: Document) async throws {
    try await write(document)
    await withTaskCancellationShield {
        await commit()            // inside: Task.isCancelled is false, checkCancellation() does not throw
    }
}
Task.hasActiveCancellationShield   // true inside a shield

// [6.4] ~Sendable (SE-0518): state explicitly that a type is NOT Sendable, stopping inference
public class Cursor: ~Sendable {
    var position = 0
}                                  // subclasses may still be made Sendable deliberately
```

Shield facts worth knowing: there is a synchronous overload (`withTaskCancellationShield { cleanup() }`) and an async one; the static `Task.isCancelled` respects the shield while the instance property `task.isCancelled` reports the real state; and shielding `group.addTask` does not shield the child task.

`[6.4]` also adds `Continuation` (SE-0528): a noncopyable continuation created with `withContinuation`. Resuming consumes it, so a double resume is a compile error and a missing resume traps.

#### Bridging Callbacks

```swift
func currentLocation() async throws -> Location {
    try await withCheckedThrowingContinuation { continuation in
        locator.requestLocation { result in
            continuation.resume(with: result)       // must happen exactly once on every path
        }
    }
}
```

`CheckedContinuation` detects a double resume (crash) and a missing resume (log) at run time. `UnsafeContinuation` skips the checks.

#### Cancellation Handlers, Task Locals, Discarding Groups

```swift
// React immediately to cancellation of a callback-based operation
func download(_ url: URL) async throws -> Data {
    let request = Downloader(url: url)
    return try await withTaskCancellationHandler {
        try await request.start()
    } onCancel: {
        request.cancel()           // runs right away, possibly on another thread: must be thread-safe
    }
}

// Task-local values: implicit context that flows into child tasks
enum RequestContext {
    @TaskLocal static var requestID: String?
}
await RequestContext.$requestID.withValue("req-42") {
    await handle()                 // RequestContext.requestID == "req-42" here and in child tasks
}

// Discarding task group (SE-0381): for long-running loops that do not collect results
await withDiscardingTaskGroup { group in
    for await connection in server.connections {
        group.addTask { await serve(connection) }      // finished children are released immediately
    }
}
```

#### Limiting Parallelism

A classic interview task: process N items with at most `limit` running at once, keeping the input order.

```swift
func mapConcurrently<Input: Sendable, Output: Sendable>(
    _ items: [Input],
    limit: Int,
    _ transform: @Sendable @escaping (Input) async throws -> Output
) async throws -> [Output] {
    try await withThrowingTaskGroup(of: (Int, Output).self) { group in
        var results = [Output?](repeating: nil, count: items.count)
        var nextIndex = 0

        func startNext() {
            let index = nextIndex
            nextIndex += 1
            group.addTask { (index, try await transform(items[index])) }
        }

        while nextIndex < min(limit, items.count) { startNext() }     // fill the window

        while let (index, output) = try await group.next() {          // one finished → start one more
            results[index] = output
            if nextIndex < items.count { startNext() }
        }
        return results.map { $0! }
    }
}
```

#### Actor Reentrancy

An actor runs one piece of synchronous code at a time, but at every `await` inside it other calls may run. State you checked before the `await` may be different after it.

```swift
actor ImageLoader {
    private var cache: [URL: Image] = [:]
    private var inFlight: [URL: Task<Image, Error>] = [:]

    func image(for url: URL) async throws -> Image {
        if let cached = cache[url] { return cached }
        if let running = inFlight[url] { return try await running.value }     // join the existing download

        let task = Task { try await download(url) }
        inFlight[url] = task                    // recorded BEFORE the first await: no duplicate downloads
        defer { inFlight[url] = nil }

        let image = try await task.value        // ← other callers interleave here
        cache[url] = image
        return image
    }
}
```

Without `inFlight`, two callers asking for the same URL would both miss the cache and both download.

#### When to Use What

| Need | Tool |
|---|---|
| UI state | `@MainActor` (or module default isolation) |
| Shared mutable state used from async code | `actor` |
| A small critical section in synchronous code | `Mutex` (§49) |
| One counter or flag | `Atomic` (§49) |
| A fixed number of parallel operations | `async let` |
| A dynamic number of parallel operations | Task group |
| CPU-heavy work off the caller's actor | `@concurrent` function |
| Work started from a button tap | A stored `Task`, cancelled when no longer needed |

**Interview:** "Swift 6 made data races compile errors; 6.2 made the defaults fit apps by keeping code on the caller's actor and making parallelism explicit with `@concurrent`; 6.3 and 6.4 filled gaps such as `weak let`, async `defer`, and cancellation shields."

---

### 39. Swift Testing

Swift Testing (the `Testing` module, in the toolchain since 6.0) replaces XCTest for unit tests. Tests are functions marked `@Test`, checks are the `#expect` and `#require` macros, and tests run in parallel by default.

#### Basics

```swift
import Testing
@testable import Shop

@Suite("Cart")
struct CartTests {
    // Stored properties are created fresh for EVERY test: init is setUp, deinit is tearDown
    let cart: Cart
    init() { cart = Cart(taxRate: 0.2) }

    @Test("Adding an item increases the count")
    func addItem() {
        var cart = cart
        cart.add(Item(name: "Book", price: 10))
        #expect(cart.items.count == 1)                 // on failure prints the value of each sub-expression
        #expect(cart.total == 12)
    }

    @Test func emptyCartHasNoFirstItem() throws {
        let first = try #require(Cart.sample.items.first)   // unwraps or ends the test with a failure
        #expect(first.name == "Book")
    }

    @Test func negativePriceIsRejected() {
        #expect(throws: CartError.invalidPrice) {
            try Item(validating: "Book", price: -1)
        }
    }
}
```

`#expect` records a failure and continues; `try #require` records a failure and stops the test. Use `#require` for preconditions the rest of the test depends on.

#### Parameterized Tests

One test function, many inputs. Each argument is reported, run, and re-runnable as its own test case.

```swift
@Test("Discount codes", arguments: [
    ("WELCOME10", 0.10),
    ("VIP25", 0.25),
    ("EXPIRED", 0.0),
])
func discount(code: String, expected: Double) {
    #expect(Discounts.rate(for: code) == expected)
}

@Test(arguments: Currency.allCases, [1, 100, 10_000])       // two collections: every combination
func formatting(currency: Currency, amount: Int) {
    #expect(!Money(amount, currency).formatted.isEmpty)
}

@Test(arguments: zip(["a", "bb"], [1, 2]))                  // zip: pairs instead of combinations
func length(text: String, expected: Int) { #expect(text.count == expected) }
```

#### Traits

Traits configure a test or a whole suite.

```swift
extension Tag {
    @Tag static var networking: Self
    @Tag static var slow: Self
}

@Suite(.tags(.networking), .serialized)                 // run this suite's tests one at a time
struct APITests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["API_KEY"] != nil))
    func liveRequest() async throws { }

    @Test(.disabled("Flaky until the server fix ships"), .bug("https://example.com/issues/42"))
    func upload() { }

    @Test(.timeLimit(.minutes(1)), .tags(.slow))
    func bigImport() async { }
}
```

#### Async Code, Events, and Known Issues

```swift
@Test func loadsProfile() async throws {                 // async tests just work
    let model = ProfileModel(service: StubService())
    await model.load()
    #expect(await model.title == "Ada")
}

// Replace XCTestExpectation: the closure must be confirmed the expected number of times
@Test func emitsThreeProgressEvents() async {
    await confirmation(expectedCount: 3) { progressed in
        let uploader = Uploader(onProgress: { _ in progressed() })
        await uploader.run()
    }
}

// A failure you already know about: reported as "known issue", not as a failure
@Test func parsesLegacyFormat() {
    withKnownIssue("Parser drops the last field") {
        #expect(try LegacyParser.parse(sample).fields.count == 4)
    }
}
```

#### Newer Features

```swift
// [6.2] Exit tests: the body runs in a child process, so you can test crashes
@Test func negativeCapacityTraps() async {
    await #expect(processExitsWith: .failure) {
        _ = RingBuffer<Int>(capacity: -1)          // precondition failure
    }
}

// [6.2] Attachments: keep extra evidence with the test result
@Test func exportsReport() throws {
    let report = try Exporter.makeReport()
    Attachment.record(report.text, named: "report.txt")
    #expect(report.pageCount == 3)
}

// [6.3] Issue severity: record a warning that does not fail the test
Issue.record("Response took longer than 1 s", severity: .warning)

// [6.3] Cancel a test (or one argument of a parameterized test) from inside
@Test(arguments: Rocket.allCases)
func staticFire(rocket: Rocket) throws {
    if rocket.usesSolidFuel { try Test.cancel("Static fire does not apply to solid-fuel rockets") }
    #expect(rocket.runStaticFire())
}
```

`[6.4]` adds interoperability with XCTest: `XCTAssert…` called from a Swift Testing test and `#expect` called inside an `XCTestCase` are reported correctly, controlled by the `SWIFT_TESTING_XCTEST_INTEROP_MODE` environment variable. It also adds repeating individual test cases and `Transferable` attachments.

#### XCTest → Swift Testing

| XCTest | Swift Testing |
|---|---|
| `class FooTests: XCTestCase` | `struct FooTests` (optionally `@Suite`) |
| `func testBar()` | `@Test func bar()` |
| `XCTAssertEqual(a, b)`, `XCTAssertTrue(x)`, `XCTAssertNil(y)` | `#expect(a == b)`, `#expect(x)`, `#expect(y == nil)` |
| `try XCTUnwrap(x)` | `try #require(x)` |
| `XCTAssertThrowsError(try f())` | `#expect(throws: SomeError.self) { try f() }` |
| `setUp()` / `tearDown()` | `init()` / `deinit` (use a class or actor suite for `deinit`) |
| `XCTestExpectation` + `wait` | `await confirmation { }` |
| `XCTSkip` | `.enabled(if:)`, `.disabled()`, `try Test.cancel()` |
| `continueAfterFailure = false` | `try #require(...)` |
| Serial by default | Parallel by default; `.serialized` to opt out |
| `XCTFail("msg")` | `Issue.record("msg")` |

Both frameworks can live in the same test target, so you can migrate one file at a time. UI tests (`XCUIApplication`) and performance tests (`measure { }`) still use XCTest.

```bash
swift test                                  # runs both frameworks
swift test --filter CartTests               # one suite
swift test --filter "CartTests/addItem"     # one test
swift test --disable-xctest                 # only Swift Testing
```

**Interview:** "Swift Testing gives me one expressive assertion, parameterized cases as first-class tests, traits instead of naming conventions, and parallel execution. Because suites are value types created per test, shared mutable state between tests disappears by construction."

---

## Part III — Systems Programming in Swift

Goal of this part: predictable performance and memory, safe by default, unsafe only at marked boundaries.

### 40. Memory Model: What Costs What

| Thing | Where it lives | Cost to know |
|---|---|---|
| Local struct / enum / tuple | Stack or registers | Free to create; copy = memberwise copy (+ retains for any reference fields) |
| Class instance / actor | Heap | `malloc` + 16-byte header (isa + refcounts on 64-bit); every copy of the reference = atomic retain/release |
| `Array`, `Dictionary`, `Set`, `String` | Struct handle on stack, buffer on heap | Copy = retain; mutation of shared buffer = full copy (COW) |
| Small `String` (≤ 15 UTF-8 bytes) | Inline in its 16 bytes | No allocation |
| Escaping closure with captures | Heap context box | Allocation + retain/release |
| `any P` (existential) | 3-word inline buffer; larger values boxed on heap | Possible allocation + witness-table call |
| `indirect enum` case | Heap box | Allocation |
| Generic `<T>` (specialized) | Same as concrete type | Zero overhead |
| Generic `<T>` (unspecialized, across modules) | Passed with metadata + witness tables | Indirect calls, possible boxing |
| `InlineArray`, `Span`, `~Copyable` structs | Inline / stack | No allocation, no refcounting |

Allocation and atomic refcounting are the two costs you hunt first in a hot path.

---

### 41. Ownership: `borrowing`, `consuming`, `inout`, `consume` `[5.9]`

Every parameter has an ownership convention. Defaults: regular parameters are *borrowed*; initializer parameters and setters' `newValue` are *consumed*.

```swift
func inspect(_ buffer: borrowing [UInt8]) -> Int { buffer.count }   // read-only loan, no copy
func store(_ buffer: consuming [UInt8]) { storage = buffer }        // callee takes ownership
func fill(_ buffer: inout [UInt8]) { buffer.append(0) }             // exclusive mutable loan

var big = [UInt8](repeating: 0, count: 1 << 20)
store(consume big)        // end big's lifetime here: guaranteed no copy, no COW later
// big is uninitialized now; using it is a compile error
```

| Keyword | Caller keeps value? | Callee may mutate? | Copy made? |
|---|---|---|---|
| `borrowing` | Yes | No | Never implicitly (explicit `copy x` required for copyable types) |
| `consuming` | No (or caller copies first) | Yes (it owns it) | Only if the caller still needs it |
| `inout` | Yes, updated | Yes | No |

`consume x` ends a binding's lifetime early; `copy x` makes an explicit copy where implicit copies are disallowed.

**Law of exclusivity:** a variable can have many simultaneous reads *or* one write, never overlapping. Violations are compile errors where provable, run-time traps otherwise (`swap(&a[0], &a[0])`).

---

### 42. Noncopyable Types: `~Copyable` `[5.9, generics 6.0]`

Unique ownership: the value can be moved, never duplicated. Structs and enums can have a `deinit`.

```swift
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

struct FileDescriptor: ~Copyable {
    private let fd: Int32

    init?(path: String) {
        let fd = open(path, O_RDONLY)
        guard fd >= 0 else { return nil }
        self.fd = fd
    }

    borrowing func read(into buffer: UnsafeMutableRawBufferPointer) -> Int {
        #if canImport(Darwin)
        Darwin.read(fd, buffer.baseAddress, buffer.count)
        #else
        Glibc.read(fd, buffer.baseAddress, buffer.count)
        #endif
    }

    consuming func close() {       // explicit end of life
        _ = sysClose(fd)
        discard self               // skip deinit: we already cleaned up
    }

    deinit { _ = sysClose(fd) }    // runs exactly once if close() wasn't called
}

private func sysClose(_ fd: Int32) -> Int32 { close(fd) }

func use() {
    guard let file = FileDescriptor(path: "/etc/hosts") else { return }
    // let copy = file      // error: FileDescriptor is noncopyable
    file.close()            // consumed; using `file` after this is a compile error
}
```

Rules:

- No implicit copies; passing requires `borrowing`, `consuming`, or `inout` on the parameter.
- Methods are `borrowing` by default; mark `consuming` or `mutating` as needed.
- `discard self` is only allowed in a `consuming` method of a type whose stored properties are trivially destroyed.
- Can be stored in `Optional`, generic types written with `T: ~Copyable`, classes, and actors.
- `[6.4]` Noncopyable types can conform to `Equatable`, `Comparable`, `Hashable`; associated types may be `~Copyable`.
- Classes can't be `~Copyable` (a reference is always copyable); they can *contain* noncopyable values.

Why it matters: RAII-style resources (file descriptors, locks, sockets), no ARC traffic, state machines where using a stale state is a compile error:

```swift
struct Draft: ~Copyable { consuming func submit() -> Submitted { Submitted() } }
struct Submitted: ~Copyable { }
```

---

### 43. Lifetimes: `~Escapable` `[6.2]`

A `~Escapable` value cannot outlive the thing it depends on: it can't be returned freely, stored in a global, or captured by an escaping closure. This is how `Span` is a *safe* pointer: the compiler ties the span's lifetime to the array it views.

```swift
func firstByte(of bytes: Span<UInt8>) -> UInt8? {
    bytes.isEmpty ? nil : bytes[0]
}

func demo() {                  // inside a function: a span can't be stored in a global
    var data: [UInt8] = [1, 2, 3]
    let s = data.span          // borrow of `data`
    // data.append(4)          // error: `data` is borrowed while `s` is alive
    print(firstByte(of: s) ?? 0)
}
```

Writing your *own* functions that return `~Escapable` values requires lifetime-dependency annotations. In Swift 6.4 that is still experimental: the attribute is spelled `@_lifetime(...)` and needs `-enable-experimental-feature Lifetimes`. Consuming the standard library's spans needs no annotation.

---

### 44. The Span Family `[6.2]`

Safe replacements for `Unsafe*BufferPointer`: bounds-checked, lifetime-checked at compile time, no retain/release, no allocation.

| Type | Replaces | Use |
|---|---|---|
| `Span<T>` | `UnsafeBufferPointer<T>` | Read-only view of contiguous typed memory |
| `MutableSpan<T>` | `UnsafeMutableBufferPointer<T>` | In-place mutation of initialized memory |
| `RawSpan` | `UnsafeRawBufferPointer` | Read-only untyped bytes (parsing) |
| `MutableRawSpan` | `UnsafeMutableRawBufferPointer` | Writable bytes |
| `OutputSpan<T>` | manual `initialize(...)` | Appending into *uninitialized* capacity |
| `UTF8Span` | `String.utf8` + pointers | Validated UTF-8 view |

```swift
func checksum(_ bytes: Span<UInt8>) -> UInt32 {
    var sum: UInt32 = 0
    for i in bytes.indices {
        sum = sum &+ UInt32(bytes[i])
    }
    return sum
}

let payload: [UInt8] = [0xDE, 0xAD, 0xBE, 0xEF]
checksum(payload.span)                       // Array, ArraySlice, ContiguousArray, InlineArray, Data… expose .span
checksum(payload.span.extracting(0..<2))     // sub-span, still safe

func zeroFirst(_ samples: inout [Int]) {     // spans live in local scopes, never in globals
    var ms = samples.mutableSpan
    ms[0] = 99                               // in-place, exclusive access to `samples` while `ms` lives
}

// Build an array by initializing its buffer directly: no zero-fill, no intermediate copies
let squares = [Int](capacity: 8) { (out: inout OutputSpan<Int>) in
    for i in 0..<8 { out.append(i * i) }
}

// Raw bytes → typed values (parsing a header)
func readLength(_ raw: RawSpan) -> UInt32 {
    UInt32(bigEndian: raw.unsafeLoadUnaligned(fromByteOffset: 0, as: UInt32.self))
}
```

API design rule: take `Span<T>` (not `[T]`, not `UnsafeBufferPointer<T>`) when a function only needs to *read* contiguous elements. Callers with any contiguous container pay nothing.

`[6.2]` C/C++ interop: C pointers annotated with bounds (`__counted_by`) and lifetime (`__lifetimebound` / `__noescape`) attributes import as `Span` overloads. `[6.4]` C++20 `std::span` bridges to `Span` transparently.

---

### 45. `InlineArray` `[6.2]`

Fixed-size array stored inline: on the stack, or directly inside the enclosing struct/class. No heap buffer, no COW, no refcount.

```swift
var grid: [9 of Int] = .init(repeating: 0)          // sugar for InlineArray<9, Int>
let rgb: InlineArray<3, UInt8> = [255, 128, 0]      // count checked at compile time
let ids = InlineArray<4, Int> { index in index * 10 }

grid[4] = 5
for i in grid.indices { print(grid[i]) }
print(MemoryLayout<[9 of Int]>.size)                // 72: exactly 9 × 8, no header

struct Packet {
    var header: [4 of UInt8]                        // laid out inside Packet, like a C array
    var length: UInt16
}
```

| | `Array<T>` | `InlineArray<N, T>` |
|---|---|---|
| Size | Dynamic | Fixed at compile time |
| Storage | Heap buffer | Inline |
| Copy | O(1) retain, COW on write | O(N) eager copy |
| `Sequence`/`Collection` | Yes | No (index with `indices`, or use `.span`) |
| Noncopyable elements | No | Yes |

`[6.4]` `InlineArray` conforms to `Iterable` (§46), so `for x in inlineArray` works and borrows each element instead of copying it. On 6.2 and 6.3, loop over `indices`. `InlineArray` is still not a `Sequence` or `Collection`.

---

### 46. Swift 6.4 Ownership Types

All of these exist so performance-critical code can avoid ARC and copies *without* dropping to unsafe pointers.

#### `borrow` / `mutate` Accessors (SE-0507)

`get` returns a **copy**; `set` writes a whole new value. `borrow`/`mutate` hand out direct access to the storage instead, which is required for noncopyable values and avoids copies for big ones.

```swift
public struct Wrapper<Value: ~Copyable>: ~Copyable {
    private var stored: Value

    public init(_ value: consuming Value) { stored = value }

    public var value: Value {
        borrow { stored }                 // read in place, no copy
        mutate { &stored }                // modify in place
    }
}

var w = Wrapper(Token())                  // Token: ~Copyable
w.value.refresh()                         // goes through `mutate`, no copy
```

Returning memory reached through an unsafe pointer (`pointer.pointee`) from these accessors is not allowed in ordinary code: the standard library's `UniqueBox` does it with an underscored attribute. Use the accessors over stored properties, or use `UniqueBox` itself.

#### New Standard-Library Types

| Type | What it is | Think of it as |
|---|---|---|
| `UniqueBox<T>` (SE-0517) | Uniquely owned heap allocation of one value, no refcount | Rust `Box<T>` / C++ `unique_ptr<T>` |
| `UniqueArray<T>` (SE-0527) | Growable, noncopyable array: no COW checks, can hold noncopyable elements | Rust `Vec<T>` |
| `Ref<T>` / `MutableRef<T>` (SE-0519) | Storable borrow / exclusive borrow of a single value | A one-element `Span` / `MutableSpan` |
| `Iterable` (SE-0516) | Iteration protocol that *borrows* elements (in span batches) instead of copying them; `for … in` works with it | `Sequence` for noncopyable / zero-copy iteration |
| `Continuation` | Compile-time-checked resume-exactly-once continuation | Noncopyable `CheckedContinuation` |

```swift
var box = UniqueBox([256 of Int](repeating: 0))   // 2 KB lives on the heap, owned by `box`
box.value[0] = 1                                  // mutate in place through the accessor
// let other = box                                // error: noncopyable; use `consume box` to move
```

The API surface in the 6.4 standard library:

```swift
// Noncopyable and ~Escapable values can't be globals, so this tour runs inside a function
func tour(config: Int, counter: inout Int) {
    // UniqueBox<Value: ~Copyable>
    var box = UniqueBox(Token())          // init(_ value: consuming Value)
    box.value.refresh()                   // `value` has borrow/mutate accessors
    box.span; box.mutableSpan             // one-element views
    let token = box.consume()             // take the value out, ending the box: `box` can't be used after this

    let numbers = UniqueBox(42)
    let copy = numbers.clone()            // explicit deep copy, only when Value is Copyable

    // UniqueArray<Element: ~Copyable>
    var handles = UniqueArray<FileDescriptor>(capacity: 8)     // also init(); FileDescriptor is the §42 type
    handles.append(FileDescriptor(path: "/tmp/a")!)            // elements are moved in, never copied
    handles.count; handles.capacity; handles.isEmpty
    handles.swapAt(0, 0); handles.reserveCapacity(16)
    for handle in handles { inspect(handle) }              // borrowing iteration through Iterable
    let moved = consume handles                            // transfer the whole array

    // Ref / MutableRef: a borrow you can store in a (~Escapable) struct
    let ref = Ref(config)                 // init(_ value: borrowing Value);  ref.value reads it
    var counterRef = MutableRef(&counter) // init(_ value: inout Value);      counterRef.value += 1
}

// Iterable: the borrowing counterpart of Sequence
// protocol Iterable<Element> { associatedtype BorrowingIterator: BorrowingIteratorProtocol
//                              borrowing func makeBorrowingIterator() -> BorrowingIterator }
// The iterator hands out Span<Element> batches: nextSpan(maximumCount:)
// Conformers in 6.4: Array, ArraySlice, ContiguousArray, InlineArray, Span, UniqueArray
```

The proposal for `UniqueArray` (SE-0527) also describes a fixed-capacity `RigidArray`; only `UniqueArray` is in the 6.4 standard library. Prefer `Sequence` when your type can support it, and add `Iterable` when elements are noncopyable or copying them is the cost you are removing.

Interview framing: "Swift 5.9–6.4 added an ownership system layered *under* the existing value-semantics model. Default code is unchanged; hot paths can opt into move-only types, borrowed views, and in-place accessors and get C/Rust-like control with compile-time safety."

---

### 47. Unsafe Pointers (when you must)

#### Taxonomy

| | Typed | Raw (untyped bytes) |
|---|---|---|
| Single / unknown count, read | `UnsafePointer<T>` | `UnsafeRawPointer` |
| Single / unknown count, write | `UnsafeMutablePointer<T>` | `UnsafeMutableRawPointer` |
| Counted, read | `UnsafeBufferPointer<T>` | `UnsafeRawBufferPointer` |
| Counted, write | `UnsafeMutableBufferPointer<T>` | `UnsafeMutableRawBufferPointer` |

Also: `OpaquePointer` (C incomplete types), `Unmanaged<T>` (manual retain/release of class references), `AutoreleasingUnsafeMutablePointer` (ObjC out-params).

#### Memory States

Memory is one of: **unallocated → allocated (uninitialized) → initialized (bound to T)**. Each transition has its own call:

```swift
let p = UnsafeMutablePointer<String>.allocate(capacity: 2)   // allocated
p.initialize(to: "a")                                        // p[0] initialized
(p + 1).initialize(to: "b")
p[0] = "c"                                                   // assignment requires initialized memory
let moved = p.move()                                         // p[0] back to uninitialized, value returned
(p + 1).deinitialize(count: 1)                               // releases the String
p.deallocate()                                               // must be fully deinitialized first
```

Assigning into uninitialized memory of a non-trivial type (or deallocating initialized memory) is undefined behavior or a leak.

#### Scoped Access (prefer these)

```swift
var value: UInt32 = 0xAABBCCDD
withUnsafeBytes(of: &value) { raw in                  // UnsafeRawBufferPointer
    print(raw.map { String($0, radix: 16) })
}

var numbers = [1, 2, 3]
numbers.withUnsafeMutableBufferPointer { buf in
    buf[0] = 10
}

// Stack scratch space, no malloc
withUnsafeTemporaryAllocation(of: UInt8.self, capacity: 256) { scratch in
    scratch.initialize(repeating: 0)
    // use scratch…
}

// Fast array creation into uninitialized storage (pre-OutputSpan spelling)
let arr = [Int](unsafeUninitializedCapacity: 4) { buf, count in
    for i in 0..<4 { buf.initializeElement(at: i, to: i) }
    count = 4
}
```

**Never let the pointer escape the closure.** It is valid only for the closure's duration.

```swift
// BUG: dangling pointer; the temporary pointer from & dies when the initializer returns
// let bad = UnsafePointer<Int>(&x)
```

#### Reinterpreting Memory

```swift
// Read a T from raw bytes
let n = rawBuffer.load(fromByteOffset: 4, as: UInt32.self)            // must be aligned
let m = rawBuffer.loadUnaligned(fromByteOffset: 1, as: UInt32.self)   // any offset, trivial types only
rawPointer.storeBytes(of: n, toByteOffset: 0, as: UInt32.self)

// Temporarily view memory as another layout-compatible type (e.g. sockaddr_in → sockaddr)
withUnsafePointer(to: &addr) { p in
    p.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
        connect(fd, sa, socklen_t(MemoryLayout<sockaddr_in>.size))
    }
}

// Same-size bit reinterpretation: prefer bitPattern initializers
let bits = Double.pi.bitPattern
let u = UInt32(bitPattern: Int32(-1))
// unsafeBitCast(x, to: T.self) is the last resort
```

Type-punning through typed pointers (`assumingMemoryBound`, `bindMemory`) breaks strict aliasing unless the memory really is bound to that type. Default to raw `load`/`storeBytes`.

#### `Unmanaged`: Passing Objects Through C `void *`

```swift
let ctx = Unmanaged.passRetained(object).toOpaque()                     // +1, hand to C
let obj = Unmanaged<MyClass>.fromOpaque(ctx).takeUnretainedValue()      // borrow inside callback
Unmanaged<MyClass>.fromOpaque(ctx).release()                            // balance when done
```

`passUnretained` when the object is guaranteed to outlive the C usage; `takeRetainedValue` to consume the +1.

---

### 48. Strict Memory Safety `[6.2]`

Opt-in mode that makes every use of an unsafe construct visible at the call site (SE-0458).

```swift
// Enable: swiftc -strict-memory-safety     |  SwiftPM: .strictMemorySafety()
// [6.4] Or for one declaration: @diagnose(StrictMemorySafety, as: warning)

func sum(_ p: UnsafeBufferPointer<Int>) -> Int {
    var total = 0
    for i in 0..<p.count {
        total += unsafe p[i]            // acknowledged, like `try` / `await`
    }
    return total
}

@unsafe func poke(_ address: UInt) { }  // callers must write `unsafe poke(...)`

@safe struct Wrapper {                  // "I use unsafe storage but my API is safe"
    private var storage: UnsafeMutablePointer<Int>
}
```

What it flags: `Unsafe*Pointer`, `unowned(unsafe)`, `unsafeBitCast`, `nonisolated(unsafe)`, `@unchecked Sendable`, `unsafeDowncast`, imported C pointers, and anything marked `@unsafe`. It produces warnings (group `StrictMemorySafety`); escalate with `-Werror StrictMemorySafety`.

Swift's five memory-safety dimensions (good interview list): **lifetime** (no use-after-free), **bounds**, **type**, **initialization**, **thread** (data-race) safety.

---

### 49. Atomics & Locks: `Synchronization` `[6.0]`

```swift
import Synchronization

// Atomic: lock-free single value. ~Copyable, so store it in a `let` (global, class, or actor property)
final class Metrics: Sendable {
    let requests = Atomic<Int>(0)
    let isShuttingDown = Atomic<Bool>(false)

    func record() { requests.wrappingAdd(1, ordering: .relaxed) }
    func snapshot() -> Int { requests.load(ordering: .relaxed) }

    func beginShutdown() -> Bool {
        let (exchanged, _) = isShuttingDown.compareExchange(
            expected: false, desired: true, ordering: .sequentiallyConsistent)
        return exchanged                 // true only for the first caller
    }
}

// Mutex: protects a value; the only way to reach the state is through the lock
final class Cache<Value: Sendable>: Sendable {
    private let storage = Mutex<[String: Value]>([:])

    func value(for key: String) -> Value? { storage.withLock { $0[key] } }
    func insert(_ value: Value, for key: String) { storage.withLock { $0[key] = value } }
}
```

Orderings (weak → strong): `.relaxed` (counters, stats), `.acquiring` / `.releasing` / `.acquiringAndReleasing` (publish/consume data, locks), `.sequentiallyConsistent` (default choice when unsure).

| | `actor` | `Mutex` | `Atomic` |
|---|---|---|---|
| Access | `await` (async) | synchronous | synchronous, lock-free |
| Good for | Async workflows, state that awaits | Short critical sections, sync APIs | One counter/flag/pointer |
| Hazard | Reentrancy across `await` | Deadlock; never hold across `await` | ABA, getting orderings wrong |

Other primitives you may meet: `OSAllocatedUnfairLock` (Apple, pre-6.0), `NSLock`, `DispatchQueue` (serial queue as a lock), `pthread_mutex_t` (must have a stable address: allocate it, don't store it in a struct).

Why `os_unfair_lock` / `pthread_mutex_t` in a Swift struct property is a bug: Swift may *move* the value or pass a temporary copy with `&`; locks need a fixed address. `Mutex` solves this by being noncopyable with stable inline storage.

---

### 50. Integers, Overflow & Bit Manipulation

#### Overflow

```swift
let a: UInt8 = 250
// a + 10                        // TRAPS at run time (overflow is checked, in -O too)
a &+ 10                          // 4: wrapping (also &-, &*, &<<, &>>)
a.addingReportingOverflow(10)    // (partialValue: 4, overflow: true)
a.multipliedFullWidth(by: 2)     // (high: 1, low: 244)
```

`-Ounchecked` removes the overflow checks (and precondition checks); not recommended, prefer `&+` in the audited hot spots.

#### Conversions

```swift
let big = 300
UInt8(exactly: big)              // nil
UInt8(clamping: big)             // 255
UInt8(truncatingIfNeeded: big)   // 44  (low 8 bits)
// UInt8(big)                    // traps
Int8(bitPattern: 0xFF as UInt8)  // -1  (reinterpret bits)
```

#### Bit Operations

```swift
let x: UInt32 = 0b1011_0000
x.nonzeroBitCount            // 3   popcount
x.leadingZeroBitCount        // 24  clz
x.trailingZeroBitCount       // 4   ctz
x.bitWidth                   // 32
x.byteSwapped                // reverse byte order
x.bigEndian                  // host → big-endian (network order)
UInt32(bigEndian: wire)      // big-endian bytes → host
UInt32(littleEndian: wire)

x & (x - 1) == 0             // power of two (for x != 0)
x & (~x + 1)                 // lowest set bit   (x & -x)
x & (x - 1)                  // clear lowest set bit
(x >> 4) & 0xF               // extract a 4-bit field
(x & ~mask) | (v << shift)   // insert a field
1 << n                       // n-th bit
x ^ x == 0                   // XOR trick: find the unpaired element with reduce(0, ^)
```

Shifts: `<<` / `>>` are "smart" (over-shift gives 0 or sign fill, negative shift reverses); `&<<` / `&>>` mask the shift amount like the CPU does. `>>` is arithmetic on signed types, logical on unsigned.

#### Flags: `OptionSet`

```swift
struct Permissions: OptionSet {
    let rawValue: UInt8
    static let read    = Permissions(rawValue: 1 << 0)
    static let write   = Permissions(rawValue: 1 << 1)
    static let execute = Permissions(rawValue: 1 << 2)
    static let all: Permissions = [.read, .write, .execute]
}
var p: Permissions = [.read, .write]
p.contains(.write); p.insert(.execute); p.remove(.read)
```

---

### 51. Type Layout, Existentials & COW Internals

#### Layout Rules

```swift
struct A { var a: UInt8; var b: UInt64; var c: UInt8 }   // size 17, stride 24, alignment 8
struct B { var b: UInt64; var a: UInt8; var c: UInt8 }   // size 10, stride 16, alignment 8
MemoryLayout<A>.offset(of: \.b)                           // 8
```

- Swift lays out stored properties in declaration order with padding for alignment; `stride` = size rounded up to alignment (what arrays use). Order fields large → small to shrink types.
- Layout of non-`@frozen` Swift structs is not a stable ABI promise across library versions. For a guaranteed C layout, declare the struct in a C header and import it.
- Enum optimizations: `Optional<AnyObject>`, `Optional<UnsafePointer<T>>` are pointer-sized (nil uses the null "extra inhabitant"); `Optional<Int>` is 9 bytes (stride 16); payload-less enums are 1 byte up to 256 cases.

| Type | Size (64-bit) |
|---|---|
| `Int`, `Double`, any class reference, `UnsafePointer` | 8 |
| `String` | 16 |
| `Substring` | 32 (String + index range) |
| `Array`, `Dictionary`, `Set` | 8 (one buffer reference) |
| `Optional<Int>` | 9 (stride 16) |
| `any P` | 40 = 24 inline buffer + 8 metadata + 8 witness table |
| `any P & Q` | 48 (one more witness table) |
| `any AnyObject`-bound protocol | 16 (reference + witness table) |
| Closure `() -> Void` | 16 (function pointer + context) |

#### Existential Container

`any P` stores the value inline if it fits in 3 words, otherwise allocates a box. Calls go through the protocol witness table. That is why `some P` / generics (static dispatch, no box) are faster, and why `[any Shape]` of large structs allocates per element.

#### Writing Your Own Copy-On-Write Type

```swift
struct Buffer {
    private final class Storage {
        var bytes: [UInt8]
        init(_ bytes: [UInt8]) { self.bytes = bytes }
    }
    private var storage: Storage

    init(_ bytes: [UInt8] = []) { storage = Storage(bytes) }

    var bytes: [UInt8] { storage.bytes }

    mutating func append(_ byte: UInt8) {
        if !isKnownUniquelyReferenced(&storage) {      // shared → copy first
            storage = Storage(storage.bytes)
        }
        storage.bytes.append(byte)
    }
}
```

Accidental COW copies: holding a second reference while mutating (`let old = array; array.append(x)`), mutating a collection stored inside a class/dictionary through a temporary copy, capturing an array in a closure and then mutating the original.

---

### 52. Dispatch & Optimization Attributes

#### Dispatch Kinds

| Kind | Used by | Cost |
|---|---|---|
| Static (direct) | structs, enums, `final`/`private` members, extensions methods, specialized generics | Cheapest, inlinable |
| V-table | non-final class methods | One indirect call |
| Witness table | calls through `any P` or unspecialized generics | One indirect call (+ possible unboxing) |
| Message send | `@objc dynamic`, ObjC classes | `objc_msgSend`, slowest, swizzlable |

Gotcha: a method defined **only in a protocol extension** (not a protocol requirement) is statically dispatched on the static type:

```swift
protocol P { func a() }
extension P { func a() { print("P.a") }; func b() { print("P.b") } }
struct S: P { func a() { print("S.a") }; func b() { print("S.b") } }
let p: any P = S()
p.a()   // S.a  (requirement → witness table)
p.b()   // P.b  (not a requirement → static dispatch on `any P`)
```

How to get static dispatch: `final`, `private`/`fileprivate`, structs, `some P` over `any P`, whole-module optimization (lets the compiler infer `final` for internal classes).

#### Attributes for Library & Hot-Path Authors

| Attribute | Effect |
|---|---|
| `@inlinable` | Exposes the body to client modules so they can inline/specialize it (body becomes ABI-visible source) |
| `@usableFromInline` | Internal declaration that `@inlinable` code may reference |
| `@frozen` | Promises a struct/enum's layout/cases never change (enables direct access across a resilient boundary; exhaustive `switch` without `@unknown default`) |
| `@inline(never)` | Never inline (benchmarks, cold paths, keeping stack frames) |
| `@inline(__always)` | Old underscored hint |
| `@inline(always)` `[6.3]` | *Guaranteed* inlining of direct calls; compile error if impossible |
| `@specialized(where T == Int)` `[6.3]` | Pre-generate a specialized copy of a generic function inside the library for common types (SE-0460; the old underscored spelling was `@_specialize`) |
| `@export(implementation)` `[6.3]` | Expose a function's implementation from an ABI-stable library for client optimization |
| `@_optimize(none)`, `@_semantics` | Underscored, unofficial; know they exist, don't ship them |
| `@discardableResult`, `@warn_unqualified_access` | API hygiene |
| `@abi(...)` `[6.2]` | Keep the old mangled symbol while changing the source-level declaration |

```swift
@specialized(where Values == [UInt8])
public func histogram<Values: Sequence<UInt8>>(of values: Values) -> [256 of Int] {
    var result: [256 of Int] = .init(repeating: 0)
    for v in values { result[Int(v)] += 1 }
    return result
}
```

Library evolution (`-enable-library-evolution`): the module becomes *resilient* — clients access non-frozen types indirectly so the library can change without recompiling clients. Costs performance at the boundary; `@frozen` and `@inlinable` buy it back. Only needed for binary frameworks (Apple's SDKs, XCFrameworks), not for source packages.

---

### 53. C and C++ Interoperability

#### Calling C From Swift

```c
// Sources/CMath/include/cmath_extras.h
#include <stddef.h>
int32_t sum_ints(const int32_t *values, size_t count);
typedef void (*event_cb)(void *context, int32_t code);
void register_callback(event_cb cb, void *context);
```

```swift
import CMath

let values: [Int32] = [1, 2, 3]
let total = values.withUnsafeBufferPointer { sum_ints($0.baseAddress, $0.count) }
let quick = sum_ints(values, values.count)     // arrays convert to pointers implicitly for the call's duration
```

SwiftPM: a target directory containing C sources and `include/` is a C target automatically. For a system library:

```
// Sources/CSQLite/module.modulemap
module CSQLite [system] {
    header "shim.h"
    link "sqlite3"
    export *
}
```

```swift
.systemLibrary(name: "CSQLite", pkgConfig: "sqlite3",
               providers: [.brew(["sqlite3"]), .apt(["libsqlite3-dev"])])
```

Without SwiftPM: `swiftc main.swift -I path/with/modulemap -L libdir -lfoo`, or `-import-objc-header bridge.h` (works for plain C too).

#### Type Mapping

| C | Swift |
|---|---|
| `int`, `unsigned`, `long`, `size_t` | `CInt` (`Int32`), `CUnsignedInt`, `CLong`, `Int` |
| `char`, `bool`, `float`, `double` | `CChar`, `Bool`, `Float`, `Double` |
| `const T *` / `T *` | `UnsafePointer<T>?` / `UnsafeMutablePointer<T>?` |
| `const void *` / `void *` | `UnsafeRawPointer?` / `UnsafeMutableRawPointer?` |
| `const char *` | `UnsafePointer<CChar>?` (pass a Swift `String` directly) |
| `struct S` (complete) | Swift struct `S` with C layout |
| `struct S *` (incomplete) | `OpaquePointer` |
| `T (*)(A)` | `@convention(c) (A) -> T` |
| `enum` | struct with `rawValue` (or Swift enum with `NS_ENUM`/`enum_extensibility`) |
| `T arr[4]` field | tuple `(T, T, T, T)` |
| `#define N 10` | constant; function-like macros are **not** imported |
| `_Nullable` / `_Nonnull` | `T?` / `T` (unannotated → implicitly unwrapped `T!`) |

#### Strings Across the Boundary

```swift
puts("hello")                                        // String → const char* for the call
let s = String(cString: getenv("HOME"))              // copies out of C memory
"path".withCString { p in _ = access(p, F_OK) }      // explicit scope
let owned = strdup("x"); defer { free(owned) }       // you own what C allocates
```

#### C Callbacks

`@convention(c)` closures cannot capture. Pass state through the `void *` context:

```swift
final class Counter { var hits = 0 }
let counter = Counter()
let ctx = Unmanaged.passRetained(counter).toOpaque()

register_callback({ context, code in
    let counter = Unmanaged<Counter>.fromOpaque(context!).takeUnretainedValue()
    counter.hits += Int(code)
}, ctx)

// when the C side will never call again:
Unmanaged<Counter>.fromOpaque(ctx).release()
```

#### Exposing Swift to C: `@c` `[6.3]`

```swift
@c(mylib_add)                       // C name; plain `@c` uses the Swift name
public func add(_ a: Int32, _ b: Int32) -> Int32 { a + b }

@c public enum Mode: CInt { case fast, small }

// Implement a function that is ALREADY declared in a C header; signature is checked against it
@c @implementation
public func sum_ints(_ values: UnsafePointer<Int32>?, _ count: Int) -> Int32 {
    var total: Int32 = 0
    for i in 0..<count { total &+= values![i] }
    return total
}
```

Only C-representable types are allowed (integers, pointers, imported C structs, `@c` enums); the compiler emits the C declaration into the generated header. `@c` replaces the unofficial `@_cdecl`.

#### C++ Interop `[5.9]`

```swift
// Package.swift target: swiftSettings: [.interoperabilityMode(.Cxx)]
// swiftc: -cxx-interoperability-mode=default
import CxxStdlib

var v = std.vector<CInt>()
v.push_back(1)
let name = std.string("swift")
```

- Imports classes, methods, templates instantiations, `std::string`, `std::vector`, `std::optional`; `[6.4]` `std::span` ↔ `Span`.
- Reference types: annotate C++ classes with `SWIFT_SHARED_REFERENCE(retain, release)` (from `<swift/bridging>`) to import them as Swift classes.
- The interop mode is viral per module: every module importing a C++-interop module must enable it too.

---

### 54. Talking to the OS

#### Portable libc Import

```swift
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(Android)
import Android
#elseif canImport(WinSDK)
import WinSDK
#endif
```

Compile-time conditions: `#if os(macOS)`, `os(Linux)`, `os(Windows)`, `os(WASI)`, `arch(arm64)`, `arch(x86_64)`, `canImport(M)`, `swift(>=6.2)`, `compiler(>=6.4)`, `hasFeature(X)`, `targetEnvironment(simulator)`, `DEBUG` (custom `-D` flag).

#### Entry Points & Process Basics

```swift
@main
struct Tool {
    static func main() async throws {
        let args = CommandLine.arguments            // [0] = program path
        guard args.count > 1 else {
            fputs("usage: tool <path>\n", stderr)   // stderr, not stdout
            exit(EXIT_FAILURE)                      // 64 = EX_USAGE by convention
        }
        let home = ProcessInfo.processInfo.environment["HOME"]   // or String(cString: getenv("HOME"))
        _ = home
    }
}
```

`@main` needs `-parse-as-library` when compiling a single file with `swiftc` (otherwise top-level code in `main.swift` is the entry point). For real CLIs use `swift-argument-parser`.

#### Raw POSIX File I/O With `errno`

```swift
func readAll(_ path: String) throws -> [UInt8] {
    let fd = open(path, O_RDONLY | O_CLOEXEC)
    guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }   // read errno IMMEDIATELY
    defer { close(fd) }

    var result = [UInt8]()
    var chunk = [UInt8](repeating: 0, count: 64 * 1024)
    while true {
        let n = chunk.withUnsafeMutableBytes { read(fd, $0.baseAddress, $0.count) }
        if n > 0 { result.append(contentsOf: chunk[..<n]) }
        else if n == 0 { break }                       // EOF
        else if errno == EINTR { continue }            // interrupted: retry
        else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
    }
    return result
}
```

Checklist interviewers look for: check every return value, capture `errno` before any other call, handle `EINTR` and short reads/writes, close on all paths (`defer` or a `~Copyable` wrapper), `O_CLOEXEC`.

#### Swift System (typed wrappers)

```swift
import System            // Apple SDKs;  `import SystemPackage` with the swift-system package elsewhere

let path: FilePath = "/tmp/app.log"
let fd = try FileDescriptor.open(path, .writeOnly,
                                 options: [.create, .append],
                                 permissions: [.ownerReadWrite, .groupRead])
try fd.closeAfter {
    try fd.writeAll("started\n".utf8)      // loops on partial writes, throws Errno
}

path.components.map(\.string)              // ["tmp", "app.log"]
path.extension                             // "log"
```

Errors are `Errno` values (`.noSuchFileOrDirectory`, `.permissionDenied`, `.interrupted`); `retryOnInterrupt: true` is the default.

#### Memory-Mapped File

```swift
func withMappedFile<R>(_ path: String, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
    let fd = open(path, O_RDONLY)
    guard fd >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
    defer { close(fd) }

    var st = stat()
    guard fstat(fd, &st) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
    let size = Int(st.st_size)

    guard let base = mmap(nil, size, PROT_READ, MAP_PRIVATE, fd, 0), base != MAP_FAILED else {
        throw POSIXError(.init(rawValue: errno) ?? .ENOMEM)
    }
    defer { munmap(base, size) }
    return try body(UnsafeRawBufferPointer(start: base, count: size))
}
```

#### Running Other Programs: Subprocess `[1.0 with 6.4]`

```swift
import Subprocess

let result = try await run(.name("git"), arguments: ["rev-parse", "HEAD"],
                           output: .string(limit: 4096))
guard result.terminationStatus.isSuccess else { throw ToolError.gitFailed }
let sha = result.standardOutput?.trimmingCharacters(in: .whitespacesAndNewlines)
```

Cross-platform, async, replaces `Foundation.Process`. Add it with `.package(url: "https://github.com/swiftlang/swift-subprocess.git", from: "1.0.0")`.

Streaming form, for long-running children or large output:

```swift
let outcome = try await run(.path("/usr/bin/tail"), arguments: ["-f", "/var/log/app.log"],
                            output: .sequence, error: .discarded) { execution in
    for try await line in execution.standardOutput.strings() {     // async sequence of lines
        if line.contains("ERROR") { print(line) }
    }
    return true
}
print(outcome.terminationStatus, outcome.closureResult)
```

#### Signals

```swift
import Dispatch

signal(SIGINT, SIG_IGN)                                   // disable default handler first
let source = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
source.setEventHandler {
    print("\nshutting down")
    exit(0)
}
source.resume()
dispatchMain()                                            // park the main thread
```

A raw `signal()` handler may only call async-signal-safe functions (no `print`, no allocation, no locks); the dispatch source moves handling to a normal queue.

#### Fast stdin/stdout (contest & tooling)

```swift
import Foundation

let input = FileHandle.standardInput.readDataToEndOfFile()        // one read, then parse bytes
var out = ""
out.reserveCapacity(1 << 16)
for line in String(decoding: input, as: UTF8.self).split(separator: "\n") {
    out += line.uppercased(); out += "\n"
}
FileHandle.standardOutput.write(Data(out.utf8))                    // one write

struct StandardError: TextOutputStream {
    mutating func write(_ s: String) { fputs(s, stderr) }
}
var stderrStream = StandardError()
print("warning: slow path", to: &stderrStream)
```

#### Time & Clocks

```swift
let clock = ContinuousClock()                    // keeps running during sleep; SuspendingClock pauses
let elapsed = clock.measure { work() }           // Duration
try await Task.sleep(for: .milliseconds(250))
let start = ContinuousClock.now
let deadline = start + .seconds(2)
```

#### Threads (when you can't use tasks)

```swift
import Foundation
let t = Thread { compute() }
t.stackSize = 8 << 20
t.start()
```

Never block a Swift Concurrency cooperative-pool thread (semaphores, `sleep()`, sync I/O in a loop): the pool has ~one thread per core. Move blocking work to a dedicated `Thread`/`DispatchQueue` and bridge with a continuation.

---

### 55. Embedded Swift

A compilation mode for microcontrollers and kernels: small, runtime-free binaries (kilobytes), fully specialized generics.

```bash
swiftc -target armv7em-none-none-eabi \
       -enable-experimental-feature Embedded \
       -wmo -Osize -parse-as-library \
       -c main.swift -o main.o
# other triples: armv6m-none-none-eabi, riscv32-none-none-eabi, wasm32-unknown-none-wasm
```

SwiftPM: `swiftSettings: [.enableExperimentalFeature("Embedded")]` plus an embedded triple/toolset.

| Available | Not available |
|---|---|
| Structs, enums, classes, generics (always specialized), closures, optionals, protocols as constraints | Runtime reflection (`Mirror`), `Any`/`AnyObject` dynamic casts of arbitrary types |
| ARC (needs an allocator: `malloc`/`free` or your own), or `-no-allocations` to forbid heap use | Existentials `any P` for non-class protocols (`[6.2]` class-bound `any` is allowed) |
| `String` (`[6.2]` full API), `Array`, `InlineArray`, `Span`, `Atomic` | Objective-C interop, metatype-heavy dynamic features |
| Typed throws (untyped `throws` needs existentials) | Foundation; Swift Concurrency needs an executor you provide |

Related low-level pieces: `@c` for interrupt handlers/vector tables, `[6.3]` `@section("__DATA,config")` and `@used` on global constants for placing a symbol in a named section and keeping it through dead stripping (SE-0492; on functions from 6.5), swift-mmio for memory-mapped registers, `-Xfrontend -function-sections` + linker `--gc-sections` for dead stripping. Diagnostic group for code that won't work in embedded mode: `EmbeddedRestrictions`.

---

### 56. Performance Checklist

Measure first (`swift build -c release`; Instruments Time Profiler / Allocations; `perf` on Linux), then walk this list:

1. **Build settings**: `-O` + whole-module (`swift build -c release` does both). Benchmark only release builds.
2. **Allocations**: `reserveCapacity`; reuse buffers (`removeAll(keepingCapacity: true)`); `InlineArray` / `withUnsafeTemporaryAllocation` for scratch space; avoid `any` boxes and escaping closures in loops.
3. **ARC traffic**: prefer structs without reference fields in hot data; pass `borrowing`; `consume` for hand-offs; `unowned` over `weak` where lifetime is guaranteed (weak = side-table + atomic ops).
4. **Dispatch**: `final`, `private`, `some` over `any`, generics over existentials; `@inlinable` across module boundaries.
5. **COW**: no accidental second reference during mutation; mutate in place (`array[i].field = x`, `dict[key, default: []].append(x)`).
6. **Bounds/overflow checks**: iterate with `for x in array` or over a `Span` (checks hoisted/elided); `&+` in audited arithmetic.
7. **Strings**: work on `utf8` / `UTF8Span` for ASCII-ish parsing; avoid `count` and offset indexing in loops; `Substring` for temporaries.
8. **Collections**: `ContiguousArray` for class elements; `Set`/`Dictionary` lookups instead of `contains` on arrays; `lazy` to skip intermediate arrays; swift-collections `Deque`, `Heap`, `OrderedDictionary`.
9. **Generics across modules**: `@inlinable` or `[6.3]` `@specialized` so clients don't call unspecialized code.
10. **Concurrency**: don't hop actors per element (batch); `@concurrent` for CPU work; never block the cooperative pool.

Micro-benchmark template:

```swift
@inline(never) func blackHole<T>(_ x: T) { }      // stop the optimizer deleting your work

let clock = ContinuousClock()
var best = Duration.seconds(1_000)
for _ in 0..<10 {
    best = min(best, clock.measure { blackHole(work()) })
}
print(best)
```

---

## Part IV — Compiler & Toolchain Commands

Flags evolve between releases. Ground truth is always `swiftc -help`, `swiftc -help-hidden`, `swiftc -frontend -help`, and `swift <subcommand> --help`.

### 57. Toolchain Map

| Tool | Role |
|---|---|
| `swift` | Front door: `swift file.swift` (run script), `swift repl`, `swift build/run/test/package/sdk/format` |
| `swiftc` | Compiler **driver**: plans jobs, invokes the frontend, then the linker |
| `swift-frontend` (`swiftc -frontend`) | The actual compiler: parse → Sema → SIL → LLVM IR → object |
| SwiftPM | `swift build`, `swift test`, `swift run`, `swift package`; `[6.4]` uses the Swift Build engine by default |
| `sourcekit-lsp` | Language server for editors |
| `lldb` | Debugger with the Swift REPL/expression evaluator |
| `swift-format` (`swift format`) | Formatter + linter, ships in the toolchain since 6.0 |
| `docc` | Documentation compiler |
| `swiftly` | Toolchain installer/manager (Linux & macOS) |
| `xcrun`, `xcodebuild`, `xcode-select` | Apple: locate tools/SDKs, build Xcode projects |
| `swift demangle` | Turn `$s4main3addyS2i_SitF` back into `main.add(Swift.Int, Swift.Int) -> Swift.Int` |

```bash
swift --version                      # toolchain + default target
swiftc -print-target-info            # JSON: triple, runtime paths, library search paths
xcrun --find swiftc                  # which binary Xcode uses
xcrun --show-sdk-path                # macOS SDK;  --sdk iphoneos / iphonesimulator for others
xcode-select -p                      # active developer dir;  sudo xcode-select -s /Applications/Xcode.app
swiftly install latest && swiftly use latest
swiftly list                         # installed toolchains;  `swiftly run swift build +6.2` picks one ad hoc
```

### 58. `swiftc` Essentials

```bash
swift main.swift arg1 arg2           # compile + run immediately (script mode)
swiftc main.swift                    # → ./main
swiftc main.swift -o app             # name the output
swiftc a.swift b.swift main.swift -o app      # multi-file: top-level code only in main.swift
swiftc -parse-as-library App.swift -o app     # single file that uses @main instead of top-level code
swiftc -typecheck file.swift         # fastest "does it compile?" (no codegen)
swiftc -parse file.swift             # syntax only
swiftc -O main.swift -o app          # optimized
swiftc -g main.swift -o app          # debug info
swiftc -D DEBUG_LOG main.swift       # define a compilation condition for #if DEBUG_LOG
swiftc -module-name MyTool main.swift
swiftc -v main.swift                 # print the frontend and linker invocations
swiftc -driver-print-jobs main.swift # print the jobs WITHOUT running them
swiftc -j8 *.swift                   # parallel jobs
```

Script with a shebang:

```swift
#!/usr/bin/env swift
print("hello")        // chmod +x script.swift && ./script.swift
```

REPL: `swift repl` (then `:help`, `:quit`, `:type lookup String`).

### 59. Inspecting the Compilation Pipeline

```
Source → Parse (AST) → Sema (typed AST) → SILGen (raw SIL) → SIL optimizer (canonical SIL)
       → IRGen (LLVM IR) → LLVM optimizer → machine code (.o) → linker → executable
```

| Flag | Output | Use it to see |
|---|---|---|
| `-dump-parse` | Untyped AST | How code parses |
| `-dump-ast` | Typed AST | Inferred types, implicit conversions, chosen overloads |
| `-print-ast` | Swift-like source after Sema | Synthesized members (`Equatable`, `Codable`, memberwise init) |
| `-dump-macro-expansions` | Expanded macro source | What a macro generated |
| `-emit-silgen` | Raw SIL | Direct lowering, before optimization |
| `-emit-sil` | Canonical (optimized with `-O`) SIL | retain/release, `alloc_box` vs `alloc_stack`, `witness_method` / `class_method` (dynamic) vs `function_ref` (static), specialization |
| `-emit-ir` | LLVM IR | What LLVM receives |
| `-emit-bc` | LLVM bitcode | |
| `-emit-assembly` (`-S`) | Assembly | Final instructions, inlining, bounds checks |
| `-emit-object` (`-c`) | `.o` | Link later |
| `-emit-module` | `.swiftmodule` | Importable interface |
| `-emit-library` | `.dylib` / `.so` | Dynamic library (`-static` for `.a`) |
| `-emit-executable` | Executable | Default |

```bash
swiftc -O -emit-sil main.swift | swift demangle | less
swiftc -O -emit-assembly main.swift -o main.s
swiftc -O -emit-ir main.swift | swift demangle > main.ll
swiftc -O -emit-sil main.swift | grep -cE 'strong_retain|strong_release|copy_value'   # rough ARC count
swiftc -O -emit-sil main.swift | grep -E 'alloc_ref|alloc_box'                        # heap allocations
swift demangle '$s4main3addyS2i_SitF'
xcrun swift-demangle < crash.txt
nm app | swift demangle | grep ' T '
```

Reading SIL quickly: `alloc_stack` = stack; `alloc_ref` / `alloc_box` = heap; `apply` = call; `function_ref` = direct; `class_method` = v-table; `witness_method` = witness table; `open_existential_addr` = unwrapping `any`; `begin_access [modify] [dynamic]` = run-time exclusivity check.

### 60. Optimization & Code Generation

| Flag | Meaning |
|---|---|
| `-Onone` | No optimization (debug default) |
| `-O` | Optimize for speed (release default) |
| `-Osize` | Optimize for code size |
| `-Ounchecked` | `-O` minus overflow/precondition checks (avoid) |
| `-wmo` / `-whole-module-optimization` | Compile the module as one unit: cross-file inlining, specialization, `final` inference |
| `-lto=llvm-thin` / `-lto=llvm-full` | Link-time optimization across modules |
| `-enforce-exclusivity=checked` / `unchecked` | Run-time exclusivity checks on/off |
| `-assert-config Debug` / `Release` | What `assert` does regardless of `-O` level |
| `-remove-runtime-asserts` | Strip `precondition` checks (unsafe) |
| `-static-stdlib` | Statically link the Swift runtime/stdlib (Linux; not supported on Apple OSes) |
| `-static-executable` | Fully static executable (Linux/musl) |
| `-g`, `-gline-tables-only`, `-gnone` | Debug info levels |
| `-enable-testing` | Allow `@testable import` (debug builds) |
| `-profile-generate -profile-coverage-mapping` | Coverage instrumentation |
| `-profile-use=default.profdata` | Profile-guided optimization |
| `-Xllvm <arg>`, `-Xfrontend <arg>`, `-Xcc <arg>`, `-Xlinker <arg>` | Pass an option straight to LLVM / the frontend / Clang importer / linker |

`assert` is removed in `-O`; `precondition` stays in `-O` and goes in `-Ounchecked`; `fatalError` always traps.

### 61. Language Mode & Feature Flags

```bash
swiftc -swift-version 6 main.swift                        # language mode: 4, 4.2, 5, 6
swiftc -swift-version 5 -strict-concurrency=complete …    # preview Swift 6 data-race diagnostics as warnings
                                                          #   values: minimal | targeted | complete
swiftc -default-isolation MainActor …                     # [6.2] module-wide default actor isolation
swiftc -strict-memory-safety …                            # [6.2] flag unsafe constructs (§48)
swiftc -enable-upcoming-feature ExistentialAny …          # adopt a future-mode feature now
swiftc -enable-upcoming-feature NonisolatedNonsendingByDefault …
swiftc -enable-upcoming-feature ExistentialAny:migrate …  # [6.2] migration mode: warnings + fix-its
swiftc -enable-experimental-feature Embedded …            # experimental (may need a dev snapshot)
swiftc -cxx-interoperability-mode=default …               # C++ interop
swiftc -enable-library-evolution -emit-module-interface … # resilient module + .swiftinterface
swiftc -print-supported-features                          # [6.2] list upcoming/experimental features of this compiler
```

Upcoming features that are not yet on in any language mode (6.4): `ExistentialAny` (require `any`), `InternalImportsByDefault`, `MemberImportVisibility`, `NonisolatedNonsendingByDefault`, `InferIsolatedConformances`, `ImmutableWeakCaptures`. Guard code with `#if hasFeature(ExistentialAny)`.

The compiler version (6.4) and the language mode (5 or 6) are independent: a 6.4 compiler happily builds `-swift-version 5` modules, and modules in different modes link together.

### 62. Diagnostics Control

```bash
swiftc -warnings-as-errors …                 # all warnings → errors
swiftc -no-warnings-as-errors …
swiftc -suppress-warnings …                  # hide all warnings
swiftc -Werror DeprecatedDeclaration …       # [6.1] one diagnostic GROUP → error
swiftc -Wwarning DeprecatedDeclaration …     # keep that group a warning even under -warnings-as-errors
swiftc -Werror StrictMemorySafety …
swiftc -print-diagnostic-groups …            # show [#GroupName] after each diagnostic
swiftc -diagnostic-style=llvm …              # or swift (the richer default)
swiftc -Xfrontend -warn-long-function-bodies=200 …               # ms threshold: find slow type-checking
swiftc -Xfrontend -warn-long-expression-type-checking=200 …
swiftc -Xfrontend -debug-time-function-bodies …
swiftc -driver-time-compilation …            # time per job
swiftc -stats-output-dir stats/ …            # detailed compiler counters as JSON
```

Order matters for `-Werror`/`-Wwarning`: later flags win. `[6.4]` in source: `@diagnose(Group, as: ignored|warning|error)` (§33).

### 63. Modules, Libraries & Linking

```bash
# Build a library module
swiftc -emit-module -emit-library -module-name Geometry -parse-as-library Geometry.swift
#   → Geometry.swiftmodule, libGeometry.dylib (.so on Linux)

# Static variant
swiftc -emit-module -emit-library -static -module-name Geometry -parse-as-library Geometry.swift   # libGeometry.a

# Use it
swiftc main.swift -I . -L . -lGeometry -o app
#   -I  module search path (.swiftmodule / module.modulemap)
#   -L  library search path        -l  link library
#   -F  framework search path      -framework Name

# C in the mix
clang -c helper.c -o helper.o
swiftc main.swift helper.o -import-objc-header helper.h -o app
swiftc main.swift -Xcc -DUSE_FAST_PATH -Xcc -I/opt/include -Xlinker -rpath -Xlinker @executable_path

# Objects first, link later
swiftc -c a.swift b.swift -module-name App
swiftc a.o b.o -o app

# Interfaces
swiftc -emit-module-interface-path Geometry.swiftinterface -enable-library-evolution …   # textual, compiler-version-stable
swiftc -emit-objc-header-path Geometry-Swift.h …                                         # generated header (ObjC / @c)
swiftc -emit-symbol-graph -emit-symbol-graph-dir graphs/ …                               # input for DocC
swiftc -emit-dependencies …                                                              # .d files for make/ninja
```

`.swiftmodule` is a binary, compiler-version-locked format; `.swiftinterface` is the stable textual one used by binary frameworks.

### 64. Targets, SDKs & Cross-Compilation

```bash
swiftc -target arm64-apple-macos15 main.swift
swiftc -target arm64-apple-ios18.0-simulator -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" main.swift
swiftc -target x86_64-unknown-linux-gnu …
# triple = <arch>-<vendor>-<os><min-version>[-<environment>]

swift sdk list                                   # installed Swift SDKs
swift sdk install <url-or-path> --checksum <sha256>
swift sdk remove <id>
swift build --swift-sdk x86_64-swift-linux-musl  # fully static Linux binary from macOS
swift build --swift-sdk <wasm-sdk-id>            # WebAssembly ([6.4] SDK available from swift.org's install page)
swift build --swift-sdk <android-sdk-id>         # [6.3] official Android SDK
swift build --triple arm64-apple-macosx          # plain triple when no separate SDK is needed
swift build --arch arm64 --arch x86_64           # macOS universal binary
lipo -info .build/apple/Products/Release/app
```

Use `swift sdk list` for exact IDs; they embed the toolchain version.

### 65. Sanitizers, Debugging & LLDB

```bash
swiftc -sanitize=address -g main.swift      # ASan: use-after-free, buffer overflow (unsafe code, C interop)
swiftc -sanitize=thread -g main.swift       # TSan: data races (can't combine with ASan)
swiftc -sanitize=undefined -g main.swift    # UBSan (mostly for the C side)
swift build --sanitize=thread
swift test  --sanitize=address
swiftc -enable-actor-data-race-checks …     # run-time checks that actor-isolated code runs on its actor

SWIFT_BACKTRACE=enable=yes ./app            # runtime backtrace on crash (default on Linux; opt-in on macOS)
```

LLDB essentials:

```
lldb ./app                      (build with -g, ideally -Onone)
(lldb) b main.swift:12          breakpoint at file:line
(lldb) br set -n parse          breakpoint by function name
(lldb) br set -E swift          break on Swift error throw
(lldb) r [args]                 run
(lldb) n / s / finish / c       step over / into / out / continue
(lldb) bt                       backtrace ([6.2] async frames and task names shown)
(lldb) v                        frame variables (fast, no code execution)
(lldb) v self.items[0]
(lldb) p expr / po object       evaluate expression / print debugDescription
(lldb) e count = 5              mutate state
(lldb) watchpoint set variable total
(lldb) thread list / thread select 2
(lldb) image lookup -a 0x…      symbolicate an address
(lldb) memory read --size 8 --count 4 --format x <addr>
(lldb) register read
(lldb) br list / br delete 1 / q
```

In code: `dump(value)`, `print(type(of: x))`, `withUnsafePointer(to: &x) { print($0) }`, `Thread.callStackSymbols`, `#file #line #function`, `raise(SIGTRAP)` as a programmatic breakpoint.

### 66. SwiftPM Command Reference

```bash
# Create
swift package init --type executable --name mytool    # types: library, executable, tool (ArgumentParser),
                                                      #        macro, build-tool-plugin, command-plugin, empty
# Build
swift build                              # debug → .build/debug
swift build -c release                   # release (-O, WMO)
swift build -v                           # show compiler invocations
swift build --product mytool             # one product;  --target Core for one target
swift build --show-bin-path
swift build --static-swift-stdlib        # Linux: self-contained binary
swift build -Xswiftc -DTRACE -Xswiftc -strict-memory-safety -Xcc -O2 -Xlinker -lz
swift build -Xswiftc -warnings-as-errors
swift build --build-tests
swift build --traits Foo,Bar             # [6.1] package traits;  --enable-all-traits / --disable-default-traits
swift build --build-system native        # [6.4] fall back to the old engine; values: native | swiftbuild (default) | xcode
swift build -j 8

# Run
swift run                                # the only executable
swift run mytool --flag value            # named product + its arguments
swift run -c release mytool

# Test
swift test
swift test --filter ParserTests                  # regex on Target.Suite/test
swift test --filter ParserTests/emptyInputThrows
swift test --skip SlowTests
swift test --parallel --num-workers 4            # XCTest parallelism (Swift Testing is parallel already)
swift test --no-parallel
swift test list
swift test --enable-code-coverage && swift test --show-codecov-path
swift test --xunit-output results.xml
swift test --disable-xctest                      # only Swift Testing;  --disable-swift-testing for the reverse
swift test -c release -Xswiftc -enable-testing

# Dependencies
swift package resolve                    # fetch per Package.resolved
swift package update                     # move to newest allowed versions
swift package show-dependencies --format json
swift package add-dependency https://github.com/apple/swift-collections --from 1.3.0     # [6.0]
swift package add-target Core --type library
swift package add-target-dependency Collections Core --package swift-collections
swift package edit swift-collections     # local editable checkout;  unedit to undo
swift package show-traits                # [6.3]

# Maintenance
swift package describe --type json
swift package dump-package               # manifest as JSON
swift package clean                      # delete build artifacts
swift package reset                      # delete .build entirely
swift package purge-cache                # global dependency cache
swift package compute-checksum Foo.xcframework.zip
swift package plugin --list
swift package --allow-writing-to-package-directory <plugin-command>
swift package migrate --to-feature ExistentialAny     # [6.2] apply fix-its for an upcoming feature
swift package generate-documentation     # needs swift-docc-plugin

# Format & lint (toolchain-bundled)
swift format --in-place --recursive Sources Tests
swift format lint --strict --recursive Sources
swift format dump-configuration > .swift-format
```

### 67. `Package.swift` Settings Cheat Sheet

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MyTool",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .executable(name: "mytool", targets: ["mytool"]),
        .library(name: "Core", targets: ["Core"]),                 // add type: .static / .dynamic to force linkage
    ],
    traits: [                                                       // [6.1]
        .default(enabledTraits: ["Logging"]),
        "Logging",
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.5.0"),
        .package(url: "https://github.com/apple/swift-system", from: "1.4.0"),
        .package(path: "../LocalLib"),
    ],
    targets: [
        .target(
            name: "Core",
            dependencies: [.product(name: "SystemPackage", package: "swift-system")],
            resources: [.process("Resources")],
            cSettings: [.define("USE_FAST_PATH"), .headerSearchPath("include")],
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .defaultIsolation(MainActor.self),                               // [6.2]
                .strictMemorySafety(),                                           // [6.2]
                .enableUpcomingFeature("ExistentialAny"),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableExperimentalFeature("Embedded"),
                .define("TRACE", .when(configuration: .debug)),
                .interoperabilityMode(.Cxx),
                .treatAllWarnings(as: .error),                                   // [6.2]
                .treatWarning("DeprecatedDeclaration", as: .warning),            // [6.2]
                .unsafeFlags(["-Xfrontend", "-warn-long-function-bodies=200"]),  // blocks use as a versioned dependency
            ],
            linkerSettings: [.linkedLibrary("z"), .linkedFramework("Security", .when(platforms: [.macOS]))]
        ),
        .executableTarget(
            name: "mytool",
            dependencies: ["Core", .product(name: "ArgumentParser", package: "swift-argument-parser")]
        ),
        .systemLibrary(name: "CSQLite", pkgConfig: "sqlite3"),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
    ],
    swiftLanguageModes: [.v6]
)
```

Pick only the settings you need; that block is a menu, not a recommendation. Version requirements: `from: "1.2.0"` (up to next major), `.upToNextMinor(from:)`, `exact:`, `"1.0.0"..<"2.0.0"`, `branch:`, `revision:`. Commit `Package.resolved` for apps and tools; libraries usually don't.

### 68. Build-Time Performance

```bash
swift build -Xswiftc -driver-time-compilation
swift build -Xswiftc -Xfrontend -Xswiftc -warn-long-function-bodies=200 \
            -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=200
swiftc -stats-output-dir stats/ …
xcodebuild -showBuildTimingSummary …
```

What slows the type checker and what fixes it:

- Long chained expressions with literals and overloaded operators → add type annotations, split into `let` steps.
- Huge result-builder bodies → extract subviews/functions.
- Many generic overloads → give closures explicit parameter/return types.
- Debug builds: incremental, per-file; release: whole-module. Split big modules so incremental rebuilds touch less.
- `internal import` (and fewer `public` re-exports) reduces rebuild fan-out.
- Macros: rely on prebuilt swift-syntax `[6.2]`.

### 69. Inspecting Binaries

```bash
file app                         # architecture and file type
size app                         # segment sizes (compare -O vs -Osize)
nm -gU app | swift demangle      # exported symbols        (nm -u: undefined/imported)
strings app | grep -i version
otool -L app                     # macOS: linked dylibs      | Linux: ldd app / readelf -d app
otool -tV app | less             # macOS: disassembly        | objdump -d --demangle app
otool -l app | grep -A4 LC_RPATH # rpaths
lipo -info app                   # architectures in a universal binary;  lipo -thin arm64 app -output app-arm64
dwarfdump --uuid app.dSYM        # match dSYM to binary
atos -o app.dSYM/Contents/Resources/DWARF/app -l 0x100000000 0x100003f20     # symbolicate an address
codesign -dv --entitlements - app
strip -x app                     # strip local symbols
xcrun dyld_info -exports app

# Runtime inspection (macOS)
leaks --atExit -- ./app          # leak check at exit
heap <pid>; vmmap <pid>; sample <pid> 5
xcrun xctrace record --template 'Time Profiler' --launch -- ./app
# Linux
perf record -g ./app && perf report
valgrind --leak-check=full ./app
```

### 70. Xcode From the Command Line

```bash
xcodebuild -list                                         # schemes, targets, configurations
xcodebuild -scheme App -showBuildSettings | grep SWIFT_
xcodebuild -scheme App -configuration Debug \
           -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild test -scheme App -destination 'platform=iOS Simulator,name=iPhone 17' \
           -only-testing:AppTests/ParserTests -enableCodeCoverage YES
xcodebuild -scheme App -destination 'generic/platform=iOS' archive -archivePath build/App.xcarchive
xcodebuild -exportArchive -archivePath build/App.xcarchive -exportOptionsPlist export.plist -exportPath build
xcodebuild clean -scheme App
xcodebuild -resolvePackageDependencies

xcrun simctl list devices
xcrun simctl boot "iPhone 17"
xcrun simctl install booted build/App.app
xcrun simctl launch --console booted com.example.App
xcrun simctl openurl booted "myapp://deeplink"
xcrun simctl io booted screenshot shot.png
xcrun xcresulttool get test-results summary --path Result.xcresult
```

Build-setting ↔ flag map: `SWIFT_VERSION` = `-swift-version`; `SWIFT_OPTIMIZATION_LEVEL` = `-Onone/-O/-Osize`; `SWIFT_COMPILATION_MODE=wholemodule` = `-wmo`; `SWIFT_STRICT_CONCURRENCY` = `-strict-concurrency`; `SWIFT_ACTIVE_COMPILATION_CONDITIONS` = `-D`; `OTHER_SWIFT_FLAGS` = anything else; `SWIFT_TREAT_WARNINGS_AS_ERRORS` = `-warnings-as-errors`; `BUILD_LIBRARY_FOR_DISTRIBUTION` = `-enable-library-evolution` + `.swiftinterface`.

---

## Part V — Style, Drills & Interview Q&A

### 71. Coding Style & API Design

From the official Swift API Design Guidelines, compressed.

#### Naming

- **Clarity at the point of use** beats brevity. Read the call site aloud: `list.insert(x, at: 0)`, `view.fade(from: red)`.
- Omit needless words: `allViews.remove(cancelButton)`, not `removeElement(cancelButton)`.
- Name by role, not type: `var greeting: String`, not `var string: String`.
- Mutating / nonmutating pairs: verb `sort()` / participle `sorted()`; `append(_:)` / `appending(_:)`; noun `union(_:)` / `formUnion(_:)`.
- Booleans read as assertions: `isEmpty`, `hasPrefix`, `canBecomeFirstResponder`.
- Protocols: nouns for "what it is" (`Collection`), `-able/-ible/-ing` for capabilities (`Equatable`, `ProgressReporting`).
- Types and protocols `UpperCamelCase`; everything else `lowerCamelCase`; acronyms uniform (`urlString`, `HTTPClient`, `userID`).
- Factory methods start with `make`: `makeIterator()`.
- First argument label: omit when it forms a phrase with the base name or for value-preserving conversions (`Int64(x)`); keep prepositions (`move(to:)`, `remove(at:)`).
- Document complexity for any computed property that isn't O(1).

#### Modern Idioms: Before → After

| Older style | Prefer now |
|---|---|
| `if let x = x { }` | `if let x { }` |
| `var r: T; if c { r = a } else { r = b }` | `let r = if c { a } else { b }` |
| `func f() -> P` with protocol existential | `-> some P` or `-> any P` (explicit) |
| `func f<T: P>(_ x: T)` | `func f(_ x: some P)` |
| `DispatchQueue.main.async { }` | `@MainActor` / `await MainActor.run { }` |
| Completion handlers | `async throws` |
| `class` + `NSLock` | `actor`, or `Mutex` for synchronous sections |
| `ObservableObject` + `@Published` | `@Observable` |
| `XCTestCase` + `XCTAssert*` | `@Test` + `#expect` / `#require` |
| `NSRegularExpression` | Regex literals `/…/` and `RegexBuilder` |
| `String(format:)`, `DateFormatter` | `value.formatted(...)` FormatStyle |
| `Date()` arithmetic for timing | `ContinuousClock`, `Duration` |
| `UnsafeBufferPointer` parameters | `Span` |
| `(T, T, T, T)` tuple as fixed array | `[4 of T]` |
| `@_cdecl("name")` | `@c(name)` |
| `Process()` | `Subprocess.run` |
| `// swiftlint:disable deprecated` comments | `@diagnose(DeprecatedDeclaration, as: ignored, reason:)` |
| `(any P)?` | `any P?` `[6.4]` |
| `#if os(iOS) \|\| os(macOS) \|\| …` | `#if os(anyAppleOS)` |

#### Structure & Safety Habits

- `let` first; `struct` first; `final class` when you need a class; `private` first, widen on demand.
- Make illegal states unrepresentable: enum with associated values instead of several optionals/booleans.
- `guard` for early exits; keep the happy path unindented.
- No force unwrap/try/cast outside tests and true invariants; when you do, `precondition` with a message is clearer.
- One type or one extension-per-conformance per logical block: `extension User: Codable { }`.
- Inject dependencies through protocols or closures; no singletons reached from deep inside.
- Errors: typed domain enums; never swallow with empty `catch`; don't use `try?` when the failure matters.
- Concurrency: annotate isolation at type level; store `Task` handles you start and cancel them; no unstructured `Task { }` when `async let` / a group works.
- Document public API with `///`, including `- Parameters:`, `- Returns:`, `- Throws:`, `- Complexity:`.
- Automate: `swift format` in CI; warnings as errors for your own targets.

---

### 72. Interview Q&A: New Material

**What changed between Swift 5 and Swift 6?**
The Swift 6 language mode turns data-race safety from warnings into compile errors: values crossing isolation domains must be `Sendable` or provably transferred (`sending`, region-based isolation). It is opt-in per module and interoperates with Swift 5-mode modules.

**What problem does "approachable concurrency" (6.2) solve?**
Most app code is single-threaded but Swift 6 made it annotate everything. Default MainActor isolation removes the annotations; `nonisolated(nonsending)` stops async functions from silently hopping off the caller's actor (fewer `Sendable` errors); `@concurrent` makes real parallelism an explicit choice.

**`nonisolated` vs `nonisolated(nonsending)` vs `@concurrent`?**
`nonisolated` sync functions run wherever they're called. For async functions: `nonisolated(nonsending)` runs on the caller's actor; `@concurrent` always switches to the concurrent pool. With `NonisolatedNonsendingByDefault`, plain `nonisolated async` means nonsending.

**`Sendable` vs `sending`?**
`Sendable` is a property of a *type* (always safe to share). `sending` is a property of one *value at one hand-off* (safe because the sender gives it up).

**Actor vs `Mutex`?**
Actor: async access, may suspend, reentrant at awaits. `Mutex`: synchronous, non-reentrant, never held across `await`. Use `Mutex` for small state touched from sync code or to make a class `Sendable`; actors when operations themselves await.

**What is typed throws for?**
Exhaustive error handling within a module, generic error propagation (`throws(E)`), and avoiding existential boxes (required in Embedded Swift). Not recommended for evolving public APIs.

**What does `~Copyable` give you?**
Unique ownership: resources with deterministic `deinit`, no ARC, compile-time prevention of use-after-consume. `~Copyable` on a generic parameter means "copyability not required".

**`borrowing` vs `consuming` vs `inout`?**
Read-only loan / ownership transfer / exclusive mutable loan. They control where copies and retains happen and are mandatory for noncopyable parameters.

**What is `Span` and why not just `UnsafeBufferPointer`?**
Same machine representation (pointer + count), but `~Escapable`: the compiler guarantees it can't outlive or alias a mutation of its owner, and accesses are bounds-checked. Safe, zero-overhead.

**`Array` vs `InlineArray` vs `UniqueArray`?**
Heap + COW + dynamic / inline + fixed size + eager copy / heap + dynamic + noncopyable (no COW checks, can hold noncopyable elements).

**What is strict memory safety?**
An opt-in checking mode where each unsafe operation needs an `unsafe` marker and unsafe APIs are annotated `@unsafe`, so remaining risk is auditable by grep.

**How do static, v-table, witness-table and message dispatch differ?**
See §52. Follow-up: protocol-extension methods that aren't requirements are statically dispatched.

**Size of `any P`? Why can it allocate?**
40 bytes: 3-word inline buffer + type metadata + witness table. Values larger than 3 words are boxed on the heap.

**How does Swift call C? How does C call Swift?**
Clang importer reads headers via module maps and maps types (§53). Reverse: `@c` functions with generated header, or `@convention(c)` closures without captures plus a `void *` context via `Unmanaged`.

**What's the difference between `-O`, `-Osize`, `-Ounchecked`, WMO?**
See §60. Follow-up: `assert` vs `precondition` vs `fatalError` under each.

**How would you find out whether a call is inlined / dynamically dispatched / allocating?**
`swiftc -O -emit-sil` and look for `function_ref` vs `class_method`/`witness_method`, `alloc_ref`/`alloc_box`; or `-emit-assembly`; confirm with Instruments Allocations.

**What is library evolution / ABI stability?**
ABI stability (5.0): the runtime ships with the OS and binaries built by different compilers interoperate. Module stability (5.1): `.swiftinterface`. Library evolution: resilient layout so a binary framework can add fields/cases without client recompiles; `@frozen`/`@inlinable` opt out for speed.

**What does `withTaskCancellationShield` do and when is it appropriate?**
Runs a region where cancellation isn't observed, for cleanup that must complete (commit/rollback, flushing a file). Keep it short; it delays cooperative cancellation.

**Why can't you store `os_unfair_lock` as a struct property and lock it with `&`?**
Swift values have no stable address; `&` may pass a temporary copy. Use `Mutex`, `OSAllocatedUnfairLock`, or manually allocated storage.

---

### 73. Daily Drills

Do one per day in a scratch file, from memory, then check against the section.

**Language**

1. Write `Stack`, `Queue` (two-array), and a binary min-heap with `insert` / `popMin`. (§31)
2. LRU cache: dictionary + doubly linked list; then wrap it in an `actor`. (§16, §38)
3. `parse(_:) throws(ParseError)` for `"key=value;key=value"` returning `[String: String]`; exhaustive `catch`. (§34)
4. Variadic `zipAll` or `allEqual` with parameter packs. (§35)
5. `@resultBuilder` that builds `[String]` with `if` and `for` support. (§29)
6. Rewrite a 4-branch `if/else` assignment and a `switch` with `return`s as expressions. (§33)

**Concurrency**

7. `mapConcurrently(limit:)` with a task group. (§38)
8. Debounce: an `actor` that cancels the previous `Task` on each call.
9. `AsyncStream` wrapper over a delegate/callback API with `onTermination` cleanup. (§17)
10. Make a class `Sendable` three ways: immutable `let`s, `Mutex`, `actor`; say when each fits. (§49)
11. Reproduce an actor reentrancy bug, then fix it with an in-flight task dictionary. (§38)
12. Timeout helper: race work against `Task.sleep` in a throwing task group; cancel the loser.

**Systems**

13. `~Copyable` `FileDescriptor` with `consuming close()` and `deinit`. (§42)
14. `checksum(_: Span<UInt8>)`; call it with `Array`, `ArraySlice`, `InlineArray`. (§44)
15. Predict `size` / `stride` / `alignment` for three structs; reorder fields to shrink them. (§51)
16. Parse a big-endian `UInt32` length prefix from raw bytes two ways: `loadUnaligned` and shifts. (§47, §50)
17. Implement `popcount`, `isPowerOfTwo`, `reverseBits`, and "single number" with XOR. (§50)
18. Hand-written COW `Buffer` using `isKnownUniquelyReferenced`. (§51)
19. Call `getpid()`, `gethostname`, and `qsort` (with a `@convention(c)` comparator) from Swift. (§53)
20. `readAll(path:)` with `open`/`read`/`close`, `EINTR` handling, `defer`. (§54)
21. Lock-free counter with `Atomic`; one-shot flag with `compareExchange`. (§49)

**Toolchain**

22. Compile one file to SIL, IR and assembly; find a `retain`; make it disappear with `borrowing` or a struct. (§59)
23. Build the same program `-Onone`, `-O`, `-Osize`; compare `size` and run time. (§60)
24. Make a library module with `swiftc -emit-module -emit-library` and link an executable against it. (§63)
25. Create a package with one library, one executable, one test target; run a single test with `--filter`. (§66)
26. Turn on `-strict-concurrency=complete` (or Swift 6 mode) in an old file and fix every diagnostic. (§61)
27. Run a deliberately racy program under `-sanitize=thread`; read the report. (§65)

---

### 74. Self-Quiz (answer aloud in under 30 seconds each)

1. What does `consume` do, and what happens if you use the variable afterwards?
2. Why is `String.count` O(n)?
3. When does `[weak self]` *not* matter?
4. What does `Task.detached` not inherit?
5. Where does an `async` function without annotations run in 6.2 with `NonisolatedNonsendingByDefault`? Without it?
6. What's the size and stride of `Optional<Int>`? Of `Optional<AnyObject>`? Why?
7. Three situations where Swift allocates on the heap without a `class` in sight.
8. Difference between `-emit-silgen` and `-emit-sil`.
9. Which checks survive `-O`? Which don't survive `-Ounchecked`?
10. What's the difference between `@inlinable` and `@inline(always)`?
11. How do you pass a Swift object through a C `void *` and get it back safely?
12. What does `discard self` do and where is it allowed?
13. Why can a `Span` not be stored in a class property?
14. `swift build -c release` implies which two compiler behaviors?
15. How do you run exactly one Swift Testing test from the command line?
16. What does `@diagnose(DeprecatedDeclaration, as: ignored, reason:)` scope to?
17. What is the difference between `Module.Name` and `Module::Name`?
18. Why must `errno` be read immediately after the failing call?
19. Name the five dimensions of memory safety.
20. What does a `.swiftinterface` give you that a `.swiftmodule` doesn't?

---

## Part VI — Swift Concurrency Deep Dive

§16–17 cover the basics and §38 covers what each Swift 6.x release changed. This part is the full mental model, the APIs in depth, and the traps interviewers probe.

### 75. Mental Model

| Concept | What it is |
|---|---|
| **Task** | A unit of asynchronous work. Carries a priority, a cancellation flag, and task-local values. Not a thread. |
| **Job** | The piece of a task between two suspension points. Executors run jobs. |
| **Executor** | Decides where jobs run: the global concurrent executor, an actor's serial executor, the main executor. |
| **Cooperative thread pool** | Backs the global executor. About one thread per CPU core, never grows. Blocking one starves everything. |
| **Suspension point** | Every `await`. The function *may* give up its thread there and resume later, possibly on another thread. |
| **Continuation** | "The rest of the function after an `await`", stored on the heap so the thread can be released. |
| **Isolation domain** | The actor (or none) that protects a piece of mutable state. Checked statically. |

Consequences worth saying out loud:

- `async` does not mean "runs in the background". An async function runs on whatever executor its isolation dictates; concurrency only appears with `async let`, task groups, `Task { }`, or calls into another isolation domain.
- Across an `await`, the thread can change, so thread-local storage and locks held across `await` are bugs. Use task-locals and `Mutex` inside synchronous sections only.
- Across an `await` on an actor, *other work can run on that actor* (reentrancy), so re-check state after every `await`.
- Async frames live on a per-task heap slab, not the thread stack; deep async recursion doesn't overflow the stack but each suspension has a real cost. Don't make hot inner loops async.

### 76. Tasks

```swift
let task = Task(priority: .userInitiated) {     // unstructured: you own the handle
    try await fetchUser()
}
let user = try await task.value                 // wait for result (rethrows)
let result = await task.result                  // Result<User, Error>
task.cancel()                                   // sets the flag; the work must cooperate

Task.isCancelled                                // inside any async context
try Task.checkCancellation()                    // throws CancellationError
try await Task.sleep(for: .seconds(1))          // throws when cancelled
await Task.yield()                              // let other jobs run (long CPU loops)
Task.currentPriority
```

What each way of starting work inherits:

| | Priority | Task-locals | Actor isolation | Cancelled with parent | Awaited automatically |
|---|---|---|---|---|---|
| `async let` | ✓ | ✓ | — (child runs concurrently) | ✓ | ✓ at scope exit |
| Task group child | ✓ | ✓ | — | ✓ | ✓ at group exit |
| `Task { }` | ✓ | ✓ | ✓ (of the enclosing context) | ✗ | ✗ |
| `Task.immediate { }` `[6.2]` | ✓ | ✓ | ✓, and starts synchronously until first suspension | ✗ | ✗ |
| `Task.detached { }` | ✗ | ✗ | ✗ | ✗ | ✗ |

Priorities: `.high` (= `.userInitiated`), `.medium`, `.low` (= `.utility`), `.background`. A low-priority task awaited by a high-priority one is *escalated* (the runtime avoids priority inversion; semaphores and locks defeat this).

Unstructured-task hygiene:

```swift
@MainActor
final class FeedController {
    private var loadTask: Task<Void, Never>?

    func reload() {
        loadTask?.cancel()                          // drop the previous request
        loadTask = Task { [weak self] in            // weak: the task must not keep the screen alive
            do {
                let items = try await API.feed()
                try Task.checkCancellation()        // don't apply stale results
                self?.show(items)
            } catch is CancellationError {
            } catch {
                self?.show(error)
            }
        }
    }

    isolated deinit { loadTask?.cancel() }
}
```

A `Task { }` created inside a method captures `self` strongly without requiring `self.`; a `for await` loop inside it keeps `self` alive until the sequence ends. That is the most common concurrency "leak".

### 77. Structured Concurrency

Rule: a child task cannot outlive the scope that created it. The scope waits for (or cancels) all children before returning, so errors and cancellation propagate automatically.

#### `async let`

```swift
func loadProfile(id: User.ID) async throws -> Profile {
    async let user = api.user(id)            // starts now, in parallel
    async let posts = api.posts(by: id)
    async let badge = api.badgeCount(id)
    return try await Profile(user: user, posts: posts, badge: badge)
}
```

- The child starts immediately; `await` is where you collect it.
- If the scope exits without awaiting a child (early return, thrown error), that child is cancelled **and still awaited** before the scope ends.
- If `user` throws, `posts` and `badge` are cancelled when the error leaves the scope.

#### Task Groups

| API | Results | On child error |
|---|---|---|
| `withTaskGroup(of:)` | Collected with `for await` / `next()` | Children can't throw |
| `withThrowingTaskGroup(of:)` | Collected with `for try await` / `try await next()` | Thrown when *you* pull that result; leaving the body by throwing cancels the rest |
| `withDiscardingTaskGroup` `[5.9]` | Dropped immediately (no memory growth) | — |
| `withThrowingDiscardingTaskGroup` | Dropped | First failure cancels all siblings automatically and is rethrown |

```swift
func thumbnails(for ids: [String]) async throws -> [String: Image] {
    try await withThrowingTaskGroup(of: (String, Image).self) { group in
        for id in ids {
            group.addTask { (id, try await renderThumbnail(id)) }     // addTaskUnlessCancelled also exists
        }
        var result = [String: Image]()
        for try await (id, image) in group {     // completion order, NOT submission order
            result[id] = image
        }
        return result
    }
}
```

Members to know: `addTask`, `addTaskUnlessCancelled`, `next()`, `waitForAll()`, `cancelAll()`, `isEmpty`, `isCancelled`. To preserve input order, return `(index, value)` and write into a pre-sized array (see `mapConcurrently` in §38).

#### Timeout and First-Result Race

```swift
struct TimeoutError: Error { }

func withTimeout<T: Sendable>(
    _ limit: Duration,
    _ work: @escaping @Sendable () async throws -> T
) async throws -> T {
    try await withThrowingTaskGroup(of: T.self) { group in
        group.addTask { try await work() }
        group.addTask {
            try await Task.sleep(for: limit)
            throw TimeoutError()
        }
        defer { group.cancelAll() }          // cancel the loser
        return try await group.next()!       // first to finish wins (value or error)
    }
}
```

This only returns promptly if `work` cooperates with cancellation; the group still waits for the loser to finish.

#### Choosing

| Situation | Use |
|---|---|
| 2–5 different operations, known at compile time | `async let` |
| N homogeneous operations | task group |
| Long-lived server/event loop spawning handlers | discarding task group |
| Work that must outlive the current function (UI event → request) | stored `Task` |
| Really independent of the caller's priority/actor/locals | `Task.detached` (rare) |

### 78. Cancellation

Cancellation is **cooperative**: `cancel()` sets a flag; nothing stops unless code checks.

- Propagates automatically parent → children in structured concurrency. Does **not** reach unstructured `Task { }`s you created inside; cancel those yourself.
- Check with `Task.isCancelled` (return partial results) or `try Task.checkCancellation()` (throw).
- Standard async APIs already cooperate: `Task.sleep`, `URLSession`, `AsyncSequence` iteration over system streams.
- CPU loops must check themselves, e.g. every N iterations.
- For callback/handle-based work, bridge with `withTaskCancellationHandler` (§38): `onCancel` runs immediately and concurrently with the operation, so it must be thread-safe.
- A cancelled task still runs its `defer`s and cleanup; `[6.4]` `withTaskCancellationShield` protects must-finish async cleanup.
- SwiftUI `.task { }` cancels on disappear; `.task(id:)` cancels and restarts when the id changes.

```swift
func sumPrimes(upTo n: Int) async throws -> Int {
    var total = 0
    for i in 2...n {
        if i.isMultiple(of: 10_000) { try Task.checkCancellation() }
        if isPrime(i) { total += i }
    }
    return total
}
```

Treat `CancellationError` as "stop quietly", not as a failure to show the user.

### 79. Actors in Depth

#### Isolation Rules

```swift
actor Account {
    let id: UUID                       // immutable + Sendable → readable from anywhere, no await
    private(set) var balance = 0       // isolated: outside access needs await, read-only

    init(id: UUID) { self.id = id }

    func deposit(_ amount: Int) { balance += amount }          // isolated, synchronous INSIDE the actor

    nonisolated var debugName: String { "Account \(id)" }      // may only touch nonisolated state

    func transfer(_ amount: Int, to other: Account) async {
        balance -= amount                                      // sync: we're already isolated
        await other.deposit(amount)                            // hop to another actor (suspension point)
    }
}

let account = Account(id: UUID())
await account.deposit(10)
let b = await account.balance
// account.balance = 5         // error: can't mutate from outside
```

- Actors are reference types, implicitly `Sendable`, no inheritance.
- Calls from outside are potential suspension points even when the method is synchronous.
- Each cross-actor call is a hop (enqueue + possible thread switch). Don't hop per element: pass a batch.
- Reentrancy: state may change across any `await` inside the actor (pattern and fix in §38).

#### Global Actors

```swift
@globalActor
actor DatabaseActor {
    static let shared = DatabaseActor()
}

@DatabaseActor final class Store { var rows: [Row] = [] }
@DatabaseActor func migrate() { }

@MainActor func render() { }
await MainActor.run { render() }                  // hop for a synchronous block; prefer annotating the function
```

`@MainActor` on a type isolates all its members and makes the type `Sendable`. Subclasses and protocol conformances inherit it.

#### Runtime Assertions and Escape Hatches

```swift
MainActor.assertIsolated()                 // debug-only check
MainActor.preconditionIsolated()           // always checked
MainActor.assumeIsolated {                 // synchronous: "I know I'm on main" (traps if not)
    updateUI()                             // for callbacks the SDK documents as main-thread but hasn't annotated
}
```

#### Passing Isolation Around

```swift
func audit(_ account: isolated Account) {          // runs ON the given actor: sync access to its state
    print(account.balance)
}
await audit(account)

func log(_ msg: String, isolation: isolated (any Actor)? = #isolation) async { }   // inherit the caller's actor
```

#### Protocol Conformance on Isolated Types

A `@MainActor` type can't directly satisfy a nonisolated protocol requirement. Options, in order of preference:

```swift
// 1. [6.2] Isolated conformance: usable only on the main actor
extension ProfileModel: @MainActor Identifiable { }

// 2. Implement the requirement nonisolated (only if it touches Sendable/immutable state)
extension ProfileModel: CustomStringConvertible {
    nonisolated var description: String { "Profile" }
}

// 3. [6.0] The protocol predates concurrency and is called on main in practice: runtime-checked
extension ProfileModel: @preconcurrency LegacyDelegate { }
```

#### Custom Executors

```swift
actor Database {
    private let queue = DispatchSerialQueue(label: "db")
    nonisolated var unownedExecutor: UnownedSerialExecutor {
        queue.asUnownedSerialExecutor()        // all actor work runs on this queue (e.g. to share it with C code)
    }
}

// [6.0] Prefer a specific executor for nonisolated work in a scope
await withTaskExecutorPreference(ioExecutor) { await blockingFriendlyWork() }
```

Use cases: funnel an actor onto an existing serial queue, keep blocking I/O off the cooperative pool, deterministic tests.

### 80. `Sendable` in Depth

Who is `Sendable`:

| Type | Sendable? |
|---|---|
| Struct/enum whose stored values are all `Sendable` | Yes: inferred if non-public (or `@frozen`); public types must declare it |
| Actor | Always |
| `final class` with only immutable (`let`) `Sendable` stored properties | Yes, when declared |
| Class with mutable state | No, unless isolated to a global actor or `@unchecked Sendable` with your own locking |
| `@MainActor` (global-actor-isolated) class | Yes, implicitly |
| Function/closure | Only when `@Sendable`: captures must be `Sendable`, no captured mutable locals |
| Metatypes, `Never`, tuples of `Sendable` | Yes |

```swift
struct Point: Sendable { var x, y: Double }

final class Config: Sendable {                 // all lets
    let baseURL: URL
    init(baseURL: URL) { self.baseURL = baseURL }
}

final class Counter: @unchecked Sendable {     // promise backed by a lock
    private let lock = NSLock()
    private var value = 0
    func increment() { lock.withLock { value += 1 } }
}                                              // modern alternative: Mutex → plain Sendable (§49)
```

Typical Swift 6 diagnostics and the right fix:

| Diagnostic (paraphrased) | Usual fix |
|---|---|
| Capture of non-Sendable type in a `@Sendable` closure | Make the type a value type / `Sendable`, or keep it inside one actor and pass an ID instead |
| Sending 'x' risks causing data races | Don't touch `x` after handing it off; create it inside the task; or make it `Sendable` |
| Main actor-isolated property referenced from a nonisolated context | `await` it, or mark the caller `@MainActor` |
| Static property is not concurrency-safe (mutable global) | `let` of a `Sendable` type; isolate with `@MainActor`; protect with `Mutex`; last resort `nonisolated(unsafe)` |
| Non-Sendable type returned from / passed to actor-isolated call | Return a `Sendable` snapshot (struct/DTO) instead of the live object |
| Conformance crosses into main actor-isolated code | Isolated conformance or `@preconcurrency` (§79) |
| Type from module M is not Sendable | `@preconcurrency import M` until the library is updated |

Order of preference when fixing: **remove the sharing** (value types, pass copies) → **isolate** (actor / global actor) → **transfer** (`sending`) → **lock** (`Mutex`) → **opt out** (`@unchecked`, `nonisolated(unsafe)`) with a comment explaining the invariant.

### 81. `AsyncSequence` in Depth

```swift
// [6.0] Element and Failure are primary associated types
func numbers() -> some AsyncSequence<Int, Never> { AsyncStream { $0.yield(1); $0.finish() } }
let anyBytes: any AsyncSequence<UInt8, any Error> = url.resourceBytes

for try await line in url.lines { print(line) }                  // built-ins: URL.lines, URLSession.bytes,
for await note in NotificationCenter.default.notifications(named: .didSync) { }   // FileHandle.bytes, Observations…

let firstBig = try await stream.first { $0 > 100 }               // map, filter, compactMap, prefix, dropFirst,
let evens = stream.filter { $0.isMultiple(of: 2) }               // contains, reduce, min/max, allSatisfy
```

#### Custom Sequence

```swift
struct Countdown: AsyncSequence {
    let start: Int
    struct AsyncIterator: AsyncIteratorProtocol {
        var current: Int
        mutating func next() async throws -> Int? {
            guard current > 0 else { return nil }
            try await Task.sleep(for: .seconds(1))     // throws CancellationError → iteration stops when cancelled
            defer { current -= 1 }
            return current
        }
    }
    func makeAsyncIterator() -> AsyncIterator { AsyncIterator(current: start) }
}

for try await n in Countdown(start: 3) { print(n) }    // 3, 2, 1
```

`[6.0]` also lets iterators declare a typed failure via `next(isolation:) async throws(Failure)`; plain `next()` is enough for most code.

#### `AsyncStream`: Bridging Push-Style Sources

```swift
final class LocationFeed: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    let locations: AsyncStream<CLLocation>
    private let continuation: AsyncStream<CLLocation>.Continuation

    override init() {
        (locations, continuation) = AsyncStream.makeStream(
            of: CLLocation.self,
            bufferingPolicy: .bufferingNewest(1))          // keep only the latest fix
        super.init()
        manager.delegate = self
        continuation.onTermination = { [manager] _ in      // consumer stopped or was cancelled
            manager.stopUpdatingLocation()
        }
        manager.startUpdatingLocation()
    }

    func locationManager(_ m: CLLocationManager, didUpdateLocations locs: [CLLocation]) {
        for loc in locs { continuation.yield(loc) }
    }
}
```

| Buffering policy | Behavior when the consumer is slow |
|---|---|
| `.unbounded` (default) | Queue grows without limit |
| `.bufferingNewest(n)` | Keep the latest n, drop older |
| `.bufferingOldest(n)` | Keep the first n, drop newer |

Rules:

- `yield` never suspends: there is no back-pressure. It returns `.enqueued`, `.dropped`, or `.terminated`.
- An `AsyncStream` is **single-consumer**. Two `for await` loops split the elements between them. For fan-out, create one stream per subscriber.
- Always `finish()` (or the consumer waits forever), and clean up in `onTermination`.
- `AsyncThrowingStream` adds `finish(throwing:)`.

#### swift-async-algorithms (know the names)

`debounce`, `throttle`, `merge`, `combineLatest`, `zip`, `chain`, `chunked`, `removeDuplicates`, `AsyncTimerSequence`, and `AsyncChannel` (a stream **with** back-pressure: `send` suspends until consumed).

Combine bridge: `publisher.values` turns any publisher into an `AsyncSequence`.

### 82. Continuations

```swift
// Callback → async
func currentToken() async throws -> String {
    try await withCheckedThrowingContinuation { continuation in
        auth.fetchToken { token, error in
            if let token { continuation.resume(returning: token) }
            else { continuation.resume(throwing: error ?? AuthError.unknown) }
        }
    }
}

// Delegate → async (store the continuation, resume from the delegate method)
@MainActor
final class Picker: NSObject, PickerDelegate {
    private var continuation: CheckedContinuation<URL?, Never>?

    func pick() async -> URL? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            presentPicker()
        }
    }

    func picker(_ p: PickerController, didFinishWith url: URL?) {
        continuation?.resume(returning: url)
        continuation = nil                       // guarantees "exactly once"
    }
}
```

- Resume **exactly once** on every path. Twice = crash; never = the task hangs forever and leaks.
- `Checked` detects both at run time; `Unsafe` is the same without checks.
- Multi-shot callbacks need `AsyncStream`, not a continuation.
- Add `withTaskCancellationHandler` around it when the underlying API can be cancelled.

### 83. Main Actor & UI Patterns

```swift
@MainActor @Observable
final class SearchModel {
    var query = ""
    private(set) var results: [Item] = []
    private(set) var errorMessage: String?
    private let api: SearchAPI

    init(api: SearchAPI) { self.api = api }

    func search() async {                                   // call from .task(id: query)
        do {
            try await Task.sleep(for: .milliseconds(300))   // debounce; cancelled when query changes
            results = try await api.search(query)           // suspends off-main if the API is @concurrent
            errorMessage = nil
        } catch is CancellationError {
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SearchView: View {
    @State private var model = SearchModel(api: .live)

    var body: some View {
        List(model.results) { Text($0.title) }
            .searchable(text: $model.query)
            .task(id: model.query) { await model.search() }    // structured: tied to view lifetime and query
            .refreshable { await model.search() }
    }
}
```

- View `body`, `@Observable` models driving UI, and UIKit are main-actor. Keep them there and push *work* off (`@concurrent` functions, other actors), not *state*.
- Prefer `.task` over `onAppear { Task { } }`: cancellation is automatic.
- UIKit: store the `Task`, cancel in `viewDidDisappear`/`deinit`.
- Don't decode large JSON or resize images on the main actor: move that into a `@concurrent` function and return a `Sendable` result.

### 84. Migrating From GCD, Combine & Callbacks

| Old | New |
|---|---|
| `DispatchQueue.main.async { }` | `@MainActor` function / `await MainActor.run { }` |
| `DispatchQueue.global().async { }` | `@concurrent` async function (or `Task.detached`) |
| Private serial queue guarding state | `actor` |
| Concurrent queue + `.barrier` writes | `actor`, or `Mutex` |
| `DispatchGroup` enter/leave/notify | `async let` / task group |
| `DispatchSemaphore(value: n)` to limit work | Task group that keeps n children in flight (§38) |
| `semaphore.wait()` to make async code sync | Don't. It deadlocks/starves the pool. Make the caller async |
| `asyncAfter(deadline:)` | `try await Task.sleep(for:)` |
| `DispatchWorkItem.cancel()` | `task.cancel()` |
| `DispatchQueue.concurrentPerform` | Task group |
| `DispatchSourceTimer` / `Timer` | Loop with `Task.sleep`, or `AsyncTimerSequence` |
| `OperationQueue.maxConcurrentOperationCount` | Bounded task group |
| `NSLock`, `os_unfair_lock` | `Mutex` |
| Completion handler | `async throws` (+ continuation for legacy APIs) |
| Combine pipeline | `AsyncSequence` (+ async-algorithms); `.values` to bridge |
| `Thread.current`, thread-locals | Task-locals; isolation assertions |

Swift 6 migration order for an existing app:

1. Leaf modules first (models, utilities), UI last.
2. Swift 5 mode + `-strict-concurrency=complete`; fix warnings module by module.
3. Make models value types and `Sendable`; give every piece of mutable state one owner (main actor, an actor, or a `Mutex`).
4. Annotate UI layers `@MainActor`, or turn on default MainActor isolation for app targets `[6.2]`.
5. `@preconcurrency import` for dependencies that aren't ready.
6. Flip `swiftLanguageMode(.v6)` per target; keep a list of every `@unchecked` / `nonisolated(unsafe)` and burn it down.
7. `[6.4]` `@diagnose` can raise or lower concurrency diagnostics per declaration while you migrate.

### 85. Pitfalls, Debugging & Testing

#### Pitfalls

1. **Blocking the pool**: `DispatchSemaphore.wait`, `Thread.sleep`, synchronous file/network I/O, `DispatchGroup.wait` inside async code. Symptom: app hangs with idle CPU.
2. **Actor reentrancy**: assuming state is unchanged after `await`.
3. **Holding a lock across `await`**: undefined behavior with `os_unfair_lock`, deadlock with others.
4. **Unstructured task leaks**: `Task { for await … }` never ends and retains `self`.
5. **Ignoring cancellation**: long loops without checks; applying stale results after a newer request.
6. **`Task.detached` by habit**: loses priority, task-locals, and isolation. Usually `@concurrent` is what you meant.
7. **Assuming order**: `Task { a() }; Task { b() }` have no guaranteed ordering (even on the main actor, don't build logic on it); task-group results arrive in completion order.
8. **`MainActor.run` everywhere**: a sign the function should simply be `@MainActor`.
9. **Too many hops**: `await actor.add(x)` in a loop of 10 000 elements.
10. **Continuation misuse**: double resume, or a path that never resumes.
11. **`async let` you never await**: silently cancelled at scope exit.
12. **Thread explosion fear carried over from GCD**: not possible in the cooperative pool, which is exactly why blocking it is fatal.
13. **Swallowed errors**: `Task { try await … }` without handling (`[6.4]` now warns).
14. **Shared `AsyncStream`** between two consumers.

#### Debugging

- Instruments → **Swift Concurrency** template: task forest, task states (running/suspended/enqueued), actor contention, main-actor hangs.
- Thread Sanitizer (`-sanitize=thread`) for races in unchecked/unsafe code.
- `-enable-actor-data-race-checks` for runtime isolation assertions with pre-concurrency libraries.
- Environment variable `LIBDISPATCH_COOPERATIVE_POOL_STRICT=1`: forces a one-thread pool, which makes blocking calls and missing suspension points show up immediately.
- Name tasks `[6.2]`: `Task(name: "sync")`; names and async backtraces appear in LLDB (`bt`) and Instruments.
- `withUnsafeCurrentTask { print($0?.priority as Any) }`, `Thread.isMainThread` for spot checks.

#### Testing

```swift
@Test func loadsFeed() async throws {
    let model = await FeedModel(api: .stub(items: 3))
    await model.reload()
    #expect(await model.items.count == 3)
}

@Test func emitsTwice() async {
    await confirmation(expectedCount: 2) { fired in
        let model = Ticker(onTick: { fired() })
        await model.runTwice()
    }
}
```

- `await` the real thing; never `sleep` and hope.
- Inject time: take `any Clock<Duration>` as a dependency and pass a test clock so debounce/timeout tests run instantly.
- Make the code under test structured so "finished" has a definite meaning (the function returns when its children are done).
- `@MainActor` on a test or suite when the subject is main-actor-isolated.
- Stress races with a task group hitting the type from many children, under TSan.

### 86. Concurrency Interview Q&A

**Does `await` block the thread?** No. It suspends the task and frees the thread; the continuation is rescheduled later, possibly on another thread.

**What is structured concurrency and why does it matter?** Child tasks are bound to a lexical scope, so lifetime, error propagation, cancellation, and priority all follow the call tree. No orphaned work.

**`Task { }` vs `Task.detached { }`?** `Task` inherits priority, task-locals and actor isolation; detached inherits nothing. Neither is cancelled with the creating scope.

**What happens to un-awaited `async let` children?** They're cancelled and implicitly awaited when the scope exits.

**How does cancellation work?** Cooperatively: a flag propagated down the task tree that code must check; many system APIs throw `CancellationError`.

**What is actor reentrancy?** While an actor method is suspended at `await`, other calls can run on the actor and change state. Design each synchronous stretch to leave invariants intact; re-check after awaits; de-duplicate with stored tasks.

**Why is the cooperative pool limited to core count, and what follows from it?** To avoid thread explosion and context-switch overhead. Consequence: never block a pool thread; use `await` or move blocking work to a dedicated thread/queue.

**Can actors deadlock?** Not in the classic lock sense, because they suspend instead of blocking. You can still hang by awaiting something that never resumes, or deadlock by mixing in semaphores/locks.

**How do you run code on the main thread?** Annotate with `@MainActor`. `MainActor.run` for one-off blocks; `MainActor.assumeIsolated` for synchronous code already known to be on main.

**`@MainActor` class and heavy work?** The method starts on main; anything not explicitly moved off stays there. Put heavy work in a `@concurrent` function or another actor and `await` it.

**`Sendable` closure vs non-Sendable?** `@Sendable` closures may run concurrently, so they can't capture mutable locals or non-Sendable values.

**How would you limit concurrency to N requests?** Task group seeded with N children, adding one each time `next()` returns.

**How do you make a callback API cancellable in async form?** Continuation inside `withTaskCancellationHandler`, cancelling the underlying request in `onCancel`.

**AsyncStream vs AsyncChannel vs Combine subject?** AsyncStream: buffered, no back-pressure, single consumer. AsyncChannel: back-pressure. Subjects: multi-subscriber, operator-rich, not integrated with task cancellation.

**What did Swift 6.2 change about where async functions run?** With `NonisolatedNonsendingByDefault`, a nonisolated async function runs on its caller's actor; `@concurrent` requests the pool explicitly.

#### Concurrency Drills

1. `withTimeout` from memory; then explain why it may not return at the deadline.
2. Image loader actor with in-flight de-duplication and cancellation of the last waiter.
3. Rate limiter actor: at most N calls per second using `ContinuousClock`.
4. Convert a delegate API to `AsyncStream` with `onTermination` cleanup and `.bufferingNewest(1)`.
5. Debounced search model with `.task(id:)`; write the test with an injected clock.
6. Rewrite `DispatchGroup` + serial-queue code as a task group returning ordered results.
7. Take a class with `NSLock` and produce three Swift 6-clean versions: actor, `Mutex`, value type + owner.
8. Write a retry helper with exponential backoff that stops on `CancellationError`.
9. Pipeline: producer `AsyncStream` → transform in a task group with bounded parallelism → ordered consumer.
10. Explain, for five `async` functions with different annotations, exactly which executor each line runs on.

---

## Part VII — iOS Platform Features

System-integration features that senior iOS interviews now expect: App Intents, widgets and controls, Live Activities, notifications, background execution. Tags like `[iOS 17]` give the minimum OS. The iOS 26 and iOS 27 APIs here were checked against Apple's developer documentation and the WWDC26 session code (sessions 223, 240, 345).

### 87. App Intents: Fundamentals `[iOS 16]`

An **App Intent** is one action of your app, described in Swift so the *system* can run it without your UI. One definition surfaces in many places:

| Surface | Since |
|---|---|
| Shortcuts app, Siri, Spotlight | iOS 16 |
| Widget configuration and interactive widget buttons/toggles | iOS 17 |
| Live Activity buttons, Focus filters, Action button | iOS 16–17 |
| Control Center / Lock Screen controls, Apple Intelligence schemas, Spotlight entity indexing | iOS 18 |
| Interactive snippets, visual intelligence, Spotlight actions on Mac | iOS 26 |
| Siri AI: natural-language actions, personal context, onscreen awareness (§102) | iOS 27 |

```swift
import AppIntents

struct StartWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Workout"
    static let description = IntentDescription("Starts a workout session.")

    @Parameter(title: "Workout")
    var workout: WorkoutEntity

    @Parameter(title: "Minutes", default: 30, inclusiveRange: (5, 180))
    var minutes: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Start \(\.$workout) for \(\.$minutes) minutes")
    }

    @Dependency private var store: WorkoutStore            // injected, see below

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<Int> {
        let session = try await store.start(workout.id, minutes: minutes)
        return .result(value: session.targetCalories,
                       dialog: "Started \(workout.name) for \(minutes) minutes.")
    }
}

// Register dependencies as early as possible (App.init), before any intent can run
@main
struct FitApp: App {
    init() {
        let store = WorkoutStore()
        AppDependencyManager.shared.add(dependency: store)
    }
    var body: some Scene { WindowGroup { RootView() } }
}
```

Essentials:

- Metadata (`title`, parameter titles, summaries) is extracted **at build time** by static analysis: use literals and `static let`, not computed strings. (`static let` also keeps Swift 6 mode happy; `static var` is shared mutable state.)
- `perform()` is async and has a time budget (about 30 seconds); it may run with your app launched in the background and no UI.
- Result composition: `IntentResult` plus any of `ReturnsValue<T>`, `ProvidesDialog`, `ShowsSnippetView`, `OpensIntent`.
- Parameter types: primitives, `Date`, `URL`, `IntentFile`, `Measurement`, `AppEnum`, `AppEntity`, arrays and optionals of those. `[iOS 27]` adds `Duration` (shown with a time picker) and `PersonNameComponents`.
- No Info.plist or intent-definition file: the code *is* the definition. That is the main difference from SiriKit's `INIntent`.

#### Talking Back to the User

```swift
func perform() async throws -> some IntentResult & ProvidesDialog {
    guard !workout.isArchived else {
        throw $workout.needsValueError("That workout is archived. Which one instead?")    // re-prompt
    }
    if minutes > 120 {
        try await requestConfirmation(dialog: "That's over two hours. Continue?")         // throws if declined
    }
    let level = try await $intensity.requestValue("How intense?")                          // ask for a missing value
    let pick = try await $workout.requestDisambiguation(among: candidates,
                                                        dialog: "Which one?")
    _ = (level, pick)
    return .result(dialog: "Done.")
}
```

Errors shown to users: conform your error to `CustomLocalizedStringResourceConvertible`.

#### Foreground vs Background

```swift
// Classic: always bring the app forward
struct OpenInboxIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Inbox"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult {
        Navigator.shared.show(.inbox)
        return .result()
    }
}

// Open a specific entity: the system knows this is "open" semantics
struct OpenWorkoutIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Workout"
    @Parameter(title: "Workout") var target: WorkoutEntity
    @MainActor func perform() async throws -> some IntentResult {
        Navigator.shared.show(.workout(target.id))
        return .result()
    }
}
```

`[iOS 26]` replaces the boolean with `supportedModes`, so one intent can start in the background and come forward only when it needs to:

```swift
struct StartNavigationIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Navigation"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    // other foreground options: .immediate (open right away), .deferred (open after perform returns)

    @Parameter(title: "Destination") var destination: PlaceEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        let route = try await Router.shared.route(to: destination.id)      // works without UI
        if systemContext.currentMode.canContinueInForeground {
            try await continueInForeground(alwaysConfirm: false)           // bring the app forward now
            Navigator.shared.show(.route(route))
        }
        return .result()
    }
}
```

Other knobs: `static let isDiscoverable = false` (hide from Shortcuts; common for widget-only intents), `static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication` (device must be unlocked).

### 88. Entities, Queries & Enums

An **`AppEntity`** exposes a piece of your data model to the system; its **query** is how the system finds instances.

```swift
struct WorkoutEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Workout"
    static let defaultQuery = WorkoutQuery()

    let id: UUID                                  // must be stable and persistent

    @Property(title: "Name") var name: String
    @Property(title: "Archived") var isArchived: Bool

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)",
                              subtitle: isArchived ? "Archived" : nil,
                              image: .init(systemName: "figure.run"))
    }

    init(_ model: Workout) {
        id = model.id
        name = model.name
        isArchived = model.isArchived
    }
}

struct WorkoutQuery: EntityQuery {
    @Dependency private var store: WorkoutStore

    func entities(for identifiers: [UUID]) async throws -> [WorkoutEntity] {       // required: resolve saved IDs
        try await store.workouts(ids: identifiers).map(WorkoutEntity.init)
    }

    func suggestedEntities() async throws -> [WorkoutEntity] {                     // picker contents
        try await store.recent(limit: 10).map(WorkoutEntity.init)
    }
}

extension WorkoutQuery: EntityStringQuery {                                        // free-text search / Siri
    func entities(matching string: String) async throws -> [WorkoutEntity] {
        try await store.search(string).map(WorkoutEntity.init)
    }
}

enum Intensity: String, AppEnum {
    case easy, moderate, hard
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Intensity"
    static let caseDisplayRepresentations: [Intensity: DisplayRepresentation] = [
        .easy: "Easy", .moderate: "Moderate", .hard: "Hard",
    ]
}
```

| Query protocol | Use when |
|---|---|
| `EntityQuery` | Always (resolve by ID + suggestions) |
| `EntityStringQuery` | Users/Siri search by text |
| `EnumerableEntityQuery` | The full set is small: `allEntities()`; the system filters for you |
| `EntityPropertyQuery` | "Find workouts where duration > 30" in Shortcuts (comparators + sorting) |
| `UniqueAppEntity` / singleton | Exactly one instance (settings) |

Design rules:

- Entities are lightweight **snapshots** (ID + display fields), not your Core Data/SwiftData objects. Re-fetch by ID inside `perform()`.
- IDs must survive relaunches; the system stores them in shortcuts and widget configurations.
- Options for one parameter only: `@Parameter(optionsProvider:)` with a `DynamicOptionsProvider`.
- `[iOS 18]` `IndexedEntity` + `CSSearchableIndex.default().indexAppEntities(_:)` puts entities into Spotlight; `Transferable` conformance lets them flow into other apps' intents.
- `[iOS 26]` `@ComputedProperty` / `@DeferredProperty` avoid storing or eagerly computing property values.
- `@UnionValue` `[iOS 18]`: an enum whose cases wrap different entity types, used as one parameter that accepts "any of these". `[iOS 27]` adds the `AppUnionValue` protocol behind it.

`[iOS 27]` additions for large and cross-device data:

```swift
// EntityCollection: perform() receives identifiers only; nothing is resolved until you ask
struct TagPhotosIntent: AppIntent {
    static let title: LocalizedStringResource = "Tag Photos"
    @Parameter var photos: EntityCollection<PhotoEntity>          // instead of [PhotoEntity]
    @Parameter var tag: String

    func perform() async throws -> some IntentResult {
        try await library.tag(ids: photos.identifiers, with: tag)
        return .result()
    }
}

// SyncableEntity: the identifier means the same thing on every device (needed for cross-device Siri requests)
struct PhotoEntity: AppEntity, SyncableEntity {
    var id: SyncableEntityIdentifier<String, String>              // or simply a server/CloudKit ID
    init(localID: String, stableID: String) { id = SyncableEntityIdentifier(local: localID, stable: stableID) }
}

// RelevantEntities: tell the system which entities matter in a context, so it can suggest them
let context = AppEntityContext.audio(.workout(activityType: .running))
try await RelevantEntities.shared.updateEntities([dailyRun, runningMix], for: context)
try await RelevantEntities.shared.removeAllEntities(for: context)
```

Also new in iOS 27: `IndexedEntityQuery` (the system reindexes through your query), `OwnershipProvidingEntity` (ask for confirmation before acting on shared content), and `ValueRepresentation` in `Transferable` for exporting structured values such as a `PlaceDescriptor`.

### 89. App Shortcuts, Siri, Spotlight & Apple Intelligence

#### App Shortcuts: zero-setup phrases

```swift
struct FitShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartWorkoutIntent(),
            phrases: [
                "Start a workout in \(.applicationName)",
                "Start \(\.$workout) in \(.applicationName)",
            ],
            shortTitle: "Start Workout",
            systemImageName: "figure.run"
        )
    }
    static let shortcutTileColor: ShortcutTileColor = .orange
}

// When the set of suggested entities changes (new workout created):
FitShortcuts.updateAppShortcutParameters()
```

Rules: at most **10** App Shortcuts per app; every phrase must contain `\(.applicationName)`; at most one parameter per phrase and it must be an `AppEntity`/`AppEnum`; phrases are localized in an `AppShortcuts` string catalog; they work immediately after install, before the app is opened. Promote them in-app with `SiriTipView(intent:)` and `ShortcutsLink()`.

#### Apple Intelligence & the new Siri

- `[iOS 18]` **Assistant schemas**: annotate an intent/entity as matching a system-defined shape (`.photos.openAsset`, `.mail.createDraft`, …) so the model knows how to use it. `[iOS 26]` spelling: `@AppIntent(schema:)`, `@AppEntity(schema:)`, `@AppEnum(schema:)` (earlier: `@AssistantIntent`, `@AssistantEntity`).
- `[iOS 27]` **App Schemas and Siri AI**: intents that adopt a schema (for example `sendMessage` in the messages domain) can be invoked in natural language with no predefined phrases; entities declared with `@AppEntity(schema: .messages.message)` and indexed through `IndexedEntity` enter Spotlight's semantic index so Siri can find them; the view modifier `.appEntityIdentifier(EntityIdentifier(for:identifier:))` tells Siri which entities are on screen; the **AppIntentsTesting** framework tests intents without going through Siri. Code for all four: §102.
- `[iOS 27]` **Long-running work**: `LongRunningIntent` runs past the 30-second budget. The system shows progress as a Live Activity with a stop button, and `CancellableIntent` lets you clean up.

```swift
struct UploadPhotoIntent: LongRunningIntent, CancellableIntent {
    static let title: LocalizedStringResource = "Upload Photo"
    @Parameter var photo: IntentFile

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = try await performBackgroundTask {
            let chunks = chunkCount(for: photo)
            progress.totalUnitCount = Int64(chunks)            // LongRunningIntent refines ProgressReportingIntent
            for chunk in 1...chunks {
                try Task.checkCancellation()
                try await upload(chunk)
                progress.completedUnitCount = Int64(chunk)
            }
            return "Upload complete"
        } onCancel: { reason in
            cleanUp(for: reason)                               // user stopped it, system reclaimed resources, …
        }
        return .result(dialog: "\(message)")
    }
}
```

- `[iOS 27]` **Execution targets**: declare which process may run an intent with `static var allowedExecutionTargets: IntentExecutionTargets { .main }`. Options: `.main` (the app), `.appIntentsExtension`, `.widgetKitExtension`, or a set of them to let the system choose. (The WWDC26 sample code spells the type `ExecutionTargets`; the published documentation uses `IntentExecutionTargets`.)

Interview framing: "Model the app's *nouns* as entities and *verbs* as intents once; every system surface, including the assistant, is then a consumer of that one model."

#### Snippets

```swift
func perform() async throws -> some IntentResult & ShowsSnippetView & ProvidesDialog {
    let summary = try await store.todaySummary()
    return .result(dialog: "Here's today.") { SummaryCard(summary: summary) }     // SwiftUI view rendered by the system
}
```

`[iOS 26]` interactive snippets: a `SnippetIntent` whose view contains `Button(intent:)`s and is re-rendered after each action.

#### Where Intent Code Runs

| Trigger | Process |
|---|---|
| Shortcuts/Siri/Spotlight, intent defined in the app | App, launched in the background (no scenes) |
| Intent in an App Intents extension | The extension (fast launch, no app start) |
| Widget/control `Button(intent:)`, intent only in the extension | Widget extension |
| `LiveActivityIntent`, `AudioPlaybackIntent`, or intent compiled into both targets | App process |

Shared state between processes goes through an App Group (container, `UserDefaults(suiteName:)`, shared SwiftData/Core Data store).

### 90. WidgetKit & Controls

A widget is **not a mini app**: the extension produces a *timeline of archived SwiftUI views*; the system displays them later without your code running.

```swift
import WidgetKit
import SwiftUI
import AppIntents

struct StepsEntry: TimelineEntry {
    let date: Date
    let steps: Int
    let goal: Int
}

struct SelectGoalIntent: WidgetConfigurationIntent {                 // user-editable widget settings
    static let title: LocalizedStringResource = "Goal"
    @Parameter(title: "Daily goal", default: 8000) var goal: Int
}

struct StepsProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> StepsEntry {            // redacted skeleton, must be instant
        StepsEntry(date: .now, steps: 0, goal: 8000)
    }
    func snapshot(for configuration: SelectGoalIntent, in context: Context) async -> StepsEntry {
        StepsEntry(date: .now, steps: 4200, goal: configuration.goal)        // gallery preview
    }
    func timeline(for configuration: SelectGoalIntent, in context: Context) async -> Timeline<StepsEntry> {
        let steps = await SharedStore.shared.stepsToday()
        let entry = StepsEntry(date: .now, steps: steps, goal: configuration.goal)
        return Timeline(entries: [entry], policy: .after(.now + 15 * 60))    // .atEnd, .never
    }
}

struct StepsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "StepsWidget", intent: SelectGoalIntent.self, provider: StepsProvider()) { entry in
            StepsView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)           // required since iOS 17
        }
        .configurationDisplayName("Steps")
        .description("Today's steps against your goal.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

@main
struct FitWidgets: WidgetBundle {
    var body: some Widget {
        StepsWidget()
        WorkoutLiveActivity()      // §91
        WorkoutControl()           // below
    }
}
```

Interactivity `[iOS 17]`: only `Button(intent:)` and `Toggle(isOn:intent:)` work. After `perform()` returns, the system reloads that widget's timeline.

```swift
struct LogWaterIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Water"
    static let isDiscoverable = false
    func perform() async throws -> some IntentResult {
        await SharedStore.shared.addGlass()
        return .result()
    }
}
// in the widget view:
Button(intent: LogWaterIntent()) { Label("Add", systemImage: "drop.fill") }
```

Facts to remember:

- Refresh is **budgeted** (roughly 40–70 reloads per day for a widget people look at often). Provide several future entries instead of reloading often; use `Text(date, style: .timer)` / `.relative` for self-updating text.
- Trigger a reload from the app: `WidgetCenter.shared.reloadTimelines(ofKind: "StepsWidget")`; also from a background push or background task.
- No scrolling, no `@State`-driven logic, no arbitrary gestures, no video; deep link with `.widgetURL(_:)` (whole widget) or `Link` (medium/large).
- Share data with the app through an App Group; keep memory small (about 30 MB limit).
- Rendering modes: `@Environment(\.widgetRenderingMode)` (`.fullColor`, `.accented`, `.vibrant`), `.widgetAccentable()`; families via `@Environment(\.widgetFamily)`.
- Smart Stack ranking: `TimelineEntryRelevance`, relevant intents/donations.
- `[iOS 26]` widgets can be reloaded by push: implement `WidgetPushHandler`, send its token to your server, and push with `apns-push-type: widgets`. `[iOS 27]` interactive widgets and controls can run an existing shortcut with `RunSystemShortcutIntent`.

#### Controls `[iOS 18]`

Buttons and toggles in Control Center, the Lock Screen, and the Action button.

```swift
struct WorkoutControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.example.fit.workout-control") {
            ControlWidgetToggle("Workout",
                                isOn: SharedStore.shared.isWorkoutRunning,
                                action: ToggleWorkoutIntent()) { isOn in
                Label(isOn ? "Running" : "Stopped", systemImage: "figure.run")
            }
        }
        .displayName("Workout")
    }
}

struct ToggleWorkoutIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Toggle Workout"
    @Parameter(title: "Running") var value: Bool            // set by the system to the new state
    func perform() async throws -> some IntentResult {
        await SharedStore.shared.setWorkoutRunning(value)
        return .result()
    }
}
```

`ControlWidgetButton(action:)` for one-shot actions; `AppIntentControlConfiguration` for user-configurable controls; `ControlValueProvider` for async state; refresh with `ControlCenter.shared.reloadControls(ofKind:)`.

### 91. Live Activities (ActivityKit) `[iOS 16.1]`

Glanceable, real-time status for a task with a clear start and end (delivery, ride, workout, match score, timer). Shown on the Lock Screen, in the Dynamic Island, in StandBy, on Apple Watch's Smart Stack, and (iOS/macOS 26) on CarPlay and the Mac menu bar.

Setup: `NSSupportsLiveActivities = YES` in the app's Info.plist; the UI lives in the **widget extension**; the attributes type must be compiled into both app and extension.

#### 1. Data Model

```swift
import ActivityKit

struct DeliveryAttributes: ActivityAttributes {
    // Static: fixed for the activity's whole life
    let orderID: String
    let restaurant: String

    // Dynamic: replaced on every update
    struct ContentState: Codable, Hashable {
        var phase: Phase
        var eta: Date
        var courierName: String?
    }

    enum Phase: String, Codable { case preparing, onTheWay, arriving, delivered }
}
```

#### 2. Start, Update, End (from the app)

```swift
@MainActor
final class DeliveryActivityController {
    private var activity: Activity<DeliveryAttributes>?

    func start(order: Order) throws {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }       // user can disable per app

        let attributes = DeliveryAttributes(orderID: order.id, restaurant: order.restaurant)
        let state = DeliveryAttributes.ContentState(phase: .preparing, eta: order.eta)
        let content = ActivityContent(state: state,
                                      staleDate: order.eta.addingTimeInterval(10 * 60),
                                      relevanceScore: 50)

        activity = try Activity.request(attributes: attributes,
                                        content: content,
                                        pushType: .token)              // nil = local updates only
        observePushToken()
    }

    func update(_ state: DeliveryAttributes.ContentState, alert: Bool = false) async {
        let content = ActivityContent(state: state, staleDate: nil)
        await activity?.update(content, alertConfiguration: alert
            ? AlertConfiguration(title: "Courier nearby", body: "Arriving in 2 minutes", sound: .default)
            : nil)                                                      // alert expands the island / lights the screen
    }

    func end(final state: DeliveryAttributes.ContentState) async {
        await activity?.end(ActivityContent(state: state, staleDate: nil),
                            dismissalPolicy: .after(.now + 30 * 60))    // .default (≤ 4 h), .immediate
        activity = nil
    }

    private func observePushToken() {
        guard let activity else { return }
        Task {
            for await tokenData in activity.pushTokenUpdates {          // can change during the activity's life
                let token = tokenData.map { String(format: "%02x", $0) }.joined()
                await API.registerLiveActivityToken(token, orderID: activity.attributes.orderID)
            }
        }
    }
}
```

On launch, reconcile with what the system still shows: `Activity<DeliveryAttributes>.activities`. Observe `activity.activityStateUpdates` (`.active`, `.stale`, `.ended`, `.dismissed`) and `activity.contentUpdates`.

#### 3. UI (widget extension)

```swift
import WidgetKit
import SwiftUI

struct DeliveryLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DeliveryAttributes.self) { context in
            // Lock Screen / banner / StandBy
            DeliveryLockScreenView(context: context)
                .activityBackgroundTint(.black.opacity(0.6))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "bag.fill") }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: Date.now...context.state.eta, countsDown: true)
                        .monospacedDigit()
                        .frame(width: 56)
                }
                DynamicIslandExpandedRegion(.center) { Text(context.attributes.restaurant) }
                DynamicIslandExpandedRegion(.bottom) {
                    if context.state.phase != .delivered {
                        Button(intent: ContactCourierIntent(orderID: context.attributes.orderID)) {
                            Label("Message courier", systemImage: "message.fill")
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "bag.fill")
            } compactTrailing: {
                Text(context.state.eta, style: .timer).monospacedDigit().frame(width: 44)
            } minimal: {
                Image(systemName: "bag.fill")                // shown when several activities compete
            }
            .widgetURL(URL(string: "fit://order/\(context.attributes.orderID)"))
            .keylineTint(.orange)
        }
        .supplementalActivityFamilies([.small])              // [iOS 18] Apple Watch Smart Stack / CarPlay size
    }
}
```

Presentations you must design: **Lock Screen**, Dynamic Island **compact** (leading + trailing), **minimal**, **expanded** (leading / trailing / center / bottom), plus `.small` family. Environment values: `\.activityFamily`, `\.isActivityFullscreen` and `\.showsWidgetContainerBackground` (StandBy), `\.isLuminanceReduced` (Always-On).

`[iOS 27]` Compact and minimal views can be rendered with **reduced width**: in landscape, and when two Live Activities share the Dynamic Island (iPhone 18 Pro). Read `@Environment(\.isDynamicIslandLimitedInWidth)` and switch to a layout that fits a 28-point circle; return an empty trailing view if nothing fits and the system hides it.

`[iOS 26]` A **transient** Live Activity (`Activity.request(attributes:content:pushType:style:)` with `style: .transient`) appears only in the expanded Dynamic Island while the person is actively doing something and ends when they lock the device or dismiss it.

Buttons use `LiveActivityIntent` so `perform()` runs in the app process, where the `Activity` handle lives:

```swift
struct ContactCourierIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Message Courier"
    @Parameter(title: "Order ID") var orderID: String
    init() { }
    init(orderID: String) { self.orderID = orderID }
    func perform() async throws -> some IntentResult {
        await CourierChat.shared.sendQuickMessage(orderID: orderID)
        return .result()
    }
}
```

#### Constraints (frequent interview questions)

| Limit | Value |
|---|---|
| Active duration | Up to 8 hours, then the system ends it; it may remain on the Lock Screen up to 4 more hours |
| Payload | Static attributes + content state ≤ 4 KB |
| Starting | App in the foreground; or push-to-start; or a `LiveActivityIntent` (works in the background, e.g. from a control or Siri); or `[iOS 26]` schedule it with `Activity.request(attributes:content:pushType:style:alertConfiguration:startDate:)` |
| Extension abilities | No network, no location, no timers: it only renders the state it is given |
| Self-updating UI | `Text(timerInterval:)`, `Text(_:style: .timer/.relative)`, `ProgressView(timerInterval:)` |
| Images | Bundled or in the shared container; small. No `AsyncImage` |
| Lock Screen height | About 160 pt max; anything taller is clipped |
| Animation | System-driven content transitions only (`.contentTransition(.numericText())`), max about 2 s |
| User control | Can be disabled per app in Settings; check `areActivitiesEnabled` and `activityEnablementUpdates` |

### 92. Live Activity Push Updates (APNs)

Three push flows:

| Flow | Token source | Since |
|---|---|---|
| Update / end one activity | `activity.pushTokenUpdates` (per activity) | iOS 16.1 |
| **Start** an activity remotely | `Activity<T>.pushToStartTokenUpdates` (per attributes type) | iOS 17.2 |
| **Broadcast** to everyone following an event | Channel: `pushType: .channel(channelID)` | iOS 18 |

```swift
// Push-to-start token: observe for the app's lifetime and send to your server
Task {
    for await data in Activity<DeliveryAttributes>.pushToStartTokenUpdates {
        await API.registerPushToStartToken(data.map { String(format: "%02x", $0) }.joined())
    }
}
// Activities started by push appear here; grab their update tokens
Task {
    for await activity in Activity<DeliveryAttributes>.activityUpdates {
        observePushToken(of: activity)
    }
}
```

Request headers:

```
apns-push-type: liveactivity
apns-topic: <bundle-id>.push-type.liveactivity
apns-priority: 5            (10 = immediate, counted against a budget)
authorization: bearer <JWT>          (token-based APNs connection)
apns-channel-id: <base64 id>         (broadcast only, instead of a device token)
```

Payloads:

```json
{
  "aps": {
    "timestamp": 1794850000,
    "event": "update",
    "content-state": { "phase": "onTheWay", "eta": 816540000, "courierName": "Deniz" },
    "stale-date": 1794853600,
    "relevance-score": 75,
    "alert": { "title": "On the way", "body": "Deniz picked up your order", "sound": "default" }
  }
}
```

```json
{
  "aps": {
    "timestamp": 1794850000,
    "event": "start",
    "attributes-type": "DeliveryAttributes",
    "attributes": { "orderID": "A-1042", "restaurant": "Lokanta" },
    "content-state": { "phase": "preparing", "eta": 816541800 },
    "alert": { "title": "Order confirmed", "body": "Lokanta is preparing your order" }
  }
}
```

End: `"event": "end"`, final `content-state`, optional `"dismissal-date"`.

Gotchas:

- `content-state` is decoded with a **default `JSONDecoder`**: keys must match property names exactly (no snake_case conversion) and `Date` is seconds since the 2001 reference date, not Unix time. Many teams store dates as `Double`/`Int` to avoid the trap.
- `timestamp` must increase; older updates are discarded.
- Priority 10 updates are budgeted. For frequent updates add `NSSupportsLiveActivitiesFrequentUpdates` and still send most at priority 5.
- A `start` push must include an `alert`.
- Tokens are per activity and can rotate: always re-upload from `pushTokenUpdates`, and invalidate server-side when the activity ends.
- Server keeps the source of truth; the app reconciles on foreground in case pushes were dropped.

### 93. Notifications

```swift
import UserNotifications

// 1. Permission (ask in context, after explaining value)
let center = UNUserNotificationCenter.current()
let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])   // + .provisional for quiet trial
await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }

// 2. Device token (AppDelegate)
func application(_ app: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
    let hex = token.map { String(format: "%02x", $0) }.joined()        // send to server; can change, so re-send each launch
}

// 3. Delegate
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ c: UNUserNotificationCenter,
                                willPresent n: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]                                       // show while app is in the foreground
    }
    func userNotificationCenter(_ c: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        switch response.actionIdentifier {
        case "REPLY": await handleReply((response as? UNTextInputNotificationResponse)?.userText)
        default: await route(info)                                     // tapped: deep link
        }
    }
}

// 4. Local notification
let content = UNMutableNotificationContent()
content.title = "Workout"
content.body = "Time to move"
content.interruptionLevel = .timeSensitive
let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)   // or UNCalendar…/UNLocation…
try await center.add(UNNotificationRequest(identifier: "move", content: content, trigger: trigger))
```

Remote payload keys worth knowing: `alert` (`title`, `subtitle`, `body`), `badge`, `sound`, `thread-id` (grouping), `category` (actions), `interruption-level` (`passive`, `active`, `time-sensitive`, `critical`), `relevance-score`, `content-available: 1` (silent/background push), `mutable-content: 1` (run the service extension), `target-content-id`.

| Push kind | `apns-push-type` | Notes |
|---|---|---|
| Visible alert | `alert` | Priority 10 |
| Silent/background | `background` | Priority 5, `content-available: 1`, no alert; throttled, never guaranteed; about 30 s to work |
| Live Activity | `liveactivity` | §92 |
| VoIP (CallKit) | `voip` | Must report a call immediately |
| Widget/controls/complication | `widgets`, `controls`, `complication` | Reload timelines |

Extensions: **Notification Service Extension** (modify or decrypt content, download an attachment; about 30 s, then `serviceExtensionTimeWillExpire`), **Notification Content Extension** (custom UI). Payload limit 4 KB (5 KB for VoIP).

### 94. Background Execution

iOS suspends apps shortly after they leave the foreground. Everything in the background is a *request* the system grants when it sees fit.

| Mechanism | Time | Use |
|---|---|---|
| `UIApplication.beginBackgroundTask` | About 30 s after backgrounding | Finish a save/upload in flight |
| `BGAppRefreshTask` | About 30 s, opportunistic | Keep content fresh (learned from usage patterns) |
| `BGProcessingTask` | Minutes; usually while charging/idle | Maintenance, ML, DB cleanup (`requiresExternalPower`, `requiresNetworkConnectivity`) |
| `BGContinuedProcessingTask` `[iOS 26]` | User-initiated, with system progress UI | Exports/uploads the user started and expects to finish |
| Background `URLSession` | System-managed, survives app termination | Large downloads/uploads |
| Silent push | About 30 s, throttled | Server-triggered refresh |
| Background modes | Continuous while active | Audio, location, VoIP, Bluetooth, navigation |
| Live Activity / widget push | No app runtime needed | Status UI without waking the app |
| `LongRunningIntent` `[iOS 27]` | Beyond 30 s, with a system progress Live Activity | Long actions started from Siri/Shortcuts (`performBackgroundTask`) |

```swift
import BackgroundTasks

// Info.plist: BGTaskSchedulerPermittedIdentifiers = ["com.example.fit.refresh"], UIBackgroundModes = fetch, processing

// Register before the app finishes launching
BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.example.fit.refresh", using: nil) { task in
    handleRefresh(task as! BGAppRefreshTask)
}

func scheduleRefresh() {
    let request = BGAppRefreshTaskRequest(identifier: "com.example.fit.refresh")
    request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)          // "not before", never "at"
    try? BGTaskScheduler.shared.submit(request)
}

func handleRefresh(_ task: BGAppRefreshTask) {
    scheduleRefresh()                                    // chain the next one
    let work = Task {
        do {
            try await SyncEngine.shared.sync()
            WidgetCenter.shared.reloadAllTimelines()
            task.setTaskCompleted(success: true)
        } catch {
            task.setTaskCompleted(success: false)
        }
    }
    task.expirationHandler = { work.cancel() }           // must stop promptly or the app is killed
}
```

SwiftUI: `.backgroundTask(.appRefresh("com.example.fit.refresh")) { await sync() }` on the `Scene`.

Debug from LLDB (device, app paused):

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.example.fit.refresh"]
```

Design answers interviewers want: never rely on background timing; make sync idempotent and resumable; do the critical part first; handle expiration; prefer server pushes plus background `URLSession` for anything that must arrive.

#### Lifecycle & Deep Links (quick reference)

```swift
@Environment(\.scenePhase) private var scenePhase          // .active, .inactive, .background
.onChange(of: scenePhase) { _, phase in if phase == .background { save() } }

.onOpenURL { url in router.handle(url) }                   // custom scheme, universal link, widgetURL
.onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in router.handle(activity.webpageURL) }
```

Universal links need the Associated Domains entitlement (`applinks:example.com`) and an `apple-app-site-association` file served over HTTPS at `/.well-known/`. All entry points (notification tap, widget URL, Live Activity tap, intent, Spotlight) should funnel into **one router**.

### 95. iOS Features Interview Q&A & Drills

**App Intents vs SiriKit intents?** SiriKit: fixed system domains, intent definition files, extension handlers. App Intents: any action, defined purely in Swift, one definition reused by Siri, Shortcuts, Spotlight, widgets, controls, Live Activities, and the assistant. Siri AI in iOS 27 integrates only through App Intents, and several SiriKit intents are now deprecated.

**What is an `AppEntity` and why not expose model objects?** A stable-ID snapshot with display info that the system can store, show in pickers, and pass back later. Model objects aren't `Sendable`, may not exist when the intent runs, and leak persistence details.

**Where does `perform()` run and what are its limits?** In the app (background launch) or an extension, with a short time budget and no guaranteed UI; do the work through shared services reachable from both processes.

**How do interactive widgets work?** Views are archived, so closures can't run. `Button(intent:)` names an intent; the system executes it in the extension/app process and then reloads the timeline.

**Why can't a widget update every second?** Timelines are pre-rendered and reloads are budgeted for battery. Use date-relative `Text` styles, multiple entries, or a Live Activity.

**Widget vs Live Activity vs notification?** Widget: persistent, periodically refreshed glance. Live Activity: time-boxed event with real-time updates and a clear end. Notification: a moment that needs attention.

**How do you update a Live Activity when the app isn't running?** ActivityKit push: per-activity token, `liveactivity` push type, `content-state` JSON. Push-to-start to begin remotely; channels to broadcast.

**Static vs dynamic Live Activity data?** `ActivityAttributes` properties are fixed at start; `ContentState` is replaced on each update. Keep both tiny (4 KB total).

**What are the Dynamic Island presentations?** Compact (leading/trailing), minimal, expanded (four regions); plus Lock Screen, StandBy, and the small family for Watch/CarPlay. iOS 27 adds landscape with width-limited compact views.

**What happens when the user force-quits the app?** Background tasks and silent pushes stop being delivered until the next manual launch; visible notifications and Live Activity pushes still render because they don't need app runtime.

**How do you share data between app, widget, and intents?** App Group container: shared database or files, `UserDefaults(suiteName:)`, shared Keychain access group. Notify with `WidgetCenter` reloads.

**How would you design "order tracking" end to end?** Server is the source of truth → push-to-start or foreground `Activity.request` → APNs updates at priority 5 with occasional alerting priority-10 updates → `end` with dismissal date → app reconciles `Activity.activities` on launch → widget shows last order → App Intent "Track my order" returns a snippet → one deep-link router.

#### Drills

1. Write an `AppIntent` with one entity parameter, a parameter summary, and a dialog result; add an `AppShortcut` phrase for it.
2. Implement `EntityQuery` + `EntityStringQuery` backed by an in-memory store injected with `@Dependency`.
3. Build a small widget with `AppIntentConfiguration` and a `Button(intent:)` that increments a counter in an App Group.
4. Define `ActivityAttributes` + `ContentState` for a ride; write `start`, `update`, `end`, and the token-observation task from memory.
5. Lay out all Dynamic Island presentations for it; add the iOS 27 width-limited branch.
6. Hand-write the APNs headers and JSON for `update`, `start`, and `end`; state the `Date` decoding gotcha.
7. Add a `ControlWidgetToggle` backed by a `SetValueIntent`.
8. Register and schedule a `BGAppRefreshTask` with a proper expiration handler, and trigger it from LLDB.
9. Write the notification delegate that routes a tap into the same router used by `onOpenURL`.
10. Whiteboard: which process runs each of your intents, and how state reaches it.

---

---

## Part VIII — Apple Intelligence, Foundation Models & On-Device AI

What a senior iOS engineer is expected to know in late 2026: how to call Apple's language models from Swift, how to make an app usable by Siri, which system intelligence features come almost for free, and when to ship your own model. Facts in this part were checked against Apple's developer documentation and the WWDC26 sessions (241, 240, 345); `[iOS 26]` and `[iOS 27]` give the minimum OS.

### 96. The Landscape

"Apple Intelligence" is the user-facing brand. For developers it breaks down into four layers:

| Layer | What it is | Your API |
|---|---|---|
| **Language models** | Apple Foundation Models (AFM): on-device and server (Private Cloud Compute), plus any third-party model behind the same interface | `FoundationModels` |
| **Siri and system integration** | Siri AI, Spotlight, Shortcuts, visual intelligence acting on your app's content and actions | `AppIntents`, `CoreSpotlight`, `AppIntentsTesting` |
| **Ready-made features** | Writing Tools, Image Playground, Genmoji, translation, speech-to-text, text recognition | `UIKit`/`SwiftUI` modifiers, `ImagePlayground`, `Translation`, `Speech`, `Vision` |
| **Your own models** | Models you train or convert and run locally | `CoreAI` `[iOS 27]`, `CoreML`, MLX, Create ML |

Choosing quickly:

| You want to… | Use |
|---|---|
| Summarize, extract, classify, rewrite, or generate short text | Foundation Models, on-device `SystemLanguageModel` |
| Get typed Swift values out of a model | Guided generation (`@Generable`) |
| Let the model call your code or fetch fresh data | Tool calling (`Tool`) |
| More reasoning or a longer context than the device model offers | `PrivateCloudComputeLanguageModel` `[iOS 27]` |
| A specific frontier model (Claude, Gemini, …) with the same code | A package that conforms to `LanguageModel` `[iOS 27]` |
| "Hey Siri, do X in my app" | App Intents + App Schemas (§102) |
| Proofread/rewrite in text fields | Writing Tools: automatic in standard text views |
| Generate images | Image Playground |
| Translate text | Translation framework |
| Transcribe audio | `SpeechAnalyzer` |
| Read text, barcodes, or objects in images | Vision |
| Run a custom or open-source model | Core AI or MLX; Core ML for classic ML models |

**Interview:** "I start from the highest-level API that solves the problem: a system feature, then Foundation Models, then my own model. Lower layers cost more to build, test, and ship."

---

### 97. Foundation Models: Models and Availability

#### The Models

| Model | Size and context (Apple's figures) | Runs | Swift type |
|---|---|---|---|
| AFM Core | 3 billion parameters, 4–8K tokens of context | On device | `SystemLanguageModel` |
| AFM Core Advanced `[iOS 27]` | 20 billion parameters, 8K tokens | On device, newest hardware | `SystemLanguageModel` |
| AFM Cloud `[iOS 27]` | 32K tokens | Private Cloud Compute | `PrivateCloudComputeLanguageModel` |

Each device has exactly **one** on-device model; your app cannot choose. The system downloads the best one the hardware supports.

| OS | On-device model |
|---|---|
| iOS / iPadOS / macOS / visionOS 26.0 | AFM 2 Core |
| 26.4 | AFM 2.1 Core (better instruction following and tool calling) |
| 27.0 | AFM 3 Core, or AFM 3 Core Advanced on supported devices |

Device support in short: AFM Core needs iPhone 15 Pro or later, iPad with M1 or A17 Pro, Mac with M1, or Vision Pro. Core Advanced needs roughly iPhone 17 Pro / iPhone Air or later, iPad with M4, Mac with M3. AFM Cloud works on every Apple Intelligence device and on recent Apple Watch models paired with one. Language, region, and free storage also matter; Apple's support page has the current list.

Because the model changes with OS updates, a prompt that worked on 26.0 can behave differently on 27.0. Test prompts per model version.

#### Checking Availability

Always check before showing an intelligence feature, and design the "not available" path first.

```swift
import FoundationModels

let model = SystemLanguageModel.default

if model.isAvailable { /* quick check */ }

switch model.availability {
case .available:
    showAssistant()
case .unavailable(.deviceNotEligible):
    hideAssistant()                              // hardware cannot run it: do not nag
case .unavailable(.appleIntelligenceNotEnabled):
    showEnableInSettingsHint()                   // iOS 26 only: in iOS 27 Apple Intelligence is always on
case .unavailable(.modelNotReady):
    showTryAgainLater()                          // model assets are downloading or being prepared
case .unavailable:
    hideAssistant()                              // a reason added in a later OS
}
```

`availability` is observable, so a SwiftUI view that switches on it updates when the model becomes ready.

```swift
// [iOS 27] Which on-device variant is this?
if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
    switch SystemLanguageModel.default.variant {
    case .core3: useShortPrompts()
    case .coreAdvanced3: useRicherPrompts()
    default: break
    }
}

// [iOS 26.4] Budget the context window
let limit = model.contextSize                                  // tokens, e.g. 4096 or 8192
let used = try await model.tokenCount(for: "What are the Japanese characters for origami?")
```

Specialized on-device use case: `SystemLanguageModel(useCase: .contentTagging)` is tuned for producing tags and topics. Check `.default` first; other use cases are only available when the general model is.

---

### 98. Sessions, Prompts, and Streaming

A `LanguageModelSession` is one conversation. It keeps the transcript, so follow-up prompts have context.

```swift
import FoundationModels

let session = LanguageModelSession(instructions: """
    You are a concise travel assistant.
    Answer in at most three sentences.
    If you do not know something, say so.
    """)

let response = try await session.respond(to: "Suggest a weekend trip from Istanbul in November.")
print(response.content)                                        // String

let followUp = try await session.respond(to: "Make it cheaper.")   // same session: remembers the first answer
```

**Instructions vs prompt.** Instructions are your app's fixed rules (role, tone, format). The model is trained to prioritize them over prompts. Prompts carry the request, often with user input. Never put untrusted user text into instructions: that is how prompt injection happens.

#### Streaming

Generation takes seconds. Stream so the user sees progress.

```swift
@MainActor @Observable
final class AssistantModel {
    private(set) var answer = ""
    private(set) var isResponding = false
    private let session = LanguageModelSession(instructions: "You are a concise travel assistant.")

    func ask(_ question: String) async {
        isResponding = true
        defer { isResponding = false }
        do {
            for try await snapshot in session.streamResponse(to: question) {
                answer = snapshot.content           // each element is the full text SO FAR, not a delta
            }
        } catch {
            answer = "Sorry, something went wrong."
        }
    }
}
```

Stream elements are **snapshots** of the response so far. That design matters for structured output (§99), where a half-finished JSON delta would be useless.

#### Options and Session Hygiene

```swift
let options = GenerationOptions(
    sampling: .greedy,                 // deterministic: always the most likely token (good for tests, extraction)
    temperature: 0.2,                  // lower = more focused; higher = more varied
    maximumResponseTokens: 300         // hard cap; the answer may be cut off mid-sentence
)
let summary = try await session.respond(to: "Summarize: \(article)", options: options)

session.prewarm()                      // load the model before the user taps: lower first-token latency
session.isResponding                   // a session handles ONE request at a time; disable the send button while true
session.transcript                     // everything so far: instructions, prompts, tool calls, responses
```

Rules of thumb: one session per conversation or task; a fresh session for unrelated work; long-lived sessions eventually exceed the context window (§101).

In Xcode, the `#Playground` macro runs a snippet in the canvas and shows the response with input and output token counts. It is the fastest way to iterate on a prompt.

---

### 99. Guided Generation

Asking a model for JSON and parsing it is fragile. With guided generation you describe a Swift type and the framework **constrains decoding** so that the output is always a valid instance.

```swift
@Generable
struct TripPlan {
    @Guide(description: "A short, catchy title")
    var title: String

    @Guide(description: "Estimated cost per person in euros", .range(50...2000))
    var budget: Int

    @Guide(description: "One entry per day", .count(2...4))
    var days: [Day]

    var difficulty: Difficulty                     // nested @Generable types and enums are supported

    @Generable
    struct Day {
        var summary: String
        @Guide(.count(1...3)) var activities: [String]
    }

    @Generable
    enum Difficulty { case easy, moderate, demanding }
}

let plan = try await session.respond(
    to: "Plan a hiking weekend near Bolu for two people.",
    generating: TripPlan.self
).content

print(plan.title, plan.budget, plan.days.count)    // real Swift values, no parsing
```

How to think about it:

- `@Generable` produces a schema at compile time; properties are generated **in declaration order**, so put fields the later ones depend on first (a `reasoning` or `summary` field before a `verdict`).
- `@Guide` adds a natural-language description and hard constraints (`.range`, `.count`, `.anyOf`, regex patterns for strings).
- Keep types small. Every property costs tokens and latency.

#### Streaming Structured Output

Each `@Generable` type gets a `PartiallyGenerated` companion whose properties are all optional. Streaming yields these, filling in as the model writes.

```swift
struct TripPlanView: View {
    @State private var partial: TripPlan.PartiallyGenerated?
    let session: LanguageModelSession

    var body: some View {
        VStack(alignment: .leading) {
            if let title = partial?.title { Text(title).font(.headline) }
            ForEach(partial?.days ?? [], id: \.id) { day in
                Text(day.summary ?? "…")
            }
        }
        .task {
            do {
                for try await snapshot in session.streamResponse(to: "Plan a weekend in İzmir", generating: TripPlan.self) {
                    partial = snapshot.content
                }
            } catch { }
        }
    }
}
```

When the schema is only known at run time (user-defined forms), build it with `DynamicGenerationSchema` and read the result as `GeneratedContent`.

**Interview:** "Guided generation is constrained decoding against a schema derived from my Swift type. The model cannot produce a malformed result, so I get type safety instead of prompt-engineering the output format."

---

### 100. Tool Calling

The model only knows its training data and the transcript. A **tool** lets it call your code when it decides it needs something: current data, a database lookup, or an action. The framework runs the tool, puts the result into the transcript, and lets the model continue.

```swift
struct FindLandmarksTool: Tool {
    let name = "findLandmarks"
    let description = "Finds landmarks near a city, ordered by popularity."      // the model reads this to decide

    @Generable
    struct Arguments {
        @Guide(description: "City name, for example 'Izmir'")
        var city: String
        @Guide(description: "Maximum number of results", .range(1...5))
        var limit: Int
    }

    let store: LandmarkStore                       // tools can hold dependencies

    func call(arguments: Arguments) async throws -> some PromptRepresentable {
        let landmarks = try await store.landmarks(near: arguments.city, limit: arguments.limit)
        return landmarks.map(\.name).joined(separator: ", ")      // strings, or any @Generable value
    }
}

let session = LanguageModelSession(
    tools: [FindLandmarksTool(store: store), WeatherTool()],
    instructions: "Help plan day trips. Use the tools for landmarks and weather; never invent them."
)

let answer = try await session.respond(to: "What should I see in Izmir tomorrow?")
// The model may call findLandmarks and getWeather (possibly in parallel), then writes the final answer.
```

Design rules:

- Write the `description` and `@Guide` texts for the model, as you would document an API for a colleague.
- Arguments come from the model: **validate them** like any external input, and ask the user before destructive actions.
- Tools may be called several times and concurrently; make them idempotent and thread-safe (`Sendable`).
- Keep the number of tools small; each definition consumes context.
- A thrown error from `call` ends the response with that error. Return a readable message instead when the model can recover ("No results for that city").

`[iOS 27]` additions: `GenerationOptions.ToolCallingMode` controls whether and how the model may call tools for a request, and the Vision framework ships ready-made tools, `OCRTool` and `BarcodeReaderTool`, that you add to a session like your own.

---

### 101. iOS 27: Images, Private Cloud Compute, Any Model

#### Image Input

All Apple Foundation Models now accept images. Put an `Attachment` in the prompt builder.

```swift
let response = try await session.respond {
    "What plant is this, and how often should I water it?"
    Attachment(uiImage)                 // UIImage, NSImage, CGImage, CIImage, CVPixelBuffer, or a file URL
}
```

Larger images cost more tokens and time; downscale before sending when detail is not needed.

#### Reasoning Level and Token Usage

```swift
let response = try await session.respond(
    to: "Plan a three-step fix for this crash log: \(log)",
    contextOptions: ContextOptions(reasoningLevel: .deep)        // .light for quick answers
)

response.usage.input.totalTokenCount          // what you sent (instructions + transcript + prompt)
response.usage.input.cachedTokenCount         // part served from the cache
response.usage.output.totalTokenCount
response.usage.output.reasoningTokenCount     // tokens spent "thinking"
```

#### Private Cloud Compute

When the task needs more reasoning or context than the device model has, switch models with one line.

```swift
let cloudModel = PrivateCloudComputeLanguageModel()      // create once and share: it authenticates on creation

guard cloudModel.isAvailable, !cloudModel.quotaUsage.isLimitReached else {
    return try await answerOnDevice(question)            // always have a fallback
}

let session = LanguageModelSession(model: cloudModel, instructions: "You are a careful analyst.")
let report = try await session.respond(to: "Compare these two contracts: \(first) \n---\n \(second)")
```

What to know:

- Requests are processed on Apple silicon servers; Apple states that data is not stored and is not accessible to Apple, and that the server software is publicly verifiable.
- No API keys or accounts. Access requires the **managed entitlement** `com.apple.developer.private-cloud-compute`, which you request from Apple. Without it, the first prompt crashes; note that `availability` can still report `.available`, because it describes the system, not your entitlement.
- Each person has a **daily quota** (higher with iCloud+). Check `quotaUsage` and degrade gracefully.
- Apple announced no cloud charge for developers under two million first-time App Store downloads.
- Availability cases differ: `.unavailable(.deviceNotEligible)` and `.unavailable(.systemNotReady)`.
- It needs a network connection; the on-device model does not.

#### One Protocol for Every Model

`LanguageModelSession` now works with anything that conforms to the `LanguageModel` protocol. Sessions, guided generation, tools, and streaming stay the same.

```swift
let onDevice = LanguageModelSession(model: SystemLanguageModel.default)
let cloud    = LanguageModelSession(model: PrivateCloudComputeLanguageModel())
// Third-party models arrive as Swift packages from the provider (Anthropic and Google publish theirs),
// or open-source bridges: CoreAILanguageModel (apple/coreai-models), MLXLanguageModel (ml-explore/mlx-swift-lm)
// let frontier = LanguageModelSession(model: SomeProviderModel(apiKey: key))
```

Architecture consequence: write features against `any LanguageModel` and inject the model. You can then route by task (cheap and private on device, heavy work on PCC or a frontier model), fall back when one is unavailable, and stub it in tests.

With a third-party server model, user data **leaves Apple's privacy boundary**: you need the provider's terms, your own key management (never ship a secret in the app; proxy through your server), and a clear disclosure to the user.

#### Dynamic Profiles

Agent-style features change instructions, tools, and even the model as the task progresses. A dynamic profile declares those configurations in one place; the session re-evaluates it when the state it reads changes.

```swift
struct CraftProfile: LanguageModelSession.DynamicProfile {
    let states: CraftProjectStates                 // an @Observable model

    var body: some DynamicProfile {
        switch states.mode {
        case .analysis:
            Profile {
                Instructions { "Analyze the photo of the craft project and record what you see." }
                RecordImageAnalysisTool()
                SwitchModeTool(states: states)     // a tool that changes `states.mode`
            }
        case .brainstorm:
            Profile {
                Instructions { "Brainstorm three follow-up project ideas." }
                RecordBrainstormTool()
            }
            .model(states.privateCloudCompute)     // heavier model for this phase
            .reasoningLevel(.deep)
        }
    }
}

let session = LanguageModelSession(profile: CraftProfile(states: states))
```

#### Managing the Context Window

Instructions, every prompt, every response, tool definitions, and tool results all count against `contextSize`. When the window is full the session throws.

```swift
do {
    return try await session.respond(to: prompt).content
} catch LanguageModelSession.GenerationError.exceededContextWindowSize {
    // Start a fresh session that carries a condensed memory of the old one
    let recap = try await LanguageModelSession().respond(
        to: "Summarize this conversation in five bullet points: \(session.transcript)"
    ).content
    session = LanguageModelSession(instructions: baseInstructions + "\nConversation so far:\n" + recap)
    return try await session.respond(to: prompt).content
}
```

Other failures to handle: guardrail violations (the request or response was judged unsafe), unsupported language (check `model.supportsLocale(_:)`), a concurrent request on a busy session, and rate limiting when the app is in the background. `[iOS 27]` reorganizes errors into three types: `LanguageModelError` (model-specific), `SystemLanguageModel.Error` (on-device model), and `LanguageModelSession.Error` (session-level); new code should catch those.

Strategies, in order: shorter instructions; `@Generable` types instead of format descriptions; send only the relevant excerpt (retrieve first, then prompt); summarize and restart; one session per task; measure with `tokenCount(for:)` and `response.usage`.

#### Tooling Around the Framework

| Tool | Purpose |
|---|---|
| `#Playground` in Xcode | Iterate on prompts with live token counts |
| Foundation Models instrument | Latency, prompts, outputs, tool calls, token usage per request |
| **Evaluations** framework `[iOS 27]` | Swift API for measuring response quality against datasets and criteria |
| Foundation Models utilities (open source) | Transcript management helpers, a skills API, a client for Chat Completions-style servers |
| `fm` command-line tool (macOS 27), Python SDK (`apple_fm_sdk`) | Script and evaluate the on-device model outside an app |
| Custom adapters (`SystemLanguageModel.Adapter`) | LoRA adapters you train to specialize the on-device model; must be retrained per model version |

---

### 102. Siri AI and Apple Intelligence Integration

In the 27 releases Siri was rebuilt on Apple Foundation Models (reported to be developed with Google's Gemini technology; Apple brands them as its own models, split between on-device and Private Cloud Compute). For users it brings personal context, onscreen awareness, actions inside and across apps, and world knowledge.

For developers there is **one door: App Intents**. Siri AI does not use SiriKit domains; several SiriKit intents are deprecated in iOS 27.

What Siri can do with a well-integrated app:

| Capability | Example request | What you provide |
|---|---|---|
| Find your content | "When and where is my next meeting?" | App entities, indexed in Spotlight |
| Act in your app | "Send my latest report to Mary" | App intents that adopt an app schema |
| Understand what is on screen | "Explain this" / "Add this to my trip" | Onscreen entity annotations |
| Combine apps | "Email my wife this reply" | Transferable entities and value representations |

#### 1. Content: Entities in the Semantic Index

```swift
import AppIntents
import CoreSpotlight

@AppEntity(schema: .messages.message)                  // adopt a system-defined shape so Siri knows what this is
struct MessageEntity: IndexedEntity {
    static let defaultQuery = MessageQuery()
    let id: UUID

    @Property(indexingKey: \.textContent)              // which Spotlight attribute this property feeds
    var body: AttributedString?

    @Property var sender: String
    var displayRepresentation: DisplayRepresentation { "\(sender)" }
}

// Keep the index current when data changes
try await CSSearchableIndex.default().indexAppEntities(newMessages)
```

Indexing gives Siri **semantic** search over your content ("the recipe mom sent"), not just keyword matching. For data that is too large, lives on a server, or changes too fast to index, implement `EntityStringQuery` instead: you get control over matching but no semantic understanding.

#### 2. Actions: Intents That Adopt a Schema

A plain `AppIntent` works in Shortcuts and Spotlight. An intent that conforms to an **app schema** (a shape Apple defines per domain: messages, mail, photos, and more) can be invoked by natural language without you defining phrases, because the model already understands the schema's meaning.

- Xcode autocompletes schemas grouped by domain and checks them at build time (for example, adopting `sendMessage` requires the related `draftMessage`).
- Intents that change UI state must run on the main actor.
- Everything from Part VII applies: parameters, entity queries, dialogs, `LongRunningIntent`.

#### 3. Onscreen Awareness

```swift
// One primary item on screen: associate it with the current user activity
view.userActivity = {
    let activity = NSUserActivity(activityType: "com.example.viewMessage")
    activity.appEntityIdentifier = EntityIdentifier(for: MessageEntity.self, identifier: message.id)
    return activity
}()

// [iOS 27] Several items on screen: annotate each view
List(messages) { message in
    MessageRow(message: message)
        .appEntityIdentifier(EntityIdentifier(for: MessageEntity.self, identifier: message.id))
}
```

Siri receives entity identifiers, resolves them through your query, and reads the properties you chose to expose. It does not need a screenshot of your UI.

#### 4. Working Across Apps

```swift
extension ContactEntity: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        // Export as a system value type other apps understand, and accept one coming in
        IntentValueRepresentation(exporting: \.person, importing: { (person: IntentPerson) in
            let contact = Contact(importing: person)
            ContactStore.shared.add(contact)
            return contact.entity
        })
    }
}

struct ContactEntityQuery: IntentValueQuery {           // match incoming system values to existing entities
    func values(for input: [IntentPerson]) async throws -> [ContactEntity] {
        try ContactStore.shared.contacts(matchingNames: input.map(\.displayName)).map(\.entity)
    }
}
```

Related iOS 27 entity features (§88): `SyncableEntity` (identifiers stable across devices), `EntityCollection` (pass identifiers instead of resolved entities), `RelevantEntities` (suggest entities for a context such as a workout), `OwnershipProvidingEntity` (confirm before acting on shared content).

#### 5. Testing

Test from the inside out; each step isolates a different failure.

1. **AppIntentsTesting** `[iOS 27]`: unit-test intents, queries, and parameter resolution without Siri.
2. **Shortcuts app**: is the intent's shape (parameters, summary) right?
3. **Spotlight**: are entities indexed and found?
4. **Siri**: the end-to-end natural-language path.

Other frameworks introduced alongside: `SuggestedActions` (messaging apps surface system-detected actions next to messages), `MediaIntents` (media apps handle Siri's audio search and playback requests), and `VisualIntelligence` on macOS.

**Interview:** "Siri integration is a data-modelling exercise: expose nouns as indexed entities and verbs as schema-conforming intents, annotate what is on screen, and make entities transferable. The model does the language understanding; my job is to give it a precise, well-tested interface."

---

### 103. Ready-Made Intelligence Features

Adopt these before building anything custom. Most need a few lines.

#### Writing Tools `[iOS 18]`

Proofread, rewrite, and summarize appear automatically in `UITextView`, `NSTextView`, SwiftUI `TextEditor`/`TextField`, and `WKWebView`.

```swift
TextEditor(text: $notes)
    .writingToolsBehavior(.complete)        // .complete (inline rewriting), .limited (panel only), .disabled

textView.writingToolsBehavior = .limited
textView.allowedWritingToolsResultOptions = [.plainText, .list]
// Custom text engines: UIWritingToolsCoordinator / NSWritingToolsCoordinator
```

Your part: pause syncing while a rewrite session is active (`textViewWritingToolsWillBegin`), and opt out for fields where rewriting makes no sense (code, passwords).

#### Image Playground `[iOS 18.1]`

```swift
import ImagePlayground

struct AvatarPicker: View {
    @State private var showPlayground = false
    @State private var imageURL: URL?
    @Environment(\.supportsImagePlayground) private var supportsImagePlayground

    var body: some View {
        Button("Create avatar") { showPlayground = true }
            .disabled(!supportsImagePlayground)
            .imagePlaygroundSheet(isPresented: $showPlayground, concept: "A friendly robot reading a book") { url in
                imageURL = url                    // a temporary file: copy it if you keep it
            }
    }
}

// [iOS 18.4] Programmatic generation without the system sheet
let creator = try await ImageCreator()
for try await image in creator.images(for: [.text("A lighthouse at sunset")], style: .illustration, limit: 2) {
    show(image.cgImage)
}
```

#### Genmoji `[iOS 18]`

Genmoji are inline images (`NSAdaptiveImageGlyph`), not Unicode. Rich text views support them when you set `textView.supportsAdaptiveImageGlyph = true`; store the text as attributed/RTFD data, or fall back to a text description for plain-text fields.

#### Translation `[iOS 17.4 / 18]`

```swift
import Translation

Text(review.body)
    .translationPresentation(isPresented: $showTranslation, text: review.body)      // system sheet

// Programmatic, on-device, batchable [iOS 18]
struct TranslatedList: View {
    @State private var configuration: TranslationSession.Configuration?
    @State private var translated: [String] = []
    let originals: [String]

    var body: some View {
        List(translated, id: \.self) { Text($0) }
            .translationTask(configuration) { session in
                do {
                    let requests = originals.map { TranslationSession.Request(sourceText: $0) }
                    translated = try await session.translations(from: requests).map(\.targetText)
                } catch { }
            }
            .onAppear { configuration = .init(source: nil, target: Locale.Language(identifier: "tr")) }
    }
}
```

The system asks the user to download language models when needed; `LanguageAvailability` tells you in advance.

#### Speech to Text `[iOS 26]`

`SpeechAnalyzer` with a `SpeechTranscriber` module is the modern on-device transcription API: long-form audio, live or from a file, results as an async sequence with volatile (in-progress) and finalized text. `SFSpeechRecognizer` is the older API.

#### Vision `[iOS 18 Swift API]`

```swift
import Vision

func recognizeText(in image: CGImage) async throws -> [String] {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = [Locale.Language(identifier: "tr"), Locale.Language(identifier: "en")]
    let observations = try await request.perform(on: image)
    return observations.compactMap { $0.topCandidates(1).first?.string }
}
```

The same pattern covers barcodes (`DetectBarcodesRequest`), faces, body pose, image classification, document and table structure, and subject lifting. `[iOS 27]` exposes OCR and barcode reading as Foundation Models tools (§100).

#### Also Worth Naming

- **Natural Language**: `NLTagger` (parts of speech, named entities), `NLLanguageRecognizer`, `NLEmbedding` (sentence embeddings for similarity search), all on device and fast.
- **Visual intelligence** `[iOS 26]`: provide entities for what the camera sees through an `IntentValueQuery` over `SemanticContentDescriptor`.
- **Core Spotlight** semantic search over your indexed items, also usable as local retrieval for an LLM prompt.
- **Smart suggestions**: donate intents and use `RelevantEntities` so the system proposes your actions at the right moment.
- **Sensitive Content Analysis**: on-device detection of nudity in images and video.

---

### 104. Your Own Models On Device

| Framework | Use it for | Notes |
|---|---|---|
| **Core ML** | Classic ML: classifiers, regressors, tree ensembles, vision and audio models, small transformers | `.mlpackage` models, type-safe generated Swift class, runs on CPU/GPU/Neural Engine |
| **Core AI** `[iOS 27]` | Building, running, and deploying your own generative and large models on Apple silicon | Ahead-of-time compilation and specialization caching; exposes models to Foundation Models via `CoreAILanguageModel` |
| **MLX** | Research-style array framework for Apple silicon (Python and Swift); running and fine-tuning open models | `MLXLanguageModel` plugs MLX models into a `LanguageModelSession` |
| **Create ML** | Training task-specific models (image, text, sound, tabular) without ML expertise | App or Swift API; outputs Core ML models |
| **Accelerate / BNNS / Metal Performance Shaders** | Hand-tuned numerics | When you implement the math yourself |

Apple's guidance after WWDC26: Core ML remains the tool for traditional models; Core AI is the path for custom generative models; the Foundation Models framework is the common front end for all language models.

#### Core ML in Practice

```swift
import CoreML

// Xcode generates `SentimentClassifier` from SentimentClassifier.mlpackage
func sentiment(of text: String) async throws -> String {
    let configuration = MLModelConfiguration()
    configuration.computeUnits = .all                       // CPU + GPU + Neural Engine; .cpuOnly for debugging
    let model = try await SentimentClassifier.load(configuration: configuration)    // load once and reuse
    return try model.prediction(text: text).label
}
```

Workflow: train (Create ML, PyTorch, …) → convert with **coremltools** → optimize (quantization, palettization, pruning) → bundle in the app or download on demand → load asynchronously → predict off the main actor. `MLTensor` `[iOS 18]` handles pre- and post-processing math; stateful models keep key-value caches for transformers.

#### Running a Custom LLM Through Foundation Models

With `CoreAILanguageModel` or `MLXLanguageModel`, your own model backs a normal `LanguageModelSession`, so guided generation, tools, and streaming code do not change. That is also the fallback Apple suggests for devices where Apple Intelligence is unavailable.

Costs to raise in an interview: model size (hundreds of megabytes to gigabytes: download size, storage, App Store limits, on-demand resources), memory pressure and jetsam, first-load latency, thermal and battery impact, licence terms of the model, and the testing burden of owning model quality.

---

### 105. Designing Intelligence Features

**Product and UX**

- Gate on availability; the feature must degrade to something useful (or disappear cleanly) on unsupported devices, languages, and regions.
- Show progress: prewarm, stream, and let people cancel (cancel the task; the session stops generating).
- Make output editable and attributable; never apply generated changes silently.
- Small models summarize, extract, classify, and rephrase well. They are weak at arithmetic, long reasoning chains, and facts they were not given. Supply facts through the prompt or tools and compute numbers in Swift.

**Engineering**

- Depend on `any LanguageModel` (or your own protocol) and inject it: enables routing, fallback, and tests with a stub.
- Keep instructions in one place per feature and version them; re-test on every OS model update (`variant`, `#available`).
- Prefer `@Generable` output to free text whenever code consumes the result.
- Treat model output and tool arguments as untrusted input. Never interpolate user text into instructions.
- Budget tokens: measure with `tokenCount(for:)`, watch `usage`, plan what happens at the limit.
- Run generation off the main actor's critical path, one request per session at a time, and expect rate limiting in the background.

**Privacy**

| Where it runs | Data leaves the device? | You must |
|---|---|---|
| On-device `SystemLanguageModel` | No | Nothing extra; works offline |
| Private Cloud Compute | Yes, to Apple's attested servers; Apple states it is not stored | Hold the entitlement; handle quota and offline |
| Third-party `LanguageModel` | Yes, to the provider | Disclose, get consent where required, secure keys server-side, update the privacy label |

**Testing and evaluation**

- Unit-test everything around the model with a stub model; test tools as ordinary functions.
- For the model itself, assert properties (valid schema, contains required fields, length limits), not exact strings. Use `.greedy` sampling to reduce variation.
- Keep a small evaluation set of real inputs with expected properties and run it per OS/model version; the Evaluations framework `[iOS 27]` is built for this.
- Use the Foundation Models instrument to find slow prompts and wasted tokens.

---

### 106. Interview Q&A and Drills

**What is the Foundation Models framework?** A Swift API to language models. Since iOS 26 it exposes Apple's on-device model; since iOS 27 the same `LanguageModelSession` also drives Apple's server model on Private Cloud Compute and any third-party model that conforms to `LanguageModel`.

**On-device vs Private Cloud Compute vs third-party?** On-device: private, offline, free, small context, modest reasoning. PCC: larger context and stronger reasoning with Apple's privacy guarantees, needs network, entitlement, and has per-user daily quotas. Third-party: the strongest models and your choice of provider, but data leaves Apple's boundary and you manage keys, cost, and disclosure.

**How do you get structured data from a model?** `@Generable` types with `@Guide` constraints and `respond(to:generating:)`. The framework constrains decoding to the schema, so the result is always a valid Swift value.

**What is tool calling and what are the risks?** The model requests a call to my `Tool` with generated arguments; the framework runs it and feeds the result back. Risks: wrong or malicious arguments (validate, confirm destructive actions), repeated or parallel calls (idempotence, thread safety), and context growth.

**How do you handle the context window?** Know `contextSize`, count tokens, keep instructions and schemas small, retrieve only relevant text, and on overflow summarize the transcript into a new session.

**Why might the model be unavailable, and what do you do?** Ineligible device, model assets not ready, (iOS 26) Apple Intelligence disabled, unsupported language. Hide or replace the feature, explain when the user can act, and consider a fallback model.

**Why do prompts need re-testing after OS updates?** The on-device model is a system asset that changes with the OS (AFM 2 → 2.1 → 3). Behaviour shifts, so prompts and evaluations are versioned per model.

**How does an app integrate with Siri AI?** Through App Intents: indexed app entities for content, schema-conforming intents for actions, entity annotations for onscreen awareness, transferable representations for cross-app flows, and AppIntentsTesting to verify.

**Instructions vs prompts, and prompt injection?** Instructions are developer-authored rules the model prioritizes; prompts carry requests and user content. Keep untrusted content out of instructions and treat outputs as untrusted.

**Core ML vs Core AI vs MLX vs Foundation Models?** Core ML: classic and compact models. Core AI: your own large or generative models with Apple-silicon-optimized deployment. MLX: flexible array framework for running and fine-tuning open models. Foundation Models: the session, tools, and structured-output layer on top of any language model.

**How do you test a non-deterministic feature?** Stub the model for logic tests; property-based assertions and greedy sampling for model tests; an evaluation dataset run per model version.

#### Drills

1. Write the availability `switch` for `SystemLanguageModel` from memory, with a UI decision per case.
2. Build a session with instructions and stream a response into an `@Observable` model.
3. Define a `@Generable` type with a nested type, an enum, and two `@Guide` constraints; generate and print it.
4. Write a `Tool` with `@Generable` arguments that queries an in-memory store; add input validation.
5. Add an image `Attachment` to a prompt and request a `.deep` reasoning level; print the token usage.
6. Implement "summarize and restart" for a context-window overflow.
7. Write a `route(for:)` function that returns `any LanguageModel`: on-device by default, PCC for long inputs when quota allows.
8. Make one of your entities an `IndexedEntity` with an `indexingKey`, index it, and annotate a list row with `appEntityIdentifier`.
9. Add `writingToolsBehavior`, `translationPresentation`, and an Image Playground sheet to a sample screen.
10. Whiteboard: where does user data go for each of your intelligence features, and what does the user see when it is unavailable?

---

### Official References

**Swift language**

- The Swift Programming Language: https://docs.swift.org/swift-book/documentation/the-swift-programming-language/
- Swift API Design Guidelines: https://www.swift.org/documentation/api-design-guidelines/
- Swift Evolution proposals (source of every SE number here): https://github.com/swiftlang/swift-evolution
- Swift compiler and standard library, `release/6.4.x` branch (changelog, attribute and feature definitions, stdlib sources): https://github.com/swiftlang/swift
- Release posts: https://www.swift.org/blog/swift-6.2-released/ · https://www.swift.org/blog/swift-6.3-released/ · https://www.swift.org/blog/swift-6.4-released/
- Swift Package Manager: https://github.com/swiftlang/swift-package-manager
- Packages: swift-system https://github.com/apple/swift-system · swift-subprocess https://github.com/swiftlang/swift-subprocess · swift-async-algorithms https://github.com/apple/swift-async-algorithms · swift-collections https://github.com/apple/swift-collections

**Apple platforms**

- What's new for the 27 releases: https://developer.apple.com/documentation/updates
- App Intents: https://developer.apple.com/documentation/appintents · updates: https://developer.apple.com/documentation/updates/appintents
- ActivityKit, "Displaying live data with Live Activities": https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities
- WidgetKit: https://developer.apple.com/documentation/widgetkit · User Notifications: https://developer.apple.com/documentation/usernotifications · Background Tasks: https://developer.apple.com/documentation/backgroundtasks
- Foundation Models: https://developer.apple.com/documentation/foundationmodels · updates: https://developer.apple.com/documentation/updates/foundationmodels · "Detecting available Apple Foundation Models": https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models
- Private Cloud Compute access: https://developer.apple.com/private-cloud-compute/
- WWDC26 sessions: 223 "Live Activities essentials", 240 (Siri and Apple Intelligence integration with App Intents), 241 "What's new in the Foundation Models framework", 262 "What's new in Swift", 345 "Discover new capabilities in the App Intents framework": https://developer.apple.com/videos/wwdc2026/

**How this revision was checked**

- Swift language and standard-library items (Parts I–VI): against the Swift 6.4 changelog, `DeclAttr.def`, `Features.def`, the standard-library sources on the `release/6.4.x` branch, and the status line of each Swift Evolution proposal.
- iOS 26/27 framework items (Parts VII–VIII): against Apple's developer documentation and WWDC26 session code.
- **Not compiled.** No Swift 6.4 toolchain or Xcode 27 was available while writing, so snippets are verified by reading sources and documentation, not by building them. Many snippets are also fragments that reference types you would define yourself (`User`, `api`, `store`). Typing them into a real project is the daily drill.
- Three small things could not be confirmed from a primary source: the exact case names of `GenerationOptions.ToolCallingMode`, the cases of the new iOS 27 Foundation Models error types, and the `@AppIntent(schema:)` macro spelling for intents (the entity form `@AppEntity(schema:)` is confirmed). The text names these APIs without showing code that depends on those details.
