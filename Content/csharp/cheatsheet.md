# C# Cheat Sheet

Syntax, base library and tooling on one page, for quick lookup while you code. Targets **C# 14 on .NET 10 (LTS)**; items marked **C# 15** need .NET 11.

Legend: `// →` shows a result. **Gotcha:** marks a common mistake.

## Contents

- [Part I — Language](#part-i-language): basics, types, operators, control flow, methods, classes, structs and records, inheritance and interfaces, nullability
- [Part II — Abstractions](#part-ii-abstractions): generics, delegates and lambdas, events, pattern matching, exceptions, extension members
- [Part III — Base library](#part-iii-base-library): strings, collections, LINQ, async, files and JSON, dates and time, concurrency, spans and performance
- [Part IV — Tooling](#part-iv-tooling): the dotnet CLI, project file, testing, attributes and source generators

## Part I — Language

### 1. Basics

```csharp
int x = 5;                      // explicit type
var y = 5;                      // inferred (int); fixed at compile time
const double Pi = 3.14159;      // compile-time constant
var (a, b) = (1, 2);            // tuple deconstruction
(a, b) = (b, a);                // swap
_ = Compute();                  // discard a result
int[] xs = [1, 2, 3];           // collection expression
```

Comments: `//` line, `/* */` block, `///` XML doc comment (`<summary>`, `<param>`, `<returns>`).

Naming: `PascalCase` types, methods, properties, constants; `camelCase` locals and parameters; `_camelCase` private fields; `IName` interfaces; `TName` type parameters; `NameAsync` async methods.

Top-level program: statements in `Program.cs` become `Main`; `args` holds the arguments; `return 1;` sets the exit code.

### 2. Types

| Kind | Types | Literals |
|---|---|---|
| Integers | `byte` `sbyte` `short` `ushort` `int` `uint` `long` `ulong` `nint` `nuint` `Int128` | `42` `0xFF` `0b1010` `1_000` `42u` `42L` `42UL` |
| Floating | `Half` `float` `double` | `1.5f` `1.5` `1e-3` `double.NaN` |
| Decimal | `decimal` (28–29 digits, base 10) | `9.99m` |
| Other | `bool` `char` `string` `object` | `true` `'a'` `"s"` `null` |
| Nullable value | `int?` = `Nullable<int>` | `null` |
| Tuple | `(int, string)`, `(int Id, string Name)` | `(1, "a")` |

| Conversion | Example |
|---|---|
| Implicit widening | `long l = i; double d = i;` |
| Explicit cast | `(int)3.9 // → 3`, `(byte)wide // 300 → 44` (a constant `(byte)300` is error CS0221) |
| Parse | `int.Parse("1")`, `int.TryParse(s, out var n)`, `double.Parse(s, CultureInfo.InvariantCulture)` |
| Convert | `Convert.ToInt32(obj)`, `Convert.ToBase64String(bytes)` |
| Overflow check | `checked(a + b)`, `<CheckForOverflowUnderflow>true</...>` |

`sizeof(int) // → 4`, `int.MaxValue`, `double.Epsilon`, `typeof(int)`, `x.GetType()`, `default(T)`.

**Gotcha:** `0.1 + 0.2 == 0.3` is false for `double`; compare with a tolerance or use `decimal`.

### 3. Operators

| Operator | Meaning |
|---|---|
| `+ - * / %` | arithmetic; `/` truncates for integers; `%` keeps the dividend's sign |
| `== != < > <= >=` | comparison; `==` on strings compares contents |
| `&& \|\| !` | short-circuit logic |
| `& \| ^ ~ << >> >>>` | bitwise; `>>>` is unsigned shift |
| `?:` | conditional: `c ? a : b` |
| `?.` `?[]` | null-conditional access; **C# 14** also on the left of `=` |
| `??` `??=` | null-coalescing; assign if null |
| `!` (postfix) | null-forgiving: silences a nullable warning |
| `is` `as` | type test (with patterns); safe cast returning null |
| `^1` `a..b` | index from end; range |
| `=>` | lambda; expression-bodied member |
| `nameof(x)` | `"x"`; **C# 14** works with `nameof(List<>)` |
| `with` | copy a record/struct with changes |

### 4. Control flow

```csharp
if (c) { } else if (d) { } else { }

var label = n switch                       // switch expression
{
    < 0 => "negative",
    0 => "zero",
    > 0 and < 10 => "small",
    _ => "large",
};

switch (cmd)                               // switch statement: no fall-through
{
    case "go": Go(); break;
    case "stop" or "halt": Stop(); break;
    default: break;
}

for (int i = 0; i < n; i++) { }
foreach (var item in items) { }
foreach (var (i, item) in items.Index()) { }     // .NET 9+
while (cond) { }
do { } while (cond);

outer:                                           // C# 15: labeled break/continue
foreach (var row in grid)
    foreach (var cell in row)
        if (cell == target) break outer;
```

`break`, `continue`, `return`, `goto label`, `throw`, `yield return`, `yield break`.

### 5. Methods

```csharp
int Add(int a, int b) => a + b;                       // expression body
void Log(string msg, int level = 1) { }               // optional parameter
Log(level: 2, msg: "hi");                             // named arguments
int Sum(params int[] xs) => xs.Sum();                 // params array
int Sum2(params ReadOnlySpan<int> xs) { }             // C# 13: params span, no allocation
void Swap<T>(ref T a, ref T b) => (a, b) = (b, a);    // by reference
bool TryGet(int id, out User user) { }                // output parameter
double Len(in Vector3 v) { }                          // read-only reference
(int Min, int Max) MinMax(int[] a) => (a.Min(), a.Max());   // tuple return
static int Square(int x) => x * x;                    // static local function
```

| Modifier | Caller writes | Callee may | Must be assigned before |
|---|---|---|---|
| (none) | `F(x)` | change its own copy | call |
| `ref` | `F(ref x)` | read and write the caller's variable | call |
| `out` | `F(out x)` / `F(out var x)` | must write | return |
| `in` / `ref readonly` | `F(x)` / `F(in x)` | read only | call |

### 6. Classes

```csharp
public class Player(string name)                // primary constructor
{
    private int _score;                         // field
    public static int Count { get; private set; }
    public const int MaxLevel = 99;             // implicitly static
    private readonly DateTime _created = DateTime.UtcNow;

    public string Name { get; } = name;         // get-only, set at construction
    public int Level { get; private set; } = 1;
    public required string Id { get; init; }    // must be set in an object initializer
    public int Health { get; set => field = Math.Clamp(value, 0, 100); }   // C# 14 `field`
    public bool IsAlive => Health > 0;          // computed
    public int this[int slot] => _inventory[slot];   // indexer

    static Player() { }                          // static constructor
    public void AddScore(int points) => _score += points;
    public override string ToString() => $"{Name} ({Level})";
}

var p = new Player("Ada") { Id = "p1", Health = 80 };   // object initializer
Player q = new("Bob") { Id = "p2" };                   // target-typed new
```

Access: `public`, `private` (member default), `protected`, `internal` (type default), `protected internal`, `private protected`, `file`.

Other modifiers: `static class` (only static members), `sealed`, `abstract`, `partial` (split across files; **C# 14** also partial constructors and events).

### 7. Structs, records and enums

```csharp
public readonly struct Vec2(float x, float y)    // value type, immutable
{
    public float X { get; } = x;
    public float Y { get; } = y;
    public static Vec2 operator +(Vec2 a, Vec2 b) => new(a.X + b.X, a.Y + b.Y);
}

public record Person(string Name, int Age);       // reference type, value equality
public record struct Point(int X, int Y);         // value type, mutable properties
public readonly record struct Rgb(byte R, byte G, byte B);

var older = person with { Age = 40 };            // non-destructive copy
var (name, age) = person;                        // deconstruct
person == new Person("Ada", 36)                  // → true if equal values

enum Color { Red, Green = 5, Blue }              // int-backed: 0, 5, 6
[Flags] enum Perm { None = 0, Read = 1, Write = 2, Exec = 4 }
var rw = Perm.Read | Perm.Write;  rw.HasFlag(Perm.Write);   // → true
Enum.Parse<Color>("Blue");  Enum.GetValues<Color>();  (int)Color.Green;   // → 5

public ref struct Parser { }                      // stack-only; may hold Span<T>
```

| | class | struct | record | record struct |
|---|---|---|---|---|
| Kind | reference | value | reference | value |
| Equality | identity | fields (reflection; override it) | value (generated) | value (generated) |
| `with` | no | yes | yes | yes |
| Inheritance | yes | no | from records | no |

**Gotcha:** mutating a struct obtained from a property or `List<T>` indexer changes a copy (error CS1612 for direct assignment).

### 8. Inheritance and interfaces

```csharp
public abstract class Animal
{
    public abstract string Sound();                     // must override
    public virtual string Describe() => Sound();       // may override
    protected Animal(string name) { Name = name; }
    public string Name { get; }
}

public class Dog(string name) : Animal(name), IComparable<Dog>
{
    public override string Sound() => "Woof";
    public override string Describe() => base.Describe() + "!";
    public int CompareTo(Dog? other) => string.Compare(Name, other?.Name, StringComparison.Ordinal);
}

public interface IShape
{
    double Area { get; }
    string Describe() => $"Area {Area}";               // default implementation
    static abstract IShape Unit { get; }               // static abstract member (generic math)
}

public closed record class Result;                     // C# 15: subclasses only in this assembly
public record Ok(int Value) : Result;
public record Error(string Message) : Result;
```

`sealed override` stops further overriding. `new` hides a base member (avoid). Explicit interface implementation: `string IShape.Describe() => ...` is callable only through the interface.

### 9. Nullability

```csharp
#nullable enable                     // or <Nullable>enable</Nullable> in the project
string s = "x";                      // non-nullable
string? t = null;                    // nullable
t?.Length                            // → int? (null if t is null)
t ?? "default"
t ??= "set if null";
obj?.Prop = value;                   // C# 14: assigns only if obj isn't null
t!.Length                            // assert non-null (no runtime check)
if (t is not null) { /* t is string here */ }
ArgumentNullException.ThrowIfNull(arg);
ArgumentException.ThrowIfNullOrEmpty(str);
```

Attributes for your own APIs (`System.Diagnostics.CodeAnalysis`): `[NotNullWhen(true)]`, `[MaybeNullWhen(false)]`, `[NotNull]`, `[MemberNotNull(nameof(_x))]`, `[AllowNull]`, `[DisallowNull]`.

## Part II — Abstractions

### 10. Generics

```csharp
public class Repository<T> where T : class, IEntity, new() { }
public T Max<T>(T a, T b) where T : IComparable<T> => a.CompareTo(b) >= 0 ? a : b;
public static T Sum<T>(IEnumerable<T> xs) where T : INumber<T>
{
    var total = T.Zero; foreach (var x in xs) total += x; return total;
}
public interface IProducer<out T> { T Get(); }       // covariant
public interface IConsumer<in T> { void Put(T t); }  // contravariant
```

| Constraint | Meaning |
|---|---|
| `class` / `class?` | reference type |
| `struct` | non-nullable value type |
| `unmanaged` | value type without references |
| `notnull` | non-nullable type |
| `new()` | public parameterless constructor |
| `Base` / `IFace` | derives from / implements |
| `allows ref struct` | may be a `ref struct` (C# 13) |

`typeof(List<>)` is the open generic type; `default(T)` is the zero value.

### 11. Delegates and lambdas

```csharp
Func<int, int, int> add = (a, b) => a + b;
Action<string> print = Console.WriteLine;              // method group
Func<int> answer = () => 42;
Predicate<int> isEven = n => n % 2 == 0;
var square = (int x) => x * x;                         // natural type: Func<int, int>
TryParser parse = (s, out n) => int.TryParse(s, out n);   // C# 14: `out` without writing types
Func<int, int> f = static x => x * 2;                  // static: no captures
Func<int, Func<int, int>> adder = a => b => a + b;     // currying
Func<int, int> composed = x => square(add(x, 1));

public delegate bool Validator<T>(T value);            // custom delegate types
public delegate bool TryParser(string s, out int n);
```

**Gotcha:** lambdas capture variables, not values. A `for` loop variable is shared by every iteration; a `foreach` variable is fresh per iteration.

### 12. Events

```csharp
public class Button
{
    public event EventHandler? Clicked;                       // (object? sender, EventArgs e)
    public event EventHandler<int>? Scrolled;
    public event Action<string>? Logged;

    protected virtual void OnClicked() => Clicked?.Invoke(this, EventArgs.Empty);
}

button.Clicked += OnClicked;          // subscribe
button.Clicked -= OnClicked;          // unsubscribe (needs the same delegate)
button.Clicked += (s, e) => { };      // anonymous: can't unsubscribe later
```

**Gotcha:** a subscription keeps the subscriber alive; unsubscribe short-lived listeners.

### 13. Pattern matching

```csharp
x is int n                          // type pattern + designation
x is null / x is not null
x is > 0 and < 10                   // relational + logical
x is 'a' or 'e' or 'i'
p is { Age: >= 18, Name: "Ada" }    // property pattern
p is { Address.City: "Oslo" }       // extended property pattern
pt is (0, 0)                        // positional (Deconstruct)
xs is [1, 2, ..]                    // list pattern
xs is [var first, .., var last]
xs is [_, _, _]                     // exactly three items

var area = shape switch
{
    Circle { R: var r } => Math.PI * r * r,
    Rect(var w, var h) when w == h => w * w,
    Rect(var w, var h) => w * h,
    null => throw new ArgumentNullException(nameof(shape)),
    _ => 0,
};

public union Pet(Cat, Dog);         // C# 15: union type; switch over it is exhaustive
```

### 14. Exceptions

```csharp
try { Risky(); }
catch (FileNotFoundException ex) { }
catch (IOException ex) when ((ex.HResult & 0xFFFF) == 32) { }   // filter: no unwinding if false (32 = sharing violation, Windows)
catch (Exception ex) { logger.LogError(ex, "Failed"); throw; }   // rethrow, keep stack
finally { Cleanup(); }

throw new InvalidOperationException("message", inner);
var v = x ?? throw new ArgumentNullException(nameof(x));   // throw expression

using var file = File.OpenRead(path);          // Dispose at end of scope
await using var conn = new SqlConnection(connectionString);   // DisposeAsync
```

| Exception | Throw when |
|---|---|
| `ArgumentException` / `ArgumentNullException` / `ArgumentOutOfRangeException` | an argument is invalid |
| `InvalidOperationException` | the object's state doesn't allow the call |
| `NotSupportedException` | the operation is never supported by this type |
| `IndexOutOfRangeException` | thrown by arrays and spans for a bad index |
| `ArgumentOutOfRangeException` | thrown by `List<T>` for a bad index |
| `KeyNotFoundException` | thrown by a dictionary indexer for a missing key |
| `OperationCanceledException` | a `CancellationToken` was cancelled |
| `ObjectDisposedException` | used after `Dispose` |

**Gotcha:** `throw ex;` resets the stack trace; use `throw;`.

### 15. Extension members

```csharp
public static class StringExtensions
{
    public static bool IsBlank(this string? s) => string.IsNullOrWhiteSpace(s);   // classic
}

public static class EnumerableExtensions        // C# 14: extension blocks
{
    extension<T>(IEnumerable<T> source)
    {
        public bool IsEmpty => !source.Any();                         // extension property
        public IEnumerable<T> WhereNot(Func<T, bool> p) => source.Where(x => !p(x));
        public static IEnumerable<T> Empty => [];                      // static extension member
        public T this[int i] => source.ElementAt(i);                   // C# 15: extension indexer
    }
}

"  ".IsBlank();            // → true
list.IsEmpty;              // → false
```

## Part III — Base library

### 16. Strings

```csharp
$"{name} is {age} years"                // interpolation
$"{price:C2} {ratio:P1} {n:N0} {x:F3} {n:X4} {d:yyyy-MM-dd}"
$"|{s,10}|{s,-10}|"                     // align right / left
@"C:\path\file"                         // verbatim
"""raw "quotes" and {braces}"""        // raw literal
$$"""{"id": {{id}}}"""                  // raw + interpolation with {{ }}
"abc"u8                                 // UTF-8 bytes (ReadOnlySpan<byte>)

s.Length  s[0]  s[^1]  s[1..4]
s.Contains("x")  s.StartsWith("a", StringComparison.OrdinalIgnoreCase)  s.EndsWith('z')
s.IndexOf("x")  s.LastIndexOf('/')  s.Substring(2, 3)
s.Trim()  s.TrimStart('0')  s.ToUpperInvariant()  s.PadLeft(5, '0')
s.Replace("a", "b")  s.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
string.Join(", ", items)  string.Concat(a, b)  new string('-', 20)
string.IsNullOrEmpty(s)  string.IsNullOrWhiteSpace(s)
string.Equals(a, b, StringComparison.Ordinal)  string.Compare(a, b, StringComparison.OrdinalIgnoreCase)
char.IsDigit(c)  char.IsLetter(c)  char.ToUpper(c)

var sb = new StringBuilder();
sb.Append("x").AppendLine().AppendJoin(",", xs).Insert(0, ">");   sb.ToString();

Regex.IsMatch(s, @"^\d{3}-\d{4}$");
[GeneratedRegex(@"\d+")] private static partial Regex Digits();   // compiled at build time
```

**Gotcha:** strings are immutable; `s.Trim();` alone does nothing. Build in loops with `StringBuilder`.

### 17. Collections

```csharp
int[] arr = [3, 1, 2];  Array.Sort(arr);  Array.IndexOf(arr, 2);  Array.Fill(arr, 0);
int[,] grid = new int[3, 4];  grid.GetLength(0);
List<int> list = [1, 2, 3];
list.Add(4); list.AddRange([5, 6]); list.Insert(0, 0); list.Remove(3); list.RemoveAt(0);
list.RemoveAll(x => x > 4); list.Contains(2); list.IndexOf(2); list.Sort(); list.Reverse();
list.BinarySearch(2); list.Find(x => x > 1); list.Exists(x => x > 1); list.ConvertAll(x => x * 2);
CollectionsMarshal.AsSpan(list);                 // span over the list's storage

var d = new Dictionary<string, int> { ["a"] = 1 };
d["b"] = 2;  d.Add("c", 3);  d.TryAdd("a", 9);  d.Remove("c");
d.TryGetValue("a", out var v);  d.GetValueOrDefault("z", 0);  d.ContainsKey("a");
foreach (var (key, value) in d) { }
CollectionsMarshal.GetValueRefOrAddDefault(d, "n", out _)++;   // count without double lookup

var set = new HashSet<int> { 1, 2 };  set.Add(1) // → false
set.UnionWith(o); set.IntersectWith(o); set.ExceptWith(o); set.IsSubsetOf(o); set.Overlaps(o);

var q = new Queue<int>(); q.Enqueue(1); q.Dequeue(); q.Peek(); q.TryDequeue(out var h);
var st = new Stack<int>(); st.Push(1); st.Pop(); st.TryPeek(out var top);
var pq = new PriorityQueue<string, int>(); pq.Enqueue("x", 5); pq.Dequeue(); pq.EnqueueDequeue("y", 1);
var ll = new LinkedList<int>(); ll.AddFirst(1); ll.AddLast(2);
List<string> names = [with(capacity: 100), .. others];   // C# 15: collection expression arguments
```

| Type | Lookup | Insert | Notes |
|---|---|---|---|
| `List<T>` | O(1) index, O(n) search | O(1) end, O(n) middle | default list |
| `Dictionary<K,V>` | O(1) | O(1) | unordered |
| `SortedDictionary<K,V>` | O(log n) | O(log n) | red-black tree |
| `SortedList<K,V>` | O(log n) | O(n) | compact, indexed |
| `HashSet<T>` / `SortedSet<T>` | O(1) / O(log n) | same | |
| `Queue<T>` / `Stack<T>` | O(1) ends | O(1) | |
| `PriorityQueue<T,P>` | O(1) peek | O(log n) | min-heap |
| `ImmutableList<T>` | O(log n) | O(log n) | persistent tree |
| `FrozenDictionary<K,V>` | O(1), faster | n/a | build once, read many |
| `ConcurrentDictionary<K,V>` | O(1) | O(1) | thread-safe |

Interfaces: `IReadOnlyList<T> : IReadOnlyCollection<T> : IEnumerable<T>`; `IList<T> : ICollection<T> : IEnumerable<T>`; `IDictionary<K,V>`, `IReadOnlyDictionary<K,V>`, `ISet<T>`.

### 18. LINQ

```csharp
using System.Linq;

xs.Where(x => x > 0).Select(x => x * 2).ToList();
xs.SelectMany(x => x.Children);                 // flatten
xs.OrderBy(x => x.Name).ThenByDescending(x => x.Age);
xs.Order();  xs.OrderDescending();              // natural order
xs.GroupBy(x => x.Team).Select(g => (g.Key, g.Count()));
xs.CountBy(x => x.Team);                         // .NET 9: (Key, Value) pairs
xs.AggregateBy(x => x.Team, 0m, (sum, x) => sum + x.Salary);   // .NET 9
xs.ToDictionary(x => x.Id);  xs.ToLookup(x => x.Team);  xs.ToHashSet();
xs.Distinct();  xs.DistinctBy(x => x.Email);  xs.UnionBy(ys, x => x.Id);  xs.ExceptBy(ids, x => x.Id);
xs.Join(ys, x => x.Id, y => y.XId, (x, y) => (x, y));
xs.LeftJoin(ys, x => x.Id, y => y.XId, (x, y) => (x, y));      // .NET 10
xs.Zip(ys, (x, y) => x + y);  xs.Index();         // (Index, Item) pairs
xs.Take(5);  xs.Skip(5);  xs.TakeLast(2);  xs.TakeWhile(p);  xs.Chunk(10);
xs.First();  xs.FirstOrDefault(p);  xs.Single();  xs.Last();  xs.ElementAt(2);
xs.MaxBy(x => x.Score);  xs.MinBy(x => x.Age);
xs.Any(p);  xs.All(p);  xs.Contains(v);  xs.Count(p);  xs.Sum(x => x.N);  xs.Average();
xs.Aggregate(seed, (acc, x) => acc + x);
Enumerable.Range(1, 10);  Enumerable.Repeat("x", 3);  Enumerable.Empty<int>();
xs.Append(1).Prepend(0).Concat(ys);  xs.Reverse();  xs.Cast<T>();  xs.OfType<T>();
```

**Gotcha:** queries are deferred and re-run every time they're enumerated; materialise with `ToList()` once. `First()` throws on an empty sequence; `FirstOrDefault()` returns `default`.

### 19. Async

```csharp
async Task<int> GetAsync(CancellationToken ct = default)
{
    using var http = new HttpClient();
    var body = await http.GetStringAsync(url, ct);
    return body.Length;
}

await Task.WhenAll(t1, t2);                  // all; results: var (a, b) = (await t1, await t2)
var results = await Task.WhenAll(tasks);     // T[]
var first = await Task.WhenAny(tasks);       // the completed Task
await foreach (var t in Task.WhenEach(tasks)) { }   // .NET 9: in completion order
await Task.Delay(500, ct);
await Task.Run(() => CpuWork());             // CPU-bound to the thread pool
await task.WaitAsync(TimeSpan.FromSeconds(5));     // timeout
await Parallel.ForEachAsync(items, ct, async (item, t) => await ProcessAsync(item, t));
Task.FromResult(42);  Task.CompletedTask;  ValueTask<int>

async IAsyncEnumerable<int> Stream([EnumeratorCancellation] CancellationToken ct = default)
{ yield return 1; await Task.Yield(); }
await foreach (var x in Stream()) { }

using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
cts.Cancel();  ct.ThrowIfCancellationRequested();  ct.Register(() => { });

var tcs = new TaskCompletionSource<int>(TaskCreationOptions.RunContinuationsAsynchronously);
tcs.SetResult(1);
await task.ConfigureAwait(false);            // library code: don't resume on the captured context
```

**Gotcha:** never `.Result`/`.Wait()` on async code; never `async void` except event handlers; a missing `await` loses exceptions (CS4014).

### 20. Files, paths and JSON

```csharp
File.ReadAllText(p)  File.ReadAllLines(p)  File.ReadLines(p)  File.ReadAllBytes(p)
await File.ReadAllTextAsync(p, ct)  await File.WriteAllTextAsync(p, s)  File.AppendAllText(p, s)
File.Exists(p)  File.Copy(a, b, overwrite: true)  File.Move(a, b)  File.Delete(p)
Directory.CreateDirectory(d)  Directory.EnumerateFiles(d, "*.json", SearchOption.AllDirectories)
Path.Combine(a, b)  Path.GetFileName(p)  Path.GetExtension(p)  Path.ChangeExtension(p, ".bak")
Path.GetTempPath()  Path.GetFullPath(p)  Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData)

using var reader = new StreamReader(p);  while (await reader.ReadLineAsync() is { } line) { }
using var writer = new StreamWriter(p, append: true);  writer.WriteLine("x");

var opts = new JsonSerializerOptions(JsonSerializerDefaults.Web) { WriteIndented = true };
string json = JsonSerializer.Serialize(obj, opts);
var obj2 = JsonSerializer.Deserialize<MyType>(json, opts);
await JsonSerializer.SerializeAsync(stream, obj, opts);
var node = JsonNode.Parse(json)!;  string name = (string)node["user"]!["name"]!;
using var doc = JsonDocument.Parse(json);  doc.RootElement.GetProperty("id").GetInt32();

[JsonPropertyName("id")] [JsonIgnore] [JsonRequired] [JsonConverter(typeof(JsonStringEnumConverter))]
[JsonSerializable(typeof(MyType))] internal partial class AppJson : JsonSerializerContext;   // source-generated
JsonSerializer.Serialize(obj, AppJson.Default.MyType);
```

### 21. Dates and time

```csharp
DateTime.Now  DateTime.UtcNow  DateTime.Today
DateTimeOffset.UtcNow                         // prefer: carries the offset
DateOnly.FromDateTime(DateTime.Now)  TimeOnly.Parse("09:30")
var span = TimeSpan.FromMinutes(90);  span.TotalHours  // → 1.5
date.AddDays(7)  date - other  // → TimeSpan
date.ToString("yyyy-MM-dd HH:mm")  date.ToString("O")   // ISO 8601 round-trip
DateTime.ParseExact("2026-12-08", "yyyy-MM-dd", CultureInfo.InvariantCulture)
TimeZoneInfo.ConvertTime(dto, TimeZoneInfo.FindSystemTimeZoneById("Europe/Istanbul"))
var sw = Stopwatch.StartNew(); /* ... */ sw.Elapsed.TotalMilliseconds;
TimeProvider.System.GetUtcNow()               // injectable clock for tests
Random.Shared.Next(1, 7)  Random.Shared.Shuffle(array)  Random.Shared.GetItems(choices, 3)
RandomNumberGenerator.GetInt32(100)           // cryptographically secure
Guid.NewGuid()  Guid.CreateVersion7()          // v7: time-ordered
```

### 22. Concurrency

```csharp
private readonly Lock _gate = new();           // .NET 9: System.Threading.Lock
lock (_gate) { _count++; }

Interlocked.Increment(ref _count);  Interlocked.CompareExchange(ref _state, 1, 0);
Volatile.Read(ref _flag);

var sem = new SemaphoreSlim(3);                // async-friendly limiter
await sem.WaitAsync(ct); try { } finally { sem.Release(); }

var dict = new ConcurrentDictionary<string, int>();
dict.AddOrUpdate("k", 1, (_, old) => old + 1);  dict.GetOrAdd("k", _ => Load());

var channel = Channel.CreateBounded<int>(100);           // async producer/consumer queue
await channel.Writer.WriteAsync(1, ct);  channel.Writer.Complete();
await foreach (var item in channel.Reader.ReadAllAsync(ct)) { }

Parallel.For(0, n, i => Work(i));  Parallel.ForEach(items, Work);  items.AsParallel().Select(f);
[ThreadStatic] static int t_local;  var local = new ThreadLocal<int>(() => 0);  AsyncLocal<T>
Lazy<T> lazy = new(() => Create());           // thread-safe lazy initialisation
```

**Gotcha:** `await` is not allowed inside `lock`; use `SemaphoreSlim` for async critical sections.

### 23. Spans and performance

```csharp
Span<int> span = stackalloc int[16];           // stack memory, no GC
ReadOnlySpan<char> word = "hello world".AsSpan(0, 5);
int n = int.Parse(word);                       // parse without allocating a substring
Span<byte> slice = buffer.AsSpan(4, 8);  slice.Fill(0);  slice.CopyTo(dest);
Memory<byte> mem = buffer;                     // like Span but can live on the heap / across await
var pool = ArrayPool<byte>.Shared;  var rented = pool.Rent(4096);  pool.Return(rented);
string.Create(10, state, (span, s) => { /* write into span */ });
MemoryMarshal.Cast<byte, int>(bytes)           // reinterpret
[MethodImpl(MethodImplOptions.AggressiveInlining)]
[SkipLocalsInit]                               // don't zero stackalloc memory
Vector128<float> / Vector<T>                   // SIMD
```

| Tool | Use |
|---|---|
| BenchmarkDotNet | micro-benchmarks: `[Benchmark]`, `BenchmarkRunner.Run<T>()`, `[MemoryDiagnoser]` |
| `dotnet-counters` | live GC, allocation and thread-pool counters |
| `dotnet-trace` / `dotnet-gcdump` | CPU and allocation traces; heap snapshots |
| `GC.GetAllocatedBytesForCurrentThread()` | measure allocations in a test |

## Part IV — Tooling

### 24. The dotnet CLI

```bash
dotnet new list                       # templates: console classlib xunit web webapi worker blazor maui
dotnet new console -o App -f net10.0
dotnet new sln -n MySolution && dotnet sln add App/App.csproj
dotnet add App reference Lib          # project reference
dotnet add package Serilog            # NuGet
dotnet list package --outdated --include-transitive
dotnet restore / build / run / watch / test / pack / publish / clean
dotnet run --project App -- arg1 arg2
dotnet run app.cs                     # .NET 10: single-file program (#:package directives)
dotnet build -c Release -warnaserror
dotnet publish -c Release -r osx-arm64 --self-contained -p:PublishSingleFile=true
dotnet publish -c Release -p:PublishAot=true   # Native AOT
dotnet format                         # apply .editorconfig style
dotnet tool install -g dotnet-counters # global tools
dotnet user-secrets set "Api:Key" "x" # development secrets
dotnet dev-certs https --trust
```

### 25. The project file

```xml
<Project Sdk="Microsoft.NET.Sdk">            <!-- .Web for ASP.NET Core, .Worker for services -->
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net10.0</TargetFramework>   <!-- TargetFrameworks for several: net8.0;net10.0 -->
    <LangVersion>latest</LangVersion>             <!-- default follows the TFM; "preview" for previews -->
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
    <InvariantGlobalization>true</InvariantGlobalization>
    <AllowUnsafeBlocks>true</AllowUnsafeBlocks>
    <RootNamespace>My.App</RootNamespace>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Serilog" Version="4.2.0" />
    <ProjectReference Include="..\Lib\Lib.csproj" />
    <InternalsVisibleTo Include="App.Tests" />
    <Using Include="System.Text.Json" />           <!-- global using -->
    <None Update="data.json" CopyToOutputDirectory="PreserveNewest" />
  </ItemGroup>
</Project>
```

Shared settings: `Directory.Build.props` (all projects below the folder), `Directory.Packages.props` (central package versions with `<ManagePackageVersionsCentrally>`), `global.json` (pin the SDK), `.editorconfig` (style and analyser severities).

Target frameworks: `net10.0` (LTS, Nov 2025), `net11.0` (STS, Nov 2026), `netstandard2.0` (libraries shared with Unity and .NET Framework).

### 26. Testing

```csharp
public class CartTests : IDisposable          // xUnit: new instance per test; Dispose = teardown
{
    [Fact] public void Empty_cart_total_is_zero() => Assert.Equal(0m, new Cart().Total);

    [Theory]
    [InlineData(1, 10, 10)]
    [InlineData(3, 10, 30)]
    public void Total_multiplies(int qty, decimal price, decimal expected) { }

    [Theory, MemberData(nameof(Cases))] public void FromData(Order o) { }
    public static TheoryData<Order> Cases => [new Order(1)];

    [Fact(Skip = "flaky")] public async Task Async_test() => await Task.Yield();
    public void Dispose() { }
}

Assert.Equal(expected, actual);  Assert.True(cond);  Assert.Null(x);  Assert.Contains(item, list);
Assert.Throws<ArgumentException>(() => F());  await Assert.ThrowsAsync<X>(() => FAsync());
Assert.Collection(list, a => Assert.Equal(1, a), b => Assert.Equal(2, b));
Assert.Equivalent(expectedObject, actualObject);   // structural comparison
```

Fixtures: `IClassFixture<T>` (shared per class), `ICollectionFixture<T>`, `IAsyncLifetime` (async setup). Mocks: NSubstitute `Substitute.For<IRepo>()`, Moq `new Mock<IRepo>()`. Time: `FakeTimeProvider`. Web: `WebApplicationFactory<Program>`. Run: `dotnet test --filter "Category=Fast"`, `--collect:"XPlat Code Coverage"`.

### 27. Attributes, reflection and source generators

```csharp
[Obsolete("Use NewMethod")]  [Serializable]  [Flags]  [DebuggerDisplay("{Name}")]
[MethodImpl(MethodImplOptions.NoInlining)]  [CallerMemberName] string caller = ""
[assembly: InternalsVisibleTo("App.Tests")]
[AttributeUsage(AttributeTargets.Property)] public class ColumnAttribute(string name) : Attribute { }

var props = typeof(User).GetProperties();
var attr = prop.GetCustomAttribute<ColumnAttribute>();
var instance = Activator.CreateInstance(type);
var method = type.GetMethod("Run")!.Invoke(instance, []);
[UnsafeAccessor(UnsafeAccessorKind.Field, Name = "_secret")] static extern ref int Secret(Thing t);   // fast private access

#if DEBUG
Debug.Assert(x > 0);
#endif
[Conditional("DEBUG")] void Trace(string s) { }
```

Source generators run inside the compiler and add code at build time: `[GeneratedRegex]`, `[LoggerMessage]`, `[JsonSerializable]`, `[LibraryImport]` (P/Invoke). Prefer them to reflection for AOT and trimming.

```csharp
[LibraryImport("libc", StringMarshalling = StringMarshalling.Utf8)]
private static partial int puts(string s);       // P/Invoke via source generator

unsafe { int* p = &x; *p = 5; }                   // needs <AllowUnsafeBlocks>
fixed (byte* ptr = buffer) { }                    // pin a managed array
```

## References

- [C# language reference](https://learn.microsoft.com/dotnet/csharp/language-reference/)
- [What's new in C# 14](https://learn.microsoft.com/dotnet/csharp/whats-new/csharp-14) · [C# 15](https://learn.microsoft.com/dotnet/csharp/whats-new/csharp-15)
- [.NET API browser](https://learn.microsoft.com/dotnet/api/)
- [Standard numeric format strings](https://learn.microsoft.com/dotnet/standard/base-types/standard-numeric-format-strings) and [date and time formats](https://learn.microsoft.com/dotnet/standard/base-types/custom-date-and-time-format-strings)
- [dotnet CLI reference](https://learn.microsoft.com/dotnet/core/tools/)
- [SharpLab](https://sharplab.io/) for lowered C# and JIT output
