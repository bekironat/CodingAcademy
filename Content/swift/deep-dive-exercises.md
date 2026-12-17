# Swift Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. In "Predict the output" exercises, ` / ` separates lines of output. Every predicted output was produced by running the code with Swift 6.

## week-01

### Predict the output

```swift
struct Record {
    var flag: Bool
    var id: Int64
    var done: Bool
}
print(MemoryLayout<Record>.size, MemoryLayout<Record>.stride)
```

- [ ] `24 24`
- [x] `17 24`
- [ ] `10 16`
- [ ] `17 17`

`flag` sits at offset 0, `id` must start at a multiple of 8 so it goes to offset 8, and `done` lands at 16. Size counts the occupied bytes (17); stride rounds up to the alignment of 8 (24). Declaring `id` first would shrink the size to 10 and the stride to 16.

### Predict the output

```swift
print(MemoryLayout<Int16?>.size, MemoryLayout<Int16?>.stride)
```

- [ ] `9 16`
- [ ] `2 2`
- [ ] `4 4`
- [x] `3 4`

Every bit pattern of `Int16` is a valid value, so the optional needs an extra tag byte: size 3. Stride rounds 3 up to the alignment of 2, giving 4.

## week-02

### Predict the output

```swift
final class Node {
    var next: Node?
}
weak var probe: Node?
do {
    let node = Node()
    node.next = node
    probe = node
}
print(probe == nil)
```

- [x] `false`
- [ ] `true`
- [ ] It crashes when the scope ends.
- [ ] It doesn't compile.

The node holds a strong reference to itself, so after `node` goes out of scope a strong edge still reaches it and ARC never frees it. The weak probe still sees it: a cycle is a graph property, not a large reference count.

### Predict the output

```swift
var count = 1
let snapshot = { [count] in count }
let live = { count }
count = 2
print(snapshot(), live())
```

- [ ] `1 1`
- [ ] `2 2`
- [x] `1 2`
- [ ] `2 1`

A capture list copies the value when the closure is created. Without one, the closure captures the variable itself and sees later changes.

## week-03

### Predict the output

```swift
protocol Named {}
extension Named {
    func name() -> String { "Named" }
}
struct Robot: Named {
    func name() -> String { "Robot" }
}
let existential: any Named = Robot()
print(existential.name(), Robot().name())
```

- [ ] `Named Named`
- [x] `Named Robot`
- [ ] `Robot Robot`
- [ ] It doesn't compile.

`name()` is not a protocol requirement, so it has no witness-table entry. Through `any Named`, the call is resolved statically to the extension. Only requirements are dispatched through the witness table.

### Which change lets the compiler call a class method directly instead of through the vtable?

- [ ] Adding `@objc` to the method
- [ ] Marking the class `open`
- [x] Marking the class or the method `final`
- [ ] Marking the method `dynamic`

`final` proves no subclass can override the method, so calls can be devirtualized and inlined. `dynamic` and `@objc` move dispatch to the Objective-C runtime, and `open` allows overrides in other modules.

## week-04

### Predict the output

```swift
final class Box {
    var value = 0
}
var a = [Box()]
var b = a
b[0].value = 5
print(a[0].value)
```

- [x] `5`
- [ ] `0`
- [ ] It traps on the shared buffer.
- [ ] It doesn't compile.

Copying the array copies references, not the boxes. Both arrays share one `Box`, so mutating it through `b` is visible through `a`. Copy-on-write protects the array's storage, not the objects it points to.

### Predict the output

```swift
final class Storage {}
var storage = Storage()
let before = isKnownUniquelyReferenced(&storage)
let other = storage
let after = isKnownUniquelyReferenced(&storage)
print(before, after)
_ = other
```

- [x] `true false`
- [ ] `false false`
- [ ] `true true`
- [ ] `false true`

With one reference the storage is unique. Once `other` shares it, a mutation would have to copy first. This check is the heart of a copy-on-write type, and it is not synchronization.

## week-05

### Will it compile?

```swift
struct Token: ~Copyable {}
func spend(_ token: consuming Token) {}

func run() {
    let token = Token()
    spend(token)
    spend(token)
}
```

- [ ] Yes, and the second call gets a copy.
- [ ] Yes, but the second call traps at run time.
- [x] No: `token` is consumed more than once.
- [ ] No: noncopyable values can't be passed to functions.

The first call consumes the only value. A noncopyable binding can't be used after it is consumed, and the compiler checks this statically ("'token' consumed more than once").

### Will it compile?

```swift
func bump(_ a: inout Int, _ b: inout Int) {
    a += 1
    b += 1
}

func run() {
    var n = 1
    bump(&n, &n)
}
```

- [ ] Yes, and `n` ends up as 3.
- [ ] Yes, but it traps at run time.
- [x] No: the two `inout` accesses to `n` overlap.
- [ ] No: `inout` parameters can't be `Int`.

Two simultaneous modifying accesses to the same variable break the law of exclusivity. For a local variable the compiler proves the overlap statically and rejects the call.

## week-06

### Predict the output

```swift
struct Handle: ~Copyable {
    let id: Int
    deinit { print("close \(id)") }
}
func run() {
    let first = Handle(id: 1)
    let second = first
    print("moved \(second.id)")
}
run()
```

- [ ] `moved 1 / close 1 / close 1`
- [ ] `close 1 / moved 1`
- [x] `moved 1 / close 1`
- [ ] It doesn't compile.

Assigning a noncopyable value moves it, so there is still one handle and one cleanup. `deinit` runs once, when `second`'s lifetime ends.

### Why does a consuming `close() throws` end with `discard self`?

- [ ] To make the handle copyable again
- [ ] So the descriptor is closed even if `close()` throws
- [ ] Because consuming methods can't return without it
- [x] So `deinit` doesn't run afterwards and close the descriptor a second time

`close()` has already released the descriptor and reported any error. `discard self` ends the value without running `deinit`, which would otherwise close it again.

## week-07

### Predict the output

```swift
print(MemoryLayout<InlineArray<4, Int32>>.size)
```

- [ ] `32`
- [ ] `8`
- [x] `16`
- [ ] `24`

`InlineArray` stores its elements inside the value, with no header or pointer: four 4-byte elements take 16 bytes.

### Why can't a function return a `Span` over an array it created locally?

- [ ] Spans are noncopyable, so they can't be returned at all.
- [ ] Spans can only be created from `InlineArray`.
- [x] The span's lifetime depends on the array, which ends when the function returns, and the compiler rejects the escape.
- [ ] It can, but the span is copied into a new array.

A span is a non-escaping view tied to its owner. Returning it would outlive the storage, so the compiler stops it. Return an owned value instead.

## week-08

### You allocated room for 10 values and initialized 6 when an error is thrown. What should the cleanup do?

- [ ] Deinitialize all 10 slots, then deallocate.
- [x] Deinitialize the 6 initialized slots, then deallocate.
- [ ] Deallocate the memory; deallocation destroys the values.
- [ ] Nothing; ARC releases raw allocations.

Allocation, initialization, deinitialization and deallocation are separate steps. Only initialized slots may be deinitialized, and deallocation doesn't destroy anything, so track the initialized prefix.

### You need the `UInt32` at byte offset 1 of a raw buffer. Which call is correct?

- [ ] `buffer.assumingMemoryBound(to: UInt32.self)[1]`
- [ ] `buffer.load(fromByteOffset: 1, as: UInt32.self)`
- [x] `buffer.loadUnaligned(fromByteOffset: 1, as: UInt32.self)`
- [ ] `buffer.bindMemory(to: UInt32.self)[0]`

Offset 1 isn't a multiple of 4, and `load` requires alignment. `loadUnaligned` handles any offset. For an external format, decoding byte by byte in the format's byte order is also fine.

## week-09

### Predict the output

```swift
let bytes: [UInt8] = [0x01, 0x02]
let big = UInt16(bytes[0]) << 8 | UInt16(bytes[1])
let little = UInt16(bytes[1]) << 8 | UInt16(bytes[0])
print(big, little)
```

- [ ] `513 258`
- [ ] `12 21`
- [x] `258 513`
- [ ] `258 258`

Big-endian puts the first byte in the high half: 0x0102 = 258. Little-endian reads it the other way: 0x0201 = 513. Decode byte-wise in the format's declared order.

### A length field says the next record is `length` bytes, starting at `offset`. Which check is safe against overflow?

- [x] `length <= bytes.count - offset` (with `offset <= bytes.count` already known)
- [ ] `offset * length <= bytes.count`
- [ ] `offset + length <= bytes.count`
- [ ] No check is needed if `length` came from the file.

Untrusted `length` can be huge, so `offset + length` can overflow (and trap in Swift). Subtracting from the remaining count can't, once the cursor is known to be in range.

## week-10

### `write` was asked for 4096 bytes and returned 1500. What should the code do?

- [ ] Ignore it; the kernel writes the rest later.
- [ ] Retry the full 4096 bytes.
- [ ] Report an error: the write failed.
- [x] Write the remaining 2596 bytes, looping until everything is written.

Short writes are normal progress, not errors. Loop on the remainder; retry `EINTR`, wait on `EAGAIN`, and treat zero progress as an error.

### `read` returns 0. What happened?

- [ ] The call was interrupted by a signal.
- [ ] An error occurred; check `errno`.
- [x] End of file: the other side has no more data.
- [ ] No data is available yet on a non-blocking descriptor.

Zero means EOF. Interruption and "no data yet" return -1 with `EINTR` or `EAGAIN`.

## week-11

### `path` is a symbolic link to a directory. What does `lstat(path)` describe?

- [ ] Whichever was modified more recently
- [ ] The directory the link points to
- [ ] Nothing: `lstat` fails on links.
- [x] The link itself

`lstat` observes links; `stat` follows them. Neither reserves anything: the file can change right after you look.

### Why open relative to a held directory with `O_NOFOLLOW` and then `fstat`, instead of `stat`-ing a path and then opening it?

- [ ] `stat` doesn't work on directories.
- [ ] `O_NOFOLLOW` makes the file read-only.
- [x] Between the `stat` and the `open`, the path can be swapped for something else; `fstat` checks the object you actually opened.
- [ ] It's faster.

Paths are names, descriptors are objects. Checking a name and then using it is a race (time of check to time of use).

## week-12

### Pages are 16384 bytes. You want to map a file starting at byte 5000. What do you pass to `mmap`?

- [ ] Offset 5000
- [ ] Offset 5000 rounded to 8
- [x] Offset 0, then add 5000 to the returned address
- [ ] Offset 16384, then subtract 11384

`mmap` offsets must be page-aligned. Map from the page boundary below and keep the displacement.

### The file is truncated by another process, and your code reads a mapped page past the new end. What happens?

- [ ] You read the old contents, because the mapping is a snapshot.
- [x] The process receives `SIGBUS` and, unless handled, crashes.
- [ ] Swift throws an error you can catch.
- [ ] You read zeros.

Mappings are not snapshots, and faults are signals, not Swift errors. Design so that files you map can't shrink under you.

## week-13

### Why launch a child with an argument vector instead of a shell command string?

- [ ] Shells are slower to start.
- [ ] Only argument vectors capture the exit status.
- [ ] Argument vectors let the child share memory with the parent.
- [x] Each argument reaches the program intact, with no quoting rules or injection through file names.

A shell string is code: a file name containing `;` or spaces changes what runs. An argument vector passes values.

### The parent waits for the child to exit before reading its stdout pipe. The child writes 1 MB. What happens?

- [ ] It works; pipes have unlimited buffers.
- [ ] The extra output is discarded.
- [x] They deadlock: the child blocks when the pipe buffer fills, and the parent waits forever.
- [ ] The child exits with an error.

Pipe buffers are small. Drain every piped stream concurrently with execution, under a size limit, then wait and reap.

## week-14

### A single `read` from a TCP socket returns 1.5 HTTP requests' worth of bytes. What should the parser do?

- [x] Handle the complete request and keep the half for the next read.
- [ ] Close the connection; one read is one message.
- [ ] Handle the first request and drop the rest.
- [ ] Reject the input as invalid.

TCP is a byte stream with no message boundaries. Keep partial input and answer complete, need-more or invalid.

### `Content-Length: 10`, but the connection ends after 6 body bytes. What is the right result?

- [ ] A request padded to 10 bytes with zeros
- [ ] Wait forever for the other 4 bytes
- [x] An error: the message was truncated
- [ ] A request with a 6-byte body

Early EOF inside a message is truncation, not a shorter message.

## week-15

### An actor method reads `balance`, `await`s a call, then writes `balance - amount`. What is the risk?

- [ ] None: actors run one call at a time from start to finish.
- [x] Another call can run during the `await` and change `balance`, so the write uses a stale value.
- [ ] A deadlock.
- [ ] A data race that crashes.

Actors serialize access but interleave at suspension points. Revalidate state after every `await`, or do the read-modify-write without suspending.

### How many times must a `CheckedContinuation` be resumed?

- [ ] At least once
- [ ] At most once
- [ ] Any number of times
- [x] Exactly once

Never resuming leaks the waiting task; resuming twice is a programming error (checked continuations trap). Bridge callbacks so every path resumes once.

## week-16

### A C API calls your callback later on another thread, after the registering function has returned. How should the context pointer carry your Swift object?

- [ ] `withUnsafePointer(to: object) { $0 }`
- [x] `Unmanaged.passRetained(object).toOpaque()`, released exactly once when the C side is done
- [ ] `Unmanaged.passUnretained(object).toOpaque()`
- [ ] `UnsafeMutableRawPointer(&object)`

An unretained pointer is fine only while something else keeps the object alive, as during a synchronous callback. For delayed callbacks, retain once and release once.

### Why must the pointer from `array.withUnsafeBufferPointer { … }` not escape the closure?

- [x] It's only valid during the closure; afterwards the array can move or be freed.
- [ ] It's valid but read-only afterwards.
- [ ] Escaping it makes the array noncopyable.
- [ ] It's a copy of the array that is freed afterwards.

Scoped pointer APIs match borrowed pointers in C. Keep unsafe conversions in one small adapter.

## week-17

### You hold a reference to an element of a C++ `std::vector` and then call `push_back`. What can happen?

- [ ] Nothing; references stay valid while the vector lives.
- [x] The vector may reallocate, leaving the reference dangling.
- [ ] Swift prevents the call.
- [ ] `push_back` copies the reference too.

Container mutations can invalidate references while the container survives. Prefer boundaries that return owned snapshots.

### What does RAII tie cleanup to?

- [ ] Reference counts
- [x] Object lifetime: the destructor runs when the object's scope ends
- [ ] Explicit `close()` calls
- [ ] The garbage collector

C++ destructors release resources at the end of an object's lifetime, which is why moving and copying C++ values across the boundary matters.

## week-18

### Which compiler output shows ownership operations, dispatch, and generic specialization?

- [ ] Assembly (`-S`)
- [x] SIL (`-emit-sil`)
- [ ] LLVM IR (`-emit-ir`)
- [ ] The module interface

SIL is Swift-level: it still has `copy_value`, `witness_method`, `class_method` and specialized function names. LLVM IR and assembly show lowered operations and instructions.

### A library is built with library evolution. What can a client rely on for a public struct that isn't `@frozen`?

- [ ] Its layout, as long as it has no private fields
- [x] Only its public API; size and layout are looked up at run time.
- [ ] Its exact size and field offsets
- [ ] Nothing; non-frozen structs can't be public.

Without `@frozen`, the library may add or reorder stored properties in later versions, so clients go through resilient, indirect access.

## week-19

### A timer was started, cancelled, and started again. Then the first timer's event arrives late. How does a generation tag help?

- [ ] It makes the first timer fire on time.
- [x] Each timer carries the generation it was started in; the state machine ignores events whose generation isn't current.
- [ ] It merges the two timers.
- [ ] It cancels the event in the hardware.

Stale events are a normal part of asynchronous hardware. Tag them and reject the old ones explicitly.

### Why do memory-mapped hardware registers need volatile access?

- [ ] Volatile access is faster.
- [ ] Registers can only be read through pointers.
- [x] Otherwise the compiler may remove, merge or reorder loads and stores it thinks are redundant.
- [ ] Volatile access makes it thread-safe.

A register read can change between two loads, and a write can have side effects. Volatile access tells the compiler that every access matters.

## week-20

### Predict the output

```swift
print(Int32.max &+ 1)
```

- [x] `-2147483648`
- [ ] `0`
- [ ] `2147483648`
- [ ] It traps.

`&+` wraps, as Wasm's `i32.add` always does. A plain `+` would trap on overflow in Swift.

### What do Wasm's linear-memory bounds checks protect?

- [ ] The module's objects from each other
- [ ] The module from buffer overflows in its own code
- [x] The host, from accesses outside the module's memory
- [ ] Nothing; Wasm has no bounds checks.

A module can still corrupt its own data inside its linear memory. Hosts must validate regions they read with overflow-safe checks.

## week-21

### Predict the output

```swift
let word = "é"
print(word.utf8.count, word.count)
```

- [ ] `1 1`
- [x] `2 1`
- [ ] `2 2`
- [ ] `1 2`

"é" is one character but two UTF-8 bytes. Formats count bytes, not characters.

### A WASI program can't open `/data/input.txt`. What is the likely cause?

- [ ] WASI has no file system API.
- [ ] Files must be embedded at compile time.
- [x] The runtime wasn't given a preopened directory that covers the path.
- [ ] The path must be relative to the `.wasm` file.

WASI runtimes grant explicit capabilities: a module can only reach directories the host preopens for it.

## week-22

### Predict the output

```swift
print(Int(exactly: 1.5) == nil, Int(exactly: 2.0)!)
```

- [x] `true 2`
- [ ] `true 1`
- [ ] `false 1`
- [ ] It traps on 1.5.

JavaScript numbers are doubles. `Int(exactly:)` returns nil when the value isn't a whole number in range, so convert with exact checks.

### A Wasm module's memory grows. What happens to a JavaScript `Uint8Array` created over the old buffer?

- [ ] It grows with the memory.
- [ ] Growth fails while views exist.
- [ ] It keeps working with the old size.
- [x] Its buffer is detached; create a new view over the memory's current buffer.

Memory growth replaces the `ArrayBuffer`, so cached views become unusable. Re-read views after any call that may grow memory.

## week-23

### Predict the output

```swift
let step = 1.0 / 60
var accumulator = 0.0
var steps = 0
for frame in [0.010, 0.020, 0.010] {
    accumulator += frame
    while accumulator >= step {
        accumulator -= step
        steps += 1
    }
}
print(steps)
```

- [x] `2`
- [ ] `4`
- [ ] `1`
- [ ] `3`

40 ms of frame time holds two whole 16.7 ms steps; the leftover stays in the accumulator for the next frame. Fixed steps make the simulation independent of frame rate.

### Why does iterating a Swift `Dictionary` break determinism across runs?

- [x] Hashing is seeded per process, so iteration order can differ between runs.
- [ ] Dictionary iteration is concurrent.
- [ ] Dictionaries reorder themselves on every access.
- [ ] It's deterministic; only `Set` isn't.

Swift randomizes hash seeds. A deterministic core iterates sorted keys or ordered storage.

## week-24

### Each crossing costs 2 µs, plus 0.01 µs per item. What is the cost per item in batches of 100?

- [ ] 0.01 µs
- [ ] 2.01 µs
- [x] 0.03 µs
- [ ] 0.21 µs

(2 + 100 × 0.01) / 100 = 0.03 µs. Batching amortizes the fixed overhead, at the cost of latency and buffer memory.

### Which summary of 1,000 timing samples is the most useful for comparing two builds?

- [ ] The mean
- [ ] The first sample
- [x] The median and high percentiles, with the raw samples kept
- [ ] The fastest sample

Timings are skewed by outliers. Medians and percentiles describe them better than means, and raw samples let you re-analyze.

## week-25

### A browser rejects `WebAssembly.instantiateStreaming`. What should you check first?

- [ ] The browser's JavaScript engine
- [x] That the server sends the `.wasm` file as `application/wasm`
- [ ] The Swift version
- [ ] The module's export names

Streaming compilation requires the correct MIME type, which is a deployment fact the integration should verify.

### What does a Wasm build with threads need from the page?

- [ ] Nothing extra
- [ ] A service worker
- [ ] A larger initial memory
- [x] Cross-origin isolation (COOP and COEP headers) for `SharedArrayBuffer`

Shared memory is only available to cross-origin-isolated pages, which is why threading needs its own design.

## week-26

### Predict the output

```swift
import simd
let x = SIMD3<Float>(1, 0, 0)
let y = SIMD3<Float>(0, 1, 0)
print(simd_dot(x, y), simd_cross(x, y))
```

- [ ] `0.0 SIMD3<Float>(0.0, 0.0, 0.0)`
- [x] `0.0 SIMD3<Float>(0.0, 0.0, 1.0)`
- [ ] `1.0 SIMD3<Float>(1.0, 1.0, 0.0)`
- [ ] `1.0 SIMD3<Float>(0.0, 0.0, -1.0)`

Perpendicular vectors have a zero dot product. x × y = z; whether +z points toward you depends on the handedness of your coordinate system.

### Predict the output

```swift
import simd
print(simd_normalize(SIMD3<Float>(0, 0, 0)))
```

- [ ] `SIMD3<Float>(1.0, 0.0, 0.0)`
- [ ] `SIMD3<Float>(0.0, 0.0, 0.0)`
- [x] `SIMD3<Float>(nan, nan, nan)`
- [ ] It traps.

Normalizing divides by the length, which is zero. Normalize with an explicit near-zero policy instead.

## week-27

### Predict the output

```swift
import simd
var move = matrix_identity_float4x4
move.columns.3 = SIMD4<Float>(5, 0, 0, 1)
print(move * SIMD4<Float>(1, 0, 0, 1), move * SIMD4<Float>(1, 0, 0, 0))
```

- [ ] `SIMD4<Float>(1.0, 0.0, 0.0, 1.0) SIMD4<Float>(1.0, 0.0, 0.0, 0.0)`
- [x] `SIMD4<Float>(6.0, 0.0, 0.0, 1.0) SIMD4<Float>(1.0, 0.0, 0.0, 0.0)`
- [ ] `SIMD4<Float>(6.0, 0.0, 0.0, 1.0) SIMD4<Float>(6.0, 0.0, 0.0, 0.0)`
- [ ] `SIMD4<Float>(5.0, 0.0, 0.0, 1.0) SIMD4<Float>(5.0, 0.0, 0.0, 0.0)`

With column vectors, the translation is multiplied by w. Points (w = 1) move; directions (w = 0) don't.

### What depth range does Metal's normalized device coordinate space use?

- [x] 0 to 1
- [ ] 0 to the far plane distance
- [ ] −far to −near
- [ ] −1 to 1

Metal maps depth to 0…1, unlike OpenGL's −1…1, so projection matrices must be built for it.

## week-28

### Predict the output

```swift
func edge(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ p: SIMD2<Double>) -> Double {
    (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
}
let a = SIMD2<Double>(0, 0), b = SIMD2<Double>(4, 0), c = SIMD2<Double>(0, 4)
let p = SIMD2<Double>(1, 1)
let area = edge(a, b, c)
print(edge(b, c, p) / area, edge(c, a, p) / area, edge(a, b, p) / area)
```

- [ ] `0.333 0.333 0.333`
- [ ] `1.0 1.0 1.0`
- [ ] `0.25 0.25 0.5`
- [x] `0.5 0.25 0.25`

Each edge function, divided by the whole triangle's, gives the barycentric weight of the opposite vertex. The weights sum to 1, and p is closest to a.

### Why do rasterizers use a shared-edge rule such as top-left?

- [x] So a pixel on an edge shared by two triangles is drawn exactly once
- [ ] To anti-alias edges
- [ ] To speed up coverage tests
- [ ] To draw edges thicker

Without a tie-break rule, shared edges are either drawn twice (overlap) or not at all (cracks).

## week-29

### Two vertices: w = 1 with value 0, and w = 3 with value 1. What is the perspective-correct value at the screen-space midpoint?

- [ ] 0.5
- [x] 0.25
- [ ] 0.333
- [ ] 0.75

Interpolate value/w (0 and 1/3 → 1/6) and 1/w (1 and 1/3 → 2/3), then divide: (1/6) / (2/3) = 0.25. Plain screen-space interpolation would wrongly give 0.5.

### With depth range 0…1 and the compare function "less", what should the depth buffer be cleared to?

- [ ] 0.5
- [ ] 0
- [ ] The near plane distance
- [x] 1

Clearing to the farthest value lets the first fragment at any depth pass. The convention must be consistent across clear, compare and projection.

## week-30

### Which Metal objects should be created once and reused?

- [ ] Command buffers and encoders
- [x] The device, the command queue and pipeline states
- [ ] Everything, including command buffers
- [ ] Nothing; Metal objects are cheap.

Pipelines and queues are expensive and long-lived. Command buffers and encoders are created per job.

### After `waitUntilCompleted()`, what should you check before reading results?

- [ ] Nothing; completed means it worked.
- [x] The command buffer's `status` and `error`
- [ ] That the encoder ended
- [ ] The device's `isLowPower`

A command buffer can complete with an error. Check status, then read from CPU-accessible storage and compare against a CPU reference.

## week-31

### Predict the output

```swift
struct Vertex {
    var position: SIMD3<Float>
    var weight: Float
}
print(MemoryLayout<Vertex>.size, MemoryLayout<Vertex>.stride)
```

- [x] `20 32`
- [ ] `20 20`
- [ ] `16 16`
- [ ] `16 32`

`SIMD3<Float>` is 16 bytes with 16-byte alignment, not 12. `weight` lands at offset 16, the size is 20, and the stride rounds up to 32. Assert offsets that the GPU side depends on.

### A buffer uses `.storageModeShared`. Can the CPU rewrite it as soon as the command buffer is committed?

- [ ] Yes; shared memory is synchronized automatically.
- [x] No; wait until the GPU work that reads it has completed.
- [ ] Only on Apple silicon.
- [ ] Only if it's smaller than a page.

Storage modes decide who can access memory, not when. Reuse a buffer only after its completion handler runs.

## week-32

### You need 1000 threads with threadgroups of 256. How many threadgroups, and what must the kernel do?

- [x] 4, and skip indices of 1000 and above
- [ ] 1000 / 256 rounded down, with no guard
- [ ] 3, nothing else
- [ ] 4, nothing else

Round the group count up and guard the logical count, so the last partial group doesn't read or write past the end.

### Why must every thread in a threadgroup reach a barrier?

- [x] Threads wait at a barrier for the whole group; if some return early, the rest can hang or behave undefinedly.
- [ ] Barriers reset threadgroup memory.
- [ ] They don't need to.
- [ ] Barriers are only for timing.

Cooperative kernels give out-of-range threads identity values (such as 0 for a sum) instead of returning early.

## week-33

### You render offscreen and then read the texture back. Which store action do you need?

- [ ] `.multisampleResolve` only
- [ ] `.dontCare`
- [x] `.store`
- [ ] `.clear`

`.dontCare` lets the GPU discard the results. Store them, blit to CPU-readable memory, and assert specific pixels.

### A render pipeline and a pass disagree on the color pixel format. What happens?

- [x] Validation reports an error: they must match.
- [ ] Metal converts the format.
- [ ] Only the alpha channel is lost.
- [ ] Nothing until presentation.

A pipeline fixes shaders and formats; a pass names textures. They must agree.

## week-34

### With three frames in flight, when should a frame's semaphore slot be signaled?

- [x] In the command buffer's completed handler
- [ ] Right after `commit()`
- [ ] When the drawable is presented
- [ ] At the start of the next frame

Completion, not counting, releases a slot: only then has the GPU finished reading that frame's buffers.

### Encoding a frame throws an error after `wait()` on the semaphore. What must the error path do?

- [ ] Nothing; the next frame will fix it.
- [ ] Recreate the device.
- [x] Signal the semaphore, or the slot is lost and rendering eventually stalls.
- [ ] Wait again.

Return slots on every error path. After three lost slots, nothing renders.

## week-35

### A frame-time comparison: build A has a mean of 14 ms, build B 13 ms, from one run each. What's missing before calling B faster?

- [ ] Nothing; B is faster.
- [ ] The minimum frame time
- [ ] A third build
- [x] Repeated, validated runs of the same workload, compared by median and percentiles

Compare A and B on identical, validated workloads with enough samples. One mean hides spikes and run-to-run noise.

### Where does GPU execution time for a command buffer come from?

- [ ] The frame rate
- [ ] `CACurrentMediaTime()` inside the shader
- [ ] The time between `commit()` and the completed handler
- [x] The command buffer's `gpuStartTime` and `gpuEndTime`

Commit-to-completion includes queueing and CPU scheduling. The command buffer's GPU timestamps measure execution.

## week-36

### A model is scaled 2× along x only. How should its normals be transformed?

- [ ] With the inverse of the model matrix
- [ ] With the model matrix, then normalized
- [ ] Not at all; normals don't change under scaling
- [x] With the inverse transpose of the model matrix, then normalized

Non-uniform scale skews normals if you use the model matrix. The inverse transpose keeps them perpendicular to the surface.

### A texture stores sRGB-encoded color 0.5. Roughly what is it in linear light?

- [x] About 0.21
- [ ] About 0.73
- [ ] 0.25
- [ ] 0.5

sRGB encoding is roughly a 2.2 power curve, so mid-grey encoded is about 0.21 linear. Light in linear space and convert exactly once in each direction.

## week-37

### A bounding volume hierarchy is slightly wrong. Which error is acceptable?

- [ ] A parent box that misses part of a child (false misses)
- [x] A parent box that is too large (false hits, extra work)
- [ ] Both are equally bad.
- [ ] Neither matters if the leaves are right.

Too-large bounds only cost time. Bounds that don't contain their children hide geometry.

### A ray's direction has x = 0. What should the slab test do on the x axis?

- [ ] Divide by zero and use the infinities.
- [ ] Use a tiny value instead of 0.
- [x] Handle it explicitly: the ray hits the x slab only if its origin's x is between the slab's bounds.
- [ ] Skip the box.

IEEE infinities often work, but 0 × ∞ gives NaN at the boundary. Explicit handling makes the edge case defined.

## week-38

### In the capstone architecture, which way do dependencies point?

- [x] From adapters to the core; they meet only in the composition root
- [ ] From the core to the platform adapters
- [ ] Everything depends on the app target.
- [ ] Each adapter depends on the others.

A portable core knows nothing about platforms. Adapters implement its protocols, and one composition root connects them.

### What should a first vertical slice prove?

- [x] The hardest boundaries, end to end, before breadth
- [ ] The easiest feature, to build momentum
- [ ] The UI
- [ ] The full renderer

Proving the risky boundaries first means later work builds on known-good contracts.

## week-39

### Predict the output

```swift
let sum = 0.1 + 0.2
print(sum == 0.3, abs(sum - 0.3) <= 1e-12)
```

- [ ] `true false`
- [ ] `true true`
- [ ] `false false`
- [x] `false true`

0.1 and 0.2 have no exact binary representation, so their sum isn't exactly 0.3. Compare floating-point results with justified tolerances.

### Why combine an absolute tolerance with a relative one?

- [ ] Relative tolerances only work for integers.
- [ ] Absolute tolerances are faster.
- [ ] To compare images.
- [x] Near zero, a relative tolerance becomes vanishingly small, so tiny differences fail.

A relative tolerance scales with magnitude; an absolute floor handles values near zero.

## week-40

### A check couldn't run on one backend before release. How should it be recorded?

- [ ] Leave it out of the report.
- [ ] As passed, since it passed elsewhere
- [x] As not run, with the reason and a plan to run it
- [ ] As failed

Evidence tied to revisions and environments is only trustworthy if unrun checks are marked as such.

### What makes a claim about the system falsifiable?

- [ ] It's written by an expert.
- [x] It states a measurable condition that a specific test could show to be wrong.
- [ ] It's in the documentation.
- [ ] It's supported by a benchmark chart.

"Faster" can't fail; "median frame time below 8 ms on this device and scene" can.

## week-41

### Which version keeps `Counter`'s `@State` when `flag` changes?

- [x] `Counter().opacity(flag ? 1 : 0.5)`
- [ ] `if flag { Counter().opacity(1) } else { Counter().opacity(0.5) }`
- [ ] Both keep it.
- [ ] Neither keeps it.

A condition that chooses views creates two identities, so switching branches resets state. A condition inside a modifier argument keeps one identity.

### Why prefer `@ViewBuilder` to returning `AnyView`?

- [ ] `AnyView` is deprecated.
- [ ] `@ViewBuilder` runs on a background thread.
- [x] `AnyView` erases the structure SwiftUI uses for identity and diffing.
- [ ] `AnyView` can't hold `Text`.

`@ViewBuilder` keeps branches in the type, so structural identity and efficient updates survive.

## week-42

### A parent creates `Child(start: value)`, and the child does `@State var count: Int` initialized from `start`. The parent's `value` changes. What does the child show?

- [ ] Zero
- [ ] The new value
- [x] The first value; `@State` keeps its initial value for the view's identity
- [ ] It crashes.

`@State` only uses its initial value when the identity first appears. Pass a binding, or reset with `.id(value)` deliberately.

### Why avoid `$items[index]` bindings in a list whose array can shrink?

- [ ] They're slower than key paths.
- [ ] They're fine.
- [ ] Bindings to arrays are read-only.
- [x] After a removal, a row's binding can point to the wrong element or past the end and crash.

Bind by element identity, for example `ForEach($items) { $item in … }`, not by index.

## week-43

### Predict the output

```swift
import Observation

@Observable final class Model {
    var a = 0
    var b = 0
}
let model = Model()
withObservationTracking {
    _ = model.a
} onChange: {
    print("changed")
}
model.b = 1
model.a = 1
model.a = 2
print("done")
```

- [ ] `changed / changed / changed / done`
- [x] `changed / done`
- [ ] `done`
- [ ] `changed / changed / done`

Only `a` was read, so changing `b` doesn't fire. Tracking is one-shot: the first change to `a` fires `onChange` (before the new value is set), and later changes don't.

### A view's body reads `model.name`. Another property, `model.count`, changes. Does the body run again?

- [ ] Yes; any change to an observed object re-runs dependents.
- [ ] Only if the model is in the environment.
- [ ] Only with `@Bindable`.
- [x] No; Observation tracks dependencies per property that the body actually read.

This is the main difference from `ObservableObject`, where any `@Published` change invalidated every observer.

## week-44

### A list row creates a `DateFormatter` in its `body`. Why is that a problem?

- [x] Bodies can run often, and creating a formatter each time is expensive.
- [ ] Formatters can't be used in views.
- [ ] It causes a data race.
- [ ] It isn't one.

Keep bodies cheap: reuse formatters, derive data where it changes, and keep side effects out.

### What does `let _ = Self._printChanges()` in a body tell you?

- [x] Which dependency caused the body to run
- [ ] How long the body took
- [ ] How many views are on screen
- [ ] Memory use

It logs what changed (`@self`, `@identity` or a specific property). Pair it with the SwiftUI instrument to measure.

## week-45

### How do these differ: `Text("Hi").padding().background(.red)` and `Text("Hi").background(.red).padding()`?

- [ ] They look the same.
- [ ] The second doesn't compile.
- [x] The first fills the padded area red; the second colors only the text's own bounds.
- [ ] The second fills the padded area red.

Modifiers wrap views in order. Background sizes itself to whatever it modifies.

### How does an `HStack` divide space among flexible children?

- [ ] Largest ideal size first
- [x] It offers space to the least flexible children first, adjusted by layout priority.
- [ ] In declaration order, first come first served
- [ ] Equally, always

Children that can use only a little space get it first; the rest is shared among more flexible ones.

## week-46

### Switching between `HStack` and `VStack` with `if`/`else` resets the children's state. What fixes it?

- [ ] `.id(isWide)`
- [ ] `ViewThatFits`
- [x] `AnyLayout`, switching between `HStackLayout` and `VStackLayout`
- [ ] `GeometryReader`

`AnyLayout` changes the container's algorithm but keeps one identity, so state survives and the change can animate.

### What does `ViewThatFits` show when none of its children fit?

- [ ] Nothing
- [ ] The smallest child
- [x] The last child
- [ ] The first child, clipped

It chooses the first child whose ideal size fits, falling back to the last.

## week-47

### Wrapping a `Text` in a `GeometryReader` makes it jump to the top-leading corner and fill the screen. Why?

- [x] `GeometryReader` is greedy: it takes all the proposed space and places children at its top-leading corner.
- [ ] Geometry readers ignore padding.
- [ ] It's a bug.
- [ ] `Text` can't be measured.

Measuring with `GeometryReader` changes layout. `onGeometryChange` measures without changing it.

### When does `onGeometryChange(for:of:action:)` call `action`?

- [ ] Before layout
- [x] When the transformed value changes after layout
- [ ] Only once, on appear
- [ ] On every frame

It measures after layout and calls you only on change, which avoids update loops.

## week-48

### `ForEach(items, id: \.self)` where two items are equal. What happens?

- [x] Identity is ambiguous: rows may show the wrong state or animate oddly.
- [ ] The second item is hidden, always.
- [ ] SwiftUI adds a suffix to make the IDs unique.
- [ ] It doesn't compile.

IDs must be stable and unique and come from the data.

### Using array indices as IDs, you insert an item at the top. What happens to row state?

- [ ] It moves with the items.
- [x] It stays with the positions, so every row now shows the previous row's state.
- [ ] It's reset for all rows.
- [ ] Nothing changes.

Index IDs say "row 0 is still row 0". Use the items' own IDs.

## week-49

### How do you declare a custom environment value in current SwiftUI?

- [x] `extension EnvironmentValues { @Entry var accent: Color = .blue }`
- [ ] `@Environment(\.custom) static var value`
- [ ] With a global variable
- [ ] Subclass `EnvironmentValues`.

`@Entry` generates the key and accessors. Set it with `.environment(\.accent, …)` for a subtree.

### What should a fixed 24-point icon frame use so it grows with Dynamic Type?

- [ ] `.dynamicTypeSize(.large)`
- [ ] `.frame(width: 24 * 1.5)`
- [x] `@ScaledMetric var size = 24`
- [ ] Nothing; frames scale automatically.

`@ScaledMetric` scales a number with the text size, so the rest of the design keeps up with the text.

## week-50

### Predict the output

```swift
let task = Task {
    try await Task.sleep(for: .seconds(1))
    return "finished"
}
task.cancel()
do {
    print(try await task.value)
} catch {
    print(error is CancellationError)
}
```

- [ ] `false`
- [ ] `finished`
- [x] `true`
- [ ] It hangs for a second, then prints `finished`.

`Task.sleep` checks cancellation and throws `CancellationError`. That's why a cancellable sleep in `.task(id:)` works as a debounce.

### What does `.task(id: query)` do when `query` changes?

- [ ] Nothing until the view disappears
- [ ] Restarts the view
- [ ] Starts a second task alongside the first
- [x] Cancels the running task and starts a new one

The task's lifetime follows the view and its ID. Check cancellation before writing results so stale responses can't win.

## week-51

### How much memory does a decoded 4000 × 3000 photo take at 4 bytes per pixel?

- [x] About 48 MB
- [ ] About 4.8 MB
- [ ] About 12 MB
- [ ] The size of the JPEG file

Decoded cost is width × height × 4, independent of the file size. Decode at the displayed pixel size instead.

### What's the best way to show that photo in a 100-point thumbnail?

- [ ] Compress it to a smaller JPEG
- [ ] `AsyncImage` with the full-size URL
- [x] Decode a thumbnail at the displayed pixel size with ImageIO, off the main thread, and cache it
- [ ] `Image(uiImage:)` with `.resizable().frame(width: 100)`

Resizing in SwiftUI still decodes the full image. ImageIO can decode directly to the target size.

## week-52

### Why not write `VideoPlayer(player: AVPlayer(url: url))` in a body?

- [ ] It's fine.
- [ ] `AVPlayer` can't be created on the main actor.
- [x] The body can run many times, creating a new player each time and losing playback.
- [ ] `VideoPlayer` needs a `URL`.

A player is a long-lived reference type. Own it in a model held by `@State`.

### What do you need to stop a periodic time observer?

- [ ] Set the player to nil.
- [ ] Pause the player.
- [x] Pass the token from `addPeriodicTimeObserver` to `removeTimeObserver`.
- [ ] Nothing; it stops when the view disappears.

The token identifies the observer. Remove it, and stop and release players when the screen closes.

## week-53

### `withAnimation { isOpen.toggle() }`. How many times do affected bodies run for the change?

- [ ] Once per frame of the animation
- [ ] Never
- [x] Once, with the final values; SwiftUI interpolates render values between frames
- [ ] Twice, at the start and end

The transaction carries the animation; animatable values are interpolated without re-running bodies.

### A `.transition(.slide)` doesn't run when a view's color changes. Why?

- [ ] Color changes can't animate.
- [ ] Transitions need `withAnimation`.
- [x] Transitions apply only when a view's identity is inserted or removed, not when it changes.
- [ ] `.slide` only works in stacks.

Changes to a view that keeps its identity animate through its animatable values instead.

## week-54

### How often does SwiftUI call `makeUIView` and `updateUIView`?

- [ ] Both once
- [ ] `updateUIView` only on rotation
- [ ] Both on every body run
- [x] `makeUIView` once per identity; `updateUIView` whenever inputs change

Updates must be idempotent and compare before writing, or they fight the platform view.

### Where does a representable's callback get the binding it writes to?

- [ ] It creates a new binding each time.
- [ ] From a global variable
- [ ] From the environment
- [x] From the coordinator, whose binding is refreshed in each update

The coordinator is made once, so its stored binding must be refreshed on update or it writes to a stale one.

## week-55

### How do you pop to the root of a `NavigationStack(path: $path)`?

- [ ] Recreate the stack.
- [ ] Navigation can't be popped in code.
- [x] `path.removeAll()`
- [ ] Call `dismiss()` repeatedly.

With navigation as data, push is append, pop is remove, and deep links are assignment.

### Why declare `.navigationDestination(for:)` outside lazy containers?

- [ ] It doesn't compile inside them.
- [x] Rows that aren't loaded don't register their destinations, so navigation can fail.
- [ ] Destinations must be on the root view only.
- [ ] It's slower inside them.

Declare each type's destination once, on a view that's always present.

## week-56

### A parent at x = 1 m is scaled 2× uniformly. Its child is at local x = 1 m. Where is the child in world space?

- [ ] x = 1 m
- [ ] x = 4 m
- [x] x = 3 m
- [ ] x = 2 m

The child's local position is scaled by the parent (2 m) and then translated by it (+1 m). World transforms are products down the tree.

### In RealityKit, which way does a default camera look?

- [ ] Along +Z
- [ ] Along −Y
- [x] Along −Z, with +Y up
- [ ] Along +X

Units are meters, +Y is up, and the camera looks down −Z.

## week-57

### Where should a `RealityView` create its entities?

- [ ] In `body`
- [ ] In `update`, so they reflect state
- [x] In the `make` closure, once
- [ ] In the view's `init`

`make` builds the scene once (asynchronously). `update` reconciles existing entities with state and can run many times.

### When does a `RealityView`'s `update` closure run again?

- [ ] Only once
- [ ] Every frame
- [x] When SwiftUI state it reads changes
- [ ] When an entity moves

It tracks dependencies like a body. Per-frame work belongs in systems.

## week-58

### A system moves entities by 0.01 m per update. What's wrong?

- [ ] 0.01 m is too small.
- [ ] Systems can't move entities.
- [x] Speed then depends on frame rate; scale by `context.deltaTime`.
- [ ] It should use physics instead.

Frame times vary. Scale per-frame changes by elapsed time.

### How does RealityKit's ECS give an entity a new behavior?

- [ ] Override `update()`.
- [x] Add a component; systems whose queries match it act on the entity.
- [ ] Subclass `Entity`.
- [ ] Add a SwiftUI modifier.

Components hold data and systems hold behavior, so entities combine behaviors by combining components.

## week-59

### A system writes an entity's position into an `@Observable` model every frame. What's the problem?

- [ ] It's a data race.
- [ ] Observable models can't hold positions.
- [x] Every frame invalidates the SwiftUI views that read it, for state nobody needs at that rate.
- [ ] Nothing.

Keep scene state on entities. Report scene events back as single writes when something meaningful happens.

### Where should app state such as "selected planet" live?

- [x] In SwiftUI state or an observable model, sent into the scene through `update`
- [ ] In UserDefaults
- [ ] In a global variable read by systems
- [ ] On an entity's component only

App state belongs to the app; the scene reflects it.

## week-60

### You need 200 identical trees. What's the right approach?

- [x] Load it once, then `clone(recursive: true)` 199 times.
- [ ] Load it once and add the same entity 200 times.
- [ ] Load the USD file 200 times.
- [ ] Create 200 `ModelEntity`s from scratch.

Clones share mesh and material resources and copy components. An entity has one parent, so adding the same instance repeatedly just moves it.

### What should loading code do if its task is cancelled while a model loads?

- [x] Stop and not add the result to the scene.
- [ ] Crash.
- [ ] Ignore it.
- [ ] Retry the load.

Load asynchronously, handle errors and cancellation, and add content only if the view still wants it.

## week-61

### A metallic sphere looks black. What's missing?

- [ ] A higher roughness
- [ ] A brighter base color
- [x] An environment for it to reflect (image-based lighting)
- [ ] A shadow

Metals have almost no diffuse color; they show what they reflect.

### Which texture should be in a linear (non-sRGB) format?

- [x] Roughness
- [ ] Base color
- [ ] Emissive color
- [ ] All of them

Color textures are sRGB; data textures such as roughness, metallic and normals are linear.

## week-62

### You update a `LowLevelMesh`'s vertices so the shape grows. What else must you update?

- [ ] Nothing.
- [ ] The material.
- [x] The part's bounds, or the mesh can be culled incorrectly.
- [ ] The index buffer.

Bounds drive culling and hit testing. Write indices once and vertices when they change, and keep bounds correct.

### Where should a `LowLevelMesh` vertex layout's offsets come from?

- [ ] RealityKit infers them.
- [ ] The size of each field added up
- [ ] Hand-written constants
- [x] `MemoryLayout<Vertex>.offset(of:)` and `.stride`

Field sizes ignore padding (a `SIMD3<Float>` is 16 bytes). Derive the layout from the Swift type.

## week-63

### An entity's animation restarts every time an unrelated SwiftUI value changes. Likely cause?

- [ ] The animation resource is too short.
- [ ] Animations restart on every frame.
- [x] The animation is started in `RealityView`'s `update`, which reruns on state changes.
- [ ] Two systems own the transform.

Start animations from events, not from SwiftUI updates.

### Two systems both set the same entity's transform each frame. What happens?

- [ ] RealityKit throws an error.
- [ ] RealityKit blends them.
- [x] The last write wins, so the entity jitters or ignores one of them.
- [ ] Both are applied in sequence.

Give each transform one owner.

## week-64

### Which physics mode lets your code move an entity directly while it still pushes dynamic bodies?

- [ ] `.dynamic`
- [x] `.kinematic`
- [ ] `.static`
- [ ] None

Static bodies never move; dynamic bodies are moved by the simulation; kinematic bodies are moved by you and affect others.

### When do two entities with collision filters collide?

- [ ] When they share a group
- [x] When each one's group is in the other's mask
- [ ] When either's group is in the other's mask
- [ ] Always

Filtering checks both directions.

## week-65

### A tap gesture targeted to entities never fires. Which components should you check first?

- [ ] `ModelComponent` and `PhysicsBodyComponent`
- [ ] `OpacityComponent`
- [ ] `Transform` and `AnchoringComponent`
- [x] `CollisionComponent` and `InputTargetComponent`

Hit testing needs a collision shape, and input needs an input target.

### Why turn a drag into a ray-plane intersection?

- [ ] Rays are faster than gestures.
- [x] A 2D point has no depth; intersecting its ray with a plane gives a constrained 3D position.
- [ ] To use physics.
- [ ] Gestures don't report positions.

Keep the grab offset and write positions in world space.

## week-66

### What should the app do on a Mac, which has no AR camera tracking?

- [ ] Crash with a clear message.
- [ ] Hide the app.
- [ ] Use the webcam.
- [x] Guard AR code by platform and offer a non-AR fallback.

Design for missing capabilities, waiting, limited tracking and denial.

### What turns RealityView's scene meters into real room meters on iPhone?

- [x] `.spatialTracking` camera mode with world tracking
- [ ] Physics
- [ ] Setting the scale to 1.
- [ ] A `PerspectiveCamera`

With spatial tracking, anchors place content on real planes, images or objects.

## week-67

### A scene with 5,000 identical rocks is slow. What's the first fix to try?

- [x] Instancing, so they share one draw
- [ ] Smaller textures
- [ ] Physics on every rock
- [ ] More lights

Every entity costs update time and usually a draw call. Instance identical objects.

### Where should you profile RealityKit performance?

- [ ] In the simulator
- [ ] On the Mac only
- [x] On the slowest real device you support, with Instruments
- [ ] In a SwiftUI preview

Simulators don't represent GPU or thermal behavior. Change one thing at a time.

## week-68

### Why is a navigation mesh eroded by the agent's radius?

- [ ] To reduce memory
- [ ] To make A* faster
- [x] So paths keep the agent's body away from walls and obstacles
- [ ] It isn't.

Paths are computed for the agent's center, so walkable space shrinks by its size.

### What does RealityKit 27's navigation leave to you?

- [ ] Planning paths
- [ ] Building the navmesh
- [x] Moving the agent along the path
- [ ] Nothing

It builds navmeshes and plans paths asynchronously; movement is up to you.
