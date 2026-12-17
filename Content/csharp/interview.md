# C# Interview Guide

Questions you are likely to be asked in C# and .NET interviews, from screening calls to senior backend and game-development rounds, with model answers. Targets **C# 14 on .NET 10 (LTS)**, with C# 15 / .NET 11 noted where it matters.

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, write the code in a scratch project and run it (or write an xUnit test) before reading the solution.

A good spoken answer has three parts: the one-sentence definition, *why* C# or .NET does it that way, and a short example or trade-off.

## Contents

- [Part I — Language fundamentals](#part-i-language-fundamentals) (§1–8)
- [Part II — Types and abstractions](#part-ii-types-and-abstractions) (§9–15)
- [Part III — Runtime and performance](#part-iii-runtime-and-performance) (§16–20)
- [Part IV — Concurrency and async](#part-iv-concurrency-and-async) (§21–25)
- [Part V — Ecosystem, design and coding rounds](#part-v-ecosystem-design-and-coding-rounds) (§26–30)

## Part I — Language fundamentals

### 1. Value types and reference types

#### What's the difference between a value type and a reference type?

<details>
<summary>Answer</summary>

A **value type** (`struct`, `enum`, the numeric types, `bool`, `char`) holds its data directly; assigning it copies the data. A **reference type** (`class`, `interface`, `delegate`, `string`, arrays, `record class`) is an object on the managed heap; a variable holds a reference to it, and assignment copies the reference so both variables see the same object.

Consequences: value types can't be `null` (unless wrapped in `Nullable<T>`), have no identity, can't inherit, and avoid a heap allocation and GC tracking each. Reference types support inheritance and shared mutable state but cost an allocation and 16 bytes of per-object overhead on 64-bit (the object header plus the type pointer).

</details>

#### "Value types live on the stack." Is that right?

<details>
<summary>Answer</summary>

Only partly; it's an implementation detail, not the definition. Value types are stored **inline wherever their container is**: a local value-type variable usually lives on the stack (or in a register), but a value-type field of a class lives inside that object on the heap, elements of an `int[]` live in the array on the heap, and locals captured by a lambda or used across an `await` are hoisted into a heap-allocated closure or state machine. The real distinction is **copy semantics vs reference semantics**, which is what Eric Lippert's well-known article "The Stack Is An Implementation Detail" argues.

</details>

#### What is boxing, and how do you avoid it?

<details>
<summary>Answer</summary>

Boxing converts a value type to `object` or to an interface it implements by allocating a heap object and copying the value into it; unboxing checks the type and copies it back. It happens implicitly in cases like `object o = 42`, calling a non-overridden `object` method on a struct (`GetHashCode` on a struct without an override), passing a struct to a non-generic interface parameter (`IComparable`), `string.Format("{0}", 42)` in older APIs, and non-generic collections (`ArrayList`).

Avoid it with **generics** (`List<int>`, `where T : IComparable<T>`, which are specialised for value types), by overriding `Equals`/`GetHashCode`/`ToString` on structs, implementing `IEquatable<T>`, and using interpolated strings (which use a handler that formats without boxing). A profiler or the allocation counters reveal hidden boxing.

</details>

#### What does this print?

```csharp
var list = new List<Counter> { new() };
var c = list[0];
c.Increment();
Console.WriteLine(list[0].Value);

struct Counter { public int Value; public void Increment() => Value++; }
```

<details>
<summary>Answer</summary>

`0`. `list[0]` returns a **copy** of the struct, so `c.Increment()` changes the copy. Writing `list[0].Value = 1;` directly doesn't even compile (CS1612) for exactly this reason. With an array, `arr[0].Increment()` would change the element, because array indexing returns a reference to the element. This is why mutable structs are discouraged: make them `readonly` and return new values.

</details>

### 2. Classes, structs and records

#### When would you choose a struct over a class?

<details>
<summary>Answer</summary>

When the type is a small value without identity (Microsoft's guideline: under about 16 bytes, immutable, logically a single value, rarely boxed), such as `Point`, `Money`, `Color`, `DateTime`. Benefits: no heap allocation per instance, better cache locality in arrays, no GC pressure. Costs: copied on every assignment and argument pass (expensive for large structs), no inheritance, and confusing behaviour if mutable. In hot paths (games, parsers) structs and `ref`/`in` parameters are a key optimisation; elsewhere, a class is the safer default.

</details>

#### What does a `record` give you over a class?

<details>
<summary>Answer</summary>

A `record` (or `record class`) is a reference type that the compiler equips with **value-based equality**: `Equals`, `GetHashCode`, `==` and `!=` compare all fields (and the runtime type, via `EqualityContract`). It also generates `ToString` (`Person { Name = Ada, Age = 36 }`), a copy constructor and `<Clone>$` for `with` expressions, and, with positional syntax, `init`-only properties, a constructor and `Deconstruct`.

Records suit immutable data: DTOs, messages, events, value objects, keys. They're still classes: equality is shallow (a `List<T>` field is compared by reference), and you can add mutable members if you insist, which defeats the purpose.

</details>

#### What's the difference between `record class`, `record struct` and `readonly record struct`?

<details>
<summary>Answer</summary>

- `record class` is a reference type with value equality, positional properties are `init`-only, and records can inherit from records.
- `record struct` is a value type with generated value equality (fast, unlike a plain struct's reflection-based `ValueType.Equals`), but its positional properties are **mutable** (`get; set;`) for consistency with tuples.
- `readonly record struct` makes the positional properties `init`-only and the whole struct readonly.

Pick `readonly record struct` for small immutable values, `record class` when the value is large or needs inheritance or nullability.

</details>

### 3. Strings

#### Why are strings immutable in .NET, and what are the consequences?

<details>
<summary>Answer</summary>

Immutability makes strings safe to share: they can be used as dictionary keys without their hash changing, passed between threads without locks, and **interned** (identical literals share one instance). Security checks on a path or URL can't be bypassed by mutating the string afterwards.

The cost is that every "modification" allocates a new string, so concatenating in a loop is O(n²) in copying. Use `StringBuilder`, `string.Join`, `string.Create` or interpolation handlers, and `ReadOnlySpan<char>` for slicing without allocating.

</details>

#### `==` vs `Equals` vs `ReferenceEquals` for strings?

<details>
<summary>Answer</summary>

`string` overloads `==` to compare contents ordinally, same as `string.Equals(a, b)`. `object.ReferenceEquals(a, b)` checks identity. Two equal literals are usually the same instance due to interning, but a string built at runtime (`new string(...)`, `string.Concat`) is a different object with equal contents.

The trap: if either operand is typed as `object`, `==` becomes reference comparison: `(object)s1 == (object)s2` may be false for equal strings. For culture-aware or case-insensitive comparison, pass a `StringComparison`: `Ordinal`/`OrdinalIgnoreCase` for identifiers, keys and file names; `CurrentCulture` only for text shown to users.

</details>

#### How does string interpolation avoid allocations in modern .NET?

<details>
<summary>Answer</summary>

Since C# 10, `$"..."` lowers to an **interpolated string handler** (`DefaultInterpolatedStringHandler`) that appends each part into a pooled buffer, formatting value types via `ISpanFormattable` without boxing, and produces one final string. APIs can accept custom handlers: `logger.LogDebug($"...")` patterns and `Debug.Assert(cond, $"...")` use handlers that **skip formatting entirely** when it won't be used, and `span.TryWrite($"...")` writes into a caller buffer with no allocation at all.

</details>

### 4. Properties, fields and immutability

#### Field vs property: why not just make fields public?

<details>
<summary>Answer</summary>

A property is a pair of accessor methods, so it can validate, compute, raise change notifications, be lazy, be declared in an interface, be overridden, or have different access levels for get and set (`public get; private set;`). Changing a public field to a property later is a **binary breaking change** (callers compiled against the field must recompile) and changes semantics (`ref` to a field works; to a property doesn't). Auto-properties cost nothing extra after JIT inlining. Public fields are fine for simple internal structs and `const`/`static readonly` values.

</details>

#### `const` vs `static readonly`?

<details>
<summary>Answer</summary>

`const` is a compile-time constant limited to primitives, strings and `null`; its value is **copied into every assembly that uses it** at compile time. If you change a public `const` in a library, consumers keep the old value until they recompile. `static readonly` is a field initialised at runtime (in the static constructor), can be any type, and is read from the defining assembly, so updates take effect without recompiling consumers. Use `const` for true constants (`Math.PI`, internal limits) and `static readonly` for public values that might change and for non-primitive values.

</details>

#### What do `init`, `required` and the `field` keyword do?

<details>
<summary>Answer</summary>

- `init` accessors can be set only during object initialisation (constructor, object initializer, or `with`), giving immutable objects with initializer syntax.
- `required` (C# 11) forces callers to set the member in the object initializer; the compiler errors otherwise. A constructor marked `[SetsRequiredMembers]` satisfies it.
- `field` (C# 14) refers to the compiler-generated backing field inside an accessor, so you can write `public string Name { get; set => field = value.Trim(); }` without declaring `_name`.

</details>

### 5. Equality and hashing

#### What is the contract between `Equals` and `GetHashCode`?

<details>
<summary>Answer</summary>

Equal objects **must** return equal hash codes; unequal objects should usually return different ones. A hash code must not change while the object is in a hash-based collection. If you override `Equals` without `GetHashCode`, `Dictionary` and `HashSet` break: two equal keys land in different buckets, so lookups fail. Implement `IEquatable<T>` too (avoids boxing for structs), overload `==`/`!=` consistently, and build hashes with `HashCode.Combine(a, b, c)`. Records do all of this for you.

</details>

#### Why is a mutable object a dangerous dictionary key?

<details>
<summary>Answer</summary>

The dictionary stores the entry in the bucket chosen by the key's hash at insertion time. If you mutate a field that participates in `GetHashCode`, the key's hash changes but the entry stays in the old bucket, so `ContainsKey` with the same object returns false and the entry is effectively lost (and still holds memory). Use immutable keys (strings, records with `init` properties, readonly structs).

</details>

#### How does equality work for a plain struct without overrides?

<details>
<summary>Answer</summary>

`ValueType.Equals` compares fields. If the struct contains no reference fields and is tightly packed, the runtime can do a fast bitwise comparison; otherwise it uses **reflection** over the fields, which is slow and boxes. `ValueType.GetHashCode` may use only the first non-null field, giving poor distribution. `==` isn't defined at all. So structs used as keys or compared often should implement `IEquatable<T>` and override `GetHashCode`, or be `record struct`s.

</details>

### 6. Nullability

#### What are nullable reference types, and do they guarantee no `NullReferenceException`?

<details>
<summary>Answer</summary>

A compile-time feature (C# 8) that adds `string?` vs `string` annotations and flow analysis, producing warnings when a possibly-null value is dereferenced or assigned to a non-nullable variable. It does **not** change the runtime: annotations are attributes, and nulls can still arrive through unannotated libraries, deserialisation, reflection, `default` struct fields, arrays (`new string[10]` holds nulls), or the `!` operator. It's a strong bug-prevention tool, not a guarantee, so public APIs still validate arguments (`ArgumentNullException.ThrowIfNull`).

</details>

#### What's the difference between `int?` and `string?`?

<details>
<summary>Answer</summary>

`int?` is `Nullable<int>`, a real **different type**: a struct with `HasValue` and `Value` fields, with lifted operators (`int? + int?` is null if either is null). `string?` is the same runtime type as `string`, only annotated for the compiler. That's why generic code with an unconstrained `T?` historically was confusing: for value types it means `Nullable<T>` only with a `struct` constraint, otherwise it means "may be default".

</details>

### 7. Exceptions

#### `throw` vs `throw ex`?

<details>
<summary>Answer</summary>

`throw;` inside a catch block rethrows the current exception **preserving its original stack trace**. `throw ex;` throws it as if new from this line, resetting the stack trace and hiding where the error originated. If you need to rethrow outside the catch block (for example after an `await`), capture it with `ExceptionDispatchInfo.Capture(ex)` and call `.Throw()` later. To add context, wrap: `throw new OrderException("...", ex)`.

</details>

#### What are exception filters and why are they better than catching and rethrowing?

<details>
<summary>Answer</summary>

`catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.NotFound)` evaluates the condition **before** the stack unwinds. If it's false, the exception continues as if this catch didn't exist, so crash dumps and debuggers show the original throwing frame with locals intact. Catch-check-rethrow unwinds first. Filters are also used for side-effect logging: `when (Log(ex) && false)` logs without catching.

</details>

#### Should you use exceptions for control flow? What does throwing cost?

<details>
<summary>Answer</summary>

No. Throwing captures a stack trace and unwinds frames, costing microseconds rather than nanoseconds, and it obscures the normal path. Use exceptions for **exceptional** conditions: programming errors (invalid arguments, invalid state) and failures you can't prevent (I/O, network). For expected outcomes, use `Try` patterns (`bool TryParse(..., out T)`), nullable returns, or a result type (C# 15 `union` types make `Result<T, Error>`-style returns pleasant). .NET 9 made exception throwing roughly 2–4× faster, but the design advice stands.

</details>

### 8. Pattern matching and modern C#

#### Walk through the patterns available in a switch expression.

<details>
<summary>Answer</summary>

Constant (`0`, `null`, `"x"`), type (`Circle c`), relational (`> 0`), logical combinators (`and`, `or`, `not`), property (`{ Status: Paid, Total: > 100 }`, extended `{ Address.City: "Oslo" }`), positional via `Deconstruct` (`(0, 0)`, `Point(var x, _)`), list (`[1, .., var last]`), `var` and discard `_`, plus `when` guards. Arms are evaluated in order; the compiler reports unreachable arms as errors and non-exhaustive switches as warnings (CS8509), throwing `SwitchExpressionException` at runtime if nothing matches.

</details>

#### What's new in C# 14 and C# 15 that you'd actually use?

<details>
<summary>Answer</summary>

**C# 14 (.NET 10):** extension members (`extension(T receiver) { ... }` blocks with extension properties and static extension members), the `field` keyword in property accessors, null-conditional assignment (`a?.B = c`), implicit conversions between arrays and `Span`/`ReadOnlySpan`, `nameof` with unbound generics (`nameof(List<>)`), lambda parameter modifiers without types (`(s, out n) => ...`), partial constructors and events, and user-defined compound assignment operators.

**C# 15 (.NET 11):** `union` types (`public union Pet(Cat, Dog);`) with exhaustive switches, `closed` class hierarchies, collection expression arguments (`[with(capacity: 10), ..items]`), extension indexers, and labeled `break`/`continue`.

A good answer names two or three and says what problem each solves, for example unions replacing hand-written `OneOf`/result types and making missing cases a compile error.

</details>

## Part II — Types and abstractions

### 9. Inheritance and polymorphism

#### `virtual`/`override` vs `new`: what's the difference?

<details>
<summary>Answer</summary>

`override` replaces a `virtual` method in the vtable, so the derived implementation runs **regardless of the static type** of the reference (runtime polymorphism). `new` declares an unrelated method that **hides** the base one: which method runs depends on the variable's compile-time type. With `Base b = new Derived(); b.M();`, an override calls `Derived.M`, a `new` method calls `Base.M`. Hiding is rarely intended (CS0108 warns); C# makes methods non-virtual by default precisely to avoid accidental overriding and the fragile base class problem.

</details>

#### Why are C# methods non-virtual by default, unlike Java?

<details>
<summary>Answer</summary>

Anders Hejlsberg's reasoning: versioning and performance. Every virtual method is a promise to subclasses about when and how it's called; non-virtual by default means a library author consciously decides what's extensible, which limits the fragile base class problem when the library evolves. Non-virtual calls are also cheaper (direct call, inlinable), though the JIT can devirtualise `sealed` types and, with dynamic PGO, guess likely targets.

</details>

#### What happens if you call a virtual method from a constructor?

<details>
<summary>Answer</summary>

In C#, the **most-derived override runs**, even though the derived constructor body hasn't run yet (derived field initialisers have run, since they execute before the base constructor call). So the override may see unset state. Example: `Base()` calls virtual `Init()`, `Derived.Init()` uses a field that `Derived()`'s body sets, and it reads `null`. Avoid calling virtual members from constructors; analysers flag it (CA2214).

</details>

### 10. Interfaces and abstract classes

#### Interface vs abstract class: when to use which?

<details>
<summary>Answer</summary>

An **interface** defines a capability that unrelated types can share; a class can implement many; it holds no instance state. An **abstract class** is a partial implementation for a family of closely related types; it can hold fields, constructors and protected members; a class can have only one base.

Since C# 8, interfaces can have default implementations and static members, which blurs the line, but the state rule remains. Default: interfaces for contracts and dependency injection seams; abstract base classes when you share real implementation and state, or when you want to add members later without breaking implementers (adding a non-abstract member to a base class is safe).

</details>

#### What are default interface methods, and what problem do they solve?

<details>
<summary>Answer</summary>

They let an interface provide a body for a member, so library authors can **add members to a published interface without breaking existing implementations** (the motivating case was adding methods to collection interfaces and interop with Java/Swift-style protocols on Xamarin). Caveat: a default member is only callable through the interface type, not through the class (unless the class implements it), and diamond inheritance needs a most-specific implementation or the class must provide one.

</details>

#### What are static abstract interface members?

<details>
<summary>Answer</summary>

C# 11 lets interfaces declare `static abstract` (and `static virtual`) members, such as operators or factory methods, that implementing types must provide. Combined with generics, `where T : INumber<T>` lets you call `T.Zero`, `T.Parse` and `+` on a type parameter, which enables **generic math**: one `Sum<T>` for every numeric type, with the JIT generating specialised code per value type. Before this, you needed per-type overloads or slow dynamic dispatch.

</details>

### 11. Generics

#### How are .NET generics implemented, and how does that differ from Java?

<details>
<summary>Answer</summary>

.NET generics are **reified**: type arguments exist at runtime, so `typeof(T)`, `new T()`, `is List<int>` and reflection over closed generic types all work. The JIT generates **specialised native code for each value-type argument** (`List<int>` and `List<double>` get separate code, no boxing) and **shares one copy for all reference-type arguments** (pointers are the same size), passing a hidden type handle where needed. Java uses **type erasure**: `List<Integer>` is `List<Object>` at runtime, primitives must be boxed, and `new T()` is impossible.

</details>

#### Explain covariance and contravariance with an example.

<details>
<summary>Answer</summary>

**Covariance** (`out T`) allows a more derived type argument where a less derived one is expected: `IEnumerable<string>` converts to `IEnumerable<object>`, safe because the interface only returns `T`s. **Contravariance** (`in T`) allows the reverse: `Action<object>` converts to `Action<string>`, or `IComparer<Animal>` to `IComparer<Dog>`, safe because the interface only consumes `T`s. Variance applies only to interfaces and delegates, only to reference types, and invariant types like `List<T>` can't be variant because they both read and write `T`. Arrays are covariant unsafely: `object[] a = new string[1]; a[0] = 1;` compiles and throws `ArrayTypeMismatchException`.

</details>

#### What does `where T : struct` vs `where T : unmanaged` vs `notnull` mean?

<details>
<summary>Answer</summary>

`struct`: any non-nullable value type. `unmanaged`: a value type containing no references at any depth (so it can be used with pointers, `stackalloc`, `sizeof`, and copied as raw bytes, as in `MemoryMarshal.Cast`). `notnull`: any non-nullable type, value or reference, enforced as a nullable warning. Others: `class`, `class?`, `new()`, base class, interface, `default` (for overrides), and `allows ref struct` (C# 13) so `Span<T>` can be a type argument.

</details>

### 12. Delegates, events and lambdas

#### What is a delegate, and how does it differ from an event?

<details>
<summary>Answer</summary>

A delegate is an object referring to a method (target instance + method pointer), possibly a **multicast** list of them; invoking it calls each in order. An **event** is a member that wraps a delegate field and exposes only `add`/`remove` to outsiders: other classes can `+=` and `-=` but can't invoke it, assign it (`= null` would remove everyone else's handlers), or read the invocation list. It's encapsulation for the observer pattern.

</details>

#### How do closures work in C#? What's the classic loop bug?

<details>
<summary>Answer</summary>

When a lambda uses a local variable, the compiler moves that variable into a heap-allocated **closure class** (a "display class"), and both the method and the lambda access the field. The lambda captures the **variable**, not a snapshot of its value.

```csharp
var actions = new List<Action>();
for (int i = 0; i < 3; i++) actions.Add(() => Console.Write(i));
actions.ForEach(a => a());   // 333
```

All lambdas share the single `i`, which is 3 after the loop. Since C# 5, `foreach` declares its variable inside the loop, so each iteration gets a fresh one (prints `012`); `for` still shares. Fix by copying into a local inside the body. Capturing also allocates, which matters in hot paths: `static` lambdas forbid captures.

</details>

#### Why can events cause memory leaks?

<details>
<summary>Answer</summary>

The publisher's delegate holds a strong reference to each subscriber (the delegate's `Target`). If a long-lived publisher (a static event, a singleton service, a game manager) has subscriptions from short-lived objects (UI views, enemies) that never unsubscribe, those objects can't be collected. Fixes: unsubscribe in `Dispose`/`OnDisable`, use weak event patterns, or scope the publisher's lifetime to the subscriber's.

</details>

### 13. Extension members

#### How do extension methods work, and what are their limits?

<details>
<summary>Answer</summary>

An extension method is a static method in a static class whose first parameter has `this`; the compiler rewrites `x.Foo()` to `Extensions.Foo(x)` when no instance method matches and the namespace is imported. Limits: they can't access private members, they're resolved statically (no polymorphism; an instance method with the same signature always wins), and they can be called on `null` receivers. LINQ is built entirely from extension methods on `IEnumerable<T>`.

</details>

#### What did C# 14's extension members add?

<details>
<summary>Answer</summary>

An `extension(Receiver r) { ... }` block inside a static class can declare **extension properties**, **static extension members** (called on the type, like `IEnumerable<int>.Empty`), operators, and, in C# 15, **indexers**, not just instance methods. The receiver is declared once for the block, generics can go on the block, and the old `this`-parameter syntax stays fully compatible (both compile to the same static methods, so it's not a breaking change to convert).

</details>

### 14. LINQ

#### What is deferred execution? Give a bug it causes.

<details>
<summary>Answer</summary>

Most LINQ operators return a lazy `IEnumerable<T>` that runs only when enumerated (`foreach`, `ToList`, `Count`). Bugs: **multiple enumeration** (calling `.Count()` then `foreach` runs the query twice, which for a database query or an expensive projection doubles the work or gives inconsistent results), and **captured state** (a query that reads a variable or collection sees its value at enumeration time, not definition time). Fix by materialising with `ToList()`/`ToArray()` when the result is reused, and accept `IReadOnlyList<T>` in APIs that need to iterate more than once.

</details>

#### `IEnumerable<T>` vs `IQueryable<T>`?

<details>
<summary>Answer</summary>

`IEnumerable<T>` LINQ takes **delegates** (`Func<T, bool>`) and runs in memory. `IQueryable<T>` LINQ takes **expression trees** (`Expression<Func<T, bool>>`) that a provider such as Entity Framework Core translates into another language, usually SQL, and runs on the server. Calling `AsEnumerable()` or `ToList()` switches to in-memory evaluation: filtering after it means downloading all rows first. Also, arbitrary C# methods inside an `IQueryable` lambda may not be translatable, which fails at runtime.

</details>

#### `First` vs `FirstOrDefault` vs `Single`?

<details>
<summary>Answer</summary>

`First` returns the first match and throws on empty. `FirstOrDefault` returns `default(T)` (null for references) on empty; since .NET 6 you can pass a custom default. `Single` throws if there isn't **exactly one**, so it has to keep scanning after the first match; use it when duplicates would indicate a bug (a unique key). `SingleOrDefault` throws on more than one but returns default on none.

</details>

### 15. Iterators and yield

#### What does the compiler generate for a method with `yield return`?

<details>
<summary>Answer</summary>

A private class implementing `IEnumerable<T>` and `IEnumerator<T>` that is a **state machine**: locals become fields, and `MoveNext()` is a switch on a state integer that resumes after the last `yield return`, setting `Current`. `yield break` or reaching the end returns false. `finally` blocks run on `Dispose()` (which `foreach` calls), so `using` inside iterators works even if the caller stops early. The method body doesn't run at all until the first `MoveNext`, which is why argument validation in iterators is delayed unless you split it into a non-iterator wrapper.

</details>

#### Write a lazy `Batch` extension that yields lists of up to `size` items.

<details>
<summary>Answer</summary>

```csharp
public static IEnumerable<List<T>> Batch<T>(this IEnumerable<T> source, int size)
{
    ArgumentNullException.ThrowIfNull(source);
    ArgumentOutOfRangeException.ThrowIfLessThan(size, 1);
    return Iterate();

    IEnumerable<List<T>> Iterate()
    {
        var batch = new List<T>(size);
        foreach (var item in source)
        {
            batch.Add(item);
            if (batch.Count == size)
            {
                yield return batch;
                batch = new List<T>(size);
            }
        }
        if (batch.Count > 0) yield return batch;
    }
}
```

The local iterator function makes argument checks run eagerly. Mention that .NET 6+ has `Chunk(size)` built in, which returns arrays.

</details>

## Part III — Runtime and performance

### 16. The CLR, IL and the JIT

#### What happens between writing C# and running it?

<details>
<summary>Answer</summary>

Roslyn compiles C# into **IL** (Intermediate Language) plus metadata in an assembly (`.dll`). At runtime the **CLR** loads the assembly, verifies types, and the **JIT** compiles each method to native code the first time it's called. .NET uses **tiered compilation**: tier 0 compiles quickly without optimisations; methods called often (30+ times) or with hot loops (via on-stack replacement) are recompiled at tier 1 with full optimisations, guided by **dynamic PGO** (profile data such as which types actually appear at virtual call sites, enabling guarded devirtualisation). **ReadyToRun** precompiles code in the assembly to speed startup, and **Native AOT** compiles everything ahead of time into a single native executable with no JIT.

</details>

#### What are the trade-offs of Native AOT?

<details>
<summary>Answer</summary>

Pros: fast startup, low memory, no JIT, single self-contained binary, no need for the runtime installed, suits CLIs, serverless and containers (and is required on platforms like iOS). Cons: no dynamic code generation (`Reflection.Emit`, runtime-compiled expression trees fall back to interpretation), reflection is limited to what the trimmer can see, so libraries must be trimming-safe (use source generators for JSON, regex, DI), no dynamic PGO so peak throughput can be lower, and builds are per platform.

</details>

### 17. Garbage collection

#### How does the .NET garbage collector work?

<details>
<summary>Answer</summary>

It's a **generational, tracing, compacting** collector. New objects are allocated by bumping a pointer in **gen 0**. A collection traces reachable objects from roots (stack slots, registers, statics, GC handles), and survivors are compacted and promoted to gen 1, then gen 2. Gen 0/1 collections are frequent and cheap because most objects die young; gen 2 collections are full and expensive. Objects ≥ 85 000 bytes go on the **Large Object Heap**, collected with gen 2 and not compacted by default; the **Pinned Object Heap** holds pinned buffers. Modes: **workstation** vs **server** GC (one heap per core, higher throughput), and **background** GC that does most gen-2 work concurrently. Since .NET 9, **DATAS** is on by default for Server GC, which adapts the number of heaps to the workload.

</details>

#### What causes memory leaks in a garbage-collected language?

<details>
<summary>Answer</summary>

Objects that are still **reachable** but no longer needed: event subscriptions from long-lived publishers, static collections or caches that only grow, closures capturing large objects, timers holding callbacks, `HttpClient`/`DbContext` held in singletons improperly, and unmanaged resources not disposed (native memory, handles). Diagnose with `dotnet-counters` (heap size growing across gen 2 GCs), `dotnet-gcdump` or a memory profiler comparing snapshots and following the retention path from roots.

</details>

#### How do you reduce GC pressure in hot code?

<details>
<summary>Answer</summary>

Allocate less: use structs and `Span<T>`/`stackalloc` for temporary buffers, `ArrayPool<T>.Shared` and object pools for reusable buffers, avoid LINQ and closures in tight loops (they allocate enumerators and delegates), avoid boxing, pre-size collections, cache delegates, use `StringBuilder` or `string.Create`, and use `ValueTask` for frequently synchronous async paths. Measure with BenchmarkDotNet's `[MemoryDiagnoser]` before and after. In games this matters most, because a GC pause during a frame is a visible hitch.

</details>

### 18. IDisposable and finalizers

#### Explain `IDisposable`, finalizers and the dispose pattern.

<details>
<summary>Answer</summary>

The GC manages memory, not other resources (file handles, sockets, native memory, locks). `IDisposable.Dispose()` releases them **deterministically**, usually via `using`. A **finalizer** (`~T()`) is a safety net the GC runs on a finalizer thread some time after the object becomes unreachable; finalizable objects survive an extra GC and cost performance, so they're only for classes that directly own unmanaged handles. The classic pattern: `Dispose()` calls `Dispose(true)` and `GC.SuppressFinalize(this)`; the finalizer calls `Dispose(false)`, which releases only unmanaged resources. Modern code avoids writing finalizers by wrapping handles in `SafeHandle`, so most classes implement a simple `Dispose()` that disposes owned fields.

</details>

#### Why shouldn't you wrap `HttpClient` in `using` for every request?

<details>
<summary>Answer</summary>

Disposing `HttpClient` closes its connection pool; sockets then linger in `TIME_WAIT`, and under load you can exhaust ephemeral ports, plus you lose connection reuse (extra TLS handshakes). Conversely, one static `HttpClient` forever doesn't respect DNS changes. The fix is `IHttpClientFactory` (`services.AddHttpClient<MyClient>()`), which pools and recycles handlers, or a long-lived `HttpClient` with `SocketsHttpHandler { PooledConnectionLifetime = TimeSpan.FromMinutes(2) }`.

</details>

### 19. Span, memory and allocations

#### What is `Span<T>` and why is it a `ref struct`?

<details>
<summary>Answer</summary>

`Span<T>` is a type-safe view (reference + length) over contiguous memory: an array, a slice of one, `stackalloc` memory or native memory. Slicing is free (no copy), so parsers can work on substrings without allocating. It's a `ref struct` because it may point into the **stack**: it must never be boxed, stored in a heap object field, captured by a lambda, or held across an `await` or `yield`, or it could outlive the stack frame. The compiler enforces these rules. `Memory<T>` is the heap-storable counterpart (convert with `.Span` when you need to access it), usable in async code.

</details>

#### How would you parse "123,456,789" into ints without allocating substrings?

<details>
<summary>Answer</summary>

```csharp
static int SumCsv(ReadOnlySpan<char> s)
{
    int total = 0;
    foreach (Range r in s.Split(','))          // .NET 9: MemoryExtensions.Split over spans
        total += int.Parse(s[r]);
    return total;
}
```

Slicing a `ReadOnlySpan<char>` returns another span over the same characters, and `int.Parse(ReadOnlySpan<char>)` parses directly. Older versions: loop with `IndexOf(',')` and slice. A `string` has always converted implicitly to `ReadOnlySpan<char>`; C# 14 makes span conversions first-class, so they also work for extension method receivers, generic type inference, and array-to-span calls.

</details>

### 20. Reflection, source generators and trimming

#### What are source generators and why are they replacing reflection?

<details>
<summary>Answer</summary>

Source generators are compiler plugins that inspect your code during compilation and **emit additional C#**. Work that used to happen at runtime through reflection (finding serialisable properties, building regex automata, wiring logging methods, P/Invoke marshalling) happens at build time instead: `[JsonSerializable]`, `[GeneratedRegex]`, `[LoggerMessage]`, `[LibraryImport]`. Benefits: faster startup, no runtime code generation, compile-time errors, and compatibility with trimming and Native AOT, where reflection over arbitrary types doesn't work because unused code is removed.

</details>

#### What's an expression tree?

<details>
<summary>Answer</summary>

A data structure representing code: when a lambda is assigned to `Expression<Func<T, bool>>`, the compiler builds a tree of `Expression` nodes instead of IL. Libraries inspect it (EF Core translates it to SQL, mocking libraries read method calls, `nameof`-like helpers read member access) or compile it to a delegate at runtime with `.Compile()`. It's how LINQ providers work.

</details>

## Part IV — Concurrency and async

### 21. Tasks and async/await

#### What does the compiler do with an `async` method?

<details>
<summary>Answer</summary>

It rewrites it into a **state machine** struct implementing `IAsyncStateMachine`. Each `await` becomes: get the awaiter; if `IsCompleted`, continue synchronously; otherwise save locals and state into the state machine, box it to the heap (first time only), register `MoveNext` as the continuation with `OnCompleted`, and return. When the awaited operation completes, `MoveNext` resumes at the saved state. The method's `Task` is completed through an `AsyncTaskMethodBuilder`. No thread is blocked while waiting. .NET 11 previews **runtime async**, where the runtime itself handles suspension, reducing this overhead.

</details>

#### Is async the same as multithreading?

<details>
<summary>Answer</summary>

No. Async is about **not blocking a thread while waiting**; it can run entirely on one thread (a UI thread or Unity's main thread). For I/O, there is no thread during the wait at all: the OS signals completion and a continuation is scheduled. Multithreading is about running code **in parallel** on several threads. They combine (continuations may run on thread-pool threads, and `Task.Run` offloads CPU work), but `await` alone never makes CPU-bound code faster.

</details>

#### `Task` vs `ValueTask`?

<details>
<summary>Answer</summary>

`Task<T>` is a class: always an allocation unless cached. `ValueTask<T>` is a struct that wraps either a result (no allocation when the method completes synchronously, e.g. a cache hit) or a `Task`/`IValueTaskSource` (poolable). Rules for consumers: await a `ValueTask` **exactly once**, don't await it concurrently, don't call `.Result` before completion; call `.AsTask()` if you need more. Use `ValueTask` for hot APIs that often complete synchronously; otherwise `Task` is simpler.

</details>

### 22. Async pitfalls

#### Why does `.Result` deadlock in some apps but not others?

<details>
<summary>Answer</summary>

In apps with a single-threaded **SynchronizationContext** (WinForms, WPF, MAUI, classic ASP.NET, Unity's main thread), `await` captures the context and posts the continuation back to that thread. If the thread calls `.Result`, it blocks waiting for the task, while the task's continuation waits for the blocked thread: deadlock. ASP.NET Core and console apps have no such context, so continuations run on the thread pool and it "works", but it still wastes a thread and can starve the pool under load. Fix: async all the way; in libraries, `ConfigureAwait(false)` avoids capturing the context.

</details>

#### What's wrong with `async void`?

<details>
<summary>Answer</summary>

The caller gets no `Task`, so it can't await completion or observe exceptions. An exception escaping an `async void` method is raised on the captured SynchronizationContext or the thread pool, which **crashes the process** in most app models. Tests can't wait for it. It exists only because event handlers must return `void`; keep those handlers thin, wrap their bodies in try/catch, and delegate to `async Task` methods.

</details>

#### How do you run 1 000 HTTP calls with at most 10 in flight?

<details>
<summary>Answer</summary>

```csharp
await Parallel.ForEachAsync(urls,
    new ParallelOptions { MaxDegreeOfParallelism = 10, CancellationToken = ct },
    async (url, token) =>
    {
        var body = await http.GetStringAsync(url, token);
        results[url] = body.Length;   // results: ConcurrentDictionary
    });
```

Alternative: a `SemaphoreSlim(10)` with `WaitAsync`/`Release` around each call and `Task.WhenAll`. Naive `Task.WhenAll(urls.Select(...))` starts all 1 000 at once, which can overwhelm the server or the connection pool.

</details>

### 23. Threads, locks and thread safety

#### What does `lock` compile to, and what's `System.Threading.Lock`?

<details>
<summary>Answer</summary>

`lock (obj) { ... }` compiles to `Monitor.Enter(obj, ref taken)` in a try and `Monitor.Exit(obj)` in finally. Monitor uses the object's header (sync block) for a thin lock that spins briefly then waits. .NET 9 added the dedicated `System.Threading.Lock` type; `lock` on a `Lock` instance compiles to its `EnterScope()`, which is faster and clearer than locking on an arbitrary `object`. Rules: lock on a private object, never on `this`, a `Type` or a string; keep critical sections short; don't `await` inside (the compiler forbids it); acquire multiple locks in a consistent order to avoid deadlocks.

</details>

#### What's a race condition? Show one with `count++`.

<details>
<summary>Answer</summary>

A race is when the result depends on the timing of threads. `count++` is read, add, write: two threads can both read 5 and both write 6, losing an increment.

```csharp
int count = 0;
Parallel.For(0, 1_000_000, _ => count++);
Console.WriteLine(count);   // usually less than 1 000 000
```

Fix with `Interlocked.Increment(ref count)` (an atomic hardware instruction), a `lock`, or better, partition the work and combine (`Parallel.For` with thread-local subtotals, or PLINQ `Sum`).

</details>

#### What does `volatile` do in C#?

<details>
<summary>Answer</summary>

It makes reads have acquire semantics and writes have release semantics: later accesses can't move before a volatile read, and earlier accesses can't move after a volatile write. It's not a full fence (a volatile write followed by a volatile read can still be reordered), and it stops the compiler/JIT from caching the field in a register. It's enough for a simple flag set by one thread and polled by another. It does **not** make compound operations atomic (`volatile int x; x++` is still a race). Prefer `Volatile.Read`/`Write`, `Interlocked`, or higher-level primitives (`CancellationToken`, `ManualResetEventSlim`).

</details>

### 24. Concurrent collections and channels

#### When is `ConcurrentDictionary.GetOrAdd` not enough?

<details>
<summary>Answer</summary>

`GetOrAdd(key, factory)` is thread-safe for the dictionary, but the **factory may run more than once** for the same key under contention (only one result is stored). If the factory is expensive or has side effects (opening a connection), store `Lazy<T>` values: `dict.GetOrAdd(key, k => new Lazy<T>(() => Create(k))).Value`, so only one `Lazy` wins and creation runs once. Also, compound operations across calls (check then act) are still races; use `AddOrUpdate` or `TryUpdate`.

</details>

#### What are channels, and when would you use them?

<details>
<summary>Answer</summary>

`System.Threading.Channels` provides async producer/consumer queues: `Channel.CreateBounded<T>(capacity)` gives a writer (`WriteAsync`, which waits when full: **backpressure**) and a reader (`ReadAllAsync`). Use them to decouple stages of a pipeline (receive → parse → persist), feed a background worker in ASP.NET Core (`BackgroundService` reading from a channel), or limit memory with bounded capacity. They're faster and more async-friendly than `BlockingCollection<T>`, which blocks threads.

</details>

### 25. Cancellation and timeouts

#### How does cooperative cancellation work in .NET?

<details>
<summary>Answer</summary>

A `CancellationTokenSource` owns cancellation; it hands out `CancellationToken`s that code checks (`ThrowIfCancellationRequested`, `IsCancellationRequested`) or registers callbacks on. Nothing is aborted forcibly: each method must pass the token down to every async API it calls and stop at safe points, throwing `OperationCanceledException`. Timeouts are cancellation with a timer (`new CancellationTokenSource(TimeSpan.FromSeconds(5))` or `CancelAfter`); `CreateLinkedTokenSource` combines a caller's token with a timeout. ASP.NET Core supplies `HttpContext.RequestAborted` when the client disconnects. Dispose sources you create.

</details>

#### How do you add a timeout to an async call that doesn't accept a token?

<details>
<summary>Answer</summary>

`await task.WaitAsync(TimeSpan.FromSeconds(5), ct)` (.NET 6+) throws `TimeoutException` if the task doesn't finish in time. Important caveat: it stops **waiting**, it doesn't stop the **operation**, which keeps running and may still have side effects; observe or log its eventual exception so it isn't unobserved.

</details>

## Part V — Ecosystem, design and coding rounds

### 26. ASP.NET Core and dependency injection

#### Explain the ASP.NET Core request pipeline.

<details>
<summary>Answer</summary>

A request flows through an ordered chain of **middleware**, each a delegate that can act before and after calling `next`: exception handling, HTTPS redirection, static files, routing, authentication, authorization, CORS, rate limiting, then the endpoint (a minimal API handler or controller action). Responses flow back through the same chain in reverse. Order matters: authentication must come before authorization, exception handling first so it wraps everything. Kestrel is the built-in cross-platform web server.

</details>

#### Singleton, scoped and transient: what goes wrong if you mix them?

<details>
<summary>Answer</summary>

Singleton: one instance for the app. Scoped: one per scope, which is one per HTTP request. Transient: new every time it's resolved. The classic bug is a **captive dependency**: a singleton that takes a scoped service (such as `DbContext`) in its constructor keeps the first request's instance forever, shared across concurrent requests (DbContext isn't thread-safe) and never disposed. In Development the container's scope validation throws. If a singleton needs scoped work, inject `IServiceScopeFactory` and create a scope per operation.

</details>

#### Minimal APIs vs controllers?

<details>
<summary>Answer</summary>

Both run on the same routing, model binding and DI. **Minimal APIs** map routes to lambdas or methods (`app.MapGet(...)`), with less ceremony and better performance and Native AOT support; they're the default for new services and microservices. **Controllers** group actions in classes with attribute routing, filters and conventions, which suits large APIs or teams used to MVC. .NET 10 added built-in validation and Server-Sent Events results to minimal APIs, closing most of the gap.

</details>

### 27. Entity Framework Core

#### What is the N+1 query problem and how do you fix it in EF Core?

<details>
<summary>Answer</summary>

Loading a list of N entities and then lazily loading a related collection for each causes 1 + N database round trips. Fixes: eager loading with `Include(o => o.Lines)` (with `AsSplitQuery()` if multiple collection includes cause a cartesian explosion), or better, **projection** with `Select` into a DTO that fetches exactly the columns needed in one query. Keep lazy loading off by default and watch the logged SQL.

</details>

#### What does `AsNoTracking` do?

<details>
<summary>Answer</summary>

By default EF Core's change tracker keeps a snapshot of every entity it loads so `SaveChanges` can detect modifications. For read-only queries this costs memory and CPU. `AsNoTracking()` skips tracking, making queries faster and lighter; entities returned aren't updated by `SaveChanges`. Use it for read paths, or set `QueryTrackingBehavior.NoTracking` as the context default. `ExecuteUpdate`/`ExecuteDelete` perform set-based updates without loading entities at all.

</details>

### 28. Testing and design

#### Explain SOLID briefly with a C# example of one principle.

<details>
<summary>Answer</summary>

- **S**ingle responsibility: a class has one reason to change.
- **O**pen/closed: extend behaviour without modifying existing code (new implementations of an interface).
- **L**iskov substitution: subtypes must work wherever the base type is expected (a `ReadOnlyCollection` that throws on `Add` through `IList<T>` is a famous violation).
- **I**nterface segregation: small, focused interfaces (`IReadOnlyList<T>` vs `IList<T>`).
- **D**ependency inversion: depend on abstractions, injected from outside.

Example of D: `OrderService(IPaymentGateway gateway)` rather than `new StripeGateway()` inside, so tests pass a fake and production swaps providers via DI. Good answers note the principles are heuristics; over-applying them yields interfaces with one implementation and needless indirection.

</details>

#### How do you test code that depends on the current time or randomness?

<details>
<summary>Answer</summary>

Inject it. .NET 8 added the abstract `TimeProvider` (`GetUtcNow`, `CreateTimer`, `Delay` overloads accept it), with `FakeTimeProvider` in `Microsoft.Extensions.TimeProvider.Testing` that tests advance manually. For randomness, inject a `Random` with a fixed seed or an interface. The same applies to file systems (`System.IO.Abstractions`), environment variables and HTTP (`HttpMessageHandler` fakes or `WebApplicationFactory`).

</details>

### 29. Coding round: classic problems

#### Reverse the words in a sentence.

<details>
<summary>Answer</summary>

```csharp
static string ReverseWords(string s) =>
    string.Join(' ', s.Split(' ', StringSplitOptions.RemoveEmptyEntries).Reverse());
```

O(n) time and space. Mention edge cases: multiple spaces, leading/trailing spaces, empty input. An in-place variant on a `char[]`: reverse the whole array, then reverse each word.

</details>

#### Two Sum: return indices of two numbers that add to a target.

<details>
<summary>Answer</summary>

```csharp
static (int, int)? TwoSum(int[] nums, int target)
{
    var seen = new Dictionary<int, int>();          // value → index
    for (int i = 0; i < nums.Length; i++)
    {
        if (seen.TryGetValue(target - nums[i], out int j))
            return (j, i);
        seen[nums[i]] = i;
    }
    return null;
}
```

O(n) time, O(n) space, one pass. The brute force is O(n²); a sorted two-pointer approach is O(n log n) but loses original indices unless you sort index pairs.

</details>

#### Check whether brackets are balanced: `"{[()]}"`.

<details>
<summary>Answer</summary>

```csharp
static bool IsBalanced(string s)
{
    var stack = new Stack<char>();
    foreach (char c in s)
    {
        switch (c)
        {
            case '(' or '[' or '{': stack.Push(c); break;
            case ')' when stack.TryPop(out var o) && o == '(': break;
            case ']' when stack.TryPop(out var o) && o == '[': break;
            case '}' when stack.TryPop(out var o) && o == '{': break;
            case ')' or ']' or '}': return false;
        }
    }
    return stack.Count == 0;
}
```

O(n) time and space. The pattern-based `case` guards keep it compact.

</details>

#### Implement an LRU cache with O(1) `Get` and `Put`.

<details>
<summary>Answer</summary>

```csharp
public sealed class LruCache<TKey, TValue>(int capacity) where TKey : notnull
{
    private readonly Dictionary<TKey, LinkedListNode<(TKey Key, TValue Value)>> _map = new(capacity);
    private readonly LinkedList<(TKey Key, TValue Value)> _order = new();   // front = most recent

    public bool TryGet(TKey key, out TValue value)
    {
        if (_map.TryGetValue(key, out var node))
        {
            _order.Remove(node);
            _order.AddFirst(node);
            value = node.Value.Value;
            return true;
        }
        value = default!;
        return false;
    }

    public void Put(TKey key, TValue value)
    {
        if (_map.TryGetValue(key, out var node))
        {
            _order.Remove(node);
        }
        else if (_map.Count == capacity)
        {
            var lru = _order.Last!;
            _order.RemoveLast();
            _map.Remove(lru.Value.Key);
        }
        var fresh = _order.AddFirst((key, value));
        _map[key] = fresh;
    }
}
```

Dictionary for O(1) lookup, doubly linked list for O(1) reordering and eviction. Mention that it's not thread-safe; for concurrency add a lock or use `MemoryCache` with size limits.

</details>

### 30. Coding round: C#-specific tasks

#### Implement a thread-safe lazy singleton.

<details>
<summary>Answer</summary>

```csharp
public sealed class Config
{
    private static readonly Lazy<Config> _instance = new(() => new Config());
    public static Config Instance => _instance.Value;
    private Config() { /* load */ }
}
```

`Lazy<T>` defaults to `LazyThreadSafetyMode.ExecutionAndPublication`, so the factory runs once even under contention. A plain `static readonly Config Instance = new();` is also thread-safe (the CLR runs type initialisers once) but less lazy. In applications, registering a singleton in DI is usually better than a global, because it can be replaced in tests.

</details>

#### Write a generic `Memoize` for a single-argument function.

<details>
<summary>Answer</summary>

```csharp
static Func<T, TResult> Memoize<T, TResult>(Func<T, TResult> f) where T : notnull
{
    var cache = new ConcurrentDictionary<T, TResult>();
    return x => cache.GetOrAdd(x, f);
}

Func<int, long> slowSquare = n => { Thread.Sleep(100); return (long)n * n; };
var fast = Memoize(slowSquare);
```

The closure captures `cache`, so each memoised function has its own. Discuss unbounded growth (add eviction or use `MemoryCache`), the possibility of `f` running twice for one key under contention (use `Lazy<TResult>` values), and that recursive functions need the memoised delegate to call itself.

</details>

#### Implement a minimal async rate limiter: at most N calls per second.

<details>
<summary>Answer</summary>

Built-in first: `System.Threading.RateLimiting` provides `TokenBucketRateLimiter`, `FixedWindowRateLimiter` and others, and ASP.NET Core has rate-limiting middleware. A hand-written version to show understanding:

```csharp
public sealed class RateLimiter(int perSecond) : IDisposable
{
    private readonly SemaphoreSlim _tokens = new(perSecond, perSecond);
    private readonly PeriodicTimer _timer = new(TimeSpan.FromSeconds(1.0 / perSecond));

    public async Task StartAsync(CancellationToken ct)
    {
        while (await _timer.WaitForNextTickAsync(ct))
            if (_tokens.CurrentCount < perSecond) _tokens.Release();   // refill one token
    }

    public Task WaitAsync(CancellationToken ct) => _tokens.WaitAsync(ct);
    public void Dispose() { _timer.Dispose(); _tokens.Dispose(); }
}
```

It's a token bucket: the semaphore counts tokens, the timer refills them, callers await a token. Discuss the small race between `CurrentCount` and `Release` (harmless here, or catch `SemaphoreFullException`) and why the library type is preferable in production.

</details>

#### What does this print, and why?

```csharp
var numbers = new List<int> { 1, 2, 3 };
var query = numbers.Where(n => n > 1);
numbers.Add(4);
Console.WriteLine(string.Join(",", query));
numbers.Clear();
Console.WriteLine(query.Count());
```

<details>
<summary>Answer</summary>

`2,3,4` then `0`. The `Where` query is deferred: it runs when `string.Join` enumerates it, after `4` was added, and runs again for `Count()`, after the list was cleared. Materialising with `.ToList()` at definition would print `2,3` and `2`.

</details>

## References

- [C# documentation](https://learn.microsoft.com/dotnet/csharp/)
- [.NET fundamentals: garbage collection](https://learn.microsoft.com/dotnet/standard/garbage-collection/fundamentals)
- [Async programming guidance](https://learn.microsoft.com/dotnet/csharp/asynchronous-programming/) and Stephen Toub's [ConfigureAwait FAQ](https://devblogs.microsoft.com/dotnet/configureawait-faq/)
- [Performance improvements in .NET 10](https://devblogs.microsoft.com/dotnet/performance-improvements-in-net-10/) by Stephen Toub
- *C# in Depth* by Jon Skeet; *Pro .NET Memory Management* by Konrad Kokosa
- [ASP.NET Core fundamentals](https://learn.microsoft.com/aspnet/core/fundamentals/)
