# Rust Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. In "Predict the output" exercises, ` / ` separates lines of output. Every predicted output was produced by running the code with Rust 1.97 on a 64-bit target.

## lecture-01

### Predict the output

```rust
use std::mem::size_of;

fn main() {
    println!("{} {}", size_of::<Option<&u8>>(), size_of::<Option<u64>>());
}
```

- [ ] `16 16`
- [x] `8 16`
- [ ] `8 8`
- [ ] `9 9`

A reference can never be null, so `Option<&u8>` stores `None` in that niche and stays 8 bytes. Every bit pattern of `u64` is a valid value, so `Option<u64>` needs a separate tag, and the alignment of 8 rounds it up to 16.

### Predict the output

```rust
use std::mem::size_of;

#[allow(dead_code)]
#[repr(C)]
struct A { a: u8, b: u64, c: u8 }

#[allow(dead_code)]
struct B { a: u8, b: u64, c: u8 }

fn main() {
    println!("{} {}", size_of::<A>(), size_of::<B>());
}
```

- [ ] `10 10`
- [ ] `24 24`
- [x] `24 16`
- [ ] `16 24`

`repr(C)` keeps declaration order: `a` at 0, `b` padded to 8, `c` at 16, total rounded up to 24. The default layout may reorder fields, so the compiler puts `b` first and packs both `u8`s after it, giving 16.

## lecture-02

### Predict the output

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
    let _c = Noisy("c");
}
```

- [ ] `a b c`
- [x] `c b a`
- [ ] `b c a`
- [ ] Nothing: locals are not dropped at the end of `main`.

Local variables are dropped in reverse order of declaration, so later variables, which may borrow from earlier ones, go first.

### Predict the output

```rust
struct Noisy(&'static str);

impl Drop for Noisy {
    fn drop(&mut self) {
        print!("{} ", self.0);
    }
}

fn main() {
    let _ = Noisy("a");
    let _b = Noisy("b");
    print!("end ");
}
```

- [ ] `end b a`
- [x] `a end b`
- [ ] `end a b`
- [ ] `a b end`

`let _ = expr` doesn't bind anything, so the temporary is dropped at the end of that statement. `_b` is a real binding and lives until the end of `main`.

## lecture-03

### Does it compile?

```rust
fn main() {
    let mut v = vec![1, 2, 3];
    let first = &v[0];
    v.push(4);
    println!("{first}");
}
```

- [ ] Yes, it prints `1`.
- [x] No: `v` is borrowed immutably while `push` needs `&mut v`.
- [ ] Yes, but it panics at runtime.
- [ ] No: `v` must be declared as `&mut Vec<i32>`.

`first` is still live at the `println!`, so the shared loan on `v` overlaps the mutable borrow for `push`. That is exactly the bug the rule prevents: `push` may reallocate and leave `first` dangling.

### Does it compile?

```rust
fn main() {
    let mut v = vec![1, 2, 3];
    v.push(v.len());
    println!("{:?}", v);
}
```

- [x] Yes, it prints `[1, 2, 3, 3]`.
- [ ] No: `v` is borrowed mutably and immutably at once.
- [ ] Yes, it prints `[1, 2, 3, 4]`.
- [ ] No: `len` returns `usize` and the vector holds `i32`.

Two-phase borrows reserve `&mut v` for `push` but only activate it after the arguments are evaluated, so `v.len()` can still read `v`. Integer inference makes the vector a `Vec<usize>`, and `len()` is 3 when it is evaluated.

## lecture-04

### Which is true?

Given `fn longest<'a>(x: &'a str, y: &'a str) -> &'a str`, you call it with a `&'static str` and a reference to a local `String`.

- [ ] It doesn't compile: both arguments must have exactly the same lifetime.
- [x] It compiles: `&'static str` is a subtype of `&'a str`, so `'a` is inferred as the shorter lifetime.
- [ ] It compiles, and the result is `&'static str`.
- [ ] It compiles only if the `String` is also `'static`.

References are covariant in their lifetime: a longer-lived reference can be used where a shorter one is expected. The compiler picks `'a` as the local borrow's lifetime, so the result can't outlive the `String`.

### Which type is invariant in `T`?

- [ ] `&'a T`
- [ ] `Box<T>`
- [x] `&'a mut T`
- [ ] `Vec<T>`

If `&mut T` were covariant you could write a short-lived reference through a `&mut &'static str`, leaving a dangling `&'static str` behind. Shared references, `Box` and `Vec` only let you read or own the `T`, so they are covariant.

## lecture-05

### Predict the output

```rust
use std::mem::size_of;

trait Shape {
    fn area(&self) -> f64;
}

fn main() {
    println!("{} {}", size_of::<&f64>(), size_of::<&dyn Shape>());
}
```

- [ ] `8 8`
- [x] `8 16`
- [ ] `16 16`
- [ ] `8 24`

`&dyn Shape` is a fat pointer: the data pointer plus a pointer to the vtable for the concrete type. A reference to a sized type is a single pointer.

### Which is true?

You call `fn total<T: Shape>(items: &[T])` with a `&[Circle]` and a `&[Square]`.

- [ ] One copy of `total` is compiled, and each call passes a vtable.
- [x] Two copies of `total` are compiled, one per type, and calls to `area` are direct.
- [ ] It doesn't compile: generic functions need `dyn Shape` to accept two types.
- [ ] One copy is compiled, and `area` is looked up by name at runtime.

Generics are monomorphized: the compiler instantiates `total::<Circle>` and `total::<Square>` separately, which allows inlining at the cost of code size. `&[&dyn Shape]` would give a single copy with vtable calls.

## lecture-06

### Does it compile?

```rust
use std::fmt;

impl fmt::Display for Vec<u8> {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "{} bytes", self.len())
    }
}

fn main() {}
```

- [ ] Yes.
- [x] No: neither `Display` nor `Vec<u8>` is local to the crate (the orphan rule).
- [ ] No: `Display` can only be derived.
- [ ] Yes, but only in a binary crate.

Coherence demands at most one impl per (trait, type), and the orphan rule enforces it across crates: you may implement a trait only if the trait or the type is defined in your crate. Wrap the vector in a local newtype instead.

### Is it `Send`?

```rust
use std::rc::Rc;

struct Job {
    data: Rc<Vec<u8>>,
}
```

- [ ] Yes: `Vec<u8>` is `Send`.
- [x] No: `Rc<Vec<u8>>` is not `Send`, so `Job` isn't either.
- [ ] Yes, because `Job` has no `unsafe` code.
- [ ] Only if you write `unsafe impl Send for Job {}` first, which is always fine.

`Send` is an auto trait: a struct gets it only if every field has it. `Rc` opts out with a negative impl because its reference count isn't atomic. Use `Arc` to share across threads.

## lecture-07

### Predict the output

```rust
fn main() {
    let v = vec![1, 2, 3, 4];
    let mut calls = 0;
    let doubled: Vec<i32> = v
        .iter()
        .map(|x| {
            calls += 1;
            x * 2
        })
        .take(2)
        .collect();
    println!("{:?} {}", doubled, calls);
}
```

- [ ] `[2, 4] 4`
- [x] `[2, 4] 2`
- [ ] `[2, 4, 6, 8] 4`
- [ ] `[2, 4] 0`

Iterator adapters are lazy: `collect` pulls items through `take(2)`, which stops after two, so the closure runs only twice.

### Which trait does this closure implement at most?

```rust
let name = String::from("Ferris");
let greet = move || name;
```

- [ ] `Fn`
- [ ] `FnMut`
- [x] `FnOnce`
- [ ] None: it doesn't compile.

The closure returns its captured `String` by value, moving it out of the closure's state, so it can only be called once. `move` alone doesn't decide this; what the body does with the capture does.

## lecture-08

### Predict the output

```rust
use std::cell::Cell;

fn main() {
    let c = Cell::new(5);
    let a = &c;
    let b = &c;
    a.set(a.get() + 1);
    b.set(b.get() * 10);
    println!("{}", c.get());
}
```

- [ ] `51`
- [x] `60`
- [ ] `5`
- [ ] It doesn't compile: `c` isn't `mut`.

`Cell` lets you mutate through shared references by copying values in and out, so both `a` and `b` can update it: (5 + 1) × 10 = 60.

### What happens?

```rust
use std::cell::RefCell;

fn main() {
    let r = RefCell::new(vec![1]);
    let first = r.borrow();
    r.borrow_mut().push(2);
    println!("{:?}", first);
}
```

- [ ] It doesn't compile.
- [ ] It prints `[1]`.
- [ ] It prints `[1, 2]`.
- [x] It compiles, then panics with "already borrowed".

`RefCell` moves the borrow rules to runtime: `borrow_mut` checks the counter, sees the live `Ref` guard in `first`, and panics instead of allowing aliasing.

## lecture-09

### Which ordering pair makes this message passing correct?

Thread A writes `DATA = 42` (a plain store through an atomic or a mutex-free cell) and then sets `READY = true`. Thread B spins until `READY` is true, then reads `DATA`.

- [ ] `Relaxed` store of `READY`, `Relaxed` load of `READY`
- [x] `Release` store of `READY`, `Acquire` load of `READY`
- [ ] `Acquire` store of `READY`, `Release` load of `READY`
- [ ] Any ordering works because `READY` is atomic.

When an acquire load reads the value written by a release store, everything before the store happens-before everything after the load, so B sees `DATA = 42`. `Relaxed` only makes the flag itself atomic. Stores can't be `Acquire` and loads can't be `Release`.

### Predict the output

```rust
use std::sync::atomic::{AtomicU32, Ordering};

fn main() {
    let x = AtomicU32::new(10);
    let a = x.compare_exchange(10, 20, Ordering::SeqCst, Ordering::SeqCst);
    let b = x.compare_exchange(10, 30, Ordering::SeqCst, Ordering::SeqCst);
    println!("{:?} {:?} {}", a, b, x.load(Ordering::SeqCst));
}
```

- [x] `Ok(10) Err(20) 20`
- [ ] `Ok(20) Err(30) 20`
- [ ] `Ok(10) Ok(20) 30`
- [ ] `true false 20`

`compare_exchange` returns the previous value: `Ok` when it matched and was replaced, `Err` with the current value when it didn't. The second call expected 10 but found 20, so nothing changed.

## lecture-10

### Predict the output

```rust
async fn hello() {
    println!("hello");
}

fn main() {
    let fut = hello();
    println!("created");
    drop(fut);
    println!("dropped");
}
```

- [ ] `hello / created / dropped`
- [x] `created / dropped`
- [ ] `created / hello / dropped`
- [ ] It doesn't compile without an async runtime.

Calling an `async fn` only builds the future's state machine; its body runs when something polls it. Dropping it unpolled means `hello` is never printed.

### Why does `poll` take `self: Pin<&mut Self>`?

- [ ] So the future can be polled from several threads at once.
- [ ] Because futures are always heap-allocated.
- [x] Because an `async` block's state may hold references into itself, so it must not move once polled.
- [ ] So that `poll` can return a reference with the future's lifetime.

A borrow across an `.await` becomes a field pointing at another field of the same state machine. Moving the future would leave that pointer dangling, so `Pin` promises the future stays put unless it is `Unpin`.

## lecture-11

### Which `unsafe` function is unsound to expose as a safe API?

- [ ] `fn get(v: &[u8], i: usize) -> Option<&u8>` that checks `i < v.len()` before `get_unchecked`.
- [x] `fn first(v: &[u8]) -> &u8` that calls `v.get_unchecked(0)` without checking the length.
- [ ] `fn len(v: &[u8]) -> usize` that reads `v.len()`.
- [ ] `fn as_ptr(v: &[u8]) -> *const u8` that returns `v.as_ptr()`.

Soundness means no safe caller can cause undefined behaviour. An empty slice makes `first` read out of bounds. Returning a raw pointer is fine: dereferencing it is what requires `unsafe`.

### Why does a hand-written `Vec<T>` use `NonNull<T>` rather than `*mut T`?

- [ ] `NonNull` frees the memory automatically.
- [x] It is covariant in `T` and non-null, so `Option<MyVec<T>>` gets the niche and `MyVec<&'static str>` can be used as `MyVec<&'a str>`.
- [ ] `*mut T` can't point to heap memory.
- [ ] `NonNull` makes the type `Send` and `Sync` automatically.

`*mut T` is invariant and may be null. `NonNull<T>` behaves like `*const T` for variance and adds the non-null niche. `Send` and `Sync` still have to be implemented by hand.

## lecture-12

### What's wrong with this FFI function?

```rust
#[unsafe(no_mangle)]
pub extern "C" fn make_name() -> *const std::os::raw::c_char {
    let s = std::ffi::CString::new("Ferris").unwrap();
    s.as_ptr()
}
```

- [ ] Nothing: `CString` is NUL-terminated.
- [x] The `CString` is dropped when the function returns, so C receives a dangling pointer.
- [ ] `extern "C"` functions can't return pointers.
- [ ] It should use `&str` instead of `CString`.

`as_ptr` borrows the buffer, which is freed when `s` goes out of scope. Return `s.into_raw()` and export a matching `free_name` that calls `CString::from_raw`, so the allocator that allocated also frees.

### Which attribute gives a struct a layout C code can rely on?

- [ ] `#[repr(Rust)]`
- [x] `#[repr(C)]`
- [ ] `#[derive(Copy, Clone)]`
- [ ] `#[inline]`

The default Rust layout may reorder fields and is not stable. `#[repr(C)]` lays fields out in declaration order with C's alignment and padding rules.

## lecture-13

### Which change is most likely to remove allocation churn here?

```rust
fn render(rows: &[Row]) -> String {
    let mut out = String::new();
    for row in rows {
        out += &format!("{}: {}\n", row.name, row.value);
    }
    out
}
```

- [ ] Replace `String::new()` with `String::from("")`.
- [x] Write into `out` directly with `writeln!(out, ...)` (using `std::fmt::Write`).
- [ ] Clone `row.name` before formatting.
- [ ] Return `&str` instead of `String`.

`format!` allocates a fresh `String` for every row only to copy it into `out` and free it. `writeln!` formats straight into the existing buffer; `String::with_capacity` can remove the regrowth too.

### In a flame graph, what does a frame's width show?

- [ ] The order in which functions were called.
- [ ] The function's code size.
- [x] The share of samples in which that function was on the stack: roughly its total time, including callees.
- [ ] How many times the function was called.

Flame graphs merge stack samples: width is time (inclusive), the y axis is stack depth, and left-to-right order is alphabetical, not chronological.
