# Rust Interview Guide

Questions you are likely to be asked in Rust interviews, from screening calls to senior systems rounds, with model answers. Targets **stable Rust 1.100**, **2024 edition**.

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, write the code in a scratch project and run `cargo test` before reading the solution.

A good spoken answer has three parts: the one-sentence definition, *why* Rust does it that way, and a short example or trade-off.

## Contents

- [Part I — Core language](#part-i-core-language) (§1–8)
- [Part II — Types and traits](#part-ii-types-and-traits) (§9–15)
- [Part III — Memory and performance](#part-iii-memory-and-performance) (§16–20)
- [Part IV — Concurrency and async](#part-iv-concurrency-and-async) (§21–25)
- [Part V — Ecosystem, design and coding rounds](#part-v-ecosystem-design-and-coding-rounds) (§26–30)

## Part I — Core language

### 1. Ownership and moves

#### What is ownership in Rust, and what problem does it solve?

<details>
<summary>Answer</summary>

Every value has exactly one owner; when the owner goes out of scope the value is dropped, and ownership can be moved but not duplicated (unless the type is `Copy`). It gives **deterministic, automatic memory management without a garbage collector**: the compiler inserts the frees, and because there is only one owner there can't be double frees, and because the compiler tracks moves there can't be use-after-move. It also manages any resource, not just memory (files, locks, sockets) through `Drop`, which is RAII.

</details>

#### What's the difference between a move, a copy and a clone?

<details>
<summary>Answer</summary>

- A **move** transfers ownership; it is a shallow bitwise copy of the value's bytes (e.g. a `String`'s pointer, length and capacity), after which the source is statically unusable. No heap data is copied.
- A **copy** is the same bitwise copy, but the source stays usable. It happens implicitly for types that implement `Copy`, which must be plain data with no `Drop` (integers, `bool`, `char`, `&T`, tuples/arrays of those).
- A **clone** is an explicit, possibly deep and expensive duplicate via `Clone::clone`, e.g. allocating a new buffer for a `String`.

The point of making `clone` explicit is that expensive copies are always visible in the code.

</details>

#### Why can't a type be both `Copy` and implement `Drop`?

<details>
<summary>Answer</summary>

`Drop` means "something must happen exactly once when this value is gone", for example freeing a buffer. If the type were `Copy`, implicit copies would each run `drop`, giving double frees, or the compiler would have to decide which copy is "the" owner, which defeats the purpose. So the compiler rejects `impl Drop` for `Copy` types (error E0184).

</details>

#### What does this print, and why?

```rust
let v = vec![1, 2, 3];
let w = v;
println!("{:?}", v);
```

<details>
<summary>Answer</summary>

It doesn't compile: `error[E0382]: borrow of moved value: v`. `let w = v` moved the vector's ownership to `w`. Fixes: borrow (`let w = &v;`), clone (`let w = v.clone();`) or use `w` instead of `v`.

</details>

### 2. Borrowing and references

#### State the borrowing rules.

<details>
<summary>Answer</summary>

At any point, a value may have **either any number of shared references (`&T`) or exactly one mutable reference (`&mut T`)**, and every reference must be valid, meaning it can't outlive its referent. Shorthand: *aliasing XOR mutation*. These rules let the compiler rule out data races and iterator invalidation in safe code.

</details>

#### Give a concrete bug the borrow checker prevents.

<details>
<summary>Answer</summary>

Iterator or reference invalidation:

```rust
let mut v = vec![1, 2, 3];
let first = &v[0];
v.push(4);            // may reallocate, leaving `first` dangling
println!("{first}");
```

In C++ this is undefined behaviour that may or may not crash. In Rust it is `E0502`: you can't borrow `v` mutably while `first` is alive. The same rule rejects modifying a collection while iterating over it.

</details>

#### What are non-lexical lifetimes (NLL)?

<details>
<summary>Answer</summary>

Since the 2018 edition, a borrow lasts until the reference's **last use**, not until the end of the lexical scope. So this compiles:

```rust
let mut s = String::new();
let r = &s;
println!("{r}");   // last use of r
s.push('x');       // fine
```

The borrow checker reasons on the control-flow graph (MIR), which accepts more correct programs. Polonius, the next-generation borrow checker, will accept some more cases (such as conditionally returning a borrow).

</details>

#### `&String` versus `&str` as a parameter: which and why?

<details>
<summary>Answer</summary>

Prefer `&str`. A `&String` coerces to `&str` automatically (deref coercion), so `&str` accepts `String`s, literals and substrings, while `&String` accepts only `String`s and adds a pointless double indirection. The same reasoning gives `&[T]` over `&Vec<T>` and `&Path` over `&PathBuf`.

</details>

### 3. Lifetimes

#### What is a lifetime annotation, and does it change how long a value lives?

<details>
<summary>Answer</summary>

A lifetime annotation (`'a`) names the region for which a reference is valid, so a signature can state relationships between inputs and outputs, e.g. "the returned reference lives no longer than both inputs". It **doesn't change** any value's lifetime. It is a constraint the compiler checks, both inside the function and at every call site.

</details>

#### Explain lifetime elision.

<details>
<summary>Answer</summary>

Rules that let you omit lifetimes in function signatures:

1. Each reference parameter gets a distinct lifetime.
2. If there's exactly one input lifetime, it's assigned to all output references.
3. If one parameter is `&self` or `&mut self`, its lifetime is assigned to all outputs.

If the output lifetime still isn't determined, e.g. `fn longest(a: &str, b: &str) -> &str`, you must annotate.

</details>

#### What does `T: 'static` mean? Does it mean "lives forever"?

<details>
<summary>Answer</summary>

It means `T` **contains no references shorter than `'static`**: it could be kept alive for the rest of the program if someone chose to. Owned types like `String` and `Vec<u8>` satisfy it, and so does `&'static str`. It doesn't mean the value lives forever; a `String` passed to `thread::spawn` is dropped normally when the thread ends. `thread::spawn` and `tokio::spawn` require it because the task may outlive the caller's stack frame.

</details>

#### Why doesn't this compile, and how do you fix it?

```rust
fn get_default<'a>(map: &'a mut HashMap<String, String>, key: &str) -> &'a String {
    match map.get(key) {
        Some(v) => v,
        None => {
            map.insert(key.to_string(), String::new());
            map.get(key).unwrap()
        }
    }
}
```

<details>
<summary>Answer</summary>

It is the classic "conditional return of a borrow" case that the current borrow checker rejects (`E0502`): because `v` may be returned with lifetime `'a`, the shared borrow from `map.get` is considered alive across the whole `match`, including the `None` arm that needs `&mut`. Polonius accepts it. The idiomatic fix is the entry API, which does one lookup:

```rust
fn get_default<'a>(map: &'a mut HashMap<String, String>, key: &str) -> &'a String {
    map.entry(key.to_string()).or_default()
}
```

Or check with `contains_key` first and then `get`, at the cost of a second lookup.

</details>

### 4. Strings

#### What's the difference between `String`, `&str`, `&'static str` and `Box<str>`?

<details>
<summary>Answer</summary>

- `String`: owned, growable, heap-allocated UTF-8 (pointer, length, capacity).
- `&str`: a borrowed string slice (pointer, length) into any UTF-8 data.
- `&'static str`: a `&str` valid for the whole program, typically a literal stored in the binary.
- `Box<str>`: owned, fixed-size UTF-8 (pointer, length, no capacity): one word smaller than `String`, useful for many immutable strings.

Also `Cow<'a, str>` (borrowed or owned), `OsString`/`OsStr` (platform strings), `CString`/`CStr` (NUL-terminated for C).

</details>

#### Why can't you index a `String` with `s[0]`?

<details>
<summary>Answer</summary>

Strings are UTF-8, where a character takes 1–4 bytes. `s[0]` would have to return either a byte (surprising, often not a whole character) or the first character (an O(n) scan, and still not what users perceive as a character, which can be several code points). Rust refuses to guess: use `s.as_bytes()[0]`, `s.chars().next()`, or a byte-range slice `&s[0..1]` (which panics if it splits a character).

</details>

#### What does `"héllo".len()` return?

<details>
<summary>Answer</summary>

`6`. `len()` counts bytes, and `é` is two bytes in UTF-8. `"héllo".chars().count()` is `5`.

</details>

### 5. Structs, enums and pattern matching

#### Why are Rust enums more powerful than C enums?

<details>
<summary>Answer</summary>

Rust enums are **sum types** (tagged unions): each variant can carry its own data, and the compiler tracks which variant is active. With exhaustive `match`, you can't forget a case, and adding a variant makes every incomplete `match` a compile error. `Option`, `Result` and state machines are all enums. C enums are named integers with no payload and no exhaustiveness checking.

</details>

#### What is `#[non_exhaustive]` for?

<details>
<summary>Answer</summary>

On a public enum or struct, it tells **other crates** that more variants or fields may be added later. Downstream `match`es must include a wildcard arm, and downstream code can't construct the struct with a literal. That lets a library add variants or fields without a breaking (semver-major) change. Inside the defining crate it has no effect.

</details>

#### How do you match on a `String` field against string literals?

<details>
<summary>Answer</summary>

Match on a `&str` view: `match cmd.as_str() { "quit" => ..., "help" => ..., _ => ... }`. String literal patterns have type `&str`, so you can't match a `String` against them directly. For `Option<String>`, use `opt.as_deref()` to get `Option<&str>`.

</details>

### 6. Error handling

#### When do you use `panic!` versus returning `Result`?

<details>
<summary>Answer</summary>

`Result` for **expected, recoverable** failures the caller may want to handle: I/O errors, invalid input, timeouts. `panic!` for **bugs and broken invariants**, situations that "can't happen" if the code is correct: out-of-bounds indexes, `unreachable!`, failed assertions. Libraries should almost never panic on input their users control. `unwrap`/`expect` are fine in tests, examples, and where you can prove the failure is impossible (and `expect` documents that proof).

</details>

#### What does the `?` operator actually do?

<details>
<summary>Answer</summary>

On a `Result`, `expr?` evaluates to the `Ok` value, or returns early with `Err(From::from(e))`: the error is converted into the function's error type through `From`. On an `Option`, it returns `None` early. It is defined through the `Try` trait machinery and works in functions (and closures, async blocks) whose return type is compatible.

</details>

#### `thiserror` versus `anyhow`: which, when?

<details>
<summary>Answer</summary>

- **thiserror** derives `Display`, `Error` and `From` for your own error enums. Use it in **libraries**, where callers need to match on specific error variants.
- **anyhow** provides `anyhow::Error`, a boxed "any error" with context chains (`.context("reading config")`) and backtraces. Use it in **applications**, where errors are mostly reported, not matched on.

Many projects use both: thiserror in internal library crates, anyhow in the binary.

</details>

#### What is `Box<dyn Error + Send + Sync + 'static>` and why those bounds?

<details>
<summary>Answer</summary>

A heap-allocated trait object holding any error type. `Send + Sync` let it cross threads (needed for returning errors from spawned tasks), and `'static` means it holds no borrowed data, so it can be stored and propagated freely and downcast with `downcast_ref::<T>()`. `anyhow::Error` is a slimmer version of the same idea.

</details>

### 7. Closures

#### What are `Fn`, `FnMut` and `FnOnce`?

<details>
<summary>Answer</summary>

The three closure traits, by how the closure uses its captured environment:

- `FnOnce`: can be called at least once; it may consume captured values. Every closure implements it.
- `FnMut`: can be called repeatedly and may mutate captures. Requires `&mut` access to the closure.
- `Fn`: can be called repeatedly through a shared reference; it only reads captures.

`Fn: FnMut: FnOnce`. As a parameter bound, ask for the **weakest** one you need: `FnOnce` if you call once (e.g. `Option::map`), `FnMut` for repeated calls (iterator adapters), `Fn` when called concurrently or through `&`.

</details>

#### What does `move` do on a closure? Does a `move` closure always implement only `FnOnce`?

<details>
<summary>Answer</summary>

`move` forces captured variables to be captured **by value** (moved or copied into the closure) instead of by reference. It is needed when the closure outlives the current scope, e.g. passed to `thread::spawn`. It doesn't determine the `Fn*` trait: that depends on what the body does with the captures. `move || data.len()` owns `data` but only reads it, so it is `Fn`.

</details>

#### How do you return a closure from a function?

<details>
<summary>Answer</summary>

`fn make_adder(n: i32) -> impl Fn(i32) -> i32 { move |x| x + n }`. Every closure has a unique anonymous type, so you return `impl Fn...` (static, no allocation) or `Box<dyn Fn...>` when you need to return different closures from different branches or store them in a collection.

</details>

### 8. Iterators

#### What's the difference between `iter()`, `iter_mut()` and `into_iter()`?

<details>
<summary>Answer</summary>

`iter()` yields `&T` (borrows the collection), `iter_mut()` yields `&mut T`, `into_iter()` yields `T` by value and consumes the collection. A `for` loop calls `IntoIterator::into_iter` on what you give it: `for x in v` consumes, `for x in &v` is `iter()`, `for x in &mut v` is `iter_mut()`. In the 2021 edition and later, arrays' `into_iter()` yields values too.

</details>

#### Why are iterator adapters lazy, and what are the consequences?

<details>
<summary>Answer</summary>

Adapters like `map` and `filter` return new iterator structs that do nothing until a consumer (`collect`, `sum`, `for`) calls `next()`. Consequences: chains don't allocate intermediate collections, they can be infinite (`(1..).filter(...).take(5)`), and a chain without a consumer does nothing (the compiler warns: "iterators are lazy and do nothing unless consumed"). Side effects in `map` run only as items are pulled.

</details>

#### Are iterator chains slower than hand-written loops?

<details>
<summary>Answer</summary>

Generally no. Each adapter is a concrete generic type, closures are inlined, and LLVM turns the chain into the same loop. Iterators can even be faster because they avoid bounds checks that indexing would need, and adapters like `zip` over slices let the compiler vectorise. Exceptions exist (complex `chain`/`flat_map` sometimes optimise worse), so measure hot paths.

</details>

#### Implement an iterator over the Fibonacci numbers.

<details>
<summary>Answer</summary>

```rust
struct Fib { a: u64, b: u64 }

impl Iterator for Fib {
    type Item = u64;
    fn next(&mut self) -> Option<u64> {
        let current = self.a;
        let next = self.a.checked_add(self.b)?;   // stop instead of overflowing
        self.a = self.b;
        self.b = next;
        Some(current)
    }
}

let first: Vec<u64> = Fib { a: 0, b: 1 }.take(10).collect();
assert_eq!(first, [0, 1, 1, 2, 3, 5, 8, 13, 21, 34]);
```

Mention the overflow handling: it shows you think about edge cases. `std::iter::successors` is a one-line alternative.

</details>

## Part II — Types and traits

### 9. Traits basics

#### What is a trait, and how is it different from an interface?

<details>
<summary>Answer</summary>

A trait declares behaviour (methods, associated types, constants) that types can implement. Differences from Java/C#-style interfaces: you can implement a trait for **existing types**, including ones from other crates (within the orphan rule); traits can have **associated types and constants**; generic code uses traits as **compile-time bounds** with static dispatch by default; there's no inheritance of data, only supertraits; and blanket impls (`impl<T: Display> MyTrait for T`) implement a trait for whole families of types.

</details>

#### What is the orphan rule, and how do you work around it?

<details>
<summary>Answer</summary>

You may implement trait `T` for type `X` only if `T` or `X` is local to your crate (roughly; there are rules for generic parameters). It guarantees coherence: two crates can't provide conflicting impls. Workaround: the **newtype pattern**, `struct MyVec(Vec<u8>);`, then implement the foreign trait for the local wrapper, optionally with `Deref` to forward methods.

</details>

#### What are blanket implementations? Give a standard-library example.

<details>
<summary>Answer</summary>

An impl for every type that meets a bound: `impl<T: Display + ?Sized> ToString for T`. That's why any `Display` type has `.to_string()`. Another: `impl<T, U> Into<U> for T where U: From<T>`, which is why you implement `From` and get `Into` free.

</details>

### 10. Static vs dynamic dispatch

#### Compare `impl Trait` / generics with `dyn Trait`.

<details>
<summary>Answer</summary>

| | Generics / `impl Trait` | `dyn Trait` |
|---|---|---|
| Dispatch | Static: monomorphized copy per type | Dynamic: vtable lookup per call |
| Speed | Inlinable, fastest | Indirect call, no inlining across it |
| Binary size / compile time | Grows with each type | One copy |
| Heterogeneous collections | No | Yes: `Vec<Box<dyn Trait>>` |
| Requirements | Any trait | Trait must be dyn-compatible |

Default to generics; use `dyn` for heterogeneous collections, plugin-style APIs, or to cut compile time and code size.

</details>

#### What is a fat pointer?

<details>
<summary>Answer</summary>

A pointer that is two words wide: the data pointer plus metadata. `&[T]` and `&str` carry a **length**; `&dyn Trait` and `Box<dyn Trait>` carry a **vtable pointer** (with the type's size, alignment, `drop` function and the trait's methods). That's why `size_of::<&dyn Trait>()` is 16 on 64-bit targets while `size_of::<&u8>()` is 8.

</details>

#### What makes a trait dyn-compatible (object-safe)?

<details>
<summary>Answer</summary>

Roughly: methods can't be generic over types or return `Self` without a `where Self: Sized` bound, the trait can't require `Self: Sized`, and it can't have associated constants or generic associated types. (A method taking `self` by value is allowed; it just can't be called on a `dyn` value.) Methods must have a receiver (`&self`, `&mut self`, `Box<Self>`, ...) or be excluded with `where Self: Sized`. The reason: a vtable needs one concrete function pointer per method, and generic methods would need infinitely many. `Clone` isn't dyn-compatible because `clone` returns `Self`.

</details>

### 11. Generics and associated types

#### Associated type versus generic parameter: when to use which?

<details>
<summary>Answer</summary>

Use an **associated type** when each implementing type has exactly **one** natural choice: `Iterator::Item`. A `Vec<u8>` iterator yields `u8`, and callers don't need to name it. Use a **generic parameter** when a type can implement the trait several times for different types: `From<T>`, `Add<Rhs>`. Associated types also make bounds shorter (`I: Iterator<Item = u8>` versus an extra type parameter everywhere).

</details>

#### What is monomorphization, and what are its costs?

<details>
<summary>Answer</summary>

The compiler generates a separate, specialised copy of generic code for each set of concrete type arguments. Benefits: no runtime cost, full inlining. Costs: longer compile times and larger binaries ("code bloat"). Mitigations: an inner non-generic function (`fn read<P: AsRef<Path>>(p: P) { inner(p.as_ref()) }`), `dyn Trait` on cold paths, fewer generic layers.

</details>

#### What are const generics? Give a use case.

<details>
<summary>Answer</summary>

Generic parameters that are values, not types: `struct Matrix<const R: usize, const C: usize>([[f64; C]; R]);`. Use cases: fixed-size arrays and buffers without heap allocation, matrix dimensions checked at compile time, implementing traits for arrays of every length (`impl<T, const N: usize> Trait for [T; N]`).

</details>

#### What are GATs?

<details>
<summary>Answer</summary>

Generic associated types (stable since 1.65): associated types with their own generic parameters, typically lifetimes: `type Item<'a> where Self: 'a;`. They enable "lending iterators" whose items borrow from the iterator itself, which plain `Iterator` can't express because `Item` can't depend on the lifetime of `&mut self` in `next`.

</details>

### 12. Important standard traits

#### `Clone` vs `Copy`, `PartialEq` vs `Eq`, `PartialOrd` vs `Ord`?

<details>
<summary>Answer</summary>

- `Copy` is a marker: implicit bitwise copy. `Clone` is an explicit, possibly deep copy. `Copy` requires `Clone`.
- `PartialEq` gives `==`; `Eq` asserts the relation is a full equivalence (reflexive: `a == a`). `f64` is only `PartialEq` because `NaN != NaN`.
- `PartialOrd` may return `None` for incomparable values (NaN again); `Ord` is a total order. `sort()` and `BTreeMap` keys need `Ord`; for floats use `sort_by(f64::total_cmp)`.

</details>

#### `From`/`Into`, `AsRef`, `Borrow`: when do you implement each?

<details>
<summary>Answer</summary>

- `From<T>` for value conversions (implement `From`; `Into` comes free). Infallible; use `TryFrom` when it can fail.
- `AsRef<T>` for cheap reference-to-reference conversions in generic APIs: `fn open<P: AsRef<Path>>(p: P)` accepts `&str`, `String`, `PathBuf`...
- `Borrow<T>` is like `AsRef` but promises that `Hash`, `Eq` and `Ord` agree between the owned and borrowed forms. That's what lets `HashMap<String, V>::get` take a `&str`.

</details>

#### What does `Deref` do, and why is "Deref polymorphism" an anti-pattern?

<details>
<summary>Answer</summary>

`Deref` lets `*x` and auto-deref work for smart pointers: a `Box<T>`, `String` or `Vec<T>` can be used where `&T`, `&str` or `&[T]` is expected (deref coercion), and method calls look through it. Using `Deref` to emulate inheritance ("my `Manager` derefs to `Employee` so it gets its methods") is discouraged: it's implicit, doesn't work with trait bounds, and confuses readers. Implement it for smart-pointer-like wrappers only; use composition and explicit delegation otherwise.

</details>

#### What does `Sized` mean, and what is `?Sized`?

<details>
<summary>Answer</summary>

`Sized` types have a size known at compile time. Generic parameters are `Sized` by default. Dynamically sized types (DSTs) such as `str`, `[T]` and `dyn Trait` are not; they can only be used behind a pointer (`&str`, `Box<[T]>`). `T: ?Sized` removes the implicit bound so a generic function can accept DSTs behind references: `fn show<T: Display + ?Sized>(x: &T)` accepts `&str`.

</details>

### 13. Smart pointers

#### When would you use `Box`, `Rc`, `Arc`?

<details>
<summary>Answer</summary>

- `Box<T>`: single owner, heap allocation. For recursive types, trait objects, and moving large values cheaply.
- `Rc<T>`: shared ownership with a non-atomic reference count, single thread only (`!Send`). For graphs, shared immutable config in one thread.
- `Arc<T>`: same with an atomic count, so it's `Send + Sync` when `T` is. Slightly slower increments; use it when data is shared across threads.

`Box` gives its single owner full `&mut` access; `Rc` and `Arc` give shared, read-only access, so mutation needs interior mutability inside (`RefCell`, `Mutex`).

</details>

#### What is interior mutability? Compare `Cell`, `RefCell`, `Mutex`.

<details>
<summary>Answer</summary>

Mutating data through a shared reference, built on `UnsafeCell`, with the safety rules enforced some way other than the borrow checker:

- `Cell<T>`: `get`/`set`/`replace` whole values; never hands out references, so no runtime checks. Single thread.
- `RefCell<T>`: hands out `Ref`/`RefMut` guards and tracks borrows at runtime; violating the rules **panics** (`try_borrow_mut` returns an error instead). Single thread.
- `Mutex<T>` / `RwLock<T>`: the thread-safe versions; contention blocks instead of panicking.

</details>

#### How do you create a memory leak in safe Rust?

<details>
<summary>Answer</summary>

Reference cycles with `Rc`/`Arc` (two nodes holding strong references to each other never reach count zero), `std::mem::forget`, `Box::leak`, or a thread that never ends holding data. Leaks are memory-**safe**: they can't cause undefined behaviour, which is why `mem::forget` is a safe function. Break cycles with `Weak`.

</details>

### 14. Cow and borrowing APIs

#### What is `Cow` and when is it useful?

<details>
<summary>Answer</summary>

`Cow<'a, B>` ("clone on write") is either `Borrowed(&'a B)` or `Owned(B::Owned)`. It lets a function return borrowed data in the common case and allocate only when it must change something:

```rust
use std::borrow::Cow;

fn normalize(input: &str) -> Cow<'_, str> {
    if input.contains('\t') {
        Cow::Owned(input.replace('\t', "    "))
    } else {
        Cow::Borrowed(input)
    }
}
```

`String::from_utf8_lossy` returns `Cow<str>` for exactly this reason.

</details>

#### How would you design a function that accepts both `String` and `&str` efficiently?

<details>
<summary>Answer</summary>

It depends on what the function does with it. If it only reads: take `&str`. If it needs to store an owned copy: take `impl Into<String>` (or `String`), so callers with a `String` can move it in without a copy and callers with `&str` pay for one allocation. If it might or might not need ownership: `Cow<'a, str>` or `impl Into<Cow<'a, str>>`.

</details>

### 15. Macros

#### Declarative versus procedural macros?

<details>
<summary>Answer</summary>

- **Declarative** (`macro_rules!`): pattern-matching on token trees, expanding to code. Defined anywhere, hygienic for local variables. Good for repetitive syntax (`vec!`).
- **Procedural**: Rust functions run by the compiler that take a `TokenStream` and return one. Three kinds: derive (`#[derive(Serialize)]`), attribute (`#[tokio::main]`) and function-like (`sql!(...)`). They live in a separate `proc-macro` crate and usually use `syn` (parsing) and `quote` (generation). More powerful, but slower to compile.

</details>

#### Why is `println!` a macro and not a function?

<details>
<summary>Answer</summary>

It takes a variable number of arguments of different types, and it parses and checks the **format string at compile time**: a missing argument or a type without `Display` is a compile error, not a runtime one. It also captures variables named in the string (`{name}`). Rust functions have fixed arity and no compile-time string inspection.

</details>

## Part III — Memory and performance

### 16. Stack, heap and layout

#### Where do Rust values live: stack or heap?

<details>
<summary>Answer</summary>

By default, on the **stack** (local variables, including structs and arrays), or inline wherever their owner lives. The heap is used only through types that allocate: `Box`, `Vec`, `String`, `HashMap`, `Rc`... A `Vec<T>` itself is three words (pointer, capacity, length) wherever it lives, pointing to a heap buffer. Unlike Java, Rust never boxes values implicitly.

</details>

#### What is the niche optimisation? Why is `Option<&T>` the same size as `&T`?

<details>
<summary>Answer</summary>

When a type has invalid bit patterns ("niches"), the compiler uses one to store an enum's discriminant instead of adding a tag. References and `Box` are never null, so `None` is represented as null: `size_of::<Option<&T>>() == size_of::<&T>()`. The same applies to `Option<NonZeroU32>`, `Option<Box<T>>`, and enums inside `bool` or `char` ranges. This is why `Option` has no cost over nullable pointers.

</details>

#### What does `#[repr(C)]` do, and when do you need it?

<details>
<summary>Answer</summary>

The default Rust layout (`repr(Rust)`) is unspecified, and the compiler may reorder fields to reduce padding. `#[repr(C)]` lays fields out in declaration order with C's alignment rules, giving a stable, predictable layout. You need it for FFI with C, for memory-mapped data structures and for some `unsafe` casts. Related: `repr(transparent)` (same layout as the single field), `repr(u8)` (enum discriminant size), `repr(packed)`, `repr(align(N))`.

</details>

### 17. Performance

#### Name common performance pitfalls in Rust code.

<details>
<summary>Answer</summary>

- Benchmarking a **debug build**: always use `--release`.
- Needless `clone()`s and `to_string()`s, especially in loops.
- Allocating in hot loops: reuse buffers (`clear()` keeps the capacity), use `with_capacity`.
- `collect()`ing into a `Vec` only to iterate again.
- Unbuffered I/O: wrap files and stdout in `BufReader`/`BufWriter`; lock stdout once.
- `HashMap` with the default SipHash for many small integer keys: consider `FxHashMap`/`ahash` (if HashDoS isn't a concern).
- `Rc`/`Arc` clones and `Mutex` contention on hot paths.
- `Box<dyn Trait>` where a generic or an enum would allow inlining.

Measure first: `cargo bench` with criterion, `perf`/flamegraph, `cargo build --timings` for compile time.

</details>

#### What does "zero-cost abstraction" mean in Rust?

<details>
<summary>Answer</summary>

"What you don't use, you don't pay for; what you do use, you couldn't hand-code any better" (Stroustrup's definition). Iterators, generics, `Option`, closures and newtypes compile down to the same machine code as the equivalent low-level loop or raw value. It is about **runtime** cost. Compile time and binary size may grow.

</details>

#### How do you reduce binary size or compile times?

<details>
<summary>Answer</summary>

Binary size: `opt-level = "z"`, `lto = true`, `codegen-units = 1`, `panic = "abort"`, `strip = true` in the release profile; fewer dependencies and features; less monomorphization. Compile time: `cargo check` while editing, split into workspace crates for parallelism and incremental builds, trim proc-macro-heavy dependencies, use a faster linker (lld or mold), `cargo build --timings` to find the slow crates.

</details>

### 18. Unsafe Rust

#### What does `unsafe` allow, and what doesn't it turn off?

<details>
<summary>Answer</summary>

Five extra abilities: dereferencing raw pointers, calling `unsafe` functions (including FFI), accessing `static mut`, implementing `unsafe` traits (`Send`, `Sync`), and accessing union fields. It does **not** disable the borrow checker, type checking or bounds checks on normal operations. It means "the programmer, not the compiler, guarantees these operations are sound".

</details>

#### What is undefined behaviour in Rust? Give examples.

<details>
<summary>Answer</summary>

Behaviour the language assumes never happens; if it does, the optimiser may produce anything. Examples: dereferencing a dangling or null pointer, creating a `&mut` that aliases another live reference, a data race, reading uninitialised memory as an integer, producing an invalid value (a `bool` that is 3, a `char` above `0x10FFFF`, a null reference), calling a function with the wrong ABI. Safe Rust can't cause UB; when UB happens, some `unsafe` code broke its contract. Miri detects many cases.

</details>

#### What does "a safe abstraction over unsafe code" mean?

<details>
<summary>Answer</summary>

Wrapping `unsafe` operations in a safe API whose **invariants make misuse impossible**, so no caller using only safe code can trigger UB. `Vec::push` uses raw pointers internally, but its API (length ≤ capacity, owned buffer) guarantees soundness. Good practice: keep `unsafe` blocks small, document each with a `// SAFETY:` comment explaining why its preconditions hold, mark functions `unsafe fn` with a `# Safety` doc section when callers must uphold something, and test under Miri.

</details>

#### What changed about `unsafe` in the 2024 edition?

<details>
<summary>Answer</summary>

`unsafe_op_in_unsafe_fn` warns by default, so the body of an `unsafe fn` must use explicit `unsafe {}` blocks for unsafe operations; extern blocks must be written `unsafe extern "C" { ... }` (items can be marked `safe`); attributes like `no_mangle` and `export_name` must be written `#[unsafe(no_mangle)]`; and references to `static mut` are denied by default, with `&raw const`/`&raw mut` as the replacement.

</details>

### 19. Drop, RAII and resource management

#### In what order are values dropped?

<details>
<summary>Answer</summary>

Local variables are dropped in **reverse order of declaration** at the end of their scope. Struct fields are dropped in **declaration order** after the struct's own `Drop::drop` runs. Vec elements are dropped first to last. Temporaries are dropped at the end of the enclosing statement, with exceptions (in the 2024 edition, temporaries in `if let` scrutinees and block tail expressions are dropped earlier than before).

</details>

#### Why might `let _ = lock.lock().unwrap();` be a bug?

<details>
<summary>Answer</summary>

`let _ = ...` doesn't bind, so the guard is dropped **immediately** and the mutex is unlocked on the same line. The code that follows runs without the lock. Use a named binding, `let _guard = ...`, which lives to the end of the scope.

</details>

#### What is `mem::take`/`mem::replace` for?

<details>
<summary>Answer</summary>

Moving a value out of a `&mut` reference, which the borrow checker otherwise forbids because it would leave a hole. `mem::replace(&mut x, new)` puts `new` in and returns the old value; `mem::take(&mut x)` uses `Default::default()` as the replacement. Common in state machines and when transforming an enum field in place: `let old = mem::take(&mut self.buffer);`. `Option::take` is the same idea for options.

</details>

### 20. Collections in depth

#### How does `Vec` grow, and what does `capacity` mean?

<details>
<summary>Answer</summary>

A `Vec` owns a heap buffer of `capacity` slots, of which `len` are initialised. When a `push` finds `len == capacity`, it allocates a larger buffer (currently doubling), moves the elements and frees the old one, so `push` is amortised O(1). Reallocation invalidates references into the buffer, which is exactly what the borrow checker prevents you from holding. `with_capacity`, `reserve` and `shrink_to_fit` manage it explicitly.

</details>

#### `HashMap` vs `BTreeMap`?

<details>
<summary>Answer</summary>

`HashMap`: average O(1) operations, unordered iteration, keys need `Hash + Eq`, uses SipHash 1-3 by default (resistant to HashDoS). It's a SwissTable (hashbrown) implementation. `BTreeMap`: O(log n) operations, sorted iteration and range queries (`range(a..b)`), keys need `Ord`, better cache behaviour for small maps, deterministic output. Choose `BTreeMap` when you need order, ranges or reproducible iteration.

</details>

## Part IV — Concurrency and async

### 21. Threads, Send and Sync

#### Explain `Send` and `Sync`.

<details>
<summary>Answer</summary>

Auto marker traits. `T: Send` means a `T` can be **moved** to another thread. `T: Sync` means `&T` can be **shared** between threads; equivalently, `&T: Send`. The compiler implements them automatically when all fields are. Counter-examples: `Rc` is neither (its count isn't atomic); `Cell`/`RefCell` are `Send` but not `Sync`; `MutexGuard` is `Sync` but not `Send`; raw pointers are neither. `thread::spawn` requires `F: Send + 'static`, which is how data races become compile errors.

</details>

#### Does Rust prevent all concurrency bugs?

<details>
<summary>Answer</summary>

No. Safe Rust prevents **data races** (unsynchronised concurrent access with at least one write). It doesn't prevent **deadlocks** (lock-order inversion), **race conditions** in logic (check-then-act across two lock acquisitions), livelocks, starvation, or leaked threads. Keep critical sections small, lock in a consistent order, and prefer message passing or owned data when possible.

</details>

#### `std::thread::scope`: what problem does it solve?

<details>
<summary>Answer</summary>

`thread::spawn` requires `'static` data because the thread could outlive the caller, which forces `Arc` and clones even for short parallel work. `thread::scope` guarantees that all threads spawned inside it are joined before it returns, so they can **borrow** local data, including `&mut` to disjoint parts (via `split_at_mut` or `chunks_mut`).

</details>

#### `Mutex` poisoning: what is it?

<details>
<summary>Answer</summary>

If a thread panics while holding a `std::sync::Mutex` guard, the mutex is marked **poisoned**, and later `lock()` calls return `Err(PoisonError)`, because the protected data may be half-updated. You can recover the data with `err.into_inner()`. That's why code says `lock().unwrap()`: propagating the panic is usually right. `parking_lot::Mutex` has no poisoning.

</details>

### 22. Atomics and memory ordering

#### When would you use atomics instead of a `Mutex`?

<details>
<summary>Answer</summary>

For single values (counters, flags, IDs, pointers) updated with simple operations (`fetch_add`, `compare_exchange`, `swap`): no blocking, no guard, lower overhead under contention. For invariants spanning several values, use a `Mutex`: separate atomic updates aren't atomic together.

</details>

#### Explain `Relaxed`, `Acquire`/`Release` and `SeqCst`.

<details>
<summary>Answer</summary>

- `Relaxed`: the operation itself is atomic, but it imposes no ordering on other memory accesses. Fine for statistics counters.
- `Release` (on a store) and `Acquire` (on a load that sees that store) form a happens-before edge: everything written before the release is visible after the acquire. The basis of publishing data and of locks.
- `AcqRel`: both, for read-modify-write operations.
- `SeqCst`: additionally, all `SeqCst` operations appear in a single total order across threads. The easiest to reason about, and occasionally needed (e.g. Dekker-style algorithms).

When unsure, use `SeqCst` and comment why; weaken only with a clear argument.

</details>

### 23. Async fundamentals

#### What is a `Future`, and how does `async`/`.await` work?

<details>
<summary>Answer</summary>

A `Future` is a value with `fn poll(self: Pin<&mut Self>, cx: &mut Context) -> Poll<Output>`. `poll` returns `Ready(v)` when done or `Pending`, after arranging (through the `Waker` in `cx`) to be polled again when progress is possible. An `async fn` compiles into a **state machine** enum: each `.await` is a point where the function can return `Pending` and later resume, with the live local variables stored in the state. Futures are **lazy**: nothing happens until an executor polls them.

</details>

#### Why does Rust need an external runtime like Tokio?

<details>
<summary>Answer</summary>

The language defines `Future` and `async`/`.await`, but not *how* futures are scheduled or how I/O readiness is detected. A runtime provides an **executor** (polls tasks, often on a work-stealing thread pool) and a **reactor** (epoll, kqueue or IOCP integration, plus timers) that wakes tasks. Keeping this out of `std` lets embedded, WASM and server environments choose different runtimes (Tokio, smol, embassy).

</details>

#### What is `Pin` and why do futures need it?

<details>
<summary>Answer</summary>

An `async fn` state machine can hold references to its own local variables across an `.await`, making it **self-referential**. If such a value moved in memory, those internal pointers would dangle. `Pin<P>` wraps a pointer and guarantees that the pointee won't be moved again (unless it is `Unpin`), so `poll` takes `Pin<&mut Self>`. Most types are `Unpin` and unaffected. You meet `Pin` mainly with `Box::pin`, `tokio::pin!`/`std::pin::pin!`, and manual `Future` implementations.

</details>

#### What happens if you call blocking code inside an async task?

<details>
<summary>Answer</summary>

It blocks the executor's worker thread, so every other task scheduled on that thread stops making progress. On a single-threaded runtime, the whole program stalls. Examples: `std::thread::sleep`, synchronous file or network I/O, long CPU loops, holding a `std::sync::Mutex` while contended. Fixes: async equivalents (`tokio::time::sleep`, `tokio::fs`), `spawn_blocking` for blocking calls, rayon for CPU-heavy work.

</details>

### 24. Async in practice

#### `tokio::join!`, `tokio::spawn`, `select!`: what's the difference?

<details>
<summary>Answer</summary>

- `join!(a, b)`: runs futures **concurrently within the current task** and waits for all. No `'static` or `Send` requirements; no parallelism across threads.
- `spawn(fut)`: creates a new **task** the runtime can run in parallel on another worker. Requires `'static + Send`; returns a `JoinHandle`. Dropping the handle detaches the task, it doesn't cancel it.
- `select!`: waits for the **first** of several futures to complete and **drops (cancels) the others**.

</details>

#### What does cancellation mean in async Rust, and what is "cancellation safety"?

<details>
<summary>Answer</summary>

A future is cancelled by being **dropped**: it simply stops at its last `.await` and its destructors run. A future is cancellation-safe if dropping it at any `.await` loses no data or progress. Inside a `select!` loop this matters: `tokio::sync::mpsc::Receiver::recv` is cancellation-safe, but a future that has read half a message into a local buffer isn't, and the half message is lost. Design state so it lives outside the future, or don't race non-cancel-safe futures.

</details>

#### Why can't you hold a `std::sync::MutexGuard` across an `.await` in a spawned task?

<details>
<summary>Answer</summary>

`MutexGuard` is `!Send`, and anything alive across an `.await` is stored in the future's state machine, which makes the future `!Send`, which `tokio::spawn` rejects. Even on a single thread it would be a bad idea: the lock would be held while the task is suspended. Drop the guard before `.await` (scope it in a block), or use `tokio::sync::Mutex` when you truly must hold a lock across awaits.

</details>

#### Can traits have `async fn` methods?

<details>
<summary>Answer</summary>

Yes, since Rust 1.75: `trait Store { async fn get(&self, key: &str) -> Option<String>; }`. Limitations: such traits aren't dyn-compatible, and callers can't name or bound the returned future's `Send`-ness directly. Workarounds: return `impl Future<Output = T> + Send` in the trait definition, or use the `async-trait`/`trait-variant` crates when you need `dyn` or `Send` bounds.

</details>

### 25. Channels and patterns

#### Which channel types exist, and how do you choose?

<details>
<summary>Answer</summary>

- `std::sync::mpsc`: multi-producer, single-consumer, blocking. `channel()` is unbounded; `sync_channel(n)` is bounded.
- `crossbeam-channel`: fast MPMC with `select!`.
- `tokio::sync::mpsc` (bounded/unbounded, async), `oneshot` (one value, e.g. a reply), `broadcast` (every receiver gets every message), `watch` (latest value only, e.g. config).

Prefer **bounded** channels: they give backpressure, while unbounded ones can grow without limit when the consumer is slow.

</details>

#### How do you implement graceful shutdown of worker tasks?

<details>
<summary>Answer</summary>

Broadcast a shutdown signal and wait for workers to finish their current item. Typical tools: a `tokio_util::sync::CancellationToken` (or `watch` channel) checked in a `select!` against the work loop; dropping all senders so receivers see `None`; `JoinSet` or `TaskTracker` to await all tasks; a timeout after which remaining tasks are aborted. Handle SIGINT/SIGTERM with `tokio::signal`.

</details>

## Part V — Ecosystem, design and coding rounds

### 26. Cargo and crates

#### What is the difference between a package, a crate and a module?

<details>
<summary>Answer</summary>

A **package** is a `Cargo.toml` with one or more crates. A **crate** is a compilation unit, a library or a binary, with a root file (`lib.rs`/`main.rs`). A **module** is a namespace within a crate, declared with `mod`, controlling paths and privacy. A **workspace** groups packages sharing one `Cargo.lock` and `target/` directory.

</details>

#### What are Cargo features, and what is the main rule for designing them?

<details>
<summary>Answer</summary>

Named, optional pieces of a crate enabled in `Cargo.toml` (`features = ["derive"]`), used with `#[cfg(feature = "x")]` and to make dependencies optional (`dep:tokio`). **Features must be additive**: Cargo unifies features across the dependency graph, so if any crate enables a feature, everyone gets it. A feature must never remove functionality or change behaviour incompatibly.

</details>

#### What are editions, and can crates on different editions work together?

<details>
<summary>Answer</summary>

Editions (2015, 2018, 2021, 2024) are opt-in sets of language changes that would otherwise break code, such as new keywords or changed defaults, selected per crate with `edition = "..."`. Crates of different editions link together freely because editions only affect how source code is parsed and checked. `cargo fix --edition` automates most migrations.

</details>

### 27. Testing and tooling

#### How do you structure tests in a Rust project?

<details>
<summary>Answer</summary>

Unit tests in a `#[cfg(test)] mod tests` inside each file (they can test private items); integration tests in `tests/` against the public API; doc tests in `///` examples, which keep documentation correct. Add property-based tests (`proptest`) for invariants, snapshot tests (`insta`) for complex outputs, benchmarks (`criterion`), and Miri for `unsafe` code. In CI: `cargo fmt --check`, `cargo clippy -- -D warnings`, `cargo test`, and often `cargo deny` or `cargo audit` for dependencies.

</details>

#### What is Clippy, and name a few lints it catches.

<details>
<summary>Answer</summary>

The official linter, with hundreds of lints in groups (correctness, suspicious, style, complexity, perf, pedantic). Examples: `unnecessary_to_owned` (a `to_string()`/`to_owned()` that isn't needed), `manual_map` (a `match` that should be `.map`), `len_zero` (`len() == 0` → `is_empty()`), `unwrap_used` (opt-in), `large_enum_variant`, `clone_on_copy`, `ptr_arg` (`&Vec<T>` parameter → `&[T]`).

</details>

### 28. API and program design

#### What makes a good Rust API?

<details>
<summary>Answer</summary>

Points from the Rust API Guidelines worth mentioning:

- Accept borrowed, general inputs (`&str`, `&[T]`, `impl AsRef<Path>`, `impl IntoIterator`) and return owned, concrete outputs.
- Make illegal states unrepresentable: enums instead of flags, newtypes for units and IDs, typestate for protocols.
- Return `Result` with a meaningful error type; don't panic on user input.
- Implement common traits (`Debug`, `Clone`, `PartialEq`, `Default`, `Send`/`Sync` where appropriate, `serde` behind a feature).
- Builders for many optional parameters; `#[non_exhaustive]` on public enums and structs that will grow; `#[must_use]` on results that shouldn't be ignored.
- Hide implementation details behind private fields and `pub(crate)`.

</details>

#### What is the typestate pattern?

<details>
<summary>Answer</summary>

Encoding an object's state in its **type**, so invalid transitions don't compile:

```rust
struct Request<State> { url: String, state: State }
struct New;
struct Sent { status: u16 }

impl Request<New> {
    fn send(self) -> Request<Sent> { Request { url: self.url, state: Sent { status: 200 } } }
}
impl Request<Sent> {
    fn status(&self) -> u16 { self.state.status }
}
// Request<New> has no `status()`; a sent request can't be sent again because `send` consumed it.
```

Ownership makes it work: `send(self)` consumes the old state.

</details>

#### How do you handle a "graph with cycles" or "doubly linked list" in Rust?

<details>
<summary>Answer</summary>

Shared mutable graphs fight single ownership, so the usual approaches are, in order of preference: an **arena with indices** (`Vec<Node>` where edges are `usize` indices, or crates like `slotmap`/`petgraph`): simple, fast, no reference counting; `Rc<RefCell<Node>>` with `Weak` for back-edges: works, with runtime checks and some noise; and `unsafe` raw pointers inside a carefully encapsulated type (what `std::collections::LinkedList` does). Mention that a linked list is rarely the right data structure anyway; a `Vec` or `VecDeque` usually wins on cache behaviour.

</details>

### 29. Coding round: classic problems

#### Reverse the words in a sentence.

<details>
<summary>Answer</summary>

```rust
fn reverse_words(s: &str) -> String {
    s.split_whitespace().rev().collect::<Vec<_>>().join(" ")
}

#[test]
fn reverses() {
    assert_eq!(reverse_words("  hello   rust world "), "world rust hello");
}
```

Talk through it: `split_whitespace` handles repeated spaces; `rev` works because `SplitWhitespace` is a double-ended iterator; one allocation for the `Vec` and one for the result.

</details>

#### Two-sum: return indices of two numbers adding to a target.

<details>
<summary>Answer</summary>

```rust
use std::collections::HashMap;

fn two_sum(nums: &[i32], target: i32) -> Option<(usize, usize)> {
    let mut seen: HashMap<i32, usize> = HashMap::with_capacity(nums.len());
    for (i, &n) in nums.iter().enumerate() {
        if let Some(&j) = seen.get(&(target - n)) {
            return Some((j, i));
        }
        seen.insert(n, i);
    }
    None
}
```

O(n) time, O(n) space. Returning `Option` rather than panicking is the idiomatic way to say "no answer". Mention that `target - n` can overflow for extreme inputs; use `checked_sub` if inputs are untrusted.

</details>

#### Check whether brackets are balanced.

<details>
<summary>Answer</summary>

```rust
fn balanced(s: &str) -> bool {
    let mut stack = Vec::new();
    for c in s.chars() {
        match c {
            '(' | '[' | '{' => stack.push(c),
            ')' => if stack.pop() != Some('(') { return false },
            ']' => if stack.pop() != Some('[') { return false },
            '}' => if stack.pop() != Some('{') { return false },
            _ => {}
        }
    }
    stack.is_empty()
}
```

O(n). `Vec` as a stack; `pop()` returns `Option`, so the empty-stack case is handled by the comparison.

</details>

#### Find the k most frequent words.

<details>
<summary>Answer</summary>

```rust
use std::collections::{BinaryHeap, HashMap};
use std::cmp::Reverse;

fn top_k(text: &str, k: usize) -> Vec<(String, usize)> {
    let mut counts: HashMap<&str, usize> = HashMap::new();
    for w in text.split_whitespace() {
        *counts.entry(w).or_insert(0) += 1;
    }
    // min-heap of size k: O(n log k)
    let mut heap = BinaryHeap::with_capacity(k + 1);
    for (word, n) in counts {
        heap.push(Reverse((n, word)));
        if heap.len() > k { heap.pop(); }
    }
    let mut result: Vec<_> = heap.into_iter().map(|Reverse((n, w))| (w.to_string(), n)).collect();
    result.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    result
}
```

Point out borrowing `&str` keys from the input (no allocation per word) and the O(n log k) heap versus sorting everything in O(n log n).

</details>

### 30. Coding round: Rust-specific tasks

#### Implement a thread-safe counter shared by 10 threads.

<details>
<summary>Answer</summary>

```rust
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::thread;

fn main() {
    let counter = Arc::new(AtomicU64::new(0));
    let handles: Vec<_> = (0..10)
        .map(|_| {
            let counter = Arc::clone(&counter);
            thread::spawn(move || {
                for _ in 0..1_000 {
                    counter.fetch_add(1, Ordering::Relaxed);
                }
            })
        })
        .collect();
    for h in handles { h.join().unwrap(); }
    assert_eq!(counter.load(Ordering::Relaxed), 10_000);
}
```

`Relaxed` is enough because only the final total matters, and `join` already synchronises with each thread. Alternative: `Arc<Mutex<u64>>`, or `thread::scope` with a plain `AtomicU64` on the stack (no `Arc` needed).

</details>

#### Write a generic function that returns the largest element of any iterator of comparable items, without cloning.

<details>
<summary>Answer</summary>

```rust
fn largest<I>(items: I) -> Option<I::Item>
where
    I: IntoIterator,
    I::Item: Ord,
{
    items.into_iter().reduce(|a, b| if b > a { b } else { a })
}

assert_eq!(largest(vec![3, 9, 2]), Some(9));
assert_eq!(largest(&["b", "a"]), Some(&"b"));   // works on references too
assert_eq!(largest(Vec::<i32>::new()), None);
```

Or simply `items.into_iter().max()`. Explain the choices: `IntoIterator` accepts collections and references, `Option` handles the empty case, and no `Clone` bound is needed because items are moved.

</details>

#### Implement a simple LRU cache.

<details>
<summary>Answer</summary>

```rust
use std::collections::{HashMap, VecDeque};
use std::hash::Hash;

pub struct Lru<K, V> {
    capacity: usize,
    map: HashMap<K, V>,
    order: VecDeque<K>,      // front = least recently used
}

impl<K: Hash + Eq + Clone, V> Lru<K, V> {
    pub fn new(capacity: usize) -> Self {
        assert!(capacity > 0);
        Self { capacity, map: HashMap::new(), order: VecDeque::new() }
    }

    fn touch(&mut self, key: &K) {
        if let Some(pos) = self.order.iter().position(|k| k == key) {
            let k = self.order.remove(pos).unwrap();
            self.order.push_back(k);
        }
    }

    pub fn get(&mut self, key: &K) -> Option<&V> {
        if self.map.contains_key(key) {
            self.touch(key);
        }
        self.map.get(key)
    }

    pub fn put(&mut self, key: K, value: V) {
        if self.map.insert(key.clone(), value).is_some() {
            self.touch(&key);
            return;
        }
        self.order.push_back(key);
        if self.order.len() > self.capacity {
            if let Some(old) = self.order.pop_front() {
                self.map.remove(&old);
            }
        }
    }
}
```

This is O(n) per access because of `position`. Say so, and describe the O(1) version: a hash map from key to node in a doubly linked list, implemented with an index-based arena (or the `lru` crate). Interviewers mostly want to see you reason about the borrow checker (`get` takes `&mut self` because it updates recency) and complexity.

</details>

## References

- [The Rust Programming Language](https://doc.rust-lang.org/book/)
- [Rust API Guidelines](https://rust-lang.github.io/api-guidelines/)
- [The Rustonomicon](https://doc.rust-lang.org/nomicon/) for unsafe code
- [Rust Atomics and Locks](https://marabos.nl/atomics/) by Mara Bos
- [Asynchronous Programming in Rust](https://rust-lang.github.io/async-book/)
- [Tokio tutorial](https://tokio.rs/tokio/tutorial)
