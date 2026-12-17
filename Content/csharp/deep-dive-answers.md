# C# Deep Dive — Model Answers

Answers to each lecture's questions. Each `##` heading names a lecture by its anchor; each `###` heading repeats the question heading in that lecture. The app shows these behind **Show Answers**.

## lecture-01

### Check your understanding

1. The **object header** (at offset −8 from the reference) holds the sync block index used by `lock`, the cached default hash code, and GC bits. The **MethodTable pointer** (at offset 0) identifies the object's exact type: it leads to the base size, the vtable used for virtual calls, the interface map used for casts and interface dispatch, and the GC descriptor that tells the collector which fields are references.
2. The runtime silently switches any struct that contains a **reference field** to auto layout, because sequential layout only matters for interop and a struct with object references can't be passed to native code as-is anyway. The GC also prefers references grouped together. `Unsafe.SizeOf<S>()` will still be 16, but the field order isn't guaranteed.
3. `List<int>` with 1 000 elements: the list object (~32 bytes) plus one `int[]` of capacity ≥ 1 000: about 24 + 4 000 ≈ 4 KB (more if capacity grew to 1 024: ~4.1 KB). `List<object>` of boxed ints: the list plus an `object[]` of ~8 KB of references, plus 1 000 boxes of 24 bytes = 24 KB: about 32 KB in total, roughly **8× more**, spread over 1 001 objects the GC must trace.

### Discussion question

The header and MethodTable pointer buy: `lock` on any object without a separate mutex allocation; a stable default `GetHashCode`; exact runtime type identity for every object, which enables safe casts (`is`, `as`), `GetType()`, reflection, and type-safe array covariance checks; virtual dispatch and interface dispatch; and precise GC (the collector knows which words are references, so it can compact). Without them, `lock(obj)` and identity hashing would need side tables, casts would be unchecked (as in C), and the GC would have to be conservative. C++ pays nothing for classes that don't need these features; .NET pays for every object but makes the features universal. The design favours safety and uniformity over minimal memory, and leaves structs as the escape hatch when memory matters.

## lecture-02

### Check your understanding

1. All reference types have the same representation, a pointer, and the same calling convention, so code that only moves references around works for any of them. Type-specific operations go through a hidden generic context argument that supplies the exact type at runtime. Value types differ in size, layout and methods (`int` is 4 bytes with an integer compare, a `Guid` is 16 bytes), so the code to copy, store and compare them must be different, and the JIT compiles a specialised body per value type.
2. `constrained. T callvirt I.M` tells the JIT "call `M` on a `T`". If `T` is a value type that implements `M` directly, the JIT emits a **direct call** on the value (by reference), with no boxing and no interface dispatch, and can inline it. If `T` is a reference type, it's an ordinary virtual call. Without the prefix, calling an interface method on a value-type `T` would require boxing it first.
3. Each closed generic type (`EqualityComparer<int>`, `EqualityComparer<string>`) is a separate runtime type with its **own static fields**, initialised once per type. Accessing `EqualityComparer<T>.Default` in specialised code is a load from a known address (the JIT can even treat it as a constant and devirtualise calls on it), so it acts like a per-type dictionary lookup with zero lookup cost.

### Discussion question

Reification costs runtime complexity (the type loader must create types on demand, and code-sharing rules are intricate) and made generics a breaking change for the .NET 2.0 runtime. It pays off in performance for value types (no boxing, specialised code, SIMD-friendly `Span<T>`), in correct reflection and `typeof(T)`, in per-instantiation statics, and in features such as generic math and `where T : unmanaged`, which rely on knowing `T` at runtime. Erasure kept Java compatible with old bytecode and kept the JVM simpler, but forced boxing of primitives (which Project Valhalla is still working to fix). For a new runtime with no compatibility burden, reification (or monomorphization, as Rust and C++ do) is the stronger choice for performance-sensitive code; erasure mainly makes sense when you must interoperate with an existing erased ecosystem.

## lecture-03

### Check your understanding

1. A defensive copy is a hidden copy of a struct made before calling a member on a **readonly location** (an `in` parameter, a `readonly` field, a `ref readonly` local), when the compiler can't prove the member won't modify `this`. It preserves the readonly guarantee but wastes the copy you tried to avoid. Prevent it by declaring the struct `readonly struct`, or marking the individual members `readonly`, so the compiler knows they can't mutate.
2. `array[i]` is storage on the heap that lives as long as the array is reachable, and the caller must hold a reference to the array to have passed it in, so the reference stays valid. A local variable lives in the method's stack frame, which is destroyed when the method returns; returning `ref` to it would produce a dangling reference. The compiler's escape analysis rejects it (CS8168).
3. With a normal struct you can box it (or convert it to an interface), store it as a field of a class or in an array, capture it in a lambda, keep it alive across an `await` or `yield`, and use it as a generic type argument. A `ref struct` can do none of these. The shared reason: each of these moves the value to the **heap** (boxes, objects, arrays, closures and async state machines all live there), and a `ref struct` may contain references to stack memory, which would dangle once the frame returned.

### Discussion question

Arguments for: these features let library authors write fast, allocation-free code (spans, parsers, serializers, game math) in safe C# rather than `unsafe` pointers or native code; most application developers benefit indirectly through faster base libraries without writing `ref` themselves; and the escape rules keep it memory-safe. Arguments against: the rules are complex, error messages are hard, and code that uses them everywhere becomes harder to read and review. A reasonable line: use `in`/`ref readonly` and `readonly struct` freely for large structs, use spans for parsing and buffers, and restrict `ref` returns, `ref` fields and `scoped` to measured hot paths and libraries, behind simple APIs.

## lecture-04

### Check your understanding

1. Full optimisation is slow to compile, and most methods run only a few times (startup code, configuration, error paths), so optimising them wastes startup time. Tier 0 gets code running quickly; only methods that prove hot are recompiled at tier 1, which also benefits from runtime information collected while running at tier 0 (dynamic PGO, resolved static readonly values, already-initialised classes). The result is faster startup and better steady-state code than a single compile could give.
2. It can see which concrete types actually reach the call site. If one type dominates, the JIT emits a type check followed by a **direct, inlined** call for that type, with the normal virtual call as a fallback (guarded devirtualisation). Static compilation only knows the declared type, so unless the type is sealed or exactly known, it must emit an indirect call that can't be inlined.
3. Examples: **runtime code generation** (`System.Reflection.Emit`, `DynamicMethod`; compiled expression trees fall back to an interpreter) because there's no JIT; **unrestricted reflection** over types and members the trimmer removed, because whole-program compilation drops code it can't see being used; **loading assemblies dynamically** (plugins with `Assembly.LoadFrom`) for the same reason. Also, built-in COM and some serialisers relying on reflection need source-generated alternatives.

### Discussion question

**Game:** startup matters and frame-time consistency matters more than peak throughput; JIT pauses mid-game cause hitches, and consoles and iOS forbid JIT entirely. AOT (IL2CPP in Unity, Native AOT elsewhere) wins, with careful avoidance of reflection. **CLI tool:** runs for milliseconds to seconds, so JIT warm-up dominates; Native AOT (or ReadyToRun) wins clearly. **Long-running web service:** startup is amortised over days, and tier-1 code with dynamic PGO typically reaches higher throughput than AOT code; JIT wins, with ReadyToRun to reduce cold start in containers that scale out often. Serverless functions sit between: frequent cold starts push them towards AOT.

## lecture-05

### Check your understanding

1. Allocation is a pointer bump in a thread-local allocation context plus clearing memory (which is done in bulk ahead of time), so it's a handful of instructions with no free-list search or lock, unlike a general-purpose `malloc`. The real cost is paid **later**: allocation consumes the gen 0 budget, which triggers collections, and objects that survive must be marked, copied (compacted) and promoted. So the cost depends on how much survives and how often you collect, not on `new` itself.
2. The card table records which regions of older generations have had references written into them (the JIT's write barrier marks a card on each reference store). During a gen 0 GC, the collector treats references in those dirty cards as additional roots. Without it, to find every gen 0 object referenced from an old object, a gen 0 collection would have to scan the entire gen 1 and gen 2 heap, which would make ephemeral collections as expensive as full ones.
3. Arrays of 100 KB exceed the 85 000-byte threshold and go to the Large Object Heap, which is logically part of gen 2: LOH allocations consume the gen 2 budget, so they trigger **full gen 2 collections**, and the LOH is swept rather than compacted, so it fragments. 10 KB arrays go to gen 0; most die there and are reclaimed by cheap ephemeral collections that only touch the small young generation.

### Discussion question

Under Boehm (non-generational, non-compacting, conservative), every collection scans the whole managed heap, so its cost grows with total live memory, and there's no cheap path for short-lived garbage: any allocation in `Update` contributes to full, potentially long pauses, and fragmentation is permanent. Unity developers therefore aim for **zero per-frame allocations**, pool aggressively, avoid LINQ, closures, boxing and string building in gameplay loops, and use incremental GC to spread the work across frames. Under CoreCLR's generational GC, short-lived garbage is much cheaper, so moderate per-frame allocation becomes tolerable and code can be more idiomatic; but gen 2 and LOH collections still cause pauses, so pooling large buffers and avoiding mid-life objects still matter. When Unity moves to CoreCLR, existing zero-allocation habits keep working, and teams can relax them where profiling shows the GC is no longer a problem.

## lecture-06

### Check your understanding

1. When a GC finds a finalizable object unreachable, it can't reclaim it because its finalizer hasn't run. It moves the object to the f-reachable queue, which acts as a **root**, so the object and everything it references are marked live and promoted to the next generation. Only after the finalizer thread has run `Finalize` does the object become truly unreachable, and a later collection of that (now older, less frequently collected) generation frees it.
2. A finalizer may release **unmanaged resources the object directly owns**: close an OS handle, free native memory, using only its own primitive fields. It must never access other managed objects (they may already be finalized, since order is unspecified), throw exceptions (an unhandled exception on the finalizer thread crashes the process), block or take locks (it would stall all finalization), or assume it will run at all (it doesn't run for objects alive at process exit in .NET Core).
3. The class owns no unmanaged resource directly; it owns a managed object that owns one. `FileStream` holds a `SafeFileHandle`, which has its own critical finalizer that closes the handle if nobody disposed it. So the class only needs `IDisposable` to release the file **promptly** by disposing the stream; a finalizer would add GC cost and couldn't safely touch the stream anyway.

### Discussion question

Deterministic destruction requires knowing when the last reference to an object goes away. C++ and Rust know this because of ownership: values have one owner and are destroyed at scope exit or when moved-into owners die. C# references are freely shareable and aliased; tracking the last reference would need reference counting (with costs on every assignment and problems with cycles) or an ownership system that would break the existing language. C# instead offers `using` and `using var` for scope-based disposal, plus analysers (CA2000, CA2213, IDE0063) that catch most forgotten disposals. That works well for local resources, but ownership transfers (factories, collections of disposables, DI containers) remain manual and error-prone. Analysers are a good practical substitute, not a guarantee; teams compensate with clear ownership conventions ("whoever creates it disposes it") and containers that manage lifetimes.

## lecture-07

### Check your understanding

1. Generated code, simplified:

    ```csharp
    var closure = new DisplayClass();
    closure.count = 0;
    Action inc = new Action(closure.Lambda);
    inc();
    Console.WriteLine(closure.count);   // 1

    sealed class DisplayClass { public int count; internal void Lambda() => count++; }
    ```

    The local `count` becomes a field on the closure object, and both the method and the lambda use that field.
2. A non-capturing lambda has no state, so one delegate instance is equivalent to every other: the compiler creates it once and stores it in a static field. A capturing lambda needs a reference to the specific closure object holding the captured variables for **this** invocation of the enclosing method; different invocations have different closures (with possibly different values), so a new delegate must be created each time.
3. In a `for` loop, `int i` is declared once in the loop's initializer, outside the body scope, so the compiler creates **one** display class before the loop, and every lambda points to that same object; after the loop its `i` field is the final value. In `foreach`, the iteration variable is declared inside the loop body (since C# 5), so a new display class is created on each iteration, holding that iteration's value, and each lambda points to its own.

### Discussion question

The change was right for `foreach`: almost nobody intended all lambdas to share one iteration variable, the old behaviour caused real bugs in event handlers and LINQ, and code relying on the old semantics was extremely rare. For `for`, the variable is visibly declared once in the header and can be modified in the body (`i += 2`) or in the increment clause, so "one variable" is what the syntax says; giving each iteration a copy would need rules for copying the value back and forth between iterations, which would be confusing and could silently change behaviour of code that modifies `i` inside a lambda. Keeping `for` unchanged matched the principle that semantic changes must fix clear bugs without breaking reasonable code. (Go made the same change for `for` loops in Go 1.22, showing the trade-off is debatable.)

## lecture-08

### Check your understanding

1. Not when the method is called: calling it only creates and returns the iterator object. The body starts running on the first `MoveNext()`, typically at the first `foreach` iteration. So `throw` statements for invalid arguments at the top of an iterator run late, possibly far from the call site, or never if the sequence isn't enumerated. Fix: put validation in a non-iterator method that checks arguments and then returns a call to a private or local iterator function.
2. One iterator object for `Where` and `Select` (fused into a single `ListWhereSelectIterator` for a `List<T>` source); a closure object and a delegate for `x => x > limit`, since it captures `limit`; a delegate for `x => x * 2`, cached since it captures nothing; the result `List<T>` and its internal array (with resizes, since the final count isn't known in advance).
3. With a `List<T>` static type, `foreach` binds to the public `List<T>.GetEnumerator()` method, which returns `List<T>.Enumerator`, a **struct**, used directly on the stack. Typed as `IEnumerable<T>`, `foreach` must call `IEnumerable<T>.GetEnumerator()`, which returns `IEnumerator<T>`, an interface, so the struct enumerator is **boxed** to the heap, and `MoveNext`/`Current` become interface calls.

### Discussion question

A reasonable policy: use LINQ by default for clarity in application code, request handlers, tools and editor code; forbid it (and capturing lambdas) in **measured** hot paths: per-frame game code, inner loops of data processing, and low-level libraries. Enforce with profiling evidence rather than blanket rules: a performance budget checked in CI (benchmarks with allocation assertions, or Unity's Profiler and memory tests), code review guidelines for files or namespaces marked hot, and analysers (some teams use a Roslyn analyser that flags LINQ or allocations in methods with a `[HotPath]` attribute). Revisit as the runtime improves: `Sum`, `Count`, `Any` and `ToArray` over arrays are now cheap, while chained queries with closures still allocate.

## lecture-09

### Check your understanding

1. `IsCompleted` (a bool property), `OnCompleted(Action)` or `UnsafeOnCompleted(Action)` (from `INotifyCompletion` / `ICriticalNotifyCompletion`), and `GetResult()`. The generated code first checks `IsCompleted`; if it's true, it calls `GetResult()` immediately and continues synchronously. If false, it saves its state and calls `(Unsafe)OnCompleted` with a continuation that will run `MoveNext`, then returns; when resumed, it calls `GetResult()` to obtain the value or rethrow the exception.
2. It's boxed the first time an `await` finds an **incomplete** awaiter, because the continuation must reference the state machine after the current stack frame is gone. If every awaited operation completes synchronously (cached results, already-completed tasks, a cache hit returning `ValueTask`), the method runs to completion on the stack and the struct is never boxed.
3. It stops the await from capturing the current `SynchronizationContext` (and non-default `TaskScheduler`), so the continuation runs on whatever thread completes the operation, usually a thread-pool thread, instead of being posted back. In libraries, that avoids deadlocks when a caller blocks on a single-threaded context and avoids needless thread hops for code that doesn't need the UI thread. ASP.NET Core has no `SynchronizationContext`, so there is nothing to capture and `ConfigureAwait(false)` makes no difference in application code there.

### Discussion question

Capturing by default makes the most common beginner scenario (UI or game code updating controls or objects after an `await`) correct without any knowledge, which was the priority when `async` shipped in 2012 for WPF, WinForms and Windows Phone. The cost falls on library authors, who must write `ConfigureAwait(false)` on every await, and on anyone who blocks on async code in a context. The opposite default would make libraries fast and deadlock-free by default but turn every UI `await` into a potential cross-thread bug, which is worse because those bugs crash or corrupt state rather than just being slower. Servers (ASP.NET Core removed the context) and game engines (Unity installs a main-thread context; its `Awaitable` controls resumption explicitly) show the modern approach: environment-specific contexts plus explicit awaitables that state where they resume. A better design today might make the resumption target explicit in the type, as Unity's `Awaitable.MainThreadAsync()`/`BackgroundThreadAsync()` do.

## lecture-10

### Check your understanding

1. Nothing in the loop body writes `_stop` or contains a synchronisation operation, so the JIT may load the field once into a register and test that register forever (hoisting the read out of the loop). The write from another thread changes memory, but the loop never reads memory again. `volatile` or `Volatile.Read` forces a fresh read each iteration with acquire semantics.
2. It returns the value that was in the location **before** the operation, whether or not the swap happened. A CAS loop reads the current value, computes a new one, calls `CompareExchange(ref x, newValue, current)`, and compares the return value with `current`: if they're equal, the swap succeeded; otherwise another thread changed `x` in between, and the loop retries using the returned value as the new `current`.
3. Acquiring must atomically test-and-set: only one thread may change 0 to 1, and CAS provides that atomicity (with a full fence, so the critical section can't move before it). Releasing doesn't need to compare anything, because only the lock holder writes 0; it just needs **release** ordering so that all writes in the critical section become visible before the lock looks free. `Volatile.Write` provides exactly that and is cheaper than another interlocked operation.

### Discussion question

Teams should test concurrent code on Arm64 hardware (Apple Silicon development machines, Arm64 CI runners and cloud instances), use stress tests that run operations millions of times with many threads, and enable analyzers and tools such as the concurrency visualiser or `DOTNET_GCStress`-style chaos. More importantly, they should design so that few developers need the memory model at all: share immutable data, communicate with channels or concurrent collections, use `lock`/`Lock`, `Lazy<T>`, `Interlocked` for counters, and confine lock-free code to small, reviewed, well-tested components. Expecting every application developer to reason about acquire/release is unrealistic; expecting them to know the rule "shared mutable state needs a synchronisation primitive" and to recognise when they've left the safe subset is reasonable.

## lecture-11

### Check your understanding

1. A managed reference to the first element (`ref T`, an interior pointer the GC can track and update) and an `int` length. Slicing computes a new start reference (offset by the index) and a new length: two arithmetic operations producing a new small struct on the stack. The underlying memory is shared, not copied, so no allocation happens.
2. Locals that live across an `await` become fields of the async state machine, which is boxed to the heap when the method suspends. A `Span<T>` can't be stored on the heap (it may point into the stack frame that no longer exists after suspension), so the compiler forbids it. Use `Memory<T>`/`ReadOnlyMemory<T>` across awaits and convert to a span with `.Span` inside synchronous sections, or move the span work into a synchronous helper method.
3. The pool returns arrays from size buckets (typically powers of two), so `Rent(100_000)` may hand back a 131 072-element array, possibly containing old data from a previous user. Treating the whole array as your data would read garbage or write past your logical length; slicing to `n` keeps your code working only on the part you own and initialised.

### Discussion question

For: spans made the base library dramatically faster without unsafe code, improving every application that parses, formats, serialises or does I/O, and they gave C# a safe vocabulary for buffers comparable to Rust slices. The doubled API surface is mostly invisible because overload resolution picks the span versions automatically, and C# 14's first-class span conversions (arrays to spans in extension calls and type inference) reduce friction further. Against: `ref struct` restrictions, `scoped`, and the `Span`/`Memory` split are real cognitive load, and misuse of pooling or `stackalloc` can introduce bugs that didn't exist with plain arrays. Application code should consume span-based APIs freely (they're just faster overloads) and write span-heavy code itself only in measured hot spots, parsers and libraries, where the benefit is proven.

## lecture-12

### Check your understanding

1. A type is blittable if its managed memory representation is identical to the native one: primitive numeric types, pointers, and structs with sequential (or explicit) layout containing only blittable fields; arrays of blittable types are passed as pointers to their data. Blittable arguments can be passed directly (pinned if they're in managed memory) with no conversion, copying or allocation, so the call is nearly as cheap as a native call. Non-blittable types (strings, `bool`, `char` in some configurations, classes, structs with references) need a marshalling step that converts and often allocates.
2. While native code runs, the thread is in preemptive mode, so the GC may run at any time on another thread (or the native code may run for a long time). A compacting GC moves objects and updates **managed** references, but it doesn't know about raw addresses held by native code. If the array moved, native code would read or write the old location, corrupting the heap. Pinning tells the GC not to move the object while the pin is active.
3. The marshalling code is generated at compile time as ordinary C#, so it works with trimming and Native AOT (no runtime IL stub generation), has better startup performance, can be read and debugged, and gives compile-time diagnostics for unsupported signatures. It also makes the underlying P/Invoke blittable-only, which makes the runtime's part simpler and faster, and it supports custom marshallers through `[NativeMarshalling]` and `[CustomMarshaller]`.

### Discussion question

The split creates two lifetimes for one logical object: the native object can be destroyed (Unity's `Destroy`, a scene unload) while the managed wrapper is still referenced, so code must check validity (Unity overloads `==` so a destroyed object compares equal to `null`, which breaks `?.` and `??`, since those bypass the overload). It also creates per-call transition costs, hidden allocations when native data is copied into managed arrays, and confusing GC behaviour when native memory isn't visible to the GC's pressure heuristics. Alternatives: expose native objects as **handles** (value-type IDs into native tables) with explicit validity checks, as Unity's ECS `Entity` and many engines do; use data-oriented APIs that pass spans of blittable structs in batches to minimise transitions; and make destruction explicit and observable through the type system (an `IsValid` property or a result type rather than overloaded equality).

## lecture-13

### Check your understanding

1. Debug builds disable JIT optimisations, and the first calls of any method run tier 0 code, so un-warmed or Debug measurements describe code that never runs in production. BenchmarkDotNet builds in Release in a separate process, runs pilot iterations to pick an iteration count, warms up until tier-1 code is in place, runs many iterations and launches, removes outliers, reports mean, error, standard deviation and percentiles, measures allocations with `[MemoryDiagnoser]`, and prevents dead-code elimination by consuming results. A `Stopwatch` loop does none of that.
2. **`dotnet-counters`** shows live rates: CPU, allocation rate, GC count and "% time in GC", thread-pool queue length and thread count (thread-pool starvation from blocking async code), lock contention count and exception rate. **`dotnet-trace`** (opened in PerfView, Visual Studio or speedscope) shows where CPU time goes and which code allocates, and GC events with pause durations. **Distributed tracing / OpenTelemetry** (or Application Insights) shows which downstream call (database, HTTP dependency) dominates slow requests. A memory dump (`dotnet-dump`) helps when the issue is a deadlock or a growing heap.
3. Floating-point addition isn't associative because each operation rounds: `(a + b) + c` can differ from `a + (b + c)` in the last bits. A scalar loop adds values in one order; a SIMD sum keeps several partial sums in vector lanes and combines them at the end, which is a different order of operations and therefore different rounding. The results are both valid approximations; tests should compare with a tolerance.

### Discussion question

Default to simple, idiomatic code: it's easier to maintain, and it automatically benefits from runtime improvements (LINQ vectorisation, PGO devirtualisation, better inlining, GC improvements), whereas hand-optimised code can lock in assumptions that later runtimes make obsolete or even slower. Hand-optimise only where profiling of the real system shows a bottleneck against a defined performance goal, keep optimised code isolated behind simple APIs, document why it exists, and protect it with benchmarks in CI so regressions and obsolete tricks are both visible. On each major .NET upgrade, re-run the benchmarks: sometimes the right change is deleting an optimisation the runtime now does better.
