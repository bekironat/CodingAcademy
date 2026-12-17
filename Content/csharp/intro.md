# C# from Zero — An Introduction

A first course in C# for programmers who know at least one other language. Twenty short lessons take you from installing the .NET SDK to writing tested, asynchronous programs and a small web API.

Targets **C# 14 on .NET 10 (LTS)**. Features added in **C# 15 / .NET 11** are marked as such, so you know which ones need the newer SDK. Every example compiles on that toolchain unless it is marked as a deliberate error.

## How to use this guide

Each lesson is meant for one sitting of 15–30 minutes:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Type the examples into a scratch project (`dotnet new console -o Scratch`) and run them. Don't paste. |
| **Try it** | Small exercises. Do them before you move on; they are what makes it stick. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

When the compiler rejects your code, read the error code (`CS0029`, `CS8602`) as well as the message. Searching for the code finds the documentation page that explains it, usually with a fix.

> [!TIP]
> Keep the **Cheat Sheet** track open in another window while you work. It has the syntax from every lesson on one page.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Hello, .NET](#lesson-01)
  - [02. Variables, types and inference](#lesson-02)
  - [03. Strings and formatting](#lesson-03)
  - [04. Control flow and methods](#lesson-04)
- [Part II — Types and objects](#part-ii-types-and-objects)
  - [05. Classes, objects and properties](#lesson-05)
  - [06. Structs, records and value semantics](#lesson-06)
  - [07. Inheritance, interfaces and polymorphism](#lesson-07)
  - [08. Null safety](#lesson-08)
- [Part III — Working with data](#part-iii-working-with-data)
  - [09. Collections](#lesson-09)
  - [10. Generics](#lesson-10)
  - [11. Delegates, lambdas and events](#lesson-11)
  - [12. LINQ](#lesson-12)
- [Part IV — Robust code](#part-iv-robust-code)
  - [13. Pattern matching](#lesson-13)
  - [14. Exceptions and error handling](#lesson-14)
  - [15. Async and await](#lesson-15)
  - [16. Files, streams and JSON](#lesson-16)
- [Part V — Real programs](#part-v-real-programs)
  - [17. Projects, namespaces and NuGet](#lesson-17)
  - [18. Testing](#lesson-18)
  - [19. Dependency injection, configuration and logging](#lesson-19)
  - [20. A final project: a minimal web API](#lesson-20)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Hello, .NET

**Goal:** install the .NET SDK, create a project with the `dotnet` CLI, and understand what each file in it is for.

#### Installing

C# is compiled and run by **.NET**, Microsoft's open-source, cross-platform runtime. Install the **SDK** (not just the runtime) from [dot.net](https://dot.net), or with a package manager:

```bash
brew install --cask dotnet-sdk      # macOS
winget install Microsoft.DotNet.SDK.10   # Windows
dotnet --version                    # the SDK version, e.g. 10.0.100
dotnet --list-sdks                  # every SDK installed side by side
```

The SDK contains the C# compiler (Roslyn), the build system (MSBuild), the package manager client (NuGet) and the runtime. An editor with C# support helps a lot: Visual Studio, JetBrains Rider, or VS Code with the **C# Dev Kit** extension.

#### Your first project

```bash
dotnet new console -o Hello
cd Hello
dotnet run
```

The template created this layout:

```text
Hello/
├── Hello.csproj     # the project file: target framework, settings, package references
├── Program.cs       # the code
└── obj/             # build intermediates (bin/ appears after the first build)
```

```xml
<!-- Hello.csproj -->
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net10.0</TargetFramework>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
  </PropertyGroup>
</Project>
```

```csharp
// Program.cs
Console.WriteLine("Hello, World!");
```

- That one line is a whole program. It uses **top-level statements**: the compiler wraps them in a hidden `Main` method for you. Only one file in a project may have them.
- `ImplicitUsings` imports common namespaces (`System`, `System.IO`, `System.Linq`, `System.Collections.Generic`, …) so you don't write `using System;` at the top of every file.
- `Nullable` turns on **nullable reference types**, the compiler's null checking (lesson 08). Leave it on.
- `TargetFramework` picks the .NET version your code runs on. `net10.0` is the current long-term-support release.

The longer form you'll see in older code and books is equivalent:

```csharp
namespace Hello;

class Program
{
    static void Main(string[] args)
    {
        Console.WriteLine("Hello, World!");
    }
}
```

> [!NOTE]
> Since .NET 10 you can also run a single file without a project: `dotnet run app.cs`. Directives at the top of the file (`#:package Humanizer@2.14.1`) add packages. It's handy for scripts and experiments; real programs still use a `.csproj`.

#### The commands you'll use every day

| Command | What it does |
|---|---|
| `dotnet new console -o Name` | Create a project from a template (`dotnet new list` shows them all) |
| `dotnet run` | Build (Debug) and run |
| `dotnet build` | Build only; output goes to `bin/Debug/net10.0/` |
| `dotnet watch` | Rebuild and rerun whenever a file changes, with hot reload |
| `dotnet test` | Build and run the tests |
| `dotnet add package Serilog` | Add a NuGet package reference to the project file |
| `dotnet format` | Apply the code style from `.editorconfig` |
| `dotnet publish -c Release` | Produce a deployable build |

#### Reading input and writing output

```csharp
Console.Write("What's your name? ");
string? name = Console.ReadLine();          // null at end of input, hence string?
Console.WriteLine($"Hello, {name}!");      // an interpolated string
Console.WriteLine("{0} + {1} = {2}", 2, 3, 2 + 3);   // composite formatting
Console.Error.WriteLine("this goes to standard error");
```

`args` holds the command-line arguments even with top-level statements: `dotnet run -- one two` gives `args = ["one", "two"]`.

#### Try it

1. Create a project called `Greeter` that asks for a name and a birth year and prints the age the person turns this year (`DateTime.Now.Year`).
2. Run `dotnet build` and find the `.dll` it produced. Run it directly with `dotnet bin/Debug/net10.0/Greeter.dll`.
3. Misspell `Console` as `Consle` and read the error code and message.

#### Recap

- The .NET SDK installs the compiler, MSBuild, NuGet and the runtime; `dotnet` is the one command for all of them.
- A `.csproj` sets the target framework and project options; `Program.cs` holds top-level statements.
- Implicit usings and nullable reference types are on in new projects.
- `dotnet run`, `dotnet watch` and `dotnet test` are the everyday loop.

<a id="lesson-02"></a>
### Lesson 02 — Variables, types and inference

**Goal:** declare variables and constants, know the built-in types, and convert between them safely.

#### Declaring variables

```csharp
int count = 10;            // explicit type
var ratio = 0.5;           // inferred: double
var name = "Ada";          // inferred: string
const int MaxPlayers = 4;  // compile-time constant

count = 11;                // variables are mutable
// ratio = "half";          // error CS0029: cannot convert string to double
```

`var` is not dynamic typing: the compiler fixes the type from the initializer and it never changes. Use `var` when the type is obvious from the right-hand side (`var list = new List<int>();`) and write the type when it adds information.

C# variables are mutable by default. To get immutability you use `const` (compile-time values), `readonly` fields, `init`-only properties and immutable types such as records, which you'll meet in later lessons.

#### The built-in types

| Kind | Types | Literals |
|---|---|---|
| Signed integers | `sbyte` `short` `int` `long` `nint` | `42`, `1_000_000`, `0xFF`, `0b1010`, `42L` |
| Unsigned integers | `byte` `ushort` `uint` `ulong` `nuint` | `42u`, `42UL` |
| Floating point | `float` (32-bit) `double` (64-bit) | `1.5f`, `1.5`, `1e-3` |
| Decimal | `decimal` (128-bit, base 10) | `19.99m` |
| Boolean | `bool` | `true`, `false` |
| Character | `char` (one UTF-16 code unit) | `'a'`, `'\n'`, `'\u00e9'` |
| Text | `string` | `"hi"`, `@"C:\path"`, `"""raw"""` |
| Anything | `object` | every type converts to it |

- `int` is 32-bit and the default for integer literals; `double` is the default for literals with a decimal point.
- Use `decimal` for money: `0.1m + 0.2m == 0.3m` is true, while `0.1 + 0.2 == 0.3` is false for `double`.
- Each keyword is an alias for a .NET type: `int` is `System.Int32`, `string` is `System.String`. They are identical.

#### Conversions

```csharp
int i = 42;
long l = i;                 // implicit: widening can't lose information
double d = i;               // implicit
int back = (int)3.99;       // explicit cast: truncates to 3
int wide = 300;
byte small = (byte)wide;    // wraps to 44 in the default unchecked context
                            // ((byte)300 with a constant is a compile error, CS0221)

int parsed = int.Parse("123");               // throws FormatException on bad input
if (int.TryParse("12x", out int value))      // the safe way: returns false instead
    Console.WriteLine(value);
else
    Console.WriteLine("not a number");

checked
{
    int big = int.MaxValue;
    // big++;                 // OverflowException inside `checked`
}
```

Implicit conversions are allowed only when no information can be lost. Everything else needs a cast, a `Parse`/`TryParse`, or `Convert.ToInt32(...)`.

#### Default values and `default`

Every type has a default value: `0` for numbers, `false` for `bool`, `'\0'` for `char`, and `null` for reference types. `default` gives it to you explicitly:

```csharp
int zero = default;          // 0
string? nothing = default;   // null
```

Local variables must be assigned before they're read (error CS0165); fields and array elements start at their default.

#### Naming conventions

- `PascalCase` for types, methods, properties, constants and public fields: `PlayerScore`, `MaxPlayers`.
- `camelCase` for locals and parameters: `playerName`.
- `_camelCase` for private fields: `_health`.
- Interfaces start with `I`: `IComparable`.

#### Try it

1. Print `int.MaxValue + 1` in an `unchecked` and then a `checked` block. What happens in each?
2. Add `0.1` and `0.2` as `double`, `float` and `decimal`, and print each result with `:R` or `ToString("G17")`.
3. Read a line from the console and print double its value, using `TryParse` so that bad input prints a friendly message.

#### Recap

- `var` infers a fixed type at compile time; it is not dynamic.
- `int`, `double`, `bool`, `char` and `string` cover most code; use `decimal` for money.
- Implicit conversions only widen; narrowing needs a cast, and parsing text needs `Parse` or `TryParse`.
- Every type has a `default`; locals must be assigned before use.

<a id="lesson-03"></a>
### Lesson 03 — Strings and formatting

**Goal:** build, format, search and compare strings, and know why strings are immutable.

#### String literals

```csharp
string plain = "Line one\nLine two";        // escapes: \n \t \" \\ \u00e9
string verbatim = @"C:\Users\ada\notes.txt"; // no escapes; "" for a quote
string raw = """
    {
      "name": "Ada",
      "quote": "no escaping needed"
    }
    """;                                      // raw string: the closing quotes' indentation is removed
```

Raw string literals (three or more quotes) are the easiest way to embed JSON, SQL or regular expressions.

#### Interpolation and format specifiers

```csharp
var name = "Ada";
var price = 1234.5m;
var when = new DateTime(2026, 12, 8);

Console.WriteLine($"{name} paid {price:C2} on {when:yyyy-MM-dd}");
Console.WriteLine($"|{name,10}|{name,-10}|");    // right- and left-aligned in 10 characters
Console.WriteLine($"{0.256:P1}");                // 25.6% (en-US)
Console.WriteLine($"{255:X4}");                  // 00FF
Console.WriteLine($"{Math.PI:F3}");              // 3.142
Console.WriteLine($"{{braces}} {name}");         // {braces} Ada
var json = $$"""{"name": "{{name}}"}""";        // $$ means interpolation uses {{ }}
```

Formats such as `C2`, `P1` and dates follow the current culture; the outputs shown in this course are for en-US (in tr-TR, `P1` prints `%25,6` and `C2` prints `₺1.234,50`). For files and protocols, format with the invariant culture: `price.ToString(CultureInfo.InvariantCulture)`.

#### Common operations

```csharp
var s = "  Hello, World  ";
s.Trim();                          // "Hello, World"
s.ToUpperInvariant();              // "  HELLO, WORLD  "
s.Contains("World");               // true
s.StartsWith("  He");              // true
s.IndexOf(',');                    // 7
s.Replace("World", "C#");          // "  Hello, C#  "
s.Trim().Split(", ");              // ["Hello", "World"]
string.Join("-", ["a", "b", "c"]);  // "a-b-c"
s.Trim()[0];                       // 'H'
s.Trim()[^1];                      // 'd': ^1 is the last element
s.Trim()[0..5];                    // "Hello": a range
string.IsNullOrWhiteSpace(s);      // false
```

#### Strings are immutable

Every method above returns a **new** string; the original is unchanged. That makes strings safe to share between threads and use as dictionary keys, but building a string in a loop with `+=` copies everything each time. Use `StringBuilder` instead:

```csharp
using System.Text;

var sb = new StringBuilder();
for (int i = 0; i < 5; i++)
    sb.Append(i).Append(',');
sb.Length--;                        // remove the last comma
Console.WriteLine(sb.ToString());   // 0,1,2,3,4
```

#### Comparing strings

```csharp
"apple" == "apple";                                              // true: compares contents
string.Equals("Apple", "apple", StringComparison.OrdinalIgnoreCase);   // true
string.Compare("a", "B", StringComparison.Ordinal);              // > 0: 'a' (97) > 'B' (66)
```

`==` on strings compares characters, not references. When comparing identifiers, file names or keys, always pass `StringComparison.Ordinal` or `OrdinalIgnoreCase`: culture-aware comparison is slower and gives surprising results in some languages (the Turkish dotted and dotless "i" is the classic example).

#### Characters and Unicode

A `char` is one UTF-16 code unit, so some characters (most emoji) take two. `"👍".Length` is `2`. To count what a user sees as characters, use `StringInfo.LengthInTextElements` or enumerate `Rune`s with `s.EnumerateRunes()`.

#### Try it

1. Write a method that turns `"hello world from c#"` into `"Hello World From C#"`.
2. Print a table of the numbers 1 to 10 with their squares and square roots, columns right-aligned, square roots with 3 decimals.
3. Time building a 100 000-item comma-separated string with `+=` and with `StringBuilder` (`Stopwatch.StartNew()`).

#### Recap

- Interpolated strings (`$"..."`) with format specifiers (`:F2`, `:C`, `,10`) cover most formatting.
- Raw string literals (`"""`) embed text without escaping.
- Strings are immutable; build them in loops with `StringBuilder`.
- Compare with an explicit `StringComparison`; `==` compares contents.
- Indexes (`^1`) and ranges (`0..5`) work on strings, arrays and spans.

<a id="lesson-04"></a>
### Lesson 04 — Control flow and methods

**Goal:** write branches and loops, and declare methods with parameters, return values and overloads.

#### Branches

```csharp
int temperature = 23;

if (temperature > 30)
    Console.WriteLine("hot");
else if (temperature > 15)
    Console.WriteLine("mild");
else
    Console.WriteLine("cold");

string label = temperature > 20 ? "warm" : "cool";   // conditional expression

string season = DateTime.Now.Month switch            // switch expression (more in lesson 13)
{
    12 or 1 or 2 => "winter",
    >= 3 and <= 5 => "spring",
    >= 6 and <= 8 => "summer",
    _ => "autumn",
};
```

Conditions must be `bool`: `if (count)` is an error, unlike in C. The classic `switch` statement also exists; each section must end with `break`, `return` or `throw` (no accidental fall-through).

#### Loops

```csharp
for (int i = 0; i < 3; i++) Console.Write(i);          // 012

int n = 3;
while (n > 0) n--;

do { n++; } while (n < 3);                              // body runs at least once

foreach (var fruit in new[] { "apple", "pear" })
    Console.WriteLine(fruit);

foreach (var (index, fruit) in new[] { "apple", "pear" }.Index())   // .NET 9+: index and item
    Console.WriteLine($"{index}: {fruit}");
```

`break` leaves a loop and `continue` skips to the next iteration. In C# 15 they can name an outer loop's label (`break outer;`); before that, use a flag or move the loops into a method and `return`.

#### Methods

```csharp
static int Add(int a, int b) => a + b;                 // expression-bodied

static double Average(params int[] values)             // any number of arguments
{
    if (values.Length == 0) return 0;
    return values.Sum() / (double)values.Length;
}

static string Greet(string name, string greeting = "Hello")   // optional parameter
    => $"{greeting}, {name}!";

Console.WriteLine(Add(2, 3));                  // 5
Console.WriteLine(Average(1, 2, 3, 4));        // 2.5
Console.WriteLine(Greet("Ada"));               // Hello, Ada!
Console.WriteLine(Greet(greeting: "Hi", name: "Bob"));   // named arguments, any order
```

In a top-level program, methods declared after the statements are **local functions** of the hidden `Main`. In a class they are **methods** (lesson 05). On a local function, `static` means it can't capture variables or `this` from the enclosing method.

**Overloading**: several methods can share a name if their parameter lists differ. The compiler picks the best match at compile time.

```csharp
Console.WriteLine(Describer.Describe(1));      // int 1
Console.WriteLine(Describer.Describe(1.0));    // double 1

static class Describer      // overloads need a class: local functions can't be overloaded
{
    public static string Describe(int x) => $"int {x}";
    public static string Describe(double x) => $"double {x}";
}
```

#### `ref`, `out` and `in` parameters

Arguments are passed **by value**: the method gets a copy of the variable (for a reference type, a copy of the reference). Modifiers pass the variable itself:

```csharp
static void Double(ref int x) => x *= 2;            // read and write the caller's variable
static bool TryHalve(int x, out int half)           // must assign before returning
{
    half = x / 2;
    return x % 2 == 0;
}

int value = 5;
Double(ref value);                                  // value is 10
if (TryHalve(value, out var h)) Console.WriteLine(h);   // 5
```

`out` is how the `TryParse` family returns two results. For several return values in your own code, a **tuple** is usually nicer:

```csharp
static (int Min, int Max) Range(int[] xs) => (xs.Min(), xs.Max());

var (min, max) = Range([3, 1, 4, 1, 5]);
Console.WriteLine($"{min}..{max}");   // 1..5
```

#### Try it

1. Write `FizzBuzz` for 1 to 30 with a switch expression on `(i % 3, i % 5)`.
2. Write `static bool TryDivide(int a, int b, out int result)` that returns false instead of throwing when `b` is 0.
3. Write a method that returns the word count, longest word and average word length of a sentence as a named tuple.

#### Recap

- Conditions must be `bool`; switch expressions map values to results concisely.
- `for`, `while`, `do` and `foreach` loop; `break` and `continue` control them.
- Methods support optional, named and `params` parameters, and overloading.
- `ref` and `out` pass the variable itself; tuples return several values.

## Part II — Types and objects

<a id="lesson-05"></a>
### Lesson 05 — Classes, objects and properties

**Goal:** define classes with fields, properties, constructors and methods, and control access to them.

#### A first class

```csharp
var account = new BankAccount("Ada", 100);
account.Deposit(50);
Console.WriteLine(account);           // Ada: $150.00

public class BankAccount
{
    private decimal _balance;                       // field: state, private by convention

    public string Owner { get; }                    // read-only property, set in the constructor
    public decimal Balance => _balance;             // computed property
    public List<string> History { get; } = [];      // property with an initializer

    public BankAccount(string owner, decimal opening = 0)   // constructor
    {
        Owner = owner;
        Deposit(opening);
    }

    public void Deposit(decimal amount)
    {
        if (amount < 0) throw new ArgumentOutOfRangeException(nameof(amount));
        _balance += amount;
        History.Add($"+{amount}");
    }

    public override string ToString() => $"{Owner}: {Balance:C}";
}
```

Classes are **reference types**: `new` allocates an object on the managed heap and the variable holds a reference to it. Two variables can refer to the same object; the garbage collector frees it once nothing refers to it.

#### Access modifiers

| Modifier | Visible to |
|---|---|
| `public` | everyone |
| `private` | the containing type only (the default for members) |
| `protected` | the type and its subclasses |
| `internal` | the same assembly (project); the default for top-level types |
| `protected internal`, `private protected` | combinations of the above |
| `file` | the same source file only (types) |

Keep fields private and expose properties. That way you can add validation or change the representation later without breaking callers.

#### Properties

A property looks like a field to callers but is a pair of methods (`get` and `set`):

```csharp
var p = new Player { Id = "p1", Name = "Ada", Health = 150 };   // object initializer
Console.WriteLine(p.Health);    // 100
// p.Id = "p2";                  // error CS8852: init-only

public class Player
{
    public string Name { get; set; } = "";                 // auto-property
    public int Level { get; private set; } = 1;            // public read, private write
    public DateTime Created { get; init; } = DateTime.UtcNow;   // settable only during initialization
    public required string Id { get; init; }               // must be set by the caller

    public int Health
    {
        get;
        set => field = Math.Clamp(value, 0, 100);          // C# 14: `field` is the backing field
    }
}
```

`init` and `required` give you objects that are set once at creation and immutable afterwards, without long constructors. The `field` keyword (C# 14) lets you add logic to one accessor without declaring a backing field yourself.

#### Constructors

```csharp
public class Point(int x, int y)        // primary constructor: parameters in scope in the whole class
{
    public int X { get; } = x;
    public int Y { get; } = y;
    public Point() : this(0, 0) { }     // other constructors must chain to the primary one
    public double Length => Math.Sqrt(X * X + Y * Y);
}
```

Without a constructor, the compiler supplies a parameterless one. `static` members belong to the type rather than to an instance, and a `static` constructor runs once before the type is first used.

#### `this`, `static` and constants

```csharp
public class Counter
{
    public static int Instances { get; private set; }    // shared by all Counters
    public const int Max = 10;                            // implicitly static
    private readonly int _step;                           // assigned only in a constructor

    public Counter(int step) { _step = step; Instances++; }
}
```

#### Try it

1. Write a `Temperature` class with a `Celsius` property and a computed `Fahrenheit` property, rejecting values below absolute zero.
2. Give `BankAccount` a `Withdraw` method that throws `InvalidOperationException` when the balance is too low.
3. Make a `Book` class with `required` `Title` and `Author` properties and an optional `Year`. Create one with an object initializer, then try leaving out `Title`.

#### Recap

- Classes are reference types allocated with `new`; the garbage collector frees them.
- Fields hold state and should be private; properties expose it with `get`, `set` and `init`.
- `required` and `init` make set-once objects; `field` adds logic to an auto-property.
- Primary constructors put constructor parameters in scope for the whole type.

<a id="lesson-06"></a>
### Lesson 06 — Structs, records and value semantics

**Goal:** know the difference between value types and reference types, and choose between class, struct, record and record struct.

#### Value types and reference types

```csharp
var a = new PointS { X = 1 };
var b = a;          // copies the whole struct
b.X = 99;
Console.WriteLine(a.X);   // 1

var c = new PointC { X = 1 };
var d = c;          // copies the reference: both point to one object
d.X = 99;
Console.WriteLine(c.X);   // 99

struct PointS { public int X; public int Y; }
class PointC { public int X; public int Y; }
```

| | Value types (`struct`, `enum`, numbers, `bool`) | Reference types (`class`, `string`, arrays, delegates) |
|---|---|---|
| Variable holds | the data itself | a reference to an object on the heap |
| Assignment | copies the data | copies the reference |
| Default | all fields zero | `null` |
| `==` by default | not defined for custom structs (use `Equals`) | reference equality |
| Inheritance | none (can implement interfaces) | single inheritance |

Value types live **inline**: in a local variable (usually on the stack), inside an array, or inside the object that contains them. That avoids a heap allocation per value, which is why `int`, `DateTime` and `Vector3` are structs.

#### Writing good structs

```csharp
public readonly struct Money(decimal amount, string currency)
{
    public decimal Amount { get; } = amount;
    public string Currency { get; } = currency;
    public Money Add(Money other) =>
        other.Currency == Currency ? new(Amount + other.Amount, Currency)
                                   : throw new InvalidOperationException("currency mismatch");
}
```

Make structs **small** (a few fields), **immutable** (`readonly struct`) and use them for values that have no identity. Mutable structs surprise people because you so often change a copy instead of the original.

#### Records

A **record** is a type whose equality is based on its values, with a concise syntax:

```csharp
var p1 = new Person("Ada", 36);
var p2 = new Person("Ada", 36);
Console.WriteLine(p1 == p2);          // True: compares Name and Age
Console.WriteLine(p1);                // Person { Name = Ada, Age = 36 }

var older = p1 with { Age = 37 };     // non-destructive mutation: a copy with changes
var (name, age) = older;              // deconstruction

public record Person(string Name, int Age);       // a class with value equality
```

The positional syntax generates `init`-only properties, a constructor, `Equals`/`GetHashCode`, `ToString`, `Deconstruct` and copy support for `with`. You can add members like in any class.

| Declaration | Kind | Equality |
|---|---|---|
| `class` | reference | reference identity |
| `record` (= `record class`) | reference | value (all fields) |
| `struct` | value | field by field via reflection (slow), so override it |
| `record struct` / `readonly record struct` | value | value, generated and fast |

#### Enums

```csharp
var p = Permissions.Read | Permissions.Write;
Console.WriteLine(p.HasFlag(Permissions.Write));   // True
Console.WriteLine(p);                              // Read, Write
Enum.TryParse<Direction>("South", out var dir);

enum Direction { North, East, South, West }         // backed by int: 0, 1, 2, 3

[Flags]
enum Permissions { None = 0, Read = 1, Write = 2, Execute = 4 }
```

An enum is a named integer. Any integer can be cast to it, including values that aren't declared, so validate input with `Enum.IsDefined`.

#### Boxing

Converting a value type to `object` or an interface **boxes** it: the value is copied into a new heap object.

```csharp
int n = 42;
object o = n;        // box: allocation
int m = (int)o;      // unbox: type check + copy
```

It's correct, just not free. Generics (lesson 10) avoid boxing, which is why `List<int>` replaced the old `ArrayList`.

#### Try it

1. Write `record Book(string Title, string Author, int Year)`. Put two equal books in a `HashSet<Book>` and check its `Count`.
2. Make a mutable struct, put it in a `List<T>`, and try `list[0].X = 5`. Read the error, then explain why it exists.
3. Define a `[Flags]` enum for the days of the week and write a method that prints the weekend days in a value.

#### Recap

- Value types copy their data; reference types copy a reference to shared data.
- Structs should be small and immutable; use them for values without identity.
- Records give value equality, `ToString`, deconstruction and `with` for free.
- Enums are named integers; `[Flags]` enums combine with `|`.
- Treating a value type as `object` or an interface boxes it.

<a id="lesson-07"></a>
### Lesson 07 — Inheritance, interfaces and polymorphism

**Goal:** model "is a" and "can do" relationships with base classes and interfaces, and override behaviour safely.

#### Inheritance

```csharp
Shape[] shapes = [new Circle(1), new Square(2)];
foreach (var s in shapes)
    Console.WriteLine(s.Describe());     // the override for the runtime type runs

public abstract class Shape
{
    public abstract double Area { get; }                 // must be overridden
    public virtual string Describe() => $"{GetType().Name} with area {Area:F2}";   // may be
}

public class Circle(double radius) : Shape
{
    public double Radius { get; } = radius;
    public override double Area => Math.PI * Radius * Radius;
}

public sealed class Square(double side) : Shape           // sealed: no further subclasses
{
    public override double Area => side * side;
    public override string Describe() => "A square! " + base.Describe();
}
```

- A class has **one** base class. Every type ultimately derives from `object`.
- Methods are **non-virtual by default**. Only `virtual`, `abstract` or `override` members can be overridden, and an override must say `override`.
- `abstract` classes can't be instantiated; `sealed` classes can't be inherited from.
- `new` on a member **hides** the base member instead of overriding it, which is almost always a mistake (warning CS0108 tells you).

#### Interfaces

An interface is a contract: a set of members a type promises to provide.

```csharp
IDamageable target = new Crate();
target.TakeDamage(15);
Console.WriteLine(target.IsDead);        // True

public interface IDamageable
{
    int Health { get; }
    void TakeDamage(int amount);
    bool IsDead => Health <= 0;           // default implementation
}

public class Crate : IDamageable
{
    public int Health { get; private set; } = 10;
    public void TakeDamage(int amount) => Health -= amount;
}
```

A class can implement **many** interfaces. Prefer interfaces for abilities ("can be damaged", "can be saved") and use base classes only to share real implementation between closely related types.

#### Polymorphism and type checks

```csharp
object thing = new Circle(2);

if (thing is Circle c)                       // type pattern: test and cast
    Console.WriteLine(c.Radius);

var shape = thing as Shape;                  // null if it isn't a Shape
var circle = (Circle)thing;                  // InvalidCastException if it isn't
```

Prefer virtual methods to chains of `is` checks: adding a new shape then means adding a class, not editing every `if`. (Pattern matching on closed sets of types, lesson 13, is the exception.)

#### `object` members everyone has

| Member | Override when |
|---|---|
| `ToString()` | you want readable output (records do it for you) |
| `Equals(object)` and `GetHashCode()` | the type has value equality; always override both together |
| `GetType()` | never; it returns the runtime type |

#### Composition over inheritance

Deep hierarchies (`Entity → Character → Enemy → FlyingEnemy → Boss`) become rigid: a flying player can't reuse `FlyingEnemy`. Composing objects from small parts that implement interfaces is usually more flexible:

```csharp
public class Enemy(IMovement movement, IWeapon weapon)
{
    public void Tick() { movement.Move(); weapon.TryFire(); }
}
```

This is the same idea game engines use with components.

#### Try it

1. Add a `Triangle` to the shape hierarchy and a method that returns the shape with the largest area.
2. Write an `ISaveable` interface with `string Save()` and implement it in two unrelated classes. Save a mixed list of them.
3. Mark `Describe` as non-virtual, use `new` in `Square`, and see which version runs through a `Shape` variable.

#### Recap

- One base class, many interfaces; everything derives from `object`.
- Members are non-virtual unless marked `virtual` or `abstract`; overrides say `override`.
- `abstract` prevents instantiation, `sealed` prevents inheritance.
- `is` with a pattern tests and casts at once; `as` returns null on failure.
- Prefer small interfaces and composition to deep hierarchies.

<a id="lesson-08"></a>
### Lesson 08 — Null safety

**Goal:** use nullable reference types and the null operators to keep `NullReferenceException` out of your code.

#### The problem

Any reference variable can hold `null`, and calling a member on it throws `NullReferenceException` at runtime. Tony Hoare called null references his "billion-dollar mistake". C# can't remove `null` without breaking old code, so it added static analysis instead.

#### Nullable reference types

With `<Nullable>enable</Nullable>` (the default in new projects), the compiler tracks which references may be null:

```csharp
string name = "Ada";      // non-nullable: should never be null
string? nickname = null;  // nullable: may be null

Console.WriteLine(name.Length);
// Console.WriteLine(nickname.Length);   // warning CS8602: dereference of a possibly null reference

if (nickname is not null)
    Console.WriteLine(nickname.Length);  // fine: the compiler knows it isn't null here

// name = null;                          // warning CS8600
```

These are **warnings**, not errors, and they don't change the compiled code: a `string?` and a `string` are the same type at runtime. Treat the warnings as errors (`<WarningsAsErrors>nullable</WarningsAsErrors>`) to make them stick.

For value types, `int?` is different: it's `Nullable<int>`, a real struct with `HasValue` and `Value`.

```csharp
int? maybe = null;
int definitely = maybe ?? 0;
if (maybe.HasValue) Console.WriteLine(maybe.Value);
```

#### The null operators

```csharp
string? input = Console.ReadLine();

int? length = input?.Length;               // null-conditional: null if input is null
string text = input ?? "(nothing)";        // null-coalescing: fallback value
input ??= "default";                       // assign only if null
char? first = input?[0];                   // also works with indexers

customer?.Address = newAddress;            // C# 14: null-conditional assignment

string sure = input!;                      // null-forgiving: "trust me", silences the warning
```

Use `!` sparingly: it suppresses the warning but doesn't check anything, so a wrong `!` is a `NullReferenceException` waiting to happen.

#### Guard clauses

Public methods should reject null arguments early, with a clear message:

```csharp
public void Register(string email)
{
    ArgumentNullException.ThrowIfNull(email);
    ArgumentException.ThrowIfNullOrWhiteSpace(email);
    // email is known to be non-null and non-blank from here on
}
```

#### Designing without null

- Return an empty collection, not `null`, when there are no results.
- For "maybe a value", return `T?` and make callers handle it, or use the `TryGet(out T value)` pattern.
- Initialize properties (`= ""`, `= []`) or mark them `required`.
- Attributes like `[NotNullWhen(true)]` tell the compiler about your own `Try` methods:

```csharp
using System.Diagnostics.CodeAnalysis;

static bool TryFind(string key, [NotNullWhen(true)] out string? value)
{
    value = key == "a" ? "apple" : null;
    return value is not null;
}

if (TryFind("a", out var v))
    Console.WriteLine(v.Length);   // no warning: v is non-null when TryFind returns true
```

#### Try it

1. Turn off nullable in a project (`<Nullable>disable</Nullable>`), write code that throws `NullReferenceException`, then turn it on and read the warning that would have caught it.
2. Write `string Initials(string? first, string? last)` using `?.`, `??` and indexers, returning `"?"` for missing parts.
3. Write a `TryGetUser(int id, out User? user)` method with `[NotNullWhen(true)]` and check that callers get no warnings.

#### Recap

- `string?` may be null, `string` shouldn't be; the compiler warns when you mix them up.
- The analysis is compile-time only; `int?` is a real `Nullable<int>` at runtime.
- `?.`, `??`, `??=` and C# 14's `?.` assignment handle null concisely; `!` silences without checking.
- Validate arguments with `ArgumentNullException.ThrowIfNull`, and prefer empty collections to null.

## Part III — Working with data

<a id="lesson-09"></a>
### Lesson 09 — Collections

**Goal:** choose the right collection for a job and use arrays, lists, dictionaries and sets fluently.

#### Arrays

```csharp
int[] scores = [90, 85, 72];          // collection expression
var zeros = new int[5];               // five zeros; the length is fixed
int[,] grid = new int[3, 3];          // rectangular 2D array
grid[1, 2] = 7;
int[][] jagged = [[1], [2, 3]];       // array of arrays

Console.WriteLine(scores.Length);     // 3
Array.Sort(scores);                   // in place: 72, 85, 90
Console.WriteLine(scores[^1]);        // 90
int[] firstTwo = scores[..2];         // a copy of a range
```

Arrays have a fixed length. Indexing outside the bounds throws `IndexOutOfRangeException`; C# always checks.

#### `List<T>`

```csharp
var names = new List<string> { "Ada", "Grace" };
List<string> more = ["Linus", "Barbara"];    // collection expression
names.Add("Alan");
names.AddRange(more);
names.Insert(0, "Ken");
names.Remove("Grace");                 // first match; returns bool
names.RemoveAt(0);
bool hasAda = names.Contains("Ada");
int index = names.IndexOf("Linus");
names.Sort();
names.Sort((a, b) => a.Length.CompareTo(b.Length));
Console.WriteLine(string.Join(", ", names));
```

`List<T>` is a growable array: indexing is O(1), `Add` is amortised O(1), and inserting or removing at the front is O(n). It's the default collection.

#### `Dictionary<TKey, TValue>`

```csharp
var ages = new Dictionary<string, int>
{
    ["Ada"] = 36,
    ["Grace"] = 85,
};
ages["Alan"] = 41;                     // add or replace
ages.Add("Ada", 37);                   // throws: key already exists
ages.TryAdd("Ada", 37);                // returns false instead

if (ages.TryGetValue("Grace", out int age))
    Console.WriteLine(age);
// ages["Nobody"]                      // KeyNotFoundException

foreach (var (name, a) in ages)        // KeyValuePair deconstructs
    Console.WriteLine($"{name}: {a}");

ages.Remove("Alan");
var counts = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);   // case-insensitive keys
```

Lookups are O(1) on average. Keys need a good `GetHashCode` and `Equals`, which records, strings and numbers already have.

#### Sets, queues and stacks

```csharp
var seen = new HashSet<int> { 1, 2, 3 };
seen.Add(2);                           // false: already there
seen.IntersectWith([2, 3, 4]);         // {2, 3}

var queue = new Queue<string>();       // first in, first out
queue.Enqueue("a"); queue.Enqueue("b");
Console.WriteLine(queue.Dequeue());    // a

var stack = new Stack<int>();          // last in, first out
stack.Push(1); stack.Push(2);
Console.WriteLine(stack.Pop());        // 2

var pq = new PriorityQueue<string, int>();   // smallest priority first
pq.Enqueue("low", 5); pq.Enqueue("urgent", 1);
Console.WriteLine(pq.Dequeue());       // urgent
```

| Need | Use |
|---|---|
| Ordered items, index access | `List<T>` or `T[]` |
| Look up by key | `Dictionary<K, V>` |
| Unique items, fast membership | `HashSet<T>` |
| Sorted by key | `SortedDictionary<K, V>`, `SortedSet<T>` |
| FIFO / LIFO / by priority | `Queue<T>`, `Stack<T>`, `PriorityQueue<T, P>` |
| Thread-safe | `ConcurrentDictionary<K, V>`, `ConcurrentQueue<T>` |
| Never changes after creation | `FrozenDictionary`, `ImmutableArray<T>` |

#### Interfaces: expose the least you need

Methods should accept and return the most general interface that works: `IEnumerable<T>` (can be iterated), `IReadOnlyList<T>` (indexable, read-only), `IReadOnlyDictionary<K, V>`, `ICollection<T>` (can add and remove).

```csharp
public IReadOnlyList<string> Names => _names;   // callers can read but not modify
```

#### Modifying while iterating

```csharp
foreach (var n in names)
    if (n.StartsWith('A')) names.Remove(n);   // InvalidOperationException: collection was modified

names.RemoveAll(n => n.StartsWith('A'));     // do this instead
```

#### Try it

1. Count how often each word appears in a paragraph with a `Dictionary<string, int>` (case-insensitive), then print the top five.
2. Use a `Queue<(int, int)>` to do a breadth-first search on a small grid of open and blocked cells.
3. Find the numbers that appear in both of two arrays using `HashSet<int>`.

#### Recap

- Arrays are fixed-size; `List<T>` is the default growable list.
- `Dictionary` looks up by key in O(1); `HashSet` tests membership in O(1).
- `Queue`, `Stack` and `PriorityQueue` cover FIFO, LIFO and priority order.
- Accept and return interfaces like `IEnumerable<T>` and `IReadOnlyList<T>`.
- Don't modify a collection while iterating it with `foreach`.

<a id="lesson-10"></a>
### Lesson 10 — Generics

**Goal:** write generic types and methods, and constrain their type parameters.

#### Why generics

Without generics, a reusable container would store `object`, losing type safety and boxing every value type. Generics let you write the code once with a **type parameter** that callers fill in:

```csharp
var number = new Box<int>(21);
var text = number.Map(n => $"Answer: {n * 2}");   // Box<string>
Console.WriteLine(text.Value);

public class Box<T>(T value)
{
    public T Value { get; } = value;
    public Box<TResult> Map<TResult>(Func<T, TResult> f) => new(f(Value));
}
```

.NET generics are **reified**: `List<int>` and `List<string>` are distinct types at runtime, `typeof(T)` works, and for value types the JIT compiles specialised code, so `List<int>` stores real `int`s with no boxing.

#### Generic methods and inference

```csharp
static T Largest<T>(IEnumerable<T> items) where T : IComparable<T>
{
    using var e = items.GetEnumerator();
    if (!e.MoveNext()) throw new InvalidOperationException("empty");
    T best = e.Current;
    while (e.MoveNext())
        if (e.Current.CompareTo(best) > 0) best = e.Current;
    return best;
}

Console.WriteLine(Largest([3, 9, 2]));          // 9: T inferred as int
Console.WriteLine(Largest(["b", "c", "a"]));    // c
```

#### Constraints

| Constraint | Meaning |
|---|---|
| `where T : class` / `class?` | reference type |
| `where T : struct` | non-nullable value type |
| `where T : notnull` | any non-nullable type |
| `where T : unmanaged` | value type with no references (can use pointers) |
| `where T : new()` | has a public parameterless constructor |
| `where T : SomeBase` | derives from `SomeBase` |
| `where T : IInterface` | implements the interface |
| `where T : allows ref struct` | may be a `ref struct` like `Span<T>` (C# 13) |

Constraints are what let the method body call members on `T`: without `IComparable<T>`, `CompareTo` wouldn't compile.

#### Generic math

Interfaces can declare `static abstract` members, which lets you write arithmetic once for every numeric type:

```csharp
using System.Numerics;

static T Sum<T>(IEnumerable<T> values) where T : INumber<T>
{
    T total = T.Zero;
    foreach (var v in values) total += v;
    return total;
}

Console.WriteLine(Sum([1, 2, 3]));          // 6
Console.WriteLine(Sum([1.5, 2.5]));         // 4
Console.WriteLine(Sum([1.1m, 2.2m]));       // 3.3
```

#### Variance

```csharp
IEnumerable<string> strings = ["a", "b"];
IEnumerable<object> objects = strings;      // OK: IEnumerable<out T> is covariant

Action<object> printAny = o => Console.WriteLine(o);
Action<string> printString = printAny;      // OK: Action<in T> is contravariant

// List<object> list = new List<string>();  // error: List<T> is invariant
```

`out T` means the interface only hands out `T`s, so a sequence of strings can safely be read as a sequence of objects. `in T` means it only takes `T`s in. `List<T>` does both, so it is invariant: otherwise you could add an `int` to a list of strings through the `List<object>` view.

#### Try it

1. Write a generic `Pair<TFirst, TSecond>` record with a `Swap()` method that returns `Pair<TSecond, TFirst>`.
2. Write `static T Clamp<T>(T value, T min, T max) where T : IComparable<T>` and use it with `int`, `double` and `DateTime`.
3. Write a generic `Cache<TKey, TValue>` class with `GetOrAdd(TKey key, Func<TKey, TValue> create)`. Which constraint does `TKey` need for a dictionary?

#### Recap

- Generics give type-safe reuse without boxing; .NET keeps the type arguments at runtime.
- Type arguments are usually inferred for methods.
- Constraints (`where T : ...`) say what `T` can do, so the body can use it.
- Static abstract interface members enable generic math via `INumber<T>`.
- `out` (covariant) and `in` (contravariant) make some interface conversions safe.

<a id="lesson-11"></a>
### Lesson 11 — Delegates, lambdas and events

**Goal:** pass behaviour around as values with delegates and lambdas, and publish notifications with events.

#### Delegates and lambdas

A **delegate** is a type-safe reference to a method. The built-in generic delegates cover nearly every need:

| Delegate | Shape |
|---|---|
| `Action`, `Action<T1, …>` | takes arguments, returns nothing |
| `Func<TResult>`, `Func<T1, …, TResult>` | takes arguments, returns a result |
| `Predicate<T>` | `T → bool` (older APIs) |

```csharp
Func<int, int, int> add = (a, b) => a + b;        // lambda expression
Action<string> log = message => Console.WriteLine($"[log] {message}");
Func<int, bool> isEven = n => n % 2 == 0;

Console.WriteLine(add(2, 3));                     // 5
log("started");

static int Twice(int x) => x * 2;
Func<int, int> f = Twice;                         // method group conversion

static IEnumerable<int> Where(IEnumerable<int> xs, Func<int, bool> keep)
{
    foreach (var x in xs) if (keep(x)) yield return x;
}
Console.WriteLine(string.Join(",", Where([1, 2, 3, 4], isEven)));   // 2,4
```

Lambdas can be **statement lambdas** with a block body, and since C# 10 they have a natural type: `var square = (int x) => x * x;` is a `Func<int, int>`.

#### Closures

A lambda can use variables from the surrounding scope. It **captures the variable**, not its current value:

```csharp
int counter = 0;
Action increment = () => counter++;
increment(); increment();
Console.WriteLine(counter);   // 2

var actions = new List<Action>();
for (int i = 0; i < 3; i++)
    actions.Add(() => Console.Write(i));
actions.ForEach(a => a());    // 333: all three share one `i`

foreach (var j in new[] { 0, 1, 2 })
    actions.Add(() => Console.Write(j));   // foreach gets a fresh `j` per iteration: 012
```

Copy the loop variable into a local inside a `for` body if each lambda needs its own value. Mark lambdas `static` (`static x => x * 2`) to forbid capturing and the hidden allocation that comes with it.

#### Events

An **event** lets an object notify subscribers without knowing who they are:

```csharp
var health = new Health();
health.Changed += v => Console.WriteLine($"Health: {v}");
health.Died += (sender, e) => Console.WriteLine("Game over");
health.Damage(60);
health.Damage(60);

public class Health
{
    public event Action<int>? Changed;          // subscribers get the new value
    public event EventHandler? Died;            // the standard (sender, args) shape

    private int _value = 100;
    public void Damage(int amount)
    {
        _value = Math.Max(0, _value - amount);
        Changed?.Invoke(_value);                 // raise; ?. in case nobody subscribed
        if (_value == 0) Died?.Invoke(this, EventArgs.Empty);
    }
}
```

The `event` keyword restricts outsiders to `+=` and `-=`: only the owning class can raise the event or clear it.

> [!WARNING]
> A subscription keeps the subscriber alive as long as the publisher is alive. Unsubscribe (`-=`) when a short-lived object listens to a long-lived one, or you have a memory leak. You can't unsubscribe an anonymous lambda unless you kept it in a variable.

#### Try it

1. Write `static List<T> Filter<T>(List<T> items, Func<T, bool> keep)` and use it with three different lambdas.
2. Build a `Timer` class with a `Ticked` event and an `int Ticks` counter. Subscribe two handlers, then remove one.
3. Reproduce the `333` closure bug, then fix it two different ways.

#### Recap

- Delegates are references to methods; use `Action<...>` and `Func<...>`.
- Lambdas (`x => x * 2`) create delegates and can capture surrounding variables by reference.
- `foreach` gives a fresh variable per iteration; `for` does not.
- Events let only the owner raise notifications; subscribers use `+=` and `-=`.
- Forgotten subscriptions leak memory.

<a id="lesson-12"></a>
### Lesson 12 — LINQ

**Goal:** query and transform collections with LINQ, and understand deferred execution.

#### The operators

LINQ (Language Integrated Query) is a set of extension methods on `IEnumerable<T>` in `System.Linq`:

```csharp
List<Employee> staff =
[
    new("Ada", "Core", 120_000, 36),
    new("Grace", "Core", 135_000, 45),
    new("Linus", "Infra", 110_000, 29),
    new("Barbara", "Infra", 125_000, 52),
];

var seniors = staff
    .Where(e => e.Age >= 35)                 // filter
    .OrderByDescending(e => e.Salary)        // sort
    .Select(e => e.Name)                     // project
    .ToList();                               // run the query and store the result
// [Grace, Barbara, Ada]

var byTeam = staff
    .GroupBy(e => e.Team)
    .Select(g => new { Team = g.Key, Count = g.Count(), Average = g.Average(e => e.Salary) });

foreach (var t in byTeam)
    Console.WriteLine($"{t.Team}: {t.Count} people, average {t.Average:C0}");

record Employee(string Name, string Team, decimal Salary, int Age);
```

| Category | Operators |
|---|---|
| Filter | `Where`, `OfType<T>`, `Distinct`, `DistinctBy` |
| Project | `Select`, `SelectMany` (flatten), `Zip`, `Index` |
| Sort | `OrderBy`, `ThenBy`, `OrderByDescending`, `Order`, `Reverse` |
| Group and join | `GroupBy`, `CountBy`, `AggregateBy`, `Join`, `GroupJoin`, `ToLookup` |
| Partition | `Take`, `Skip`, `TakeWhile`, `Chunk` |
| Single element | `First`, `FirstOrDefault`, `Single`, `Last`, `ElementAt`, `MaxBy`, `MinBy` |
| Aggregate | `Count`, `Sum`, `Average`, `Min`, `Max`, `Aggregate` |
| Quantify | `Any`, `All`, `Contains` |
| Materialise | `ToList`, `ToArray`, `ToDictionary`, `ToHashSet` |

#### Query syntax

The same query can be written in a SQL-like syntax, which the compiler translates to method calls:

```csharp
var names =
    from e in staff
    where e.Age >= 35
    orderby e.Salary descending
    select e.Name;
```

Method syntax is more common; query syntax reads better for joins and `let` clauses. Use whichever is clearer.

#### Deferred execution

Most LINQ operators don't run when you call them. They build a pipeline that runs when you **enumerate** it:

```csharp
var numbers = new List<int> { 1, 2, 3 };
var doubled = numbers.Select(n => { Console.Write("."); return n * 2; });   // nothing printed yet
numbers.Add(4);

Console.WriteLine(doubled.Count());   // ....4  (sees the added item)
Console.WriteLine(doubled.Sum());     // ....20 (runs the whole pipeline again)
```

- Operators that return a single value (`Count`, `Sum`, `First`) or a collection (`ToList`) run the query immediately.
- Enumerating a deferred query twice does the work twice. Call `ToList()` once if you'll use the results repeatedly.
- A deferred query sees the source as it is when it runs, not when it was defined.

#### `yield return`: writing your own sequences

```csharp
static IEnumerable<int> Fibonacci()
{
    (int a, int b) = (0, 1);
    while (true)
    {
        yield return a;
        (a, b) = (b, a + b);
    }
}

Console.WriteLine(string.Join(" ", Fibonacci().Take(10)));   // 0 1 1 2 3 5 8 13 21 34
```

An **iterator** method pauses at each `yield return` and resumes when the caller asks for the next item, so infinite sequences are fine as long as the caller stops.

#### LINQ to databases

With Entity Framework Core, the same operators work on `IQueryable<T>`: the lambdas become **expression trees** that are translated to SQL. That's why some C# methods you call inside a query can't be translated and fail at runtime.

#### Try it

1. From `staff`, find the highest-paid employee per team with `GroupBy` and `MaxBy`.
2. Given a list of sentences, list every distinct word in alphabetical order (`SelectMany`, `Distinct`, `Order`).
3. Show deferred execution: define a `Where` query on a list, add an item, then enumerate.

#### Recap

- LINQ extension methods filter, project, sort, group and aggregate any `IEnumerable<T>`.
- Query syntax and method syntax compile to the same calls.
- Queries are deferred: they run when enumerated, every time. Materialise with `ToList()`.
- `yield return` writes lazy sequences by hand.

## Part IV — Robust code

<a id="lesson-13"></a>
### Lesson 13 — Pattern matching

**Goal:** test the shape of data with patterns in `is`, `switch` expressions and `switch` statements.

#### Patterns at a glance

```csharp
object o = 42;

if (o is int n && n > 40) Console.WriteLine(n);       // type pattern with a designation

string Classify(object value) => value switch
{
    null                      => "null",
    int i when i < 0          => "negative int",           // `when` guard
    int                       => "int",
    string { Length: 0 }      => "empty string",           // property pattern
    string s                  => $"string of {s.Length}",
    int[] { Length: > 0 } arr => $"array starting {arr[0]}",
    _                         => "something else",         // discard: matches anything
};
```

| Pattern | Example | Matches |
|---|---|---|
| Constant | `0`, `"yes"`, `null` | that value |
| Type | `string s` | instances of the type (non-null) |
| Relational | `> 0`, `<= 100` | comparison with a constant |
| Logical | `and`, `or`, `not` | combinations |
| Property | `{ Age: >= 18, Name: "Ada" }` | objects whose properties match |
| Positional | `(0, 0)`, `Point(var x, 0)` | deconstructed values |
| List | `[1, .., var last]` | arrays and lists by element |
| Var / discard | `var x`, `_` | anything |

#### Switch expressions over records

```csharp
static double Area(Shape s) => s switch
{
    Circle(var r)              => Math.PI * r * r,
    Rect(var w, var h) when w == h => w * w,
    Rect { W: var w, H: var h }    => w * h,
    _ => throw new ArgumentException($"unknown shape {s}"),
};

public abstract record Shape;
public record Circle(double R) : Shape;
public record Rect(double W, double H) : Shape;
```

The compiler warns when a switch expression doesn't handle every input (CS8509). For an open hierarchy it can't know every subclass, so you need the `_` arm. In C# 15, marking the base `closed` (or declaring a `union`) lets the compiler check exhaustiveness without one:

```csharp
// C# 15
static string Sound(Pet pet) => pet switch
{
    Cat => "meow",
    Dog => "woof",          // no `_` needed: the union has exactly these cases
};

public record class Cat(string Name);
public record class Dog(string Name);
public union Pet(Cat, Dog);
```

#### Tuples and lists

```csharp
static string Rps(string a, string b) => (a, b) switch
{
    ("rock", "scissors") or ("scissors", "paper") or ("paper", "rock") => "first wins",
    _ when a == b => "draw",
    _ => "second wins",
};

static string Describe(int[] xs) => xs switch
{
    []                 => "empty",
    [var only]         => $"one item: {only}",
    [var first, .., var last] => $"{first}…{last}",
};
```

#### Patterns with `is` and `not`

```csharp
if (input is not null and not "") { /* ... */ }
if (ch is >= 'a' and <= 'z' or >= 'A' and <= 'Z') { /* letter */ }
if (order is { Status: OrderStatus.Paid, Total: > 100m }) { /* ... */ }
```

Patterns replace chains of casts and null checks with one readable expression, and the compiler checks that each arm can actually match (an unreachable arm is error CS8510).

#### Try it

1. Write a switch expression that classifies an HTTP status code into "informational", "success", "redirect", "client error" and "server error" with relational patterns.
2. Model a small expression tree with records (`Num`, `Add`, `Mul`) and write `Evaluate` as a recursive switch expression.
3. Use a list pattern to parse a command line like `["move", var x, var y]` or `["quit"]`.

#### Recap

- Patterns test type, value, range, properties, positions and list shape.
- `switch` expressions return a value; arms are tried top to bottom, with optional `when` guards.
- The compiler warns about missing cases and rejects unreachable ones.
- C# 15 `closed` hierarchies and `union` types make exhaustiveness checking complete.

<a id="lesson-14"></a>
### Lesson 14 — Exceptions and error handling

**Goal:** throw, catch and clean up after exceptions, and decide when not to use them.

#### Throwing and catching

```csharp
static int ParseAge(string text)
{
    if (!int.TryParse(text, out int age))
        throw new FormatException($"'{text}' is not a number");
    if (age is < 0 or > 150)
        throw new ArgumentOutOfRangeException(nameof(text), age, "age must be 0–150");
    return age;
}

try
{
    Console.WriteLine(ParseAge("abc"));
}
catch (FormatException ex)
{
    Console.WriteLine($"Bad input: {ex.Message}");
}
catch (ArgumentOutOfRangeException ex) when (ex.ActualValue is int v && v > 150)   // exception filter
{
    Console.WriteLine("Too old");
}
finally
{
    Console.WriteLine("always runs");
}
```

- Catch blocks are checked top to bottom; put specific exceptions before general ones.
- An exception filter (`when`) decides whether to catch **without** unwinding the stack first, which keeps the original state visible in a debugger.
- `finally` runs whether the `try` succeeded, threw, or returned.

#### Rethrowing

```csharp
catch (IOException ex)
{
    logger.LogError(ex, "Save failed");
    throw;                    // rethrow, keeping the original stack trace
    // throw ex;              // wrong: resets the stack trace to this line
}

catch (SqlException ex)
{
    throw new RepositoryException("Couldn't load the order", ex);   // wrap, keeping the cause
}
```

#### Cleaning up with `using`

Objects that hold unmanaged resources (files, sockets, database connections) implement `IDisposable`. `using` calls `Dispose` for you, even when an exception is thrown:

```csharp
using var writer = new StreamWriter("log.txt");   // disposed at the end of the enclosing scope
writer.WriteLine("hello");

using (var reader = new StreamReader("log.txt"))  // block form
{
    Console.WriteLine(reader.ReadToEnd());
}
```

`using` is shorthand for `try { ... } finally { x.Dispose(); }`. For async resources there is `await using` with `IAsyncDisposable`.

#### Custom exceptions

```csharp
public class InsufficientFundsException(decimal balance, decimal requested)
    : InvalidOperationException($"Balance {balance} is less than {requested}")
{
    public decimal Balance { get; } = balance;
    public decimal Requested { get; } = requested;
}
```

Derive from an existing exception that fits, end the name with `Exception`, and add properties that help the caller react.

#### When not to throw

Exceptions are for **exceptional** situations: bugs (null arguments, invalid state) and failures outside your control (disk full, network down). They are slow compared to a return value and make control flow hard to follow when used for ordinary outcomes.

| Situation | Prefer |
|---|---|
| Invalid input you expect (user typing) | `TryParse`-style `bool` + `out`, or a result type |
| "Not found" is a normal answer | return `null` / `T?` or `TryGet` |
| Programming errors | throw (`ArgumentException`, `InvalidOperationException`) |
| Failures from I/O or networks | let them propagate to a layer that can handle them |

Never swallow exceptions with an empty `catch {}`: the bug is still there, just invisible. Catch only what you can handle, and let a top-level handler log the rest.

#### Try it

1. Write a program that reads a file name from the console and prints the file's line count, handling `FileNotFoundException` and `UnauthorizedAccessException` separately.
2. Create `InsufficientFundsException` and throw it from `BankAccount.Withdraw`. Catch it and print `Balance` and `Requested`.
3. Show the difference between `throw;` and `throw ex;` by printing `ex.StackTrace` in an outer catch.

#### Recap

- `try`/`catch`/`finally` handles exceptions; filters (`when`) choose without unwinding.
- Rethrow with `throw;`, or wrap with an inner exception; never `throw ex;`.
- `using` disposes resources deterministically.
- Throw for bugs and real failures; use `Try` methods or nullable results for expected outcomes.

<a id="lesson-15"></a>
### Lesson 15 — Async and await

**Goal:** write asynchronous code with `Task`, `async` and `await`, and avoid the classic mistakes.

#### Why async

Waiting for a network response or a file takes milliseconds to seconds. A blocking call holds a thread the whole time, doing nothing. `await` releases the thread while the operation is in flight and resumes your method when it completes, so a server can handle thousands of requests with a few threads and a UI stays responsive.

#### The basics

```csharp
using var http = new HttpClient();

async Task<int> GetPageLengthAsync(string url)
{
    string html = await http.GetStringAsync(url);   // the method pauses here without blocking
    return html.Length;
}

int length = await GetPageLengthAsync("https://example.com");   // top-level await is allowed
Console.WriteLine(length);
```

- An `async` method returns `Task` (no result), `Task<T>` (a result), or `ValueTask<T>` (fewer allocations when it often completes synchronously).
- `await` unwraps the result and rethrows any exception.
- By convention, async method names end in `Async`.
- `async void` exists only for event handlers. Anywhere else, exceptions from it crash the process and callers can't await it.

#### Running work concurrently

```csharp
var urls = new[] { "https://example.com", "https://example.org", "https://example.net" };

// Sequential: total time is the sum
foreach (var u in urls) await GetPageLengthAsync(u);

// Concurrent: start all, then wait for all. Total time is the slowest one.
int[] lengths = await Task.WhenAll(urls.Select(GetPageLengthAsync));

// The first to finish
Task<int> first = await Task.WhenAny(urls.Select(GetPageLengthAsync));
```

`Task.Run(() => Compute())` moves **CPU-bound** work to the thread pool. Don't wrap I/O-bound async methods in `Task.Run`; they don't need a thread.

#### Cancellation

```csharp
async Task DownloadAllAsync(IEnumerable<string> urls, CancellationToken ct)
{
    foreach (var url in urls)
    {
        ct.ThrowIfCancellationRequested();
        var data = await http.GetByteArrayAsync(url, ct);   // pass the token down
        await File.WriteAllBytesAsync(Path.GetFileName(url) + ".bin", data, ct);
    }
}

using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(5));   // cancel after 5 s
try { await DownloadAllAsync(urls, cts.Token); }
catch (OperationCanceledException) { Console.WriteLine("Cancelled"); }
```

Accept a `CancellationToken` as the last parameter of every async method that can take a while, and pass it to everything you call.

#### Async streams

```csharp
async IAsyncEnumerable<int> CountdownAsync(int from)
{
    for (int i = from; i > 0; i--)
    {
        await Task.Delay(500);
        yield return i;
    }
}

await foreach (var n in CountdownAsync(3))
    Console.WriteLine(n);
```

#### The classic mistakes

| Mistake | Why it hurts | Fix |
|---|---|---|
| `task.Result` or `task.Wait()` | blocks a thread; can deadlock in UI apps | `await task` |
| `async void Method()` | exceptions are unobservable and crash | `async Task` |
| Forgetting `await` | the work runs unobserved; exceptions are lost (warning CS4014) | await it, or store and await the task later |
| `Thread.Sleep` in async code | blocks the thread | `await Task.Delay(...)` |
| Awaiting in a loop when order doesn't matter | slow, sequential | `Task.WhenAll` |

#### Try it

1. Write `async Task<string> SlowEchoAsync(string s, int ms)` with `Task.Delay`. Call it three times sequentially and with `Task.WhenAll`, and time both with `Stopwatch`.
2. Add a `CancellationToken` and cancel the batch after one second.
3. Write an `IAsyncEnumerable<string>` that yields the lines of a file one at a time (`File.ReadLinesAsync` exists; write your own with `StreamReader.ReadLineAsync`).

#### Recap

- `await` frees the thread while I/O is in progress and resumes afterwards.
- Return `Task` or `Task<T>`; use `async void` only for event handlers.
- `Task.WhenAll` runs independent operations concurrently; `Task.Run` is for CPU-bound work.
- Pass `CancellationToken`s through every long operation.
- Never block on async code with `.Result` or `.Wait()`.

<a id="lesson-16"></a>
### Lesson 16 — Files, streams and JSON

**Goal:** read and write files, work with paths and streams, and serialise objects to JSON.

#### Files in one call

```csharp
string path = Path.Combine(AppContext.BaseDirectory, "data", "notes.txt");
Directory.CreateDirectory(Path.GetDirectoryName(path)!);

await File.WriteAllTextAsync(path, "first line\n");
await File.AppendAllLinesAsync(path, ["second line", "third line"]);

string all = await File.ReadAllTextAsync(path);
string[] lines = await File.ReadAllLinesAsync(path);

foreach (var line in File.ReadLines(path))     // lazy: one line at a time, good for big files
    Console.WriteLine(line);

Console.WriteLine(File.Exists(path));
```

Use `Path.Combine`, `Path.GetExtension`, `Path.GetFileNameWithoutExtension` and friends instead of building paths with string concatenation; they handle separators on every OS.

#### Directories

```csharp
foreach (var file in Directory.EnumerateFiles(".", "*.cs", SearchOption.AllDirectories))
    Console.WriteLine($"{file}: {new FileInfo(file).Length} bytes");
```

#### Streams

A **stream** is a sequence of bytes you read or write in pieces: files, network connections, memory buffers and compressed data all share the `Stream` API, so they compose:

```csharp
using System.IO.Compression;

await using var file = File.Create("log.txt.gz");
await using var gzip = new GZipStream(file, CompressionLevel.Optimal);
await using var writer = new StreamWriter(gzip);
await writer.WriteLineAsync("compressed text");
```

`StreamReader` and `StreamWriter` turn bytes into text (UTF-8 by default). `BinaryReader` and `BinaryWriter` read and write primitive values.

#### JSON with System.Text.Json

```csharp
using System.Text.Json;

var settings = new Settings("dark", 80, ["a.txt", "b.txt"]);

var options = new JsonSerializerOptions
{
    WriteIndented = true,
    PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
};

string json = JsonSerializer.Serialize(settings, options);
Console.WriteLine(json);
// {
//   "theme": "dark",
//   "volume": 80,
//   "recentFiles": [
//     "a.txt",
//     "b.txt"
//   ]
// }

Settings? loaded = JsonSerializer.Deserialize<Settings>(json, options);

await using var stream = File.OpenRead("settings.json");          // straight from a stream
var fromFile = await JsonSerializer.DeserializeAsync<Settings>(stream, options);

public record Settings(string Theme, int Volume, List<string> RecentFiles);
```

- Attributes customise the mapping: `[JsonPropertyName("vol")]`, `[JsonIgnore]`, `[JsonRequired]`.
- `JsonDocument` and `JsonNode` read JSON without a matching class.
- For trimmed or Native AOT apps, use the **source generator** (`[JsonSerializable(typeof(Settings))]` on a `partial class : JsonSerializerContext`) so serialisation doesn't need reflection.
- Create the options once and reuse them: they cache metadata.

#### Try it

1. Write a program that counts the lines, words and characters of every `.txt` file in a folder.
2. Save a list of `Todo(string Title, bool Done)` records to `todos.json`, then load and print them.
3. Read a JSON document with `JsonNode.Parse` and print the value of a nested property without defining a class.

#### Recap

- `File` and `Directory` cover simple I/O; `File.ReadLines` streams big files lazily.
- Build paths with `Path.Combine`.
- Streams compose: files, compression, network and memory share one API.
- `JsonSerializer` maps objects to JSON; reuse options, and use the source generator for AOT.

## Part V — Real programs

<a id="lesson-17"></a>
### Lesson 17 — Projects, namespaces and NuGet

**Goal:** organise code into namespaces, projects and solutions, and use NuGet packages.

#### Namespaces

```csharp
namespace Shop.Orders;          // file-scoped: applies to the whole file

public class Order { }

// another file
using Shop.Orders;              // import
using Json = System.Text.Json.JsonSerializer;   // alias

var order = new Order();
```

Namespaces group types logically and avoid name clashes. By convention they mirror the folder structure. `global using System.Text.Json;` in one file imports it for the whole project.

#### Assemblies, projects and solutions

- A **project** (`.csproj`) compiles into one **assembly**: an `.exe` or `.dll` containing IL code and metadata.
- A **solution** (`.slnx`, or the older `.sln`) groups projects so you can build them together.
- `internal` members are visible only inside their assembly; this is the main encapsulation boundary between projects.

```bash
dotnet new sln -n Shop
dotnet new classlib -o Shop.Core
dotnet new console -o Shop.Cli
dotnet new xunit -o Shop.Tests
dotnet sln add Shop.Core Shop.Cli Shop.Tests
dotnet add Shop.Cli reference Shop.Core
dotnet add Shop.Tests reference Shop.Core
```

A typical layout keeps the logic in a class library that both the app and the tests reference.

#### NuGet packages

```bash
dotnet add package Humanizer                  # latest stable
dotnet add package Serilog --version 4.2.0
dotnet list package --outdated
dotnet remove package Humanizer
```

```xml
<ItemGroup>
  <PackageReference Include="Humanizer" Version="2.14.1" />
</ItemGroup>
```

For solutions with many projects, **Central Package Management** puts every version in one `Directory.Packages.props` file. `Directory.Build.props` at the solution root applies shared settings (`<Nullable>`, `<TreatWarningsAsErrors>`) to every project.

#### Build configurations and publishing

| Setting | Effect |
|---|---|
| `-c Debug` (default) | No optimisations, full debugging |
| `-c Release` | Optimised by the JIT; for benchmarks and shipping |
| `--self-contained` | Bundles the runtime, so the target machine doesn't need .NET |
| `-p:PublishSingleFile=true` | One executable file |
| `-p:PublishAot=true` | **Native AOT**: compiled ahead of time to machine code; fast startup, no JIT, some reflection limits |

#### Try it

1. Create a solution with a class library containing a `Calculator` class, a console app that uses it, and a test project.
2. Add the `Humanizer` package and print `TimeSpan.FromMinutes(90).Humanize()`.
3. Publish the console app with Native AOT and compare its startup time and size with a normal build.

#### Recap

- Namespaces organise types; file-scoped namespaces save indentation.
- A project builds one assembly; solutions group projects; `internal` stops at the assembly boundary.
- `dotnet add package` manages NuGet dependencies; central package management keeps versions in one place.
- Ship Release builds; consider self-contained or Native AOT publishing.

<a id="lesson-18"></a>
### Lesson 18 — Testing

**Goal:** write and run unit tests with xUnit, and structure code so it is easy to test.

#### A first test

```bash
dotnet new xunit -o Calc.Tests
dotnet add Calc.Tests reference Calc
```

```csharp
// Calc/Calculator.cs
public class Calculator
{
    public int Add(int a, int b) => a + b;
    public int Divide(int a, int b) => b == 0 ? throw new DivideByZeroException() : a / b;
}

// Calc.Tests/CalculatorTests.cs
public class CalculatorTests
{
    private readonly Calculator _calc = new();   // xUnit creates a new instance per test

    [Fact]
    public void Add_ReturnsSum()
    {
        // Arrange, Act, Assert
        var result = _calc.Add(2, 3);
        Assert.Equal(5, result);
    }

    [Theory]
    [InlineData(10, 2, 5)]
    [InlineData(9, 3, 3)]
    [InlineData(-8, 2, -4)]
    public void Divide_ReturnsQuotient(int a, int b, int expected) =>
        Assert.Equal(expected, _calc.Divide(a, b));

    [Fact]
    public void Divide_ByZero_Throws() =>
        Assert.Throws<DivideByZeroException>(() => _calc.Divide(1, 0));
}
```

```bash
dotnet test
dotnet test --filter "FullyQualifiedName~Divide"
dotnet test --collect:"XPlat Code Coverage"
```

`[Fact]` is a test with no parameters; `[Theory]` runs once per data row. MSTest and NUnit work the same way with different attribute names (`[TestMethod]`, `[Test]`).

#### Async tests

```csharp
[Fact]
public async Task LoadsSettings()
{
    var settings = await SettingsStore.LoadAsync("test.json");
    Assert.Equal("dark", settings.Theme);
}
```

Return `Task`, never `async void`, so the framework waits for the test and sees its exceptions.

#### Testable design

Code that creates its own dependencies (`new SqlConnection(...)`, `DateTime.Now`, `File.ReadAllText`) is hard to test. Pass them in instead, as interfaces:

```csharp
// In a test, with Microsoft.Extensions.TimeProvider.Testing:
var clock = new FakeTimeProvider(new DateTimeOffset(2026, 1, 1, 9, 0, 0, TimeSpan.Zero));
Assert.Equal("Good morning", new Greeter(clock).Greet());

public class Greeter(TimeProvider clock)
{
    public string Greet() => clock.GetLocalNow().Hour < 12 ? "Good morning" : "Good afternoon";
}
```

For your own interfaces, a mocking library such as **NSubstitute** or **Moq** creates fake implementations:

```csharp
var repo = Substitute.For<IOrderRepository>();
repo.Find(42).Returns(new Order(42, 99m));
var service = new OrderService(repo);
Assert.Equal(99m, service.TotalFor(42));
repo.Received(1).Find(42);
```

#### Try it

1. Write theory tests for a `IsPalindrome(string)` method, including empty strings and mixed case.
2. Write a `PasswordValidator` and test every rule with one `[Theory]`.
3. Refactor a class that calls `DateTime.Now` to take a `TimeProvider`, and test it with a fixed time.

#### Recap

- xUnit: `[Fact]` for single tests, `[Theory]` with `[InlineData]` for tables of cases.
- Arrange, act, assert; one behaviour per test, named after that behaviour.
- Async tests return `Task`.
- Inject dependencies (including time) through interfaces so tests can replace them.

<a id="lesson-19"></a>
### Lesson 19 — Dependency injection, configuration and logging

**Goal:** use the .NET generic host to wire up services, read configuration and log.

#### Dependency injection

**Dependency injection (DI)** means a class receives the objects it depends on rather than creating them. A **container** builds the object graph for you:

```csharp
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

var builder = Host.CreateApplicationBuilder(args);
builder.Services.AddSingleton<IWeatherService, FakeWeatherService>();
builder.Services.AddTransient<Reporter>();
using var host = builder.Build();

await host.Services.GetRequiredService<Reporter>().RunAsync();

public interface IWeatherService { Task<string> ForecastAsync(string city); }

public class FakeWeatherService : IWeatherService
{
    public Task<string> ForecastAsync(string city) => Task.FromResult($"Sunny in {city}");
}

public class Reporter(IWeatherService weather, ILogger<Reporter> logger)
{
    public async Task RunAsync()
    {
        logger.LogInformation("Fetching forecast");
        Console.WriteLine(await weather.ForecastAsync("Oslo"));
    }
}
```

The `Microsoft.Extensions.Hosting` package provides the host; ASP.NET Core projects include it already.

#### Lifetimes

| Lifetime | One instance per | Use for |
|---|---|---|
| `AddSingleton` | application | stateless services, caches, `HttpClient` factories |
| `AddScoped` | scope (one web request) | database contexts, per-request state |
| `AddTransient` | every resolution | lightweight, stateless helpers |

A singleton must never depend on a scoped service (a "captive dependency"): it would keep one request's object alive for the whole app. The container detects this in development.

#### Configuration

```json
// appsettings.json
{
  "Weather": { "ApiKey": "dev-key", "Units": "metric" },
  "Logging": { "LogLevel": { "Default": "Information" } }
}
```

```csharp
public class WeatherOptions
{
    public required string ApiKey { get; init; }
    public string Units { get; init; } = "metric";
}

builder.Services.Configure<WeatherOptions>(builder.Configuration.GetSection("Weather"));

public class RealWeatherService(IOptions<WeatherOptions> options) : IWeatherService
{
    private readonly WeatherOptions _options = options.Value;
    // ...
}
```

Configuration is layered: `appsettings.json`, then `appsettings.{Environment}.json`, then user secrets (in development), environment variables (`Weather__ApiKey`) and command-line arguments, each overriding the previous. Never commit real secrets to `appsettings.json`.

#### Logging

```csharp
logger.LogInformation("Order {OrderId} placed for {Total:C}", order.Id, order.Total);
logger.LogWarning("Stock low for {Sku}", sku);
logger.LogError(ex, "Payment failed for order {OrderId}", order.Id);
```

Use **message templates** with named placeholders, not string interpolation. The values are kept as structured properties, so log systems can search by `OrderId`, and the string isn't built at all when the level is disabled.

#### Try it

1. Build the weather example, then swap `FakeWeatherService` for a second implementation by changing one line.
2. Add `WeatherOptions` and override `Units` with an environment variable.
3. Register a scoped service, inject it into a singleton, and read the error the container gives in development (set `DOTNET_ENVIRONMENT=Development`; scope validation is only on there).

#### Recap

- DI passes dependencies into constructors; the container builds the graph.
- Singleton, scoped and transient lifetimes control sharing; singletons mustn't capture scoped services.
- Configuration is layered from JSON files, secrets, environment variables and arguments, bound to options classes.
- Log with message templates for structured, cheap logging.

<a id="lesson-20"></a>
### Lesson 20 — A final project: a minimal web API

**Goal:** combine everything in a small ASP.NET Core web API with validation, persistence in memory and tests.

#### The project

```bash
dotnet new web -o TodoApi
cd TodoApi
dotnet run          # listens on the URL printed in the console
```

```csharp
// Program.cs
using System.Collections.Concurrent;
using System.ComponentModel.DataAnnotations;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddSingleton<TodoStore>();
builder.Services.AddProblemDetails();
builder.Services.AddValidation();                        // .NET 10: validates [Required] etc. on minimal APIs
var app = builder.Build();

var todos = app.MapGroup("/todos");

todos.MapGet("/", (TodoStore store) => store.All());

todos.MapGet("/{id:int}", (int id, TodoStore store) =>
    store.Find(id) is { } todo ? Results.Ok(todo) : Results.NotFound());

todos.MapPost("/", (NewTodo input, TodoStore store) =>
{
    var todo = store.Add(input.Title);
    return Results.Created($"/todos/{todo.Id}", todo);
});

todos.MapPut("/{id:int}/done", (int id, TodoStore store) =>
    store.MarkDone(id) ? Results.NoContent() : Results.NotFound());

todos.MapDelete("/{id:int}", (int id, TodoStore store) =>
    store.Remove(id) ? Results.NoContent() : Results.NotFound());

app.Run();

public record Todo(int Id, string Title, bool Done);
public record NewTodo([Required, StringLength(200)] string Title);

public class TodoStore
{
    private readonly ConcurrentDictionary<int, Todo> _items = new();
    private int _nextId;

    public IEnumerable<Todo> All() => _items.Values.OrderBy(t => t.Id);
    public Todo? Find(int id) => _items.GetValueOrDefault(id);

    public Todo Add(string title)
    {
        var todo = new Todo(Interlocked.Increment(ref _nextId), title, false);
        _items[todo.Id] = todo;
        return todo;
    }

    public bool MarkDone(int id) =>
        _items.TryGetValue(id, out var t) && _items.TryUpdate(id, t with { Done = true }, t);

    public bool Remove(int id) => _items.TryRemove(id, out _);
}

public partial class Program;   // lets tests reference the entry point; optional since .NET 10, where the web SDK generates a public Program
```

What this uses from the course:

- **Records** (lesson 06) for the data, with `with` for updates.
- **DI** (lesson 19): handlers ask for `TodoStore` as a parameter and the framework injects it.
- **Pattern matching** (lesson 13): `store.Find(id) is { } todo` tests for non-null and binds.
- **Thread safety**: requests run concurrently, so the store uses `ConcurrentDictionary` and `Interlocked.Increment`.
- JSON serialisation (lesson 16) happens automatically for parameters and results.

Run it with `dotnet run`, then try it with `curl`, using the port from the `Now listening on` line it prints:

```bash
curl -X POST http://localhost:<port>/todos -H "Content-Type: application/json" -d '{"title":"Learn C#"}'
curl http://localhost:<port>/todos
curl -X PUT http://localhost:<port>/todos/1/done
```

#### Integration tests

```csharp
// TodoApi.Tests, referencing TodoApi and Microsoft.AspNetCore.Mvc.Testing
using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Mvc.Testing;

public class TodoApiTests(WebApplicationFactory<Program> factory)
    : IClassFixture<WebApplicationFactory<Program>>
{
    [Fact]
    public async Task CreatedTodoCanBeFetched()
    {
        var client = factory.CreateClient();

        var created = await client.PostAsJsonAsync("/todos", new { title = "Test" });
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);

        var todo = await created.Content.ReadFromJsonAsync<Todo>();
        var fetched = await client.GetFromJsonAsync<Todo>($"/todos/{todo!.Id}");
        Assert.Equal("Test", fetched!.Title);
    }

    [Fact]
    public async Task EmptyTitleIsRejected()
    {
        var response = await factory.CreateClient().PostAsJsonAsync("/todos", new { title = "" });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }
}
```

`WebApplicationFactory` runs the whole app in memory, so tests exercise routing, validation and serialisation without opening a port.

#### Where to go next

- **Persistence**: replace `TodoStore` with Entity Framework Core and SQLite (`dotnet add package Microsoft.EntityFrameworkCore.Sqlite`).
- **Games**: the separate GameDev Academy app applies this C# to Unity and Godot.
- **Desktop and mobile**: .NET MAUI or Avalonia.
- **Under the hood**: the **Deep Dive** track explains the CLR, the garbage collector, async state machines and `Span<T>`.

#### Try it

1. Add a `GET /todos?done=true` filter with a query parameter (`bool? done`).
2. Add an integration test for `DELETE` that checks the todo is gone afterwards.
3. Move `TodoStore` behind an `ITodoStore` interface and register it in DI.

#### Recap

- Minimal APIs map routes to lambdas; parameters come from the route, query, body or DI.
- `Results.Ok`, `Created`, `NotFound` and `NoContent` produce the right HTTP responses.
- Shared state in a web app must be thread-safe.
- `WebApplicationFactory` tests the whole app in memory.
- Keep `Program.cs` thin and the logic in testable classes.

## References

- [C# documentation](https://learn.microsoft.com/dotnet/csharp/): the official guide, tutorials and language reference.
- [What's new in C# 14](https://learn.microsoft.com/dotnet/csharp/whats-new/csharp-14) and [C# 15](https://learn.microsoft.com/dotnet/csharp/whats-new/csharp-15).
- [.NET API browser](https://learn.microsoft.com/dotnet/api/): every class in the base library, with examples.
- [C# coding conventions](https://learn.microsoft.com/dotnet/csharp/fundamentals/coding-style/coding-conventions).
- [ASP.NET Core minimal APIs](https://learn.microsoft.com/aspnet/core/fundamentals/minimal-apis).
- [xUnit documentation](https://xunit.net/).
- [SharpLab](https://sharplab.io/): see what your C# compiles to.
