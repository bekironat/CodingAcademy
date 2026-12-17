# Swift from Zero — An Introduction

A first course in Swift for programmers who know at least one other language. Twenty short lessons take you from installing the toolchain to writing tested, concurrent command-line programs with Swift Package Manager.

Targets the **Swift 6.4** toolchain in the **Swift 6 language mode**. Every example compiles on macOS and Linux unless it is marked as a deliberate error or says it needs an Apple platform.

## How to use this guide

Each lesson is meant for one sitting of 15–30 minutes:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Type the examples into a scratch package (`swift package init --type executable`) and run them with `swift run`. Don't paste. |
| **Try it** | Small exercises. Do them before you move on; they are what makes it stick. |
| **Recap** | The lesson in a few lines. Re-read it the next day. |

When the compiler rejects your code, read the whole diagnostic, including the notes and fix-its under it. Swift's errors usually point at the exact expression and often suggest the fix.

> [!TIP]
> Keep the **Cheat Sheet** track open in another window while you work. It has the syntax from every lesson, and a great deal more, in one place.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Hello, Swift](#lesson-01)
  - [02. Constants, variables and types](#lesson-02)
  - [03. Control flow](#lesson-03)
  - [04. Functions](#lesson-04)
- [Part II — Core types](#part-ii-core-types)
  - [05. Optionals](#lesson-05)
  - [06. Strings and characters](#lesson-06)
  - [07. Arrays, dictionaries and sets](#lesson-07)
  - [08. Closures](#lesson-08)
- [Part III — Modelling data](#part-iii-modelling-data)
  - [09. Structs and value semantics](#lesson-09)
  - [10. Classes and reference semantics](#lesson-10)
  - [11. Enums and pattern matching](#lesson-11)
  - [12. Error handling](#lesson-12)
- [Part IV — Abstraction](#part-iv-abstraction)
  - [13. Protocols](#lesson-13)
  - [14. Extensions and protocol extensions](#lesson-14)
  - [15. Generics](#lesson-15)
  - [16. Memory management with ARC](#lesson-16)
- [Part V — Building real programs](#part-v-building-real-programs)
  - [17. async and await](#lesson-17)
  - [18. Actors and Sendable](#lesson-18)
  - [19. Packages and testing](#lesson-19)
  - [20. Project: a to-do list tool](#lesson-20)
- [References](#references)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Hello, Swift

**Goal:** install the toolchain, create a package, and build and run your first program.

#### Installing

On a Mac, install **Xcode** from the App Store; it includes the Swift compiler and Swift Package Manager. On Linux or Windows, install the toolchain from [swift.org/install](https://www.swift.org/install/) (on macOS and Linux the `swiftly` installer manages versions for you). Check it works:

```bash
swift --version
```

You don't need Xcode to learn the language. Everything in this course runs from a terminal with `swift`, and any editor with the Swift language server (VS Code with the Swift extension, for example) gives you completion and inline errors.

#### Your first package

```bash
mkdir Hello && cd Hello
swift package init --type executable
swift run
```

`swift package init` creates:

```text
Hello/
├── Package.swift          ← the manifest: name, targets, dependencies
└── Sources/
    └── main.swift         ← the program
```

`Sources/main.swift` holds top-level code, which runs from top to bottom:

```swift
print("Hello, world!")
```

`swift run` compiles the package (in debug mode) and runs it. Change the message and run it again: only the changed files are rebuilt.

#### The commands you'll use every day

| Command | What it does |
|---|---|
| `swift build` | Compile in debug mode into `.build/debug/` |
| `swift build -c release` | Compile with optimizations |
| `swift run` | Build, then run the executable |
| `swift test` | Build and run the tests (lesson 19) |
| `swift package add-dependency <url>` | Add a package dependency |
| `swift repl` / `swift` | An interactive prompt for quick experiments (macOS) |

For a one-file experiment you can also skip the package: `swift scratch.swift` runs a single file as a script.

#### Printing and string interpolation

```swift
let name = "Ada"
let year = 1843
print("\(name) wrote the first program in \(year).")
print("Two plus two is \(2 + 2)")
print("a", "b", "c", separator: ", ")     // a, b, c
print("no newline", terminator: "")
```

`\( )` inside a string literal inserts any expression. There is no format string to keep in sync with the arguments.

#### Try it

1. Create a package called `Greeter` and make it print three lines about yourself using interpolation.
2. Run `swift build -c release` and find the executable under `.build/release/`. Run it directly.
3. Put a deliberate typo in `print` and read the error message the compiler gives you, including its suggestion.

#### Recap

- `swift package init --type executable` creates a package; `swift run` builds and runs it.
- `Package.swift` is the manifest; code lives in `Sources/`.
- `main.swift` runs top-level code from top to bottom.
- `"\(expression)"` interpolates values into strings.

<a id="lesson-02"></a>
### Lesson 02 — Constants, variables and types

**Goal:** declare values with `let` and `var`, and know Swift's basic types and how they convert.

#### `let` and `var`

```swift
let maximumAttempts = 3      // a constant: can't be reassigned
var attempts = 0             // a variable
attempts += 1
// maximumAttempts = 4       // error: cannot assign to value: 'maximumAttempts' is a 'let' constant
```

Use `let` by default and switch to `var` only when the value really changes. The compiler warns when a `var` is never mutated, so it keeps you honest.

#### Type inference and annotations

Swift is statically typed, but you rarely write types for local values: the compiler infers them from the initial value.

```swift
let count = 10               // Int
let price = 9.99             // Double
let title = "Swift"          // String
let isDone = false           // Bool

let ratio: Double = 3        // annotation: 3 becomes a Double
var names: [String] = []     // an empty array needs its type spelled out
```

#### The basic types

| Type | Example | Notes |
|---|---|---|
| `Int` | `42`, `1_000_000`, `0xFF`, `0b1010` | Pointer-sized: 64 bits on Mac, iPhone and 64-bit Linux, 32 bits on Apple Watch and 32-bit WebAssembly; also `Int8`…`Int64`, `UInt`… |
| `Double` | `3.14`, `1e-3` | 64-bit floating point; `Float` is 32-bit |
| `Bool` | `true`, `false` | |
| `String` | `"text"` | Unicode text, a value type (lesson 06) |
| `Character` | `"é"` | One user-perceived character |

#### Conversions are explicit

Swift never converts numbers silently, even when no information would be lost.

```swift
let items = 3
let average = 7.5
// let total = items * average            // error: binary operator '*' cannot be applied to 'Int' and 'Double'
let total = Double(items) * average       // 22.5
let rounded = Int(total)                  // 22: truncates toward zero
let parsed = Int("42")                    // Int? — parsing can fail (lesson 05)
```

Integer arithmetic **traps** on overflow instead of wrapping: `Int.max + 1` stops the program. When you want wrapping, say so with `&+`, `&-` and `&*`.

#### Tuples

A tuple groups a fixed number of values, possibly of different types, without declaring a type.

```swift
let point = (x: 3, y: 4)
print(point.x, point.y)
let (status, message) = (404, "Not Found")   // destructuring
```

Tuples are handy for returning several values from a function; for anything you pass around widely, declare a `struct` (lesson 09).

#### Try it

1. Declare a `let` for your birth year and a `var` for the current year; compute your age with an explicit type annotation.
2. Try `var big: Int8 = 127` followed by `big += 1`. What happens when you run it? Change it to `big &+= 1` and print the result.
3. Convert `"3.5"` to a `Double` and add it to an `Int` value of `2`.

#### Recap

- `let` for constants (the default), `var` for variables.
- Types are inferred from initial values; annotate when there is no initial value or you want a different type.
- Numeric conversions are always explicit: `Double(x)`, `Int(y)`.
- Overflow traps; `&+` and friends wrap on purpose.

<a id="lesson-03"></a>
### Lesson 03 — Control flow

**Goal:** branch with `if`, `guard` and `switch`, and loop with `for-in`, `while` and ranges.

#### `if` and `guard`

```swift
let temperature = 23
if temperature > 30 {
    print("Hot")
} else if temperature > 15 {
    print("Mild")
} else {
    print("Cold")
}
```

Conditions must be `Bool`; there is no "truthy" `0` or empty string. Braces are always required, parentheses never are.

`guard` checks a condition and **must leave the scope** (`return`, `throw`, `break`, `continue`) when it fails. It keeps the happy path unindented:

```swift
func printSquareRoot(of value: Double) {
    guard value >= 0 else {
        print("No real square root")
        return
    }
    print(value.squareRoot())
}
```

#### `if` and `switch` as expressions

Since Swift 5.9 an `if` or `switch` can produce a value directly:

```swift
let label = if temperature > 25 { "warm" } else { "cool" }
```

#### `switch`

A `switch` must be **exhaustive**, doesn't fall through, and can match ranges, tuples and conditions:

```swift
let score = 87
switch score {
case 90...100: print("A")
case 80..<90:  print("B")
case 70..<80:  print("C")
default:       print("Below C")
}

let point = (0, 5)
switch point {
case (0, 0):            print("origin")
case (0, let y):        print("on the y-axis at \(y)")
case (let x, 0):        print("on the x-axis at \(x)")
case let (x, y) where x == y: print("on the diagonal")
case let (x, y):        print("at \(x), \(y)")
}
```

#### Loops and ranges

```swift
for i in 1...3 { print(i) }              // 1 2 3   closed range
for i in 0..<3 { print(i) }              // 0 1 2   half-open range
for i in stride(from: 10, to: 0, by: -3) { print(i) }   // 10 7 4 1

for name in ["Ada", "Grace"] { print(name) }
for (index, name) in ["Ada", "Grace"].enumerated() { print(index, name) }

var countdown = 3
while countdown > 0 { countdown -= 1 }
repeat { countdown += 1 } while countdown < 3

for n in 1...20 where n.isMultiple(of: 7) { print(n) }   // 7 14
```

Use `_` when you don't need the loop value: `for _ in 0..<3 { print("hi") }`. `break` and `continue` work as you'd expect, and loops can be labelled (`outer: for …`) to break out of a nested loop.

#### Try it

1. Write FizzBuzz for 1 through 30 with a `switch` on `(n % 3, n % 5)`.
2. Rewrite a nested `if` that checks three conditions as three `guard` statements.
3. Use `stride(from:through:by:)` to print every quarter from 0 to 2 as a `Double`.

#### Recap

- Conditions are `Bool`; braces are required.
- `guard … else { exit }` handles the failure case early.
- `switch` is exhaustive, doesn't fall through, and matches patterns, ranges and `where` clauses.
- `a...b` includes `b`; `a..<b` stops before it.

<a id="lesson-04"></a>
### Lesson 04 — Functions

**Goal:** declare functions with argument labels, default values and multiple return values, and use `inout`.

#### Declaring and calling

```swift
func greet(person: String, from city: String = "London") -> String {
    "Hello \(person) from \(city)!"          // single-expression body: implicit return
}

greet(person: "Ada")                          // uses the default
greet(person: "Grace", from: "New York")
```

Each parameter has an **argument label** (used at the call site) and a **parameter name** (used in the body). Here `from` is the label and `city` the name. Write `_` to drop the label:

```swift
func square(_ x: Int) -> Int { x * x }
square(4)
```

Labels make calls read like sentences: `move(from: a, to: b)`, `insert(item, at: 0)`. This is a core part of Swift's API design guidelines.

#### Several return values

```swift
func minMax(_ values: [Int]) -> (min: Int, max: Int)? {
    guard var low = values.first else { return nil }
    var high = low
    for v in values.dropFirst() {
        low = Swift.min(low, v)
        high = Swift.max(high, v)
    }
    return (low, high)
}

if let range = minMax([3, 9, 1]) { print(range.min, range.max) }   // 1 9
```

#### `inout` parameters

Parameters are constants. To let a function modify the caller's variable, mark the parameter `inout` and pass it with `&`:

```swift
func double(_ value: inout Int) { value *= 2 }
var n = 21
double(&n)        // n is 42
```

`inout` is copy-in, copy-out: the function works on the value and writes it back when it returns. The `&` at the call site makes the mutation visible to the reader.

#### Variadic parameters and overloading

```swift
func sum(_ numbers: Int...) -> Int { numbers.reduce(0, +) }
sum(1, 2, 3)

func describe(_ x: Int) -> String { "int \(x)" }
func describe(_ x: String) -> String { "string \(x)" }   // overloads by type
```

#### Functions are values

A function has a type, such as `(Int) -> Int`, and can be stored and passed like any other value:

```swift
let operation: (Int) -> Int = square
print(operation(5))       // 25
```

Lesson 08 builds on this with closures.

#### Try it

1. Write `func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int` and call it as `clamp(15, to: 0...10)`.
2. Write a `swapValues(_:_:)` function with two `inout` parameters. (The standard library already has `swap`.)
3. Write `average(_ numbers: Double...) -> Double?` that returns `nil` for no arguments.

#### Recap

- Parameters have argument labels for the caller and names for the body; `_` removes a label.
- Default values and variadic parameters reduce overloads.
- Return a tuple or an optional for several or possibly missing results.
- `inout` plus `&` lets a function change the caller's variable.

## Part II — Core types

<a id="lesson-05"></a>
### Lesson 05 — Optionals

**Goal:** represent "no value" safely with optionals and unwrap them without crashing.

#### Why optionals

Any type can be made optional by adding `?`. An `Int?` holds either an `Int` or `nil`; a plain `Int` can never be `nil`. The compiler makes you deal with the missing case before using the value, which removes null-pointer crashes from ordinary code.

```swift
let input = "42a"
let number: Int? = Int(input)     // nil: the text isn't a number
// number + 1                     // error: value of optional type 'Int?' must be unwrapped
```

#### Unwrapping

```swift
if let number {                    // shorthand for `if let number = number`
    print("Got \(number)")
} else {
    print("Not a number")
}

func parsePort(_ text: String) -> Int {
    guard let port = Int(text), (1...65535).contains(port) else { return 8080 }
    return port                    // `port` is a plain Int from here on
}

let count = Int(input) ?? 0        // nil-coalescing: a default when nil
```

#### Optional chaining

`?.` calls a method or reads a property only if the value isn't `nil`; the whole expression becomes optional.

```swift
let names: [String]? = ["Ada", "Grace"]
let firstUpper = names?.first?.uppercased()     // String?: "ADA"
let length = names?.count ?? 0
```

#### Force unwrapping

`value!` unwraps and **crashes** if the value is `nil`. Use it only where `nil` would be a programming error you want to find immediately, and prefer `guard let … else { fatalError("why") }` so the crash explains itself.

```swift
let url = URL(string: "https://swift.org")!    // a literal you know is valid
```

#### `Optional` is just an enum

```swift
enum Optional<Wrapped> {
    case none
    case some(Wrapped)
}
```

That's why you can `switch` on an optional, and why `map` and `flatMap` work on it:

```swift
let doubled = Int("21").map { $0 * 2 }     // Optional(42)
switch Int("x") {
case .some(let value): print(value)
case .none: print("none")
}
```

#### Try it

1. Write `func initials(_ name: String?) -> String` that returns `"?"` for `nil` or an empty string, and the first letter otherwise.
2. Given `let scores = ["ada": 90, "bob": 72]`, print Charlie's score or "no score" using `??`. (Dictionary lookups return optionals.)
3. Chain three optional steps: parse a `String?` into an `Int`, check it's even, and double it, returning `Int?`.

#### Recap

- `T?` is either a `T` or `nil`; non-optional types can't be `nil`.
- Unwrap with `if let`, `guard let`, `??` or `?.`.
- `!` crashes on `nil`: reserve it for true programmer errors.
- `Optional` is an enum with `.some` and `.none`.

<a id="lesson-06"></a>
### Lesson 06 — Strings and characters

**Goal:** build, search and slice Swift strings, and understand why you can't index them with integers.

#### Strings are Unicode values

```swift
var greeting = "Hello"
greeting += ", world"              // strings are mutable values when declared with var
let multiline = """
    Dear reader,
      indentation relative to the closing quotes is kept.
    """
let raw = #"A "quoted" \n stays literal"#
```

A `String` is a collection of `Character`s, and each `Character` is one *extended grapheme cluster*: what a reader sees as one character, even if it is made of several Unicode scalars.

```swift
let word = "café"
print(word.count)                  // 4 characters
print(word.utf8.count)             // 5 bytes: é is two bytes in UTF-8
let flag = "🇯🇵"
print(flag.count, flag.unicodeScalars.count)   // 1 2
```

#### Why `s[0]` doesn't compile

Characters take a variable number of bytes, so finding the n-th one means walking from the start. Swift makes that cost visible with `String.Index` instead of hiding it behind an integer subscript:

```swift
let s = "Swift"
let second = s[s.index(s.startIndex, offsetBy: 1)]   // "w"
let first = s.first                                   // Character?: "S"
let prefix = s.prefix(3)                              // "Swi" (a Substring)
for ch in s { print(ch) }                             // iterating is the normal way
```

If you need random access to many characters, convert once: `let chars = Array(s)`.

#### Common operations

```swift
let line = "  name=Ada; role=engineer  "
let trimmed = line.trimmingCharacters(in: .whitespaces)    // Foundation
let parts = trimmed.split(separator: ";")                    // [Substring]
let hasRole = line.contains("role")
let upper = line.uppercased()
let replaced = line.replacing("Ada", with: "Grace")
let starts = trimmed.hasPrefix("name")
let joined = ["a", "b", "c"].joined(separator: "-")          // "a-b-c"
```

`trimmingCharacters(in:)` comes from Foundation, so add `import Foundation` at the top of the file. Most of the others are in the standard library.

#### `Substring`

Slicing a string gives a `Substring`, which shares the original's storage, so slicing is cheap. Convert to `String` when you store the result for a long time, so the large original can be freed:

```swift
let fields = "a,b,c".split(separator: ",")
let stored: [String] = fields.map(String.init)
```

#### Comparing

`==` compares by meaning, not bytes: `"é"` written as one scalar equals `"e"` followed by a combining accent. Sort with `<` or `localizedStandardCompare(_:)` (Foundation) for user-facing lists.

#### Try it

1. Count the vowels in a string by looping over its characters.
2. Reverse the words of `"the quick brown fox"` into `"fox brown quick the"`.
3. Check whether a string is a palindrome, ignoring case and spaces.

#### Recap

- `String` is a Unicode value type; `Character` is a user-perceived character.
- `count` is the number of characters, not bytes; it is O(n).
- Index with `String.Index`, `first`, `prefix` or iteration, never with integers.
- Slices are `Substring`s; convert to `String` to keep them.

<a id="lesson-07"></a>
### Lesson 07 — Arrays, dictionaries and sets

**Goal:** store data in the three standard collections and pick the right one.

#### Arrays

```swift
var numbers = [3, 1, 4]          // [Int]
numbers.append(1)
numbers.insert(5, at: 0)
numbers += [9, 2]
let first = numbers.first        // Int? — safe on an empty array
let third = numbers[2]           // traps if out of range
numbers.remove(at: 0)
numbers.sort()                   // in place
let sorted = numbers.sorted(by: >)
print(numbers.contains(4), numbers.isEmpty, numbers.count)
let slice = numbers[1...2]       // ArraySlice<Int>
```

Arrays are ordered, allow duplicates, and give O(1) access by integer index.

#### Dictionaries

```swift
var ages = ["Ada": 36, "Grace": 85]
ages["Alan"] = 41                // insert or update
ages["Ada"] = nil                // remove
let grace = ages["Grace"]        // Int? — the key may be missing
let bob = ages["Bob", default: 0]
ages["Grace", default: 0] += 1   // update in place with a default

for (name, age) in ages.sorted(by: { $0.key < $1.key }) {
    print(name, age)
}
```

Dictionaries have no defined order. Keys must be `Hashable` (strings, numbers, enums, and your own types that conform, lesson 13).

#### Sets

```swift
var seen: Set<String> = ["swift", "rust"]
let inserted = seen.insert("swift").inserted      // false: already there
let other: Set = ["rust", "go"]
seen.union(other)          // all
seen.intersection(other)   // ["rust"]
seen.subtracting(other)    // ["swift"]
```

A set answers "is this in here?" in O(1) on average and holds each element once.

#### Collections are values

Assigning a collection copies it, as far as your code can tell. Swift shares the storage until one copy is modified (**copy-on-write**), so the copy is cheap:

```swift
var a = [1, 2, 3]
var b = a          // no elements copied yet
b.append(4)        // now b gets its own storage
print(a)           // [1, 2, 3]
```

A `let` collection can't be modified at all: no `append`, no element assignment.

#### Choosing

| Need | Use |
|---|---|
| Order, duplicates, index access | `Array` |
| Look up a value by key | `Dictionary` |
| Membership tests, uniqueness | `Set` |

#### Try it

1. Count word frequencies in a sentence with `[String: Int]` and `default:`.
2. Remove duplicates from an array while keeping the original order, using a `Set` for what you've seen.
3. Given two arrays of user IDs, print the IDs that appear in both, sorted.

#### Recap

- `Array` is ordered; `Dictionary` maps keys to values; `Set` holds unique elements.
- Dictionary lookups return optionals; `subscript(_:default:)` supplies a fallback.
- Collections are values with copy-on-write: copies are cheap until modified.
- `first`, `last` and `randomElement()` are optional and never trap; `array[i]` traps when out of range.

<a id="lesson-08"></a>
### Lesson 08 — Closures

**Goal:** write closures, use trailing-closure syntax, and transform collections with `map`, `filter` and `reduce`.

#### Closure syntax

A closure is a function without a name. From the full form to the shortest:

```swift
let numbers = [5, 2, 8]

numbers.sorted(by: { (a: Int, b: Int) -> Bool in return a < b })
numbers.sorted(by: { a, b in a < b })      // types inferred, implicit return
numbers.sorted { $0 < $1 }                 // trailing closure, shorthand arguments
numbers.sorted(by: <)                      // an operator is a function too
```

When the last argument is a closure, write it after the parentheses (a **trailing closure**), and drop the parentheses if it is the only argument.

#### Transforming collections

```swift
let prices = [4.5, 12.0, 7.25]
let withTax = prices.map { $0 * 1.2 }
let cheap = prices.filter { $0 < 10 }
let total = prices.reduce(0, +)
let words = ["1", "two", "3"]
let parsed = words.compactMap { Int($0) }          // [1, 3]: drops nils
let letters = ["ab", "cd"].flatMap { Array($0) }   // ["a", "b", "c", "d"]
prices.forEach { print($0) }
let hasExpensive = prices.contains { $0 > 10 }
let firstCheap = prices.first { $0 < 5 }
```

Chains read top to bottom and don't need a mutable accumulator:

```swift
let report = prices
    .filter { $0 > 5 }
    .map { "$\($0)" }
    .joined(separator: ", ")
```

#### Capturing values

A closure captures the variables it uses from the surrounding scope and keeps them alive:

```swift
func makeCounter() -> () -> Int {
    var count = 0
    return {
        count += 1
        return count
    }
}

let next = makeCounter()
next()      // 1
next()      // 2
```

#### Escaping closures

A closure passed to a function is **non-escaping** by default: it must be called before the function returns. If the function stores it or calls it later, mark the parameter `@escaping`:

```swift
final class EventCenter {
    private var handlers: [() -> Void] = []
    func onEvent(_ handler: @escaping () -> Void) {
        handlers.append(handler)          // stored: it runs after onEvent returns
    }
    func fire() { for handler in handlers { handler() } }
}
```

Escaping closures that capture an object can keep it alive longer than you expect; lesson 16 shows how to avoid the resulting retain cycles with `[weak self]`.

#### Try it

1. Given `[String]` names, produce the uppercased names longer than three letters, sorted by length.
2. Write `func applyTwice(_ f: (Int) -> Int, to x: Int) -> Int` and call it with a trailing closure.
3. Use `reduce(into:)` to build a `[Character: Int]` letter count from a string.

#### Recap

- Closures are unnamed functions; `$0`, implicit returns and trailing closures keep them short.
- `map`, `filter`, `reduce`, `compactMap` and `flatMap` replace most manual loops.
- Closures capture variables by reference and keep them alive.
- Stored or deferred closures must be `@escaping`.

## Part III — Modelling data

<a id="lesson-09"></a>
### Lesson 09 — Structs and value semantics

**Goal:** model data with structs, add methods and computed properties, and understand value semantics.

#### Declaring a struct

```swift
struct Point {
    var x: Double
    var y: Double

    var length: Double { (x * x + y * y).squareRoot() }   // computed property

    func distance(to other: Point) -> Double {
        Point(x: x - other.x, y: y - other.y).length
    }

    mutating func move(byX dx: Double, y dy: Double) {
        x += dx
        y += dy
    }

    static let origin = Point(x: 0, y: 0)
}

var p = Point(x: 3, y: 4)      // memberwise initializer, generated for you
print(p.length)                // 5.0
p.move(byX: 1, y: 1)
```

Methods that change the struct must be marked `mutating`, and you can only call them on a `var`.

#### Value semantics

Assigning a struct copies it. Each copy is independent, so nothing can change your value behind your back:

```swift
var a = Point(x: 1, y: 1)
var b = a
b.x = 100
print(a.x)    // 1.0
```

This is why most Swift types, including `Int`, `String`, `Array` and `Dictionary`, are structs. Prefer a struct unless you need one of the things classes give you (lesson 10).

#### Property observers and initializers

```swift
struct Thermostat {
    var target: Double {
        didSet { print("target changed from \(oldValue) to \(target)") }
    }
    let minimum: Double

    init(target: Double, minimum: Double = 10) {
        self.minimum = minimum
        self.target = Swift.max(target, minimum)
    }
}
```

Every stored property must have a value before `init` returns. If you write your own `init` in the struct's body, the memberwise initializer goes away; declare custom initializers in an extension to keep both.

#### `private` and access control

```swift
struct BankAccount {
    private(set) var balance = 0      // readable outside, settable only inside
    mutating func deposit(_ amount: Int) {
        precondition(amount > 0, "deposit must be positive")
        balance += amount
    }
}
```

The access levels are `private` (the enclosing declaration), `fileprivate` (the file), `internal` (the module, the default), `package` (the package), `public` and `open` (any module).

#### Try it

1. Write a `Rectangle` struct with `width`, `height`, a computed `area` and a `mutating func scale(by:)`.
2. Copy a rectangle into a second variable, scale the copy, and print both areas.
3. Add a `didSet` that clamps `width` to be non-negative.

#### Recap

- Structs bundle stored properties, computed properties and methods.
- They get a free memberwise initializer.
- Structs are values: assignment copies, and copies are independent.
- `mutating` marks methods that change `self`.

<a id="lesson-10"></a>
### Lesson 10 — Classes and reference semantics

**Goal:** use classes when you need identity, shared state or inheritance, and know how they differ from structs.

#### Declaring a class

```swift
class Animal {
    let name: String
    init(name: String) { self.name = name }
    func speak() -> String { "..." }
}

final class Dog: Animal {
    override func speak() -> String { "Woof" }
}

let pet: Animal = Dog(name: "Rex")
print(pet.speak())        // "Woof": dynamic dispatch picks the override
```

Classes need an explicit `init` (no memberwise initializer), support single inheritance, and mark overrides with `override`. `final` forbids subclassing, which also lets the compiler call methods directly.

#### Reference semantics

Assigning a class instance copies the **reference**; both names refer to the same object:

```swift
final class Counter { var value = 0 }
let a = Counter()
let b = a
b.value += 1
print(a.value)       // 1
print(a === b)       // true: identity comparison
```

Note that `a` is a `let` and the object was still changed: `let` fixes the reference, not the object.

#### Struct or class?

| Choose a struct when… | Choose a class when… |
|---|---|
| The thing is data: a point, a date, a setting | The thing has identity: a connection, a window, a shared cache |
| Copies should be independent | Everyone must see the same changes |
| You want thread safety from immutability | You need inheritance or Objective-C interop |

Start with a struct. Reach for a class (or an actor, lesson 18) when you can name the reason.

#### Initialization in classes

A subclass must initialize its own properties before calling `super.init`, and only then may it use `self`:

```swift
class Vehicle {
    var wheels: Int
    init(wheels: Int) { self.wheels = wheels }
    convenience init() { self.init(wheels: 4) }
}

class Bike: Vehicle {
    var hasBell: Bool
    init(hasBell: Bool) {
        self.hasBell = hasBell        // 1. own properties
        super.init(wheels: 2)         // 2. then the superclass
        print("built a bike")         // 3. then self is fully usable
    }
}
```

A `deinit` runs when the last reference to an instance goes away; lesson 16 explains when that is.

#### Try it

1. Write a class `Account` with a balance and pass the same instance to two functions that each deposit money. Print the final balance.
2. Change `Account` to a struct and repeat. Explain the difference in one sentence.
3. Add a `deinit` that prints a message, and create an instance inside a `do { }` block to watch when it runs.

#### Recap

- Classes are reference types: assignment shares one object.
- They support inheritance, `override`, `final` and `deinit`.
- `===` compares identity; `let` fixes the reference, not the object.
- Prefer structs; use classes for identity and shared mutable state.

<a id="lesson-11"></a>
### Lesson 11 — Enums and pattern matching

**Goal:** model choices with enums, attach data to cases, and take them apart with `switch` and `if case`.

#### Simple enums

```swift
enum Direction: CaseIterable {
    case north, south, east, west

    var opposite: Direction {
        switch self {
        case .north: .south
        case .south: .north
        case .east:  .west
        case .west:  .east
        }
    }
}

let heading = Direction.north
print(heading.opposite)              // south
print(Direction.allCases.count)      // 4
```

Once the type is known you can write `.north` without the type name.

#### Raw values

```swift
enum Planet: Int { case mercury = 1, venus, earth }      // venus = 2, earth = 3
enum Status: String { case active, archived }            // raw values "active", "archived"

let earth = Planet(rawValue: 3)      // Planet?: the raw value might not match a case
print(Status.active.rawValue)
```

#### Associated values

Each case can carry its own data, which makes enums one of Swift's most powerful tools:

```swift
enum Shape {
    case circle(radius: Double)
    case rectangle(width: Double, height: Double)
    case triangle(base: Double, height: Double)
}

func area(of shape: Shape) -> Double {
    switch shape {
    case .circle(let r):              Double.pi * r * r
    case let .rectangle(w, h):        w * h
    case .triangle(let b, let h):     0.5 * b * h
    }
}
```

The `switch` must handle every case. When you add a case later, the compiler lists every `switch` you need to update.

#### `if case` and `for case`

```swift
let shapes: [Shape] = [.circle(radius: 1), .rectangle(width: 2, height: 3)]
for case .circle(let r) in shapes { print("circle of radius \(r)") }

if case .rectangle(let w, _) = shapes[1], w > 1 {
    print("a wide rectangle")
}
```

#### Modelling state

Enums make invalid states impossible to represent:

```swift
enum LoadState {
    case idle
    case loading
    case loaded([String])
    case failed(message: String)
}
```

A struct with `isLoading: Bool`, `items: [String]?` and `error: String?` allows nonsense combinations such as loading *and* failed; the enum doesn't.

#### Try it

1. Write an enum `Coin` with raw values in cents and compute the total of `[Coin]`.
2. Model a traffic light with an enum and a `mutating func next()`.
3. Write `enum Expression { case number(Int); indirect case add(Expression, Expression); indirect case multiply(Expression, Expression) }` and an `evaluate` function.

#### Recap

- Enums list a fixed set of cases; switches over them must be exhaustive.
- Raw values map cases to numbers or strings; `init(rawValue:)` is failable.
- Associated values attach different data to each case.
- Use enums to make invalid states unrepresentable.

<a id="lesson-12"></a>
### Lesson 12 — Error handling

**Goal:** report failures with `throws`, handle them with `do`/`catch`, and choose between errors, optionals and traps.

#### Throwing and catching

```swift
enum WithdrawalError: Error {
    case insufficientFunds(needed: Int)
    case accountFrozen
}

struct Account {
    var balance: Int
    var isFrozen = false

    mutating func withdraw(_ amount: Int) throws {
        guard !isFrozen else { throw WithdrawalError.accountFrozen }
        guard amount <= balance else {
            throw WithdrawalError.insufficientFunds(needed: amount - balance)
        }
        balance -= amount
    }
}

var account = Account(balance: 50)
do {
    try account.withdraw(80)
} catch WithdrawalError.insufficientFunds(let needed) {
    print("You need \(needed) more")
} catch {
    print("Failed: \(error)")       // `error` is bound automatically
}
```

Any type that conforms to `Error` can be thrown; enums are the usual choice. Every call that can throw is marked with `try`, so you can see the exits from a function by reading it.

#### `try?`, `try!` and propagation

```swift
func loadConfig() throws -> String { "…" }

func start() throws {
    let config = try loadConfig()     // propagates the error to start's caller
    print(config)
}

let maybe = try? loadConfig()         // String?: nil on error
let surely = try! loadConfig()        // traps on error: only when failure is a bug
```

#### Typed throws

Since Swift 6 a function can say exactly which error it throws:

```swift
enum ParseError: Error { case empty, notANumber(String) }

func parseAge(_ text: String) throws(ParseError) -> Int {
    guard !text.isEmpty else { throw .empty }
    guard let age = Int(text) else { throw .notANumber(text) }
    return age
}

do throws(ParseError) {
    let age = try parseAge("x")
    print(age)
} catch {
    // `do throws(ParseError)` makes `error` a ParseError, so this switch is exhaustive.
    switch error {
    case .empty: print("empty")
    case .notANumber(let t): print("not a number: \(t)")
    }
}
```

Use typed throws inside a module where the set of errors is closed; plain `throws` is better for public APIs that may grow new errors.

#### `defer`

`defer` runs a block when the scope exits, however it exits, which keeps clean-up next to set-up:

```swift
func process() throws {
    print("open")
    defer { print("close") }      // runs after the throw too
    throw WithdrawalError.accountFrozen
}
```

#### Errors, optionals or traps?

| Situation | Use |
|---|---|
| The caller needs to know *why* it failed and might recover | `throws` |
| There is one obvious failure, and "no value" says it all | Return an optional |
| The failure means a bug in the program | `precondition`, `fatalError` (trap) |

#### Try it

1. Write `func divide(_ a: Int, by b: Int) throws -> Int` that throws on division by zero, and call it with `do`/`catch`, `try?` and from another throwing function.
2. Convert it to typed throws and make the catch exhaustive without a default.
3. Add a `defer` that prints "done" and confirm it runs on both the success and the error path.

#### Recap

- Conform a type to `Error`, `throw` it, and mark throwing calls with `try`.
- `do`/`catch` handles errors; `try?` turns them into `nil`; `try!` traps.
- `throws(MyError)` gives exhaustive catches inside a module.
- `defer` runs clean-up when the scope exits.

## Part IV — Abstraction

<a id="lesson-13"></a>
### Lesson 13 — Protocols

**Goal:** describe capabilities with protocols, conform types to them, and use the standard ones: `Equatable`, `Hashable`, `Comparable`, `Codable`.

#### Declaring and adopting a protocol

```swift
protocol Shape {
    var name: String { get }
    func area() -> Double
}

struct Square: Shape {
    var side: Double
    var name: String { "square" }
    func area() -> Double { side * side }
}

struct Circle: Shape {
    var radius: Double
    let name = "circle"
    func area() -> Double { .pi * radius * radius }
}
```

A protocol lists requirements: properties (with `{ get }` or `{ get set }`), methods, initializers. Structs, enums, classes and actors can all conform, and a type can conform to many protocols.

#### Using protocols as types

```swift
let shapes: [any Shape] = [Square(side: 2), Circle(radius: 1)]
for shape in shapes { print(shape.name, shape.area()) }

func printArea(of shape: some Shape) { print(shape.area()) }
```

`any Shape` is a box that can hold *any* conforming value, so different shapes fit in one array. `some Shape` means "one specific conforming type, chosen by the caller", which the compiler can specialize and optimize. Use `some` by default and `any` when you need to mix types. Lesson 15 explains why.

#### Standard protocols the compiler writes for you

```swift
struct User: Hashable, Codable, Comparable {
    var id: Int
    var name: String
    static func < (a: User, b: User) -> Bool { a.name < b.name }
}

let ada = User(id: 1, name: "Ada")
ada == User(id: 1, name: "Ada")     // Equatable, synthesized
let set: Set<User> = [ada]          // Hashable, synthesized
let sortedUsers = [ada].sorted()    // Comparable: we wrote <
```

If all stored properties are `Equatable` or `Hashable`, declaring the conformance is enough. `Codable` works the same way for JSON:

```swift
import Foundation

let data = try JSONEncoder().encode(ada)
print(String(decoding: data, as: UTF8.self))      // {"id":1,"name":"Ada"}
let decoded = try JSONDecoder().decode(User.self, from: data)
```

#### `CustomStringConvertible`

```swift
extension User: CustomStringConvertible {
    var description: String { "\(name) (#\(id))" }
}
print(ada)       // Ada (#1)
```

#### Try it

1. Write a protocol `Describable` with `func describe() -> String` and conform a struct and an enum to it.
2. Make a `Card` struct with `rank` and `suit` enums `Hashable`, and count distinct cards in an array with a `Set`.
3. Encode an array of `User` to JSON, print it, and decode it back.

#### Recap

- Protocols declare requirements; any kind of type can conform, many times over.
- `some P` is one hidden concrete type; `any P` is a box for any conforming type.
- `Equatable`, `Hashable` and `Codable` are synthesized when the stored properties conform.
- `CustomStringConvertible` controls how a value prints.

<a id="lesson-14"></a>
### Lesson 14 — Extensions and protocol extensions

**Goal:** add functionality to existing types with extensions and share behaviour through protocol extensions.

#### Extending any type

You can add methods, computed properties, initializers, nested types and protocol conformances to any type, including ones you didn't write:

```swift
extension Int {
    var isEven: Bool { isMultiple(of: 2) }
    func times(_ action: () -> Void) {
        for _ in 0..<self { action() }
    }
}

4.isEven              // true
3.times { print("hi") }

extension String {
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
}
```

Extensions can't add stored properties. They are also the usual way to organize a type: one extension per protocol conformance.

```swift
struct Temperature { var celsius: Double }

extension Temperature: CustomStringConvertible {
    var description: String { "\(celsius)°C" }
}
```

#### Protocol extensions: default implementations

An extension on a protocol gives every conforming type an implementation:

```swift
protocol Greeter {
    var name: String { get }
    func greet() -> String
}

extension Greeter {
    func greet() -> String { "Hello, \(name)!" }     // default
}

struct English: Greeter { let name: String }
struct Pirate: Greeter {
    let name: String
    func greet() -> String { "Ahoy, \(name)!" }      // customizes the default
}
```

This is how the standard library gives every `Collection` hundreds of methods (`map`, `filter`, `first(where:)`, …) from a handful of requirements.

#### Constrained extensions

```swift
extension Array where Element: Numeric {
    func total() -> Element { reduce(0, +) }
}

[1, 2, 3].total()          // 6
[1.5, 2.5].total()         // 4.0
// ["a"].total()           // error: String isn't Numeric
```

#### The dispatch trap

A method that appears **only** in a protocol extension (not in the protocol's requirements) is chosen by the static type, not the dynamic one:

```swift
protocol Animal {}
extension Animal { func sound() -> String { "..." } }
struct Cat: Animal { func sound() -> String { "Meow" } }

let cat = Cat()
print(cat.sound())               // Meow
let animal: any Animal = cat
print(animal.sound())            // ... — the extension's version!
```

If conforming types should be able to customize a method, declare it in the protocol.

#### Try it

1. Add `func chunked(into size: Int) -> [[Element]]` to `Array` in an extension.
2. Write a protocol `Named` with a `name` requirement, and give it a default `var initials: String` in a protocol extension.
3. Reproduce the dispatch trap above, then fix it by adding `sound()` to the protocol.

#### Recap

- Extensions add methods, computed properties, initializers and conformances to any type.
- Protocol extensions provide default implementations to all conformers.
- `where` clauses limit an extension to types that meet constraints.
- Only protocol requirements are dynamically dispatched.

<a id="lesson-15"></a>
### Lesson 15 — Generics

**Goal:** write functions and types that work for many types, with constraints, and understand `some` versus `any`.

#### Generic functions

```swift
func largest<T: Comparable>(_ items: [T]) -> T? {
    guard var best = items.first else { return nil }
    for item in items where item > best { best = item }
    return best
}

largest([3, 9, 2])            // 9
largest(["pear", "apple"])    // "pear"
```

`T` is a type parameter; `T: Comparable` is a **constraint** that lets the body use `>`. The compiler checks the generic code once and can specialize it for each concrete type, so in optimized builds generics usually cost nothing at run time. Specialization isn't guaranteed: across module boundaries it needs `@inlinable` or cross-module optimization, and unspecialized code passes type information at run time.

#### Generic types

```swift
struct Stack<Element> {
    private var items: [Element] = []
    mutating func push(_ item: Element) { items.append(item) }
    mutating func pop() -> Element? { items.popLast() }
    var top: Element? { items.last }
}

var stack = Stack<String>()
stack.push("a")
stack.push("b")
stack.pop()        // "b"
```

`Array<Element>`, `Dictionary<Key, Value>` and `Optional<Wrapped>` are all generic types written this way.

#### `where` clauses and associated types

Protocols can have **associated types**, placeholders that each conformer fills in:

```swift
protocol Container {
    associatedtype Item
    var count: Int { get }
    subscript(i: Int) -> Item { get }
}

func allEqual<C1: Container, C2: Container>(_ a: C1, _ b: C2) -> Bool
    where C1.Item == C2.Item, C1.Item: Equatable {
    guard a.count == b.count else { return false }
    for i in 0..<a.count where a[i] != b[i] { return false }
    return true
}
```

#### `some` and `any`, again

```swift
func makeShape() -> some Shape { Square(side: 2) }   // one concrete type, hidden from the caller
var mixed: [any Shape] = [Square(side: 1), Circle(radius: 2)]
```

| | `some Shape` | `any Shape` |
|---|---|---|
| What it is | One specific type the compiler knows | A box holding any conforming value |
| Can change at run time | No | Yes |
| Cost | Static dispatch, no box | Dynamic dispatch, may allocate |
| Use it for | Parameters and return types by default | Heterogeneous collections and stored properties |

`func f(_ s: some Shape)` is shorthand for `func f<S: Shape>(_ s: S)`.

#### Try it

1. Write a generic `Queue<Element>` with `enqueue`, `dequeue` and `isEmpty`.
2. Write `func countMatches<T: Equatable>(_ items: [T], _ target: T) -> Int`.
3. Write an extension on `Stack` that adds `func peekAll() -> [Element]` only when `Element: CustomStringConvertible`, returning items in pop order.

#### Recap

- Type parameters (`<T>`) with constraints (`T: Comparable`) make code reusable and type-safe.
- Generic types work like `Array<Element>`.
- Associated types let protocols describe generic containers.
- `some` is a hidden concrete type; `any` is a dynamic box. Prefer `some`.

<a id="lesson-16"></a>
### Lesson 16 — Memory management with ARC

**Goal:** understand automatic reference counting, recognize retain cycles, and break them with `weak`, `unowned` and capture lists.

#### How ARC works

Swift frees class instances with **automatic reference counting**: each strong reference to an object adds one to its count, and when the count drops to zero the object's `deinit` runs and its memory is freed, immediately and deterministically. There is no garbage collector and no pause.

```swift
final class Session {
    let user: String
    init(user: String) { self.user = user; print("start \(user)") }
    deinit { print("end \(user)") }
}

do {
    let s = Session(user: "ada")     // count 1
    let t = s                        // count 2
    _ = t
}                                    // both references gone: "end ada"
```

Structs and enums aren't reference counted themselves, but any class references they contain are.

#### Retain cycles

Two objects that hold strong references to each other never reach a count of zero, so they leak:

```swift
final class Person {
    var apartment: Apartment?
    deinit { print("person freed") }
}
final class Apartment {
    weak var tenant: Person?         // weak breaks the cycle
    deinit { print("apartment freed") }
}
```

A `weak` reference doesn't add to the count and becomes `nil` automatically when the object is freed, so it must be optional. It is usually a `var`; since Swift 6.3 it can also be a `weak let` that is never reassigned. An `unowned` reference also doesn't add to the count but is non-optional; using it after the object is freed crashes. Use `unowned` only when the other object is guaranteed to outlive the reference.

#### Closures and `self`

The most common cycle: an object stores a closure that captures the object.

```swift
final class Downloader {
    var onFinish: (() -> Void)?
    var count = 0

    func start() {
        onFinish = { [weak self] in        // capture list
            guard let self else { return }
            self.count += 1
        }
    }
    deinit { print("downloader freed") }
}
```

Without `[weak self]` the downloader owns the closure and the closure owns the downloader. Non-escaping closures (lesson 08) can't create cycles, so they don't need a capture list.

#### Checking for leaks

Put a `print` in `deinit` and make sure it runs when you expect. On Apple platforms Xcode's Memory Graph Debugger and the Leaks instrument show cycles visually.

#### Try it

1. Create the `Person`/`Apartment` pair with both references strong, link them, and confirm neither `deinit` runs. Then make one `weak`.
2. Reproduce the `Downloader` cycle without `[weak self]` and watch `deinit` not run.
3. Write a parent/child tree where children point to their parent with `unowned`, and explain why that's safe there.

#### Recap

- ARC frees an object when its last strong reference disappears; `deinit` runs immediately.
- Strong reference cycles leak; break them with `weak` (optional, auto-nil) or `unowned` (non-optional, must outlive).
- Escaping closures capturing `self` are the usual source of cycles: use `[weak self]`.
- Verify with `deinit` logging or the memory graph.

## Part V — Building real programs

<a id="lesson-17"></a>
### Lesson 17 — async and await

**Goal:** write and call asynchronous functions, run work concurrently with `async let` and task groups, and handle cancellation.

#### Asynchronous functions

An `async` function can **suspend**: pause while it waits for something (a network reply, a timer, a file) and let the thread do other work in the meantime. Every call to one is marked `await`, so suspension points are visible.

```swift
func fetchScore(for player: String) async -> Int {
    try? await Task.sleep(for: .milliseconds(200))     // stands in for a network call
    return player.count * 10
}

@main
struct App {
    static func main() async {
        let score = await fetchScore(for: "ada")
        print(score)
    }
}
```

`@main` with `static func main() async` gives a package an asynchronous entry point. Put it in a file with any name except `main.swift`, which is already an entry point; top-level code in `main.swift` can use `await` directly instead.

#### Running work concurrently

`await` one call at a time and the calls run one after another. `async let` starts them together:

```swift
async let a = fetchScore(for: "ada")
async let b = fetchScore(for: "grace")
let total = await a + b          // both ran concurrently: ~200 ms, not ~400 ms
```

For a dynamic number of tasks, use a task group:

```swift
func totalScore(for players: [String]) async -> Int {
    await withTaskGroup(of: Int.self) { group in
        for player in players {
            group.addTask { await fetchScore(for: player) }
        }
        var sum = 0
        for await score in group { sum += score }
        return sum
    }
}
```

`async let` and task groups are **structured**: child tasks can't outlive the scope that created them, and if the scope exits early they are cancelled.

#### Tasks and cancellation

`Task { }` starts new asynchronous work from synchronous code; you can keep the task to wait for it or cancel it:

```swift
let task = Task {
    for i in 1...10 {
        try Task.checkCancellation()          // throws CancellationError if cancelled
        print("step \(i)")
        try await Task.sleep(for: .milliseconds(100))
    }
}
try await Task.sleep(for: .milliseconds(250))
task.cancel()
```

Cancellation is **cooperative**: it sets a flag that your code (and system APIs such as `Task.sleep` and `URLSession`) check. Code that never checks keeps running.

#### Errors in async code

`async` and `throws` combine: `func load() async throws -> Data`, called with `try await load()`.

#### Try it

1. Write `func slowSquare(_ n: Int) async -> Int` that sleeps 100 ms. Compute the squares of 1 to 5 sequentially, then with a task group, and time both with `ContinuousClock().measure { }`.
2. Make the task group version return the results in the original order. (Hint: return `(index, value)` pairs.)
3. Start a long-running `Task`, cancel it after 300 ms, and print whether `Task.isCancelled` was seen.

#### Recap

- `async` functions can suspend; `await` marks each point where they might.
- `async let` and task groups run work concurrently within a scope.
- `Task { }` starts work from synchronous code; it can be cancelled.
- Cancellation is cooperative: check `Task.isCancelled` or call `Task.checkCancellation()`.

<a id="lesson-18"></a>
### Lesson 18 — Actors and Sendable

**Goal:** protect shared mutable state with actors, know what `Sendable` means, and use `@MainActor` for UI code.

#### The problem: data races

Two tasks that change the same variable at the same time can corrupt it. In the Swift 6 language mode the compiler rejects code that could do that.

#### Actors

An **actor** is a reference type that protects its state: only one task at a time runs code inside it, and code outside must `await` to get in.

```swift
actor BankAccount {
    private(set) var balance = 0

    func deposit(_ amount: Int) { balance += amount }      // inside: synchronous

    func withdraw(_ amount: Int) -> Bool {
        guard amount <= balance else { return false }
        balance -= amount
        return true
    }
}

let account = BankAccount()
await withTaskGroup(of: Void.self) { group in
    for _ in 0..<1000 {
        group.addTask { await account.deposit(1) }
    }
}
print(await account.balance)      // always 1000
```

#### Reentrancy

While an actor method is suspended at an `await`, other calls can run on the actor. Never assume state is unchanged across an `await` inside an actor:

```swift
actor Cache {
    private var values: [String: Int] = [:]
    func value(for key: String) async -> Int {
        if let cached = values[key] { return cached }
        let fresh = await expensiveLoad(key)      // other calls may run here
        values[key] = fresh                       // may overwrite a value another call stored
        return fresh
    }
    private func expensiveLoad(_ key: String) async -> Int { key.count }
}
```

#### `Sendable`

A type is `Sendable` when its values are safe to pass between concurrent code. Structs and enums made of `Sendable` parts are inferred to be `Sendable`; actors always are; classes only when they are `final` with immutable, `Sendable` properties (or protect their state with a lock such as `Mutex`).

```swift
struct Order: Sendable { let id: Int; let items: [String] }   // fine
final class Settings: Sendable { let theme: String; init(theme: String) { self.theme = theme } }
```

When you pass a non-`Sendable` value into a task or an actor, the compiler reports an error that names the value and where it crosses over.

#### `@MainActor`

The main actor is the main thread. Mark UI-facing types with it so their state is only touched there:

```swift
@MainActor
final class ScoreViewModel {
    var score = 0
    func refresh() async {
        score = await fetchScore(for: "ada")      // fetch elsewhere, update on main
    }
}
```

App targets created by Xcode 26 and later turn on two build settings. **Default Actor Isolation = MainActor** makes code main-actor isolated by default, so most of your app code is already on the main actor. **Approachable Concurrency** turns on related upcoming features, such as async functions staying on the caller's actor. You opt *out* for background work with `@concurrent` or `nonisolated`.

#### Try it

1. Write an actor `Counter` with `increment()` and `value`, and increment it from 100 tasks.
2. Add an `async` method to the actor that awaits between reading and writing the count. Show the lost update, then fix it by doing the read and write in one synchronous stretch.
3. Try to capture a non-`final` class with a `var` property in `Task.detached { }` and read the compiler's diagnostic.

#### Recap

- Actors serialize access to their state; outside calls are `await`ed.
- Actors are reentrant at `await`: re-check state after suspending.
- `Sendable` marks values safe to share across concurrent code; the compiler checks it.
- `@MainActor` keeps UI state on the main thread.

<a id="lesson-19"></a>
### Lesson 19 — Packages and testing

**Goal:** split a package into a library and an executable, add a dependency, and write tests with Swift Testing.

#### Package layout

```text
TodoKit/
├── Package.swift
├── Sources/
│   ├── TodoCore/          ← library: the logic, tested
│   │   └── TodoList.swift
│   └── todo/              ← executable: a thin command-line front end
│       └── main.swift
└── Tests/
    └── TodoCoreTests/
        └── TodoListTests.swift
```

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TodoKit",
    platforms: [.macOS(.v15)],
    products: [
        .executable(name: "todo", targets: ["todo"]),
    ],
    targets: [
        .target(name: "TodoCore"),
        .executableTarget(name: "todo", dependencies: ["TodoCore"]),
        .testTarget(name: "TodoCoreTests", dependencies: ["TodoCore"]),
    ]
)
```

Code in `TodoCore` is `internal` by default; mark what the executable uses as `public`. Tests can reach internal code with `@testable import TodoCore`.

#### Dependencies

```bash
swift package add-dependency https://github.com/apple/swift-argument-parser --from 1.5.0
```

Then add `.product(name: "ArgumentParser", package: "swift-argument-parser")` to the target's `dependencies`. SwiftPM records exact versions in `Package.resolved`; commit it for executables.

#### Swift Testing

```swift
import Testing
@testable import TodoCore

@Suite struct TodoListTests {
    @Test func addingAnItemIncreasesTheCount() {
        var list = TodoList()
        list.add("Buy milk")
        #expect(list.items.count == 1)
    }

    @Test func completingAnUnknownItemThrows() {
        var list = TodoList()
        #expect(throws: TodoError.notFound(42)) {
            try list.complete(id: 42)
        }
    }

    @Test(arguments: ["", "   "])
    func blankTitlesAreRejected(_ title: String) {
        var list = TodoList()
        list.add(title)
        #expect(list.items.isEmpty)
    }
}
```

`@Test` marks a test function, `#expect` records a failure with the values involved and keeps going, and `try #require(…)` stops the test when a precondition fails. `arguments:` runs one test per input. Run them with `swift test`, or one test with `swift test --filter blankTitlesAreRejected`.

#### Try it

1. Create the `TodoKit` layout above with `swift package init --type executable` and move the logic into a library target.
2. Write a parameterized test for a function that classifies numbers as negative, zero or positive.
3. Write a test for an `async` function: mark the test `async` and `await` inside it.

#### Recap

- Put logic in a library target and keep the executable thin.
- Declare dependencies in `Package.swift`; `Package.resolved` pins versions.
- Swift Testing: `@Test`, `#expect`, `#require`, `@Suite`, `arguments:`.
- `swift test --filter` runs a subset.

<a id="lesson-20"></a>
### Lesson 20 — Project: a to-do list tool

**Goal:** combine the course into one program: a tested command-line to-do list that saves to JSON.

#### The library

```swift
// Sources/TodoCore/TodoList.swift
import Foundation

public struct TodoItem: Codable, Identifiable, Equatable, Sendable {
    public let id: Int
    public var title: String
    public var isDone = false
}

public enum TodoError: Error, Equatable {
    case notFound(Int)
}

public struct TodoList: Codable, Sendable {
    public private(set) var items: [TodoItem] = []
    private var nextID = 1

    public init() {}

    public mutating func add(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        items.append(TodoItem(id: nextID, title: trimmed))
        nextID += 1
    }

    public mutating func complete(id: Int) throws(TodoError) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { throw .notFound(id) }
        items[index].isDone = true
    }

    public var pending: [TodoItem] { items.filter { !$0.isDone } }
}

public struct TodoStore: Sendable {
    let url: URL
    public init(url: URL) { self.url = url }

    public func load() throws -> TodoList {
        guard FileManager.default.fileExists(atPath: url.path) else { return TodoList() }
        return try JSONDecoder().decode(TodoList.self, from: Data(contentsOf: url))
    }

    public func save(_ list: TodoList) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(list).write(to: url, options: .atomic)
    }
}
```

#### The command line

```swift
// Sources/todo/main.swift
import Foundation
import TodoCore

let store = TodoStore(url: URL(fileURLWithPath: "todo.json"))
var list = try store.load()
let arguments = Array(CommandLine.arguments.dropFirst())

switch arguments.first {
case "add":
    list.add(arguments.dropFirst().joined(separator: " "))
    try store.save(list)
case "done":
    guard let text = arguments.dropFirst().first, let id = Int(text) else {
        print("usage: todo done <id>")
        exit(1)
    }
    do {
        try list.complete(id: id)
        try store.save(list)
    } catch {
        print("No item with id \(id)")
        exit(1)
    }
case "list", nil:
    for item in list.items {
        print("\(item.isDone ? "✓" : " ") \(item.id). \(item.title)")
    }
default:
    print("usage: todo [add <title> | done <id> | list]")
}
```

```bash
swift run todo add Buy milk
swift run todo add Write tests
swift run todo done 1
swift run todo list
```

#### Test it

```swift
// Tests/TodoCoreTests/TodoListTests.swift
import Foundation
import Testing
@testable import TodoCore

@Test func roundTripsThroughJSON() throws {
    var list = TodoList()
    list.add("one")
    list.add("two")
    try list.complete(id: 1)
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    let store = TodoStore(url: url)
    try store.save(list)
    let loaded = try store.load()
    #expect(loaded.items == list.items)
    #expect(loaded.pending.map(\.title) == ["two"])
}
```

#### Extend it

1. Replace the hand-written argument handling with `swift-argument-parser` (`ParsableCommand` with `add`, `done` and `list` subcommands).
2. Add due dates (`Date?`) and a `list --overdue` option; test the filter with fixed dates.
3. Put the store behind an `actor` and save in the background with `Task`.

#### Where to go next

- The **Cheat Sheet** for quick lookups while you code.
- The **Interview** track to practise explaining these ideas out loud.
- The **Deep Dive** for what Swift compiles to: memory layout, ARC, ownership, systems programming, graphics, SwiftUI and RealityKit.

#### Recap

- Model data with value types and `Codable`; persist with `JSONEncoder` and atomic writes.
- Keep logic in a tested library and the executable thin.
- Typed throws make error handling exhaustive where the errors are known.
- You now know enough Swift to read most real-world code; the other tracks take you deeper.

## References

- [The Swift Programming Language](https://docs.swift.org/swift-book/) ("the book"): the official guide and language reference.
- [Swift.org: Getting Started](https://www.swift.org/getting-started/): installing the toolchain and first projects on every platform.
- [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/): naming and argument labels.
- [Swift Package Manager documentation](https://docs.swift.org/swiftpm/documentation/packagemanagerdocs/).
- [Swift Testing documentation](https://developer.apple.com/documentation/testing).
- [Migrating to Swift 6](https://www.swift.org/migration/documentation/migrationguide/): data-race safety and the Swift 6 language mode.
- [Swift Evolution](https://www.swift.org/swift-evolution/): proposals behind every language change.
