# C# Placement Quiz

Questions for the course planner's placement quiz. The quiz asks one or two questions per area and uses the answers to decide which lessons a course needs. Each `###` heading is a question ID; the line under it gives the level (1 basic, 2 working, 3 advanced) and the units the question checks. The checked option (`- [x]`) is the answer. A question without options is a short answer: the text after **Model answer** is shown once you've answered, and you grade yourself. Every printed output was produced by running the code as a .NET 10 console app with top-level statements.

## Areas

- intro Part I: core
- intro Part II: core
- intro Part III: core
- intro Part IV: core, backend
- intro Part V: core, backend
- deepDive Phase I: systems
- deepDive Phase II: systems, backend
- deepDive Phase III: backend
- deepDive Phase IV: systems, backend

## Questions

### p1-1a
Level 1 · intro/lesson-01

Which commands create a new console app in the current folder and run it?

- [x] `dotnet new console` and then `dotnet run`
- [ ] `dotnet create app` and then `dotnet start`
- [ ] `csc new` and then `csc run`
- [ ] `nuget new console` and then `dotnet build`

`dotnet new` creates a project from a template; `dotnet run` builds it and runs it.

### p1-1b
Level 1 · intro/lesson-02

What happens with this code?

```csharp
var x = 5;
x = "five";
Console.WriteLine(x);
```

- [ ] It prints `five`
- [ ] It prints `5`
- [x] It doesn't compile
- [ ] It throws at runtime

`var` doesn't make a variable dynamic: the compiler infers `int` from `5`, and a string can't be assigned to an `int`.

### p1-2a
Level 2 · intro/lesson-03

What does this print?

```csharp
Console.WriteLine($"{42:D5}|{7,4}|");
```

- [ ] `42|7|`
- [x] `00042|   7|`
- [ ] `42.00000|7   |`
- [ ] `00042|7   |`

`D5` pads an integer with zeros to five digits. `,4` right-aligns the value in a field four characters wide (a negative width would left-align it).

### p1-2b
Level 2 · intro/lesson-03

What does this print?

```csharp
string s = "abc";
s.ToUpper();
Console.WriteLine(s);
```

- [x] `abc`
- [ ] `ABC`
- [ ] Nothing: `ToUpper` clears the string
- [ ] It doesn't compile

Strings are immutable. `ToUpper` returns a new string, which this code throws away; `s = s.ToUpper();` would keep it.

### p1-3a
Level 3 · intro/lesson-02

What does this print?

```csharp
int a = int.MaxValue;
a++;
Console.WriteLine(a);
```

- [ ] `2147483648`
- [x] `-2147483648`
- [ ] It throws an `OverflowException`
- [ ] `2147483647`

Integer arithmetic is unchecked by default, so it wraps around. A `checked` block (or the `CheckForOverflowUnderflow` project setting) makes it throw instead.

### p1-3b
Level 3 · intro/lesson-04

What do the `ref`, `out` and `in` parameter modifiers each mean, and when would you use each?

**Model answer**

All three pass the argument by reference instead of copying it. `ref` means the method can read and change the caller's variable, which must be assigned before the call. `out` means the method must assign it before returning, and the caller needn't initialise it: the pattern behind `int.TryParse(text, out var n)`. `in` passes by read-only reference: the method can't change it, which avoids copying large structs without giving up safety. (`ref readonly` parameters are a newer variant of `in` that make the by-reference intent explicit at the call site.)

### p2-1a
Level 1 · intro/lesson-05

What happens with this code?

```csharp
var p = new Person { Name = "Ada" };
p.Name = "Grace";
Console.WriteLine(p.Name);

class Person
{
    public string Name { get; init; } = "";
}
```

- [ ] It prints `Grace`
- [ ] It prints `Ada`
- [x] It doesn't compile
- [ ] It throws at runtime

An `init` accessor can only be used while the object is being created (in a constructor or an object initializer). Changing it afterwards is a compile error.

### p2-1b
Level 1 · intro/lesson-06

What does this print?

```csharp
var a = new Point { X = 1 };
var b = a;
b.X = 2;
Console.WriteLine(a.X);

struct Point
{
    public int X;
}
```

- [x] `1`
- [ ] `2`
- [ ] `0`
- [ ] It doesn't compile

A struct is a value type: `var b = a;` copies it, so changing `b` doesn't affect `a`. If `Point` were a class, both variables would refer to one object and it would print `2`.

### p2-2a
Level 2 · intro/lesson-06

What does this print?

```csharp
var a = new Point(1, 2);
var b = a with { Y = 5 };
Console.WriteLine($"{a == new Point(1, 2)} {b}");

record Point(int X, int Y);
```

- [ ] `False Point { X = 1, Y = 5 }`
- [x] `True Point { X = 1, Y = 5 }`
- [ ] `True Point(1, 5)`
- [ ] It doesn't compile

Records compare by value, so two `Point(1, 2)` are equal. `with` makes a copy with some properties changed, and a record's `ToString` lists its properties.

### p2-2b
Level 2 · intro/lesson-07

What does this print?

```csharp
Animal pet = new Dog();
Console.WriteLine(pet.Sound());

class Animal
{
    public virtual string Sound() => "...";
}

class Dog : Animal
{
    public override string Sound() => "Woof";
}
```

- [ ] `...`
- [x] `Woof`
- [ ] `...Woof`
- [ ] It doesn't compile

`virtual` plus `override` gives runtime polymorphism: the call goes to the object's actual type, whatever the variable's declared type.

### p2-3a
Level 3 · intro/lesson-07

What does this print?

```csharp
Animal pet = new Dog();
Console.WriteLine($"{pet.Sound()} {((Dog)pet).Sound()}");

class Animal
{
    public string Sound() => "...";
}

class Dog : Animal
{
    public new string Sound() => "Woof";
}
```

- [ ] `Woof Woof`
- [x] `... Woof`
- [ ] `... ...`
- [ ] It doesn't compile

`new` hides the base method instead of overriding it, so the call is chosen by the variable's static type: `Animal` gets `...`, `Dog` gets `Woof`.

### p2-3b
Level 3 · intro/lesson-08

With nullable reference types on, what does `s!.Length` do here?

```csharp
string? s = null;
Console.WriteLine(s!.Length);
```

- [ ] It prints `0`
- [ ] It doesn't compile
- [x] It compiles without a warning and throws a `NullReferenceException` at runtime
- [ ] It prints nothing

`!` (the null-forgiving operator) only tells the compiler not to warn. It adds no check, so the code still dereferences `null`.

### p3-1a
Level 1 · intro/lesson-09

What does this print?

```csharp
var ages = new Dictionary<string, int> { ["Ada"] = 36 };
ages["Grace"] = 85;
ages["Ada"] += 1;
Console.WriteLine($"{ages["Ada"]} {ages.Count}");
```

- [ ] `36 2`
- [x] `37 2`
- [ ] `37 3`
- [ ] It throws: `Grace` isn't in the dictionary

Assigning through the indexer adds a missing key or replaces an existing value. Reading a missing key would throw; `TryGetValue` avoids that.

### p3-1b
Level 1 · intro/lesson-12

What does this print?

```csharp
int[] numbers = [1, 2, 3, 4, 5];
Console.WriteLine(numbers.Where(n => n % 2 == 1).Sum());
```

- [ ] `15`
- [ ] `6`
- [x] `9`
- [ ] `3`

`Where` keeps 1, 3 and 5, and `Sum` adds them.

### p3-2a
Level 2 · intro/lesson-12

What does this print?

```csharp
var list = new List<int> { 1, 2 };
var query = list.Select(x => x * 10);
list.Add(3);
Console.WriteLine(string.Join(",", query));
```

- [ ] `10,20`
- [x] `10,20,30`
- [ ] `1,2,3`
- [ ] It throws: the list was changed while being queried

LINQ queries are deferred: `Select` only describes the work, which runs when `string.Join` enumerates it, after `3` was added. `ToList()` would run it immediately.

### p3-2b
Level 2 · intro/lesson-10

```csharp
static T Max<T>(T a, T b) where T : ??? => a.CompareTo(b) >= 0 ? a : b;
```

Which constraint replaces `???` so the method compiles?

- [ ] `class`
- [ ] `struct`
- [x] `IComparable<T>`
- [ ] `new()`

`CompareTo` comes from `IComparable<T>`; the constraint makes it available on `T`. Without one, only `object`'s members can be called.

### p3-3a
Level 3 · intro/lesson-11

What does this print?

```csharp
var actions = new List<Func<int>>();
for (int i = 0; i < 3; i++)
{
    actions.Add(() => i);
}
Console.WriteLine(string.Join(",", actions.Select(f => f())));
```

- [ ] `0,1,2`
- [x] `3,3,3`
- [ ] `2,2,2`
- [ ] `0,0,0`

The lambdas capture the variable `i`, not its value, and a `for` loop has one `i` for every iteration; it is 3 when they run. `foreach` gives each iteration its own variable, so the same code with `foreach` prints `0,1,2`.

### p3-3b
Level 3 · intro/lesson-11

Why declare `public event EventHandler? Clicked;` rather than a public delegate field `public EventHandler? Clicked;`?

**Model answer**

`event` restricts what outside code can do with the delegate: other classes can only subscribe (`+=`) and unsubscribe (`-=`). Only the declaring class can raise it or replace the whole invocation list. With a public field, any code could invoke the handlers itself or assign `Clicked = null` (or `=` a new handler), wiping out everyone else's subscriptions. Events also let you customise subscription with `add`/`remove` accessors.

### p4-1a
Level 1 · intro/lesson-13

What does this print?

```csharp
int n = 15;
string size = n switch
{
    < 0 => "negative",
    0 => "zero",
    > 10 => "big",
    _ => "small",
};
Console.WriteLine(size);
```

- [ ] `small`
- [x] `big`
- [ ] `negative`
- [ ] It doesn't compile

A switch expression tries its arms in order; `> 10` is a relational pattern that matches 15.

### p4-1b
Level 1 · intro/lesson-14

What does this print?

```csharp
try
{
    Console.Write("a");
    throw new InvalidOperationException();
}
catch (InvalidOperationException)
{
    Console.Write("b");
}
finally
{
    Console.Write("c");
}
Console.WriteLine();
```

- [ ] `ac`
- [x] `abc`
- [ ] `ab`
- [ ] `a`

The exception is caught, so `b` is written, and `finally` always runs afterwards.

### p4-2a
Level 2 · intro/lesson-13

What does this print?

```csharp
object shape = new Point(3, 0);
var x = shape is Point { Y: 0 } p ? p.X : -1;
Console.WriteLine(x);

record Point(int X, int Y);
```

- [ ] `-1`
- [ ] `0`
- [x] `3`
- [ ] It doesn't compile

The property pattern checks the type and `Y == 0` in one step and binds the result to `p`.

### p4-2b
Level 2 · intro/lesson-15

`LoadUserAsync()` and `LoadOrdersAsync()` each take about a second and don't depend on each other. What does this do?

```csharp
var user = LoadUserAsync();
var orders = LoadOrdersAsync();
await Task.WhenAll(user, orders);
```

- [ ] Runs them one after the other, about two seconds in total
- [x] Starts both, then waits for both: about one second in total
- [ ] Blocks the thread until both finish
- [ ] Runs only the first one

Calling an async method starts it and returns a task. Both are in flight before `WhenAll` waits; `await LoadUserAsync(); await LoadOrdersAsync();` would run them one after the other.

### p4-3a
Level 3 · intro/lesson-15

Why is `async void` discouraged outside event handlers?

- [ ] It runs synchronously
- [x] The caller gets no task to await, so it can't know when the method finishes, and an exception it throws can't be caught by the caller (it goes to the synchronization context and usually crashes the process)
- [ ] It's slower than `async Task`
- [ ] It can't use `await` inside

Return `Task` (or `ValueTask`) so callers can await it and observe its exceptions. Event handlers are the exception because their delegate type returns `void`.

### p4-3b
Level 3 · intro/lesson-16

What does `using var stream = File.OpenRead(path);` guarantee, and when does it happen? What's `await using` for?

**Model answer**

`using` guarantees `stream.Dispose()` is called, which closes the file handle, even if an exception is thrown. With the declaration form (`using var`), disposal happens at the end of the enclosing scope (usually the method or block); the statement form `using (…) { }` disposes at the end of its block. `await using` does the same for types that implement `IAsyncDisposable`, calling and awaiting `DisposeAsync()`, so cleanup that does I/O (flushing a stream or closing a network connection) doesn't block a thread.

### p5-1a
Level 1 · intro/lesson-17

Where are a project's NuGet package references listed?

- [x] In the project file (`.csproj`), as `<PackageReference>` items
- [ ] In `Program.cs`, as `using` directives
- [ ] In `appsettings.json`
- [ ] In a `packages` folder next to the code

`dotnet add package Name` adds a `<PackageReference>` to the `.csproj`; restore then downloads it to the shared NuGet cache.

### p5-1b
Level 1 · intro/lesson-18

In xUnit, which attribute marks a method as a test that takes no parameters?

- [ ] `[Test]`
- [x] `[Fact]`
- [ ] `[TestMethod]`
- [ ] `[Theory]`

`[Fact]` is a single test. `[Theory]` runs the same test with each set of `[InlineData]` arguments. `[Test]` is NUnit and `[TestMethod]` is MSTest.

### p5-2a
Level 2 · intro/lesson-19

In an ASP.NET Core app, a service is registered with `builder.Services.AddScoped<IOrderService, OrderService>()`. How many instances are created?

- [ ] One for the whole app
- [x] One per HTTP request, shared by everything that asks for it during that request
- [ ] A new one every time it's injected
- [ ] One per thread

Scoped means one per scope, and ASP.NET Core creates a scope for each request. `AddSingleton` is one for the app; `AddTransient` is a new one each time.

### p5-2b
Level 2 · intro/lesson-20

```csharp
var app = WebApplication.Create(args);
app.MapGet("/hello/{name}", (string name) => $"Hi {name}");
app.Run();
```

What does `GET /hello/Ada` return?

- [ ] A 404, because `name` isn't bound
- [x] `200 OK` with the text `Hi Ada`
- [ ] A JSON object `{ "name": "Ada" }`
- [ ] It doesn't compile without a controller class

Minimal APIs bind the `{name}` route value to the lambda's parameter by name. A returned string is written as `text/plain`; returning an object would serialize it to JSON.

### p5-3a
Level 3 · intro/lesson-19

A singleton service takes a scoped `DbContext` in its constructor. What's the problem?

- [ ] Nothing: the container creates a new `DbContext` for each call
- [x] The singleton keeps the first `DbContext` it was given for the app's whole life (a captive dependency), sharing it across requests and threads; in Development, scope validation throws when resolving it
- [ ] It doesn't compile
- [ ] The `DbContext` becomes a singleton and is thread-safe

Inject `IServiceScopeFactory` (or `IDbContextFactory<T>`) into the singleton and create a scope per unit of work, or make the service scoped.

### p5-3b
Level 3 · intro/lesson-19

An ASP.NET Core app sets `Logging:LogLevel:Default` in `appsettings.json` to `Warning`, in `appsettings.Development.json` to `Information`, and in the environment variable `Logging__LogLevel__Default` to `Debug`. Running in Development, which value wins?

- [ ] `Warning`
- [ ] `Information`
- [x] `Debug`
- [ ] It throws because the values conflict

Configuration sources are layered and later ones override earlier ones: `appsettings.json`, then the environment's file, then user secrets (in Development), environment variables and command-line arguments. `__` stands for `:` in environment variable names.

### d1-1
Level 1 · deepDive/lecture-01

`var order = new Order();` runs inside a method, where `Order` is a class. Where does the object live?

- [x] On the managed heap; the local variable holds a reference to it
- [ ] On the stack, inside the method's frame
- [ ] In a CPU register
- [ ] In static memory for the app's lifetime

Class instances are allocated on the GC heap, with an object header and a method-table pointer before the fields. Only the reference is a local (on the stack or in a register).

### d1-2
Level 2 · deepDive/lecture-03

Which of these is **not** allowed with a `Span<int>` local?

- [ ] Slicing it with `span[1..]`
- [ ] Passing it to a method that takes `ReadOnlySpan<int>`
- [x] Storing it in a field of a class, or keeping it across an `await`
- [ ] Creating it over a `stackalloc` buffer

`Span<T>` is a `ref struct`: it may point into the stack, so it must stay on the stack. It can't be boxed, stored in a heap object, captured by a lambda or live across `await`. `Memory<T>` is the heap-friendly alternative.

### d1-3
Level 3 · deepDive/lecture-02

How does the runtime compile a generic method such as `List<T>.Add` for different type arguments?

- [ ] One shared copy for every `T`, boxing value types
- [x] One shared copy for all reference types (they're all pointers), and a specialised copy for each value type
- [ ] A separate copy for every `T`, including each reference type
- [ ] Generics are erased at compile time as in Java

Sharing works for reference types because they have the same size and layout. Value types get their own machine code, so `List<int>` stores ints without boxing.

### d2-1
Level 1 · deepDive/lecture-05

In the .NET garbage collector, where does a newly allocated small object start?

- [x] Generation 0
- [ ] Generation 2
- [ ] The large object heap
- [ ] The stack

Most objects die young, so the GC collects generation 0 often and cheaply. Survivors are promoted to generation 1 and then 2. Objects of 85,000 bytes or more go to the large object heap instead.

### d2-2
Level 2 · deepDive/lecture-06

In the standard dispose pattern, why does `Dispose()` call `GC.SuppressFinalize(this)`?

- [ ] To stop the object from being collected
- [x] The cleanup already ran, so the finalizer is no longer needed; suppressing it lets the GC reclaim the object without the extra finalization pass
- [ ] To run the finalizer immediately
- [ ] To make `Dispose` thread-safe

An object with a finalizer survives at least one extra collection while its finalizer is queued. Once `Dispose` has released the resources, there's nothing left for the finalizer to do.

### d2-3
Level 3 · deepDive/lecture-04

Describe what happens between `dotnet build` and a method running as machine code. What are tiered compilation and ReadyToRun?

**Model answer**

The C# compiler (Roslyn) turns source into IL (intermediate language) plus metadata in an assembly. At runtime, the first call to a method goes through a stub that asks the JIT to compile its IL into machine code for the current CPU. With tiered compilation, methods first get a quick tier-0 compile (fast startup, little optimisation); methods called often are recompiled at tier 1 with full optimisations, and dynamic PGO uses data gathered from tier-0 code to guide that. On-stack replacement can switch a long-running loop to optimised code mid-call. ReadyToRun precompiles IL to native code at publish time to cut startup JIT work (the code can still be re-jitted later); Native AOT goes further and compiles the whole app ahead of time with no JIT at all.

### d3-1
Level 1 · deepDive/lecture-07

A lambda uses a local variable of its enclosing method. How does the compiler implement that?

- [ ] It copies the variable's value into the lambda when the lambda is created
- [x] It moves the variable into a generated class (a closure or "display class"); the method and the lambda both use that object's field
- [ ] It keeps the variable on the stack and the lambda points at it
- [ ] Lambdas can't use local variables

Because both share one field, changes made after the lambda is created are visible to it, which is why loop variables captured by a lambda can surprise you.

### d3-2
Level 2 · deepDive/lecture-08

What does this print?

```csharp
var numbers = Numbers();
Console.Write("created ");
foreach (var n in numbers)
{
    Console.Write($"{n} ");
}
Console.WriteLine();

static IEnumerable<int> Numbers()
{
    Console.Write("start ");
    yield return 1;
    yield return 2;
}
```

- [ ] `start created 1 2`
- [x] `created start 1 2`
- [ ] `created 1 2`
- [ ] `start 1 2 created`

An iterator method's body doesn't run when it's called: the compiler turns it into a state machine whose code runs on each `MoveNext`, which `foreach` calls.

### d3-3
Level 3 · deepDive/lecture-09

What does the compiler turn an `async` method into, and what does `ConfigureAwait(false)` change?

**Model answer**

The method becomes a state-machine struct: its locals become fields, and each `await` becomes a numbered state. The method starts running synchronously; at an `await` on an incomplete task it registers a continuation (via the awaiter's `OnCompleted`) and returns a `Task` to the caller. When the awaited task completes, the continuation calls `MoveNext`, which resumes at the saved state. If the state machine never has to suspend, it never leaves the stack, so it costs no heap allocation. By default the continuation is posted back to the captured `SynchronizationContext` (such as the UI thread), if there is one. `ConfigureAwait(false)` says not to capture it, so the continuation runs on a thread-pool thread. That's useful in library code, to avoid needless thread hops and deadlocks when a caller blocks on the task.

### d4-1
Level 1 · deepDive/lecture-10

Ten threads each run `count++` on a shared `int` 1,000 times. The final value is often less than 10,000. Why, and what fixes it most simply?

- [x] `count++` is a separate read, add and write, so updates from different threads overwrite each other; use `Interlocked.Increment(ref count)`
- [ ] `int` is too small; use `long`
- [ ] Threads don't share fields; make it `static`
- [ ] The JIT removes some increments; mark it `volatile`

`Interlocked.Increment` is a single atomic instruction. `volatile` affects ordering and caching, not atomicity, so it doesn't fix lost updates; a `lock` would.

### d4-2
Level 2 · deepDive/lecture-11

```csharp
string text = "2026-12-18";
ReadOnlySpan<char> year = text.AsSpan(0, 4);
int value = int.Parse(year);
```

How many new strings does this allocate?

- [x] None
- [ ] One, for `year`
- [ ] Two
- [ ] One, inside `int.Parse`

A span is a view (a reference and a length) into the existing string. `Substring(0, 4)` would allocate a new 4-character string; `int.Parse` has an overload that reads a span directly.

### d4-3
Level 3 · deepDive/lecture-12

What does `[LibraryImport]` do differently from the older `[DllImport]`?

- [ ] It loads the native library at compile time
- [x] A source generator writes the marshalling code at compile time, so calls don't need runtime-generated stubs and work with Native AOT
- [ ] It only works on Windows
- [ ] It makes calls run on a separate thread

With `DllImport`, the runtime generates marshalling stubs at runtime. `LibraryImport` (on a `static partial` method) generates them as C# you can read and step through, which is also trimming- and AOT-friendly.
