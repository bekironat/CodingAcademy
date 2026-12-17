# Rust Deep Dive — How Rust Really Works

Thirteen lectures on what happens underneath safe Rust: memory layout, the borrow checker, trait dispatch, atomics, futures, `unsafe` and FFI. For readers who finished the Introduction (or already write Rust) and want to reason about their code the way the compiler does.

Targets **stable Rust 1.100**, **2024 edition**, on 64-bit targets unless stated otherwise.

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **Rust example** and **Walk through** | Runnable code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Commands and tools to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** The Rust Reference and the standard library documentation define guarantees. What you observe with one compiler version, target or optimisation level (a size, an assembly listing, a timing) is evidence about that setup, not a language guarantee. Default struct layout, for example, is explicitly unspecified.

## Contents

- [Phase I — Ownership under the hood](#phase-i-ownership-under-the-hood) · Ownership under the hood
  - [01. Memory layout, alignment and niches](#lecture-01)
  - [02. Moves, drops and drop flags](#lecture-02)
  - [03. Inside the borrow checker](#lecture-03)
  - [04. Variance and lifetime subtyping](#lecture-04)
- [Phase II — Traits and the type system](#phase-ii-traits-and-the-type-system) · Traits and the type system
  - [05. Monomorphization and vtables](#lecture-05)
  - [06. Coherence, auto traits and marker types](#lecture-06)
  - [07. Closures and iterators, compiled](#lecture-07)
- [Phase III — Concurrency internals](#phase-iii-concurrency-internals) · Concurrency internals
  - [08. Interior mutability and UnsafeCell](#lecture-08)
  - [09. Atomics, memory ordering and a spinlock](#lecture-09)
  - [10. Futures, Pin and a tiny executor](#lecture-10)
- [Phase IV — Unsafe and systems Rust](#phase-iv-unsafe-and-systems-rust) · Unsafe and systems Rust
  - [11. Unsafe Rust and building a vector](#lecture-11)
  - [12. FFI and the C ABI](#lecture-12)
  - [13. Performance engineering](#lecture-13)

## Phase I — Ownership under the hood

<a id="lecture-01"></a>
### Lecture 01 — Memory layout, alignment and niches

#### You will be able to

- Predict the size and alignment of structs, enums, references and trait objects.
- Explain how the niche optimisation makes `Option<&T>` free.
- Choose between `repr(Rust)`, `repr(C)`, `repr(transparent)` and `repr(u8)`.

#### Why this matters

Layout decides how much memory your data takes, how well it fits in cache, and whether it can cross an FFI boundary. Rust gives the compiler freedom to optimise layout by default, so knowing what is and isn't guaranteed keeps `unsafe` code and C interop correct.

#### Key definitions

- **Size**: the number of bytes between consecutive elements in an array of the type, padding included. Always a multiple of the alignment.
- **Alignment**: the address of a value must be a multiple of this power of two.
- **Padding**: unused bytes inserted to satisfy alignment.
- **Niche**: a bit pattern a type can never hold (null for `&T`, values 2–255 for `bool`), which an enum can reuse to store its discriminant.
- **DST (dynamically sized type)**: a type whose size is known only at runtime: `str`, `[T]`, `dyn Trait`.

#### How it works

For `repr(C)`, fields are laid out in declaration order, each at the next offset that satisfies its alignment, and the struct's alignment is the largest field alignment. For the default `repr(Rust)`, the compiler may **reorder fields** (in practice, roughly by decreasing alignment) to minimise padding. The order is unspecified and may change between compiler versions.

| Type | Size | Align | Note |
|---|---|---|---|
| `u8`, `bool` | 1 | 1 | |
| `u32`, `char` | 4 | 4 | |
| `u64`, `f64`, `usize` | 8 | 8 | |
| `&T`, `Box<T>` (sized `T`) | 8 | 8 | thin pointer |
| `&[T]`, `&str`, `Box<str>` | 16 | 8 | pointer + length |
| `&dyn Trait`, `Box<dyn Trait>` | 16 | 8 | pointer + vtable pointer |
| `String`, `Vec<T>` | 24 | 8 | pointer, capacity, length |
| `Option<&T>`, `Option<Box<T>>` | 8 | 8 | niche: `None` is null |
| `Option<u64>` | 16 | 8 | no niche: separate tag + padding |
| `()` and other zero-sized types | 0 | 1 | |

Enums store a **discriminant** plus room for the largest variant. If some field has a niche, the compiler can hide the discriminant inside it, so the enum costs nothing extra.

#### Rust example

```rust
use std::mem::{align_of, size_of};
use std::num::NonZeroU32;

#[allow(dead_code)]
struct Rusty { a: u8, b: u32, c: u16 }          // default layout: may be reordered

#[allow(dead_code)]
#[repr(C)]
struct CLike { a: u8, b: u32, c: u16 }           // declaration order

#[allow(dead_code)]
enum Shape { Dot, Circle(f32), Rect(f32, f32) }

fn main() {
    println!("Rusty  {} / {}", size_of::<Rusty>(), align_of::<Rusty>());   // 8 / 4 (observed)
    println!("CLike  {} / {}", size_of::<CLike>(), align_of::<CLike>());   // 12 / 4
    println!("Option<&u8>        {}", size_of::<Option<&u8>>());           // 8
    println!("Option<u32>        {}", size_of::<Option<u32>>());           // 8
    println!("Option<NonZeroU32> {}", size_of::<Option<NonZeroU32>>());    // 4
    println!("Shape              {}", size_of::<Shape>());                 // 12
    println!("&str {}  &dyn Fn() {}", size_of::<&str>(), size_of::<&dyn Fn()>()); // 16 16
}
```

#### Walk through

- `CLike`: `a` at offset 0, three bytes of padding, `b` at 4, `c` at 8, then two bytes of tail padding so the size (12) is a multiple of the alignment (4).
- `Rusty`: the compiler can place `b` first, then `c`, then `a`: 4 + 2 + 1 = 7, rounded up to 8. The reorder is why `repr(Rust)` layout is unspecified.
- `Option<u32>` needs a separate tag because every `u32` bit pattern is valid: 4 bytes of value + tag, rounded to 8.
- `NonZeroU32` can never be zero, so `None` uses zero and `Option<NonZeroU32>` stays 4 bytes.
- `Shape`: the largest variant is two `f32`s (8 bytes) plus a discriminant; with alignment 4 the total is 12.

#### Pitfall

```rust
#[repr(C)]
struct Header { tag: u8, len: u32 }
// Reading this from a file with `std::ptr::read(bytes.as_ptr() as *const Header)` assumes:
// the bytes are aligned to 4, the padding layout matches the file format, and the
// endianness matches. None of that is checked.
```

Parse binary formats field by field (`u32::from_le_bytes`) or use a crate designed for it (`zerocopy`, `bytemuck`) that checks these properties.

#### Verify it

- Print `size_of`, `align_of` and `std::mem::offset_of!(Type, field)` for your own types.
- `cargo +nightly rustc -- -Zprint-type-sizes` lists the layout of every type in a crate, including padding and variant sizes (nightly-only flag).
- Compare `repr(Rust)` against `repr(C)` for the same fields. A difference shows reordering on this compiler; the absence of one proves nothing about other versions.

#### Check your understanding

1. What is `size_of::<(u8, u64, u8)>()` likely to be with the default layout, and what is it guaranteed to be at minimum?
2. Why is `size_of::<Option<Box<String>>>()` equal to `size_of::<Box<String>>()`?
3. When must you use `#[repr(C)]`, and what does `#[repr(transparent)]` guarantee instead?

#### Discussion question

Rust deliberately leaves default struct layout unspecified. What would the language lose if it fixed field order to declaration order, as C does? What would it gain?

#### Summary

Size is a multiple of alignment; padding fills the gaps. The default layout may reorder fields, `repr(C)` doesn't. Niches let enums like `Option` hide their tag for free. Slices and trait objects are fat pointers, 16 bytes on 64-bit targets.

<a id="lecture-02"></a>
### Lecture 02 — Moves, drops and drop flags

#### You will be able to

- Describe what a move compiles to and why it is cheap.
- Predict exactly when and in which order destructors run.
- Explain drop flags and partial moves.

#### Why this matters

Destructors close files, release locks and free memory. Knowing precisely when they run is what makes RAII reliable, and it explains surprising behaviour like a lock released too early with `let _ = ...`.

#### Key definitions

- **Move**: a bitwise copy of a value's bytes to a new location, after which the compiler treats the old location as uninitialised.
- **Drop glue**: compiler-generated code that drops a value: it calls `Drop::drop` if implemented, then drops each field.
- **Drop flag**: a hidden runtime boolean the compiler adds when it can't know statically whether a variable still owns its value.
- **Partial move**: moving one field out of a struct, leaving the rest owned by the original variable.

#### How it works

A move of a `String` copies 24 bytes (pointer, capacity, length); the heap buffer is not touched. The optimiser often removes even that copy by constructing the value in place.

At the end of each scope, the compiler inserts drops for every variable that is still initialised, in **reverse declaration order**. Struct fields are then dropped in **declaration order**, after the struct's own `drop`. When initialisation depends on runtime control flow, the compiler keeps a drop flag:

```mermaid
flowchart TD
    A["let s = String::from(..)"] --> B{"cond?"}
    B -- yes --> C["consume(s): s moved, flag = false"]
    B -- no --> D["s still owned, flag = true"]
    C --> E["end of scope: if flag, drop(s)"]
    D --> E
```

#### Rust example

```rust
struct Noisy(&'static str);
impl Drop for Noisy {
    fn drop(&mut self) { println!("drop {}", self.0); }
}

struct Pair { first: Noisy, second: Noisy }
impl Drop for Pair {
    fn drop(&mut self) { println!("drop pair"); }
}

fn consume(n: Noisy) { println!("consumed {}", n.0); }

fn main() {
    let a = Noisy("a");
    let b = Noisy("b");
    if std::env::args().count() > 1 {
        consume(a);                              // moved only on this path
    }
    let _p = Pair { first: Noisy("p1"), second: Noisy("p2") };
    let _ = Noisy("temp");                       // `_` doesn't bind: dropped right away
    println!("end of main");
    let _ = &b;                                  // silence unused warning
}
```

With no arguments, the output is:

```text
drop temp
end of main
drop pair
drop p1
drop p2
drop b
drop a
```

#### Walk through

- `let _ = Noisy("temp")` evaluates the expression and never binds it, so the temporary is dropped at the end of the statement: first line of output.
- At the end of `main`, locals drop in reverse order: `_p`, then `b`, then `a`.
- Dropping `_p` runs `Pair::drop` first, then the fields in declaration order: `p1`, `p2`.
- Whether `a` is dropped at the end depends on the runtime branch, so the compiler keeps a drop flag for it. With an argument, `consume` drops it early and "drop a" is printed inside `consume`'s scope instead.

Partial moves follow the same logic per field:

```rust
let p = Pair2 { first: Noisy("x"), second: Noisy("y") };   // a struct WITHOUT a Drop impl
let f = p.first;        // partial move: p.second is still owned by p
// drop(p);             // error: use of partially moved value
```

Types that implement `Drop` can't be partially moved out of (E0509), because their `drop` expects all fields to be present.

#### Pitfall

```rust
let _ = mutex.lock().unwrap();       // guard dropped immediately: NOT locked below
critical_section();
let _guard = mutex.lock().unwrap();  // correct: held until the end of the scope
```

#### Verify it

- Add `Noisy` values to your own code paths and read the drop order from the output.
- Inspect drop elaboration in MIR: `cargo rustc -- -Zunpretty=mir` on nightly, or the Playground's "Show MIR" option. Look for `drop(_n)` terminators and flag variables.
- `std::mem::needs_drop::<T>()` tells you whether a type has drop glue at all.

#### Check your understanding

1. In what order are three local variables `x`, `y`, `z` (declared in that order) dropped, and in what order are a struct's fields dropped?
2. What is a drop flag, and when does the compiler need one?
3. Why can't you move a field out of a struct that implements `Drop`, and what can you do instead?

#### Discussion question

`std::mem::forget` is a safe function even though it prevents a destructor from running. Why did Rust decide that leaking is "safe", and what does that mean for anyone writing an API that relies on `Drop` for correctness?

#### Summary

A move is a shallow copy plus "the source is now uninitialised". Locals drop in reverse order, fields in declaration order after the outer `drop`. Runtime-dependent ownership uses drop flags. `let _ =` drops immediately; name the binding to keep a guard alive.

<a id="lecture-03"></a>
### Lecture 03 — Inside the borrow checker

#### You will be able to

- Describe the borrow checker as a dataflow analysis over MIR.
- Explain reborrowing and two-phase borrows.
- Recognise the patterns the current checker rejects, and work around them.

#### Why this matters

Fighting the borrow checker is mostly a matter of not knowing what it actually checks. Once you can simulate it, error messages become precise hints rather than obstacles.

#### Key definitions

- **MIR**: Mid-level Intermediate Representation: a simplified control-flow graph of basic blocks the compiler builds from your code. Borrow checking runs on MIR.
- **Loan**: a borrow created at a specific point, such as `&mut v` on line 3.
- **Live reference**: a reference that may still be used later on some path.
- **Reborrow**: creating a new, shorter borrow through an existing reference: `&mut *r` or `&*r`.
- **Two-phase borrow**: a `&mut` borrow that is first "reserved" and only "activated" when used, allowing `v.push(v.len())`.

#### How it works

Conceptually, for each point in the control-flow graph, the checker computes which loans are live (some reference derived from them may still be used later). Then every access is checked against the live loans:

| Access | Conflicts with a live... |
|---|---|
| Read `v` | `&mut` loan of `v` |
| Write or `&mut` borrow `v` | any loan of `v` |
| Move out of `v` | any loan of `v` |

Because liveness is computed from **later uses** (non-lexical lifetimes), a borrow ends at its last use, on each path separately.

**Reborrowing** is why you can pass a `&mut T` to a function and still use it afterwards: the call receives `&mut *r`, a fresh borrow that ends when the call returns, rather than moving `r`.

**Two-phase borrows** let a method call evaluate its arguments using shared borrows of the receiver before the mutable borrow becomes active:

```rust
let mut v = vec![1, 2];
v.push(v.len());     // &mut v reserved, v.len() reads, then &mut v activated
```

#### Rust example

```rust
fn first_or_insert(v: &mut Vec<String>) -> &String {
    // Rejected by today's checker (and accepted by Polonius):
    // if let Some(s) = v.first() { return s; }
    // v.push(String::from("default"));
    // &v[0]

    // Accepted: decide first, borrow after.
    if v.is_empty() {
        v.push(String::from("default"));
    }
    &v[0]
}

fn split_borrows(p: &mut (Vec<i32>, Vec<i32>)) {
    let (a, b) = (&mut p.0, &mut p.1);      // disjoint fields: two &mut at once is fine
    a.push(1);
    b.push(2);
}

fn reborrow(r: &mut i32) {
    bump(r);          // implicitly bump(&mut *r): r is not moved
    bump(r);
    *r += 1;
}
fn bump(x: &mut i32) { *x += 1; }

fn main() {
    let mut v = Vec::new();
    println!("{}", first_or_insert(&mut v));
    let mut p = (vec![], vec![]);
    split_borrows(&mut p);
    let mut n = 0;
    reborrow(&mut n);
    println!("{n}");    // 3
}
```

#### Walk through

- In the commented version, `s` is returned with the caller's lifetime, so the loan from `v.first()` must be live until the function returns **on every path that could return it**. The current checker doesn't distinguish the path that returns from the path that falls through to `push`, so it reports E0502. Polonius tracks loans per path ("origins as sets of loans") and accepts it.
- The checker understands **disjoint fields** of a local or of a place reached through `&mut`: `p.0` and `p.1` can be borrowed mutably at the same time. It does **not** see through method calls: `p.first_mut()` and `p.second_mut()` methods would each borrow all of `p`.
- `bump(r)` reborrows; after the call returns, the reborrow is dead and `r` is usable again.

#### Pitfall

Borrowing a whole struct through a getter when you need a field:

```rust
impl Game {
    fn players(&mut self) -> &mut Vec<Player> { &mut self.players }
    fn tick(&mut self) {
        for p in self.players() {           // &mut self borrowed for the loop...
            // self.score += p.points;      // ...so this is rejected (E0503)
        }
        for p in &mut self.players {        // direct field access: disjoint borrows
            self.score += p.points;         // fine
        }
    }
}
```

#### Verify it

- Read the full error with `rustc --explain E0502`. The labels show where each loan starts, where the conflicting access is, and the later use that keeps the loan alive.
- Delete the later use and watch the error disappear: that's NLL in action.
- On nightly, `-Zpolonius` shows which programs the next-generation checker accepts.

#### Check your understanding

1. Why does `v.push(v.len())` compile even though it seems to need `&mut v` and `&v` at once?
2. What is reborrowing, and why doesn't passing `r: &mut i32` to a function move `r`?
3. Why can you borrow `p.0` and `p.1` mutably at the same time, but not through two `&mut self` methods?

#### Discussion question

The borrow checker is deliberately conservative: it rejects some programs that are actually safe. Discuss the trade-off between a more precise checker (accepting more programs) and one whose rules are simple enough for programmers to predict.

#### Summary

Borrow checking is a liveness analysis over MIR: a loan lives while a reference derived from it may still be used. Reborrows and two-phase borrows make common patterns work. The checker sees disjoint fields but not through function signatures, and today rejects conditional returns of borrows that Polonius will accept.

<a id="lecture-04"></a>
### Lecture 04 — Variance and lifetime subtyping

#### You will be able to

- Explain lifetime subtyping: why `&'static str` can be used where `&'a str` is expected.
- Determine whether a type is covariant, contravariant or invariant in a parameter.
- Explain why `&mut T` is invariant in `T`, with the bug it prevents.

#### Why this matters

Variance explains error messages that mention "lifetime may not live long enough" in code that looks obviously fine, and it is essential when writing `unsafe` types with `PhantomData`.

#### Key definitions

- **Subtype**: `'long: 'short` means `'long` outlives `'short`, so `&'long T` is a subtype of `&'short T` and can be used wherever the shorter one is expected.
- **Covariant** in `T`: `F<Sub>` is a subtype of `F<Super>`. Lifetimes can shrink.
- **Contravariant**: the relation flips. This happens only for function arguments: a function that accepts references of any short lifetime, `fn(&'short T)`, can be used where one that only needs to accept long-lived references, `fn(&'long T)`, is expected.
- **Invariant**: no relation; the parameter must match exactly.

#### How it works

| Type | Variance in `'a` | Variance in `T` |
|---|---|---|
| `&'a T` | covariant | covariant |
| `&'a mut T` | covariant | **invariant** |
| `Box<T>`, `Vec<T>`, `Option<T>` | — | covariant |
| `Cell<T>`, `RefCell<T>`, `UnsafeCell<T>` | — | **invariant** |
| `fn(T) -> U` | — | **contra**variant in `T`, covariant in `U` |
| `*const T` / `*mut T` | — | covariant / invariant |

A struct's variance in a parameter is computed from its fields: if any field is invariant in `T`, the struct is invariant in `T`.

Why must `&mut T` be invariant? If `&mut &'static str` were a subtype of `&mut &'a str`, you could write a short-lived string through it:

#### Rust example

```rust
fn overwrite<'a>(slot: &mut &'a str, value: &'a str) {
    *slot = value;
}

fn main() {
    let mut forever: &'static str = "static";
    {
        let local = String::from("short-lived");
        // overwrite(&mut forever, &local);
        // error[E0597]: `local` does not live long enough
        // If &mut were covariant, 'a could shrink to local's scope, `forever` would
        // point into `local` after it is dropped: a dangling &'static str.
        let mut shorter: &str = forever;        // fine: copy the reference, &'static → &'a
        overwrite(&mut shorter, &local);
        println!("{shorter}");
    }
    println!("{forever}");
}
```

#### Walk through

- `let mut shorter: &str = forever;` uses covariance of `&'a T` in `'a`: a `&'static str` is accepted where a shorter lifetime is expected.
- `overwrite(&mut forever, &local)` would need `&mut &'static str` to act as `&mut &'local str`. Because `&mut T` is invariant in `T`, `'a` must be exactly `'static`, and `&local` isn't `'static`: rejected.
- With `shorter`, `'a` is inferred as the inner block's region, which `local` satisfies.

#### Pitfall

An `unsafe` container that stores `*mut T` is invariant in `T` and doesn't tell the compiler it owns `T`. Use `NonNull<T>` (covariant) plus `PhantomData<T>` ("this type owns a `T`") as `Vec` does; otherwise users get confusing lifetime errors, or the drop checker allows unsound code.

#### Verify it

- Write a function `fn shrink<'a>(x: &'static str) -> &'a str { x }` (compiles: covariance) and `fn shrink_mut<'a, 'b>(x: &'a mut &'static str) -> &'a mut &'b str { x }` (fails: invariance).
- The Reference's "Subtyping and Variance" chapter has the full table; the Rustonomicon explains `PhantomData` choices.

#### Check your understanding

1. Why can a `&'static str` be passed to a function that takes `&'a str`?
2. Give the variance of `Vec<T>`, `Cell<T>` and `fn(T)` in `T`.
3. Explain, with an example, the bug that would be possible if `&mut T` were covariant in `T`.

#### Discussion question

Variance is inferred automatically and rarely written down. Should Rust require explicit variance annotations on type parameters (as Scala and Kotlin allow with `+T`/`out T`)? Consider readability, API stability and how often programmers think about it.

#### Summary

Longer lifetimes are subtypes of shorter ones. Shared references and owning containers are covariant; anything that allows writing through it (`&mut T`, `Cell<T>`) is invariant; function arguments are contravariant. Invariance of `&mut T` is what stops you from storing short-lived references in long-lived slots.

## Phase II — Traits and the type system

<a id="lecture-05"></a>
### Lecture 05 — Monomorphization and vtables

#### You will be able to

- Describe what code the compiler generates for generic and `dyn` calls.
- Explain the layout of a vtable and of `Box<dyn Trait>`.
- Choose between static and dynamic dispatch with evidence.

#### Why this matters

The choice between generics and trait objects affects runtime speed, binary size and compile time. Guessing leads either to bloated binaries or to virtual calls in hot loops.

#### Key definitions

- **Monomorphization**: generating a separate copy of a generic function for every set of concrete type arguments it's used with.
- **Vtable**: a static table, one per (concrete type, trait) pair, holding the type's size, alignment, drop function and a pointer for each trait method.
- **Trait object**: a value of type `dyn Trait` behind a pointer; the pointer carries the vtable address.
- **Devirtualisation**: the optimiser replacing a vtable call with a direct call when it can prove the concrete type.

#### How it works

```mermaid
flowchart LR
    obj["Box&lt;dyn Shape&gt; (16 bytes)"] --> data["heap: Circle { r }"]
    obj --> vt["vtable for (Circle, Shape)"]
    vt --> d["drop_in_place::&lt;Circle&gt;"]
    vt --> s["size = 8, align = 8"]
    vt --> m["Circle::area"]
```

A call `shape.area()` on `&dyn Shape` loads the method pointer from the vtable and calls it indirectly. The compiler can't inline across that call unless it devirtualises.

A generic call `total::<Circle>(...)` is a direct call to a function specialised for `Circle`, which can be inlined and vectorised.

#### Rust example

```rust
trait Shape { fn area(&self) -> f64; }

struct Circle { r: f64 }
struct Square { s: f64 }
impl Shape for Circle { fn area(&self) -> f64 { 3.14159 * self.r * self.r } }
impl Shape for Square { fn area(&self) -> f64 { self.s * self.s } }

// Static dispatch: one copy per T
fn total_static<T: Shape>(shapes: &[T]) -> f64 {
    shapes.iter().map(Shape::area).sum()
}

// Dynamic dispatch: one copy, indirect calls
fn total_dyn(shapes: &[Box<dyn Shape>]) -> f64 {
    shapes.iter().map(|s| s.area()).sum()
}

// Closed set of types: an enum gives static dispatch AND a mixed collection
enum AnyShape { Circle(Circle), Square(Square) }
impl AnyShape {
    fn area(&self) -> f64 {
        match self { AnyShape::Circle(c) => c.area(), AnyShape::Square(s) => s.area() }
    }
}

fn main() {
    let circles = vec![Circle { r: 1.0 }, Circle { r: 2.0 }];
    let mixed: Vec<Box<dyn Shape>> = vec![Box::new(Circle { r: 1.0 }), Box::new(Square { s: 2.0 })];
    let enums = vec![AnyShape::Circle(Circle { r: 1.0 }), AnyShape::Square(Square { s: 2.0 })];
    println!("{:.2} {:.2} {:.2}",
        total_static(&circles), total_dyn(&mixed),
        enums.iter().map(AnyShape::area).sum::<f64>());
}
```

#### Walk through

- `total_static::<Circle>` is compiled once for `Circle`. `Circle::area` is inlined into the loop.
- `total_dyn` is compiled once. Each iteration loads two pointers from the fat `Box`, then the method pointer from the vtable, then calls indirectly. It also needed one heap allocation per shape.
- The enum version is a closed-world alternative: no allocation, a `match` the optimiser can see through. It doesn't let other crates add shapes, which is the one thing `dyn` is uniquely good at.

#### Pitfall

Assuming `dyn` is always slow. An indirect call costs a few nanoseconds when it is well predicted; it matters inside tight inner loops, not around I/O or per-request logic. Conversely, deep generic stacks can multiply compile times and binary size. Measure.

#### Verify it

- Count instantiations: `cargo llvm-lines` (a cargo subcommand) shows which generic functions generate the most code.
- Look at the assembly with `cargo asm` (cargo-show-asm) or Compiler Explorer: a `call qword ptr [reg + offset]` is a vtable call.
- Benchmark both versions with `criterion` on realistic data sizes before deciding.

#### Check your understanding

1. What does a vtable contain besides the trait's methods, and why?
2. Why does `&dyn Shape` take 16 bytes while `&Circle` takes 8?
3. Name two situations where an enum is a better choice than `Box<dyn Trait>`, and one where it isn't.

#### Discussion question

Some languages (Swift, C#) let the runtime choose between specialised and shared generic code. Rust makes the programmer choose explicitly with generics versus `dyn`. Which approach do you prefer for a large codebase, and why?

#### Summary

Generics are monomorphized: fast, inlinable, but each type adds code. `dyn Trait` uses a fat pointer and a vtable with size, alignment, drop and methods: one copy, indirect calls. A closed set of types is often best as an enum.

<a id="lecture-06"></a>
### Lecture 06 — Coherence, auto traits and marker types

#### You will be able to

- State the orphan rule and explain how coherence keeps trait resolution unambiguous.
- Explain how auto traits (`Send`, `Sync`, `Unpin`) are derived structurally.
- Use `PhantomData` to express ownership and variance in generic types.

#### Why this matters

Coherence is why adding a dependency never changes which `impl` your code calls, and why some impls you want to write are rejected. Auto traits are how thread safety propagates through every type you write without annotations.

#### Key definitions

- **Coherence**: the property that for any type and trait, there is at most one applicable impl.
- **Orphan rule**: an impl `impl Trait for Type` is allowed only if `Trait` or `Type` is local (with rules for generic and fundamental types).
- **Auto trait**: a trait implemented automatically for a type when all of its fields implement it (`Send`, `Sync`, `Unpin`, `UnwindSafe`, `RefUnwindSafe`).
- **Negative impl**: an explicit opt-out of an auto trait, such as `impl !Send for Rc<T>` in the standard library.
- **`PhantomData<T>`**: a zero-sized marker that makes a type act, for the compiler, as if it contained a `T`.

#### How it works

Coherence has two halves:

- **Overlap check**: two impls in the same crate can't apply to the same type. `impl<T: Display> MyTrait for T` and `impl MyTrait for Vec<u8>` overlap if `Vec<u8>` could ever implement `Display`, so they are rejected (specialisation, which would allow this, isn't stable).
- **Orphan check**: across crates, impls are restricted so that two independent crates can never write overlapping impls.

Auto traits are computed structurally:

```text
struct Job { id: u64, name: String, data: Rc<Vec<u8>> }
Send(Job) = Send(u64) ∧ Send(String) ∧ Send(Rc<Vec<u8>>) = true ∧ true ∧ false = false
```

`PhantomData` participates in this, and in variance and drop checking, exactly as a field of its type parameter would.

#### Rust example

```rust
use std::marker::PhantomData;

// A typed ID: the same u64, but IDs for different tables can't be mixed up.
struct Id<T> { raw: u64, _table: PhantomData<fn() -> T> }

impl<T> Id<T> {
    fn new(raw: u64) -> Self { Id { raw, _table: PhantomData } }
}
impl<T> Clone for Id<T> { fn clone(&self) -> Self { *self } }
impl<T> Copy for Id<T> {}

struct User;
struct Order;

fn load_user(id: Id<User>) -> String { format!("user {}", id.raw) }

// Opting out of Send/Sync: a handle that must stay on the thread that created it.
struct ThreadBound { handle: usize, _not_send: PhantomData<*const ()> }

fn assert_send<T: Send>() {}

fn main() {
    let u: Id<User> = Id::new(7);
    let _o: Id<Order> = Id::new(7);
    println!("{}", load_user(u));
    // load_user(_o);                     // error: expected Id<User>, found Id<Order>
    assert_send::<Id<User>>();             // Send even if User weren't: fn() -> T is always Send
    // assert_send::<ThreadBound>();       // error: *const () cannot be sent between threads
    let _t = ThreadBound { handle: 1, _not_send: PhantomData };
    let _ = _t.handle;
}
```

#### Walk through

- `Id<T>` stores no `T`, but the type parameter must be used; `PhantomData` uses it.
- The choice `PhantomData<fn() -> T>` rather than `PhantomData<T>` matters: it says "produces `T`" without owning one, so `Id<T>` is `Send`, `Sync` and covariant regardless of `T`, and the drop checker doesn't think dropping an `Id` drops a `T`.
- Manual `Clone`/`Copy` impls avoid the `T: Clone` bound that `#[derive]` would add.
- `PhantomData<*const ()>` makes `ThreadBound` `!Send + !Sync`, because raw pointers are neither. On stable Rust this is the standard way to opt out (negative impls are unstable for user code).

#### Pitfall

Deriving traits on generic wrappers adds bounds on all type parameters: `#[derive(Clone)] struct Id<T>` implements `Clone` only when `T: Clone`, even though no `T` is stored. Write the impl by hand when the bound is wrong.

#### Verify it

- Write `fn assert_send<T: Send>() {}` / `assert_sync` checks in tests to lock in thread-safety guarantees of public types; a field change that breaks them then fails the build.
- Read the error for a conflicting impl (E0119) and an orphan impl (E0117) by writing one of each.

#### Check your understanding

1. What does coherence guarantee, and why does that require the orphan rule?
2. How does the compiler decide whether `struct Job { data: Rc<Vec<u8>> }` is `Send`?
3. What is the difference between `PhantomData<T>`, `PhantomData<fn() -> T>` and `PhantomData<*const T>` in a type's auto traits?

#### Discussion question

The orphan rule sometimes forces awkward newtypes, for example to implement `serde::Serialize` for a type from another crate. Discuss the alternatives other languages use (Haskell's orphan instances, Swift's retroactive conformances) and whether Rust's restriction is worth it.

#### Summary

Coherence guarantees a single impl per type and trait; the overlap and orphan checks enforce it. Auto traits propagate structurally from fields, and raw pointers or `Rc` opt a type out. `PhantomData` tells the compiler what a type logically owns or produces, affecting auto traits, variance and drop checking.

<a id="lecture-07"></a>
### Lecture 07 — Closures and iterators, compiled

#### You will be able to

- Describe the anonymous struct the compiler creates for a closure.
- Explain how an iterator chain becomes a single loop.
- Recognise when an iterator version is faster than indexing, and when it isn't.

#### Why this matters

Idiomatic Rust leans heavily on closures and iterator chains. Trusting them in hot code requires knowing what they compile to.

#### Key definitions

- **Closure type**: a unique, unnameable struct holding the captured variables, with an implementation of `Fn`, `FnMut` and/or `FnOnce`.
- **Capture mode**: by shared reference, by mutable reference, or by value, chosen per variable (and, since the 2021 edition, per field path).
- **Adapter**: an iterator struct that wraps another iterator, such as `Map<I, F>`.
- **Inlining**: replacing a call with the callee's body, enabling further optimisation.

#### How it works

The closure `|x| x + offset` capturing `offset: &i32` compiles roughly to:

```rust
struct Closure<'a> { offset: &'a i32 }
impl<'a> Fn<(i32,)> for Closure<'a> {        // pseudo-code: these traits can't be implemented by hand on stable
    fn call(&self, (x,): (i32,)) -> i32 { x + *self.offset }
}
```

A chain such as `v.iter().filter(p).map(f).sum()` creates `Map<Filter<slice::Iter<'_, T>, P>, F>`. `sum` calls `next` in a loop; each `next` calls the inner `next`; every call is to a known concrete type, so LLVM inlines the whole tower into one loop body.

Slice iterators also avoid bounds checks: `slice::Iter` walks a pointer from start to end, whereas `v[i]` in a loop must check `i < len` unless the optimiser can prove it.

#### Rust example

```rust
pub fn sum_even_squares_iter(v: &[u32]) -> u32 {
    v.iter().filter(|&&x| x % 2 == 0).map(|&x| x * x).sum()
}

pub fn sum_even_squares_loop(v: &[u32]) -> u32 {
    let mut total = 0;
    for i in 0..v.len() {
        let x = v[i];                     // bounds check, usually removed here because i < v.len()
        if x % 2 == 0 { total += x * x; }
    }
    total
}

pub fn closure_sizes() {
    let a = 1u64;
    let b = String::from("hi");
    let by_ref = || a + 1;                 // captures &a: 8 bytes
    let by_value = move || b.len();        // captures String: 24 bytes
    let nothing = || 42;                   // zero-sized
    println!("{} {} {}",
        std::mem::size_of_val(&by_ref),
        std::mem::size_of_val(&by_value),
        std::mem::size_of_val(&nothing));  // 8 24 0
}

fn main() {
    let v: Vec<u32> = (1..=10).collect();
    assert_eq!(sum_even_squares_iter(&v), sum_even_squares_loop(&v));
    closure_sizes();
}
```

#### Walk through

- `filter(|&&x| ...)`: `iter()` yields `&u32`, and `filter` passes a reference to the item, `&&u32`; the pattern `&&x` copies the number out.
- In release builds, both versions typically compile to the same vectorised loop. The iterator version gets there without relying on bounds-check elimination.
- A closure's size is exactly its captures: a capture-free closure is zero-sized, and calling it through a generic parameter costs nothing.

#### Pitfall

`collect()` in the middle of a chain to "simplify" it allocates a full intermediate `Vec`:

```rust
let evens: Vec<_> = v.iter().filter(|x| *x % 2 == 0).collect();   // allocation
let total: u32 = evens.iter().map(|x| *x * *x).sum();
// Keep it one chain unless you need the intermediate collection twice.
```

#### Verify it

- Paste both functions into Compiler Explorer with `-C opt-level=3` and compare the loops.
- `std::mem::size_of_val(&closure)` shows what a closure captured.
- For hot paths, benchmark: iterator chains with `chain`, `flat_map` or `skip_while` occasionally optimise worse than a plain loop.

#### Check your understanding

1. What does the compiler generate for a closure that captures one variable by reference?
2. Why is `|| 42` zero-sized, and why does that matter for generic code that takes `F: Fn() -> i32`?
3. Why can an iterator over a slice avoid bounds checks that indexing needs?

#### Discussion question

Iterator chains move control flow into library code (`Filter::next`, `Map::next`). Discuss the readability and debuggability costs of this style versus plain loops, and where you'd draw the line in a team codebase.

#### Summary

A closure is an anonymous struct of its captures plus a `call` method. Iterator chains are nested concrete types that LLVM inlines into one loop, often without bounds checks. Zero-sized closures and inlining make the abstraction free; intermediate `collect`s are not.

## Phase III — Concurrency internals

<a id="lecture-08"></a>
### Lecture 08 — Interior mutability and UnsafeCell

#### You will be able to

- Explain why `UnsafeCell` is the only legal way to mutate through `&T`.
- Describe how `Cell` and `RefCell` stay sound without the borrow checker.
- Implement a minimal `Cell`-like type and state its safety argument.

#### Why this matters

`Rc<RefCell<T>>`, `Mutex<T>`, atomics, `OnceLock` and every lazy cache are built on interior mutability. Understanding the base layer explains their rules and their costs.

#### Key definitions

- **`UnsafeCell<T>`**: the primitive that opts a memory location out of the "shared means immutable" assumption. `get()` returns `*mut T`.
- **`Cell<T>`**: interior mutability by moving values in and out (`get` for `Copy` types, `set`, `replace`, `take`); never exposes a reference to the inside.
- **`RefCell<T>`**: interior mutability with a runtime borrow counter; `borrow()` and `borrow_mut()` return guards.

#### How it works

The compiler assumes that data behind a `&T` doesn't change while the reference is live (except inside an `UnsafeCell`). It uses this for optimisation, e.g. keeping a value in a register across a function call. Mutating through `&T` any other way, even with `unsafe` casts, is **undefined behaviour**.

`Cell<T>` is sound because it never hands out `&T` or `&mut T` to its contents, and because it is `!Sync`, so only one thread can touch it. Every operation is a complete read or write of the value.

`RefCell<T>` keeps a counter: `0` free, `n > 0` shared borrows, `-1` (in practice a sentinel) mutably borrowed. `borrow_mut` checks the counter is 0, sets it, and returns a `RefMut` guard whose `Drop` resets it.

| | Cost per access | Failure mode | Threads |
|---|---|---|---|
| `Cell<T>` | none | none (no references) | one |
| `RefCell<T>` | counter check | panic (`try_borrow*` returns `Err`) | one |
| `Mutex<T>` | lock/unlock (atomic op; syscall if contended) | blocks; poisoning on panic | many |
| `RwLock<T>` | as above | blocks | many |
| Atomics | one atomic instruction | none | many |

#### Rust example

```rust
use std::cell::UnsafeCell;

/// A minimal Cell for Copy types.
pub struct MyCell<T> { value: UnsafeCell<T> }

// UnsafeCell<T> is !Sync, so MyCell<T> is automatically !Sync: it can't be shared across threads.

impl<T: Copy> MyCell<T> {
    pub fn new(value: T) -> Self { MyCell { value: UnsafeCell::new(value) } }

    pub fn get(&self) -> T {
        // SAFETY: MyCell is !Sync, so no other thread can be writing. We never hand out
        // references into the cell, so no reference can observe this read changing.
        unsafe { *self.value.get() }
    }

    pub fn set(&self, value: T) {
        // SAFETY: as above; no reference to the contents exists that the write could invalidate.
        unsafe { *self.value.get() = value; }
    }
}

struct Counter { hits: MyCell<u32> }

impl Counter {
    fn record(&self) { self.hits.set(self.hits.get() + 1); }   // mutation through &self
}

fn main() {
    let c = Counter { hits: MyCell::new(0) };
    c.record();
    c.record();
    println!("{}", c.hits.get());   // 2
}
```

#### Walk through

- `UnsafeCell::get(&self) -> *mut T` is safe to call; dereferencing the pointer is what needs `unsafe`, and the safety comment explains why it's fine here.
- Restricting `get` to `T: Copy` means we return a copy, never a reference into the cell. If `MyCell` had a method returning `&T`, a later `set` would mutate data a live `&T` points to: undefined behaviour.
- Sharing `&Counter` across threads would be a data race; `!Sync`, inherited from `UnsafeCell`, makes the compiler forbid it.

#### Pitfall

```rust
let x = 5;
let p = &x as *const i32 as *mut i32;
unsafe { *p = 6; }   // UB: x is not inside an UnsafeCell
```

The compiler may have already used `5`. This case is so obvious that rustc rejects it outright (the deny-by-default `invalid_reference_casting` lint); hide the cast inside a helper function that takes `*const i32` and Miri reports the undefined behaviour instead.

#### Verify it

- `cargo +nightly miri test` on code like the pitfall reports the undefined behaviour.
- `RefCell` panics are deterministic: write a test that double-borrows and assert it panics with `#[should_panic(expected = "already borrowed")]`.

#### Check your understanding

1. Why is mutating through `&T` undefined behaviour unless the data is inside an `UnsafeCell`?
2. What two properties make `Cell<T>` sound without any runtime checks?
3. Why is `RefCell<T>` not `Sync`, and what do you use instead across threads?

#### Discussion question

`RefCell` turns compile-time borrow errors into runtime panics. When is that trade-off acceptable in production code, and what designs avoid needing `RefCell` at all?

#### Summary

Shared references promise immutability to the optimiser; `UnsafeCell` is the only exception. `Cell` stays sound by never handing out references; `RefCell` by counting borrows at runtime; both are single-threaded. Thread-safe versions are `Mutex`, `RwLock` and atomics.

<a id="lecture-09"></a>
### Lecture 09 — Atomics, memory ordering and a spinlock

#### You will be able to

- Explain why compilers and CPUs reorder memory operations.
- Use `Acquire`/`Release` to publish data between threads.
- Build a correct spinlock and explain each ordering in it.

#### Why this matters

Locks, channels, `Arc` and every lock-free structure are built from atomics. Choosing orderings wrongly gives bugs that appear only on some CPUs, under load, rarely.

#### Key definitions

- **Atomic operation**: a read, write or read-modify-write that other threads observe as indivisible.
- **Happens-before**: the ordering relation between operations that guarantees visibility of earlier writes.
- **Release store / acquire load**: when an acquire load reads the value written by a release store, everything before the store happens-before everything after the load.
- **Compare-and-exchange (CAS)**: atomically "if the value is `expected`, replace it with `new`".

#### How it works

Without synchronisation, a thread may observe another thread's writes in a different order from the program order: the compiler reorders independent instructions, and CPUs (notably ARM) buffer and reorder memory operations. Atomic orderings constrain this:

```mermaid
sequenceDiagram
    participant P as Producer
    participant C as Consumer
    P->>P: DATA = 42 (plain write)
    P->>P: READY.store(true, Release)
    C->>C: READY.load(Acquire) sees true
    C->>C: read DATA: guaranteed 42
```

`Relaxed` keeps each atomic variable consistent (all threads agree on its modification order) but orders nothing else. `SeqCst` adds a single global order of all `SeqCst` operations.

#### Rust example

```rust
use std::cell::UnsafeCell;
use std::hint;
use std::ops::{Deref, DerefMut};
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;

pub struct SpinLock<T> {
    locked: AtomicBool,
    value: UnsafeCell<T>,
}

// SAFETY: the lock guarantees exclusive access to `value`, so sharing the lock between
// threads is fine whenever T itself may be sent to another thread.
unsafe impl<T: Send> Sync for SpinLock<T> {}

pub struct Guard<'a, T> { lock: &'a SpinLock<T> }

impl<T> SpinLock<T> {
    pub const fn new(value: T) -> Self {
        SpinLock { locked: AtomicBool::new(false), value: UnsafeCell::new(value) }
    }

    pub fn lock(&self) -> Guard<'_, T> {
        while self.locked
            .compare_exchange_weak(false, true, Ordering::Acquire, Ordering::Relaxed)
            .is_err()
        {
            while self.locked.load(Ordering::Relaxed) {
                hint::spin_loop();           // tell the CPU we're spinning
            }
        }
        Guard { lock: self }
    }
}

impl<T> Deref for Guard<'_, T> {
    type Target = T;
    fn deref(&self) -> &T {
        // SAFETY: holding the guard means we hold the lock: no other access exists.
        unsafe { &*self.lock.value.get() }
    }
}
impl<T> DerefMut for Guard<'_, T> {
    fn deref_mut(&mut self) -> &mut T {
        // SAFETY: as above, and &mut self guarantees this guard isn't aliased.
        unsafe { &mut *self.lock.value.get() }
    }
}
impl<T> Drop for Guard<'_, T> {
    fn drop(&mut self) {
        self.lock.locked.store(false, Ordering::Release);
    }
}

fn main() {
    static COUNTER: SpinLock<u64> = SpinLock::new(0);
    thread::scope(|s| {
        for _ in 0..4 {
            s.spawn(|| for _ in 0..10_000 { *COUNTER.lock() += 1; });
        }
    });
    println!("{}", *COUNTER.lock());   // 40000
}
```

#### Walk through

- `compare_exchange_weak(false, true, Acquire, Relaxed)`: on success, the `Acquire` pairs with the previous holder's `Release` store in `drop`, so all their writes to `value` are visible to us. On failure, nothing was acquired, so `Relaxed` is enough. `_weak` may fail spuriously, which is fine inside a loop and cheaper on ARM.
- The inner `load(Relaxed)` loop waits without hammering the cache line with writes (a "test and test-and-set" lock).
- `drop` stores `false` with `Release`: our writes to `value` happen-before the next acquirer's reads.
- `unsafe impl Sync` requires `T: Send`, not `T: Sync`: the lock hands `&mut T` to one thread at a time, which is like sending it.

#### Pitfall

Using `Relaxed` for the lock itself:

```rust
// .compare_exchange_weak(false, true, Ordering::Relaxed, Ordering::Relaxed)
// store(false, Ordering::Relaxed)
```

The lock still excludes other holders, but writes to `value` made by one holder are not guaranteed to be visible to the next. The bug may never show on x86 (whose hardware ordering is strong) and appear on ARM.

#### Verify it

- Run concurrency tests under `loom` (a crate that explores thread interleavings and weak-memory behaviours) or Miri, which detects data races.
- Run stress tests on an ARM machine (Apple Silicon, Graviton) as well as x86.
- In production, prefer `std::sync::Mutex`: it spins briefly and then parks the thread through the OS (futex on Linux).

#### Check your understanding

1. Why are plain (non-atomic) writes to `value` visible to the next lock holder in the spinlock above?
2. Why does `SpinLock<T>` implement `Sync` when `T: Send`, rather than when `T: Sync`?
3. When is `Relaxed` ordering sufficient? Give one correct and one incorrect use.

#### Discussion question

Spinlocks are rarely the right choice in user-space code. Discuss when spinning beats blocking, why OS-level parking exists, and why a spinlock can be catastrophic when threads outnumber CPU cores.

#### Summary

Compilers and CPUs reorder memory operations; atomic orderings restrict that. A release store paired with an acquire load that reads it creates happens-before, which is how locks publish data. `Relaxed` is only for values that don't guard other data. Verify with loom, Miri and weakly ordered hardware.

<a id="lecture-10"></a>
### Lecture 10 — Futures, Pin and a tiny executor

#### You will be able to

- Describe the state machine an `async fn` compiles into.
- Explain the roles of `poll`, `Waker` and `Pin`.
- Write a minimal executor that runs a future to completion.

#### Why this matters

Async Rust is a library-level system built on a small language feature. Bugs like stalled tasks, `!Send` futures and blocking executors make sense only once you know how polling works.

#### Key definitions

- **`Future`**: `trait Future { type Output; fn poll(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Self::Output>; }`
- **`Poll`**: `Ready(T)` or `Pending`.
- **`Waker`**: a handle the future stores so the event source can say "poll me again".
- **Executor**: the loop that polls tasks when they are woken.
- **`Pin<P>`**: a pointer wrapper promising the pointee won't move (unless it's `Unpin`).

#### How it works

```rust
async fn add_later(a: u32) -> u32 {
    let b = fetch().await;       // await point 1
    a + b
}
```

compiles to (roughly) an enum:

```rust
enum AddLater {
    Start { a: u32 },
    Waiting { a: u32, fut: FetchFuture },   // locals alive across the await live here
    Done,
}
```

Each `poll` resumes from the current state: it polls the inner future; if that returns `Pending`, it returns `Pending` too; if `Ready(b)`, it computes `a + b` and returns `Ready`.

If a local borrowed another local across an `.await`, the state would contain a pointer into itself. Moving it would break that pointer, so `poll` requires `Pin<&mut Self>`: once polled, the future stays where it is.

```mermaid
sequenceDiagram
    participant E as Executor
    participant F as Future
    participant S as Event source
    E->>F: poll(cx)
    F->>S: register cx.waker()
    F-->>E: Pending
    S->>E: waker.wake() (data ready)
    E->>F: poll(cx)
    F-->>E: Ready(value)
```

#### Rust example

```rust
use std::future::Future;
use std::pin::pin;
use std::sync::{Arc, Condvar, Mutex};
use std::task::{Context, Poll, Wake, Waker};
use std::thread;
use std::time::Duration;

/// Wakes the executor thread by flipping a flag and notifying a condvar.
struct Signal { woken: Mutex<bool>, cond: Condvar }

impl Wake for Signal {
    fn wake(self: Arc<Self>) {
        *self.woken.lock().unwrap() = true;
        self.cond.notify_one();
    }
}

/// Runs one future to completion on the current thread.
fn block_on<F: Future>(future: F) -> F::Output {
    let mut future = pin!(future);                      // pinned on the stack
    let signal = Arc::new(Signal { woken: Mutex::new(false), cond: Condvar::new() });
    let waker = Waker::from(signal.clone());
    let mut cx = Context::from_waker(&waker);
    loop {
        if let Poll::Ready(output) = future.as_mut().poll(&mut cx) {
            return output;
        }
        let mut woken = signal.woken.lock().unwrap();
        while !*woken {
            woken = signal.cond.wait(woken).unwrap();   // sleep until woken
        }
        *woken = false;
    }
}

/// A future that completes after a delay, using a helper thread as its "event source".
struct Delay { shared: Arc<Mutex<(bool, Option<Waker>)>>, started: bool, ms: u64 }

impl Future for Delay {
    type Output = ();
    fn poll(mut self: std::pin::Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<()> {
        let mut state = self.shared.lock().unwrap();
        if state.0 { return Poll::Ready(()); }
        state.1 = Some(cx.waker().clone());             // always store the latest waker
        drop(state);
        if !self.started {
            self.started = true;
            let shared = self.shared.clone();
            let ms = self.ms;
            thread::spawn(move || {
                thread::sleep(Duration::from_millis(ms));
                let mut state = shared.lock().unwrap();
                state.0 = true;
                if let Some(w) = state.1.take() { w.wake(); }
            });
        }
        Poll::Pending
    }
}

fn delay(ms: u64) -> Delay {
    Delay { shared: Arc::new(Mutex::new((false, None))), started: false, ms }
}

fn main() {
    let result = block_on(async {
        delay(50).await;
        delay(50).await;
        "done after two delays"
    });
    println!("{result}");
}
```

#### Walk through

- `pin!(future)` pins the future on `block_on`'s stack; it is never moved again, so `poll` may be called through `Pin<&mut F>`.
- The `Waker` is built from `Arc<Signal>` via the `Wake` trait, which avoids writing a raw vtable.
- `Delay::poll` stores the current waker on **every** poll, because an executor may poll with a different waker each time; keeping a stale one is a classic "task never wakes" bug.
- The helper thread plays the role of the reactor: when the time is up it sets the flag and wakes the task; `block_on` wakes from the condvar and polls again, and this time the future returns `Ready`.
- The `async` block awaiting two `Delay`s becomes a state machine with a state for each `.await` plus start and end states; `block_on` doesn't know or care.

#### Pitfall

Returning `Pending` without arranging a wake-up:

```rust
fn poll(self: Pin<&mut Self>, _cx: &mut Context<'_>) -> Poll<()> {
    if self.ready() { Poll::Ready(()) } else { Poll::Pending }   // nobody will ever poll again
}
```

The task hangs forever. Every `Pending` must be paired with a registered waker.

#### Verify it

- Add a `println!` in `Delay::poll` and count the polls: one when started, one after each wake.
- `tokio-console` shows, for real applications, how often tasks are polled and how long they're busy or idle.
- Check future sizes with `std::mem::size_of_val(&fut)`: large futures (big locals across `.await`) are a common hidden cost; `Box::pin` them if needed.

#### Check your understanding

1. What does an `async fn` compile into, and which local variables does the resulting type contain?
2. What must a future do before returning `Poll::Pending`, and what happens if it doesn't?
3. Why does `Future::poll` take `self: Pin<&mut Self>` instead of `&mut self`?

#### Discussion question

Rust chose "poll-based", lazy futures with external executors, while JavaScript and C# chose eager, runtime-scheduled tasks. Discuss the consequences for embedded systems, cancellation and ecosystem fragmentation.

#### Summary

An `async fn` is a state machine whose states hold the locals alive across `.await`s. Executors poll futures; futures return `Pending` only after registering a `Waker`, which event sources call to request another poll. `Pin` guarantees self-referential state machines never move. A complete executor fits in thirty lines.

## Phase IV — Unsafe and systems Rust

<a id="lecture-11"></a>
### Lecture 11 — Unsafe Rust and building a vector

#### You will be able to

- Distinguish an `unsafe` block's obligations from what the compiler still checks.
- Allocate, initialise and free memory manually with `std::alloc`.
- Build a minimal `Vec<T>` and justify its soundness with invariants.

#### Why this matters

The standard library is built on `unsafe` code wrapped in safe APIs. Writing such code yourself, for performance or FFI, requires stating invariants precisely and checking them with tools.

#### Key definitions

- **Soundness**: no sequence of calls from safe code can cause undefined behaviour.
- **Invariant**: a property the type maintains between method calls (e.g. `len <= cap`).
- **`NonNull<T>`**: a non-null, covariant raw pointer.
- **`MaybeUninit<T>`**: storage that may not hold a valid `T` yet.
- **Aliasing model**: the rules (Stacked Borrows, Tree Borrows) that define when raw-pointer and reference accesses are allowed; Miri implements them.

#### How it works

Our vector keeps three fields with these invariants:

1. `ptr` points to an allocation of `cap` slots of `T` from the global allocator (or is dangling when `cap == 0` or `T` is zero-sized).
2. The first `len` slots are initialised; the rest are not.
3. `len <= cap`.

Each method assumes the invariants on entry and restores them on exit. Every `unsafe` block's `SAFETY` comment refers to them.

#### Rust example

```rust
use std::alloc::{self, Layout};
use std::marker::PhantomData;
use std::ptr::{self, NonNull};

pub struct MiniVec<T> {
    ptr: NonNull<T>,
    cap: usize,
    len: usize,
    _owns: PhantomData<T>,       // we own Ts: affects drop checking
}

impl<T> MiniVec<T> {
    pub fn new() -> Self {
        assert!(std::mem::size_of::<T>() != 0, "zero-sized types not supported in this sketch");
        MiniVec { ptr: NonNull::dangling(), cap: 0, len: 0, _owns: PhantomData }
    }

    fn grow(&mut self) {
        let new_cap = if self.cap == 0 { 4 } else { self.cap * 2 };
        let new_layout = Layout::array::<T>(new_cap).expect("capacity overflow");
        let new_ptr = if self.cap == 0 {
            // SAFETY: new_layout has non-zero size (T is not zero-sized, new_cap > 0).
            unsafe { alloc::alloc(new_layout) }
        } else {
            let old_layout = Layout::array::<T>(self.cap).unwrap();
            // SAFETY: ptr was allocated with old_layout (invariant 1); new size is non-zero.
            unsafe { alloc::realloc(self.ptr.as_ptr() as *mut u8, old_layout, new_layout.size()) }
        };
        self.ptr = NonNull::new(new_ptr as *mut T).unwrap_or_else(|| alloc::handle_alloc_error(new_layout));
        self.cap = new_cap;
    }

    pub fn push(&mut self, value: T) {
        if self.len == self.cap { self.grow(); }
        // SAFETY: len < cap after grow, so the slot is inside the allocation and uninitialised.
        unsafe { ptr::write(self.ptr.as_ptr().add(self.len), value); }
        self.len += 1;                                   // invariant 2: slot len is now initialised
    }

    pub fn pop(&mut self) -> Option<T> {
        if self.len == 0 { return None; }
        self.len -= 1;                                   // the slot is now outside the initialised prefix...
        // SAFETY: ...but was initialised; we read it out exactly once.
        Some(unsafe { ptr::read(self.ptr.as_ptr().add(self.len)) })
    }

    pub fn as_slice(&self) -> &[T] {
        // SAFETY: ptr is non-null and aligned; the first len elements are initialised.
        unsafe { std::slice::from_raw_parts(self.ptr.as_ptr(), self.len) }
    }
}

impl<T> Drop for MiniVec<T> {
    fn drop(&mut self) {
        while self.pop().is_some() {}                    // drop each element
        if self.cap != 0 {
            let layout = Layout::array::<T>(self.cap).unwrap();
            // SAFETY: allocated with this layout (invariant 1).
            unsafe { alloc::dealloc(self.ptr.as_ptr() as *mut u8, layout); }
        }
    }
}

fn main() {
    let mut v = MiniVec::new();
    for word in ["unsafe", "but", "sound"] { v.push(word.to_string()); }
    println!("{:?}", v.as_slice());
    println!("{:?}", v.pop());
}
```

#### Walk through

- `NonNull::dangling()` is a well-aligned non-null pointer for an empty vector: no allocation until the first push.
- `Layout::array::<T>(n)` computes size and alignment and returns an error on overflow, instead of silently wrapping.
- `ptr::write` stores without reading or dropping the old (uninitialised) contents; a plain assignment `*p = value` would try to drop garbage.
- `pop` decrements `len` **before** reading, so if anything panicked between the two steps we'd leak, not double-drop. Leaking is safe; double-dropping is UB.
- `Drop` drops initialised elements, then frees the buffer with the same layout it was allocated with.
- `PhantomData<T>` tells the drop checker that dropping `MiniVec<T>` may drop `T`s.

#### Pitfall

Creating references to uninitialised memory:

```rust
let slot: &mut T = unsafe { &mut *self.ptr.as_ptr().add(self.len) };  // UB if not initialised
*slot = value;                                                         // also drops garbage
```

Use raw pointer writes (`ptr::write`, `add`) or `MaybeUninit` until the value is initialised.

#### Verify it

- `cargo +nightly miri test` runs your tests under an interpreter that checks allocations, initialisation, alignment and aliasing. Write tests that push, pop, grow and drop types with destructors (`String`).
- `cargo careful` and sanitizers (`-Zsanitizer=address` on nightly) give additional runtime checks.
- Comment every `unsafe` block with the invariant it relies on; the Clippy lint `undocumented_unsafe_blocks` can enforce it.

#### Check your understanding

1. State the three invariants of `MiniVec` and name a method that temporarily breaks one.
2. Why does `push` use `ptr::write` instead of `*ptr = value`?
3. Why does `pop` decrement `len` before reading the element?

#### Discussion question

How would you convince a reviewer that `MiniVec` is sound? Discuss the roles of invariants, safety comments, Miri, fuzzing and formal tools, and what each can and cannot prove.

#### Summary

`unsafe` shifts proof obligations to you; it doesn't switch off the type or borrow checker. Sound abstractions rest on explicit invariants restored by every method. Use `NonNull`, `Layout`, `ptr::read`/`write` and `MaybeUninit` instead of references to uninitialised memory, and test everything under Miri.

<a id="lecture-12"></a>
### Lecture 12 — FFI and the C ABI

#### You will be able to

- Call C functions from Rust and expose Rust functions to C.
- Pass strings, buffers and callbacks across the boundary safely.
- Decide who owns and frees memory that crosses the boundary.

#### Why this matters

Most operating-system APIs, many libraries and many host applications speak C. FFI is where Rust's guarantees meet code that the compiler can't check, so the boundary must be explicit.

#### Key definitions

- **ABI**: the calling convention and data layout: how arguments are passed, which registers are preserved, how structs are laid out. `extern "C"` selects the platform's C ABI.
- **`CStr` / `CString`**: borrowed and owned NUL-terminated strings.
- **`#[repr(C)]`**: C-compatible struct layout.
- **Ownership across FFI**: whoever allocates must free, with the same allocator.

#### How it works

```text
Rust                                  C
----                                  -
unsafe extern "C" { fn strlen(..) }   size_t strlen(const char*)
#[unsafe(no_mangle)]
pub extern "C" fn rs_sum(..)    <──   int64_t rs_sum(const int64_t*, size_t);
Box::into_raw(obj)            ──>     opaque pointer handed to C
Box::from_raw(ptr)            <──     C calls rs_free(ptr) when done
```

Rules of thumb:

- Only FFI-safe types cross: integers, floats, raw pointers, `#[repr(C)]` structs and enums, `Option<&T>`/`Option<NonNull<T>>` (null = `None`), `extern "C" fn` pointers.
- Never let a panic unwind across `extern "C"`: since Rust 1.81 it aborts the process. Catch it with `std::panic::catch_unwind` if C callers need an error code.
- Strings: Rust `&str` isn't NUL-terminated and C strings may not be UTF-8. Convert with `CString::new` (fails on interior NUL) and `CStr::from_ptr(..).to_str()`.

#### Rust example

```rust
use std::ffi::{c_char, c_int, CStr, CString};

// Calling C: libc's strlen and qsort.
unsafe extern "C" {
    safe fn abs(x: c_int) -> c_int;                       // declared safe: any c_int is fine
    fn strlen(s: *const c_char) -> usize;
    fn qsort(base: *mut std::ffi::c_void, n: usize, size: usize,
             cmp: extern "C" fn(*const std::ffi::c_void, *const std::ffi::c_void) -> c_int);
}

extern "C" fn cmp_i32(a: *const std::ffi::c_void, b: *const std::ffi::c_void) -> c_int {
    // SAFETY: qsort passes pointers to elements of the i32 array we gave it.
    let (a, b) = unsafe { (*(a as *const i32), *(b as *const i32)) };
    a.cmp(&b) as c_int
}

// Exposing Rust to C: an opaque object with constructor, method and destructor.
pub struct Counter { count: u64 }

#[unsafe(no_mangle)]
pub extern "C" fn counter_new() -> *mut Counter {
    Box::into_raw(Box::new(Counter { count: 0 }))         // ownership passes to C
}

/// # Safety
/// `c` must come from `counter_new` and not have been freed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn counter_add(c: *mut Counter, n: u64) -> u64 {
    // SAFETY: guaranteed by the caller per the contract above.
    let c = unsafe { &mut *c };
    c.count += n;
    c.count
}

/// # Safety
/// `c` must come from `counter_new`, and must not be used after this call. Null is allowed.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn counter_free(c: *mut Counter) {
    if !c.is_null() {
        // SAFETY: reclaims the Box created in counter_new; dropped here.
        drop(unsafe { Box::from_raw(c) });
    }
}

fn main() {
    println!("{}", abs(-3));
    let s = CString::new("hello").unwrap();
    // SAFETY: s is a valid NUL-terminated string that outlives the call.
    println!("{}", unsafe { strlen(s.as_ptr()) });       // 5

    let mut v = [5i32, 1, 4];
    // SAFETY: base/n/size describe v exactly; cmp_i32 matches the element type.
    unsafe { qsort(v.as_mut_ptr().cast(), v.len(), size_of::<i32>(), cmp_i32); }
    println!("{v:?}");                                    // [1, 4, 5]

    let c = counter_new();
    // SAFETY: c comes from counter_new and is freed exactly once below.
    unsafe {
        counter_add(c, 2);
        println!("{}", counter_add(c, 3));                // 5
        counter_free(c);
    }
    let back = unsafe { CStr::from_ptr(s.as_ptr()) };     // C string → &CStr
    println!("{}", back.to_str().unwrap());
}
```

#### Walk through

- `unsafe extern "C"` (2024 edition syntax) declares foreign functions. `abs` is marked `safe` because no argument can make it misbehave; `strlen` stays unsafe because it needs a valid pointer.
- `CString::new("hello")` allocates `hello\0`; `as_ptr` borrows it, so `s` must outlive the call. `CString::new(..).unwrap().as_ptr()` in one expression would dangle.
- The callback `cmp_i32` is `extern "C"` so C can call it with the right ABI.
- `counter_new` hands out a `Box` as a raw pointer; only `counter_free` turns it back into a `Box`, so allocation and deallocation use the same (Rust) allocator. C must never call `free()` on it.
- `#[unsafe(no_mangle)]` keeps the symbol name `counter_new`; the attribute is marked unsafe because exported names can clash with other symbols.

#### Pitfall

```rust
let ptr = CString::new("hi").unwrap().as_ptr();   // the CString is dropped at the end of this statement
unsafe { strlen(ptr) };                            // use-after-free
```

Bind the `CString` to a variable that lives as long as C uses the pointer.

#### Verify it

- Generate bindings instead of writing them by hand: `bindgen` for C headers → Rust, `cbindgen` for Rust → a C header. For C++, `cxx` gives a checked, safe bridge.
- Build with `-Zsanitizer=address` (nightly) and run under Valgrind to catch leaks and use-after-free across the boundary.
- Write C-side tests that call every exported function, including with null pointers.

#### Check your understanding

1. Why must memory allocated by Rust be freed by Rust, and how does the `counter_new`/`counter_free` pair ensure that?
2. What happens if a Rust panic reaches an `extern "C"` function boundary, and how should you report errors to C instead?
3. Why is `CString::new("x").unwrap().as_ptr()` passed directly to a C function a bug?

#### Discussion question

FFI declarations are promises the compiler can't verify. How would you design the boundary of a large Rust library used from C or Swift so that the amount of trusted, hand-checked code stays small?

#### Summary

`extern "C"` selects the C ABI; only FFI-safe, `repr(C)` types cross it. Ownership must be explicit: whoever allocates frees, typically via `Box::into_raw`/`Box::from_raw` pairs. Convert strings with `CString`/`CStr`, keep them alive for the duration of the call, catch panics at the boundary, and generate bindings with tools.

<a id="lecture-13"></a>
### Lecture 13 — Performance engineering

#### You will be able to

- Profile a Rust program and find where time actually goes.
- Apply the common optimisations: fewer allocations, better data layout, buffered I/O.
- Configure release profiles and know what each setting trades away.

#### Why this matters

Rust gives you control, not automatic speed. Debug builds are often 10–50× slower than release builds, and the biggest wins usually come from removing allocations and improving memory access patterns, not micro-tuning.

#### Key definitions

- **Profile**: a measurement of where a program spends time (sampling profilers like `perf`, Instruments, `samply`).
- **Flame graph**: a visualisation of stack samples; width is time.
- **Allocation churn**: many short-lived heap allocations, often the hidden cost in Rust code that uses `String`, `Vec` and `clone` freely.
- **LTO (link-time optimisation)**: optimising across crate boundaries at link time.

#### How it works

The workflow:

1. **Measure** with a realistic workload in a release build with debug symbols (`[profile.release] debug = true` temporarily).
2. **Find** the hot spots with a profiler or flame graph.
3. **Fix** the biggest one: usually an algorithm, an allocation pattern, or I/O.
4. **Benchmark** before and after with a statistics-aware tool (`criterion`), and keep the benchmark.

| Setting (`[profile.release]`) | Effect | Cost |
|---|---|---|
| `opt-level = 3` (default) | full optimisation | — |
| `lto = "fat"` or `"thin"` | cross-crate inlining | longer link time |
| `codegen-units = 1` | better optimisation within a crate | less parallel compilation |
| `panic = "abort"` | smaller code, no unwinding tables | no `catch_unwind`, no unwinding destructors |
| `debug = true` | symbols for profiling | bigger binary (no speed cost) |
| `-C target-cpu=native` (RUSTFLAGS) | use all CPU features of this machine | binary may not run on older CPUs |

#### Rust example

```rust
use std::borrow::Cow;
use std::collections::HashMap;
use std::io::{self, BufWriter, Write};

// Before: allocates a String per word and per output line, unbuffered output.
pub fn report_slow(text: &str) {
    let mut counts: HashMap<String, usize> = HashMap::new();
    for w in text.split_whitespace() {
        *counts.entry(w.to_lowercase()).or_insert(0) += 1;       // allocation per word
    }
    for (w, n) in &counts {
        println!("{}", format!("{w}: {n}"));                     // format! allocation + stdout lock per line
    }
}

// After: borrow keys when possible, lock and buffer stdout once.
pub fn report_fast(text: &str) -> io::Result<()> {
    let mut counts: HashMap<Cow<'_, str>, usize> = HashMap::with_capacity(1024);
    for w in text.split_whitespace() {
        let key = if w.is_ascii() && !w.bytes().any(|b| b.is_ascii_uppercase()) {
            Cow::Borrowed(w)                                     // no allocation: borrow from text
        } else {
            Cow::Owned(w.to_lowercase())                         // allocate only when needed
        };
        *counts.entry(key).or_insert(0) += 1;
    }
    let stdout = io::stdout();
    let mut out = BufWriter::new(stdout.lock());
    for (w, n) in &counts {
        writeln!(out, "{w}: {n}")?;                              // formats straight into the buffer
    }
    out.flush()
}

fn main() -> io::Result<()> {
    let text = "the The cat and the hat";
    report_slow(text);
    report_fast(text)
}
```

#### Walk through

- `report_slow` allocates a lowercase `String` for every word and a `String` for every output line, and `println!` locks stdout for every line.
- `report_fast` uses `Cow<str>` keys: words that are already lowercase ASCII, the common case in prose, are borrowed straight from the input; only the others allocate a lowercase copy.
- `HashMap::with_capacity` avoids rehashing while the map grows.
- `BufWriter` over a locked stdout turns one write syscall per line into one per 8 KB, and `writeln!` formats directly into its buffer without an intermediate `String`.

#### Pitfall

Optimising without measuring, or measuring a debug build. Another: benchmarks the optimiser deletes because the result is unused. Wrap inputs and outputs in `std::hint::black_box` inside micro-benchmarks.

#### Verify it

- `cargo build --release` then profile: `samply record ./target/release/app` (cross-platform), `perf record -g` + `perf report` (Linux), Instruments (macOS), or `cargo flamegraph`.
- Count allocations with `dhat` (heap profiling crate) or a counting global allocator in tests.
- Keep `criterion` benchmarks in `benches/` and compare against a saved baseline (`--save-baseline`, `--baseline`).
- `cargo build --timings` and `cargo llvm-lines` for compile-time and code-size problems.

#### Check your understanding

1. Why should you never benchmark a debug build, and what does `debug = true` in the release profile change?
2. Name three sources of avoidable allocation in typical Rust code and a fix for each.
3. What does `std::hint::black_box` prevent in a micro-benchmark?

#### Discussion question

Rust code is "fast by default", but idiomatic code still clones, allocates and boxes. Where should a team draw the line between simple code and optimised code, and how should performance requirements be expressed and enforced (benchmarks in CI, budgets, profiling reviews)?

#### Summary

Measure release builds with realistic data, profile to find the real hot spots, then remove allocations, buffer I/O and improve data layout before micro-tuning. Release-profile settings trade compile time, binary portability and unwinding for speed and size. Keep benchmarks, and guard them with `black_box`.

## References

- [The Rust Reference](https://doc.rust-lang.org/reference/): layout, subtyping and variance, destructors, behaviour considered undefined.
- [The Rustonomicon](https://doc.rust-lang.org/nomicon/): unsafe Rust, implementing `Vec`, `PhantomData`, FFI.
- [Rust Atomics and Locks](https://marabos.nl/atomics/) by Mara Bos: memory ordering and building locks.
- [Asynchronous Programming in Rust](https://rust-lang.github.io/async-book/) and the `std::task` / `std::pin` documentation.
- [Rust Compiler Development Guide](https://rustc-dev-guide.rust-lang.org/): MIR, borrow checking, monomorphization.
- [The Rust Performance Book](https://nnethercote.github.io/perf-book/).
- [Miri](https://github.com/rust-lang/miri) and [loom](https://github.com/tokio-rs/loom).
