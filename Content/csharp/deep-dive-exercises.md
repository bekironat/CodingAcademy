# C# Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. In "Predict the output" exercises, ` / ` separates lines of output. Outputs assume .NET 10 on a 64-bit machine.

## lecture-01

### How many bytes does `new object()` take on 64-bit .NET?

- [ ] 8
- [ ] 16
- [x] 24
- [ ] 0: an empty object isn't allocated.

Every heap object has an 8-byte header and an 8-byte MethodTable pointer, and the minimum base size is 24 bytes so the GC can always turn a freed object into a free-list entry.

### Which layout lets you choose each field's byte offset?

- [ ] `[StructLayout(LayoutKind.Auto)]`
- [ ] `[StructLayout(LayoutKind.Sequential)]`
- [x] `[StructLayout(LayoutKind.Explicit)]` with `[FieldOffset]`
- [ ] `readonly struct`

Explicit layout places each field at the offset you give, which is how C unions are modeled in interop. Sequential keeps declaration order with natural padding; Auto lets the runtime reorder.

## lecture-02

### Predict the output

```csharp
class Box<T> { public static int Count; }

Box<int>.Count = 1;
Box<string>.Count = 2;
Box<int>.Count++;
Console.WriteLine($"{Box<int>.Count} {Box<string>.Count}");
```

- [ ] `3 3`
- [x] `2 2`
- [ ] `2 3`
- [ ] It doesn't compile: generic classes can't have statics.

Generics are reified: each closed type is its own runtime type with its own statics. `Box<int>.Count` goes 1 → 2, and `Box<string>.Count` stays 2.

### Which instantiations share one JIT-compiled body?

- [ ] `List<int>` and `List<long>`
- [x] `List<string>` and `List<Uri>`
- [ ] `List<int>` and `List<string>`
- [ ] None: every closed type gets its own code.

All reference types are pointer-sized and look the same to the GC, so they share canonical code (`List<__Canon>`). Each value type gets its own specialised code, which is why generic code over structs avoids boxing.

## lecture-03

### Predict the output

```csharp
int[] numbers = { 1, 2, 3 };
ref int first = ref numbers[0];
first = 42;
Console.WriteLine(numbers[0]);
```

- [ ] `1`
- [x] `42`
- [ ] It throws: you can't take a reference to an array element.
- [ ] It doesn't compile.

A `ref` local is an alias for existing storage, here the array's first element, so writing through it changes the array.

### Why can't a `ref struct` such as `Span<T>` be a field of a class?

- [ ] Because ref structs are always larger than 16 bytes.
- [x] Because it may hold a reference to stack memory, which must never outlive the method by reaching the heap.
- [ ] Because classes can only contain reference types.
- [ ] Because ref structs can't be copied.

A span may point at a `stackalloc` buffer. If it could be stored on the heap (a class field, a boxed value, a lambda capture, a local across an `await`), it could outlive that stack frame. The compiler forbids every such path.

## lecture-04

### Which IL instruction does the C# compiler emit to call a non-virtual instance method?

- [ ] `call`
- [x] `callvirt`
- [ ] `calli`
- [ ] `newobj`

C# emits `callvirt` even for non-virtual instance methods because it includes a null check on the receiver. The JIT then turns it into a direct call when the method isn't virtual.

### What does tiered compilation do with a method called thousands of times?

- [ ] Leaves it at tier 0 forever.
- [x] Recompiles it with full optimisations at tier 1, often using the profile gathered at tier 0.
- [ ] Interprets it instead of compiling it.
- [ ] Removes it from memory to save space.

Tier 0 compiles fast with few optimisations so startup is quick. Methods that cross the call-count threshold are recompiled in the background at tier 1, and with Dynamic PGO the instrumented tier 0 run informs inlining and devirtualisation.

## lecture-05

### Which object goes straight to the Large Object Heap?

- [ ] `new byte[1_000]`
- [ ] `new string('x', 10_000)`
- [x] `new byte[100_000]`
- [ ] `new object[1_000]`

Objects of 85,000 bytes or more are allocated on the LOH, which is collected only with gen 2 and isn't compacted by default. 1,000 object references are 8,000 bytes, and a 10,000-char string is about 20,000 bytes.

### Why does the GC keep a card table?

- [ ] To record which threads are allocating.
- [x] So a gen 0 collection can find old-to-young references without scanning all of gen 2.
- [ ] To track which objects have finalizers.
- [ ] To decide when to move objects to the LOH.

A write barrier marks a card whenever a reference is stored into older memory. The gen 0 collection treats references in marked cards as extra roots, which keeps young collections cheap.

## lecture-06

### Which is true of a finalizer?

- [ ] It runs as soon as the last reference to the object goes away.
- [ ] It runs on the thread that created the object.
- [x] It runs later on the finalizer thread, and the object survives at least one extra GC.
- [ ] It replaces `Dispose`, so you don't need both.

Finalizable objects are tracked in the finalization queue. When found dead they move to the f-reachable queue, survive that collection, run their finalizer on the finalizer thread, and are only reclaimed in a later GC.

### In the dispose pattern, what should `Dispose(bool disposing)` do when `disposing` is `false`?

- [ ] Dispose every managed field.
- [x] Release only unmanaged resources, without touching other managed objects.
- [ ] Throw `ObjectDisposedException`.
- [ ] Call `GC.SuppressFinalize(this)`.

`disposing == false` means the call came from the finalizer, where other managed objects may already have been finalized. Only unmanaged state is safe to release there. `Dispose()` calls `Dispose(true)` and then `GC.SuppressFinalize(this)`.

## lecture-07

### Predict the output

```csharp
var actions = new List<Action>();
for (int i = 0; i < 3; i++)
{
    actions.Add(() => Console.Write(i));
}
foreach (var action in actions) action();
```

- [ ] `012`
- [x] `333`
- [ ] `222`
- [ ] It doesn't compile.

A `for` loop has one variable `i` for the whole loop, so all three lambdas capture the same display-class field, which is 3 when they run. A `foreach` loop gets a fresh variable per iteration and would print `012`.

### What does the compiler generate for a lambda that captures nothing?

- [ ] A new display class per call.
- [x] A cached delegate in a static field of the `<>c` class, created once and reused.
- [ ] A new delegate allocation on every call.
- [ ] A static method with no delegate.

Non-capturing lambdas don't need per-call state, so the compiler caches one delegate instance. Marking the lambda `static` makes the compiler enforce that it captures nothing.

## lecture-08

### Predict the output

```csharp
IEnumerable<int> Numbers()
{
    Console.Write("A");
    yield return 1;
    Console.Write("B");
    yield return 2;
}

var seq = Numbers();
Console.Write("C");
foreach (var n in seq.Take(1)) Console.Write(n);
```

- [ ] `AC1`
- [x] `CA1`
- [ ] `CA1B`
- [ ] `ACB1`

Calling an iterator method only creates its state machine; the body runs on the first `MoveNext`. `Take(1)` stops after one item, so execution never resumes past the first `yield return` and `B` never prints.

### Predict the output

```csharp
var list = new List<int> { 1, 2, 3 };
var query = list.Where(x => x > 1);
list.Add(4);
Console.WriteLine(query.Count());
```

- [ ] `2`
- [x] `3`
- [ ] `4`
- [ ] It throws: the list was modified.

LINQ is deferred: `Where` stores the source and predicate, and items are pulled when `Count()` runs, after 4 was added. The list isn't modified during enumeration, so nothing throws.

## lecture-09

### Predict the output

```csharp
async Task<int> GetAsync()
{
    Console.Write("1");
    await Task.Delay(10);
    Console.Write("3");
    return 42;
}

var task = GetAsync();
Console.Write("2");
Console.Write(await task);
```

- [x] `12342`
- [ ] `21342`
- [ ] `13242`
- [ ] `13422`

An async method runs synchronously until its first `await` on an incomplete task, so `1` prints before `GetAsync` returns. Then `2` prints, the delay completes, `3` prints, and `await task` gives 42: the output is `12342`.

### What does `ConfigureAwait(false)` change?

- [ ] It makes the awaited operation run on a background thread.
- [x] The continuation doesn't post back to the captured SynchronizationContext; it runs wherever the operation completed.
- [ ] It stops the ExecutionContext (and `AsyncLocal` values) from flowing.
- [ ] It makes the await synchronous.

Without it, an `await` in a UI app resumes on the UI thread through the SynchronizationContext. Libraries use `ConfigureAwait(false)` to avoid that hop and deadlocks with blocking callers. ExecutionContext still flows.

## lecture-10

### Predict the output

```csharp
int value = 5;
int old = Interlocked.CompareExchange(ref value, 10, 7);
Console.WriteLine($"{old} {value}");
```

- [ ] `7 10`
- [x] `5 5`
- [ ] `5 10`
- [ ] `7 5`

`CompareExchange(ref location, value, comparand)` writes 10 only if `value == 7`. It is 5, so nothing changes, and the method returns the original value, 5.

### Why is `count++` on a shared field wrong from several threads?

- [ ] Because `int` reads aren't atomic.
- [x] Because it's a read, an add and a write; two threads can read the same value and one increment is lost.
- [ ] Because the JIT removes it.
- [ ] Because fields can't be written from background threads.

`int` reads and writes are each atomic, but the read-modify-write isn't. Use `Interlocked.Increment(ref count)` or a lock.

## lecture-11

### Does it compile?

```csharp
class Parser
{
    private Span<byte> _buffer;
}
```

- [ ] Yes.
- [x] No: a `ref struct` can't be a field of a class.
- [ ] Yes, but only in an `unsafe` context.
- [ ] No: `Span<T>` requires a `readonly` field.

Only a `ref struct` can hold a `Span<T>` field. Store `Memory<byte>` (or the array and an offset) in the class and call `.Span` when you need to work on it.

### Predict the output

```csharp
Span<int> span = stackalloc int[4];
span.Fill(7);
span[1..3].Clear();
Console.WriteLine(string.Join(",", span.ToArray()));
```

- [ ] `7,7,7,7`
- [x] `7,0,0,7`
- [ ] `0,0,7,7`
- [ ] `7,0,0,0`

`span[1..3]` is a view of elements 1 and 2 (the end is exclusive). Clearing the slice writes zeros into the same stack buffer.

## lecture-12

### Which type is blittable?

- [ ] `string`
- [ ] `bool`
- [x] `struct Point { public int X; public int Y; }`
- [ ] `object`

A struct of `int` fields with sequential layout has the same representation on both sides and is passed without conversion. `bool` is not blittable (C uses 1 or 4 bytes for it), and strings always need marshalling.

### Why must you pin a managed array before passing its address to native code?

- [ ] Native code can't read managed memory otherwise.
- [x] The GC could move the array during a compaction while native code still holds the old address.
- [ ] Pinning makes the array blittable.
- [ ] Pinning frees the array when native code returns.

Compaction relocates objects and updates every managed reference, but it can't update a raw address held by native code. `fixed`, `GCHandle.Alloc(..., GCHandleType.Pinned)` or the Pinned Object Heap stop the object from moving.

## lecture-13

### Why does BenchmarkDotNet run a method many times before measuring?

- [ ] To fill the CPU cache permanently.
- [x] To warm up: let the JIT reach optimised tier 1 code and stabilise caches, so you measure steady-state performance.
- [ ] To trigger a gen 2 GC.
- [ ] To compile the method with Native AOT.

The first calls run tier 0 code and pay JIT and cache-miss costs. A microbenchmark harness warms up, runs many iterations, and reports statistics so noise and one-off costs don't dominate.

### Which change reduces the allocation rate of this hot path?

```csharp
string Key(int id, string name) => id.ToString() + ":" + name;
```

- [ ] Use `String.Concat(id.ToString(), ":", name)`.
- [x] Format into a stack buffer or `string.Create` once, avoiding the temporary `id.ToString()` string.
- [ ] Mark the method `static`.
- [ ] Add `[MethodImpl(MethodImplOptions.AggressiveInlining)]`.

`id.ToString()` allocates a temporary string before the concatenation allocates the result. Formatting `id` directly into the destination (for example with an interpolated string handler or `string.Create`) leaves one allocation.
