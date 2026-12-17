# Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## week-NN` opens a lecture,
`### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks
that follow are the example: a code block, a `text` diagram, and at most a short caption.

## week-01

### Size

```swift
struct Record { var id: UInt64; var flag: Bool }
MemoryLayout<Record>.size      // 9: 8 for id + 1 for flag
```

### Alignment

```swift
MemoryLayout<UInt8>.alignment   // 1: any address
MemoryLayout<UInt32>.alignment  // 4: address % 4 == 0
MemoryLayout<UInt64>.alignment  // 8: address % 8 == 0
```

### Stride

```swift
struct Record { var id: UInt64; var flag: Bool }
MemoryLayout<Record>.size       // 9
MemoryLayout<Record>.stride     // 16: next element starts 16 bytes later
```

```text
[Record 0: 9 bytes + 7 pad][Record 1: 9 bytes + 7 pad]
0                         16                         32
```

### Padding

```text
struct Loose { flag: UInt8, id: UInt64 }

offset 0       1 ........ 7   8 ............ 15
       [flag]  [interior pad] [       id       ]
```

Reordering fields cannot remove the need for alignment, but putting the widest field first often removes interior padding.

### Field offset

```swift
struct Header { var kind: UInt8; var length: UInt32 }
MemoryLayout<Header>.offset(of: \.kind)    // Optional(0)
MemoryLayout<Header>.offset(of: \.length)  // Optional(4): rounded up to 4
```

## week-02

### Strong reference

```swift
final class Session {}
var a: Session? = Session()   // 1 strong reference
let b = a                     // 2 strong references
a = nil                       // still alive: b owns it
```

### Weak reference

```swift
final class Owner { var child: Child? }
final class Child { weak var owner: Owner? }

var owner: Owner? = Owner()
let child = Child()
child.owner = owner
owner = nil
print(child.owner as Any)     // nil
```

### Unowned reference

```swift
final class Customer { var card: Card?; deinit {} }
final class Card {
    unowned let customer: Customer   // a card never outlives its customer
    init(customer: Customer) { self.customer = customer }
}
```

### Retain cycle

```text
 ┌──────────┐  strong   ┌──────────┐
 │  Parent  │ ────────▶ │  Child   │
 │          │ ◀──────── │          │
 └──────────┘  strong   └──────────┘
 Nothing outside points in, yet both counts stay at 1.
```

```swift
final class Parent { var child: Child? }
final class Child { var parent: Parent? }   // make this `weak` to break the cycle
```

### Capture list

```swift
var count = 1
let captured = { [count] in print(count) }  // copies 1 now
let live = { print(count) }                 // reads the variable later
count = 2
captured()   // 1
live()       // 2
```

## week-03

### Static dispatch

```swift
struct Circle { func area() -> Double { 3.14 } }
let c = Circle()
c.area()     // direct call to Circle.area; can be inlined
```

### Dynamic dispatch

```swift
class Shape { func draw() { print("shape") } }
class Square: Shape { override func draw() { print("square") } }

let s: Shape = Square()
s.draw()     // "square": chosen at runtime through Shape's vtable
```

### Protocol witness

```swift
protocol Named { var name: String { get } }
struct User: Named { var name: String }   // User.name is the witness

// Witness table for (User, Named):
//   name.getter → User.name.getter
```

### Existential

```swift
protocol Shape { func area() -> Double }
struct Circle: Shape { var r: Double; func area() -> Double { 3.14 * r * r } }
struct Square: Shape { var s: Double; func area() -> Double { s * s } }

let shapes: [any Shape] = [Circle(r: 1), Square(s: 2)]  // two different boxed types
let total = shapes.reduce(0) { $0 + $1.area() }
```

### Specialization

```swift
func sum<T: Numeric>(_ xs: [T]) -> T { xs.reduce(0, +) }

sum([1, 2, 3])        // compiler can emit sum<Int>, where + is a direct add
sum([1.5, 2.5])       // and a separate sum<Double>
```

### Devirtualization

```swift
final class Counter {               // final: no subclass can override
    var value = 0
    func increment() { value += 1 }
}
let c = Counter()
c.increment()   // known implementation, so a direct (inlinable) call
```

## week-04

### Value semantics

```swift
var a = [1, 2, 3]
var b = a
b.append(4)
print(a)   // [1, 2, 3]: unchanged
print(b)   // [1, 2, 3, 4]
```

### Shared storage

```text
var a = [1, 2, 3]
var b = a

a ─┐
   ├──▶ heap buffer [1, 2, 3]   (refcount 2)
b ─┘
```

### Unique reference

```swift
final class Storage { var items: [Int] = [] }
struct Bag {
    private var storage = Storage()
    mutating func append(_ x: Int) {
        if !isKnownUniquelyReferenced(&storage) {   // shared: copy first
            let copy = Storage(); copy.items = storage.items; storage = copy
        }
        storage.items.append(x)
    }
}
```

### Count

```swift
var xs: [Int] = []
xs.reserveCapacity(10)
xs.append(7)
print(xs.count)      // 1
```

### Capacity

```swift
var xs: [Int] = []
xs.reserveCapacity(10)
print(xs.capacity >= 10)   // true: slots allocated
print(xs.count)            // 0: none initialized
```

```text
[ 7 | 2 | 9 | · | · | · ]
 └── count = 3 ──┘
 └────── capacity = 6 ───┘
```

## week-05

### Borrowing

```swift
struct Token: ~Copyable { var id: Int }

func inspect(_ t: borrowing Token) { print(t.id) }

let t = Token(id: 1)
inspect(t)
inspect(t)     // fine: borrowing leaves t with the caller
```

### Consuming

```swift
struct Token: ~Copyable { var id: Int }

func redeem(_ t: consuming Token) { print("redeemed", t.id) }

func use() {
    let t = Token(id: 1)
    redeem(t)
    // redeem(t)   // error: 't' used after consume
}
```

### inout

```swift
func double(_ x: inout Int) { x *= 2 }

var n = 5
double(&n)
print(n)   // 10
```

### Exclusivity

```swift
func add(_ a: inout Int, _ b: inout Int) { a += b }

var n = 1
// add(&n, &n)   // error: overlapping accesses to 'n'
var m = n
add(&n, &m)     // fine: different storage
```

### Copyable and noncopyable

```swift
struct Ticket: ~Copyable { let seat: String }

func use() {
    let a = Ticket(seat: "12A")
    let b = a          // a move, not a copy
    // print(a.seat)   // error: 'a' used after consume
    print(b.seat)
}
```

### consume operator

```swift
func send() {
    let buffer = [1, 2, 3]
    let sent = consume buffer   // buffer's lifetime ends here
    // print(buffer)            // error: 'buffer' used after consume
    print(sent)
}
```

## week-06

### File descriptor

```text
process fd table
  0 ─▶ stdin
  1 ─▶ stdout
  2 ─▶ stderr
  3 ─▶ /tmp/log.txt   ← open() returned 3
```

### Owned handle

```swift
import Foundation

struct FileHandleBox: ~Copyable {
    let fd: Int32                 // this value must close it
    init?(path: String) {
        let fd = open(path, O_RDONLY)
        guard fd >= 0 else { return nil }
        self.fd = fd
    }
    deinit { close(fd) }
}
```

### Move

```swift
struct Socket: ~Copyable { let fd: Int32 }

func handOff() {
    let first = Socket(fd: 3)
    let second = first        // ownership moves; `first` is no longer usable
    _ = second.fd
}
```

### RAII

```swift
struct Lock: ~Copyable {
    init() { print("acquire") }
    deinit { print("release") }   // runs when the owner's lifetime ends
}

func work() {
    let lock = Lock()
    _ = lock
    print("critical section")
}   // prints: acquire, critical section, release
work()
```

### discard self

```swift
import Foundation

struct OwnedFD: ~Copyable {
    let fd: Int32
    consuming func release() -> Int32 {
        let fd = self.fd
        discard self          // deinit (which would close fd) does not run
        return fd             // the caller now owns the descriptor
    }
    deinit { close(fd) }
}
```

## week-07

### Contiguous storage

```text
[Int32] with stride 4:

address  base+0   base+4   base+8   base+12
         [  10  ] [  20  ] [  30  ] [  40  ]
```

### Span

```swift
let numbers = [10, 20, 30, 40]
let span = numbers.span        // read-only view, no copy
var total = 0
for i in span.indices { total += span[i] }
print(total)                   // 100
```

### Lifetime dependency

```swift
func firstTwo(_ xs: [Int]) -> Int {
    let span = xs.span        // depends on xs
    return span[0] + span[1]
}
// Returning `span` from the function would be an error:
// it cannot outlive the array it views.
```

### InlineArray

```swift
struct RGB { var channels: InlineArray<3, UInt8> = [255, 128, 0] }

MemoryLayout<RGB>.size   // 3: the bytes live inside the struct, no heap buffer
```

## week-08

### Allocation

```swift
let p = UnsafeMutablePointer<Int>.allocate(capacity: 4)
// 4 slots reserved; none holds an Int yet
p.deallocate()
```

### Initialization

```swift
let p = UnsafeMutablePointer<Int>.allocate(capacity: 1)
p.initialize(to: 42)      // slot was empty: start a value's lifetime
print(p.pointee)          // 42
p.deinitialize(count: 1)
p.deallocate()
```

### Assignment

```swift
let p = UnsafeMutablePointer<String>.allocate(capacity: 1)
p.initialize(to: "old")
p.pointee = "new"          // assignment: "old" is destroyed, then replaced
p.deinitialize(count: 1)
p.deallocate()
```

### Deinitialization

```swift
let p = UnsafeMutablePointer<String>.allocate(capacity: 2)
p.initialize(repeating: "x", count: 2)
p.deinitialize(count: 2)    // strings released; slots empty again
p.deallocate()
```

### Deallocation

```text
allocate ─▶ initialize ─▶ use ─▶ deinitialize ─▶ deallocate
 (raw)        (value)                 (raw)        (gone)
```

### Binding

```swift
let raw = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 8)
let ints = raw.bindMemory(to: UInt32.self, capacity: 2)  // now bound to UInt32
ints.initialize(repeating: 0, count: 2)
raw.deallocate()
```

## week-09

### Cursor

```text
bytes   [0A 0B 0C 0D 0E 0F]
index    0  1  2  3  4  5
               ▲
            cursor = 2: the next read returns 0C
```

### Remaining length

```swift
struct Reader {
    let bytes: [UInt8]
    var cursor = 0
    var remaining: Int { bytes.count - cursor }   // never negative while cursor <= count
}
```

### Endianness

```text
UInt32 0x0A0B0C0D in memory, lowest address first:

little-endian  0D 0C 0B 0A
big-endian     0A 0B 0C 0D   (network byte order)
```

```swift
UInt32(0x0A0B0C0D).bigEndian   // byte-swapped on little-endian machines
```

### Checksum

```swift
func checksum(_ bytes: [UInt8]) -> UInt8 {
    bytes.reduce(0, &+)        // wrapping sum
}
checksum([1, 2, 3])            // 6
checksum([3, 2, 1])            // 6 too: reordering goes undetected
```

## week-10

### Short read or write

```swift
import Foundation

func writeAll(_ fd: Int32, _ bytes: [UInt8]) -> Bool {
    var offset = 0
    while offset < bytes.count {
        let n = bytes[offset...].withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
        if n < 0 { if errno == EINTR { continue }; return false }
        offset += n          // may be less than what was left
    }
    return true
}
```

### EOF

```swift
import Foundation

var buffer = [UInt8](repeating: 0, count: 4096)
let n = read(0, &buffer, buffer.count)
if n == 0 { print("end of input") }     // not an error
```

### EINTR

```swift
import Foundation

func readRetrying(_ fd: Int32, _ buffer: UnsafeMutableRawPointer, _ count: Int) -> Int {
    while true {
        let n = read(fd, buffer, count)
        if n < 0 && errno == EINTR { continue }   // interrupted before any byte: retry
        return n
    }
}
```

### EAGAIN

```text
nonblocking read() ─▶ -1, errno = EAGAIN
        │
        └──▶ register fd for readability ─▶ wait ─▶ read() again
             (not: loop calling read() immediately)
```

### errno

```swift
import Foundation

if open("/no/such/file", O_RDONLY) < 0 {
    let code = errno             // read it right away
    print(String(cString: strerror(code)))   // "No such file or directory"
}
```

## week-11

### Directory entry

```text
directory /home/ana
  name        → object
  "notes.txt" → inode 812 (regular file)
  "photos"    → inode 905 (directory)
```

### Symbolic link

```text
/usr/bin/python3  ──▶ "python3.12"     (the link stores a path)
                         │
/usr/bin/python3.12  ◀───┘             (resolved on open)
```

### Metadata

```swift
import Foundation

var info = stat()
if stat("/etc/hosts", &info) == 0 {
    print(info.st_size, info.st_mode & S_IFMT == S_IFREG)  // size, is a regular file
}
```

### TOCTOU

```text
process                         attacker
access("/tmp/out", W_OK) ✓
                                rm /tmp/out
                                ln -s /etc/passwd /tmp/out
open("/tmp/out", O_WRONLY)  ──▶ opens /etc/passwd
```

Fix: open first, then check the open descriptor with `fstat`.

### Descriptor-relative operation

```swift
import Foundation

let dir = open("/var/data", O_RDONLY | O_DIRECTORY)
let fd = openat(dir, "report.csv", O_RDONLY)   // resolved inside `dir`, even if /var/data is renamed
```

## week-12

### Virtual address

```text
process A  0x1000_0000 ─┐
                         ├──▶ same physical page
process B  0x7f00_2000 ─┘
```

### Page

```swift
import Foundation

print(getpagesize())     // 16384 on Apple silicon, 4096 on most x86 systems
```

### Page fault

```text
p[0] read ─▶ page not resident ─▶ fault ─▶ OS reads file block into RAM
                                        ─▶ maps page ─▶ read retried, succeeds
```

### Mapping lifetime

```swift
import Foundation

let fd = open("/etc/hosts", O_RDONLY)
let size = 64
if let base = mmap(nil, size, PROT_READ, MAP_PRIVATE, fd, 0), base != MAP_FAILED {
    print(base.load(as: UInt8.self))   // valid here
    munmap(base, size)                 // after this, any access is invalid
}
close(fd)
```

### Anonymous mapping

```swift
import Foundation

let size = 1 << 20
let p = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0)
// fd -1: no file; pages start zero-filled
if let p, p != MAP_FAILED { munmap(p, size) }
```

## week-13

### Argument vector

```swift
import Foundation

let p = Process()
p.executableURL = URL(fileURLWithPath: "/bin/ls")
p.arguments = ["-l", "my file; rm -rf ~"]   // one literal argument, never parsed by a shell
```

### Pipe

```text
parent                          child
write end ──▶ [ kernel buffer ] ──▶ read end (its stdin)
write() blocks when the buffer is full
```

### Exit status

```swift
import Foundation

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/false")
try p.run()
p.waitUntilExit()
print(p.terminationReason == .exit, p.terminationStatus)   // true 1
```

### Reaping

```text
child exits ─▶ zombie (status kept) ─▶ parent calls waitpid ─▶ entry freed
```

## week-14

### Byte stream

```text
sender writes:  "GET / HTTP/1.1\r\n"   "Host: a\r\n\r\n"
read() #1:      "GET / HT"
read() #2:      "TP/1.1\r\nHost: a\r\n\r\n"
```

Boundaries of `read` calls say nothing about message boundaries.

### Framing

```text
length-prefixed:  [00 05] h e l l o [00 02] h i
delimiter-based:  hello\n hi\n
```

### Incremental parser

```swift
struct LineParser {
    private var pending: [UInt8] = []
    mutating func feed(_ bytes: [UInt8]) -> [String] {
        pending += bytes
        var lines: [String] = []
        while let nl = pending.firstIndex(of: 10) {
            lines.append(String(decoding: pending[..<nl], as: UTF8.self))
            pending.removeSubrange(...nl)
        }
        return lines            // a partial line stays in `pending`
    }
}
```

### CRLF

```text
G E T ␣ / ␣ H T T P / 1 . 1 \r \n
H o s t : ␣ a              \r \n
                           \r \n   ← blank line: headers end
```

## week-15

### Readiness

```text
kqueue says "fd 7 readable"
  ─▶ read() returns some bytes (maybe 10, maybe 10 000)
  ─▶ request still incomplete? keep state, wait again
```

### Reactor

```text
        ┌────────────── event loop ──────────────┐
        │ wait(kqueue) ─▶ [fd 5 readable, fd 9 writable]
        │      │
        │      ├─▶ conn[5].onReadable()  (advance state machine)
        │      └─▶ conn[9].onWritable()
        └────────────────────────────────────────┘
```

### Backpressure

```text
client ─▶ reader ─▶ [ queue: 64/64 full ] ─▶ slow writer
              ▲
              └── stop reading the socket until the queue drains
```

### Watermarks

```text
buffered bytes
 64 KiB ─ high ── pause reading here
                │  no toggling in between
 16 KiB ─ low ─── resume reading here
```

### Fairness budget

```swift
func serve(_ conn: inout [UInt8], budget: Int = 16) -> Int {
    var handled = 0
    while handled < budget, !conn.isEmpty {   // at most 16 per turn
        conn.removeFirst()
        handled += 1
    }
    return handled                            // then give other connections a turn
}
```

## week-16

### ABI

```text
arm64 call  add(a: Int, b: Int) -> Int
  a → x0, b → x1, result → x0
Changing this agreement breaks already compiled callers.
```

### Pointer/count pair

```swift
let bytes: [UInt8] = [1, 2, 3]
bytes.withUnsafeBufferPointer { buf in
    // buf.baseAddress + buf.count: valid only inside this closure
    print(buf.count)
}
```

### Callback

```swift
import Foundation

var values: [Int32] = [3, 1, 2]
qsort(&values, values.count, MemoryLayout<Int32>.size) { a, b in
    let x = a!.load(as: Int32.self), y = b!.load(as: Int32.self)
    return x < y ? -1 : (x > y ? 1 : 0)
}
print(values)   // [1, 2, 3]
```

### Context pointer

```text
Swift object ──Unmanaged.toOpaque()──▶ void *ctx ──▶ C library
C library ──callback(ctx)──▶ Unmanaged.fromOpaque(ctx) ──▶ same Swift object
```

### Unmanaged

```swift
final class Handler { func fire() { print("fired") } }

let ctx = Unmanaged.passRetained(Handler()).toOpaque()   // +1, now a raw pointer
let back = Unmanaged<Handler>.fromOpaque(ctx)
back.takeUnretainedValue().fire()
back.release()                                           // balance the +1
```

## week-17

### Constructor

```cpp
struct Buffer {
    explicit Buffer(size_t n) : data(new uint8_t[n]), size(n) {}   // acquires memory
    uint8_t *data;
    size_t size;
};
```

### Destructor

```cpp
struct Buffer {
    explicit Buffer(size_t n) : data(new uint8_t[n]) {}
    ~Buffer() { delete[] data; }      // runs automatically at end of scope
    uint8_t *data;
};
```

### RAII

```cpp
void append(const char *path) {
    std::ofstream out(path, std::ios::app);   // opens
    out << "line\n";
}                                             // closes here, even if << throws
```

### Invalidated reference

```cpp
std::vector<int> v = {1, 2, 3};
int &first = v[0];
v.push_back(4);        // may reallocate the buffer
// first now dangles: reading it is undefined behavior
```

```text
before  v ─▶ [1 2 3]        first ─▶ v[0]
after   v ─▶ [1 2 3 4]      first ─▶ freed memory
```

## week-18

### SIL

```text
swiftc -emit-sil main.swift

  %3 = load [copy] %2 : $*String      // ownership is explicit
  %4 = class_method %1 : $Shape, #Shape.draw   // vtable dispatch
  destroy_value %3 : $String
```

### LLVM IR

```text
swiftc -emit-ir main.swift

define swiftcc i64 @"$s4main3addyS2i_SitF"(i64 %0, i64 %1) {
  %3 = add i64 %1, %0
  ret i64 %3
}
```

### Assembly

```text
swiftc -O -emit-assembly main.swift     (arm64)

_$s4main3addyS2i_SitF:
    add  x0, x1, x0
    ret
```

### ABI stability

```text
App built with Swift 5.0 ─▶ calls libswiftCore in the OS
macOS update ships newer libswiftCore ─▶ the same app binary still runs
```

### Library evolution (resilience)

```swift
// In a library built with -enable-library-evolution:
public struct Config {           // clients ask the library for size and fields at runtime
    public var retries: Int
}

@frozen public struct Point {    // layout promised forever: clients may inline it
    public var x: Double, y: Double
}
```

## week-19

### State machine

```swift
enum Door {
    case closed, open, locked
    func handle(_ event: String) -> Door {
        switch (self, event) {
        case (.closed, "open"):   return .open
        case (.open, "close"):    return .closed
        case (.closed, "lock"):   return .locked
        case (.locked, "unlock"): return .closed
        default:                  return self   // event ignored in this state
        }
    }
}
```

### Debounce

```text
raw pin   ▁▁█▁█▁██████████▁▁
             bounce (ms)
reported  ▁▁▁▁▁▁▁█████████▁▁   one press, after the level stays stable
```

### Generation

```swift
struct Sensor {
    var generation = 0
    mutating func startRequest() -> Int { generation += 1; return generation }
    func handleResult(from gen: Int) {
        guard gen == generation else { return }   // stale reply from an older request
        print("use result")
    }
}
```

### Memory-mapped I/O

```text
address 0x4000_0000  GPIO_OUT   write 1 → LED on
address 0x4000_0004  GPIO_IN    read      → current button level
```

### Volatile access

```text
stores to LED register 0x4000_0000:  1, 0, 1
  ordinary pointer stores  → the compiler may keep only the last one
  volatile stores          → three bus writes, in this order
```

In C this is a `volatile uint32_t *`; in Swift it comes from the target's toolchain or support library.

## week-20

### Module

```wat
(module
  (memory 1)
  (func $add (param i32 i32) (result i32)
    local.get 0
    local.get 1
    i32.add)
  (export "add" (func $add)))
```

### Import

```wat
(module
  (import "env" "log" (func $log (param i32)))   ;; provided by the host
  (func (export "run") (call $log (i32.const 42))))
```

### Export

```js
const { instance } = await WebAssembly.instantiate(bytes, imports);
instance.exports.add(2, 3);   // 5
```

### Linear memory

```text
memory (1 page = 64 KiB)
offset  0 ............ 1024 .............. 65535 │ 65536 → trap
        [ data ...  ] [ heap ... ]               │
```

### WAT

```wat
(func $double (param $x i32) (result i32)
  local.get $x
  i32.const 2
  i32.mul)
```

## week-21

### Host and target

```text
host:   arm64 macOS laptop   (runs swift build)
target: wasm32-unknown-wasip1 (runs the produced .wasm)
```

### Swift SDK

```bash
swift sdk list
swift build --swift-sdk wasm32-unknown-wasip1
```

### WASI

```swift
// Compiled for WASI, ordinary Foundation-free I/O becomes WASI calls:
print("hello")          // fd_write on stdout, provided by the runtime
```

### Capability

```bash
wasmtime run --dir ./data app.wasm   # the module may open files only under ./data
```

## week-22

### DOM

```text
document
 └─ html
     └─ body
         ├─ h1 "Score"
         └─ button#start "Start"
```

### Bridge

```swift
import JavaScriptKit

let document = JSObject.global.document
let title = document.createElement("h1")
title.innerText = "Hello from Swift"
_ = document.body.appendChild(title)
```

### Typed-array view

```js
const buffer = new ArrayBuffer(8);
const bytes = new Uint8Array(buffer);        // 8 elements
const words = new Uint32Array(buffer);       // 2 elements, same bytes
words[0] = 1;
bytes[0];   // 1 on little-endian hosts
```

### Callback ownership

```swift
import JavaScriptKit

let onClick = JSClosure { _ in print("clicked"); return .undefined }
button.onclick = .object(onClick)   // JS now calls it; keep `onClick` alive while it may fire
```

## week-23

### State

```swift
struct World {
    var tick: UInt64
    var positions: [SIMD2<Int32>]
    var rngState: UInt64      // the random source is part of the state too
}
```

### Tick

```swift
mutating func step(_ input: Input) {   // one tick: fixed input, fixed rule
    tick += 1
    for i in positions.indices { positions[i] &+= input.direction }
}
```

### Determinism

```text
state₀ + [input₁, input₂, input₃] ─▶ state₃
replay on another machine ──────────▶ same state₃, byte for byte
```

### Canonical serialization

```swift
func encode(_ w: World) -> [UInt8] {
    var out: [UInt8] = []
    withUnsafeBytes(of: w.tick.littleEndian) { out += $0 }   // fixed order and endianness
    for p in w.positions {
        withUnsafeBytes(of: p.x.littleEndian) { out += $0 }
        withUnsafeBytes(of: p.y.littleEndian) { out += $0 }
    }
    return out
}
```

## week-24

### Crossing overhead

```text
1 000 calls × (enter Wasm + convert args + return) ≫ 1 call × useful work on 1 000 items
```

### Batch

```js
// One crossing for 1000 points instead of 1000 crossings:
const ptr = exports.alloc(1000 * 8);
new Float32Array(exports.memory.buffer, ptr, 2000).set(points);
exports.update(ptr, 1000);
```

### Latency

```text
click ──────── 12 ms ───────▶ frame shows the result
```

### Throughput

```text
240 000 particles updated per second on a 2023 laptop, Safari 18, release build
```

## week-25

### Interface version

```swift
@_cdecl("abi_version")
public func abiVersion() -> Int32 { 2 }   // host refuses to run a module with another version
```

### Host contract

```text
module imports  env.now() -> f64, env.log(ptr, len)
memory          strings are UTF-8, (ptr, len), valid only during the call
errors          functions return 0 on success, negative codes on failure
```

### MIME type

```text
HTTP/1.1 200 OK
Content-Type: application/wasm     ← required by WebAssembly.instantiateStreaming
```

### Deployment gate

```text
✓ module size ≤ 2 MiB (gzip)
✓ served as application/wasm
✓ abi_version() == host's expected version
✓ cold start ≤ 300 ms on the reference device
```

## week-26

### Vector

```swift
import simd

let move = SIMD3<Float>(3, 0, 4)   // 3 along x, 4 along z
length(move)                       // 5
```

### Basis

```text
        y
        │
        │
        └──── x
       ╱
      z        v = (2, 1, 0) means 2·x̂ + 1·ŷ + 0·ẑ
```

### Dot product

```swift
import simd

let forward = SIMD3<Float>(0, 0, -1)
let toTarget = normalize(SIMD3<Float>(1, 0, -1))
dot(forward, toTarget)   // ≈ 0.707: target is 45° off forward
```

### Cross product

```swift
import simd

cross(SIMD3<Float>(1, 0, 0), SIMD3<Float>(0, 1, 0))   // (0, 0, 1)
```

### Normalization

```swift
import simd

let v = SIMD3<Float>(3, 0, 4)
let unit = normalize(v)    // (0.6, 0, 0.8), length 1
// normalize(.zero) is NaN: check the length first
```

## week-27

### Homogeneous coordinates

```swift
import simd

let translate = simd_float4x4(columns: (
    [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [5, 0, 0, 1]))
translate * SIMD4<Float>(1, 2, 3, 1)   // (6, 2, 3, 1): a point moves
translate * SIMD4<Float>(1, 2, 3, 0)   // (1, 2, 3, 0): a direction does not
```

### Clip space

```text
point (x, y, z, w) = (0.5, -2.0, 1.0, 1.5)
  -w ≤ x ≤ w   ✓
  -w ≤ y ≤ w   ✗  (-2.0 < -1.5) → outside, clipped
  0 ≤ z ≤ w    ✓
```

### Perspective divide

```swift
let clip = SIMD4<Float>(2, 1, 3, 4)
let ndc = SIMD3<Float>(clip.x, clip.y, clip.z) / clip.w   // (0.5, 0.25, 0.75)
```

### Clipping

```text
      view volume edge
           │
  A ●──────┼──────● B        A inside, B outside
           ●  new vertex C at the crossing; keep segment A–C
```

## week-28

### Edge function

```swift
func edge(_ a: SIMD2<Float>, _ b: SIMD2<Float>, _ p: SIMD2<Float>) -> Float {
    (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
}
edge([0, 0], [4, 0], [1, 1])   //  4: left of a→b
edge([0, 0], [4, 0], [1, -1])  // -4: right of a→b
```

### Barycentric weights

```text
          c
         ╱ ╲
        ╱ p ╲        p = 0.2·a + 0.3·b + 0.5·c
       ╱     ╲       all ≥ 0 and sum = 1 → p is inside
      a───────b
```

### Sample position

```text
pixel (2, 1) covers [2, 3) × [1, 2)
sample at (2.5, 1.5) ●
```

### Shared-edge rule

```text
   ┌───────┐
   │ T1   ╱│   a sample exactly on the diagonal belongs to one triangle only:
   │    ╱  │   with the top-left rule, the triangle whose top or left edge it is
   │  ╱ T2 │
   └───────┘
```

## week-29

### Depth buffer

```swift
var depth = [Float](repeating: 1, count: width * height)   // cleared to "far"

func plot(_ i: Int, z: Float) -> Bool {
    guard z < depth[i] else { return false }   // something nearer is already there
    depth[i] = z
    return true
}
```

### Depth convention

```swift
let desc = MTLDepthStencilDescriptor()
desc.depthCompareFunction = .less      // smaller is nearer
desc.isDepthWriteEnabled = true
// and clear the depth attachment to 1.0
```

### Perspective-correct interpolation

```text
screen-space lerp at t:
  u/w   = lerp(u0/w0, u1/w1, t)
  1/w   = lerp(1/w0,  1/w1,  t)
  u     = (u/w) / (1/w)            ← correct on the 3D surface
```

### Texture coordinates

```text
(0,0) ───────── (1,0)
  │   texture     │      u = 1.25 with repeat  → samples u = 0.25
  │               │      u = 1.25 with clamp   → samples u = 1.0
(0,1) ───────── (1,1)
```

## week-30

### Device

```swift
import Metal

let device = MTLCreateSystemDefaultDevice()!
print(device.name)
```

### Command queue

```swift
let queue = device.makeCommandQueue()!   // create once, reuse every frame
```

### Command buffer

```swift
let commands = queue.makeCommandBuffer()!
// … encode work …
commands.commit()
commands.waitUntilCompleted()
if let error = commands.error { print(error) }
```

### Compute pipeline state

```swift
let library = device.makeDefaultLibrary()!
let function = library.makeFunction(name: "add_arrays")!
let pipeline = try device.makeComputePipelineState(function: function)   // compile once
```

### Compute kernel

```metal
kernel void add_arrays(device const float *a [[buffer(0)]],
                       device const float *b [[buffer(1)]],
                       device float *out      [[buffer(2)]],
                       uint i [[thread_position_in_grid]]) {
    out[i] = a[i] + b[i];
}
```

## week-31

### Field offset

```swift
struct Vertex { var position: SIMD3<Float>; var color: SIMD4<Float> }
MemoryLayout<Vertex>.offset(of: \.position)   // Optional(0)
MemoryLayout<Vertex>.offset(of: \.color)      // Optional(16)
```

### Element stride

```swift
struct Vertex { var position: SIMD3<Float>; var color: SIMD4<Float> }
MemoryLayout<Vertex>.stride   // 32: the GPU must step by exactly this
```

### Storage mode

```swift
let shared  = device.makeBuffer(length: 4096, options: .storageModeShared)   // CPU and GPU
let gpuOnly = device.makeBuffer(length: 4096, options: .storageModePrivate)  // GPU only
```

### Data race

```text
CPU writes buffer[0..<100]  ─┐
                             ├─ same bytes, no ordering → data race
GPU reads  buffer[0..<100]  ─┘
Fix: write before commit, or wait for completion before writing again.
```

## week-32

### Grid

```swift
encoder.dispatchThreads(MTLSize(width: 1_000_000, height: 1, depth: 1),
                        threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1))
```

### Threadgroup

```text
grid of 1 024 threads, threadgroup size 256

[ group 0: 0…255 ][ group 1: 256…511 ][ group 2 ][ group 3 ]
   shares its own threadgroup memory
```

### Barrier

```metal
threadgroup float scratch[256];
scratch[lid] = input[gid];
threadgroup_barrier(mem_flags::mem_threadgroup);   // all writes above are visible below
float neighbor = scratch[(lid + 1) % 256];
```

### Reduction

```text
[3 1 4 1 5 9 2 6]
  4   5   14  8      step 1: pairs
    9      22        step 2
       31            step 3: log₂(8) steps
```

### Identity value

```metal
float value = (gid < count) ? input[gid] : 0.0;   // 0 for out-of-range threads in a sum
```

## week-33

### Vertex stage

```metal
vertex float4 vertex_main(uint id [[vertex_id]],
                          constant float2 *positions [[buffer(0)]]) {
    return float4(positions[id], 0, 1);   // clip-space position
}
```

### Rasterization

```text
triangle in screen space ─▶ hardware tests sample positions ─▶ one fragment per covered sample
```

### Fragment stage

```metal
fragment float4 fragment_main() {
    return float4(1, 0.5, 0, 1);   // orange for every covered sample
}
```

### Attachment

```swift
let pass = MTLRenderPassDescriptor()
pass.colorAttachments[0].texture = drawable.texture   // .bgra8Unorm
pass.depthAttachment.texture = depthTexture           // .depth32Float
```

### Load and store actions

```swift
pass.colorAttachments[0].loadAction = .clear
pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
pass.colorAttachments[0].storeAction = .store        // keep: it will be shown
pass.depthAttachment.storeAction = .dontCare         // depth not needed after the pass
```

## week-34

### Frame in flight

```text
CPU   [ encode F1 ][ encode F2 ][ encode F3 ] wait…
GPU          [ run F1   ][ run F2   ][ run F3 ]
              F2 and F3 are in flight while F1 runs
```

### Resource slot

```swift
let maxFramesInFlight = 3
let uniformBuffers = (0..<maxFramesInFlight).map { _ in
    device.makeBuffer(length: MemoryLayout<Uniforms>.stride, options: .storageModeShared)!
}
```

### Ring buffer

```text
frame:  0  1  2  3  4  5
slot:   0  1  2  0  1  2     slot 0 is reused at frame 3, after frame 0 completed
```

### Completion

```swift
let semaphore = DispatchSemaphore(value: 3)
semaphore.wait()                                   // a slot is free
commandBuffer.addCompletedHandler { _ in semaphore.signal() }   // GPU is done with it
commandBuffer.commit()
```

## week-35

### Frame budget

```text
120 Hz → 1000 / 120 = 8.3 ms per frame
  CPU encode 2.1 ms │ GPU 5.4 ms │ headroom 0.8 ms
```

### Percentile

```swift
let frameTimes: [Double] = [8, 8, 9, 8, 21, 8, 9, 8, 8, 30]
let sorted = frameTimes.sorted()
let p95 = sorted[Int(Double(sorted.count - 1) * 0.95)]   // 21: ignores the single worst spike
```

### Bottleneck

```text
CPU encode 3 ms │ GPU 11 ms │ budget 8.3 ms
                  ▲ the GPU limits the frame rate: speeding up the CPU changes nothing
```

### A/B comparison

```text
           baseline    change     same device, scene, build mode, 300 frames
p50        7.9 ms      6.1 ms
p95       10.4 ms      7.2 ms
```

## week-36

### Surface normal

```swift
import simd

// Normal of triangle (a, b, c), counter-clockwise winding:
func normal(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>) -> SIMD3<Float> {
    normalize(cross(b - a, c - a))
}
```

### Lambertian diffuse term

```swift
import simd

let n = SIMD3<Float>(0, 1, 0)                 // surface faces up
let l = normalize(SIMD3<Float>(1, 1, 0))      // light from 45°
max(0, dot(n, l))                             // ≈ 0.707
```

### Linear color

```text
average of black (0) and white (1):
  in linear light   0.5     → displays as a mid grey (sRGB ≈ 0.74)
  in sRGB values    0.5     → too dark when treated as light
```

### Transfer function

```swift
import Foundation

func srgbEncode(_ linear: Float) -> Float {
    linear <= 0.0031308 ? 12.92 * linear : 1.055 * pow(linear, 1 / 2.4) - 0.055
}
srgbEncode(0.5)   // ≈ 0.735
```

## week-37

### AABB

```swift
struct AABB {
    var min: SIMD3<Float>, max: SIMD3<Float>
    func contains(_ p: SIMD3<Float>) -> Bool {
        all(p .>= min) && all(p .<= max)
    }
}
```

### BVH

```text
            [ root box ]
           ╱            ╲
     [ left box ]    [ right box ]
      ╱      ╲          ╱     ╲
   tri 0   tri 1     tri 2   tri 3
A ray that misses the left box skips tri 0 and tri 1.
```

### Ray parameter

```swift
import simd

let origin = SIMD3<Float>(0, 0, 0)
let direction = SIMD3<Float>(0, 0, -1)
let t: Float = 5
let hit = origin + t * direction    // (0, 0, -5); t < 0 would be behind the camera
```

### Slab

```text
x-slab: min.x ≤ x ≤ max.x       t_enter = max of the three entry t's
y-slab: min.y ≤ y ≤ max.y       t_exit  = min of the three exit t's
z-slab: min.z ≤ z ≤ max.z       hit if t_enter ≤ t_exit and t_exit ≥ 0
```

## week-38

### Boundary

```text
[ SwiftUI view ] │ [ core simulation ] │ [ Metal renderer ]
                 ▲                     ▲
       value types in/out     vertex buffers, frame index
```

### Contract

```swift
protocol Renderer {
    /// Called on the main actor, once per frame. `snapshot` is valid only during the call.
    /// Throws `RenderError.deviceLost`; after that, no further calls are made.
    func draw(_ snapshot: borrowing FrameSnapshot) throws
}
```

### Vertical slice

```text
tap ─▶ SwiftUI ─▶ core.step() ─▶ snapshot ─▶ Metal draw ─▶ pixel changes
one small feature, every boundary crossed
```

### Adapter

```swift
struct MetalRendererAdapter: Renderer {      // platform API on one side,
    let view: MTKView                        // the core's protocol on the other
    func draw(_ snapshot: borrowing FrameSnapshot) throws { /* encode with Metal */ }
}
```

### Composition root

```swift
@main struct App: SwiftUI.App {
    let core = Simulation(seed: 42)                 // concrete types are chosen here only
    let renderer = MetalRendererAdapter(view: MTKView())
    var body: some Scene { WindowGroup { ContentView(core: core, renderer: renderer) } }
}
```

## week-39

### Differential test

```swift
@Test(arguments: 0..<1000)
func rasterizersAgree(seed: Int) {
    let triangle = Triangle.random(seed: seed)
    #expect(cpuRasterize(triangle) == gpuRasterize(triangle))
}
```

### Oracle

```text
your sqrt(2)          1.41421354
oracle: Double sqrt   1.4142135623730951   (independent, trusted reference)
```

### Tolerance

```swift
#expect(abs(measured - expected) <= 1e-5 * abs(expected))   // relative: suits Float math
#expect(abs(pixel - reference) <= 1)                          // 1 level of 255: suits 8-bit color
```

### Artifact manifest

```json
{
  "artifact": "renderer.wasm",
  "sha256": "9f2c…",
  "source": "git 6cc7a4a",
  "toolchain": "swift-6.2-RELEASE",
  "tests": "142 passed"
}
```

## week-40

### Reproducibility

```bash
git checkout 6cc7a4a
swift build -c release --swift-sdk wasm32-unknown-wasip1
shasum -a 256 .build/release/App.wasm    # compare with the manifest
```

### Evidence claim

```text
✗ "The renderer is fast."
✓ "On an M3 MacBook Air, release build, the 10k-triangle scene renders at p95 6.1 ms."
```

### Invariant

```swift
struct Reader {
    private(set) var cursor = 0
    let bytes: [UInt8]
    mutating func skip(_ n: Int) {
        precondition(n <= bytes.count - cursor)   // keep cursor <= count, always
        cursor += n
    }
}
```

### Maintenance risk

```text
// Assumes 16 KiB pages (Apple silicon). Undocumented, untested on x86.
let pageSize = 16_384
                       ↑ a hidden platform assumption: the next port breaks silently
```

### Unaided explanation

```text
Without notes: "Stride is size rounded up to alignment, so an array of
{UInt64, UInt8} uses 16 bytes per element, not 9."
```

## week-41

### View value

```swift
struct Badge: View {
    let count: Int                // a few bytes: cheap to create and throw away
    var body: some View { Text("\(count)") }
}
```

### Identity

```swift
struct Counter: View {
    @State private var taps = 0   // attached to this Counter's identity
    var body: some View { Button("\(taps)") { taps += 1 } }
}
```

### Structural identity

```swift
if isCompact {
    Counter()        // identity: first branch
} else {
    Counter()        // identity: second branch, a different view; its taps start at 0
}
```

### Explicit identity

```swift
Counter()
    .id(user.id)    // a different user → a new identity → fresh @State
```

### Lifetime

```text
Counter appears      ─▶ @State taps created (0)
body runs 20 times   ─▶ taps kept
Counter removed      ─▶ taps destroyed
appears again        ─▶ taps created again (0)
```

## week-42

### Source of truth

```swift
struct Settings: View {
    @State private var volume = 0.5                // the one owner
    var body: some View {
        Slider(value: $volume)                     // writes through a binding
        Text(volume, format: .percent)             // reads it
    }
}
```

### `@State`

```swift
struct Field: View {
    @State private var text: String
    init(initial: String) { _text = State(initialValue: initial) }   // used once, at first appearance
    var body: some View { TextField("Name", text: $text) }
}
```

### `Binding`

```swift
struct Toggleable: View {
    @Binding var isOn: Bool                  // owned by the parent
    var body: some View { Toggle("Enabled", isOn: $isOn) }
}
// Parent: Toggleable(isOn: $settings.enabled)
```

### Derived value

```swift
struct List: View {
    let items: [Item]
    @State private var query = ""
    var matches: [Item] { items.filter { $0.name.contains(query) } }   // computed, never stored
    var body: some View { ForEach(matches) { Text($0.name) } }
}
```

## week-43

### `@Observable`

```swift
import Observation

@Observable final class Cart {
    var items: [String] = []      // reads and writes are reported to the registrar
    var total: Double = 0
}
```

### Tracked property

```swift
struct CartBadge: View {
    let cart: Cart
    var body: some View { Text("\(cart.items.count)") }
    // Only `items` was read: changing `total` does not invalidate this view.
}
```

### `withObservationTracking(_:onChange:)`

```swift
let cart = Cart()
withObservationTracking {
    _ = cart.items                      // tracked
} onChange: {
    print("items will change")          // fires once, before the first change
}
cart.items.append("apple")              // prints; a second append does not
```

### `@Bindable`

```swift
struct CartEditor: View {
    @Bindable var cart: Cart             // owned elsewhere
    var body: some View {
        TextField("Total", value: $cart.total, format: .number)
    }
}
```

### `Observations`

```swift
let totals = Observations { cart.total }
for await total in totals {     // current value first, then after each change
    print(total)
}
```

## week-44

### Invalidation

```text
cart.items changes
  └─▶ CartBadge read cart.items in body → invalidated
  └─▶ PriceLabel read only cart.total  → untouched
```

### Body evaluation

```swift
var body: some View {
    // ✗ let formatter = DateFormatter()   // expensive work on every evaluation
    // ✗ logger.log("rendered")           // side effect
    Text(date, format: .dateTime.hour().minute())   // ✓ cheap and pure
}
```

### Input comparison

```swift
struct Row: View, Equatable {
    let title: String
    let onTap: () -> Void                 // closures can't be compared…
    static func == (a: Row, b: Row) -> Bool { a.title == b.title }   // …so compare what matters
    var body: some View { Button(title, action: onTap) }
}
```

### Hitch

```text
frame deadline   |──8.3 ms──|──8.3 ms──|──8.3 ms──|
main thread      [ body + layout: 14 ms ]
                             ▲ frame 2 delivered late: a hitch
```

## week-45

### Proposal

```text
parent ─▶ child: "you may have (width: 200, height: nil)"
                  nil height = "what's your ideal height?"
```

### Size choice

```swift
Image("logo")                       // not resizable: reports its own pixel size
    .frame(width: 50, height: 50)   // the frame is 50×50; the image may overflow it
```

### Placement

```text
HStack proposes, children answer, then HStack places:
  [Text 80pt][Spacer 40pt][Image 30pt]  ← positions chosen by the parent
```

### Flexibility

```swift
HStack {
    Text("Title")             // inflexible-ish: needs its text width
    Spacer()                  // fully flexible: takes what remains
    Image(systemName: "star") // fixed size
}
```

### `Layout`

```swift
struct EqualWidthHStack: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: widest * CGFloat(subviews.count), height: height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = bounds.width / CGFloat(max(subviews.count, 1))
        for (i, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + CGFloat(i) * width, y: bounds.minY),
                       proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}
```

## week-46

### `AnyLayout`

```swift
let layout = isCompact ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
layout {
    Avatar()
    Details()     // keeps its identity and @State when the layout switches
}
```

### Layout-conforming stacks

```swift
HStackLayout(spacing: 12) {
    Text("A")
    Text("B")
}
```

### `ViewThatFits`

```swift
ViewThatFits(in: .horizontal) {
    Text("Delete all downloaded episodes")   // tried first
    Text("Delete all")                       // if the first doesn't fit
    Image(systemName: "trash")               // last resort, shown even if it doesn't fit
}
```

### Ideal size

```swift
Text("A long single line of text")
    .fixedSize()    // proposes nil: the text takes its ideal (one-line) width
```

## week-47

### `GeometryReader`

```swift
GeometryReader { proxy in
    Circle()
        .frame(width: proxy.size.width / 2)    // half the space it was offered
}   // the reader itself fills the whole proposal
```

### Coordinate space

```swift
ScrollView {
    Color.red.frame(height: 50)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("scroll")).minY } action: { print($0) }
}
.coordinateSpace(.named("scroll"))
```

### `onGeometryChange(for:of:action:)`

```swift
@State private var width: CGFloat = 0

Text("Hello")
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
```

### Preference

```swift
struct MaxWidth: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
// Children: .preference(key: MaxWidth.self, value: width)
// Ancestor: .onPreferenceChange(MaxWidth.self) { labelWidth = $0 }
```

### `containerRelativeFrame`

```swift
ScrollView(.horizontal) {
    LazyHStack {
        ForEach(photos) { photo in
            PhotoView(photo)
                .containerRelativeFrame(.horizontal, count: 3, spacing: 8)  // 3 per screen
        }
    }
}
```

## week-48

### Lazy container

```swift
ScrollView {
    LazyVStack {
        ForEach(0..<10_000, id: \.self) { i in
            Text("Row \(i)")      // created only as it nears the visible area
        }
    }
}
```

### `List`

```swift
List(messages) { message in
    MessageRow(message)    // cells are reused; @State follows message.id, not the cell
}
```

### `ForEach` identity

```swift
ForEach(items, id: \.self) { … }     // ✗ duplicates or edited values break identity
ForEach(items, id: \.id) { … }       // ✓ stable and unique per element
// ✗ ForEach(items.indices, id: \.self): inserting at 0 shifts every row's identity
```

### Scroll target and position

```swift
@State private var position: Message.ID?

ScrollView {
    LazyVStack { ForEach(messages) { MessageRow($0) } }
        .scrollTargetLayout()
}
.scrollPosition(id: $position)
// position = messages.last?.id  scrolls to the end
```

## week-49

### Environment value

```swift
VStack {
    Text("Hi")             // reads .font → .title
    Text("There")
}
.font(.title)              // written for the whole subtree

struct Label: View {
    @Environment(\.colorScheme) private var scheme   // depends on colorScheme only
    var body: some View { Text(scheme == .dark ? "Dark" : "Light") }
}
```

### `@Entry`

```swift
extension EnvironmentValues {
    @Entry var accent: Color = .blue
}

ContentView().environment(\.accent, .orange)
// In a child: @Environment(\.accent) private var accent
```

### Size class

```swift
@Environment(\.horizontalSizeClass) private var sizeClass

var body: some View {
    if sizeClass == .compact { TabLayout() } else { SidebarLayout() }
}
```

### Dynamic Type size

```swift
@Environment(\.dynamicTypeSize) private var typeSize
@ScaledMetric private var iconSize = 24.0     // grows with the text size

var body: some View {
    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
    layout { Image(systemName: "star").frame(width: iconSize); Text("Favorites") }
}
```

## week-50

### `.task`

```swift
struct Profile: View {
    @State private var user: User?
    var body: some View {
        Text(user?.name ?? "…")
            .task { user = try? await api.loadUser() }   // cancelled if the view disappears
    }
}
```

### `.task(id:)`

```swift
@State private var query = ""
@State private var results: [Item] = []

List(results) { Text($0.name) }
    .searchable(text: $query)
    .task(id: query) {                       // new query → old search is cancelled
        try? await Task.sleep(for: .milliseconds(300))
        results = (try? await api.search(query)) ?? []
    }
```

### Stale result

```text
t=0   search("sw")     ──────────────────────▶ result at t=900
t=200 search("swift")  ─────▶ result at t=500
Without cancellation, "sw" results overwrite "swift" at t=900.
```

### `@concurrent`

```swift
@concurrent
nonisolated func decodeThumbnails(_ urls: [URL]) async -> [CGImage] {
    // runs off the main actor even when called from a view's .task
    urls.compactMap(makeThumbnail)
}
```

## week-51

### Encoded and decoded image

```text
photo.heic on disk:        2.1 MB
decoded 4032 × 3024 RGBA:  4032 × 3024 × 4 = 48.8 MB in memory
```

### Downsampling

```swift
import ImageIO

func thumbnail(at url: URL, maxPixels: Int) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
}
```

### Display scale

```swift
@Environment(\.displayScale) private var scale
// a 100 pt thumbnail needs 100 × scale pixels: thumbnail(at: url, maxPixels: Int(100 * scale))
```

### `AsyncImage`

```swift
AsyncImage(url: photo.url) { phase in
    switch phase {
    case .success(let image): image.resizable().scaledToFill()
    case .failure: Image(systemName: "photo")
    default: ProgressView()
    }
}
.frame(width: 80, height: 80)
```

## week-52

### `AVPlayer`, `AVPlayerItem`, `AVAsset`

```swift
import AVFoundation

let asset = AVURLAsset(url: videoURL)       // describes the media
let item = AVPlayerItem(asset: asset)       // timing and presentation state
let player = AVPlayer(playerItem: item)     // controls playback
player.play()
```

### `status`

```swift
for await status in item.publisher(for: \.status).values {
    if status == .readyToPlay { player.play() }
    if status == .failed { print(item.error as Any) }
}
```

### `timeControlStatus`

```text
.paused ─play()─▶ .waitingToPlayAtSpecifiedRate (buffering) ─▶ .playing
                         ▲                                         │
                         └──────────── network stalls ─────────────┘
```

### Periodic time observer

```swift
let token = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2),
                                           queue: .main) { time in
    print(time.seconds)        // twice a second while playing
}
// later:
player.removeTimeObserver(token)
```

### `VideoPlayer`

```swift
import AVKit

VideoPlayer(player: player)
    .frame(height: 220)
    .onAppear { player.play() }
```

## week-53

### Transaction

```swift
withAnimation(.spring) {
    isExpanded.toggle()           // changes in here use the spring
}

Text("Score \(score)")
    .animation(.easeInOut, value: score)   // only when `score` changes

Text("No animation")
    .transaction { $0.animation = nil }    // disables it for this subtree
```

### Interpolation

```swift
Circle()
    .frame(width: isBig ? 200 : 50)   // same view before and after:
    .animation(.default, value: isBig) // width animates from 50 to 200
```

### Transition

```swift
if showBanner {
    Banner()
        .transition(.move(edge: .top).combined(with: .opacity))   // insert/remove only
}
```

### `Animatable`

```swift
struct Wave: Shape {
    var phase: Double
    var animatableData: Double {          // SwiftUI interpolates this value
        get { phase }
        set { phase = newValue }
    }
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x in stride(from: 0, through: rect.width, by: 2) {
            let y = rect.midY + sin(x / 20 + phase) * 10
            x == 0 ? path.move(to: CGPoint(x: x, y: y)) : path.addLine(to: CGPoint(x: x, y: y))
        }
        return path
    }
}
```

## week-54

### Representable

```swift
import MapKit

struct MapViewWrapper: UIViewRepresentable {
    var region: MKCoordinateRegion
    func makeUIView(context: Context) -> MKMapView { MKMapView() }
    func updateUIView(_ map: MKMapView, context: Context) { map.setRegion(region, animated: true) }
}
```

### `makeUIView` / `updateUIView` / `dismantleUIView`

```text
identity appears   ─▶ makeCoordinator() ─▶ makeUIView()      (once)
inputs change      ─▶ updateUIView()                          (0…n times)
identity removed   ─▶ dismantleUIView()                       (once, static)
```

### Coordinator

```swift
struct SearchField: UIViewRepresentable {
    @Binding var text: String
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> UISearchBar {
        let bar = UISearchBar()
        bar.delegate = context.coordinator         // the coordinator is the delegate
        return bar
    }
    func updateUIView(_ bar: UISearchBar, context: Context) { bar.text = text }

    final class Coordinator: NSObject, UISearchBarDelegate {
        var parent: SearchField
        init(_ parent: SearchField) { self.parent = parent }
        func searchBar(_ bar: UISearchBar, textDidChange text: String) { parent.text = text }
    }
}
```

### `sizeThatFits(_:uiView:context:)`

```swift
func sizeThatFits(_ proposal: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
    let width = proposal.width ?? .greatestFiniteMagnitude
    return uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
}
```

## week-55

### `NavigationStack(path:)`

```swift
@State private var path: [Recipe] = []

NavigationStack(path: $path) {
    RecipeList()
        .navigationDestination(for: Recipe.self) { RecipeDetail(recipe: $0) }
}
// path = [soup, salad]  → two screens pushed; path = [] → back to the root
```

### `navigationDestination(for:destination:)`

```swift
NavigationStack {
    List(recipes) { recipe in
        NavigationLink(recipe.name, value: recipe)
    }
    .navigationDestination(for: Recipe.self) { RecipeDetail(recipe: $0) }  // outside the lazy rows
}
```

### Value-based link

```swift
NavigationLink("Soup", value: soup)    // appends `soup` to the path; no view built yet
```

### `NavigationPath`

```swift
@State private var path = NavigationPath()

path.append(recipe)        // a Recipe
path.append(42)            // an Int, in the same path

let data = try JSONEncoder().encode(path.codable)   // save for state restoration
```

## week-56

### Entity

```swift
import RealityKit

let robot = Entity()
robot.name = "Robot"
let head = Entity()
robot.addChild(head)          // head's parent is robot
print(robot.children.count)   // 1
```

### Transform

```swift
import RealityKit

let box = ModelEntity(mesh: .generateBox(size: 0.1))
box.transform = Transform(scale: [2, 2, 2],
                          rotation: simd_quatf(angle: .pi / 4, axis: [0, 1, 0]),
                          translation: [0, 0.5, -1])    // relative to the parent
```

### Coordinate space

```swift
let local = child.position                       // relative to its parent
let world = child.position(relativeTo: nil)      // nil = world space
child.setPosition([0, 1, 0], relativeTo: nil)    // place it 1 m above the world origin
```

### ModelEntity

```swift
import RealityKit

let sphere = ModelEntity(mesh: .generateSphere(radius: 0.1),
                         materials: [SimpleMaterial(color: .red, isMetallic: false)])
sphere.generateCollisionShapes(recursive: false)
```

## week-57

### RealityView

```swift
import RealityKit
import SwiftUI

struct Scene: View {
    var body: some View {
        RealityView { content in
            content.add(ModelEntity(mesh: .generateBox(size: 0.2)))
            content.camera = .virtual
        }
    }
}
```

### make closure

```swift
RealityView { content in
    let robot = try? await Entity(named: "Robot")   // async loading allowed here
    if let robot { content.add(robot) }
}
```

### update closure

```swift
@State private var isRed = false

RealityView { content in
    content.add(ModelEntity(mesh: .generateBox(size: 0.2)))
} update: { content in
    let box = content.entities.first as? ModelEntity     // reads isRed: reruns when it changes
    box?.model?.materials = [SimpleMaterial(color: isRed ? .red : .blue, isMetallic: false)]
}
```

### Placeholder

```swift
RealityView { content in
    if let city = try? await Entity(named: "City") { content.add(city) }
} placeholder: {
    ProgressView("Loading city…")
}
```

## week-58

### Component

```swift
import RealityKit

struct SpinComponent: Component {
    var speed: Float = 1        // radians per second
}

SpinComponent.registerComponent()
entity.components.set(SpinComponent(speed: 2))
entity.components.set(SpinComponent(speed: 3))   // replaces the first one
```

### System

```swift
struct SpinSystem: System {
    static let query = EntityQuery(where: .has(SpinComponent.self))
    init(scene: RealityKit.Scene) {}
    func update(context: SceneUpdateContext) {
        for entity in context.entities(matching: Self.query, updatingSystemWhen: .rendering) {
            let spin = entity.components[SpinComponent.self]!
            entity.orientation *= simd_quatf(angle: spin.speed * Float(context.deltaTime), axis: [0, 1, 0])
        }
    }
}
// once, at launch: SpinSystem.registerSystem()
```

### EntityQuery

```swift
static let spinners = EntityQuery(where: .has(SpinComponent.self) && .has(ModelComponent.self))
```

### deltaTime

```text
60 Hz: deltaTime ≈ 0.0167 s → 2 rad/s × 0.0167 = 0.033 rad per frame
120 Hz: deltaTime ≈ 0.0083 s → 0.017 rad per frame
same 2 rad after one second either way
```

## week-59

### Scene state

```swift
ball.position = [0, 1, 0]                               // transform: scene state
ball.components.set(SpinComponent(speed: 2))            // component: scene state
```

### App state

```swift
@Observable final class GameModel {
    var score = 0                     // shown in the UI
    var highlightTargets = false      // a user setting
}
```

### Entity.observable

```swift
struct PositionInspector: View {
    let entity: Entity
    var body: some View {
        let p = entity.observable.position        // tracked: updates when the entity moves
        Text("x \(p.x, specifier: "%.2f")  y \(p.y, specifier: "%.2f")")
    }
}
```

### Entity.animate

```swift
Entity.animate(.spring(duration: 0.4)) {
    card.position.y += 0.1      // animated with SwiftUI's spring
}
```

## week-60

### USD

```text
Robot.usdz
 └─ Robot (Xform)
     ├─ Body (Mesh, material: Metal)
     ├─ Skeleton
     └─ Animations: Walk, Wave
```

### Reality Composer Pro package

```swift
import RealityKitContent

let scene = try await Entity(named: "Scene", in: realityKitContentBundle)
```

### Resource

```swift
let mesh = MeshResource.generateSphere(radius: 0.05)        // one resource
let balls = (0..<100).map { _ in ModelEntity(mesh: mesh) }  // 100 entities share it
```

### Clone

```swift
let tree = try await Entity(named: "Tree")
for x in stride(from: -5, through: 5, by: 1) {
    let copy = tree.clone(recursive: true)   // new entities, shared meshes and textures
    copy.position = [Float(x), 0, -3]
    content.add(copy)
}
```

## week-61

### PhysicallyBasedMaterial

```swift
var gold = PhysicallyBasedMaterial()
gold.baseColor = .init(tint: .init(red: 1, green: 0.77, blue: 0.34, alpha: 1))
gold.metallic = 1.0
gold.roughness = 0.25
```

### UnlitMaterial

```swift
let label = UnlitMaterial(color: .white)            // same color in any lighting
let screen = UnlitMaterial(texture: videoTexture)   // video or UI shown as is
```

### Image-based lighting (IBL)

```swift
let environment = try await EnvironmentResource(named: "Studio")
let light = Entity()
light.components.set(ImageBasedLightComponent(source: .single(environment), intensityExponent: 0))
model.components.set(ImageBasedLightReceiverComponent(imageBasedLight: light))
```

### Directional light

```swift
let sun = DirectionalLight()
sun.light.intensity = 2000
sun.shadow = DirectionalLightComponent.Shadow(maximumDistance: 4, depthBias: 1)
sun.look(at: .zero, from: [2, 4, 2], relativeTo: nil)   // only its direction matters
```

## week-62

### MeshDescriptor

```swift
var descriptor = MeshDescriptor(name: "triangle")
descriptor.positions = MeshBuffers.Positions([[0, 0, 0], [0.2, 0, 0], [0, 0.2, 0]])
descriptor.primitives = .triangles([0, 1, 2])
let mesh = try MeshResource.generate(from: [descriptor])
```

### LowLevelMesh

```swift
var desc = LowLevelMesh.Descriptor()
desc.vertexAttributes = [.init(semantic: .position, format: .float3, offset: 0)]
desc.vertexLayouts = [.init(bufferIndex: 0, bufferStride: MemoryLayout<SIMD3<Float>>.stride)]
desc.vertexCapacity = 3
desc.indexCapacity = 3
let mesh = try LowLevelMesh(descriptor: desc)
mesh.withUnsafeMutableBytes(bufferIndex: 0) { raw in
    let v = raw.bindMemory(to: SIMD3<Float>.self)
    v[0] = [0, 0, 0]; v[1] = [0.2, 0, 0]; v[2] = [0, 0.2, 0]   // written in place
}
```

### Vertex attribute

```text
one vertex, stride 32 bytes
offset 0        12       24     32
       [position][normal ][ uv  ]
        float3    float3   float2
```

### Part

```swift
mesh.parts.replaceAll([
    LowLevelMesh.Part(indexCount: 3, topology: .triangle,
                      bounds: BoundingBox(min: [0, 0, 0], max: [0.2, 0.2, 0]))
])
```

## week-63

### AnimationResource

```swift
let robot = try await Entity(named: "Robot")
if let walk = robot.availableAnimations.first {
    robot.playAnimation(walk.repeat())
}
```

### AnimationPlaybackController

```swift
let controller = robot.playAnimation(walk)
controller.speed = 0.5        // slow motion
controller.pause()
controller.resume()
if controller.isComplete { print("done") }
```

### FromToByAnimation

```swift
var raised = box.transform
raised.translation.y += 0.2
let lift = FromToByAnimation(from: box.transform, to: raised,
                             duration: 0.6, timing: .easeInOut, bindTarget: .transform)
box.playAnimation(try AnimationResource.generate(with: lift))
```

### Bind target

```text
animation A ──▶ box.transform ◀── animation B (started later)
                     B wins unless the two are blended
```

## week-64

### CollisionComponent

```swift
let box = ModelEntity(mesh: .generateBox(size: 0.2))
box.components.set(CollisionComponent(shapes: [.generateBox(size: [0.2, 0.2, 0.2])]))
// now gestures and physics can find it
```

### PhysicsBodyComponent

```swift
let material = PhysicsMaterialResource.generate(staticFriction: 0.6, dynamicFriction: 0.4, restitution: 0.7)
ball.components.set(PhysicsBodyComponent(massProperties: .default, material: material, mode: .dynamic))
```

### Body modes

```text
.static     floor, walls          never moves
.kinematic  moving platform       you move it; it pushes, is never pushed
.dynamic    ball, crate           gravity, collisions and forces move it
```

### Collision filter

```swift
let players = CollisionGroup(rawValue: 1 << 0)
let pickups = CollisionGroup(rawValue: 1 << 1)
let walls   = CollisionGroup(rawValue: 1 << 2)

player.components[CollisionComponent.self]?.filter = CollisionFilter(group: players, mask: [pickups, walls])
coin.components[CollisionComponent.self]?.filter = CollisionFilter(group: pickups, mask: players)
// coins hit players, but not walls or each other
```

## week-65

### Entity-targeted gesture

```swift
RealityView { content in /* … */ }
    .gesture(
        SpatialTapGesture()
            .targetedToAnyEntity()
            .onEnded { value in
                value.entity.scale *= 1.2     // the entity that was tapped
            }
    )
```

### InputTargetComponent

```swift
box.components.set(InputTargetComponent())
box.components.set(CollisionComponent(shapes: [.generateBox(size: [0.2, 0.2, 0.2])]))
// both are needed for a targeted gesture to hit `box`
```

### Ray

```text
tap at (200, 400) in the view
  ─▶ origin: camera position
  ─▶ direction: through that pixel into the scene
```

### Hit test

```swift
let hits = content.hitTest(point: tapLocation, in: .local)
if let nearest = hits.first?.entity {      // sorted by distance
    nearest.scale *= 1.2
}
```

## week-66

### World tracking

```text
app launches here ● ← scene origin (0, 0, 0), fixed in the room
walk 2 m forward → camera at about (0, 0, -2): scene meters are room meters
```

### Anchor

```swift
let wallAnchor = AnchorEntity(.plane(.vertical, classification: .wall, minimumBounds: [0.5, 0.5]))
wallAnchor.addChild(painting)     // the painting follows the detected wall
content.add(wallAnchor)
```

### SpatialTrackingSession

```swift
let session = SpatialTrackingSession()
let configuration = SpatialTrackingSession.Configuration(tracking: [.plane])
if let missing = await session.run(configuration) {
    print("Unavailable:", missing)     // e.g. no camera access
}
```

### Plane anchor

```swift
let table = AnchorEntity(.plane(.horizontal, classification: .table, minimumBounds: [0.3, 0.3]))
// children appear once a table at least 30 × 30 cm is found
```

## week-67

### Frame budget

```text
90 Hz → 11.1 ms
  systems 1.2 │ physics 2.0 │ animation 0.8 │ render 6.1 │ spare 1.0
```

### Draw call

```text
500 separate rock entities   ─▶ ~500 draw calls
1 rock mesh × 500 instances  ─▶ 1 draw call
```

### Instancing

```swift
let instances = try LowLevelInstanceData(instanceCount: 1000)
instances.withMutableTransforms { transforms in
    for i in 0..<1000 {
        transforms[i] = Transform(translation: [Float(i % 40) * 0.1, 0, Float(i / 40) * 0.1]).matrix
    }
}
grass.components.set(try MeshInstancesComponent(mesh: blade, instances: instances))
```

### Level of detail (LOD)

```swift
LevelOfDetailComponent.addByCameraDistance(to: tree, levels: [
    (entities: [high], maxDistance: 5),
    (entities: [medium], maxDistance: 15),
    (entities: [low], maxDistance: .infinity),
])
```

## week-68

### Navigation mesh (navmesh)

```text
 ┌──────┬──────┐
 │  A   │  B   │      convex polygons over the walkable floor
 ├──────┼──┐ ██│      ██ = obstacle, excluded
 │  C   │ D│ ██│      path search: A → B → D, then smoothed
 └──────┴──┘───┘
```

### Agent configuration

```swift
let configuration = NavigationMeshResource.Configuration(
    cellSize: 0.1, cellHeight: 0.05, walkableSlopeAngle: 40,
    characterHeight: 1.8, walkableClimb: 0.3, characterRadius: 0.3)
// steps over 0.3 m and slopes over 40° are excluded; walls are kept 0.3 m away
```

### Off-mesh connection

```text
upper ledge   ●─────────
                 ╲ jump (off-mesh link)
lower floor  ─────●────────
```

### NavigationController

```swift
agent.components.set(NavigationComponent())
let controller = try NavigationController(entity: agent)
if let path = await controller.computePath(to: target) {
    for node in path { print(node.position) }    // moving along them is up to you
}
```
