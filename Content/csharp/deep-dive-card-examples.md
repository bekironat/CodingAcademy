# C# Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### Object header

```text
                 ┌──────────────────────┐
  obj - 8  ──▶   │ object header        │  sync block index / hash / GC bits
  obj      ──▶   │ MethodTable pointer  │
  obj + 8  ──▶   │ fields…              │
                 └──────────────────────┘
```

### MethodTable pointer

```csharp
object a = "hi";
object b = 42;
a.GetType()   // reads a's MethodTable pointer → System.String
b.GetType()   // boxed int → System.Int32
```

### Base size

```csharp
class Empty { }
class OneInt { int x; }
// 64-bit: Empty  = 8 header + 8 MT + 0 fields → rounded up to 24
//         OneInt = 8 header + 8 MT + 4 field + 4 pad → 24
```

### Auto layout

```csharp
class Mixed { byte a; string s; byte b; object o; }
// The CLR may lay it out as: s, o, a, b
// references grouped first (cheaper GC scanning), bytes packed together
```

### Sequential / explicit layout

```csharp
[StructLayout(LayoutKind.Sequential)]
struct Header { public byte Kind; public int Length; }   // Kind @0, Length @4

[StructLayout(LayoutKind.Explicit)]
struct IntOrFloat
{
    [FieldOffset(0)] public int I;
    [FieldOffset(0)] public float F;   // a C-style union
}
```

## lecture-02

### Open / closed generic type

```csharp
Type open = typeof(List<>);              // IsGenericTypeDefinition == true
Type closed = typeof(List<int>);         // every parameter bound
Type made = open.MakeGenericType(typeof(string));   // List<string>
```

### Reification

```csharp
static string Name<T>() => typeof(T).Name;   // T is known at runtime

Name<int>()      // "Int32"
Name<string>()   // "String"
new List<int>().GetType() == new List<long>().GetType()   // false
```

### Shared canonical code

```text
List<string>.Add  ┐
List<Uri>.Add     ├──▶ one native body: List<__Canon>.Add
List<object>.Add  ┘     (type info comes from a hidden generic context)
```

### Specialisation

```text
List<int>.Add     ──▶ native code for int    (no boxing)
List<double>.Add  ──▶ native code for double
List<Guid>.Add    ──▶ native code for Guid
```

### Constrained call

```csharp
static string Show<T>(T value) => value.ToString();
// IL: constrained. !!T
//     callvirt instance string System.Object::ToString()
// For T = int the JIT calls Int32.ToString() directly: no box
```

## lecture-03

### Managed reference (`ref T`)

```csharp
static void Increment(ref int x) => x++;

int count = 0;
Increment(ref count);       // passes the variable's address
Console.WriteLine(count);   // 1
```

### ref return / ref local

```csharp
static ref int Largest(int[] xs)
{
    int best = 0;
    for (int i = 1; i < xs.Length; i++) if (xs[i] > xs[best]) best = i;
    return ref xs[best];
}

int[] a = { 3, 9, 4 };
Largest(a) = 0;   // writes into the array: { 3, 0, 4 }
```

### `in` / `ref readonly` parameter

```csharp
static double Length(in Vector3 v) => Math.Sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z);
// v is passed by reference (no 12-byte copy); v.X = 1 would not compile
```

### Defensive copy

```csharp
struct Counter { public int N; public void Bump() => N++; }

readonly Counter _c;
void Run() => _c.Bump();   // compiler copies _c first; the field never changes
// Fix: declare `readonly struct Counter` or mark methods `readonly`
```

### ref struct

```csharp
ref struct Tokenizer
{
    private ReadOnlySpan<char> _rest;      // only a ref struct may hold a span
    public Tokenizer(ReadOnlySpan<char> text) => _rest = text;
}
// object o = new Tokenizer("a b");       // error: can't box a ref struct
```

### Safe-to-escape / `scoped`

```csharp
Span<int> Bad()
{
    Span<int> buffer = stackalloc int[8];
    return buffer;               // error CS8352: may expose stack memory
}

void Fill(scoped Span<int> s) { /* s cannot escape this method */ }
```

## lecture-04

### IL (CIL)

```text
static int Add(int a, int b) => a + b;

IL_0000: ldarg.0
IL_0001: ldarg.1
IL_0002: add
IL_0003: ret
```

### JIT

```text
first call of Add ──▶ stub ──▶ RyuJIT compiles IL → x64
                                 lea eax, [rcx+rdx]
                                 ret
later calls go straight to the native code
```

### Tiered compilation

```text
call #1      tier 0: quick JIT, no inlining
call #30+    queued for re-JIT (call-count threshold)
             tier 1: full optimisation, with the PGO profile
```

### OSR (on-stack replacement)

```csharp
static long Sum()
{
    long total = 0;
    for (long i = 0; i < 5_000_000_000; i++) total += i;   // called once, loops long
    return total;   // OSR switches to optimised code mid-loop
}
```

### Dynamic PGO

```csharp
IShape s = GetShape();     // profile: 95% Circle
double a = s.Area();
// tier 1 emits a guarded devirtualisation:
//   if (s is Circle c) a = c.Area()  /* inlined */ else a = s.Area();
```

### ReadyToRun (R2R)

```xml
<PropertyGroup>
  <PublishReadyToRun>true</PublishReadyToRun>   <!-- precompile for faster startup -->
</PropertyGroup>
```

### Native AOT

```bash
dotnet publish -c Release -r osx-arm64 -p:PublishAot=true
# one native executable, no JIT, trimmed; reflection-heavy code may need annotations
```

## lecture-05

### Allocation context

```text
thread's allocation context in gen 0
[ used ......... | alloc_ptr ──▶ free ......... | limit ]
new Point()  → alloc_ptr += 24  (a pointer bump, no lock)
```

### Roots

```csharp
static List<Order> Cache = new();      // static field: root
void Handle()
{
    var order = new Order();           // local in a live stack slot: root
    var h = GCHandle.Alloc(order);     // GC handle: root until h.Free()
}
```

### Mark / plan / relocate / compact

```text
mark:      [A✓][B ][C✓][D ][E✓]
plan:      A stays, C → after A, E → after C
relocate:  update every reference to C and E
compact:   [A][C][E][ free ............ ]
```

### Card table

```csharp
oldList.Add(new Node());   // old (gen 2) object now points at a gen 0 object
// write barrier marks the card covering oldList's array → gen 0 GC scans just that card
```

### LOH / POH

```csharp
var big = new byte[100_000];    // ≥ 85 000 bytes → Large Object Heap
var pinned = GC.AllocateArray<byte>(4096, pinned: true);   // Pinned Object Heap
```

### Workstation / Server GC; Background GC; DATAS

```xml
<PropertyGroup>
  <ServerGarbageCollector>true</ServerGarbageCollector>     <!-- heap per core -->
  <ConcurrentGarbageCollection>true</ConcurrentGarbageCollection>  <!-- background gen 2 -->
  <GarbageCollectionAdaptationMode>1</GarbageCollectionAdaptationMode>  <!-- DATAS -->
</PropertyGroup>
```

## lecture-06

### Finalizer

```csharp
class NativeBuffer
{
    private IntPtr _ptr = Marshal.AllocHGlobal(1024);
    ~NativeBuffer() => Marshal.FreeHGlobal(_ptr);   // runs on the finalizer thread
}
```

### Finalization queue / f-reachable queue

```text
new NativeBuffer()  → registered in finalization queue
GC finds it dead    → moved to f-reachable queue (still alive!)
finalizer thread    → runs ~NativeBuffer()
next GC             → memory reclaimed
```

### Resurrection

```csharp
class Phoenix
{
    public static Phoenix? Saved;
    ~Phoenix() => Saved = this;    // reachable again after finalization
}
```

### SafeHandle

```csharp
using SafeFileHandle handle = File.OpenHandle("data.bin");
// critical finalizer closes it even if Dispose is forgotten;
// ref counting stops another thread from closing it mid-call
```

### Dispose pattern

```csharp
public void Dispose()
{
    Dispose(disposing: true);
    GC.SuppressFinalize(this);
}

protected virtual void Dispose(bool disposing)
{
    if (_disposed) return;
    if (disposing) _stream.Dispose();   // managed: only from Dispose()
    FreeNative();                       // unmanaged: both paths
    _disposed = true;
}
```

## lecture-07

### Lowering

```csharp
foreach (var x in list) Use(x);
// lowered to:
var e = list.GetEnumerator();
try { while (e.MoveNext()) { var x = e.Current; Use(x); } }
finally { e.Dispose(); }
```

### Display class (closure class)

```csharp
int factor = 3;
Func<int, int> scale = x => x * factor;
// becomes:
//   var d = new <>c__DisplayClass0_0 { factor = 3 };
//   Func<int, int> scale = d.<Main>b__0;   // method reads d.factor
```

### Delegate caching

```csharp
list.Where(x => x > 0);
// becomes: list.Where(<>c.<>9__0_0 ??= new Func<int, bool>(<>c.<>9.<M>b__0_0));
// allocated once, reused on every call
```

### Static lambda

```csharp
int limit = 10;
Func<int, bool> ok = static x => x > 0;          // fine
// Func<int, bool> bad = static x => x > limit;  // error CS8820: can't capture
```

## lecture-08

### Iterator method

```csharp
static IEnumerable<int> Evens(int max)
{
    for (int i = 0; i <= max; i += 2)
        yield return i;
}
```

### State machine

```text
Evens(4) returns a <Evens>d__0 object
MoveNext(): state 0 → run to first yield → Current = 0, state = 1
MoveNext(): state 1 → resume after yield → Current = 2
...       → return false when the loop ends
```

### Pull-based pipeline

```csharp
var q = source.Where(IsValid).Select(Parse).Take(10);
// q.GetEnumerator().MoveNext()
//   → Take pulls from Select → Select pulls from Where → Where pulls from source
```

### Duck-typed foreach

```csharp
foreach (var x in list) { }    // List<int>.Enumerator is a struct: no allocation

IEnumerable<int> seq = list;
foreach (var x in seq) { }     // through the interface: the enumerator is boxed
```

## lecture-09

### Awaitable

```csharp
public readonly struct Soon
{
    public SoonAwaiter GetAwaiter() => new();
}
public readonly struct SoonAwaiter : INotifyCompletion
{
    public bool IsCompleted => true;
    public void OnCompleted(Action k) => k();
    public int GetResult() => 7;
}
// int n = await new Soon();   // 7
```

### Async method builder

```csharp
async Task<int> GetAsync() { await Task.Delay(1); return 1; }
// compiled roughly to:
//   var sm = new <GetAsync>d__0 { builder = AsyncTaskMethodBuilder<int>.Create() };
//   sm.builder.Start(ref sm);
//   return sm.builder.Task;
```

### Continuation

```csharp
var data = await LoadAsync();   // method returns here if not complete…
Render(data);                   // …this part is the continuation, run when LoadAsync completes
```

### SynchronizationContext

```csharp
async void OnClick(object s, EventArgs e)
{
    var text = await File.ReadAllTextAsync("a.txt");   // UI context captured
    label.Text = text;                                  // resumes on the UI thread
}
```

### ExecutionContext

```csharp
static AsyncLocal<string> RequestId = new();

RequestId.Value = "abc";
await Task.Delay(10);
Console.WriteLine(RequestId.Value);   // "abc": flowed across the await
```

## lecture-10

### Data race

```csharp
int count = 0;
Parallel.For(0, 100_000, _ => count++);   // races: result is usually < 100000
Parallel.For(0, 100_000, _ => Interlocked.Increment(ref count));   // always correct
```

### Acquire / release

```csharp
// Producer
_data = 42;
Volatile.Write(ref _ready, true);      // release

// Consumer
if (Volatile.Read(ref _ready))         // acquire
    Console.WriteLine(_data);          // sees 42
```

### Full fence

```csharp
_flag = 1;
Thread.MemoryBarrier();     // no reads or writes move across this line
int seen = _other;
```

### CAS (compare-and-swap)

```csharp
int current, next;
do
{
    current = _max;
    next = Math.Max(current, candidate);
} while (Interlocked.CompareExchange(ref _max, next, current) != current);
```

### Torn read

```csharp
struct Pair { public long A, B; }
Pair _shared;
// thread 1: _shared = new Pair { A = 1, B = 1 };
// thread 2: var p = _shared;   // may see A = 1, B = 0: struct copies aren't atomic
```

## lecture-11

### `Span<T>`

```csharp
int[] array = { 1, 2, 3, 4, 5 };
Span<int> middle = array.AsSpan(1, 3);   // { 2, 3, 4 }, no copy
middle[0] = 20;                          // array is now { 1, 20, 3, 4, 5 }
```

### `ReadOnlySpan<T>`

```csharp
ReadOnlySpan<char> line = "key=value";
int eq = line.IndexOf('=');
ReadOnlySpan<char> key = line[..eq];     // "key", no substring allocation
```

### `Memory<T>`

```csharp
class Reader
{
    private Memory<byte> _buffer = new byte[4096];   // allowed in a class
    public async Task<int> FillAsync(Stream s) => await s.ReadAsync(_buffer);
    public Span<byte> Current => _buffer.Span;
}
```

### `stackalloc`

```csharp
Span<byte> digits = stackalloc byte[16];   // on the stack, freed on return
int written = 0;
// ... fill digits ...
```

### `ArrayPool<T>`

```csharp
byte[] buffer = ArrayPool<byte>.Shared.Rent(64 * 1024);   // may be larger
try { /* use buffer[..needed] */ }
finally { ArrayPool<byte>.Shared.Return(buffer); }
```

## lecture-12

### P/Invoke

```csharp
[DllImport("libc", EntryPoint = "getpid")]
static extern int GetPid();

Console.WriteLine(GetPid());
```

### Marshalling

```csharp
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
static extern int MessageBox(IntPtr hWnd, string text, string caption, uint type);
// each string is converted to a NUL-terminated UTF-16 buffer for the call
```

### Blittable type

```csharp
[StructLayout(LayoutKind.Sequential)]
struct Vec2 { public float X, Y; }   // blittable: passed by pointer, no conversion

struct Named { public string Name; } // not blittable: needs marshalling
```

### Pinning

```csharp
byte[] data = new byte[256];
unsafe
{
    fixed (byte* p = data)          // GC won't move `data` inside this block
    {
        NativeFill(p, data.Length);
    }
}
```

### `LibraryImport`

```csharp
public static partial class Native
{
    [LibraryImport("libc", EntryPoint = "strlen", StringMarshalling = StringMarshalling.Utf8)]
    public static partial nuint StrLen(string s);   // marshalling generated at compile time
}
```

### Function pointer

```csharp
[UnmanagedCallersOnly]
static int Twice(int x) => x * 2;

unsafe
{
    delegate* unmanaged<int, int> fp = &Twice;
    int r = fp(21);   // 42, no delegate allocation
}
```

## lecture-13

### Microbenchmark

```csharp
[MemoryDiagnoser]
public class ParseBench
{
    [Benchmark(Baseline = true)] public int Split() => "a,b,c".Split(',').Length;
    [Benchmark] public int Span() => "a,b,c".AsSpan().Count(',') + 1;
}
// dotnet run -c Release
```

### Throughput / latency / tail latency

```text
throughput   12 000 req/s
latency      p50 0.8 ms
tail         p99 14 ms   ← a gen 2 GC pause or lock contention
```

### Hot path

```bash
dotnet-trace collect --process-id 1234 --profile cpu-sampling
# open the .nettrace: 70% of samples in JsonParser.ReadToken → the hot path
```

### SIMD

```csharp
var a = Vector256.Create(1f, 2, 3, 4, 5, 6, 7, 8);
var b = Vector256.Create(10f);
var sum = a + b;     // eight additions in one instruction
```

### Allocation rate

```bash
dotnet-counters monitor -p 1234 System.Runtime
# Allocation Rate (B / 1 sec)   480 000 000   ← drives gen 0 GCs per second
```
