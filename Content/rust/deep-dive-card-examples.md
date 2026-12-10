# Rust Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### Size

```rust
use std::mem::size_of;
size_of::<u8>()          // 1
size_of::<(u8, u32)>()   // 8: 1 + 3 padding + 4
size_of::<[u16; 3]>()    // 6
```

### Alignment

```rust
use std::mem::align_of;
align_of::<u8>()    // 1: any address
align_of::<u32>()   // 4: address % 4 == 0
align_of::<u64>()   // 8: address % 8 == 0
```

### Padding

```text
#[repr(C)] struct A { a: u8, b: u64, c: u8 }

offset 0    1 ...... 7  8 ........ 15  16   17 ..... 23
       [a]  [ padding ] [     b      ] [c]  [ padding ]
size 24; the default layout reorders to b, a, c → size 16
```

### Niche

```rust
use std::mem::size_of;
size_of::<&u8>()              // 8
size_of::<Option<&u8>>()      // 8: None is the null pointer
size_of::<Option<bool>>()     // 1: None is the value 2
size_of::<Option<u64>>()      // 16: no niche, needs a tag
```

### DST (dynamically sized type)

```rust
use std::mem::size_of;
size_of::<&[u8]>()           // 16: pointer + length
size_of::<&str>()            // 16: pointer + length
size_of::<&dyn Fn()>()       // 16: pointer + vtable
// size_of::<str>()          // error: `str` has no size known at compile time
```

## lecture-02

### Move

```rust
let a = String::from("hi");
let b = a;              // copies (ptr, cap, len); `a` is now uninitialised
// println!("{a}");     // error[E0382]: borrow of moved value: `a`
println!("{b}");
```

### Drop glue

```rust
struct Pair { left: String, right: Vec<u8> }
// No Drop impl, but the compiler generates drop glue:
//   drop(pair.left);   // frees the string buffer
//   drop(pair.right);  // frees the vector buffer
```

### Drop flag

```rust
let s = String::from("maybe");
if coin_flip() {
    consume(s);          // moved on this path only
}
// At the end of scope the compiler checks a hidden flag:
// drop `s` only if it wasn't moved.
```

### Partial move

```rust
struct User { name: String, email: String }
let u = User { name: "Ana".into(), email: "a@x.io".into() };
let name = u.name;        // move one field out
println!("{}", u.email);  // fine: `email` is still owned by `u`
// println!("{}", u.name); // error: value moved
```

## lecture-03

### MIR

```text
fn add_one(x: i32) -> i32 { x + 1 }

bb0: {
    _2 = AddWithOverflow(_1, const 1_i32);
    assert(!move (_2.1), "attempt to add with overflow") -> bb1;
}
bb1: { _0 = move (_2.0); return; }
```

See it yourself with `cargo rustc -- -Zunpretty=mir` on nightly, or the MIR view on the Rust Playground.

### Loan

```rust
let mut v = vec![1, 2, 3];
let r = &mut v;      // loan L1: mutable borrow of `v` starts here
r.push(4);           // L1 is still live
println!("{v:?}");   // L1 is dead, so reading `v` is allowed
```

### Live reference

```rust
let mut x = 5;
let r = &x;
println!("{r}");     // last use: `r` stops being live here
x += 1;              // OK thanks to non-lexical lifetimes
```

### Reborrow

```rust
fn bump(n: &mut i32) { *n += 1; }

let mut x = 0;
let r = &mut x;
bump(r);      // implicitly `bump(&mut *r)`: `r` is reborrowed, not moved
bump(r);      // so `r` is still usable
```

### Two-phase borrow

```rust
let mut v = vec![1, 2, 3];
v.push(v.len());   // &mut v is reserved, v.len() reads v, then &mut v activates
```

## lecture-04

### Subtype

```rust
fn show<'a>(s: &'a str) { println!("{s}"); }

let forever: &'static str = "hello";
show(forever);     // &'static str is a subtype of &'a str
```

### Covariant

```rust
fn take<'a>(v: Vec<&'a str>) {}

let words: Vec<&'static str> = vec!["a", "b"];
take(words);   // Vec<&'static str> → Vec<&'a str>: Vec<T> is covariant in T
```

### Contravariant

```rust
fn print_any(s: &str) { println!("{s}"); }   // accepts any lifetime

let f: fn(&'static str) = print_any;          // OK: fn(&'short) works as fn(&'long)
f("hello");
```

### Invariant

```rust
fn assign<'a>(slot: &mut &'a str, value: &'a str) { *slot = value; }

let mut slot: &'static str = "static";
{
    let local = String::from("short");
    // assign(&mut slot, &local);  // error: `local` does not live long enough
}
```

`&mut T` is invariant in `T`, so `&mut &'static str` can't be treated as `&mut &'short str`.

## lecture-05

### Monomorphization

```rust
fn largest<T: PartialOrd + Copy>(xs: &[T]) -> T { /* ... */ xs[0] }

largest(&[1, 2, 3]);       // compiles largest::<i32>
largest(&[1.0, 2.5]);      // compiles largest::<f64>: a second copy
```

### Vtable

```text
&dyn Shape for a Circle:

  [ data ptr ] ──▶ Circle { r: 2.0 }
  [ vtable   ] ──▶ { drop_in_place::<Circle>, size: 8, align: 8,
                     area: <Circle as Shape>::area, ... }
```

### Trait object

```rust
let shapes: Vec<Box<dyn Shape>> = vec![Box::new(Circle { r: 1.0 }), Box::new(Square { s: 2.0 })];
let total: f64 = shapes.iter().map(|s| s.area()).sum();   // each call goes through a vtable
```

### Devirtualisation

```rust
let s: &dyn Shape = &Circle { r: 1.0 };
s.area();   // the optimiser can see the concrete type is Circle,
            // so this usually compiles to a direct (even inlined) call
```

## lecture-06

### Coherence

```rust
impl Display for Meters { /* ... */ }
// impl Display for Meters { /* ... */ }  // error[E0119]: conflicting implementations
```

### Orphan rule

```rust
// impl std::fmt::Display for Vec<u8> {}  // error[E0117]: neither is local

struct Bytes(Vec<u8>);                     // local newtype
impl std::fmt::Display for Bytes {
    fn fmt(&self, f: &mut std::fmt::Formatter) -> std::fmt::Result {
        write!(f, "{} bytes", self.0.len())
    }
}
```

### Auto trait

```rust
struct Job { id: u32, data: Vec<u8> }   // u32: Send, Vec<u8>: Send → Job: Send
struct Shared { data: std::rc::Rc<u8> } // Rc: !Send → Shared: !Send

fn assert_send<T: Send>() {}
assert_send::<Job>();
// assert_send::<Shared>();  // error: `Rc<u8>` cannot be sent between threads safely
```

### Negative impl

```rust
// In the standard library:
impl<T: ?Sized> !Send for Rc<T> {}
impl<T: ?Sized> !Sync for Rc<T> {}
```

### `PhantomData<T>`

```rust
use std::marker::PhantomData;

struct Id<T> { raw: u64, _marker: PhantomData<T> }   // 8 bytes: PhantomData is zero-sized

let user: Id<User> = Id { raw: 7, _marker: PhantomData };
let order: Id<Order> = Id { raw: 7, _marker: PhantomData };
// user == order  // error: different types
```

## lecture-07

### Closure type

```rust
let k = 3;
let add_k = |x: i32| x + k;
// The compiler generates roughly:
//   struct Closure<'a> { k: &'a i32 }
//   impl Fn(i32) -> i32 for Closure<'_> { ... }
```

### Capture mode

```rust
let mut count = 0;
let name = String::from("Ferris");
let mut f = || { count += 1; println!("{name}"); };  // count: &mut, name: &
let g = move || name.len();                          // name: by value
```

### Adapter

```rust
let v = vec![1, 2, 3];
let it = v.iter().map(|x| x * 2).filter(|x| *x > 2);
// type: Filter<Map<std::slice::Iter<'_, i32>, {closure}>, {closure}>
// nothing has run yet
```

### Inlining

```rust
#[inline]
fn square(x: u32) -> u32 { x * x }

let s = square(7);   // after inlining: let s = 7 * 7; then constant-folded to 49
```

## lecture-08

### `UnsafeCell<T>`

```rust
use std::cell::UnsafeCell;

let cell = UnsafeCell::new(1);
let p: *mut i32 = cell.get();   // through a shared reference
unsafe { *p += 1; }             // you must guarantee no aliasing &mut
```

### `Cell<T>`

```rust
use std::cell::Cell;

let hits = Cell::new(0);
let counter = &hits;              // shared reference
counter.set(counter.get() + 1);
hits.get()                        // 1
```

### `RefCell<T>`

```rust
use std::cell::RefCell;

let log = RefCell::new(Vec::new());
log.borrow_mut().push("start");     // runtime-checked &mut
println!("{:?}", log.borrow());     // runtime-checked &
// two borrow_mut() at once → panic: already borrowed
```

## lecture-09

### Atomic operation

```rust
use std::sync::atomic::{AtomicUsize, Ordering};

static HITS: AtomicUsize = AtomicUsize::new(0);
HITS.fetch_add(1, Ordering::Relaxed);   // one indivisible read-modify-write
```

### Happens-before

```text
Thread A                      Thread B
DATA = 42                     
READY.store(true, Release) ─┐
                            └▶ READY.load(Acquire) == true
                               read DATA → 42 (guaranteed)
```

### Release store / acquire load

```rust
// Producer
DATA.store(42, Ordering::Relaxed);
READY.store(true, Ordering::Release);

// Consumer
while !READY.load(Ordering::Acquire) {}
assert_eq!(DATA.load(Ordering::Relaxed), 42);
```

### Compare-and-exchange (CAS)

```rust
use std::sync::atomic::{AtomicBool, Ordering::*};

let locked = AtomicBool::new(false);
// try to take the lock: succeeds only if it was false
while locked.compare_exchange(false, true, Acquire, Relaxed).is_err() {
    std::hint::spin_loop();
}
```

## lecture-10

### `Future`

```rust
struct Ready(u32);

impl Future for Ready {
    type Output = u32;
    fn poll(self: Pin<&mut Self>, _cx: &mut Context<'_>) -> Poll<u32> {
        Poll::Ready(self.0)
    }
}
```

### `Poll`

```rust
match fut.as_mut().poll(&mut cx) {
    Poll::Ready(value) => println!("done: {value}"),
    Poll::Pending => { /* the waker will tell us when to try again */ }
}
```

### `Waker`

```rust
fn poll(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<()> {
    if self.done() { return Poll::Ready(()); }
    self.register(cx.waker().clone());   // event source calls waker.wake() later
    Poll::Pending
}
```

### Executor

```text
loop {
    task = ready_queue.pop()          ← woken tasks
    match task.poll(&mut cx) {
        Ready(_) => drop(task),
        Pending  => { /* parked until its waker pushes it back */ }
    }
}
```

### `Pin<P>`

```rust
let fut = async { /* may borrow its own locals across .await */ };
let mut fut = std::pin::pin!(fut);   // Pin<&mut impl Future>: can't be moved now
fut.as_mut().poll(&mut cx);
```

## lecture-11

### Soundness

```rust
// Sound: safe callers can't trigger UB
pub fn first(v: &[u8]) -> Option<u8> {
    if v.is_empty() { None } else { Some(unsafe { *v.get_unchecked(0) }) }
}
// Unsound: first_unchecked(&[]) reads out of bounds from safe code
pub fn first_unchecked(v: &[u8]) -> u8 { unsafe { *v.get_unchecked(0) } }
```

### Invariant

```rust
pub struct MyVec<T> {
    ptr: NonNull<T>,
    cap: usize,
    len: usize,   // invariant: len <= cap, and ptr[..len] are initialised
}
```

### `NonNull<T>`

```rust
use std::ptr::NonNull;

let mut x = 5;
let p: NonNull<i32> = NonNull::from(&mut x);
unsafe { *p.as_ptr() += 1; }
std::mem::size_of::<Option<NonNull<i32>>>()   // 8: null is the niche
```

### `MaybeUninit<T>`

```rust
use std::mem::MaybeUninit;

let mut slot = MaybeUninit::<String>::uninit();
slot.write(String::from("ready"));
let s = unsafe { slot.assume_init() };   // OK only after write
```

### Aliasing model

```rust
let mut x = 0;
let r = &mut x;
let p = r as *mut i32;
*r = 1;              // using `r` invalidates `p` under Stacked Borrows
unsafe { *p = 2; }   // UB: `cargo miri run` reports it
```

## lecture-12

### ABI

```rust
unsafe extern "C" {
    fn abs(x: i32) -> i32;     // C calling convention
}

#[unsafe(no_mangle)]
pub extern "C" fn add(a: i32, b: i32) -> i32 { a + b }   // callable from C
```

### `CStr` / `CString`

```rust
use std::ffi::{CStr, CString};

let owned = CString::new("hello").unwrap();     // adds the trailing NUL
let ptr = owned.as_ptr();                       // *const c_char for C
let back: &CStr = unsafe { CStr::from_ptr(ptr) };
assert_eq!(back.to_str().unwrap(), "hello");
```

### `#[repr(C)]`

```rust
#[repr(C)]
pub struct Point { pub x: f64, pub y: f64 }
// matches: typedef struct { double x; double y; } Point;
```

### Ownership across FFI

```rust
#[unsafe(no_mangle)]
pub extern "C" fn name_new() -> *mut c_char {
    CString::new("Ferris").unwrap().into_raw()     // Rust allocates…
}

#[unsafe(no_mangle)]
pub unsafe extern "C" fn name_free(p: *mut c_char) {
    drop(unsafe { CString::from_raw(p) });        // …so Rust frees
}
```

## lecture-13

### Profile

```bash
cargo build --release
samply record ./target/release/app       # sampling profiler, opens a viewer
perf record -g ./target/release/app && perf report
```

### Flame graph

```text
[─────────────────────── main ───────────────────────]
[──────── parse ────────][────────── render ─────────]
[─ read ─][── tokenize ─][─ layout ─][── format! ────]
width = share of samples (time); height = stack depth
```

### Allocation churn

```rust
// churn: one String per row, then thrown away
for row in rows { out += &format!("{}\n", row.name); }

// no churn: format into one buffer
use std::fmt::Write;
for row in rows { writeln!(out, "{}", row.name).unwrap(); }
```

### LTO (link-time optimisation)

```toml
# Cargo.toml
[profile.release]
lto = "fat"          # or "thin": optimise across crates at link time
codegen-units = 1
```
