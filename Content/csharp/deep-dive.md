# C# Deep Dive — How C# and .NET Really Work

Thirteen lectures on what happens underneath C#: object layout, generics in the runtime, the JIT, the garbage collector, what the compiler turns lambdas, iterators and `async` into, the memory model, spans and interop. For readers who finished the Introduction (or already write C#) and want to reason about their code the way the runtime does.

Targets **C# 14 on .NET 10 (LTS)**, 64-bit CoreCLR, unless stated otherwise.

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **C# example** and **Walk through** | Runnable code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Commands and tools to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** The C# specification and the ECMA-335 CLI standard define guarantees; the .NET documentation describes the current runtime. What you observe with one runtime version, JIT tier or platform (an object size, an assembly listing, a timing) is evidence about that setup, not a language guarantee. Object header layout and GC thresholds, for example, are implementation details that have changed between versions.

Two tools appear throughout: **[SharpLab](https://sharplab.io/)** shows the lowered C#, IL and JIT assembly for a snippet, and **BenchmarkDotNet** measures time and allocations properly.

## Contents

- [Phase I — Types in memory](#phase-i-types-in-memory) · Types in memory
  - [01. Object layout, headers and method tables](#lecture-01)
  - [02. Generics in the runtime](#lecture-02)
  - [03. References to values: ref, in and ref structs](#lecture-03)
- [Phase II — The runtime](#phase-ii-the-runtime) · The runtime
  - [04. From C# to IL to machine code](#lecture-04)
  - [05. Inside the garbage collector](#lecture-05)
  - [06. Finalization, disposal and SafeHandle](#lecture-06)
- [Phase III — Compiler transformations](#phase-iii-compiler-transformations) · Compiler transformations
  - [07. Lambdas and closures, lowered](#lecture-07)
  - [08. Iterators and LINQ, compiled](#lecture-08)
  - [09. The async state machine](#lecture-09)
- [Phase IV — Concurrency, memory and performance](#phase-iv-concurrency-memory-and-performance) · Concurrency, memory and performance
  - [10. The memory model, Interlocked and a spinlock](#lecture-10)
  - [11. Span, Memory and safe low-level code](#lecture-11)
  - [12. Interop: P/Invoke and unsafe code](#lecture-12)
  - [13. Performance engineering](#lecture-13)

## Phase I — Types in memory

<a id="lecture-01"></a>
### Lecture 01 — Object layout, headers and method tables

#### You will be able to

- Describe what every heap object contains besides its fields.
- Predict the size of a class instance, a struct and an array on 64-bit .NET.
- Control struct layout with `StructLayout` and explain when you need it.

#### Why this matters

Memory use, cache behaviour and GC cost all depend on how objects are laid out. A class with one `int` field costs 24 bytes, not 4; an array of a million such objects costs a million allocations and pointers the GC must trace, while an array of a million structs is one contiguous block. Knowing the layout tells you when to reach for structs and arrays of values.

#### Key definitions

- **Object header**: a pointer-sized word before every heap object, used for the sync block index (locks), the cached hash code and GC bits.
- **MethodTable pointer**: the first word of the object's payload. It points to the type's runtime description: base size, GC layout, vtable of virtual methods, interface map.
- **Base size**: the minimum allocation for an instance: header + MethodTable pointer + fields, at least 24 bytes on 64-bit.
- **Auto layout**: the CLR may reorder class fields to reduce padding; references are typically grouped together.
- **Sequential / explicit layout**: struct layouts that keep declaration order or give explicit offsets, needed for interop.

#### How it works

```text
 a reference ─┐
              ▼
   ┌──────────────┬──────────────────┬───────────────────────┐
   │ object header │ MethodTable*     │ fields ...            │
   │ (8 bytes, at  │ (8 bytes)        │ (padded to 8)         │
   │  offset -8)   │                  │                       │
   └──────────────┴──────────────────┴───────────────────────┘
                     │
                     ▼
          MethodTable: base size, flags, parent, vtable slots,
          interface map, GC descriptor (which fields are references)
```

A reference points at the MethodTable pointer; the header sits just before it. An empty class costs 24 bytes (8 header + 8 MethodTable + 8 minimum payload). Arrays add a length field (and element type for reference-type arrays); a `string` stores its length and UTF-16 characters inline, with a terminating null for interop.

**Structs** have no header and no MethodTable pointer when stored inline: a `struct { int A; int B; }` is exactly 8 bytes inside an array or a containing object. Only when boxed does a struct get a header and MethodTable pointer.

The default for structs is `LayoutKind.Sequential` (declaration order with natural alignment), but if the struct contains references the runtime silently uses auto layout. Classes use auto layout.

| Type | Size of instance (64-bit, observed) |
|---|---|
| `object` | 24 bytes |
| class with one `int` | 24 bytes |
| class with one `long` + one `int` | 32 bytes |
| `int[]` with 10 elements | 24 + 40 = 64 bytes |
| `string` "hello" | 22 + 2×5 → 32 bytes (rounded) |
| `struct (int, int)` inline | 8 bytes |
| boxed `int` | 24 bytes |

#### C# example

```csharp
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;

static long Measure(Func<object> create)
{
    var items = new object[100_000];
    long before = GC.GetAllocatedBytesForCurrentThread();
    for (int i = 0; i < items.Length; i++) items[i] = create();
    long after = GC.GetAllocatedBytesForCurrentThread();
    GC.KeepAlive(items);
    return (after - before) / items.Length;
}

Console.WriteLine($"object        {Measure(() => new object())}");          // 24
Console.WriteLine($"OneInt        {Measure(() => new OneInt())}");          // 24
Console.WriteLine($"LongAndInt    {Measure(() => new LongAndInt())}");      // 32
Console.WriteLine($"boxed int     {Measure(() => (object)42)}");            // 24
Console.WriteLine($"Pair (struct) {Unsafe.SizeOf<Pair>()}");                // 8
Console.WriteLine($"Padded        {Unsafe.SizeOf<Padded>()}");              // 16
Console.WriteLine($"Packed        {Unsafe.SizeOf<Packed>()}");              // 13
Console.WriteLine($"Overlay       {Unsafe.SizeOf<Overlay>()}");             // 8

class OneInt { public int A; }
class LongAndInt { public long A; public int B; }
struct Pair { public int A, B; }
struct Padded { public byte A; public long B; }                     // 1 + 7 padding + 8

[StructLayout(LayoutKind.Sequential, Pack = 1)]
struct Packed { public byte A; public long B; public int C; }       // no padding

[StructLayout(LayoutKind.Explicit)]
struct Overlay                                                       // a C-style union
{
    [FieldOffset(0)] public long Bits;
    [FieldOffset(0)] public double Value;
}
```

#### Walk through

- `Measure` uses `GC.GetAllocatedBytesForCurrentThread`, which counts bytes allocated by this thread, so dividing by the count gives the per-object cost including header and MethodTable pointer.
- `OneInt` fits its 4-byte field into the 8-byte minimum payload: 24 bytes, the same as `object`.
- `LongAndInt` needs 12 bytes of fields, rounded to 16, plus 16 of overhead: 32.
- A boxed `int` is a full object: same 24 bytes as `OneInt`. That is the cost of boxing.
- `Unsafe.SizeOf<T>()` gives the inline size of a value type: `Pair` is just its two ints.
- `Padded` puts a `long` after a `byte`; natural alignment inserts 7 padding bytes. `Pack = 1` removes padding at the cost of unaligned access.
- `Overlay` shows explicit layout: both fields start at offset 0, so writing `Value` lets you read its IEEE-754 bits through `Bits` (`BitConverter.DoubleToInt64Bits` does the same safely).

#### Pitfall

```csharp
class Particle { public float X, Y, VX, VY; }   // 16 bytes of data
var particles = new Particle[1_000_000];          // 1M objects × 32 bytes + 8 MB of pointers
```

An array of classes is an array of **pointers** to objects scattered over the heap: 40 MB instead of 16, a pointer chase per element, and a million objects for the GC to trace. For bulk data processed in loops (particles, physics bodies, pixels), use an array of structs (`Particle[]` where `Particle` is a struct), which is one 16 MB block iterated linearly. This is the core idea behind data-oriented design and Unity's ECS.

#### Verify it

- Run the example and compare with your own types. Use `Unsafe.SizeOf<T>()` for structs and the allocation counter for classes.
- In SharpLab, choose **Results: JIT Asm** and look at `new OneInt()`: it calls an allocation helper with the MethodTable as an argument.
- `dotnet-gcdump collect -p <pid>` then open the dump to see instance counts and sizes per type in a real app.
- The tool **ObjectLayoutInspector** (a NuGet package) prints field offsets and padding for any type.

#### Check your understanding

1. What two pointer-sized words precede the fields of every heap object, and what is each for?
2. Why does `struct S { int A; string B; }` not get sequential layout even though structs default to `LayoutKind.Sequential`?
3. Estimate the memory of `List<int>` with 1 000 elements versus `List<object>` holding 1 000 boxed ints.

#### Discussion question

.NET objects carry a 16-byte overhead that C++ objects without virtual methods don't. What does the runtime get in return for those bytes, and which language features would be impossible or slower without them?

#### Summary

Every heap object has a header (locks, hash code) and a MethodTable pointer (type, vtable, GC layout), so the smallest object is 24 bytes on 64-bit. Structs stored inline have neither, which is why arrays of structs are compact and cache-friendly. Struct layout can be controlled with `StructLayout` for interop; class layout is the runtime's choice.

<a id="lecture-02"></a>
### Lecture 02 — Generics in the runtime

#### You will be able to

- Explain how the JIT shares or specialises generic code.
- Predict when generic code boxes and when it doesn't.
- Use static abstract interface members and constraints to get specialised, inlined code.

#### Why this matters

Generics are the reason `List<int>` is fast and `ArrayList` is slow, and the reason a constrained generic method can be as fast as handwritten code while an interface parameter isn't. Knowing how the runtime implements them lets you write abstractions that cost nothing.

#### Key definitions

- **Open / closed generic type**: `List<>` with an unbound parameter vs `List<int>` with every parameter bound.
- **Reification**: generic type arguments exist at runtime, each closed type has its own MethodTable and statics.
- **Shared canonical code**: one compiled body used for all reference-type instantiations (`List<__Canon>`).
- **Specialisation**: separate native code generated for each value-type instantiation.
- **Constrained call**: the IL `constrained.` prefix that lets a call through a type parameter avoid boxing.

#### How it works

When the JIT compiles a generic method for a type argument:

```mermaid
flowchart TD
    A["Method&lt;T&gt; called with T = ?"] --> B{T is a reference type?}
    B -- yes --> C["Reuse shared code Method&lt;__Canon&gt;<br/>(one body for string, Customer, ...)<br/>looks up T through a hidden generic context"]
    B -- no --> D["Compile specialised code Method&lt;int&gt;<br/>T's size and methods known exactly<br/>calls devirtualised and inlined"]
```

- For **reference types**, every `T` is a pointer, so one native body works for all of them. Type-specific operations (`typeof(T)`, `new T[]`, casting to `T`) go through a runtime lookup of the exact type, which is slightly slower.
- For **value types**, the JIT knows the exact layout, so `List<int>` stores raw `int`s and `EqualityComparer<int>.Default.Equals` becomes a single compare instruction.
- Each closed type has its own **static fields**: `Cache<int>.Count` and `Cache<string>.Count` are different variables. That makes generic static classes a fast per-type cache.

**Constraints and boxing.** In `static bool Eq<T>(T a, T b) where T : IEquatable<T> => a.Equals(b);`, the call compiles to `constrained. !!T callvirt IEquatable<T>.Equals`. For a value type `T`, the JIT turns it into a direct call to `int.Equals(int)`, no boxing. The same method written as `static bool Eq(IEquatable<int> a, int b)` must box `a` at the call site.

**Static abstract members** (C# 11) extend this to operators and static methods: `T.Zero` and `a + b` in a `where T : INumber<T>` method become direct calls to `int`'s operators in the `int` specialisation.

#### C# example

```csharp
using System.Diagnostics;
using System.Numerics;

const int N = 10_000_000;
var ints = Enumerable.Range(0, 1000).ToArray();

Time("Interface parameter", () => { long s = 0; for (int i = 0; i < N; i++) s += ViaInterface(ints[i % 1000], 7) ? 1 : 0; return s; });
Time("Constrained generic", () => { long s = 0; for (int i = 0; i < N; i++) s += ViaGeneric(ints[i % 1000], 7) ? 1 : 0; return s; });
Time("Generic math Sum", () => SumAll<int>(ints) * (N / 1000));

Console.WriteLine(Counter<int>.Increment());     // 1
Console.WriteLine(Counter<int>.Increment());     // 2
Console.WriteLine(Counter<string>.Increment());  // 1: a separate static per closed type

static bool ViaInterface(IEquatable<int> a, int b) => a.Equals(b);          // boxes a
static bool ViaGeneric<T>(T a, T b) where T : IEquatable<T> => a.Equals(b); // no boxing

static T SumAll<T>(ReadOnlySpan<T> values) where T : INumber<T>
{
    T total = T.Zero;
    foreach (var v in values) total += v;
    return total;
}

static void Time(string label, Func<long> f)
{
    long before = GC.GetAllocatedBytesForCurrentThread();
    var sw = Stopwatch.StartNew();
    long result = f();
    Console.WriteLine($"{label,-22} {sw.ElapsedMilliseconds,5} ms  {GC.GetAllocatedBytesForCurrentThread() - before,12:N0} bytes  ({result})");
}

static class Counter<T>
{
    private static int _count;
    public static int Increment() => ++_count;
}
```

#### Walk through

- `ViaInterface(ints[i], 7)`: converting `int` to `IEquatable<int>` boxes it, so ten million calls allocate about 240 MB (24 bytes each) and the call is an interface dispatch.
- `ViaGeneric` is compiled specifically for `T = int`; `a.Equals(b)` becomes an inlined integer compare. Zero allocations.
- `SumAll<int>` uses generic math: `T.Zero` and `+=` resolve to `int` operations in the specialised body, so it's as fast as a hand-written `int` loop (and the JIT may vectorise it).
- `Counter<int>` and `Counter<string>` each have their own `_count`, which proves each closed generic type is a distinct runtime type with its own statics.

#### Pitfall

```csharp
static void Log<T>(T value) => Console.WriteLine("Value: " + value);   // boxes value-type T
```

String concatenation with `object` boxes `value` when `T` is a struct. Use interpolation (`$"Value: {value}"`), which uses `ISpanFormattable` through the interpolation handler, or constrain `T`. In hot generic code, look for hidden conversions to `object` or interfaces: `value.ToString()` on a constrained `T` is fine, `(object)value` is not.

#### Verify it

- In SharpLab, view **JIT Asm** for `ViaGeneric<int>` and `ViaGeneric<string>`: the first is a few instructions; the second is shared `__Canon` code.
- Run the example in Release (`dotnet run -c Release`) and compare the allocation column.
- `typeof(List<int>) == typeof(List<string>)` is `false`; `typeof(List<int>).GetGenericTypeDefinition() == typeof(List<>)` is `true`.

#### Check your understanding

1. Why can the JIT share one native body for all reference-type instantiations but not for value types?
2. What does the `constrained.` IL prefix achieve when calling an interface method on a type parameter?
3. Why are generic static classes such as `EqualityComparer<T>.Default` a cheap per-type cache?

#### Discussion question

Java chose type erasure and .NET chose reification. Considering performance, interop with older code, reflection, and language evolution (for example generic math), which choice would you make for a new runtime today, and why?

#### Summary

.NET generics are reified: each closed type is a real runtime type with its own statics. The JIT shares code across reference types and specialises it for each value type, so constrained generic code on structs avoids boxing and inlines like handwritten code. Interfaces as parameter types box structs; constrained type parameters don't.

<a id="lecture-03"></a>
### Lecture 03 — References to values: ref, in and ref structs

#### You will be able to

- Use `ref` locals, `ref` returns and `in`/`ref readonly` parameters to avoid copying large structs.
- Explain defensive copies and how `readonly struct` prevents them.
- State the rules that keep `ref struct`s and `scoped` references safe.

#### Why this matters

Structs avoid heap allocations, but they're copied on every assignment, argument pass and return. For a 64-byte matrix in a hot loop, the copying can cost more than the allocation saved. C# has a full set of **managed references** to fix this without `unsafe` code, and the compiler's escape rules make them memory-safe.

#### Key definitions

- **Managed reference (`ref T`)**: a pointer to a variable (a local, a field, an array element) that the GC understands and updates if the object moves. It can't be null or stored on the heap.
- **ref return / ref local**: a method returning `ref T` gives the caller a reference to existing storage; `ref var x = ref arr[0];` binds a local to it.
- **`in` / `ref readonly` parameter**: passes by reference but forbids writes.
- **Defensive copy**: a copy the compiler makes before calling a method on a readonly struct variable when it can't prove the method won't mutate.
- **ref struct**: a struct that may contain `ref` fields or spans and so must never reach the heap.
- **Safe-to-escape / `scoped`**: the compiler's tracking of how far a reference may flow; `scoped` restricts a parameter or local from escaping the method.

#### How it works

```csharp
struct Big { public long A, B, C, D, E, F, G, H; }   // 64 bytes

void ByValue(Big b) { }               // copies 64 bytes in
void ByIn(in Big b) { }               // passes an 8-byte reference
ref Big First(Big[] arr) => ref arr[0];   // returns a reference into the array
```

**Defensive copies.** If `b` is an `in` parameter or a `readonly` field, calling `b.Method()` on a non-readonly struct makes the compiler copy `b` first, because `Method` might mutate `this` and that would violate readonly. Declaring the struct `readonly struct` (or the method `readonly`) tells the compiler no mutation happens, so it calls through the reference directly.

**Escape rules.** A reference must not outlive what it points to. The compiler tracks for each `ref` and `ref struct` value whether it may escape to the caller:

- `ref` to a local can't be returned (the frame dies).
- `ref` to an array element or a field of a heap object can be returned.
- A `Span<T>` created from `stackalloc` can't be returned.
- `ref struct` values can't be boxed, stored in class fields, captured by lambdas, used across `await` or `yield`, or used as generic arguments unless the parameter `allows ref struct`.
- `scoped` on a parameter promises the callee won't let it escape, so callers can pass stack-based spans.

Since C# 11, a `ref struct` can have **`ref` fields**, which is how `Span<T>` itself is written in C#.

#### C# example

```csharp
var bodies = new Body[3];
for (int i = 0; i < bodies.Length; i++) bodies[i] = new Body { Mass = 1 + i };

foreach (ref var b in bodies.AsSpan())           // ref iteration: no copies
    b.Velocity += 9.81 * 0.016;

ref Body heaviest = ref Heaviest(bodies);
heaviest.Mass *= 2;                               // modifies the array element in place
Console.WriteLine(bodies[2].Mass);                // 6

Console.WriteLine(KineticEnergy(in bodies[0]));

var parser = new Cursor("12 34 56");
while (parser.TryNextInt(out int n)) Console.WriteLine(n);

static ref Body Heaviest(Body[] items)
{
    int best = 0;
    for (int i = 1; i < items.Length; i++)
        if (items[i].Mass > items[best].Mass) best = i;
    return ref items[best];                        // fine: the array outlives the call
}

static double KineticEnergy(in Body b) => 0.5 * b.Mass * b.Velocity * b.Velocity;

struct Body
{
    public double Mass, Velocity, X, Y, Z, Spin, Drag, Charge;   // 64 bytes
}

ref struct Cursor(ReadOnlySpan<char> text)
{
    private ReadOnlySpan<char> _rest = text;
    public bool TryNextInt(out int value)
    {
        _rest = _rest.TrimStart(' ');
        int end = _rest.IndexOf(' ');
        var token = end < 0 ? _rest : _rest[..end];
        _rest = end < 0 ? default : _rest[end..];
        return int.TryParse(token, out value) && token.Length > 0;
    }
}
```

#### Walk through

- `foreach (ref var b in span)` binds `b` to each element in turn, so `b.Velocity += ...` writes the array directly; a plain `foreach` over the array would give copies and the compiler would reject the assignment.
- `Heaviest` returns `ref items[best]`: the caller's `heaviest` aliases that element, and `heaviest.Mass *= 2` changes the array.
- `KineticEnergy(in ...)` passes 8 bytes instead of 64. `Body` isn't `readonly`, but the method only reads fields (no method calls on `b`), so no defensive copy is needed.
- `Cursor` is a `ref struct` holding a `ReadOnlySpan<char>`: it walks the string with no substring allocations, and the compiler guarantees a `Cursor` can't outlive the text it views.

#### Pitfall

```csharp
struct Vec { public double X, Y; public double Length() => Math.Sqrt(X * X + Y * Y); }

static double Len(in Vec v) => v.Length();   // defensive copy of v before calling Length()
```

`Length` isn't marked `readonly`, so the compiler must assume it might mutate `this` and copies `v` to protect the caller's variable: the `in` saved nothing. Mark the struct `readonly struct Vec` or the method `public readonly double Length()`. Analysers (and `ref readonly` warnings) point these out.

#### Verify it

- In SharpLab, compile `Len` with and without `readonly` on `Length` and compare the IL: the version without has an extra local copy (`stloc`/`ldloca`).
- Try returning `ref` to a local and read error CS8168; try storing a `Span<int>` in a class field and read CS8345.
- Benchmark `ByValue` vs `ByIn` with a 64-byte struct in a loop; with a 16-byte struct the difference often disappears because small structs pass in registers.

#### Check your understanding

1. What is a defensive copy, when does the compiler make one, and how do you prevent it?
2. Why can a method return `ref array[i]` but not `ref localVariable`?
3. List three things you can do with a normal struct that you can't do with a `ref struct`, and explain the shared reason.

#### Discussion question

C# added `ref` returns, `ref` fields and `scoped` over several versions, making the language more like C++ or Rust for performance-critical code. Do these features belong in a managed, garbage-collected language aimed at productivity? Where would you draw the line for your team?

#### Summary

Managed references (`ref`, `in`, `ref readonly`) let you work with structs in place, avoiding copies, and the GC tracks them. Mark structs and methods `readonly` to avoid defensive copies. `ref struct`s can hold references and spans, and the compiler's escape analysis guarantees they never outlive their target, which is why they can't reach the heap.

## Phase II — The runtime

<a id="lecture-04"></a>
### Lecture 04 — From C# to IL to machine code

#### You will be able to

- Read simple IL and map it back to C#.
- Explain tiered compilation, on-stack replacement and dynamic PGO.
- Choose between JIT, ReadyToRun and Native AOT for a deployment.

#### Why this matters

C# performance depends less on the C# compiler, which does few optimisations, than on the JIT. Benchmarks that ignore tiering measure unoptimised code; startup-sensitive apps behave differently from long-running services; and features like reflection interact with AOT. Knowing the pipeline explains all of these.

#### Key definitions

- **IL (CIL)**: the stack-based instruction set in assemblies (`ldarg`, `add`, `call`, `callvirt`, `newobj`, `box`).
- **JIT**: RyuJIT, which compiles IL to native code per method, on first call.
- **Tiered compilation**: tier 0 (fast compile, minimal optimisation) first, then tier 1 (fully optimised) for hot methods.
- **OSR (on-stack replacement)**: switching a method that's stuck in a long-running loop from tier 0 to optimised code mid-execution.
- **Dynamic PGO**: tier 0 code is instrumented to record which types and branches occur; tier 1 uses the profile for guarded devirtualisation, inlining and block layout.
- **ReadyToRun (R2R)**: precompiled native code stored in the assembly alongside IL, used at startup and replaced by tier 1 code when hot.
- **Native AOT**: whole-program ahead-of-time compilation to a native executable, with no JIT at runtime.

#### How it works

```mermaid
flowchart LR
    CS[C# source] -->|Roslyn| IL[IL + metadata<br/>in a .dll]
    IL -->|first call| T0[Tier 0<br/>quick JIT, instrumented]
    IL -.->|R2R image| R2R[Precompiled code]
    T0 -->|called 30+ times<br/>or hot loop: OSR| T1[Tier 1<br/>optimised with PGO]
    R2R -->|hot| T1
    IL -->|publish -p:PublishAot=true| AOT[Native executable<br/>ILC whole-program compile]
```

Roslyn emits straightforward IL: it constant-folds and removes some dead code, but inlining, register allocation, loop optimisations, bounds-check elimination, devirtualisation and vectorisation are the JIT's job.

**Tiering.** A method starts at tier 0. A call counter promotes it after 30 calls (with a short delay to let startup settle); a background thread compiles tier 1 and patches the entry point. Loops in tier 0 methods have patchpoints for OSR, so a `Main` that loops for a minute still ends up optimised.

**Dynamic PGO** (on by default since .NET 8): if a `callvirt IShape.Area` site sees `Circle` 95% of the time, tier 1 emits `if (obj.GetType() == typeof(Circle)) { inlined Circle.Area } else { virtual call }`.

**Devirtualisation and inlining.** Calls on `sealed` types, structs, or where the exact type is known are direct and can be inlined. Small methods (under ~16 bytes of IL by default; more with `AggressiveInlining`) are inlined. Large methods and methods with `try/catch` aren't; since .NET 10 some methods with `try/finally` can be.

#### C# example

```csharp
public static class Demo
{
    public static int SumArray(int[] values)
    {
        int sum = 0;
        for (int i = 0; i < values.Length; i++)
            sum += values[i];
        return sum;
    }
}
```

The IL Roslyn emits (abridged):

```text
IL_0000: ldc.i4.0          // push 0
IL_0001: stloc.0           // sum = 0
IL_0002: ldc.i4.0
IL_0003: stloc.1           // i = 0
IL_0004: br.s IL_0010      // jump to the condition
IL_0006: ldloc.0
IL_0007: ldarg.0
IL_0008: ldloc.1
IL_0009: ldelem.i4         // values[i] (with a bounds check)
IL_000a: add
IL_000b: stloc.0           // sum += ...
IL_000c: ldloc.1
IL_000d: ldc.i4.1
IL_000e: add
IL_000f: stloc.1           // i++
IL_0010: ldloc.1
IL_0011: ldarg.0
IL_0012: ldlen
IL_0013: conv.i4
IL_0014: blt.s IL_0006     // i < values.Length
IL_0016: ldloc.0
IL_0017: ret
```

#### Walk through

- IL is a stack machine: `ldloc`/`ldarg` push, `stloc` pops into a local, `add` pops two and pushes one.
- `ldelem.i4` always implies a bounds check, but at tier 1 the JIT recognises the `i < values.Length` loop pattern and **removes the check**, because `i` is provably in range.
- Tier 1 code for this loop on x64/Arm64 keeps `sum` and `i` in registers and may unroll or vectorise; the IL says nothing about that.
- Rewriting the loop as `for (int i = 0; i < n; i++)` with a cached `n = values.Length` can **prevent** bounds-check elimination on some versions, because the JIT can no longer see the relation to `values.Length`. Idiomatic loops are usually fastest.

#### Pitfall

Measuring with `Stopwatch` around a single call, in Debug, or for the first few iterations measures tier 0 or unoptimised Debug code. Debug builds disable JIT optimisations entirely. Always benchmark Release builds, warm up, and preferably use BenchmarkDotNet, which runs pilot and warm-up iterations, waits for tier 1, and reports statistics.

#### Verify it

- SharpLab: switch between **IL** and **JIT Asm** (Release) for `SumArray` and spot the missing bounds check.
- Set `DOTNET_TieredCompilation=0` and compare startup time and steady-state speed of a small app.
- `DOTNET_JitDisasm="SumArray"` (with `DOTNET_JitStdOutFile` optional) prints the JIT's assembly for a method in a Release build on .NET 7+, for every tier.
- Publish the same app normally, with `-p:PublishReadyToRun=true`, and with `-p:PublishAot=true`; compare startup time and file size.

#### Check your understanding

1. Why does .NET compile methods twice (tier 0 then tier 1) instead of once with full optimisation?
2. What does dynamic PGO let the JIT do at a virtual call site that static compilation can't?
3. Name two features that Native AOT restricts, and why.

#### Discussion question

A JIT can use runtime information (actual CPU features, observed types, values of static readonly fields) that an ahead-of-time compiler can't, but it pays for compilation at runtime and needs warm-up. For a game, a CLI tool and a long-running web service, which model wins and why?

#### Summary

Roslyn produces simple stack-based IL; the JIT does the real optimisation. Tiered compilation compiles quickly first and re-optimises hot methods with profile data (dynamic PGO, OSR). ReadyToRun speeds startup with precompiled code; Native AOT removes the JIT entirely at the cost of dynamic features. Benchmark only optimised, warmed-up Release code.

<a id="lecture-05"></a>
### Lecture 05 — Inside the garbage collector

#### You will be able to

- Explain allocation, marking, compaction and promotion through the generations.
- Choose between workstation, server and concurrent GC and read GC counters.
- Identify allocation patterns that cause gen 2 collections and LOH fragmentation.

#### Why this matters

GC pauses show up as request latency spikes and dropped frames. Most GC problems come from allocation patterns, not from the collector itself, and fixing them requires knowing what makes a collection cheap or expensive.

#### Key definitions

- **Allocation context**: a per-thread chunk of gen 0 memory; allocation is a pointer bump in it.
- **Roots**: references the GC starts tracing from: stack slots and registers (reported by JIT-generated GC info), static fields, GC handles, the finalization queue.
- **Mark / plan / relocate / compact**: the phases of a compacting collection.
- **Card table**: a bitmap recording which older-generation memory was written with references, so a gen 0 collection doesn't have to scan all of gen 2.
- **LOH / POH**: the Large Object Heap (objects ≥ 85 000 bytes) and Pinned Object Heap.
- **Workstation / Server GC; Background GC; DATAS**: GC flavours and modes.

#### How it works

```text
 gen 0 (newest, small)      gen 1 (buffer)        gen 2 (long-lived)        LOH / POH
 ┌──────────────────────┐   ┌──────────────┐      ┌──────────────────────┐  ┌─────────┐
 │ alloc ptr ──►        │   │              │      │                      │  │ big[]   │
 └──────────────────────┘   └──────────────┘      └──────────────────────┘  └─────────┘
        survivors ─────────────► promoted ──────────────► promoted
```

1. **Allocation**: `new` bumps a pointer in the thread's allocation context. When the gen 0 budget is exhausted, a GC is triggered.
2. **Mark**: starting from roots, the GC follows references and marks reachable objects. For a gen 0 GC, it also treats references from older generations recorded in the **card table** as roots (the write barrier set those cards when you stored a young reference into an old object).
3. **Plan and compact**: survivors are slid together and references to them are updated, eliminating fragmentation. Survivors are promoted to the next generation.
4. **Sweep** (sometimes): instead of compacting, free space may be recorded in free lists, notably on the LOH, which isn't compacted by default.

Gen 0 and gen 1 GCs ("ephemeral") are fast because they examine little memory. A **gen 2 GC** examines everything; **background GC** does most of its marking concurrently with your threads, with short pauses at the start and end, and ephemeral GCs can still happen meanwhile.

**Workstation GC** uses one heap, suits desktop apps and games. **Server GC** creates one heap and one GC thread per core, maximising throughput for services; with **DATAS** (default for Server GC in .NET 9+), it starts with fewer heaps and adapts to load to save memory.

#### C# example

```csharp
using System.Diagnostics;

PrintCounts("start");

var survivors = new List<byte[]>();
for (int i = 0; i < 2_000_000; i++)
{
    var temp = new byte[100];                  // dies young: cheap gen 0 garbage
    if (i % 1000 == 0) survivors.Add(new byte[100]);   // survives: promoted
}
PrintCounts("after many short-lived objects");

for (int i = 0; i < 200; i++)
{
    var big = new byte[100_000];               // >= 85 000 bytes: allocated on the LOH
}
PrintCounts("after large allocations");

Console.WriteLine($"Generation of a survivor: {GC.GetGeneration(survivors[0])}");
Console.WriteLine($"Server GC: {System.Runtime.GCSettings.IsServerGC}, latency: {System.Runtime.GCSettings.LatencyMode}");

var info = GC.GetGCMemoryInfo();
Console.WriteLine($"Heap {info.HeapSizeBytes / 1024} KB, pause time {info.PauseTimePercentage}%");

static void PrintCounts(string label) =>
    Console.WriteLine($"{label,-32} gen0={GC.CollectionCount(0)} gen1={GC.CollectionCount(1)} gen2={GC.CollectionCount(2)}");
```

#### Walk through

- The first loop allocates about 250 MB of 100-byte arrays (with object headers); almost all die immediately, causing a number of gen 0 collections and very few gen 1 or gen 2. The exact counts depend on the machine, the GC mode and the .NET version.
- The 2,000 kept arrays survive and are promoted; `GC.GetGeneration` likely reports 1 or 2 by the end.
- `new byte[100_000]` goes straight to the LOH. LOH allocations count against the gen 2 budget, so this loop tends to trigger **gen 2** collections: the expensive kind, from just 20 MB of temporary buffers.
- `GC.GetGCMemoryInfo()` reports heap size and the percentage of time spent paused, which is the number that matters for latency.

#### Pitfall

Allocating large temporary arrays (≥ 85 KB), such as `new byte[1_000_000]` per request or per frame, fills the LOH, triggers gen 2 collections and fragments the LOH (it's swept, not compacted). Rent large buffers from `ArrayPool<byte>.Shared` (or use `RecyclableMemoryStream`) and return them. Calling `GC.Collect()` to "help" is almost always worse: it promotes live objects early and forces full blocking collections.

#### Verify it

- `dotnet-counters monitor -p <pid> --counters System.Runtime` shows gen 0/1/2 counts, allocation rate, heap size, and "% time in GC" live.
- Set `<ServerGarbageCollector>true</ServerGarbageCollector>` or `<ConcurrentGarbageCollection>false</...>` in the project and compare.
- `dotnet-trace collect --profile gc-verbose` records every GC with its reason, generation and pause; open the trace in PerfView or Visual Studio.

#### Check your understanding

1. Why is allocating in .NET usually faster than `malloc`, and where is the real cost of allocation paid?
2. What is the card table for, and what would a gen 0 collection have to do without it?
3. Why can a loop that allocates 100 KB arrays cause far more expensive collections than one allocating ten times as many 10 KB arrays?

#### Discussion question

Unity's Mono runtime uses the Boehm collector, which is non-generational and non-compacting (with optional incremental mode), while CoreCLR's GC is generational and compacting. How should allocation habits differ between the two environments, and what changes when Unity moves to CoreCLR?

#### Summary

The .NET GC is generational and compacting: allocation is a pointer bump, most objects die in cheap gen 0 collections, and survivors are promoted. Gen 2 and LOH collections are the expensive ones; large temporary buffers and mid-life objects cause them. Pick Server GC for throughput, Workstation for client apps, measure with `dotnet-counters`, and pool large buffers rather than calling `GC.Collect`.

<a id="lecture-06"></a>
### Lecture 06 — Finalization, disposal and SafeHandle

#### You will be able to

- Explain what a finalizer costs and when the GC runs it.
- Implement `IDisposable` and `IAsyncDisposable` correctly, including for derived classes.
- Use `SafeHandle` instead of writing finalizers yourself.

#### Why this matters

The GC frees memory, but files, sockets, OS handles, native buffers and database connections need explicit release. Getting disposal wrong leaks handles until the process runs out, and getting finalizers wrong causes crashes on the finalizer thread or objects resurrected after cleanup.

#### Key definitions

- **Finalizer**: `~T()`, compiled to an override of `Object.Finalize`, run by the GC's finalizer thread after the object becomes unreachable.
- **Finalization queue / f-reachable queue**: the GC's list of finalizable objects, and the queue of those found dead and waiting for their finalizer.
- **Resurrection**: a finalizer storing `this` somewhere reachable, bringing a dead object back.
- **SafeHandle**: a runtime class that wraps an OS handle, has a critical finalizer, and protects against handle recycling races.
- **Dispose pattern**: the `Dispose()` / `Dispose(bool disposing)` convention.

#### How it works

When you allocate an object whose type has a finalizer, the runtime records it in the **finalization queue** (making allocation slower). When a GC finds it unreachable, it can't free it yet: it moves it to the **f-reachable queue**, which is a root, so the object and **everything it references** survive and are promoted. The finalizer thread later runs `Finalize`; only a subsequent GC of that generation reclaims the memory. So every finalizable object survives at least one extra collection.

`GC.SuppressFinalize(this)` removes the object from the finalization queue; calling it from `Dispose` means correctly disposed objects pay nothing at collection time.

Finalizers run on one dedicated thread, in no guaranteed order, possibly after the objects they reference were already finalized, and not at all for objects alive at process exit on .NET Core. Therefore a finalizer may only release **unmanaged** state it owns directly, never touch other managed objects.

```mermaid
sequenceDiagram
    participant App
    participant GC
    participant FT as Finalizer thread
    App->>GC: new FileWrapper() → registered in finalization queue
    App-->>App: last reference dropped (no Dispose)
    GC->>GC: gen 0 GC: unreachable but finalizable → f-reachable queue, promoted
    GC->>FT: signal
    FT->>FT: run ~FileWrapper()
    GC->>GC: later gen 1 GC: memory finally reclaimed
```

#### C# example

```csharp
using Microsoft.Win32.SafeHandles;
using System.Runtime.InteropServices;

using (var buffer = new NativeBuffer(1024))
{
    buffer.Span.Fill(0xAB);
    Console.WriteLine(buffer.Span[10]);       // 171
}                                             // Dispose: freed immediately

await using (var log = new AsyncLog("log.txt"))
    await log.WriteAsync("hello");

// A SafeHandle subclass owns the native pointer and has the (critical) finalizer.
sealed class NativeMemoryHandle : SafeHandleZeroOrMinusOneIsInvalid
{
    public NativeMemoryHandle(nuint size) : base(ownsHandle: true)
    {
        unsafe { SetHandle((nint)NativeMemory.Alloc(size)); }
    }
    protected override bool ReleaseHandle()
    {
        unsafe { NativeMemory.Free((void*)handle); }
        return true;
    }
}

// The public class has no finalizer: it just disposes what it owns.
public sealed class NativeBuffer(int length) : IDisposable
{
    private readonly NativeMemoryHandle _handle = new((nuint)length);
    private readonly int _length = length;

    public unsafe Span<byte> Span
    {
        get
        {
            ObjectDisposedException.ThrowIf(_handle.IsClosed, this);
            return new Span<byte>((void*)_handle.DangerousGetHandle(), _length);
        }
    }

    public void Dispose() => _handle.Dispose();
}

public sealed class AsyncLog(string path) : IAsyncDisposable
{
    private readonly StreamWriter _writer = new(path, append: true);
    public Task WriteAsync(string line) => _writer.WriteLineAsync(line);
    public async ValueTask DisposeAsync() => await _writer.DisposeAsync();   // flushes asynchronously
}
```

#### Walk through

- `NativeMemoryHandle` derives from `SafeHandleZeroOrMinusOneIsInvalid`: the runtime handles finalization, reference counting during P/Invoke calls, and thread safety. We only implement `ReleaseHandle`.
- `NativeBuffer` owns a `SafeHandle` and so needs **no finalizer of its own**: if a user forgets to dispose it, the handle's finalizer still frees the memory.
- `Span` checks `IsClosed` so use after dispose throws `ObjectDisposedException` instead of reading freed memory.
- The class is `sealed`, which lets `Dispose()` be simple. An unsealed base class would use `protected virtual void Dispose(bool disposing)` so subclasses can add cleanup.
- `AsyncLog` implements `IAsyncDisposable` because flushing a `StreamWriter` is I/O; `await using` calls `DisposeAsync`.

#### Pitfall

```csharp
class Bad
{
    private readonly FileStream _file = File.OpenWrite("x");
    ~Bad() { _file.Dispose(); }     // touches another managed object from a finalizer
}
```

By the time `~Bad` runs, `_file` may already have been finalized (finalization order is unspecified), and the finalizer adds GC cost to every `Bad`. The class only owns a managed object, so it should implement `IDisposable` and **no finalizer**; `FileStream` has its own safety net through its `SafeFileHandle`.

#### Verify it

- Allocate a million objects with and without a trivial finalizer and compare time and `GC.CollectionCount(1)`.
- Call `GC.Collect(); GC.WaitForPendingFinalizers();` in a test to observe a finalizer running (test-only technique).
- Enable the analyser rules CA1063 (implement IDisposable correctly), CA2000 (dispose objects before losing scope) and CA2213 (disposable fields should be disposed).

#### Check your understanding

1. Why does an object with a finalizer survive at least one more GC than an equivalent object without one?
2. What may a finalizer safely do, and what must it never do?
3. Why does a class that only owns a `FileStream` field not need a finalizer?

#### Discussion question

C# relies on callers to remember `using`, while C++ and Rust run destructors automatically at scope exit. What would it take to give C# deterministic destruction, and why hasn't the language done it? Are analysers a sufficient substitute?

#### Summary

Finalizers are a costly safety net run on a separate thread in unspecified order; they keep objects alive for an extra GC. Release resources deterministically with `IDisposable`/`IAsyncDisposable` and `using`, call `GC.SuppressFinalize` when you do have a finalizer, and wrap raw handles in `SafeHandle` so ordinary classes never need finalizers at all.

## Phase III — Compiler transformations

<a id="lecture-07"></a>
### Lecture 07 — Lambdas and closures, lowered

#### You will be able to

- Rewrite a lambda with captured variables into the class the compiler generates.
- Predict when a lambda allocates and when the compiler caches the delegate.
- Explain the `for` versus `foreach` capture difference from the generated code.

#### Why this matters

Lambdas look free, but a capturing lambda allocates a closure object and a delegate each time it's created, and captured variables live on the heap. In UI code that's irrelevant; in a game's `Update` loop or a server's hot path it's garbage every frame or request. Seeing the lowered code makes the costs obvious. (Since .NET 10 the JIT can stack-allocate a delegate that doesn't escape the method, but the display class holding captured variables is still a heap allocation.)

#### Key definitions

- **Lowering**: the compiler's rewriting of high-level constructs into simpler C# before emitting IL.
- **Display class (closure class)**: a compiler-generated class (`<>c__DisplayClass0_0`) whose fields are the captured variables.
- **Delegate caching**: non-capturing lambdas are stored in a static field of the `<>c` class and reused.
- **Static lambda**: `static x => ...`, which the compiler forbids from capturing anything.

#### How it works

Three cases:

1. **No captures**: the lambda becomes an instance method on a singleton `<>c` class, and the delegate is created once and cached in a static field. Zero allocations after the first call.
2. **Captures locals or parameters**: the compiler creates a display class, moves the captured variables into its fields, and the **enclosing method itself** reads and writes those fields instead of locals. The lambda is an instance method on the display class. One display-class instance per **scope entry** where the captured variable is declared, plus one delegate allocation each time the lambda expression is evaluated.
3. **Captures only `this`**: the lambda becomes an instance method on the enclosing class; a new delegate is allocated each time (no display class).

Since C# 11, method group conversions (`list.ForEach(Console.WriteLine)`) to a static method are also cached.

**Loops.** A `for` loop's `int i` is declared once, outside the body scope, so there's one display class for all iterations. A `foreach` variable is declared **inside** each iteration (since C# 5), so each iteration gets its own display class instance.

#### C# example

```csharp
int threshold = 10;
Func<int, bool> above = x => x > threshold;     // captures threshold
threshold = 20;
Console.WriteLine(above(15));                    // False: the lambda sees the variable, now 20

Func<int, int> square = x => x * x;             // no captures: cached
Console.WriteLine(ReferenceEquals(MakeSquare(), MakeSquare()));   // True

Console.WriteLine(ReferenceEquals(MakeAdder(1), MakeAdder(1)));   // False: new closure each time

static Func<int, int> MakeSquare() => x => x * x;
static Func<int, int> MakeAdder(int n) => x => x + n;
```

What the compiler generates for the first three lines, simplified:

```csharp
[CompilerGenerated]
private sealed class DisplayClass0
{
    public int threshold;
    internal bool Lambda(int x) => x > threshold;
}

var closure = new DisplayClass0();          // allocation 1
closure.threshold = 10;                     // the "local" is now a field
Func<int, bool> above = closure.Lambda;     // allocation 2: the delegate
closure.threshold = 20;                     // the method writes the same field
```

And for `square`:

```csharp
[CompilerGenerated, Serializable]
private sealed class C
{
    public static readonly C Instance = new();
    public static Func<int, int>? Cache;
    internal int Lambda(int x) => x * x;
}

Func<int, int> square = C.Cache ??= C.Instance.Lambda;   // allocated once per process
```

#### Walk through

- `threshold` stops being a stack local: both the outer code and the lambda use `closure.threshold`, which is why the lambda sees the update to 20.
- `MakeSquare` returns the same cached delegate every time, so `ReferenceEquals` is true.
- `MakeAdder(1)` must create a display class holding `n` and a new delegate on every call: two allocations per call, never cached, because the captured value could differ. Since .NET 10 the JIT may stack-allocate the delegate when it doesn't escape, but here it's returned, so both stay on the heap.
- Delegates whose target is an instance method (closures) are invoked slightly faster than delegates to static methods, which is why the compiler uses an instance method on `<>c` even for non-capturing lambdas.

#### Pitfall

```csharp
void Update()
{
    var nearest = enemies.Where(e => e.DistanceTo(player) < range)   // captures this (player, range)
                         .OrderBy(e => e.DistanceTo(player))
                         .FirstOrDefault();
}
```

Run every frame, this allocates a display class (or delegates bound to `this`), several delegates, and LINQ iterator objects per call: steady garbage at 60 or 120 frames per second. In hot paths, write the loop by hand, or hoist cached delegates into fields, and mark helper lambdas `static` so the compiler stops you if they capture.

#### Verify it

- Paste the example into SharpLab with **Results: C#** (lowered) to see the generated `<>c__DisplayClass` and `<>c` classes and the cache field.
- Measure `GC.GetAllocatedBytesForCurrentThread()` around a million calls of `MakeSquare` and `MakeAdder`.
- Add `static` to the `above` lambda and read error CS8820.

#### Check your understanding

1. Rewrite `int count = 0; Action inc = () => count++; inc(); Console.WriteLine(count);` as the code the compiler generates.
2. Why are non-capturing lambdas cached but capturing ones aren't?
3. Using the lowered form, explain why `for` loop lambdas all see the final value while `foreach` lambdas each see their own.

#### Discussion question

The C# team changed `foreach` capture semantics in C# 5, a breaking change, because the old behaviour was "the most common bug report". They kept `for` unchanged. Was that the right call? What would changing `for` have broken?

#### Summary

Non-capturing lambdas compile to cached delegates on a singleton class. Capturing lambdas hoist captured variables into a heap-allocated display class shared by the method and the lambda, plus a delegate allocation per evaluation. Closures capture variables, not values. Use `static` lambdas and hand-written loops where allocations matter.

<a id="lecture-08"></a>
### Lecture 08 — Iterators and LINQ, compiled

#### You will be able to

- Describe the state machine generated for a `yield return` method.
- Explain how LINQ operators chain iterators and where the allocations come from.
- Recognise the optimisations the runtime applies to LINQ pipelines.

#### Why this matters

LINQ is the most readable way to process collections in C#, and also a common source of hidden cost: deferred execution surprises, repeated enumeration, and allocations per query. Understanding iterators explains both the laziness and the costs, and when hand-written loops are worth it.

#### Key definitions

- **Iterator method**: a method returning `IEnumerable<T>`/`IEnumerator<T>` (or the async versions) that contains `yield`.
- **State machine**: the generated class whose `MoveNext()` resumes the method body at the right point.
- **Pull-based pipeline**: each LINQ operator wraps its source and pulls items from it on demand.
- **Duck-typed foreach**: `foreach` works on any type with a suitable `GetEnumerator()`, which lets `List<T>` use a struct enumerator with no allocation.

#### How it works

For

```csharp
static IEnumerable<int> Evens(int max)
{
    for (int i = 0; i <= max; i += 2)
        yield return i;
}
```

the compiler generates roughly:

```csharp
private sealed class EvensIterator : IEnumerable<int>, IEnumerator<int>
{
    private int _state;          // -2: not started (enumerable), 0: before start, 1: after a yield, -1: finished
    private int _current;
    public int max;               // copied parameter
    private int _i;               // hoisted local

    public bool MoveNext()
    {
        switch (_state)
        {
            case 0:
                _state = -1;
                _i = 0;
                goto loopCheck;
            case 1:
                _state = -1;
                _i += 2;
                goto loopCheck;
            default:
                return false;
        }
    loopCheck:
        if (_i <= max)
        {
            _current = _i;
            _state = 1;
            return true;          // "yield return"
        }
        return false;
    }

    public int Current => _current;
    public IEnumerator<int> GetEnumerator()
    {
        if (_state == -2) { _state = 0; return this; }      // first enumeration reuses this object
        return new EvensIterator { max = max, _state = 0 }; // later ones get a fresh copy
    }
    // Reset, Dispose and the non-generic members omitted
}
```

Calling `Evens(10)` only allocates the iterator object; no code from the body runs until `MoveNext()`.

A LINQ pipeline `source.Where(p).Select(f)` creates one iterator object per operator, each holding its source and delegate. Enumerating the outer one calls `MoveNext()` on the inner, and so on, item by item. Allocations per query: one iterator per operator, plus delegates and closures, plus the final enumerator.

The runtime optimises common shapes: `Where` followed by `Select` on a `List<T>` or array fuses into a single `ListWhereSelectIterator`; `Count()` on an `ICollection<T>` reads `.Count` without enumerating; `ToList()` on a `Select` over an array pre-sizes the list; `Sum`, `Min` and `Max` over arrays and spans are vectorised; `First()` after `OrderBy()` finds the minimum without sorting.

`foreach` over a `List<T>` calls `List<T>.GetEnumerator()`, which returns a **struct** `List<T>.Enumerator`: no allocation. `foreach` over an `IEnumerable<T>`-typed variable calls the interface method, which boxes that enumerator.

#### C# example

```csharp
using System.Diagnostics;

var numbers = Enumerable.Range(0, 1_000).ToList();
IEnumerable<int> asInterface = numbers;

Measure("foreach List<T>", () => { long s = 0; foreach (var n in numbers) s += n; return s; });
Measure("foreach IEnumerable<T>", () => { long s = 0; foreach (var n in asInterface) s += n; return s; });
Measure("LINQ Where+Select+Sum", () => numbers.Where(n => n % 2 == 0).Select(n => n * 2L).Sum());
Measure("hand-written loop", () => { long s = 0; foreach (var n in numbers) if (n % 2 == 0) s += n * 2L; return s; });

var lazy = Trace(Enumerable.Range(1, 3)).Select(x => x * 10);
Console.WriteLine("query defined");
foreach (var x in lazy) Console.WriteLine($"got {x}");

static IEnumerable<int> Trace(IEnumerable<int> source)
{
    try
    {
        foreach (var x in source) { Console.WriteLine($"  yielding {x}"); yield return x; }
    }
    finally { Console.WriteLine("  iterator disposed"); }
}

static void Measure(string label, Func<long> body)
{
    body();                                                    // warm up
    long before = GC.GetAllocatedBytesForCurrentThread();
    var sw = Stopwatch.StartNew();
    long result = 0;
    for (int i = 0; i < 10_000; i++) result = body();
    Console.WriteLine($"{label,-24} {sw.Elapsed.TotalMilliseconds,8:F1} ms {(GC.GetAllocatedBytesForCurrentThread() - before) / 10_000,6} B/call");
}
```

#### Walk through

- `foreach` over `List<T>` uses the struct enumerator: 0 bytes per call.
- The same loop through `IEnumerable<T>` boxes the enumerator: about 40 bytes per call, and every `MoveNext`/`Current` is an interface call (dynamic PGO often devirtualises these on .NET 8+).
- The LINQ version allocates the fused `Where+Select` iterator and two delegates (cached, since they don't capture) and calls delegates per element; it's typically a few times slower than the hand-written loop, which allocates nothing.
- The `Trace` output shows laziness: "query defined" prints first, then each "yielding" interleaves with "got", and "iterator disposed" prints when `foreach` finishes and calls `Dispose`, running the iterator's `finally`.

#### Pitfall

```csharp
IEnumerable<Order> orders = LoadOrders();      // an iterator reading a file or a database
if (orders.Any())                               // enumeration 1
    Console.WriteLine($"{orders.Count()} orders");   // enumeration 2
foreach (var o in orders) Process(o);           // enumeration 3
```

Each operation re-runs the source: the file is read three times, or the query runs three times and might return different results each time. Materialise once (`var list = LoadOrders().ToList();`) or design the API to return `IReadOnlyList<T>`. Analyser CA1851 warns about possible multiple enumeration.

#### Verify it

- In SharpLab, look at the lowered C# for `Evens` to see the real state machine, including `<>1__state` and `<>2__current` fields.
- Step through `Trace` in a debugger and watch the call stack: each `MoveNext` passes through every operator.
- Benchmark LINQ vs loops with BenchmarkDotNet and `[MemoryDiagnoser]` on .NET 10; note how much smaller the gap is for `Sum`, `Count` and `ToArray` than for chained `Where`/`Select` with closures.

#### Check your understanding

1. When does the body of an iterator method start executing, and why does that delay argument validation?
2. Where do the allocations in `list.Where(x => x > limit).Select(x => x * 2).ToList()` come from?
3. Why does `foreach` over a `List<T>` variable allocate nothing, while `foreach` over the same list typed as `IEnumerable<T>` allocates?

#### Discussion question

Some teams ban LINQ in hot paths (common in game studios), others use it everywhere and optimise only what profiling shows. Given what LINQ compiles to and how much the runtime now optimises it, what policy would you set, and how would you enforce it?

#### Summary

`yield return` compiles to a state-machine class whose `MoveNext` resumes the method; nothing runs until enumeration begins, and `finally` runs on `Dispose`. LINQ chains these iterators into a pull-based pipeline, allocating iterators, delegates and closures per query. The runtime fuses and specialises common patterns, but repeated enumeration and per-frame queries still cost; materialise results and hand-write hot loops.

<a id="lecture-09"></a>
### Lecture 09 — The async state machine

#### You will be able to

- Describe the code generated for an `async` method and what happens at each `await`.
- Explain `SynchronizationContext`, `TaskScheduler` and `ConfigureAwait(false)`.
- Implement a custom awaitable and a minimal single-threaded synchronization context.

#### Why this matters

`async`/`await` hides a lot of machinery, and most async bugs (deadlocks, lost exceptions, unexpected thread hops, allocations in hot paths) come from not knowing what it does. Game engines like Unity build their own awaitables on the same pattern, so understanding it transfers directly.

#### Key definitions

- **Awaitable**: any type with a `GetAwaiter()` method returning an **awaiter** that has `IsCompleted`, `OnCompleted(Action)` (or `UnsafeOnCompleted`) and `GetResult()`.
- **Async method builder**: `AsyncTaskMethodBuilder<T>` (or a custom one) that creates the returned task and completes it.
- **Continuation**: the rest of the method after an `await`, scheduled to run when the awaited operation completes.
- **SynchronizationContext**: an abstraction for "run this on the right thread"; UI frameworks and Unity install one that posts to the main thread.
- **ExecutionContext**: ambient state (like `AsyncLocal<T>` values and culture) that flows across awaits.

#### How it works

```csharp
async Task<int> GetLengthAsync(string url)
{
    var text = await http.GetStringAsync(url);
    return text.Length;
}
```

becomes, in outline:

```csharp
Task<int> GetLengthAsync(string url)
{
    var sm = new StateMachine { url = url, builder = AsyncTaskMethodBuilder<int>.Create(), state = -1 };
    sm.builder.Start(ref sm);          // runs MoveNext synchronously until the first incomplete await
    return sm.builder.Task;
}

struct StateMachine : IAsyncStateMachine
{
    public int state; public string url; public AsyncTaskMethodBuilder<int> builder;
    private TaskAwaiter<string> awaiter;

    public void MoveNext()
    {
        try
        {
            if (state != 0)
            {
                awaiter = http.GetStringAsync(url).GetAwaiter();
                if (!awaiter.IsCompleted)
                {
                    state = 0;
                    builder.AwaitUnsafeOnCompleted(ref awaiter, ref this);   // boxes the struct to the heap once
                    return;                                                  // return to the caller
                }
            }
            state = -1;
            string text = awaiter.GetResult();        // result or rethrown exception
            builder.SetResult(text.Length);
        }
        catch (Exception ex) { builder.SetException(ex); }
    }
}
```

- If every awaited operation is already complete, the method runs synchronously to the end and **allocates nothing** beyond the task (and not even that for cached results or `ValueTask`).
- On the first incomplete await, the state machine struct is boxed so the continuation can find it later; locals that live across awaits are fields of it.
- **Where does the continuation run?** By default, `await` captures `SynchronizationContext.Current` (or a non-default `TaskScheduler`). If one exists, the continuation is posted to it (the UI thread, Unity's main thread). Otherwise it runs on the thread pool, often inline on the thread that completed the operation. `ConfigureAwait(false)` skips capturing the context.
- Exceptions are stored in the task and rethrown by `GetResult()` at the `await`, with the original stack trace preserved via `ExceptionDispatchInfo`.

.NET 11 previews **runtime async**, where the runtime implements suspension directly so most of this generated code and boxing disappears; the semantics stay the same.

#### C# example

```csharp
using System.Collections.Concurrent;
using System.Runtime.CompilerServices;

var ctx = new SingleThreadContext();
ctx.Run(async () =>
{
    Console.WriteLine($"start      thread {Environment.CurrentManagedThreadId}");
    await Task.Delay(50);                                  // continuation posted back to ctx
    Console.WriteLine($"after await thread {Environment.CurrentManagedThreadId}");
    await Task.Delay(50).ConfigureAwait(false);            // continuation on the thread pool
    Console.WriteLine($"after CA(f) thread {Environment.CurrentManagedThreadId}");
    await new Frames(3);                                   // a custom awaitable
    Console.WriteLine("three ticks later");
});

// A minimal single-threaded SynchronizationContext, like a UI or game main loop.
sealed class SingleThreadContext : SynchronizationContext
{
    private readonly BlockingCollection<(SendOrPostCallback, object?)> _queue = new();

    public override void Post(SendOrPostCallback d, object? state) => _queue.Add((d, state));

    public void Run(Func<Task> work)
    {
        var previous = Current;
        SetSynchronizationContext(this);
        try
        {
            var task = work();
            task.ContinueWith(_ => _queue.CompleteAdding(), TaskScheduler.Default);
            foreach (var (callback, state) in _queue.GetConsumingEnumerable())
                callback(state);                            // the "main loop"
            task.GetAwaiter().GetResult();                  // surface exceptions
        }
        finally { SetSynchronizationContext(previous); }
    }
}

// A custom awaitable: completes after n timer ticks, on whatever thread the timer uses.
readonly struct Frames(int count)
{
    public Awaiter GetAwaiter() => new(count);

    public readonly struct Awaiter(int count) : INotifyCompletion
    {
        public bool IsCompleted => count <= 0;
        public void OnCompleted(Action continuation)
        {
            int remaining = count;
            Timer? timer = null;
            timer = new Timer(_ =>
            {
                if (Interlocked.Decrement(ref remaining) == 0) { timer!.Dispose(); continuation(); }
            }, null, 16, 16);
        }
        public void GetResult() { }
    }
}
```

#### Walk through

- `ctx.Run` installs the context and pumps its queue on the current thread: that's what a UI framework's message loop or Unity's player loop does.
- After `await Task.Delay(50)`, the awaiter sees a captured `SynchronizationContext` and **posts** the continuation to it, so "after await" prints the same thread ID as "start".
- With `ConfigureAwait(false)`, the continuation runs on a thread-pool thread: a different ID. Every later line in that method also stays off the context.
- `Frames` shows the awaiter pattern: `IsCompleted` is checked first; if false, the state machine calls `OnCompleted` with its `MoveNext` as the continuation; later `GetResult` returns the value. Custom awaiters don't have to respect the synchronization context; ours resumes on a timer thread. Unity's `Awaitable` follows the same pattern but resumes on the main thread.
- If the lambda threw, the exception would be stored in `task` and rethrown by `GetResult()` after the loop.

#### Pitfall

```csharp
// Inside a UI event handler or on Unity's main thread:
var data = LoadAsync().Result;   // deadlock
```

The current thread blocks in `.Result`. `LoadAsync`'s continuation was posted to the same single-threaded context, which can't run it because its only thread is blocked. In our `SingleThreadContext`, calling `.Result` inside the lambda would hang forever for exactly that reason. Await all the way up; in library code, use `ConfigureAwait(false)` so your continuations never need the caller's context.

#### Verify it

- Run the example and compare the thread IDs.
- Put an `async` method into SharpLab with **Results: C#** to see the full generated `<GetLengthAsync>d__0` struct and builder calls.
- Count allocations of an async method that awaits `Task.CompletedTask` versus `Task.Yield()` using `GC.GetAllocatedBytesForCurrentThread`.

#### Check your understanding

1. What three members must an awaiter have, and in what order does the generated code use them?
2. When does an `async` method's state machine get boxed onto the heap, and when does it never get boxed?
3. What exactly does `ConfigureAwait(false)` change, and why is it recommended in libraries but usually unnecessary in ASP.NET Core application code?

#### Discussion question

`await` captures the synchronization context by default, which makes UI code correct automatically but makes library code slower and deadlock-prone unless it opts out everywhere. Would the opposite default have been better? Consider UI apps, servers and game engines.

#### Summary

An `async` method becomes a state-machine struct driven by a method builder. Each `await` checks `IsCompleted`; if the operation isn't done, the state machine is boxed (once), registers `MoveNext` as the continuation and returns. Continuations go to the captured `SynchronizationContext` unless `ConfigureAwait(false)` is used. Any type with the awaiter pattern can be awaited, which is how game engines plug frame-based waiting into `async`.

## Phase IV — Concurrency, memory and performance

<a id="lecture-10"></a>
### Lecture 10 — The memory model, Interlocked and a spinlock

#### You will be able to

- State what the .NET memory model guarantees about reordering and visibility.
- Use `Volatile`, `Interlocked` and memory barriers correctly.
- Build a correct spinlock with compare-and-swap and explain why `lock` is usually better.

#### Why this matters

Without synchronisation, compilers and CPUs may reorder memory operations and cache values, so one thread can see another's writes late or out of order. Most code avoids the issue with locks and concurrent collections, but lock-free counters, flags, lazy initialisation and double-checked locking all depend on the memory model, and Arm64 machines (Apple Silicon, many cloud servers, phones) expose bugs that x64 hides.

#### Key definitions

- **Data race**: two threads access the same location, at least one writes, without synchronisation.
- **Acquire / release**: a read with acquire semantics prevents later operations from moving before it; a write with release semantics prevents earlier operations from moving after it.
- **Full fence**: prevents any reordering across it (`Interlocked` operations and `Thread.MemoryBarrier`).
- **CAS (compare-and-swap)**: `Interlocked.CompareExchange(ref x, newValue, expected)` atomically writes `newValue` only if `x == expected`, returning the old value.
- **Torn read**: reading a value that's half old and half new; reads and writes of `long` aren't guaranteed atomic on 32-bit platforms, and struct copies are never atomic.

#### How it works

The .NET memory model (documented in the runtime repository) guarantees, on every platform:

- Reads and writes of aligned values up to pointer size (references, `int`, `long` on 64-bit) are **atomic**.
- `volatile` fields and `Volatile.Read`/`Write` have **acquire/release** semantics.
- **Object publication is safe**: if one thread writes a reference to a newly constructed object to a shared location, another thread that reads the reference sees the object's initialised fields (the runtime inserts the necessary barriers on weak hardware).
- `Interlocked.*` operations are atomic and act as full fences. `lock` (Monitor), `Lock`, `SemaphoreSlim`, `Task` completion and thread start/join all imply the necessary barriers.

What is **not** guaranteed: that a non-volatile read in a loop is re-read from memory (the JIT may hoist it out of the loop), or that two plain writes are seen by another thread in program order on Arm64.

```text
Thread A                          Thread B
data = 42;                        while (!ready) { }     // may spin forever: read hoisted
ready = true;                     Console.WriteLine(data); // may print 0 on Arm64: reordered
```

Fix: `Volatile.Write(ref ready, true)` in A (release: `data` is written before `ready`) and `Volatile.Read(ref ready)` in B (acquire: `data` is read after `ready`).

#### C# example

```csharp
var counter = new Counters();
Parallel.For(0, 1_000_000, _ => { counter.Racy++; Interlocked.Increment(ref counter.Atomic); });
Console.WriteLine($"racy {counter.Racy}, atomic {counter.Atomic}");   // racy is usually lower

var spin = new TinySpinLock();
long total = 0;
Parallel.For(0, 1_000_000, _ =>
{
    spin.Enter();
    try { total++; }
    finally { spin.Exit(); }
});
Console.WriteLine($"spinlock total {total}");   // exactly 1 000 000

Console.WriteLine(AtomicMax(ref counter.Atomic, 5));   // returns the max actually stored

static long AtomicMax(ref long target, long value)
{
    long current = Volatile.Read(ref target);
    while (value > current)
    {
        long seen = Interlocked.CompareExchange(ref target, value, current);
        if (seen == current) return value;     // we won
        current = seen;                        // someone else changed it: retry
    }
    return current;
}

class Counters { public long Racy; public long Atomic; }

struct TinySpinLock
{
    private int _held;                         // 0 = free, 1 = held

    public void Enter()
    {
        var spinner = new SpinWait();
        while (Interlocked.CompareExchange(ref _held, 1, 0) != 0)   // acquire: full fence
            spinner.SpinOnce();                // spin, then yield, then sleep
    }

    public void Exit() => Volatile.Write(ref _held, 0);            // release
}
```

#### Walk through

- `counter.Racy++` is a read-modify-write; concurrent increments overwrite each other, so the result is usually well below a million. `Interlocked.Increment` uses an atomic instruction (`lock xadd` on x64, `ldaddal` on Arm64 with LSE) and is always exact.
- `TinySpinLock.Enter` uses CAS to change `_held` from 0 to 1; only one thread can succeed. Because `Interlocked` is a full fence, reads inside the critical section can't move before acquiring.
- `Exit` uses `Volatile.Write`, a release: writes inside the critical section (`total++`) are visible before the lock appears free.
- `SpinWait` spins briefly, then yields the thread, then sleeps, avoiding burning a core if the holder was descheduled.
- `AtomicMax` is the standard CAS loop: read, compute, try to swap; if another thread changed the value meanwhile, retry with what it wrote.
- `TinySpinLock` is a **struct**: copying it would copy the lock state, so it must only be used through a field or `ref`, which is a reason the framework's `SpinLock` warns about being passed by value.

#### Pitfall

```csharp
private static Config? _instance;
public static Config Instance
{
    get
    {
        if (_instance == null)
            lock (_gate)
                if (_instance == null)
                    _instance = new Config();
        return _instance;
    }
}
```

This double-checked locking is correct in .NET because of the publication guarantee, but it's easy to break (for instance by initialising fields after assigning `_instance`, or by writing a struct). Prefer `Lazy<T>` or `LazyInitializer.EnsureInitialized`, which encode the right barriers. Likewise, prefer `lock`/`Lock` to hand-written spinlocks: Monitor already spins briefly before blocking, handles recursion and priority problems, and is diagnosable.

#### Verify it

- Run the example on an Arm64 machine (Apple Silicon) as well as x64.
- Write the `ready`/`data` program with plain fields in Release and see whether B's loop ever terminates; then fix it with `Volatile`.
- Inspect the JIT output for `Interlocked.Increment` and `Volatile.Write` on x64 and Arm64 in SharpLab or with `DOTNET_JitDisasm`.

#### Check your understanding

1. Why can a `while (!_stop) { }` loop on a non-volatile field run forever in a Release build?
2. What does `Interlocked.CompareExchange` return, and how does a CAS loop use it?
3. In the spinlock, why is acquire implemented with `CompareExchange` and release with `Volatile.Write` rather than another `CompareExchange`?

#### Discussion question

x64 has a strong memory model that hides many reordering bugs; Arm64 is weaker. As .NET runs increasingly on Arm64 servers and Apple Silicon, how should teams test concurrent code, and is it reasonable to expect application developers to understand acquire/release semantics at all?

#### Summary

Aligned pointer-sized reads and writes are atomic, but without synchronisation they may be cached or reordered. `Volatile` gives acquire/release ordering, `Interlocked` gives atomic read-modify-write with full fences, and locks give both plus mutual exclusion. CAS loops build lock-free updates. Use `Lazy<T>`, `lock` and concurrent collections first; reach for raw primitives only with measurements and tests on Arm64.

<a id="lecture-11"></a>
### Lecture 11 — Span, Memory and safe low-level code

#### You will be able to

- Explain how `Span<T>` is represented and why slicing is free.
- Choose between `Span<T>`, `ReadOnlySpan<T>`, `Memory<T>` and arrays in APIs.
- Write allocation-free parsing and formatting code with spans, `stackalloc` and pooled buffers.

#### Why this matters

Before spans, high-performance .NET code meant `unsafe` pointers or many `Substring` and `byte[]` allocations. `Span<T>` gives pointer-like performance with bounds checking and memory safety, and the whole base library (parsing, formatting, I/O, encoding, cryptography) now has span-based overloads. It's the foundation of fast .NET code, including game code.

#### Key definitions

- **`Span<T>`**: a `ref struct` with a `ref T` field (the start) and an `int` length, viewing contiguous memory of any origin.
- **`ReadOnlySpan<T>`**: the same, without write access; `string` converts implicitly to `ReadOnlySpan<char>` (C# 14 also lets span conversions apply to extension receivers and type inference).
- **`Memory<T>`**: a regular struct (object + index + length) that can live on the heap and be converted to a `Span<T>` when needed.
- **`stackalloc`**: allocates a buffer on the stack, freed when the method returns.
- **`ArrayPool<T>`**: a shared pool of arrays to rent and return instead of allocating.

#### How it works

```text
string "Hello, World" on the heap
   ┌───────┬──────────────────────────────┐
   │header │ H e l l o ,   W o r l d      │
   └───────┴──────────────────────────────┘
                         ▲
ReadOnlySpan<char> word = text.AsSpan(7, 5)
   { ref = &text[7], length = 5 }   → "World", no copy
```

Slicing a span creates a new span with a different `ref` and length: two integer operations, no allocation. Indexing is bounds-checked against the span's length, and the JIT eliminates checks in simple loops, just as for arrays.

Because `Span<T>` can point into the stack (`stackalloc`) or into the middle of a heap object (an interior pointer the GC understands), it must never escape to the heap: that's why it's a `ref struct` (lecture 03). For async methods, fields and collections, use `Memory<T>`/`ReadOnlyMemory<T>`, which hold an array or a `MemoryManager<T>` and convert to a span with `.Span` at the point of use.

API guidance:

| Parameter type | Use when |
|---|---|
| `ReadOnlySpan<T>` | synchronous method that only reads (accepts arrays, strings, stack buffers, slices) |
| `Span<T>` | synchronous method that writes into a caller's buffer |
| `ReadOnlyMemory<T>` / `Memory<T>` | async methods, or the data must be stored |
| `T[]` | the method needs to keep or own the array |

#### C# example

```csharp
using System.Buffers;
using System.Text;

ReadOnlySpan<char> line = "2026-12-08,42.5,Oslo";
Console.WriteLine(ParseRecord(line));

Span<byte> utf8 = stackalloc byte[64];                        // no heap allocation
int written = Encoding.UTF8.GetBytes("héllo", utf8);
Console.WriteLine(Convert.ToHexString(utf8[..written]));      // 68C3A96C6C6F

Console.WriteLine(FormatPoint(3.5, -2));

byte[] rented = ArrayPool<byte>.Shared.Rent(100_000);          // may be larger than asked
try
{
    var buffer = rented.AsSpan(0, 100_000);
    buffer.Fill(1);
    Console.WriteLine(buffer.IndexOfAnyExcept((byte)1));       // -1: vectorised search
}
finally
{
    ArrayPool<byte>.Shared.Return(rented);
}

static (DateOnly Date, double Value, string City) ParseRecord(ReadOnlySpan<char> s)
{
    Span<Range> parts = stackalloc Range[3];
    if (s.Split(parts, ',') != 3) throw new FormatException();
    return (DateOnly.ParseExact(s[parts[0]], "yyyy-MM-dd"),
            double.Parse(s[parts[1]], System.Globalization.CultureInfo.InvariantCulture),
            s[parts[2]].ToString());                           // the only allocation: the city
}

static string FormatPoint(double x, double y) =>
    string.Create(null, stackalloc char[64], $"({x:F2}, {y:F2})");   // formats into a stack buffer
```

#### Walk through

- `ParseRecord` splits into a stack-allocated `Span<Range>`, then parses each slice directly: `DateOnly.ParseExact` and `double.Parse` both accept `ReadOnlySpan<char>`. Only the returned city string allocates.
- `Encoding.UTF8.GetBytes(string, Span<byte>)` writes into the stack buffer and returns the count; `utf8[..written]` slices to the valid part.
- `string.Create` with an initial stack buffer uses the interpolation handler to format directly into it, allocating only the final string.
- `ArrayPool<byte>.Shared.Rent` returns an array **at least** as large as requested; always slice to the length you asked for, and always return it in `finally`.
- `IndexOfAnyExcept` and most span searches are vectorised with SIMD in .NET 8+.

#### Pitfall

```csharp
Span<byte> buffer = stackalloc byte[length];   // length comes from user input
```

`stackalloc` with an unbounded size can overflow the stack (about 1 MB per thread on Windows; it varies by OS and thread, for example 8 MB for the main thread on Linux and macOS), which crashes the process immediately and can't be caught. Use a constant upper bound and fall back to the pool:

```csharp
byte[]? rented = null;
Span<byte> buffer = length <= 256 ? stackalloc byte[256] : (rented = ArrayPool<byte>.Shared.Rent(length));
buffer = buffer[..length];
try { /* use buffer */ } finally { if (rented is not null) ArrayPool<byte>.Shared.Return(rented); }
```

Also: never use a rented array after returning it; another caller may already be writing to it.

#### Verify it

- Benchmark `ParseRecord` against a `string.Split`-based version with BenchmarkDotNet's `[MemoryDiagnoser]`: compare allocated bytes per operation.
- Try storing a `Span<char>` in a field of a class or capturing it in a lambda and read the compiler errors.
- In SharpLab, view the JIT output for a loop over a span: note the single bounds check hoisted before the loop.

#### Check your understanding

1. What two fields make up a `Span<T>`, and why is slicing it allocation-free?
2. Why can't an `async` method have a `Span<T>` local that lives across an `await`, and what do you use instead?
3. Why must you slice the array returned by `ArrayPool<T>.Shared.Rent(n)` to `n` elements?

#### Discussion question

Span-based APIs make the base library fast but have doubled its surface area (most methods now have string and span overloads) and added rules (`ref struct`, `scoped`) that many developers find confusing. Was this the right trade-off for .NET, and should application code adopt spans broadly or only in measured hot spots?

#### Summary

`Span<T>` is a bounds-checked reference plus length over any contiguous memory: arrays, strings, stack or native memory. Slicing is free, and the base library parses, formats and encodes directly from spans. Spans are `ref struct`s and stay on the stack; `Memory<T>` is their heap-friendly counterpart for async and storage. Combine `stackalloc` with bounded sizes and `ArrayPool` for allocation-free code.

<a id="lecture-12"></a>
### Lecture 12 — Interop: P/Invoke and unsafe code

#### You will be able to

- Call a native C function from C# with `LibraryImport` and get the marshalling right.
- Explain blittable types, pinning and why the GC must not move memory native code is using.
- Use `unsafe` code, pointers and function pointers responsibly.

#### Why this matters

Games, graphics, audio, hardware and OS APIs are written in C and C++. Unity and Godot are C++ engines with C# scripting layers built on exactly this interop, and every `DllImport` in a .NET app is a potential crash if marshalling or lifetimes are wrong. Interop is where managed safety ends, so it pays to know the rules.

#### Key definitions

- **P/Invoke**: calling an exported native function by declaring it in C#.
- **Marshalling**: converting arguments between managed and native representations (strings, arrays, structs, callbacks).
- **Blittable type**: a type with the same representation in managed and native memory (`int`, `double`, pointers, structs of blittable fields with sequential layout); passed without conversion.
- **Pinning**: preventing the GC from moving an object while native code holds its address (`fixed`, `GCHandle.Alloc(..., Pinned)`, the Pinned Object Heap).
- **`LibraryImport`**: the source-generated replacement for `DllImport` (.NET 7+), generating marshalling code at compile time; required for Native AOT-friendly interop.
- **Function pointer**: `delegate* unmanaged<int, int>`, a raw native callable without a delegate object.

#### How it works

When you call a P/Invoke, a **stub** transitions from managed to native code: it marshals arguments, switches the thread to preemptive GC mode (so the GC can run while native code executes, which is why pointers into movable memory must be pinned), calls the function, then switches back and marshals results.

With `DllImport`, the runtime generates the stub at runtime (IL stubs). With `LibraryImport`, a source generator writes the marshalling C# into your assembly, and the actual P/Invoke underneath only uses blittable types. This is faster to start, debuggable, and works with trimming and AOT.

Blittable arguments (`int`, `double`, `nint`, pointers, blittable structs passed by pointer) need no work. Strings must be converted (UTF-8 or UTF-16), arrays of blittable types are pinned and passed directly, `bool` is ambiguous (C's `int`, 1-byte `bool`, Win32 `BOOL`) and needs `[MarshalAs]`. Managed delegates passed as callbacks must be kept alive while native code may call them.

#### C# example

```csharp
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;

// libc on macOS/Linux; on Windows use "msvcrt" or "ucrtbase".
Console.WriteLine(Native.strlen("hello, interop"));                 // 14

int[] data = [5, 3, 9, 1, 7];
unsafe
{
    fixed (int* p = data)                                           // pin while qsort runs
        Native.qsort(p, (nuint)data.Length, sizeof(int), &CompareInts);
}
Console.WriteLine(string.Join(",", data));                          // 1,3,5,7,9

Span<Vertex> vertices = stackalloc Vertex[2];
vertices[0] = new Vertex(1, 2, 3);
unsafe
{
    fixed (Vertex* v = vertices)
    {
        float* floats = (float*)v;                                   // reinterpret as floats
        Console.WriteLine(floats[2]);                                // 3
    }
}

[UnmanagedCallersOnly(CallConvs = [typeof(CallConvCdecl)])]
static unsafe int CompareInts(void* a, void* b) => (*(int*)a).CompareTo(*(int*)b);

static partial class Native
{
    [LibraryImport("libc", StringMarshalling = StringMarshalling.Utf8)]
    internal static partial nuint strlen(string s);

    [LibraryImport("libc")]
    internal static unsafe partial void qsort(void* baseAddr, nuint count, nuint size,
        delegate* unmanaged[Cdecl]<void*, void*, int> compare);
}

[StructLayout(LayoutKind.Sequential)]
readonly record struct Vertex(float X, float Y, float Z);           // blittable: 12 bytes
```

The project needs `<AllowUnsafeBlocks>true</AllowUnsafeBlocks>`.

#### Walk through

- `strlen`: the generator emits code that converts the string to a stack or pooled UTF-8 buffer with a null terminator, calls the real P/Invoke with a `byte*`, and frees the buffer.
- `qsort` takes a native function pointer. `&CompareInts` is a `delegate* unmanaged[Cdecl]` to a static method marked `[UnmanagedCallersOnly]`, so native code can call it directly without a delegate object or a reverse-P/Invoke thunk that must be kept alive.
- `fixed (int* p = data)` pins the array for the duration of the call; native `qsort` sorts the managed array in place.
- `Vertex` is blittable with sequential layout, so a `Vertex*` can be reinterpreted as `float*`. This is how engines pass vertex buffers to GPUs without copying.
- In C# 15 with the preview memory-safety rules, declaring pointers and `fixed` no longer need an `unsafe` block; dereferencing still does, which concentrates `unsafe` on the lines that can actually corrupt memory.

#### Pitfall

```csharp
[DllImport("native")] static extern void RegisterCallback(Action<int> cb);

void Setup() => RegisterCallback(value => Console.WriteLine(value));   // delegate may be collected
```

The marshaller creates a native thunk for the delegate, but nothing in managed code keeps the delegate alive. After the next GC, native code calls a freed thunk and the process crashes, often much later and far from the cause. Store the delegate in a field for as long as native code may call it, or use `[UnmanagedCallersOnly]` static functions with function pointers, passing context through a `GCHandle`.

#### Verify it

- Look at the generated file for `Native` (in your IDE under Dependencies → Analyzers → `Microsoft.Interop.LibraryImportGenerator`) to see the marshalling code.
- Enable the `DisableRuntimeMarshalling` assembly attribute and see which signatures stop compiling: only blittable ones remain.
- Run with `DOTNET_gcStress` (on a checked runtime) or simply call `GC.Collect()` in a loop to flush out unpinned-pointer and collected-delegate bugs in interop code.

#### Check your understanding

1. What makes a type blittable, and why does it matter for P/Invoke performance?
2. Why must memory be pinned while native code holds a pointer to it, given that the GC runs only at safepoints?
3. What advantages does `LibraryImport` have over `DllImport`?

#### Discussion question

Game engines expose native objects to C# through handles and wrapper classes (a Unity `GameObject` is a managed shell around a native C++ object). What problems does this split create, such as objects that are "destroyed" natively but not null in C#, and how would you design the boundary differently?

#### Summary

P/Invoke stubs marshal arguments and transition between managed and native code; blittable types cross for free, strings, `bool`s and delegates need care. Pin memory that native code uses, keep callback delegates alive or use `[UnmanagedCallersOnly]` function pointers, and prefer `LibraryImport` for source-generated, AOT-friendly marshalling. Keep `unsafe` small, isolated and tested.

<a id="lecture-13"></a>
### Lecture 13 — Performance engineering

#### You will be able to

- Run a benchmark with BenchmarkDotNet and read its results, including allocations.
- Diagnose CPU, allocation and contention problems with the .NET diagnostic tools.
- Apply the highest-value optimisations: fewer allocations, better data layout, vectorisation and caching.

#### Why this matters

Performance work without measurement is guessing, and guesses are usually wrong: the slow part of a program is rarely where intuition says. This lecture ties the course together into a method: measure, find the bottleneck, apply the mechanism you now understand, and measure again.

#### Key definitions

- **Microbenchmark**: a measurement of a small piece of code in isolation, with warm-up and statistics.
- **Throughput / latency / tail latency**: operations per second; time per operation; the slowest percentiles (p99), often dominated by GC pauses or contention.
- **Hot path**: code that runs often enough to matter, as shown by a profiler.
- **SIMD**: single instruction, multiple data; processing several values per instruction with `Vector128<T>`, `Vector256<T>`, `Vector<T>`.
- **Allocation rate**: bytes allocated per second; the main driver of GC frequency.

#### How it works

The loop:

1. **Define the goal** in numbers: p99 latency under 50 ms, 60 frames per second on target hardware, 10 000 requests per second.
2. **Measure the whole system** under realistic load: `dotnet-counters` (CPU, allocation rate, GC counts, thread-pool queue length, lock contention), then `dotnet-trace` or a profiler (Visual Studio, Rider/dotTrace, PerfView) for CPU and allocation stacks.
3. **Find the bottleneck**: the top stacks by CPU time, the top allocating types, or the lock with the most contention.
4. **Microbenchmark** the candidate code and alternatives with BenchmarkDotNet.
5. **Change one thing**, re-run both the benchmark and the system measurement.

Highest-value techniques, roughly in order of payoff:

| Technique | Mechanism (lecture) |
|---|---|
| Better algorithm or data structure | — |
| Avoid repeated work: caching, materialising queries | 08 |
| Reduce allocations: structs, spans, pools, no closures in hot paths | 01, 05, 07, 11 |
| Data layout: arrays of structs, contiguous memory | 01 |
| Avoid boxing and interface dispatch with constrained generics | 02 |
| Remove contention: partition state, lock-free counters | 10 |
| Vectorise: built-in span methods, `Vector128/256` | 11 |
| Startup: ReadyToRun or Native AOT, source generators | 04 |

#### C# example

```csharp
using System.Numerics;
using System.Runtime.Intrinsics;
using BenchmarkDotNet.Attributes;
using BenchmarkDotNet.Running;

BenchmarkRunner.Run<SumBenchmarks>();

[MemoryDiagnoser]
public class SumBenchmarks
{
    private float[] _data = [];

    [Params(1_000, 1_000_000)]
    public int N;

    [GlobalSetup]
    public void Setup() => _data = Enumerable.Range(0, N).Select(i => (float)(i % 100)).ToArray();

    [Benchmark(Baseline = true)]
    public float Linq() => _data.Where(x => x > 50).Sum();

    [Benchmark]
    public float Loop()
    {
        float sum = 0;
        foreach (var x in _data) if (x > 50) sum += x;
        return sum;
    }

    [Benchmark]
    public float Simd()
    {
        var span = _data.AsSpan();
        var threshold = Vector256.Create(50f);
        var acc = Vector256<float>.Zero;
        int i = 0;
        for (; i <= span.Length - Vector256<float>.Count; i += Vector256<float>.Count)
        {
            var v = Vector256.Create(span.Slice(i, Vector256<float>.Count));
            var mask = Vector256.GreaterThan(v, threshold);
            acc += Vector256.ConditionalSelect(mask, v, Vector256<float>.Zero);
        }
        float sum = Vector256.Sum(acc);
        for (; i < span.Length; i++) if (span[i] > 50) sum += span[i];   // tail
        return sum;
    }
}
```

Run with `dotnet run -c Release`. Typical shape of the results on a modern x64 or Arm64 machine:

| Method | N | Mean | Ratio | Allocated |
|---|---|---|---|---|
| Linq | 1 000 000 | ~2.5 ms | 1.00 | ~100 B |
| Loop | 1 000 000 | ~0.8 ms | ~0.3 | 0 B |
| Simd | 1 000 000 | ~0.1 ms | ~0.05 | 0 B |

#### Walk through

- `[MemoryDiagnoser]` adds the **Allocated** column: bytes per operation. `[Params]` runs each benchmark for each N, so you see both small-input overhead and large-input throughput.
- `Linq` allocates the `Where` iterator and calls a delegate per element; for small N, the fixed overhead dominates.
- `Loop` removes the delegate calls and allocations, but the branch on `x > 50` is unpredictable for this data pattern.
- `Simd` processes 8 floats per instruction with no branches: `GreaterThan` produces a mask, `ConditionalSelect` keeps the values above the threshold, and a scalar loop handles the tail. On hardware without 256-bit vectors, `Vector256` falls back to two 128-bit operations or software; check `Vector256.IsHardwareAccelerated`.
- Floating-point addition isn't associative, so the SIMD sum can differ in the last bits from the scalar sum: a real correctness consideration when vectorising.
- Your numbers will differ; the ratios and allocation column are the point. Report the machine, runtime and N with any benchmark claim.

#### Pitfall

Optimising code that isn't on the hot path. A beautifully vectorised function that accounts for 0.5% of CPU time saves at most 0.5%, while making the code harder to maintain. Equally, a microbenchmark that's 10× faster in isolation may change nothing in the real system if the bottleneck is a database call, lock contention or GC pauses from elsewhere. Always confirm the improvement with a system-level measurement.

#### Verify it

- Run the benchmark with `--filter *Sum*` and add `[DisassemblyDiagnoser]` to see the generated assembly for each method.
- Run your real app under load with `dotnet-counters monitor` and note allocation rate and "% time in GC" before and after an optimisation.
- Collect a CPU trace with `dotnet-trace collect --profile cpu-sampling` and open it in PerfView or speedscope (`--format speedscope`) to find the hot stacks.

#### Check your understanding

1. Why must benchmarks run in Release with warm-up, and what does BenchmarkDotNet do that a `Stopwatch` loop doesn't?
2. Name three tools you'd use to find out *why* a web service's p99 latency is high, and what each would show.
3. Why can a vectorised floating-point sum give a slightly different result from a scalar loop?

#### Discussion question

.NET's performance has improved dramatically across releases, often making yesterday's hand-optimised code unnecessary (LINQ `Sum` is now vectorised, PGO devirtualises interfaces). How should a team balance writing simple, idiomatic code that benefits from future runtime improvements against hand-optimising for today's runtime?

#### Summary

Measure first: `dotnet-counters` and traces for the system, BenchmarkDotNet with `[MemoryDiagnoser]` for code. Fix the real bottleneck using the mechanisms from this course: fewer allocations, contiguous data, constrained generics, less contention, and SIMD through span helpers or `Vector128/256`. Confirm every change at the system level, and keep optimisations where profiling proves they matter.

## References

- [.NET runtime documentation (Book of the Runtime)](https://github.com/dotnet/runtime/tree/main/docs/design/coreclr/botr): how CoreCLR works, by its authors.
- [The .NET memory model](https://github.com/dotnet/runtime/blob/main/docs/design/specs/Memory-model.md)
- [Garbage collection fundamentals](https://learn.microsoft.com/dotnet/standard/garbage-collection/fundamentals)
- [Performance improvements in .NET 10](https://devblogs.microsoft.com/dotnet/performance-improvements-in-net-10/) by Stephen Toub
- [How async/await really works in C#](https://devblogs.microsoft.com/dotnet/how-async-await-really-works/) by Stephen Toub
- [Native interoperability best practices](https://learn.microsoft.com/dotnet/standard/native-interop/best-practices)
- *Pro .NET Memory Management* by Konrad Kokosa; *Writing High-Performance .NET Code* by Ben Watson
- [BenchmarkDotNet](https://benchmarkdotnet.org/) and [SharpLab](https://sharplab.io/)
