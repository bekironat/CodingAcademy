# Rust Placement Quiz

Questions for the course planner's placement quiz. The quiz asks one or two questions per area and uses the answers to decide which lessons a course needs. Each `###` heading is a question ID; the line under it gives the level (1 basic, 2 working, 3 advanced) and the units the question checks. The checked option (`- [x]`) is the answer. A question without options is a short answer: the text after **Model answer** is shown once you've answered, and you grade yourself. Every printed output was produced by running the code with Rust 1.100 on a 64-bit target.

## Areas

- intro Part I: core
- intro Part II: core, systems
- intro Part III: core
- intro Part IV: core
- intro Part V: core, systems, backend
- deepDive Phase I: systems
- deepDive Phase II: systems
- deepDive Phase III: systems, backend
- deepDive Phase IV: systems

## Questions

### p1-1a
Level 1 · intro/lesson-01

Which command creates a new Rust program in a folder called `hello`?

- [x] `cargo new hello`
- [ ] `rustc new hello`
- [ ] `cargo build hello`
- [ ] `cargo create hello`

`cargo new` makes the folder with `Cargo.toml` and `src/main.rs`. `cargo build` compiles an existing package, and `rustc` compiles single files.

### p1-1b
Level 1 · intro/lesson-02

What happens with this code?

```rust
fn main() {
    let x = 5;
    x = 6;
    println!("{x}");
}
```

- [ ] It prints `6`
- [ ] It prints `5`
- [x] It doesn't compile
- [ ] It panics at runtime

Bindings are immutable by default. Assigning to `x` needs `let mut x = 5;`.

### p1-2a
Level 2 · intro/lesson-02

What does this print?

```rust
fn main() {
    let x = 5;
    let x = x + 1;
    {
        let x = x * 2;
        print!("{x} ");
    }
    println!("{x}");
}
```

- [ ] `12 12`
- [x] `12 6`
- [ ] `10 5`
- [ ] It doesn't compile

Each `let x` shadows the previous one. The inner shadow ends with its block, so the outer `x` is still 6.

### p1-2b
Level 2 · intro/lesson-04

What does this print?

```rust
fn main() {
    let mut count = 0;
    let result = loop {
        count += 1;
        if count == 3 {
            break count * 10;
        }
    };
    println!("{result}");
}
```

- [ ] `3`
- [x] `30`
- [ ] `()`
- [ ] It doesn't compile

`loop` is an expression: `break` with a value ends the loop and makes that value the loop's result.

### p1-3a
Level 3 · intro/lesson-03

`let x: u8 = 255;` and then `x + 1` is evaluated at runtime. What happens in a debug build and in a release build, and how do you choose the behaviour explicitly?

**Model answer**

In a debug build the addition panics with "attempt to add with overflow", because overflow checks are on. In a release build they're off by default and the value wraps to 0 (two's complement). To choose explicitly, use `wrapping_add`, `checked_add` (returns `None` on overflow), `saturating_add` (stays at 255) or `overflowing_add` (value plus a flag).

### p1-3b
Level 3 · intro/lesson-03

What does this print?

```rust
fn main() {
    println!("{} {}", -7 / 2, (-7i32).rem_euclid(2));
}
```

- [ ] `-4 1`
- [x] `-3 1`
- [ ] `-3 -1`
- [ ] `-4 -1`

Integer division truncates toward zero, so `-7 / 2` is `-3` (and `-7 % 2` would be `-1`). `rem_euclid` always returns a non-negative remainder: `1`.

### p2-1a
Level 1 · intro/lesson-05

What happens with this code?

```rust
fn main() {
    let s = String::from("hi");
    let t = s;
    println!("{s} {t}");
}
```

- [ ] It prints `hi hi`
- [x] It doesn't compile
- [ ] It prints `hi` and then an empty string
- [ ] It panics at runtime

`let t = s;` moves the `String` into `t`, so `s` can't be used afterwards. Clone it (`s.clone()`) if you need both.

### p2-1b
Level 1 · intro/lesson-05

Which of these types is `Copy`, so assigning it doesn't move it?

- [x] `i32`
- [ ] `String`
- [ ] `Vec<i32>`
- [ ] `Box<i32>`

Plain numbers are `Copy`. Types that own heap memory (`String`, `Vec`, `Box`) are moved, because copying them bit for bit would free the memory twice.

### p2-2a
Level 2 · intro/lesson-06

Does this compile?

```rust
fn main() {
    let mut v = vec![1];
    let a = &mut v;
    let b = &mut v;
    a.push(2);
    b.push(3);
}
```

- [ ] Yes, and `v` ends up as `[1, 2, 3]`
- [x] No: `v` is borrowed mutably twice at once
- [ ] No: `v` must be declared with `mut` twice
- [ ] Yes, but it panics at runtime

Only one `&mut` to a value may be live at a time. `a` is still used after `b` is created, so the borrows overlap.

### p2-2b
Level 2 · intro/lesson-06

What does this print?

```rust
fn main() {
    let mut s = String::from("a");
    let r = &s;
    println!("{r}");
    s.push('b');
    println!("{s}");
}
```

- [ ] It doesn't compile: `s` is borrowed by `r`
- [x] `a` then `ab`
- [ ] `ab` then `ab`
- [ ] `a` then `a`

A borrow lasts until its last use, not until the end of the block. `r` isn't used after the first `println!`, so `s` can be changed afterwards.

### p2-3a
Level 3 · intro/lesson-07

What does this print?

```rust
fn main() {
    let s = "héllo";
    println!("{} {}", s.len(), s.chars().count());
}
```

- [ ] `5 5`
- [x] `6 5`
- [ ] `5 6`
- [ ] `10 5`

`len` counts bytes of UTF-8. `é` takes two bytes, so the string is 6 bytes but 5 characters. That's also why `&s[0..2]` would panic: it would cut `é` in half.

### p2-3b
Level 3 · intro/lesson-05, intro/lesson-06

Why can't a function create a `String` and return a `&str` pointing into it? Give two ways to fix such a function.

**Model answer**

The `String` is a local: it's dropped when the function returns, so a reference to it would dangle, and the borrow checker rejects it ("returns a value referencing data owned by the current function"). Fixes: return the owned `String` instead (moving ownership to the caller), or take the data in as a parameter and return a slice of that, so the result borrows from something the caller owns (with a lifetime tying them together). A `&'static str` literal also works when the text is fixed.

### p3-1a
Level 1 · intro/lesson-08

What does this print?

```rust
struct Counter {
    n: i32,
}

impl Counter {
    fn inc(&mut self) {
        self.n += 1;
    }
}

fn main() {
    let mut c = Counter { n: 0 };
    c.inc();
    c.inc();
    println!("{}", c.n);
}
```

- [ ] `0`
- [ ] `1`
- [x] `2`
- [ ] It doesn't compile

`inc` takes `&mut self`, so each call changes the same `Counter`. `c` is declared `mut`, so the calls are allowed.

### p3-1b
Level 1 · intro/lesson-09

What does this print?

```rust
fn main() {
    let v: Option<i32> = None;
    let text = match v {
        Some(n) if n > 0 => "positive",
        Some(_) => "other",
        None => "none",
    };
    println!("{text}");
}
```

- [ ] `positive`
- [ ] `other`
- [x] `none`
- [ ] It doesn't compile: the match isn't exhaustive

`None` matches the last arm. The match is exhaustive: `Some(n) if …` plus `Some(_)` plus `None` covers every value.

### p3-2a
Level 2 · intro/lesson-10

What does this print?

```rust
use std::num::ParseIntError;

fn double(s: &str) -> Result<i32, ParseIntError> {
    let n: i32 = s.parse()?;
    Ok(n * 2)
}

fn main() {
    println!("{:?} {}", double("21"), double("x").is_err());
}
```

- [x] `Ok(42) true`
- [ ] `42 true`
- [ ] `Ok(42) false`
- [ ] It panics on `"x"`

`?` returns the error early instead of panicking, so `double("x")` is an `Err`. The successful call is printed with its `Ok` wrapper by `{:?}`.

### p3-2b
Level 2 · intro/lesson-11

What does this print?

```rust
use std::collections::HashMap;

fn main() {
    let mut counts = HashMap::new();
    for word in "a b a c a".split_whitespace() {
        *counts.entry(word).or_insert(0) += 1;
    }
    println!("{} {}", counts["a"], counts.len());
}
```

- [ ] `1 5`
- [x] `3 3`
- [ ] `3 5`
- [ ] `2 3`

`entry(word).or_insert(0)` gives a mutable reference to the count, inserting 0 the first time. There are three distinct words, and `a` appears three times.

### p3-3a
Level 3 · intro/lesson-10

A function returns `Result<i32, MyError>`. Inside it, `let n: i32 = text.parse()?;` produces a `ParseIntError` on failure. What makes this compile?

- [ ] Nothing: `?` only works when the error types are the same
- [x] An `impl From<ParseIntError> for MyError`
- [ ] `MyError` must implement `Display`
- [ ] Adding `.unwrap()` before `?`

`?` calls `From::from` on the error before returning it, so any error type with a `From` conversion into the function's error type works.

### p3-3b
Level 3 · intro/lesson-11

What happens with this code?

```rust
fn main() {
    let mut v = vec![1, 2, 3];
    for x in &v {
        v.push(*x);
    }
    println!("{v:?}");
}
```

- [ ] It prints `[1, 2, 3, 1, 2, 3]`
- [ ] It loops forever
- [x] It doesn't compile
- [ ] It panics when the vector reallocates

The loop holds a shared borrow of `v` while `push` needs a mutable one. In languages without this rule, pushing during iteration can invalidate the iterator when the vector reallocates.

### p4-1a
Level 1 · intro/lesson-12

What does this print?

```rust
trait Greet {
    fn name(&self) -> String;
    fn hi(&self) -> String {
        format!("hi {}", self.name())
    }
}

struct Ada;

impl Greet for Ada {
    fn name(&self) -> String {
        "Ada".to_string()
    }
}

fn main() {
    println!("{}", Ada.hi());
}
```

- [x] `hi Ada`
- [ ] `hi`
- [ ] It doesn't compile: `hi` isn't implemented for `Ada`
- [ ] `Ada`

`hi` has a default body in the trait, so `Ada` only has to provide `name`.

### p4-1b
Level 1 · intro/lesson-15

What does this print?

```rust
fn main() {
    let total: i32 = (1..=4).map(|x| x * x).filter(|x| x % 2 == 0).sum();
    println!("{total}");
}
```

- [ ] `30`
- [ ] `10`
- [x] `20`
- [ ] `6`

The squares are 1, 4, 9 and 16. The even ones are 4 and 16, which add up to 20.

### p4-2a
Level 2 · intro/lesson-13

```rust
fn largest<T: PartialOrd + ???>(items: &[T]) -> T {
    let mut best = items[0];
    for &item in items {
        if item > best {
            best = item;
        }
    }
    best
}
```

Which bound replaces `???` so the function compiles?

- [ ] `Debug`
- [ ] `Sized`
- [x] `Copy`
- [ ] `Default`

`items[0]` and `for &item` copy values out of the slice, which only `Copy` types allow. Returning a reference (`&T`) instead would remove the need for the bound.

### p4-2b
Level 2 · intro/lesson-15

What does this print?

```rust
fn main() {
    let mut count = 0;
    let mut inc = || count += 1;
    inc();
    inc();
    println!("{count}");
}
```

- [ ] `0`
- [x] `2`
- [ ] It doesn't compile: closures can't change captured variables
- [ ] `1`

The closure borrows `count` mutably (it's an `FnMut`), so it must be declared `mut`. The borrow ends after the last call, so `count` can be printed.

### p4-3a
Level 3 · intro/lesson-14

Why doesn't this compile?

```rust
fn longest(a: &str, b: &str) -> &str {
    if a.len() > b.len() { a } else { b }
}
```

- [x] The compiler can't tell which input the returned reference borrows from, so it needs a lifetime parameter such as `<'a>` on both inputs and the output
- [ ] `&str` can't be returned from a function
- [ ] `if` can't return references
- [ ] It needs `String` arguments instead

With two reference inputs, lifetime elision has no rule to pick from. `fn longest<'a>(a: &'a str, b: &'a str) -> &'a str` says the result lives as long as the shorter of the two.

### p4-3b
Level 3 · intro/lesson-12, intro/lesson-13

What's the difference between `fn draw(shape: &impl Shape)` and `fn draw(shape: &dyn Shape)`? When would you choose each?

**Model answer**

`&impl Shape` is a generic parameter: the compiler makes a copy of `draw` for each concrete type (monomorphization), so calls are static and can be inlined, at the cost of more code. `&dyn Shape` is one function that receives a fat pointer (data pointer plus vtable) and calls methods through the vtable: dynamic dispatch, smaller code, and it lets you mix different types, for example in a `Vec<Box<dyn Shape>>`. Use generics for speed when the type is known at compile time; use `dyn` for heterogeneous collections, plugin-style code or to cut compile time and binary size. `dyn` also needs the trait to be dyn-compatible (object safe).

### p5-1a
Level 1 · intro/lesson-16

A function in module `geometry` should be callable from `main.rs` as `geometry::area(…)`. What does it need?

- [x] The `pub` keyword
- [ ] The `extern` keyword
- [ ] A `#[export]` attribute
- [ ] Nothing: functions are public by default

Items in a module are private to it unless marked `pub`.

### p5-1b
Level 1 · intro/lesson-17

How do you run the functions marked `#[test]` in a Cargo project?

- [ ] `cargo run --tests`
- [x] `cargo test`
- [ ] `rustc --test main.rs` only
- [ ] `cargo check`

`cargo test` builds the crate in test mode and runs every `#[test]` function, plus doc tests and the files in `tests/`.

### p5-2a
Level 2 · intro/lesson-18

What does this print?

```rust
use std::rc::Rc;

fn main() {
    let a = Rc::new(5);
    let _b = Rc::clone(&a);
    {
        let _c = Rc::clone(&a);
        print!("{} ", Rc::strong_count(&a));
    }
    println!("{}", Rc::strong_count(&a));
}
```

- [ ] `1 1`
- [ ] `3 3`
- [x] `3 2`
- [ ] `2 1`

Each clone adds an owner of the same value. `_c` is dropped at the end of its block, so the count goes back to 2.

### p5-2b
Level 2 · intro/lesson-19

What does this print?

```rust
use std::sync::{Arc, Mutex};
use std::thread;

fn main() {
    let total = Arc::new(Mutex::new(0));
    let mut handles = Vec::new();
    for _ in 0..10 {
        let total = Arc::clone(&total);
        handles.push(thread::spawn(move || {
            *total.lock().unwrap() += 1;
        }));
    }
    for handle in handles {
        handle.join().unwrap();
    }
    println!("{}", *total.lock().unwrap());
}
```

- [ ] A number between 1 and 10, depending on timing
- [x] `10`
- [ ] `0`
- [ ] It doesn't compile: `Mutex` isn't `Send`

The mutex makes each increment exclusive, `Arc` shares it between threads, and joining every thread before printing means all ten increments have happened.

### p5-3a
Level 3 · intro/lesson-19

Why doesn't this compile?

```rust
use std::thread;

fn main() {
    let names = vec!["a", "b"];
    let handle = thread::spawn(|| {
        println!("{names:?}");
    });
    handle.join().unwrap();
}
```

- [ ] `Vec` can't be sent to another thread
- [x] The closure borrows `names`, but a spawned thread may outlive `main`'s stack frame; it needs `move` (or `thread::scope`)
- [ ] `println!` can't be used in threads
- [ ] `join` must come before `spawn`

`thread::spawn` requires a `'static` closure. `move` gives ownership of `names` to the thread; `thread::scope` lets threads borrow because the scope waits for them.

### p5-3b
Level 3 · intro/lesson-20

What happens when you call an `async fn` without `.await`ing the result, and what actually runs its body?

**Model answer**

Nothing runs yet: calling an `async fn` only creates a future, a state machine holding its arguments. Futures are lazy. The body runs when the future is polled, which happens when you `.await` it inside another async function or hand it to an executor (a runtime such as Tokio, through `block_on`, `spawn` or `#[tokio::main]`). The executor polls it, and when it returns `Pending` a waker tells the executor to poll again once progress is possible. Dropping an un-awaited future simply discards it (the compiler warns that futures do nothing unless awaited).

### d1-1
Level 1 · deepDive/lecture-02

What does this print?

```rust
struct Noisy(&'static str);

impl Drop for Noisy {
    fn drop(&mut self) {
        print!("{} ", self.0);
    }
}

fn main() {
    let _a = Noisy("a");
    let _b = Noisy("b");
    println!("end");
}
```

- [ ] `end` then `a b`
- [x] `end` then `b a`
- [ ] `a b end`
- [ ] `end` only

Locals are dropped at the end of their scope in reverse order of declaration, so `b` goes first.

### d1-2
Level 2 · deepDive/lecture-01

What does this print on a 64-bit target?

```rust
use std::mem::size_of;

fn main() {
    println!("{} {}", size_of::<Box<i32>>(), size_of::<Option<Box<i32>>>());
}
```

- [ ] `8 16`
- [x] `8 8`
- [ ] `4 8`
- [ ] `8 9`

A `Box` is never null, so `None` is stored as the null pointer (a niche) and the `Option` needs no separate tag.

### d1-3
Level 3 · deepDive/lecture-04

`&'a T` is covariant in `T`, but `&'a mut T` is invariant in `T`. Why does mutable access force invariance? Give an example of what would go wrong otherwise.

**Model answer**

Through a `&mut T` you can both read and write a `T`. If `&mut &'static str` could be treated as `&mut &'short str` (covariance), you could write a short-lived reference into a slot that the original owner still believes holds a `&'static str`; after the short-lived data is dropped, the owner reads a dangling reference. Invariance forbids that substitution in either direction. Shared references only allow reading, so treating a longer lifetime as a shorter one is always safe, which is why `&T` can be covariant.

### d2-1
Level 1 · deepDive/lecture-05

Which call is dispatched at runtime through a vtable?

- [ ] Calling a method on a generic `T: Shape` inside `fn f<T: Shape>(s: &T)`
- [x] Calling a method on each item of a `Vec<Box<dyn Shape>>`
- [ ] Calling an inherent method on a struct
- [ ] Calling a function through `impl Shape` in argument position

Trait objects (`dyn Shape`) carry a vtable pointer and look the method up at runtime. Generics and `impl Trait` are resolved at compile time.

### d2-2
Level 2 · deepDive/lecture-05

What does this print on a 64-bit target?

```rust
use std::fmt::Debug;
use std::mem::size_of;

fn main() {
    println!("{} {}", size_of::<&u8>(), size_of::<&dyn Debug>());
}
```

- [ ] `8 8`
- [x] `8 16`
- [ ] `1 8`
- [ ] `8 24`

`&dyn Debug` is a fat pointer: the data pointer plus a pointer to the vtable. Slices (`&[T]`, `&str`) are fat too, with a length instead of a vtable.

### d2-3
Level 3 · deepDive/lecture-06

Why is `Rc<T>` neither `Send` nor `Sync`, while `Arc<T>` can be both?

- [x] `Rc` updates its reference count with plain, non-atomic operations, so two threads cloning or dropping it at once could corrupt the count
- [ ] `Rc` stores its value on the stack
- [ ] `Rc` doesn't implement `Clone`
- [ ] `Send` and `Sync` are only for types from `std::sync`

`Arc` uses atomic increments and decrements, which are safe across threads (and slightly slower). The compiler derives `Send` and `Sync` automatically; `Rc` opts out explicitly.

### d3-1
Level 1 · deepDive/lecture-08

What happens when this runs?

```rust
use std::cell::RefCell;

fn main() {
    let cell = RefCell::new(1);
    let _a = cell.borrow_mut();
    let _b = cell.borrow_mut();
    println!("done");
}
```

- [ ] It prints `done`
- [ ] It doesn't compile
- [x] It panics: the value is already mutably borrowed
- [ ] It deadlocks

`RefCell` moves the borrow rules to runtime. A second `borrow_mut` while the first is alive panics; `try_borrow_mut` returns an error instead.

### d3-2
Level 2 · deepDive/lecture-09

One thread writes data and then sets an `AtomicBool` flag; another thread waits for the flag and then reads the data. Which orderings make the data visible to the reader?

- [ ] `Relaxed` for both the store and the load
- [x] `Release` on the store and `Acquire` on the load
- [ ] `Acquire` on the store and `Release` on the load
- [ ] Any ordering works because the flag is atomic

A `Release` store pairs with an `Acquire` load that sees it: everything written before the store is visible after the load. `Relaxed` makes the flag itself atomic but orders nothing around it.

### d3-3
Level 3 · deepDive/lecture-10

Why does polling a future require `Pin<&mut Self>`? What would go wrong if futures could be moved freely between polls?

**Model answer**

An async block's state machine can hold references to its own fields across an `.await` (for example a borrow of a local buffer that lives in the future itself). Such a self-referential struct holds pointers into its own memory; if it were moved after the first poll, those pointers would point to the old location and dangle. `Pin` promises the value won't move again (unless it's `Unpin`), so the state machine can safely keep internal references. Executors pin futures on the heap (`Box::pin`) or on the stack (`pin!`) before polling.

### d4-1
Level 1 · deepDive/lecture-11

What does an `unsafe` block let you do that safe Rust doesn't?

- [ ] Turn off the borrow checker for the block
- [x] Dereference raw pointers and call `unsafe` functions, among a few other operations
- [ ] Ignore type errors
- [ ] Skip running destructors

`unsafe` unlocks a short list of extra operations (raw pointer dereferences, `unsafe` functions and traits, mutable statics, union fields). Borrow checking and type checking still apply to everything else.

### d4-2
Level 2 · deepDive/lecture-12

Why put `#[repr(C)]` on a struct passed to a C library?

- [ ] It makes the struct heap-allocated
- [x] It fixes the field order and padding to match C's layout rules; Rust's default layout may reorder fields
- [ ] It makes the struct `Send`
- [ ] It's needed for every `extern` function, even ones taking only integers

Without `repr(C)` the compiler may reorder fields to save space, so C would read them at the wrong offsets.

### d4-3
Level 3 · deepDive/lecture-13

A micro-benchmark reports that summing a vector takes 0 ns: the optimizer removed the loop because the result is never used. What's the standard fix?

- [ ] Build in debug mode
- [x] Pass the input and the result through `std::hint::black_box`
- [ ] Mark the function `#[inline(never)]` only
- [ ] Use `unsafe` code in the loop

`black_box` hides values from the optimizer, so it can't precompute or delete the work. Benchmarking in debug mode measures code you'll never ship.
