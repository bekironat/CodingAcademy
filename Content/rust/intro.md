# Rust from Zero — An Introduction

A first course in Rust for programmers who know at least one other language. Twenty short lessons take you from installing the toolchain to writing tested, multi-threaded command-line programs.

Targets **stable Rust 1.100** and the **2024 edition**. Every example compiles on that toolchain unless it is marked as a deliberate error.

## How to use this guide

Each lesson is meant for one sitting of 15–30 minutes:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Type the examples into a scratch project (`cargo new scratch`) and run them. Don't paste. |
| **Try it** | Small exercises. Do them before you move on; they are what makes it stick. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

When the compiler rejects your code, read the whole error message. Rust's errors usually say what is wrong, why, and how to fix it, and learning to read them is half of learning Rust.

> [!TIP]
> Keep the **Cheat Sheet** track open in another window while you work. It has the syntax from every lesson on one page.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Hello, Cargo](#lesson-01)
  - [02. Variables, mutability and shadowing](#lesson-02)
  - [03. Scalar and compound types](#lesson-03)
  - [04. Functions, expressions and control flow](#lesson-04)
- [Part II — Ownership](#part-ii-ownership)
  - [05. Ownership and moves](#lesson-05)
  - [06. Borrowing and references](#lesson-06)
  - [07. Slices and strings](#lesson-07)
- [Part III — Modelling data](#part-iii-modelling-data)
  - [08. Structs and methods](#lesson-08)
  - [09. Enums and pattern matching](#lesson-09)
  - [10. Error handling](#lesson-10)
  - [11. Collections](#lesson-11)
- [Part IV — Abstraction](#part-iv-abstraction)
  - [12. Traits](#lesson-12)
  - [13. Generics](#lesson-13)
  - [14. Lifetimes](#lesson-14)
  - [15. Closures and iterators](#lesson-15)
- [Part V — Real programs](#part-v-real-programs)
  - [16. Modules, crates and packages](#lesson-16)
  - [17. Testing](#lesson-17)
  - [18. Smart pointers](#lesson-18)
  - [19. Threads and shared state](#lesson-19)
  - [20. Async basics and a final project](#lesson-20)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Hello, Cargo

**Goal:** install Rust, create a project with Cargo, and understand what each file in it is for.

#### Installing

Rust is installed and updated with **rustup**, which manages toolchains (stable, beta, nightly) and targets:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh   # macOS / Linux
rustup update                                                    # later: get the newest stable
rustc --version                                                  # the compiler
cargo --version                                                  # the build tool and package manager
```

You will almost never call `rustc` directly. **Cargo** builds your code, downloads dependencies, runs tests and generates documentation.

#### Your first project

```bash
cargo new hello
cd hello
cargo run
```

Cargo created this layout:

```text
hello/
├── Cargo.toml      # the manifest: name, version, edition, dependencies
├── .gitignore
└── src/
    └── main.rs     # the crate root of a binary
```

```toml
# Cargo.toml
[package]
name = "hello"
version = "0.1.0"
edition = "2024"

[dependencies]
```

```rust
// src/main.rs
fn main() {
    println!("Hello, world!");
}
```

- `fn main()` is where a binary starts.
- `println!` ends in `!` because it is a **macro**, not a function. Macros can take a variable number of arguments and check the format string at compile time.
- Statements end with `;`. Indentation is four spaces by convention; `cargo fmt` applies the standard style for you.

#### The commands you'll use every day

| Command | What it does |
|---|---|
| `cargo run` | Build (debug) and run |
| `cargo build --release` | Optimised build into `target/release/` |
| `cargo check` | Type-check without producing a binary. Much faster: use it while editing |
| `cargo test` | Build and run the tests |
| `cargo fmt` | Format the code |
| `cargo clippy` | Lints that catch common mistakes and unidiomatic code |
| `cargo doc --open` | Documentation for your crate and all its dependencies |
| `cargo add serde` | Add a dependency to `Cargo.toml` |

#### Formatting output

```rust
fn main() {
    let name = "Ada";
    let year = 1843;
    println!("{name} wrote the first program in {year}");   // inline arguments
    println!("{} + {} = {}", 2, 3, 2 + 3);                  // positional
    println!("{:?}", (1, "two", 3.0));                      // Debug formatting
    println!("{:>8.2}|", 3.14159);                          // width 8, 2 decimals, right-aligned
    eprintln!("this goes to standard error");
}
```

`{}` uses the `Display` trait (for users), `{:?}` uses `Debug` (for programmers). Most standard types implement both; your own types get `Debug` with one line, as you'll see in lesson 08.

#### Try it

1. Create a project called `greeter` and make it print your name and the current year on two lines.
2. Run `cargo check`, `cargo build` and `cargo build --release`. Look inside `target/` to see where each one put its output.
3. Remove the `!` from `println!` and read the compiler's error.

#### Recap

- rustup installs toolchains; Cargo builds, tests and manages dependencies.
- `Cargo.toml` describes the package; `src/main.rs` is the root of a binary crate.
- `cargo check` is the fast feedback loop; `cargo clippy` and `cargo fmt` keep code tidy.
- Names ending in `!` are macros. `{}` is Display, `{:?}` is Debug.

<a id="lesson-02"></a>
### Lesson 02 — Variables, mutability and shadowing

**Goal:** declare variables and constants, and know when a value can change.

#### Immutable by default

```rust
fn main() {
    let x = 5;
    // x = 6;           // error[E0384]: cannot assign twice to immutable variable `x`
    let mut y = 5;      // `mut` opts in to change
    y += 1;
    println!("{x} {y}");  // 5 6
}
```

Immutability is the default because most values never need to change, and a reader can trust that a `let` without `mut` keeps its value. When something does change, `mut` makes it visible.

#### Type inference and annotations

```rust
let count = 10;            // i32, the default integer type
let ratio = 0.5;           // f64, the default float type
let big: u64 = 10;         // annotate when you want another type
let parsed: i32 = "42".parse().unwrap();   // annotations also guide generic functions
let parsed = "42".parse::<i32>().unwrap(); // or use the "turbofish" ::<>
```

The compiler infers a type from how a variable is used, but it never guesses between conversions: if it can't work out a single type, it asks you to annotate.

#### Shadowing

A new `let` with the same name creates a **new variable** that hides the old one:

```rust
let input = "  42  ";
let input = input.trim();          // &str → &str
let input: i32 = input.parse().unwrap();   // &str → i32: a different type is fine
println!("{}", input + 1);         // 43

let level = 1;
{
    let level = level * 10;        // shadows only inside this block
    println!("{level}");           // 10
}
println!("{level}");               // 1
```

Shadowing is not mutation: the old value is untouched, and the new variable can have a different type. It is idiomatic for "the same thing, transformed".

#### Constants and statics

```rust
const MAX_POINTS: u32 = 100_000;          // inlined at every use; type is required
static GREETING: &str = "hello";          // one fixed address for the whole program

fn main() {
    println!("{MAX_POINTS} {GREETING}");
}
```

- `const` values are computed at compile time and copied wherever they're used. Use them for numbers, limits and lookup tables.
- `static` is a single memory location. Mutable statics require `unsafe`; prefer atomics or `std::sync::LazyLock` for shared global state.
- Constants use `SCREAMING_SNAKE_CASE`; variables and functions use `snake_case`; types use `UpperCamelCase`.

#### Unused variables

The compiler warns about variables you never read. Prefix a name with `_` to say "on purpose":

```rust
let _unused = compute();   // no warning, value kept until end of scope
let _ = compute();         // `_` alone drops the value immediately
```

#### Try it

1. Declare `let mut total = 0;` and add the numbers 1 to 5 to it with five statements. Then rewrite it with shadowing only, no `mut`.
2. Parse the string `"3.5"` into an `f64` in two ways: with a type annotation and with the turbofish.
3. Try to change a `const` and read the error.

#### Recap

- `let` is immutable; `let mut` can change.
- Types are inferred; annotate or use `::<T>` when the compiler can't decide.
- Shadowing makes a new variable, possibly of a new type; mutation changes the existing one.
- `const` is a compile-time value; `static` is one global location.

<a id="lesson-03"></a>
### Lesson 03 — Scalar and compound types

**Goal:** know Rust's built-in types, how numbers convert, and what tuples and arrays are.

#### Integers

| Signed | Unsigned | Size |
|---|---|---|
| `i8` | `u8` | 8 bits |
| `i16` | `u16` | 16 bits |
| `i32` | `u32` | 32 bits (default `i32`) |
| `i64` | `u64` | 64 bits |
| `i128` | `u128` | 128 bits |
| `isize` | `usize` | pointer-sized: indexes and lengths are `usize` |

```rust
let a = 1_000_000;      // underscores for readability
let b = 0xff;           // hex; also 0o77 (octal), 0b1010 (binary)
let c = b'A';           // u8 byte literal: 65
let d = 255u8;          // suffix picks the type
```

**Overflow** panics in debug builds and wraps in release builds. When overflow is possible, say what you want:

```rust
let x: u8 = 250;
assert_eq!(x.checked_add(10), None);         // Option: None on overflow
assert_eq!(x.wrapping_add(10), 4);           // wrap around
assert_eq!(x.saturating_add(10), 255);       // clamp at the limit
let (value, overflowed) = x.overflowing_add(10);  // (4, true)
```

#### Floats, booleans and characters

```rust
let pi: f64 = 3.141_592;     // f64 is the default; f32 also exists
let ok: bool = true;
let heart: char = '♥';       // a char is a Unicode scalar value, 4 bytes
println!("{}", 7 / 2);       // 3: integer division truncates
println!("{}", 7.0 / 2.0);   // 3.5
println!("{}", -7 % 3);      // -1: remainder has the sign of the left operand
```

#### Conversions are explicit

Rust never converts between numeric types silently:

```rust
let small: u8 = 200;
let big: u32 = small.into();          // lossless: From/Into
let n: i64 = -1;
let maybe: Result<u32, _> = u32::try_from(n);   // fallible: TryFrom → Err here
let truncated = 300_i32 as u8;        // `as` never fails: 300 → 44 (keeps the low 8 bits)
let rounded = 2.9_f64 as i32;         // 2: float → int truncates toward zero, saturates at the limits
```

Prefer `into()` and `try_from()`; use `as` only when you have thought about truncation.

#### Tuples

```rust
let point = (3, -2, "label");
let (x, y, name) = point;           // destructuring
println!("{} {}", point.0, point.2); // access by index
let unit = ();                      // the empty tuple, "unit": the value of expressions with no result
```

#### Arrays

An array has a **fixed length that is part of its type**:

```rust
let days: [&str; 3] = ["Mon", "Tue", "Wed"];
let zeros = [0u8; 16];               // 16 zero bytes
println!("{}", days[1]);             // "Tue"
println!("{}", days.len());          // 3
// days[5];                          // compile error when the index is a constant;
                                     // a runtime index out of bounds panics instead
```

For a growable list, use `Vec<T>` (lesson 11).

#### Try it

1. Compute `200u8 + 100` with `checked_add`, `wrapping_add` and `saturating_add`, and print all three.
2. Convert `-5i32` to `u32` with `try_from` and print the error.
3. Make an array of the first five square numbers and print it with `{:?}`.

#### Recap

- Integers have explicit sizes; indexes are `usize`. Overflow panics in debug: use `checked_`, `wrapping_` or `saturating_` methods when it can happen.
- `char` is a Unicode scalar value; strings are not arrays of `char`.
- Conversions are explicit: `into`, `try_from`, or `as` when truncation is fine.
- Tuples group values of different types; arrays have a fixed, typed length.

<a id="lesson-04"></a>
### Lesson 04 — Functions, expressions and control flow

**Goal:** write functions, and understand that almost everything in Rust is an expression.

#### Functions

```rust
fn add(a: i32, b: i32) -> i32 {
    a + b              // no semicolon: this expression is the return value
}

fn greet(name: &str) {          // no `->` means it returns `()`
    println!("Hello, {name}");
}

fn sign(n: i32) -> &'static str {
    if n < 0 {
        return "negative";      // early return
    }
    if n == 0 { "zero" } else { "positive" }
}
```

Parameter types are always written out; the return type is written unless it is `()`.

#### Statements versus expressions

A block `{ ... }` is an expression whose value is its last expression. Adding a `;` turns an expression into a statement whose value is `()`:

```rust
let y = {
    let x = 3;
    x + 1          // the block's value: 4
};

fn broken(a: i32) -> i32 {
    a + 1;         // error[E0308]: mismatched types; the `;` made the body return ()
}
```

When you see "expected `i32`, found `()`", look for a stray semicolon.

#### `if` is an expression

```rust
let n = 7;
let parity = if n % 2 == 0 { "even" } else { "odd" };   // both arms must have the same type
```

There is no ternary operator; `if` replaces it. Conditions must be `bool`: `if n { }` doesn't compile for integers.

#### Loops

```rust
// loop: forever, until `break`. `break` can return a value.
let mut tries = 0;
let found = loop {
    tries += 1;
    if tries == 3 { break tries * 10; }
};                                   // found == 30

// while
let mut n = 3;
while n > 0 { n -= 1; }

// for: over anything iterable
for i in 0..3 { print!("{i} "); }          // 0 1 2   (end excluded)
for i in (1..=3).rev() { print!("{i} "); } // 3 2 1   (..= includes the end)
for (index, day) in ["Mon", "Tue"].iter().enumerate() {
    println!("{index}: {day}");
}

// labels break out of nested loops
'outer: for x in 0..5 {
    for y in 0..5 {
        if x * y == 6 { println!("{x}×{y}"); break 'outer; }
    }
}
```

Prefer `for` over index arithmetic: it can't go out of bounds and it is just as fast.

#### Try it

1. Write `fn max3(a: i32, b: i32, c: i32) -> i32` using `if` expressions and no `return`.
2. Use `loop` with `break value` to find the first power of two greater than 1000.
3. Print the multiplication table from 1×1 to 9×9 with two `for` loops over ranges.

#### Recap

- Functions declare parameter and return types; the last expression is returned.
- A `;` turns an expression into a statement of type `()`.
- `if`, `match`, blocks and `loop` are expressions that produce values.
- `for` over ranges (`a..b`, `a..=b`) and iterators is the default loop.

## Part II — Ownership

<a id="lesson-05"></a>
### Lesson 05 — Ownership and moves

**Goal:** understand the three ownership rules and predict when a value is moved, copied or dropped.

Ownership is how Rust manages memory **without a garbage collector and without manual `free`**. The compiler checks a few rules, and in return there are no double frees and no use-after-free in safe code, and memory is freed without you asking. (Leaks are still possible, but only deliberately or through `Rc` cycles: see lesson 18.)

#### The three rules

1. Every value has exactly one **owner** (a variable, a field, an element of a collection).
2. When the owner goes out of scope, the value is **dropped** (its memory and resources are released).
3. Ownership can be **moved** to a new owner; the old owner can no longer be used.

```rust
fn main() {
    let s1 = String::from("hello");   // s1 owns a heap buffer
    let s2 = s1;                      // ownership MOVES to s2; no data is copied
    // println!("{s1}");              // error[E0382]: borrow of moved value: `s1`
    println!("{s2}");
}                                     // s2 goes out of scope: the buffer is freed once
```

Why not let both use it? If `s1` and `s2` both owned the buffer, both would free it at the end of the scope: a double free. A move makes it impossible.

```mermaid
flowchart LR
    s1["s1 (moved, unusable)"] -.-> heap["heap: h e l l o"]
    s2["s2: ptr, len 5, cap 5"] --> heap
```

#### Moves into and out of functions

Passing a value to a function moves it, just like assignment. Returning a value moves it out:

```rust
fn take(s: String) {             // s comes into scope
    println!("{s}");
}                                // s is dropped here

fn make() -> String {
    String::from("new")          // ownership moves to the caller
}

fn main() {
    let a = String::from("hi");
    take(a);
    // take(a);                  // error: `a` was moved by the first call
    let b = make();
    println!("{b}");
}
```

Taking ownership and handing it back would be tedious, which is why lesson 06 introduces **borrowing**.

#### Copy types

Types that own no resources, so that copying their bytes makes a complete copy, can implement `Copy`: assignment copies them and the original stays usable.

```rust
let x = 5;
let y = x;          // copy
println!("{x} {y}"); // fine
```

`Copy` types: all integers and floats, `bool`, `char`, shared references `&T`, and tuples and arrays made only of `Copy` types. `String`, `Vec` and `Box` are not `Copy` because they own heap memory.

#### Clone: an explicit deep copy

```rust
let a = String::from("data");
let b = a.clone();     // a new heap buffer with the same contents
println!("{a} {b}");   // both usable
```

A `.clone()` is visible in the code, so expensive copies never happen by accident. Cloning to silence the borrow checker works, but it is often a sign that a borrow would be better.

#### Drop order

Values are dropped at the end of their scope, in reverse order of declaration. You can drop early with `drop(value)`.

```rust
struct Noisy(&'static str);
impl Drop for Noisy {
    fn drop(&mut self) { println!("drop {}", self.0); }
}

fn main() {
    let _a = Noisy("a");
    let b = Noisy("b");
    drop(b);                 // "drop b" now
    let _c = Noisy("c");
}                            // "drop c", then "drop a"
```

#### Try it

1. Write a function `fn shout(s: String) -> String` that returns the string upper-cased. Call it twice in a row on the same variable by reassigning the result.
2. Predict, then check, which lines compile: `let v = vec![1]; let w = v; println!("{:?}", v);` versus the same with `let v = [1];`.
3. Add the `Noisy` type above to a function with three values and an inner block. Predict the order of the messages.

#### Recap

- One owner per value; when the owner leaves scope, the value is dropped.
- Assignment, passing to a function and returning all **move** non-`Copy` values.
- `Copy` types (numbers, `bool`, `char`, `&T`) are copied instead.
- `.clone()` is an explicit, possibly expensive, deep copy.

<a id="lesson-06"></a>
### Lesson 06 — Borrowing and references

**Goal:** use references to work with values without taking ownership, and know the borrowing rules.

#### Shared references

`&value` creates a **reference**: a pointer that borrows the value without owning it.

```rust
fn length(s: &String) -> usize {   // borrows; doesn't own
    s.len()
}                                  // nothing is dropped: s doesn't own the String

fn main() {
    let text = String::from("hello");
    let n = length(&text);
    println!("{text} has {n} bytes");  // text is still ours
}
```

#### Mutable references

```rust
fn add_world(s: &mut String) {
    s.push_str(", world");
}

fn main() {
    let mut text = String::from("hello");
    add_world(&mut text);
    println!("{text}");                // "hello, world"
}
```

#### The borrowing rules

At any moment, a value can have **either**:

- any number of shared references `&T`, **or**
- exactly one mutable reference `&mut T`,

and every reference must be valid (it can't outlive the value).

```rust
let mut v = vec![1, 2, 3];
let first = &v[0];         // shared borrow of v
// v.push(4);              // error[E0502]: cannot borrow `v` as mutable because it is also borrowed as immutable
println!("{first}");
v.push(4);                 // fine: `first` is no longer used after the println
```

This is the rule that prevents a classic bug: `push` may reallocate the vector, and `first` would then point to freed memory. Other languages find this at runtime (or never); Rust rejects it at compile time.

#### Borrows end at their last use

A borrow lasts until the reference is last used, not until the end of the block. That's why the last line above compiles. This is called **non-lexical lifetimes**.

```rust
let mut s = String::from("x");
let r1 = &s;
let r2 = &s;
println!("{r1} {r2}");     // last use of r1 and r2
let r3 = &mut s;           // OK: no shared borrows are alive any more
r3.push('y');
```

#### No dangling references

```rust
fn dangle() -> &String {          // error[E0106]: missing lifetime specifier
    let s = String::from("hi");
    &s                            // s is dropped at the end of the function
}

fn no_dangle() -> String {        // return the owned value instead
    String::from("hi")
}
```

#### Auto-referencing with methods

Method calls borrow automatically: `v.len()` is `Vec::len(&v)` and `v.push(1)` is `Vec::push(&mut v, 1)`. You write `&` and `&mut` explicitly mainly for function arguments.

#### Try it

1. Write `fn first_word_len(s: &String) -> usize` and call it without giving up ownership.
2. Write `fn double_all(v: &mut Vec<i32>)` that doubles every element in place. (Hint: `for x in v.iter_mut() { *x *= 2; }`.)
3. Write code that holds a shared reference into a `Vec` and then pushes to it. Read the error, then fix it by moving the last use earlier.

#### Recap

- `&T` borrows to read; `&mut T` borrows to change. Neither takes ownership.
- Many readers or one writer, never both at the same time.
- A borrow ends at its last use.
- References can never outlive the value they point to.

<a id="lesson-07"></a>
### Lesson 07 — Slices and strings

**Goal:** use slices to refer to part of a collection, and understand `String` versus `&str`.

#### Slices

A **slice** is a reference to a contiguous run of elements: a pointer plus a length.

```rust
let numbers = [10, 20, 30, 40, 50];
let middle: &[i32] = &numbers[1..4];   // [20, 30, 40]
let all = &numbers[..];                // the whole array as a slice
println!("{middle:?} {}", all.len());
```

Write functions that take `&[T]` rather than `&Vec<T>`: they then accept arrays, vectors and parts of either.

```rust
fn sum(values: &[i32]) -> i32 {
    values.iter().sum()
}
sum(&[1, 2, 3]);
sum(&vec![4, 5]);
sum(&numbers[..2]);
```

#### `String` and `&str`

| | `String` | `&str` |
|---|---|---|
| What it is | An owned, growable UTF-8 buffer on the heap | A borrowed slice of UTF-8 bytes |
| Can change? | Yes, if `mut` | No |
| Where from | `String::from`, `.to_string()`, `format!` | String literals, slicing a `String`, `&string` |

```rust
let literal: &str = "hello";              // &'static str: lives in the binary
let mut owned: String = literal.to_string();
owned.push_str(" world");
let view: &str = &owned[0..5];            // "hello"
let also: &str = &owned;                  // &String coerces to &str automatically
```

Rule of thumb: **take `&str` as a parameter, return `String` when you create new text**.

```rust
fn first_word(s: &str) -> &str {
    s.split_whitespace().next().unwrap_or("")
}
```

#### Strings are UTF-8, not arrays of characters

```rust
let word = "Grüße";
println!("{}", word.len());              // 7: bytes, not characters (ü and ß take 2 bytes each)
println!("{}", word.chars().count());    // 5
// let c = word[0];                      // error: strings can't be indexed by integer
for c in word.chars() { print!("{c} "); }
let first = &word[0..1];                 // "G": byte ranges are allowed...
// let bad = &word[0..3];                // ...but panic if they cut a character in half
```

Indexing is banned because "the n-th character" would take linear time and is often not what you mean (a user-perceived character can be several `char`s).

#### Common string operations

```rust
let s = "  Rust is fun  ";
s.trim();                      // "Rust is fun"
s.to_uppercase();              // String
s.contains("is");              // true
s.replace("fun", "fast");      // String
s.split(' ').filter(|w| !w.is_empty()).collect::<Vec<_>>();
let joined = ["a", "b", "c"].join("-");   // "a-b-c"
let built = format!("{}-{}", 1, 2);       // "1-2"
let n: u32 = "42".parse().unwrap();
```

#### Try it

1. Write `fn initials(name: &str) -> String` that turns `"Grace Brewster Hopper"` into `"GBH"`.
2. Print the byte length and character count of `"naïve café"`.
3. Write `fn longest_line(text: &str) -> &str` using `text.lines()`.

#### Recap

- A slice `&[T]` or `&str` is a borrowed view: pointer plus length.
- `String` owns text; `&str` borrows it. Take `&str`, return `String`.
- Strings are UTF-8: `len()` counts bytes; use `chars()` for characters.
- You can't index a string by integer; slice by byte range carefully, or iterate.

## Part III — Modelling data

<a id="lesson-08"></a>
### Lesson 08 — Structs and methods

**Goal:** define your own types with structs, add methods, and derive common traits.

#### Defining and creating structs

```rust
#[derive(Debug, Clone, PartialEq)]
struct User {
    name: String,
    email: String,
    active: bool,
    logins: u32,
}

fn main() {
    let name = String::from("ada");
    let mut user = User {
        email: String::from("ada@example.com"),
        name,                       // field init shorthand: same as name: name
        active: true,
        logins: 0,
    };
    user.logins += 1;               // the whole binding must be `mut` to change a field
    let other = User { email: String::from("b@example.com"), ..user.clone() };  // struct update syntax
    println!("{user:?}\n{other:#?}");   // {:#?} pretty-prints
}
```

`#[derive(...)]` generates trait implementations: `Debug` for `{:?}`, `Clone` for `.clone()`, `PartialEq` for `==`. Other common ones: `Copy`, `Eq`, `Hash`, `PartialOrd`, `Ord`, `Default`.

#### Tuple structs and unit structs

```rust
struct Meters(f64);           // a "newtype": a distinct type around one value
struct Rgb(u8, u8, u8);
struct Marker;                // no fields

let d = Meters(3.5);
println!("{}", d.0);
```

Newtypes stop you from mixing up values with the same representation: a function taking `Meters` won't accept `Seconds`.

#### Methods and associated functions

```rust
#[derive(Debug)]
struct Rect { width: f64, height: f64 }

impl Rect {
    // associated function (no self): a constructor by convention
    fn new(width: f64, height: f64) -> Self {
        Self { width, height }
    }
    fn square(side: f64) -> Self { Self::new(side, side) }

    fn area(&self) -> f64 { self.width * self.height }          // borrows immutably
    fn scale(&mut self, k: f64) { self.width *= k; self.height *= k; }  // borrows mutably
    fn into_tuple(self) -> (f64, f64) { (self.width, self.height) }    // takes ownership
}

fn main() {
    let mut r = Rect::new(2.0, 3.0);
    r.scale(2.0);
    println!("{}", r.area());    // 24
    let (w, h) = r.into_tuple(); // r is moved; can't be used after this
    println!("{w}×{h}");
}
```

The receiver says what a method needs: `&self` to read, `&mut self` to change, `self` to consume. Choose the weakest one that works.

#### Default values

```rust
#[derive(Debug, Default)]
struct Config { verbose: bool, retries: u32, name: String }

let c = Config { retries: 3, ..Default::default() };   // verbose: false, name: ""
```

#### Try it

1. Define `struct Point { x: f64, y: f64 }` with `fn distance(&self, other: &Point) -> f64`.
2. Add `fn origin() -> Self` and derive `Debug`, `Clone`, `Copy`, `PartialEq`. Check that `let p = q;` no longer moves.
3. Make a newtype `Celsius(f64)` with a method `to_fahrenheit(self) -> f64`.

#### Recap

- Structs group named fields; tuple structs and newtypes give distinct types to plain values.
- `impl` blocks hold methods (`self`, `&self`, `&mut self`) and associated functions such as `new`.
- `#[derive]` generates `Debug`, `Clone`, `PartialEq`, `Default` and more.
- Mutability belongs to the binding: the whole struct is `mut` or not.

<a id="lesson-09"></a>
### Lesson 09 — Enums and pattern matching

**Goal:** model "one of several things" with enums, handle every case with `match`, and use `Option` instead of null.

#### Enums carry data

```rust
#[derive(Debug)]
enum Shape {
    Circle { radius: f64 },
    Rect { w: f64, h: f64 },
    Triangle(f64, f64, f64),
    Empty,
}

impl Shape {
    fn area(&self) -> f64 {
        match self {
            Shape::Circle { radius } => std::f64::consts::PI * radius * radius,
            Shape::Rect { w, h } => w * h,
            Shape::Triangle(a, b, c) => {
                let s = (a + b + c) / 2.0;          // Heron's formula
                (s * (s - a) * (s - b) * (s - c)).sqrt()
            }
            Shape::Empty => 0.0,
        }
    }
}
```

Each variant can hold different data. A value of type `Shape` is exactly one variant at a time.

#### `match` is exhaustive

If you forget a variant, the code doesn't compile. Adding a variant later makes the compiler list every `match` that needs updating, which is one of Rust's biggest refactoring aids.

```rust
fn describe(n: i32) -> &'static str {
    match n {
        0 => "zero",
        1 | 2 | 3 => "small",          // several patterns
        4..=9 => "medium",             // inclusive range
        x if x < 0 => "negative",      // guard
        _ => "large",                  // everything else
    }
}
```

#### `Option<T>`: there is no null

```rust
enum Option<T> { Some(T), None }      // defined in the standard library
```

```rust
fn find_even(v: &[i32]) -> Option<i32> {
    for &x in v {
        if x % 2 == 0 { return Some(x); }
    }
    None
}

match find_even(&[1, 3, 4]) {
    Some(n) => println!("found {n}"),
    None => println!("none"),
}
```

You can't use an `Option<i32>` as an `i32` by accident: the type forces you to handle `None`.

#### Shorter forms: `if let`, `let else`, and helpers

```rust
let maybe = Some(5);

if let Some(n) = maybe {                  // one pattern, ignore the rest
    println!("{n}");
}

fn parse_port(s: &str) -> u16 {
    let Ok(port) = s.parse::<u16>() else {   // let-else: bind or leave
        return 8080;
    };
    port
}

// if-let chains (2024 edition): combine patterns and conditions with &&
if let Some(n) = maybe && n > 3 {
    println!("big {n}");
}

let doubled = maybe.map(|n| n * 2);       // Some(10)
let value = maybe.unwrap_or(0);           // 5, or 0 for None
let checked = maybe.filter(|n| *n > 10);  // None
```

#### Try it

1. Write `enum Command { Quit, Move { x: i32, y: i32 }, Say(String) }` and a function that prints a description of each.
2. Write `fn divide(a: f64, b: f64) -> Option<f64>` returning `None` for `b == 0.0`, and chain `.map` and `.unwrap_or` on its result.
3. Add a variant to `Shape` and see where the compiler sends you.

#### Recap

- Enum variants can carry different data; a value is one variant at a time.
- `match` must cover every case; use `_` for "everything else", guards for conditions.
- `Option<T>` replaces null; you must handle `None` before using the value.
- `if let`, `let ... else` and `if let` chains are shorthands for single-pattern matches.

<a id="lesson-10"></a>
### Lesson 10 — Error handling

**Goal:** tell recoverable errors from bugs, return `Result`, and propagate errors with `?`.

#### Two kinds of failure

- **Unrecoverable**: a bug, a broken invariant. Use `panic!` (or `unwrap`, `expect`, indexing out of bounds). The thread unwinds and, in `main`, the program exits with a message.
- **Recoverable**: a missing file, bad input, a network error. Return `Result<T, E>` and let the caller decide.

```rust
enum Result<T, E> { Ok(T), Err(E) }
```

#### Returning and handling `Result`

```rust
use std::fs;
use std::io;

fn read_config(path: &str) -> Result<String, io::Error> {
    fs::read_to_string(path)
}

fn main() {
    match read_config("app.toml") {
        Ok(text) => println!("{} bytes", text.len()),
        Err(e) if e.kind() == io::ErrorKind::NotFound => println!("no config, using defaults"),
        Err(e) => eprintln!("failed: {e}"),
    }
}
```

#### The `?` operator

`?` returns early with the error if there is one, or unwraps the `Ok` value:

```rust
use std::num::ParseIntError;

fn sum_of(a: &str, b: &str) -> Result<i32, ParseIntError> {
    let x: i32 = a.trim().parse()?;     // on Err: return Err(e) from sum_of
    let y: i32 = b.trim().parse()?;
    Ok(x + y)
}
```

`?` also converts the error with `From`, so one function can propagate several error types into a common one. It works on `Option` too, in functions that return `Option`.

#### Your own error type

```rust
use std::fmt;

#[derive(Debug)]
enum ConfigError {
    Io(std::io::Error),
    BadPort(std::num::ParseIntError),
}

impl fmt::Display for ConfigError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            ConfigError::Io(e) => write!(f, "could not read config: {e}"),
            ConfigError::BadPort(e) => write!(f, "invalid port: {e}"),
        }
    }
}
impl std::error::Error for ConfigError {}

impl From<std::io::Error> for ConfigError {
    fn from(e: std::io::Error) -> Self { ConfigError::Io(e) }
}
impl From<std::num::ParseIntError> for ConfigError {
    fn from(e: std::num::ParseIntError) -> Self { ConfigError::BadPort(e) }
}

fn load_port(path: &str) -> Result<u16, ConfigError> {
    let text = std::fs::read_to_string(path)?;   // io::Error → ConfigError via From
    let port = text.trim().parse::<u16>()?;      // ParseIntError → ConfigError
    Ok(port)
}
```

In real projects, the **thiserror** crate derives this boilerplate for libraries, and **anyhow** gives applications one catch-all error type with context:

```rust
// application code with anyhow
use anyhow::{Context, Result};

fn main() -> Result<()> {
    let text = std::fs::read_to_string("app.toml").context("reading app.toml")?;
    println!("{text}");
    Ok(())
}
```

#### `unwrap` and `expect`

`unwrap()` panics on `Err`/`None`. It is fine in tests, prototypes and when failure would be a bug. Prefer `expect("why this can't fail")` so the panic message explains the assumption.

#### Try it

1. Write `fn average(path: &str) -> Result<f64, Box<dyn std::error::Error>>` that reads numbers, one per line, and returns their mean. Use `?` everywhere.
2. Change `main` to return `Result<(), Box<dyn std::error::Error>>` and use `?` inside it.
3. Write a function returning `Option<char>` that uses `?` to get the first character of the second word of a string.

#### Recap

- `panic!` for bugs; `Result<T, E>` for failures the caller should handle.
- `?` propagates errors (converting them with `From`) and works on `Option` too.
- Define an error enum with `Display` and `Error`, or use thiserror (libraries) and anyhow (applications).
- `expect` beats `unwrap`: it documents why failure is impossible.

<a id="lesson-11"></a>
### Lesson 11 — Collections

**Goal:** use `Vec`, `HashMap` and `HashSet`, and know which collection fits which job.

#### `Vec<T>`

```rust
let mut v: Vec<i32> = Vec::new();
v.push(3);
v.push(1);
let mut w = vec![5, 4, 3];          // the vec! macro
w.sort();                           // [3, 4, 5]
w.extend([6, 7]);
let last = w.pop();                 // Some(7)
let third = w[2];                   // panics if out of bounds
let maybe = w.get(10);              // None instead of a panic
w.retain(|&x| x % 2 == 1);          // keep odd numbers
w.dedup();                          // remove consecutive duplicates
println!("{w:?} len={} cap={}", w.len(), w.capacity());
```

A `Vec` stores its elements contiguously on the heap and grows by reallocating to a larger buffer (currently double the size) when full. If you know the size, `Vec::with_capacity(n)` avoids the reallocations.

#### `HashMap<K, V>`

```rust
use std::collections::HashMap;

let text = "the cat and the hat";
let mut counts: HashMap<&str, usize> = HashMap::new();
for word in text.split_whitespace() {
    *counts.entry(word).or_insert(0) += 1;    // the entry API: insert-or-update in one lookup
}
println!("{}", counts["the"]);                // 2 (panics if missing)
if let Some(n) = counts.get("dog") { println!("{n}"); }
counts.remove("and");
for (word, n) in &counts {                    // iteration order is unspecified
    println!("{word}: {n}");
}
```

Keys must implement `Eq` and `Hash`. Inserting an owned key (`String`) moves it into the map.

#### `HashSet<T>` and ordered collections

```rust
use std::collections::{BTreeMap, HashSet};

let a: HashSet<i32> = [1, 2, 3].into_iter().collect();
let b: HashSet<i32> = [2, 3, 4].into_iter().collect();
let both: HashSet<_> = a.intersection(&b).collect();   // {2, 3}

let mut sorted = BTreeMap::new();      // keys kept in order
sorted.insert("b", 2);
sorted.insert("a", 1);
println!("{sorted:?}");                // {"a": 1, "b": 2}
```

#### Choosing a collection

| Need | Use |
|---|---|
| A list, push/pop at the end, index | `Vec<T>` |
| A queue or deque, push/pop at both ends | `VecDeque<T>` |
| Look up by key | `HashMap<K, V>` (`BTreeMap` if you need order or range queries) |
| Membership, uniqueness | `HashSet<T>` / `BTreeSet<T>` |
| Always take the smallest or largest | `BinaryHeap<T>` (a max-heap; wrap in `Reverse` for min) |

#### Try it

1. Count the letters in a sentence with a `HashMap<char, usize>`, ignoring spaces, and print them sorted by letter.
2. Given two `Vec<&str>` of names, print the names that appear in both, using `HashSet`.
3. Use `VecDeque` to simulate a queue: push five numbers, pop two from the front, push one more, print.

#### Recap

- `Vec` is the default list; `get` returns `Option`, indexing panics.
- `HashMap`'s entry API updates or inserts in one lookup.
- Hash collections are unordered; `BTree` collections keep keys sorted.
- Pick by access pattern: index, key, membership, both ends, or priority.

## Part IV — Abstraction

<a id="lesson-12"></a>
### Lesson 12 — Traits

**Goal:** define shared behaviour with traits, implement standard traits, and use trait objects.

#### Defining and implementing a trait

```rust
trait Summary {
    fn author(&self) -> String;
    fn summarize(&self) -> String {               // default implementation
        format!("(Read more from {}...)", self.author())
    }
}

struct Post { user: String, text: String }
struct Article { title: String, by: String }

impl Summary for Post {
    fn author(&self) -> String { format!("@{}", self.user) }
    fn summarize(&self) -> String { format!("{}: {}", self.author(), self.text) }
}

impl Summary for Article {
    fn author(&self) -> String { self.by.clone() }   // uses the default summarize
}
```

A trait is like an interface: a set of methods a type promises to have. Unlike interfaces in many languages, you can implement your trait for types you didn't write (including `i32` or `Vec<T>`), and implement standard traits for your types.

**The orphan rule:** you can implement a trait for a type only if the trait or the type is defined in your crate. That keeps two crates from providing conflicting implementations.

#### Using traits as parameters

```rust
fn notify(item: &impl Summary) {          // any type that implements Summary
    println!("Breaking! {}", item.summarize());
}
```

#### Standard traits worth knowing

| Trait | Gives you |
|---|---|
| `Debug`, `Display` | `{:?}` and `{}` formatting |
| `Clone`, `Copy` | `.clone()`, implicit copies |
| `PartialEq`, `Eq`, `PartialOrd`, `Ord` | `==`, `<`, sorting |
| `Hash` | Use as a `HashMap` key |
| `Default` | `T::default()` |
| `From` / `Into` | Conversions (`into()` comes free with `From`) |
| `Iterator` | `for` loops and all iterator adapters |
| `Drop` | Cleanup when a value goes out of scope |

```rust
use std::fmt;

struct Point { x: i32, y: i32 }

impl fmt::Display for Point {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "({}, {})", self.x, self.y)
    }
}

impl From<(i32, i32)> for Point {
    fn from((x, y): (i32, i32)) -> Self { Point { x, y } }
}

let p: Point = (1, 2).into();
println!("{p}");                // (1, 2); also gives p.to_string()
```

#### Trait objects: `dyn Trait`

When you need a collection of different types that share a trait, use a **trait object**:

```rust
let items: Vec<Box<dyn Summary>> = vec![
    Box::new(Post { user: "ann".into(), text: "hi".into() }),
    Box::new(Article { title: "Rust".into(), by: "Bo".into() }),
];
for item in &items {
    println!("{}", item.summarize());    // which method runs is decided at runtime
}
```

`impl Trait` (static dispatch) generates specialised code per type; `dyn Trait` (dynamic dispatch) uses one copy and a vtable lookup per call. Lesson 13 and the deep dive go further.

#### Try it

1. Define `trait Area { fn area(&self) -> f64; }` and implement it for `Circle` and `Square`. Sum the areas of a `Vec<Box<dyn Area>>`.
2. Implement `Display` for a `Temperature(f64)` so it prints as `21.5°C`.
3. Implement `From<&str>` for a `Username` newtype and create one with `.into()`.

#### Recap

- A trait declares methods; types implement them; methods can have defaults.
- The orphan rule: you own the trait or the type.
- `impl Trait` parameters are static dispatch; `dyn Trait` is runtime dispatch through a vtable.
- Implement standard traits (`Display`, `From`, ...) so your types fit the ecosystem.

<a id="lesson-13"></a>
### Lesson 13 — Generics

**Goal:** write functions and types that work for many types, constrained by trait bounds.

#### Generic functions

```rust
fn largest<T: PartialOrd + Copy>(items: &[T]) -> T {
    let mut max = items[0];
    for &item in items {
        if item > max { max = item; }
    }
    max
}

largest(&[3, 7, 2]);        // 7
largest(&[1.5, 0.2]);       // 1.5
largest(&['x', 'b']);       // 'x'
```

`T: PartialOrd + Copy` is a **trait bound**: `T` can be any type that can be compared and copied. Without the bound, `item > max` wouldn't compile, because not every type supports `>`.

#### `where` clauses

When bounds get long, move them to a `where` clause:

```rust
use std::fmt::Debug;
use std::hash::Hash;

fn report<K, V>(map: &std::collections::HashMap<K, V>)
where
    K: Debug + Eq + Hash,
    V: Debug,
{
    for (k, v) in map { println!("{k:?} => {v:?}"); }
}
```

#### Generic structs, enums and impls

```rust
#[derive(Debug)]
struct Pair<T> { a: T, b: T }

impl<T: PartialOrd> Pair<T> {
    fn larger(&self) -> &T {
        if self.a > self.b { &self.a } else { &self.b }
    }
}

impl Pair<f64> {                 // methods only for one concrete type
    fn mean(&self) -> f64 { (self.a + self.b) / 2.0 }
}
```

`Option<T>`, `Result<T, E>`, `Vec<T>` and `HashMap<K, V>` are all ordinary generic types.

#### Generics cost nothing at runtime

The compiler **monomorphizes** generic code: it generates a separate copy for each concrete type used, so `largest::<i32>` is as fast as a hand-written `i32` version. The trade-off is compile time and binary size. When you'd rather have one copy, use `dyn Trait`.

#### Returning `impl Trait`

```rust
fn evens(limit: u32) -> impl Iterator<Item = u32> {
    (0..limit).filter(|n| n % 2 == 0)
}
```

The caller knows only "some iterator of `u32`", and the real (unnameable) type stays private.

#### Associated types and const generics, briefly

```rust
// Associated type: each implementation picks one Item type
trait Container {
    type Item;
    fn first(&self) -> Option<&Self::Item>;
}

// Const generics: a value as a type parameter
fn sum_array<const N: usize>(values: [i32; N]) -> i32 {
    values.iter().sum()
}
sum_array([1, 2, 3]);   // N = 3
```

#### Try it

1. Write `fn print_all<T: std::fmt::Display>(items: &[T])`.
2. Write a generic `Stack<T>` with `push`, `pop -> Option<T>` and `peek -> Option<&T>`.
3. Write a function returning `impl Iterator<Item = u64>` that yields the first `n` square numbers.

#### Recap

- Generics are type parameters; trait bounds say what the type must support.
- Use `where` clauses for readability.
- Monomorphization makes generics zero-cost at runtime.
- `impl Trait` in return position hides a concrete type; `dyn Trait` gives runtime polymorphism.

<a id="lesson-14"></a>
### Lesson 14 — Lifetimes

**Goal:** read and write lifetime annotations, and know when the compiler infers them for you.

#### What a lifetime is

A **lifetime** is the region of code where a reference is valid. The compiler checks that no reference outlives the value it points to. Usually it works this out alone; you annotate only when a function's signature is ambiguous.

```rust
fn longest(a: &str, b: &str) -> &str {       // error[E0106]: missing lifetime specifier
    if a.len() > b.len() { a } else { b }
}
```

The returned reference comes from `a` or `b`, so the caller needs to know how long it is valid. Say so with a lifetime parameter:

```rust
fn longest<'a>(a: &'a str, b: &'a str) -> &'a str {
    if a.len() > b.len() { a } else { b }
}
```

Read it as: "for some region `'a` during which both `a` and `b` are valid, the result is valid for `'a` too". Annotations don't change how long anything lives; they describe relationships so the compiler can check callers:

```rust
let outer = String::from("long string");
let result;
{
    let inner = String::from("xyz");
    result = longest(&outer, &inner);
    println!("{result}");    // fine: inner is still alive
}
// println!("{result}");     // error: `inner` does not live long enough
```

#### Elision: when you don't write them

Three rules let you skip most annotations:

1. Each reference parameter gets its own lifetime.
2. If there is exactly one input lifetime, the output gets it: `fn first(s: &str) -> &str`.
3. In methods with `&self` or `&mut self`, the output gets `self`'s lifetime.

If the rules don't determine the output lifetime, you must annotate.

#### Structs that hold references

```rust
struct Excerpt<'a> {
    part: &'a str,        // the struct can't outlive the text it points into
}

impl<'a> Excerpt<'a> {
    fn part(&self) -> &str { self.part }     // elision rule 3
}

let novel = String::from("Call me Ishmael. Some years ago...");
let first = novel.split('.').next().unwrap();
let e = Excerpt { part: first };
```

If a struct holding references gets awkward, it is often simpler to make it own its data (`String` instead of `&str`).

#### `'static`

`'static` means "valid for the whole program". String literals are `&'static str`. A bound `T: 'static` means `T` contains no short-lived references (an owned `String` qualifies), which is why `std::thread::spawn` requires it: the thread may outlive the caller.

#### Try it

1. Write `fn first_word<'a>(s: &'a str) -> &'a str`, then remove the annotations and check that elision handles it.
2. Write `fn pick<'a, 'b>(a: &'a str, _b: &'b str) -> &'a str`. Why does it only need `'a` on the output?
3. Make a struct `Parser<'a> { input: &'a str, pos: usize }` with a method `fn next_word(&mut self) -> Option<&'a str>`.

#### Recap

- Lifetimes name how long references are valid; annotations describe relationships, they don't extend anything.
- Elision covers single-input functions and `&self` methods.
- Structs holding references need lifetime parameters, and can't outlive their data.
- `'static` means valid for the whole program; `T: 'static` means "owns its data".

<a id="lesson-15"></a>
### Lesson 15 — Closures and iterators

**Goal:** write closures, use iterator adapters, and understand why iterator chains are fast.

#### Closures

```rust
let add = |a: i32, b: i32| a + b;          // types usually inferred
let square = |x| x * x;
let offset = 10;
let shift = |x| x + offset;                // captures `offset` from the environment
println!("{} {} {}", add(1, 2), square(4), shift(5));
```

Closures capture variables in the least demanding way the body allows:

| The body... | Captures | Closure implements |
|---|---|---|
| only reads | `&T` | `Fn` |
| changes a captured variable | `&mut T` | `FnMut` |
| moves a captured value out (or drops it) | `T` | `FnOnce` |

```rust
let mut count = 0;
let mut inc = || count += 1;      // FnMut: needs `let mut inc`
inc(); inc();
println!("{count}");              // 2

let name = String::from("ann");
let consume = move || name;       // `move` forces capture by value
let n = consume();                // FnOnce: can be called once
```

Use `move` when the closure must outlive the current scope, for example when it is sent to another thread.

#### Iterators

An iterator produces a sequence of values through `next()`. Three ways to get one from a collection:

```rust
let v = vec![1, 2, 3];
v.iter();        // yields &i32: borrows
// v.iter_mut(); // yields &mut i32
v.into_iter();   // yields i32: consumes v
```

#### Adapters and consumers

Adapters are **lazy**: nothing happens until a consumer pulls values through.

```rust
let words = ["apple", "bob", "kayak", "rust", "level"];

let palindromes: Vec<String> = words
    .iter()
    .filter(|w| w.chars().eq(w.chars().rev()))
    .map(|w| w.to_uppercase())
    .collect();                       // ["BOB", "KAYAK", "LEVEL"]

let total_len: usize = words.iter().map(|w| w.len()).sum();
let has_long = words.iter().any(|w| w.len() > 4);
let first_r = words.iter().position(|w| w.starts_with('r'));   // Some(3)
let (short, long): (Vec<&str>, Vec<&str>) = words.iter().partition(|w| w.len() <= 4);
let numbered: Vec<(usize, &&str)> = words.iter().enumerate().collect();
let pairs: Vec<(i32, char)> = [1, 2].into_iter().zip(['a', 'b']).collect();
let product = (1..=5).fold(1, |acc, n| acc * n);   // 120
```

| Adapters (lazy) | Consumers (run the chain) |
|---|---|
| `map`, `filter`, `filter_map`, `flat_map` | `collect`, `sum`, `product`, `count` |
| `take`, `skip`, `take_while`, `skip_while` | `fold`, `reduce`, `for_each` |
| `enumerate`, `zip`, `chain`, `rev` | `any`, `all`, `find`, `position` |
| `peekable`, `step_by`, `cycle`, `inspect` | `min`, `max`, `min_by_key`, `max_by` |

Slices add `windows(n)` and `chunks(n)`, which return iterators over overlapping and non-overlapping runs.

#### Why iterator chains are fast

Each adapter is a small struct wrapping the previous one, and closures are inlined. After optimisation, a chain like `filter().map().sum()` compiles to the same loop you'd write by hand, without bounds checks on each element. This is what "zero-cost abstraction" means.

#### Writing your own iterator

```rust
struct Countdown(u32);

impl Iterator for Countdown {
    type Item = u32;
    fn next(&mut self) -> Option<u32> {
        if self.0 == 0 { return None; }
        self.0 -= 1;
        Some(self.0 + 1)
    }
}

let v: Vec<u32> = Countdown(3).collect();   // [3, 2, 1]
let doubled: u32 = Countdown(3).map(|n| n * 2).sum();   // 12: every adapter works
```

#### Try it

1. From `1..=100`, collect the squares of the numbers divisible by 3 into a `Vec`.
2. Given `Vec<&str>` of `"name:score"` strings, parse them with `filter_map` (skipping bad lines) and find the highest score with `max_by_key`.
3. Write a `Fibonacci` iterator and print the first 10 values with `.take(10)`.

#### Recap

- Closures capture by reference, mutable reference or value, giving `Fn`, `FnMut` or `FnOnce`; `move` forces by-value capture.
- `iter()`, `iter_mut()` and `into_iter()` borrow, borrow mutably or consume.
- Adapters are lazy; consumers drive the chain.
- Iterator chains compile to plain loops: use them freely.

## Part V — Real programs

<a id="lesson-16"></a>
### Lesson 16 — Modules, crates and packages

**Goal:** organise code into modules and files, control visibility, and use external crates.

#### Vocabulary

- A **package** is what `Cargo.toml` describes. It contains one or more crates.
- A **crate** is one compilation unit: a binary (`src/main.rs`) or a library (`src/lib.rs`).
- A **module** is a namespace inside a crate, declared with `mod`.

#### Modules and visibility

Everything is **private by default** to its module. `pub` makes it visible to the parent:

```rust
// src/lib.rs
pub mod shapes {
    pub struct Circle {
        pub radius: f64,       // fields need their own `pub`
        id: u32,               // private field: users can't build a Circle literal
    }

    impl Circle {
        pub fn new(radius: f64) -> Self { Circle { radius, id: next_id() } }
    }

    fn next_id() -> u32 { 1 }  // private helper
}

pub use shapes::Circle;        // re-export: users write `mycrate::Circle`
```

Other visibilities: `pub(crate)` (anywhere in this crate), `pub(super)` (the parent module).

#### Modules in files

```text
src/
├── main.rs          // mod network;  mod config;
├── config.rs        // the `config` module
└── network/
    ├── mod.rs       // or src/network.rs: the `network` module
    └── client.rs    // `network::client`, declared with `pub mod client;` in network
```

`mod config;` tells the compiler to load `config.rs`. Files are not modules until a `mod` declaration includes them.

#### Paths and `use`

```rust
use std::collections::HashMap;
use std::io::{self, Read, Write};        // several items; `self` is `std::io`
use crate::shapes::Circle;               // `crate::` starts at your crate root
use super::helpers;                      // the parent module
use std::fmt::Result as FmtResult;       // rename to avoid a clash
```

Convention: bring functions in by their module (`use std::fs; fs::read(...)`), and types by their name (`use std::collections::HashMap;`).

#### External crates

```bash
cargo add serde --features derive
cargo add rand
```

```toml
[dependencies]
serde = { version = "1", features = ["derive"] }
rand = "0.10"
```

Cargo resolves versions with semantic versioning (`"1"` means `>=1.0.0, <2.0.0`) and records the exact versions in `Cargo.lock`. Commit `Cargo.lock` for applications. Find crates on **crates.io** and their documentation on **docs.rs**.

#### A binary and a library together

A common layout is a thin `main.rs` that calls into `lib.rs`, so the logic is testable and reusable:

```rust
// src/main.rs
fn main() {
    if let Err(e) = wordcount::run(std::env::args().skip(1).collect()) {
        eprintln!("error: {e}");
        std::process::exit(1);
    }
}
```

#### Try it

1. Create a library crate with a `geometry` module containing a private helper and a public function. Try to call the helper from `main.rs`.
2. Move the module into its own file.
3. Add the `rand` crate and print a random number between 1 and 6 (`use rand::RngExt;` then `rand::rng().random_range(1..=6)`).

#### Recap

- Package ⊃ crates ⊃ modules. `main.rs` and `lib.rs` are crate roots.
- Items are private by default; `pub`, `pub(crate)` and `pub(super)` open them up.
- `mod name;` loads `name.rs` or `name/mod.rs`; `use` brings paths into scope.
- `cargo add` manages dependencies; `Cargo.lock` pins exact versions.

<a id="lesson-17"></a>
### Lesson 17 — Testing

**Goal:** write unit, integration and documentation tests, and run them with Cargo.

#### Unit tests

Unit tests live next to the code, in a `tests` module compiled only for `cargo test`:

```rust
pub fn is_leap(year: u32) -> bool {
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

#[cfg(test)]
mod tests {
    use super::*;               // the parent module's items, private ones included

    #[test]
    fn century_years() {
        assert!(!is_leap(1900));
        assert!(is_leap(2000));
    }

    #[test]
    fn ordinary_years() {
        assert_eq!(is_leap(2024), true, "2024 is divisible by 4");
        assert_ne!(is_leap(2023), true);
    }

    #[test]
    #[should_panic(expected = "divide by zero")]
    fn panics() {
        let zero = std::hint::black_box(0);   // hide the 0: rustc rejects a division it can see will panic
        let _ = 1 / zero;
    }

    #[test]
    fn can_use_result() -> Result<(), String> {
        if is_leap(2000) { Ok(()) } else { Err("2000 is a leap year".into()) }
    }
}
```

#### Running tests

```bash
cargo test                       # everything
cargo test century               # tests whose name contains "century"
cargo test -- --nocapture        # show println! output from passing tests
cargo test -- --test-threads=1   # run one at a time (tests run in parallel by default)
cargo test --doc                 # only documentation tests
```

#### Integration tests

Files in `tests/` are compiled as separate crates that use your library like any other user, through its public API:

```rust
// tests/leap.rs
use calendar::is_leap;

#[test]
fn public_api_works() {
    assert!(is_leap(2400));
}
```

#### Documentation tests

Code blocks in `///` doc comments are compiled and run by `cargo test`, so examples in your docs can't rot:

```rust
/// Returns true for leap years in the Gregorian calendar.
///
/// ```
/// assert!(calendar::is_leap(2000));
/// assert!(!calendar::is_leap(1900));
/// ```
pub fn is_leap(year: u32) -> bool { /* ... */ }
```

#### Good habits

- Test behaviour through public functions; keep private-function tests for tricky internals.
- One reason to fail per test, with a name that says what broke.
- `assert_eq!(left, right)` prints both values on failure; plain `assert!` doesn't.
- Write the test for a bug before fixing it.

#### Try it

1. Write `fn fizzbuzz(n: u32) -> String` and four unit tests (number, Fizz, Buzz, FizzBuzz).
2. Add a doc test to it and run `cargo test --doc`.
3. Move one test into `tests/` and make it compile by making the function `pub` in `lib.rs`.

#### Recap

- `#[cfg(test)] mod tests` with `#[test]` functions for unit tests.
- `assert!`, `assert_eq!`, `assert_ne!`, `#[should_panic]`, or return `Result`.
- `tests/` holds integration tests against the public API.
- Doc examples are tests too.

<a id="lesson-18"></a>
### Lesson 18 — Smart pointers

**Goal:** know when to use `Box`, `Rc`, `Arc`, `RefCell` and `Cell`.

A **smart pointer** owns data and adds behaviour: heap allocation, reference counting, or checked mutation. `String` and `Vec` are smart pointers too.

#### `Box<T>`: one owner, on the heap

```rust
let b = Box::new(5);                     // the i32 lives on the heap
println!("{}", *b + 1);                  // deref with *

// Recursive types need indirection: their size would otherwise be infinite
#[derive(Debug)]
enum List {
    Cons(i32, Box<List>),
    Nil,
}
use List::{Cons, Nil};
let list = Cons(1, Box::new(Cons(2, Box::new(Nil))));
```

Use `Box` for recursive types, for large values you want to move cheaply, and for trait objects (`Box<dyn Trait>`).

#### `Rc<T>`: shared ownership, one thread

```rust
use std::rc::Rc;

let shared = Rc::new(String::from("config"));
let a = Rc::clone(&shared);          // increments a counter, doesn't copy the String
let b = Rc::clone(&shared);
println!("{}", Rc::strong_count(&shared));   // 3
drop(a);
println!("{}", Rc::strong_count(&shared));   // 2
// the String is freed when the last Rc is dropped
```

`Rc` gives shared, **read-only** access. It is not thread-safe; the thread-safe version is `Arc` (lesson 19).

#### `RefCell<T>`: mutation checked at runtime

Sometimes you need to change something through a shared reference. `RefCell` moves the borrowing rules from compile time to runtime:

```rust
use std::cell::RefCell;
use std::rc::Rc;

#[derive(Debug)]
struct Account { balance: i64 }

let account = Rc::new(RefCell::new(Account { balance: 100 }));
let owner = Rc::clone(&account);
let bank = Rc::clone(&account);

bank.borrow_mut().balance -= 30;           // mutable borrow, released at the end of the statement
println!("{}", owner.borrow().balance);    // 70

let r1 = account.borrow_mut();
// let r2 = account.borrow_mut();          // compiles, but PANICS: already mutably borrowed
drop(r1);
```

`Rc<RefCell<T>>` is the standard single-threaded pattern for shared, mutable data. For `Copy` values, `Cell<T>` is lighter: `get()` and `set()` with no borrow tracking.

#### Reference cycles and `Weak`

Two `Rc`s pointing at each other never reach a count of zero, so they leak. Break cycles with `Weak`, a non-owning pointer:

```rust
use std::rc::{Rc, Weak};
use std::cell::RefCell;

struct Node {
    parent: RefCell<Weak<Node>>,          // child → parent: weak
    children: RefCell<Vec<Rc<Node>>>,     // parent → child: strong
}
// later: node.parent.borrow().upgrade() gives Option<Rc<Node>>
```

#### Choosing

| Need | Use |
|---|---|
| Heap allocation, single owner, recursive type, trait object | `Box<T>` |
| Several owners, one thread, read-only | `Rc<T>` |
| Several owners, several threads | `Arc<T>` |
| Mutate through `&` (one thread) | `RefCell<T>`, or `Cell<T>` for `Copy` types |
| Mutate through `&` (threads) | `Mutex<T>`, `RwLock<T>`, atomics |
| Point back without owning | `Weak<T>` |

#### Try it

1. Build the `List` above and write a recursive `fn sum(list: &List) -> i32`.
2. Share a `Rc<RefCell<Vec<String>>>` between two structs and push to it from both.
3. Trigger the double `borrow_mut` panic, then fix it by limiting the first borrow's scope.

#### Recap

- `Box`: single owner on the heap; needed for recursive types and `dyn Trait`.
- `Rc`/`Arc`: shared ownership by reference counting; `Arc` is thread-safe.
- `RefCell`/`Cell`: interior mutability, checked at runtime.
- Break `Rc` cycles with `Weak`.

<a id="lesson-19"></a>
### Lesson 19 — Threads and shared state

**Goal:** run code on several threads, pass messages, and share state safely.

#### Spawning threads

```rust
use std::thread;

let data = vec![1, 2, 3];
let handle = thread::spawn(move || {      // `move`: the thread takes ownership of `data`
    data.iter().sum::<i32>()
});
let total = handle.join().unwrap();       // wait; Err if the thread panicked
println!("{total}");
```

The closure must be `'static` (own everything it uses) because the thread may outlive the function that spawned it. `move` does that.

#### Scoped threads borrow safely

```rust
use std::thread;

let numbers = vec![1, 2, 3, 4];
let (left, right) = numbers.split_at(2);
let (a, b) = thread::scope(|s| {
    let h1 = s.spawn(|| left.iter().sum::<i32>());   // borrows: no move needed
    let h2 = s.spawn(|| right.iter().sum::<i32>());
    (h1.join().unwrap(), h2.join().unwrap())
});                                                  // all threads are joined here
println!("{}", a + b);
```

#### Message passing with channels

```rust
use std::sync::mpsc;      // multiple producer, single consumer
use std::thread;

let (tx, rx) = mpsc::channel();
for id in 0..3 {
    let tx = tx.clone();
    thread::spawn(move || {
        tx.send(format!("worker {id} done")).unwrap();
    });
}
drop(tx);                         // close our copy, so the loop below ends
for message in rx {               // blocks until all senders are dropped
    println!("{message}");
}
```

Sending moves the value to the receiver, so two threads never use it at once.

#### Shared state: `Arc<Mutex<T>>`

```rust
use std::sync::{Arc, Mutex};
use std::thread;

let counter = Arc::new(Mutex::new(0));
let mut handles = vec![];
for _ in 0..8 {
    let counter = Arc::clone(&counter);
    handles.push(thread::spawn(move || {
        for _ in 0..1000 {
            *counter.lock().unwrap() += 1;   // the guard unlocks when dropped
        }
    }));
}
for h in handles { h.join().unwrap(); }
println!("{}", *counter.lock().unwrap());    // 8000
```

- `Arc` lets several threads own the mutex.
- `Mutex` lets one thread at a time change the value; `lock()` returns a guard that unlocks when dropped.
- `RwLock` allows many readers or one writer. For a single counter or flag, atomics (`AtomicUsize`) are cheaper.

#### `Send` and `Sync`: why data races don't compile

- `Send`: a value can be moved to another thread.
- `Sync`: a value can be shared (`&T`) between threads.

The compiler implements them automatically for types whose fields are `Send`/`Sync`. `Rc` is neither, and `RefCell` is `Send` but not `Sync` (it can move to another thread but can't be shared), so this fails to compile instead of racing:

```rust
let rc = std::rc::Rc::new(5);
// std::thread::spawn(move || println!("{rc}"));   // error[E0277]: `Rc<i32>` cannot be sent between threads safely
```

This is Rust's "fearless concurrency": data races are compile errors in safe code. Deadlocks and logic races are still possible, so keep lock scopes short.

#### Try it

1. Split a vector of 1,000,000 numbers into four chunks and sum them on four scoped threads.
2. Build a pipeline: one thread sends the numbers 1–10 over a channel, another squares them and sends them to the main thread, which prints them.
3. Replace `Arc<Mutex<i32>>` in the counter example with `Arc<AtomicUsize>` and `fetch_add`.

#### Recap

- `thread::spawn` needs `move` and `'static` data; `thread::scope` lets threads borrow.
- Channels move values between threads.
- `Arc<Mutex<T>>` shares mutable state; the guard unlocks on drop.
- `Send` and `Sync` turn data races into compile errors.

<a id="lesson-20"></a>
### Lesson 20 — Async basics and a final project

**Goal:** understand what `async`/`.await` does, and put the course together in a small command-line program.

#### Async in one page

Threads are good for CPU work. For thousands of concurrent waits (network requests, timers), threads are expensive. **Async** lets one thread juggle many tasks, switching whenever a task is waiting.

```rust
// Cargo.toml: tokio = { version = "1", features = ["full"] }
use std::time::Duration;

async fn fetch(id: u32) -> String {
    tokio::time::sleep(Duration::from_millis(100)).await;   // yields while waiting
    format!("result {id}")
}

#[tokio::main]
async fn main() {
    let (a, b) = tokio::join!(fetch(1), fetch(2));   // both run concurrently: ~100 ms total
    println!("{a}, {b}");

    let handle = tokio::spawn(fetch(3));              // a task that runs on the runtime
    println!("{}", handle.await.unwrap());
}
```

Key facts:

- An `async fn` returns a **future**, a value describing work. Nothing runs until it is `.await`ed (or spawned).
- `.await` pauses the current task until the future is ready, letting the runtime run other tasks meanwhile.
- The standard library defines futures but has **no runtime**. Tokio is the most common one.
- Don't block inside async code (`std::thread::sleep`, heavy loops): it stalls every task on that thread. Use `tokio::task::spawn_blocking` for blocking work.

The deep dive covers how futures work underneath.

#### Final project: `wc-lite`

Write a word-frequency tool that uses most of this course:

```text
$ wc-lite --top 3 book.txt
the     1204
and      633
of       601
```

```rust
// src/lib.rs
use std::collections::HashMap;
use std::error::Error;
use std::fs;

pub struct Config {
    pub path: String,
    pub top: usize,
}

impl Config {
    pub fn parse(args: &[String]) -> Result<Config, String> {
        let mut top = 10;
        let mut path = None;
        let mut iter = args.iter();
        while let Some(arg) = iter.next() {
            match arg.as_str() {
                "--top" => {
                    let value = iter.next().ok_or("--top needs a number")?;
                    top = value.parse().map_err(|_| format!("not a number: {value}"))?;
                }
                other => path = Some(other.to_string()),
            }
        }
        Ok(Config { path: path.ok_or("missing file name")?, top })
    }
}

pub fn count_words(text: &str) -> Vec<(String, usize)> {
    let mut counts: HashMap<String, usize> = HashMap::new();
    for word in text
        .split(|c: char| !c.is_alphanumeric() && c != '\'')
        .filter(|w| !w.is_empty())
    {
        *counts.entry(word.to_lowercase()).or_insert(0) += 1;
    }
    let mut sorted: Vec<_> = counts.into_iter().collect();
    sorted.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));   // count desc, then word
    sorted
}

pub fn run(args: Vec<String>) -> Result<(), Box<dyn Error>> {
    let config = Config::parse(&args)?;
    let text = fs::read_to_string(&config.path)?;
    for (word, n) in count_words(&text).iter().take(config.top) {
        println!("{word:<8}{n:>6}");
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_case_insensitively() {
        let result = count_words("The cat. the hat!");
        assert_eq!(result[0], ("the".to_string(), 2));
    }

    #[test]
    fn top_needs_a_number() {
        let args = vec!["--top".to_string(), "x".to_string()];
        assert!(Config::parse(&args).is_err());
    }
}
```

With the `main.rs` from lesson 16, this is a complete program.

#### Extend it

1. Add a `--min-length N` option that skips short words.
2. Accept several files and count them on separate threads (lesson 19), merging the maps at the end.
3. Replace the hand-written argument parsing with the `clap` crate (`cargo add clap --features derive`).
4. Use `thiserror` to replace `Box<dyn Error>` with your own error enum.

#### Where to go next

- The **Cheat Sheet** for quick lookups while you code.
- The **Interview** track to practise explaining these ideas out loud.
- The **Deep Dive** for how ownership, traits, async and `unsafe` work underneath.

#### Recap

- Async is for many concurrent waits; a runtime such as Tokio drives futures.
- Futures are lazy: nothing happens until `.await` or `spawn`.
- Never block inside async code.
- Structure programs as a thin `main.rs` over a tested `lib.rs`.

## References

- [The Rust Programming Language](https://doc.rust-lang.org/book/) ("the book"): the official introduction this course follows in spirit.
- [Rust by Example](https://doc.rust-lang.org/rust-by-example/): short runnable examples for every feature.
- [Rustlings](https://github.com/rust-lang/rustlings): small exercises that fix compiler errors.
- [The standard library documentation](https://doc.rust-lang.org/std/): search it with `S` and read the examples.
- [The Cargo Book](https://doc.rust-lang.org/cargo/).
- [Tokio tutorial](https://tokio.rs/tokio/tutorial) for async.
