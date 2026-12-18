# Swift Placement Quiz

Questions for the course planner's placement quiz. The quiz asks one or two questions per area and uses the answers to decide which lessons a course needs. Each `###` heading is a question ID; the line under it gives the level (1 basic, 2 working, 3 advanced) and the units the question checks. The checked option (`- [x]`) is the answer. A question without options is a short answer: the text after **Model answer** is shown once you've answered, and you grade yourself. Every printed output was produced by running the code as a Swift 6 script on a 64-bit Mac.

## Areas

- intro Part I: core
- intro Part II: core
- intro Part III: core
- intro Part IV: core, systems
- intro Part V: core, backend
- deepDive Phase I: systems
- deepDive Phase II: systems
- deepDive Phase III: systems, backend
- deepDive Phase IV: systems

## Questions

### p1-1a
Level 1 · intro/lesson-02

What happens with this code?

```swift
let x = 5
x = 6
print(x)
```

- [ ] It prints `6`
- [ ] It prints `5`
- [x] It doesn't compile
- [ ] It crashes at runtime

`let` declares a constant. Use `var` for a value that changes.

### p1-1b
Level 1 · intro/lesson-02

What does this print?

```swift
let n = 7 / 2
print(n)
```

- [ ] `3.5`
- [x] `3`
- [ ] `4`
- [ ] It doesn't compile

Both literals are integers, so `n` is an `Int` and the division truncates. `7.0 / 2` would give `3.5`.

### p1-2a
Level 2 · intro/lesson-03

What does this print?

```swift
let score = 85
switch score {
case 90...:
    print("A")
case 80..<90:
    print("B")
default:
    print("C")
}
```

- [ ] `A`
- [x] `B`
- [ ] `B` then `C`
- [ ] It doesn't compile: the switch isn't exhaustive

Swift's `switch` matches ranges and doesn't fall through, so only the first matching case runs. `default` makes it exhaustive.

### p1-2b
Level 2 · intro/lesson-04

Given `func greet(_ name: String, from city: String) -> String`, which call compiles?

- [ ] `greet(name: "Ada", city: "London")`
- [x] `greet("Ada", from: "London")`
- [ ] `greet("Ada", "London")`
- [ ] `greet(_: "Ada", from: "London")`

`_` removes the first argument's label; `from` is the second argument's label (its parameter name inside the function is `city`).

### p1-3a
Level 3 · intro/lesson-04

What does this print?

```swift
func double(_ x: inout Int) {
    x *= 2
}

var n = 3
double(&n)
double(&n)
print(n)
```

- [ ] `3`
- [ ] `6`
- [x] `12`
- [ ] It doesn't compile

`inout` passes the variable so the function can change it (copy-in, copy-out), and `&` marks that at the call site.

### p1-3b
Level 3 · intro/lesson-02

What does this print?

```swift
let x: UInt8 = 255
let y = x &+ 1
print(y)
```

- [ ] `256`
- [x] `0`
- [ ] It crashes with an overflow
- [ ] `255`

`&+` is the wrapping addition operator. Plain `x + 1` would trap at runtime, because Swift checks arithmetic for overflow in every build.

### p2-1a
Level 1 · intro/lesson-05

What does this print?

```swift
let nickname: String? = nil
print(nickname ?? "none")
```

- [ ] `nil`
- [x] `none`
- [ ] `Optional(nil)`
- [ ] It crashes

`??` (nil-coalescing) unwraps the optional, or uses the value on its right when it's `nil`.

### p2-1b
Level 1 · intro/lesson-07

What does this print?

```swift
var numbers = [3, 1, 2]
numbers.append(4)
print(numbers.sorted(), numbers.count)
```

- [x] `[1, 2, 3, 4] 4`
- [ ] `[3, 1, 2, 4] 4`
- [ ] `[1, 2, 3, 4] 3`
- [ ] It doesn't compile

`sorted()` returns a new sorted array and leaves `numbers` as it was; `sort()` would sort in place.

### p2-2a
Level 2 · intro/lesson-05

What does this print?

```swift
struct Person {
    var nickname: String?
}

let person: Person? = Person(nickname: "Ada")
print(person?.nickname?.count ?? 0)
```

- [ ] `Optional(3)`
- [x] `3`
- [ ] `0`
- [ ] It doesn't compile

Optional chaining stops at the first `nil` and makes the whole result optional; `?? 0` unwraps it. Both links have values here.

### p2-2b
Level 2 · intro/lesson-08

What does this print?

```swift
let words = ["a", "bb", "ccc"]
print(words.map { $0.count }.reduce(0, +))
```

- [ ] `3`
- [x] `6`
- [ ] `["1", "2", "3"]`
- [ ] It doesn't compile

`map` turns the words into their lengths (1, 2, 3) with a trailing closure, and `reduce(0, +)` adds them up.

### p2-3a
Level 3 · intro/lesson-06

What does this print?

```swift
let word = "café"
print(word.count, word.utf8.count)
```

- [ ] `4 4`
- [x] `4 5`
- [ ] `5 5`
- [ ] `5 4`

`count` counts characters (grapheme clusters). `é` is one character but two bytes in UTF-8.

### p2-3b
Level 3 · intro/lesson-06

Why can't you write `word[2]` to get the third character of a Swift `String`, and how do you get it instead?

**Model answer**

A `Character` is an extended grapheme cluster, which can be several Unicode scalars and a varying number of bytes, so finding the nth character means walking the string from the start: it isn't constant time. Swift doesn't hide that cost behind integer subscripts. Strings are indexed with `String.Index`: `word[word.index(word.startIndex, offsetBy: 2)]`. For repeated access, convert once with `Array(word)`, or work with views such as `word.utf8` when bytes are what you need.

### p3-1a
Level 1 · intro/lesson-09

What does this print?

```swift
struct Point {
    var x = 1
}

let a = Point()
var b = a
b.x = 2
print(a.x)
```

- [x] `1`
- [ ] `2`
- [ ] It doesn't compile
- [ ] `0`

Structs are value types: `var b = a` makes an independent copy.

### p3-1b
Level 1 · intro/lesson-10

What does this print?

```swift
final class Counter {
    var value = 1
}

let a = Counter()
let b = a
b.value = 2
print(a.value)
```

- [ ] `1`
- [x] `2`
- [ ] It doesn't compile: `b` is a `let`
- [ ] `0`

Classes are reference types: `a` and `b` refer to the same object. `let` only stops the reference from changing, not the object's `var` properties.

### p3-2a
Level 2 · intro/lesson-11

What does this print?

```swift
enum Shape {
    case circle(radius: Double)
    case square(side: Double)
}

let shape = Shape.square(side: 3)
switch shape {
case .circle(let radius):
    print(3.14 * radius * radius)
case .square(let side):
    print(side * side)
}
```

- [ ] `3.0`
- [x] `9.0`
- [ ] `9`
- [ ] It doesn't compile: the switch has no `default`

Each case carries its own associated values, bound by the pattern. Covering every case makes the switch exhaustive without `default`.

### p3-2b
Level 2 · intro/lesson-12

What does this print?

```swift
enum ParseError: Error {
    case notANumber
}

func parse(_ text: String) throws -> Int {
    guard let n = Int(text) else { throw ParseError.notANumber }
    return n
}

let a = try? parse("42")
let b = try? parse("x")
print(a as Any, b as Any)
```

- [ ] `42 nil`
- [x] `Optional(42) nil`
- [ ] It crashes on `"x"`
- [ ] `Optional(42) Optional(nil)`

`try?` turns a thrown error into `nil` and a result into an optional.

### p3-3a
Level 3 · intro/lesson-09

What happens with this code?

```swift
struct Counter {
    var count = 0
    mutating func increment() {
        count += 1
    }
}

let counter = Counter()
counter.increment()
print(counter.count)
```

- [ ] It prints `1`
- [ ] It prints `0`
- [x] It doesn't compile
- [ ] It crashes

A `mutating` method changes the struct itself, which isn't allowed on a `let` constant. `var counter` would make it compile and print `1`.

### p3-3b
Level 3 · intro/lesson-12

```swift
func load() throws(LoadError) -> Data { … }

do {
    let data = try load()
} catch {
    // ?
}
```

With Swift 6's typed throws, what's the type of `error` in the `catch` block?

- [ ] `any Error`
- [x] `LoadError`
- [ ] `Error?`
- [ ] `Never`

When every `try` in the `do` block throws the same concrete type, the `catch` gets that type, so you can switch over its cases without casting.

### p4-1a
Level 1 · intro/lesson-13

What does this print?

```swift
protocol Named {
    var name: String { get }
}

struct Dog: Named {
    let name = "Rex"
}

func greet(_ thing: some Named) {
    print("Hi \(thing.name)")
}

greet(Dog())
```

- [x] `Hi Rex`
- [ ] `Hi`
- [ ] It doesn't compile: `name` is a `let`
- [ ] `Hi Dog`

A `let` property satisfies a `{ get }` requirement. `some Named` accepts any type that conforms.

### p4-1b
Level 1 · intro/lesson-14

What does this print?

```swift
extension Int {
    var squared: Int { self * self }
}

print(4.squared)
```

- [ ] `8`
- [x] `16`
- [ ] It doesn't compile: you can't extend `Int`
- [ ] `4`

Extensions add methods and computed properties to any type, including standard library types.

### p4-2a
Level 2 · intro/lesson-15

```swift
func position<T: ???>(of target: T, in items: [T]) -> Int? {
    for (index, item) in items.enumerated() where item == target {
        return index
    }
    return nil
}
```

Which constraint replaces `???` so the function compiles?

- [ ] `AnyObject`
- [x] `Equatable`
- [ ] `CustomStringConvertible`
- [ ] `Sendable`

`==` comes from `Equatable`. (`Hashable` and `Comparable` refine `Equatable`, so they would also work, but they ask for more than the function needs.)

### p4-2b
Level 2 · intro/lesson-16

What does this print?

```swift
final class Box {
    let n: Int
    init(_ n: Int) { self.n = n }
    deinit { print("free \(n)") }
}

do {
    var a: Box? = Box(1)
    let b = a
    a = nil
    print("after nil")
    _ = b
}
print("end")
```

- [ ] `free 1`, `after nil`, `end`
- [x] `after nil`, `free 1`, `end`
- [ ] `after nil`, `end`
- [ ] `after nil`, `end`, `free 1`

Setting `a` to `nil` drops one strong reference, but `b` still holds the object. It's freed once `b`'s last use is behind it, before the `do` block ends.

### p4-3a
Level 3 · intro/lesson-14

What does this print?

```swift
protocol Greeter {
    func hello() -> String
}

extension Greeter {
    func hello() -> String { "default hello" }
    func bye() -> String { "default bye" }
}

struct English: Greeter {
    func hello() -> String { "hello" }
    func bye() -> String { "bye" }
}

let greeter: any Greeter = English()
print(greeter.hello(), greeter.bye())
```

- [ ] `hello bye`
- [x] `hello default bye`
- [ ] `default hello default bye`
- [ ] `default hello bye`

`hello` is a protocol requirement, so the call is dispatched to `English`'s version. `bye` exists only in the extension, so on an `any Greeter` the call is resolved statically to the extension's version.

### p4-3b
Level 3 · intro/lesson-16

A view model stores a closure that uses `self`, and `self` holds the view model. What goes wrong, and what are the fixes?

**Model answer**

The object owns the closure and the closure captures `self` strongly, so they keep each other alive: a reference cycle, and neither is ever freed (a leak; `deinit` never runs). Fixes: capture `self` weakly (`{ [weak self] in self?.update() }`) so the closure doesn't own it; use `[unowned self]` only when the closure can't outlive the object; or break the cycle by hand, for example by setting the stored closure to `nil` when you're done. Closures that aren't stored (non-escaping ones, such as the closure passed to `map`) can't create a cycle.

### p5-1a
Level 1 · intro/lesson-17

`func fetchUser() async -> User` is called from another async function. Which line compiles?

- [ ] `let user = fetchUser()`
- [x] `let user = await fetchUser()`
- [ ] `let user = try fetchUser()`
- [ ] `let user = async fetchUser()`

Calls to async functions are marked with `await`, which shows where the function may suspend. (`try` is only needed when it also `throws`.)

### p5-1b
Level 1 · intro/lesson-19

With the Swift Testing framework, how do you mark a function as a test?

- [ ] Name it starting with `test`
- [x] Put `@Test` before it
- [ ] Subclass `XCTestCase`
- [ ] Add it to `Package.swift`

Swift Testing uses `@Test` functions and `#expect`. Naming methods `test…` in an `XCTestCase` subclass is the older XCTest style.

### p5-2a
Level 2 · intro/lesson-17

What does this print?

```swift
func doubled(_ n: Int) async -> Int {
    n * 2
}

func run() async {
    async let a = doubled(1)
    async let b = doubled(2)
    print(await a + b)
}

await run()
```

- [ ] `3`
- [x] `6`
- [ ] It doesn't compile: `b` needs its own `await`
- [ ] `4`

`async let` starts both child tasks at once. One `await` covers the whole expression, so both results are awaited.

### p5-2b
Level 2 · intro/lesson-18

`actor Bank { var balance = 0; func deposit(_ amount: Int) { balance += amount } }`. How does code outside the actor call `deposit`?

- [ ] `bank.deposit(10)`, like any method
- [x] `await bank.deposit(10)`
- [ ] `bank.balance += 10`
- [ ] `Task.detached { bank.deposit(10) }` is the only way

Calls into an actor from outside its isolation are asynchronous: the actor runs one at a time, so the caller may have to wait. Its state can't be changed directly from outside.

### p5-3a
Level 3 · intro/lesson-18

In Swift 6 language mode, why can't an instance of `class Settings { var theme = "light" }` be passed from one task to another?

- [x] It isn't `Sendable`: a class with mutable state could be changed from two concurrency domains at once, a data race, so the compiler rejects sending it
- [ ] Classes can never be used in tasks
- [ ] Only structs can cross task boundaries, whatever their contents
- [ ] It works; Swift 6 only warns

Make it a `final class` with only `let` properties, protect its state with an actor or a lock (`Mutex`) and mark it `Sendable`, or use a value type. `@unchecked Sendable` turns the check off and makes safety your responsibility.

### p5-3b
Level 3 · intro/lesson-17

Swift's task cancellation is described as cooperative. What does that mean, and how should long-running async code handle it?

**Model answer**

Cancelling a task (or its parent, or the `.task` modifier's view disappearing) only sets a flag; nothing is stopped by force. The task's own code must notice and stop: call `try Task.checkCancellation()`, which throws `CancellationError`, or check `Task.isCancelled` and return early, regularly inside loops and between steps. Many system APIs (such as `Task.sleep` and `URLSession`) check for you and throw when cancelled. Cancellation propagates to child tasks, and `withTaskCancellationHandler` runs cleanup right away, for example to cancel a callback-based operation.

### d1-1
Level 1 · deepDive/week-02

What does Swift's automatic reference counting (ARC) count?

- [x] Strong references to each class instance; the instance is freed when the count drops to zero
- [ ] How many times each function is called
- [ ] Copies of each struct
- [ ] Bytes allocated by the program, freed by a periodic garbage collector

ARC inserts retain and release operations at compile time. There's no tracing collector, so a cycle of strong references is never freed unless you break it.

### d1-2
Level 2 · deepDive/week-01

What does this print on a 64-bit Mac?

```swift
print(MemoryLayout<Int>.size, MemoryLayout<Int?>.size, MemoryLayout<Int?>.stride)
```

- [ ] `8 8 8`
- [x] `8 9 16`
- [ ] `8 16 16`
- [ ] `8 9 9`

Every bit pattern of `Int` is a valid value, so `Optional` needs an extra byte for its tag (size 9). Stride rounds that up to the alignment of 8, which is the spacing in an array.

### d1-3
Level 3 · deepDive/week-04

When implementing copy-on-write for your own type, what does `isKnownUniquelyReferenced(&storage)` tell you?

- [x] Whether this value is the only owner of its storage object, so it can be changed in place; otherwise copy the storage first
- [ ] Whether the storage is on the stack
- [ ] Whether another thread is reading the value
- [ ] Whether the value has been copied since the last write

Copies share one buffer until a write. Before writing, the type checks uniqueness: if another value still refers to the buffer, it clones it so the other copy doesn't see the change.

### d2-1
Level 1 · deepDive/week-06

What happens with this code?

```swift
struct FileHandle: ~Copyable {
    let fd: Int32
}

func run() {
    let a = FileHandle(fd: 3)
    let b = a
    print(a.fd, b.fd)
}

run()
```

- [ ] It prints `3 3`
- [x] It doesn't compile: `a` is used after being consumed
- [ ] It crashes at runtime
- [ ] It prints `3` once

A `~Copyable` type can't be copied, so `let b = a` moves it and `a` can't be used afterwards. That gives one owner per resource, as with a file descriptor.

### d2-2
Level 2 · deepDive/week-05

What's the difference between a `borrowing` and a `consuming` parameter?

- [x] `borrowing` gives the function temporary read access while the caller keeps ownership; `consuming` transfers ownership to the function, which must use up or destroy the value
- [ ] They're the same as `inout` and `let`
- [ ] `borrowing` copies the value; `consuming` doesn't
- [ ] They only apply to classes

For noncopyable types the choice is required, because a value can't be copied implicitly. For copyable types it's a performance hint about who releases the value.

### d2-3
Level 3 · deepDive/week-08

You allocate memory with `UnsafeMutablePointer<String>.allocate(capacity: 4)`. Describe the steps between allocation and release, and what goes wrong if you skip or reorder them.

**Model answer**

Allocation gives raw, uninitialised memory. Before reading, initialise each element (`initialize(to:)`, `initialize(repeating:count:)` or from a collection); reading uninitialised memory or assigning (`pointee =`) into it is undefined behaviour, because assignment releases an old value that isn't there. When done, `deinitialize(count:)` the initialised elements so their own cleanup runs (for `String`, releasing its buffer), then `deallocate()` the memory. Skipping deinitialise leaks what the elements own; deallocating first or deinitialising twice is use-after-free or a double free. The pointer doesn't track any of this, so the code must.

### d3-1
Level 1 · deepDive/week-10

You ask `read(fd, buffer, 4096)` for 4096 bytes and it returns 1500. What does that mean?

- [ ] An error: always treat a short read as failure
- [x] A short read: 1500 bytes arrived and more may still come, so loop until you have what you need, 0 (end of file) or −1 (error)
- [ ] The file is exactly 1500 bytes long
- [ ] The other 2596 bytes were discarded

Pipes, sockets and terminals routinely return partial data. Correct code loops, and also retries on `EINTR`.

### d3-2
Level 2 · deepDive/week-12

You `mmap` a 1 GB file and read one byte near the end. What does the kernel do?

- [ ] Copies the whole file into memory during `mmap`
- [x] Sets up the mapping only; touching the byte causes a page fault and the kernel loads just that page from the file
- [ ] Fails, because the file is bigger than a page
- [ ] Reads the file with a background thread before returning

Mapped files are loaded lazily, a page at a time, through the page cache. That's why `mmap` returns quickly even for very large files.

### d3-3
Level 3 · deepDive/week-15

In an event-loop server, what does applying backpressure mean?

- [ ] Rejecting every new connection when the CPU is busy
- [x] When a client's outgoing buffer is full, stop reading more input for it until the buffer drains, so a slow peer can't make the server buffer without limit
- [ ] Sending data faster to empty buffers
- [ ] Polling sockets more often

Without backpressure, memory grows with the gap between how fast data comes in and how fast it can go out.

### d4-1
Level 1 · deepDive/week-16

A C header declares `int add(int a, int b);`. How does Swift import it?

- [ ] `func add(a: Int, b: Int) -> Int`
- [x] `func add(_ a: Int32, _ b: Int32) -> Int32`
- [ ] It can't be called from Swift without a wrapper
- [ ] `func add(_ a: CInt...) -> CInt`

C `int` is `Int32` (`CInt`) and C functions have no argument labels.

### d4-2
Level 2 · deepDive/week-16

A C function returns `char *` made with `strdup`. Who frees it, and how?

- [ ] Swift's ARC frees it automatically
- [x] The Swift caller, by calling `free` on the pointer once it has copied the string out (for example with `String(cString:)`)
- [ ] Nobody: C strings are static
- [ ] The C library frees it on the next call

ARC only manages Swift objects. Memory allocated by C follows the C library's documented ownership contract; here the caller owns it.

### d4-3
Level 3 · deepDive/week-18

Where does SIL fit in the Swift compiler?

- [x] It's Swift's own intermediate language between the type-checked AST and LLVM IR, where Swift-specific work happens: ARC optimisation, generic specialisation, devirtualisation and checks such as definite initialisation and exclusivity
- [ ] It's another name for LLVM IR
- [ ] It's the machine code for Apple silicon
- [ ] It's the format of `.swiftmodule` files only

`swiftc -emit-sil` (or `-emit-silgen` for the raw form) shows it. LLVM then does the general-purpose optimisation and code generation.

### d5-1
Level 2 · deepDive/week-20

What is a WebAssembly module's linear memory?

- [x] One contiguous, growable array of bytes that the module reads and writes by offset; the host can see it as an `ArrayBuffer`
- [ ] A garbage-collected heap of JavaScript objects
- [ ] The browser's DOM
- [ ] A stack that only the host can write

Pointers in the module are offsets into this array. Passing a string between Swift and JavaScript means copying bytes into or out of it.

### d6-1
Level 2 · deepDive/week-27

After multiplying a vertex by a perspective projection matrix you get `(x, y, z, w)`. What step gives normalized device coordinates?

- [ ] Normalising the vector to length 1
- [x] Dividing `x`, `y` and `z` by `w` (the perspective divide), after clipping
- [ ] Multiplying by the view matrix again
- [ ] Dropping `w`

The projection puts depth into `w`, so dividing by it makes distant points shrink toward the centre.

### d7-1
Level 2 · deepDive/week-34

Why do Metal apps keep a limited number of frames in flight, usually with a semaphore?

- [ ] To make the GPU run slower and save power
- [x] So the CPU can prepare the next frame while the GPU draws the current one, without overwriting buffers the GPU is still reading or running arbitrarily far ahead
- [ ] Because Metal allows only one command buffer
- [ ] To keep the frame rate below 60

Each frame in flight gets its own copy of per-frame buffers; the semaphore is signalled from the command buffer's completion handler.

### d8-1
Level 2 · deepDive/week-36

A model is scaled non-uniformly (stretched along x). How should its surface normals be transformed so lighting stays correct?

- [ ] With the same model matrix as the positions
- [x] With the inverse transpose of the model matrix's upper 3×3, then renormalised
- [ ] They don't need transforming
- [ ] With the projection matrix

Transforming normals like positions tilts them away from perpendicular under non-uniform scale. The inverse transpose keeps them perpendicular to the surface.

### d9-1
Level 2 · deepDive/week-38

Why does the capstone put the software renderer and the Metal renderer behind one protocol?

- [x] So both backends can be driven by the same scenes and compared output-for-output in tests, and the app can swap them without other code changing
- [ ] Because Metal requires a protocol
- [ ] To make the software renderer faster
- [ ] So the GPU can run the software renderer

A shared contract makes the CPU renderer a reference implementation for checking the GPU one.

### d10-1
Level 2 · deepDive/week-41

A view has `@State private var count = 0`. Its parent changes the view's `.id(…)` value. What happens to `count`?

- [ ] It keeps its value
- [x] It resets to 0: a new identity means SwiftUI treats it as a new view and discards the old state
- [ ] It's copied to the new view
- [ ] The app crashes

State is tied to a view's identity (its position in the hierarchy, plus explicit `id`). Changing the identity ends the old view's lifetime.

### d11-1
Level 2 · deepDive/week-58

In RealityKit's entity–component–system design, where does per-frame behaviour such as "move every enemy toward the player" belong?

- [ ] In each entity's subclass
- [ ] In the component's initializer
- [x] In a system that queries entities with the relevant components and updates them every frame
- [ ] In the SwiftUI view's `body`

Components hold data, entities group components, and systems hold the logic that runs over all matching entities each update.
