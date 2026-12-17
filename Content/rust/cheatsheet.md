# Rust Cheat Sheet

Syntax, standard library and tooling on one page, for quick lookup while you code. Targets **stable Rust 1.100**, **2024 edition**.

Legend: `// →` shows a result. **Gotcha:** marks a common mistake.

## Contents

- [Part I — Language](#part-i-language): basics, types, control flow, functions, ownership, structs and enums, patterns, errors
- [Part II — Abstractions](#part-ii-abstractions): traits, generics, lifetimes, closures, iterators, smart pointers
- [Part III — Standard library](#part-iii-standard-library): strings, collections, I/O and files, time, concurrency, async
- [Part IV — Tooling](#part-iv-tooling): Cargo, testing, attributes, macros, unsafe and FFI

## Part I — Language

### 1. Basics

```rust
let x = 5;                    // immutable
let mut y = 5;                // mutable
let x = x + 1;                // shadowing: a new binding, may change type
const MAX: u32 = 100;         // compile-time constant, type required
static NAME: &str = "app";    // one global location
let _ = ignored();            // drop immediately
let (a, b) = (1, 2);          // destructure
let [first, .., last] = [1, 2, 3, 4];   // slice pattern in let
```

Comments: `//` line, `/* */` block, `///` doc for the next item, `//!` doc for the enclosing module or crate.

Naming: `snake_case` functions/variables/modules, `UpperCamelCase` types/traits/variants, `SCREAMING_SNAKE_CASE` consts/statics, `'a` lifetimes.

### 2. Types

| Kind | Types | Literal examples |
|---|---|---|
| Signed int | `i8 i16 i32 i64 i128 isize` | `-5`, `1_000`, `0xff`, `0o7`, `0b101`, `5i64` |
| Unsigned int | `u8 u16 u32 u64 u128 usize` | `5u8`, `b'a'` (u8) |
| Float | `f32 f64` | `1.0`, `2.5e-3`, `1f32` |
| Other | `bool`, `char` (4-byte Unicode scalar), `()` | `true`, `'x'`, `'\u{1F600}'` |
| Text | `&str`, `String` | `"hi"`, `r"raw\n"`, `r#"has "quotes""#`, `b"bytes"`, `c"cstr"` |
| Compound | `(T, U)`, `[T; N]`, `&[T]` | `(1, "a")`, `[0; 8]`, `&v[1..3]` |
| Never | `!` (stable as a type since 1.100) | `panic!()`, `loop {}`, `return` |

```rust
// Conversions
let a: i64 = 5i32.into();                    // lossless (From/Into)
let b = u8::try_from(300i32);                // → Err(TryFromIntError)
let c = 300i32 as u8;                        // → 44 (truncating cast)
let d = 3.9f64 as i32;                       // → 3 (toward zero, saturating)
let e: f64 = "2.5".parse().unwrap();         // FromStr
let s = 42.to_string();                      // Display → String

// Overflow-explicit arithmetic
255u8.checked_add(1);      // → None
255u8.wrapping_add(1);     // → 0
255u8.saturating_add(1);   // → 255
255u8.overflowing_add(1);  // → (0, true)
i32::MAX; u64::MIN; f64::EPSILON; f64::NAN.is_nan();
```

Type aliases: `type Grid = Vec<Vec<u8>>;`

### 3. Control flow

```rust
let kind = if n > 0 { "pos" } else if n < 0 { "neg" } else { "zero" };

let v = loop { if done() { break 42; } };        // loop with a value
while let Some(top) = stack.pop() { /* ... */ }
for i in 0..n {}            // 0..n-1
for i in 0..=n {}           // 0..n
for i in (0..10).step_by(2).rev() {}
for (i, x) in v.iter().enumerate() {}

'outer: for a in xs { for b in ys { if a == b { continue 'outer; } } }

let label = match n {
    0 => "zero",
    1 | 2 => "few",
    3..=9 => "some",
    x if x < 0 => "negative",
    _ => "many",
};

if let Some(x) = opt { }                            // single pattern
if let Some(x) = opt && x > 3 { }                   // let chain (2024 edition)
let Some(x) = opt else { return; };                 // let-else: must diverge
```

### 4. Functions

```rust
fn add(a: i32, b: i32) -> i32 { a + b }             // last expression is returned
fn nothing() {}                                     // returns ()
fn never() -> ! { panic!("no return") }
const fn square(x: u32) -> u32 { x * x }            // callable in const contexts
fn generic<T: Clone>(x: &T) -> T { x.clone() }
fn takes_closure(f: impl Fn(i32) -> i32) -> i32 { f(1) }
fn returns_iter() -> impl Iterator<Item = u8> { 0..3 }
fn dyn_param(w: &mut dyn std::io::Write) {}

// Methods
impl Point {
    fn new(x: f64, y: f64) -> Self { Self { x, y } }   // associated fn: Point::new
    fn len(&self) -> f64 { (self.x * self.x + self.y * self.y).sqrt() }
    fn scale(&mut self, k: f64) { self.x *= k; self.y *= k; }
    fn into_pair(self) -> (f64, f64) { (self.x, self.y) }
}
```

**Gotcha:** a trailing `;` on the last line makes the function return `()` → "expected `i32`, found `()`".

### 5. Ownership and borrowing

| Rule | Consequence |
|---|---|
| One owner per value | Assigning or passing a non-`Copy` value **moves** it |
| Owner leaves scope → value dropped | Memory and resources freed deterministically |
| Many `&T` **or** one `&mut T` | No mutation while shared; no aliasing while mutating |
| References never outlive their value | No dangling pointers |

```rust
let s = String::from("a");
let t = s;                 // move: s unusable
let u = t.clone();         // deep copy: both usable
let r = &u;                // shared borrow
let mut m = String::new();
let w = &mut m;            // exclusive borrow
w.push('x');
fn read(s: &str) {}        // prefer &str over &String, &[T] over &Vec<T>
read(&u);                  // &String coerces to &str
drop(u);                   // drop early (r must not be used after this)
```

`Copy` types (copied, not moved): integers, floats, `bool`, `char`, `&T`, and tuples/arrays of `Copy` types.

Common borrow errors: `E0382` use after move · `E0499` two `&mut` · `E0502` `&mut` while `&` is alive · `E0505` move while borrowed · `E0597` borrowed value does not live long enough · `E0106` missing lifetime.

### 6. Structs and enums

```rust
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
struct Point { x: i32, y: i32 }
struct Meters(f64);                 // tuple struct / newtype
struct Unit;                        // unit struct

let p = Point { x: 1, ..Default::default() };   // struct update
let Point { x, y: py } = p;                     // destructure with rename

enum Message {
    Quit,
    Move { x: i32, y: i32 },
    Write(String),
}

#[repr(u8)]
enum Level { Low = 1, High = 10 }   // explicit discriminants
let n = Level::High as u8;          // → 10

impl Message {
    fn is_quit(&self) -> bool { matches!(self, Message::Quit) }
}
```

`Option<T>` = `Some(T) | None`; `Result<T, E>` = `Ok(T) | Err(E)`.

### 7. Patterns

```rust
match value {
    0 => {},                          // literal
    1 | 2 => {},                      // or
    3..=9 => {},                      // inclusive range
    n @ 10..=99 => println!("{n}"),   // bind while testing
    _ => {},                          // wildcard
}

match point {
    Point { x: 0, y } => {},          // match a field, bind another
    Point { x, .. } => {},            // ignore the rest
}

match slice {
    [] => {},
    [one] => {},
    [first, .., last] => {},
    [head, rest @ ..] => {},
}

match &opt {
    Some(s) if s.is_empty() => {},    // guard
    Some(s) => {},                    // s: &String (default binding modes)
    None => {},
}

let ok = matches!(c, 'a'..='z' | 'A'..='Z');
```

### 8. Errors

```rust
fn parse(s: &str) -> Result<i32, std::num::ParseIntError> {
    let n = s.trim().parse::<i32>()?;   // ? returns Err early, converting with From
    Ok(n * 2)
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let n = parse("21")?;
    Ok(())
}
```

| Option / Result method | Does |
|---|---|
| `unwrap()`, `expect("msg")` | Value or panic |
| `unwrap_or(v)`, `unwrap_or_else(f)`, `unwrap_or_default()` | Value or fallback |
| `map(f)`, `map_err(f)`, `and_then(f)` | Transform / chain |
| `ok()`, `ok_or(e)`, `ok_or_else(f)` | Convert between `Result` and `Option` |
| `is_some()`, `is_none()`, `is_ok()`, `is_err()`, `is_some_and(f)` | Test |
| `filter(p)`, `or(o)`, `or_else(f)`, `xor`, `zip` | Combine options |
| `take()`, `replace(v)`, `get_or_insert_with(f)` | Mutate an `Option` in place |
| `as_ref()`, `as_mut()`, `as_deref()` | `&Option<T>` → `Option<&T>` / `Option<&str>` |
| `transpose()` | `Option<Result<T,E>>` ↔ `Result<Option<T>,E>` |
| `iter().collect::<Result<Vec<_>, _>>()` | Stop at the first error |

Custom error: enum + `impl Display` + `impl std::error::Error` + `From` impls, or `#[derive(thiserror::Error)]`. Applications: `anyhow::Result<T>` with `.context("while ...")`.

## Part II — Abstractions

### 9. Traits

```rust
trait Shape {
    type Unit;                               // associated type
    fn area(&self) -> f64;                   // required
    fn describe(&self) -> String {           // provided (default)
        format!("area {:.2}", self.area())
    }
}

impl Shape for Square { type Unit = f64; fn area(&self) -> f64 { self.0 * self.0 } }

trait Named: std::fmt::Display {}            // supertrait: Named requires Display
impl<T: std::fmt::Display> Named for T {}    // blanket implementation
trait Limits { const MAX: u32; }            // associated constant (rules out `dyn Limits`)

fn total(shapes: &[Box<dyn Shape<Unit = f64>>]) -> f64 { shapes.iter().map(|s| s.area()).sum() }
```

Derivable: `Debug Clone Copy PartialEq Eq PartialOrd Ord Hash Default`.

| Operator / feature | Trait |
|---|---|
| `a + b`, `a += b`, `-a` | `Add`, `AddAssign`, `Neg` (`std::ops`) |
| `a[i]` | `Index`, `IndexMut` |
| `*x`, method auto-deref | `Deref`, `DerefMut` |
| `x()` | `Fn`, `FnMut`, `FnOnce` |
| `for x in y` | `IntoIterator` |
| `{}` / `{:?}` | `Display` / `Debug` |
| `==`, `<` | `PartialEq`, `PartialOrd` |
| `?` conversion | `From` |
| cleanup | `Drop` |
| `"5".parse()` | `FromStr` |
| `x.into()` | `Into` (implement `From` instead) |
| `&String` → `&str` | `AsRef`, `Borrow`, `Deref` |

Static vs dynamic dispatch: `fn f(x: impl T)` / `fn f<X: T>(x: X)` → monomorphized; `fn f(x: &dyn T)` → vtable. Dyn-compatible (object-safe) traits have no generic methods, no methods returning `Self`, no associated constants and no generic associated types (unless the method is opted out with `where Self: Sized`).

### 10. Generics and lifetimes

```rust
struct Wrapper<T> { inner: T }
impl<T: Display> Wrapper<T> { fn show(&self) -> String { self.inner.to_string() } }

fn largest<T>(xs: &[T]) -> &T where T: PartialOrd { /* ... */ }
fn zeros<const N: usize>() -> [u8; N] { [0; N] }
let a = zeros::<4>();                         // turbofish

fn longest<'a>(a: &'a str, b: &'a str) -> &'a str { if a.len() > b.len() { a } else { b } }
struct View<'a> { text: &'a str }
fn needs_owned<T: 'static>(x: T) {}           // T holds no short-lived borrows
fn hrtb<F>(f: F) where F: for<'a> Fn(&'a str) -> &'a str {}   // higher-ranked bound
```

Lifetime elision: each input reference gets its own lifetime; one input → output gets it; `&self` method → output gets `self`'s.

`PhantomData<T>` marks a type parameter that isn't stored. `Sized` is implied for generics; opt out with `T: ?Sized` to accept `str`, `[T]`, `dyn Trait`.

### 11. Closures

```rust
let add = |a, b| a + b;  add(1, 2);           // types come from the first call
let add_typed = |a: i32, b: i32| -> i32 { a + b };
let mut count = 0;
let mut inc = || count += 1;                  // FnMut
let s = String::from("x");
let owns = move || s.len();                   // move: captures by value
let boxed: Box<dyn Fn(i32) -> i32> = Box::new(|x| x + 1);
fn apply<F: FnOnce() -> String>(f: F) -> String { f() }
fn make_adder(n: i32) -> impl Fn(i32) -> i32 { move |x| x + n }
let async_cl = async |x: u32| x + 1;           // async closure (1.85+)
```

`Fn` ⊂ `FnMut` ⊂ `FnOnce`: a closure that only reads is usable anywhere; one that consumes is `FnOnce` only.

### 12. Iterators

```rust
v.iter()          // &T
v.iter_mut()      // &mut T
v.into_iter()     // T (consumes v)
(0..10)           // ranges are iterators
s.chars(), s.bytes(), s.lines(), s.split(','), s.split_whitespace()
map.keys(), map.values(), map.iter()
std::iter::repeat(x).take(3); std::iter::once(x); std::iter::from_fn(|| ...); std::iter::successors(Some(1), |n| Some(n * 2));
```

| Adapters (lazy) | Consumers |
|---|---|
| `map filter filter_map flat_map flatten` | `collect sum product count last` |
| `take skip take_while skip_while map_while` | `fold reduce for_each try_fold` |
| `enumerate zip chain rev cycle step_by` | `any all find find_map position` |
| `peekable fuse inspect scan` | `min max min_by_key max_by partition` |
| `cloned copied` | `unzip` |

```rust
let squares: Vec<u32> = (1..=5).map(|n| n * n).collect();
let words: Vec<&str> = text.split_whitespace().filter(|w| w.len() > 3).collect();
let total: i32 = v.iter().sum();
let set: HashSet<_> = v.iter().copied().collect();
let map: HashMap<_, _> = names.iter().zip(ages).collect();
let joined = v.iter().map(|n| n.to_string()).collect::<Vec<_>>().join(",");
let nums: Result<Vec<i32>, _> = ["1", "2", "x"].iter().map(|s| s.parse::<i32>()).collect();   // → Err
v.windows(2).all(|w| w[0] <= w[1]);           // sorted?
v.chunks(3); v.chunks_exact(3); v.split_at(2);
```

Custom: `impl Iterator for T { type Item = X; fn next(&mut self) -> Option<X> { ... } }`.

### 13. Smart pointers and interior mutability

| Type | Ownership | Threads | Use |
|---|---|---|---|
| `Box<T>` | single | if `T` is | heap value, recursive types, `dyn Trait` |
| `Rc<T>` | shared (count) | no | shared read-only data in one thread |
| `Arc<T>` | shared (atomic count) | yes | shared data across threads |
| `Weak<T>` | none | matches `Rc`/`Arc` | back-pointers, caches; `upgrade()` → `Option` |
| `Cell<T>` | single | no | `get`/`set` of `Copy` values through `&` |
| `RefCell<T>` | single | no | `borrow()`/`borrow_mut()`, checked at runtime (panics) |
| `Mutex<T>` | single | yes | exclusive access; `lock()` → guard |
| `RwLock<T>` | single | yes | many readers or one writer |
| `OnceCell` / `OnceLock` | single | no / yes | set once, read many |
| `LazyLock<T>` | single | yes | lazily initialised global |
| `Cow<'a, T>` | borrowed or owned | — | clone only if you must modify |

```rust
use std::sync::LazyLock;
static CONFIG: LazyLock<Config> = LazyLock::new(|| load_config());

let shared = Rc::new(RefCell::new(vec![]));
shared.borrow_mut().push(1);

let data = Arc::new(Mutex::new(0));
*data.lock().unwrap() += 1;
```

## Part III — Standard library

### 14. Strings

```rust
let mut s = String::with_capacity(16);
s.push('a'); s.push_str("bc"); s += "d";
let t = format!("{s}-{}", 42);
s.len();                       // bytes
s.chars().count();             // chars
s.is_empty(); s.contains("bc"); s.starts_with('a'); s.ends_with("cd");
s.find("c");                   // → Some(2) (byte index)
s.replace("b", "B"); s.to_uppercase(); s.to_lowercase();
s.trim(); s.trim_start_matches('0'); s.strip_prefix("ab");   // → Option<&str>
s.split(','); s.splitn(2, '='); s.split_once('=');           // → Option<(&str, &str)>
s.lines(); s.split_whitespace(); s.char_indices();
&s[1..3];                      // byte range; panics if it splits a char
s.get(1..3);                   // → Option<&str>, no panic
s.as_bytes(); String::from_utf8(bytes)?; String::from_utf8_lossy(&bytes);
s.chars().rev().collect::<String>();
s.parse::<f64>()?;
```

Formatting:

| Spec | Example | Output |
|---|---|---|
| `{}` / `{:?}` / `{:#?}` | Display / Debug / pretty Debug | |
| `{name}` | inline variable | |
| `{:5}` `{:<5}` `{:^5}` `{:>5}` | width, alignment | `"ab   "` |
| `{:*^7}` | fill char | `"**ab***"` |
| `{:.3}` | precision | `3.142` |
| `{:08.2}` | zero-pad | `00003.14` |
| `{:+}` | sign | `+5` |
| `{:x}` `{:X}` `{:o}` `{:b}` `{:#x}` | radix | `ff`, `0xff` |
| `{:e}` | exponent | `1.5e3` |
| `{:width$.prec$}` | width/precision from variables | |

Macros: `format!` `print!` `println!` `eprint!` `eprintln!` `write!` `writeln!` `panic!` `assert!` `format_args!`.

### 15. Collections

```rust
// Vec
let mut v = vec![3, 1, 2];
v.push(4); v.pop(); v.insert(0, 9); v.remove(0); v.swap_remove(0);
v.sort(); v.sort_unstable(); v.sort_by(|a, b| b.cmp(a)); v.sort_by_key(|x| x.abs());
v.dedup(); v.retain(|x| *x > 1); v.truncate(2); v.clear();
v.contains(&3); v.binary_search(&3);   // sorted input → Ok(index) / Err(insert_at)
v.iter().max(); v.first(); v.last(); v.get(9);   // Options
v.extend_from_slice(&[7, 8]); v.drain(..2); v.split_off(1); v.reverse();
v.concat(); v.join(&0);               // on Vec<Vec<T>>

// HashMap / BTreeMap
let mut m = HashMap::new();
m.insert("a", 1);
m.get("a"); m.get_mut("a"); m.contains_key("a"); m.remove("a");
*m.entry("b").or_insert(0) += 1;
m.entry("c").or_insert_with(Vec::new).push(1);
m.entry("d").and_modify(|v| *v += 1).or_insert(1);
for (k, v) in &m {}
let mut keys: Vec<_> = m.keys().collect(); keys.sort();

// HashSet / BTreeSet
let mut a: HashSet<i32> = [1, 2].into();
a.insert(3); a.contains(&1);
a.union(&b); a.intersection(&b); a.difference(&b); a.symmetric_difference(&b);

// VecDeque / BinaryHeap
let mut q = VecDeque::new(); q.push_back(1); q.push_front(0); q.pop_front();
let mut h = BinaryHeap::new(); h.push(5); h.peek(); h.pop();    // max first
let mut min = BinaryHeap::new(); min.push(Reverse(5));          // min-heap
```

| Operation | `Vec` | `VecDeque` | `HashMap` | `BTreeMap` | `BinaryHeap` |
|---|---|---|---|---|---|
| index / get | O(1) | O(1) | O(1) avg | O(log n) | peek O(1) |
| push end | O(1)* | O(1)* | — | — | O(log n) |
| push front | O(n) | O(1)* | — | — | — |
| insert/remove middle | O(n) | O(n) | O(1) avg | O(log n) | pop O(log n) |
| ordered iteration | by index | by index | no | yes | no |

\* amortized.

### 16. I/O, files and processes

```rust
use std::fs;
use std::io::{self, BufRead, BufReader, BufWriter, Read, Write};
use std::path::{Path, PathBuf};

let text = fs::read_to_string("in.txt")?;
let bytes = fs::read("in.bin")?;
fs::write("out.txt", "contents")?;
fs::create_dir_all("a/b")?; fs::remove_file("x")?; fs::rename("a", "b")?; fs::copy("a", "b")?;
for entry in fs::read_dir(".")? { let entry = entry?; println!("{}", entry.path().display()); }
Path::new("dir/file.txt").extension();   // → Some("txt")
let p: PathBuf = ["dir", "file.txt"].iter().collect();
fs::metadata("x")?.len();

let file = fs::File::open("big.txt")?;
for line in BufReader::new(file).lines() { let line = line?; }

let mut out = BufWriter::new(fs::File::create("out.txt")?);
writeln!(out, "line {}", 1)?;          // flushes on drop; call out.flush()? to see errors

let mut input = String::new();
io::stdin().read_line(&mut input)?;
for line in io::stdin().lock().lines() {}
let stdout = io::stdout(); let mut lock = stdout.lock(); writeln!(lock, "fast")?;

let args: Vec<String> = std::env::args().collect();
let home = std::env::var("HOME")?;
std::process::exit(1);
let out = std::process::Command::new("ls").arg("-l").output()?;   // out.status, out.stdout
```

### 17. Time and randomness

```rust
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};
let start = Instant::now();
let elapsed = start.elapsed();             // Duration; monotonic, for measuring
std::thread::sleep(Duration::from_millis(50));
let secs = SystemTime::now().duration_since(UNIX_EPOCH)?.as_secs();   // wall clock
```

Dates and time zones: `chrono` or `jiff` crates. Random numbers: `rand` crate (`rand::random::<u8>()`, `rand::rng().random_range(1..=6)` with `use rand::RngExt;` in rand 0.10).

### 18. Concurrency

```rust
use std::sync::{Arc, Mutex, RwLock, mpsc, atomic::{AtomicUsize, Ordering}};
use std::thread;

let h = thread::spawn(move || work());     // needs 'static + Send
let result = h.join().unwrap();

thread::scope(|s| {                         // borrow local data safely
    s.spawn(|| println!("{}", local.len()));
});

let (tx, rx) = mpsc::channel();             // or mpsc::sync_channel(bound)
let tx2 = tx.clone();
thread::spawn(move || tx2.send(1).unwrap());
let v = rx.recv()?;                         // blocks; rx.try_recv(), rx.recv_timeout(d)

let counter = Arc::new(Mutex::new(0));
{ let mut g = counter.lock().unwrap(); *g += 1; }   // unlock at end of scope

let hits = AtomicUsize::new(0);
hits.fetch_add(1, Ordering::Relaxed);
```

| Marker | Meaning | Not implemented by |
|---|---|---|
| `Send` | can move to another thread | `Rc`, raw pointers, `MutexGuard` |
| `Sync` | `&T` can be shared between threads | `Rc`, `Cell`, `RefCell` |

Atomic orderings: `Relaxed` (counter only) · `Acquire`/`Release` (publish data) · `AcqRel` (read-modify-write) · `SeqCst` (global order; the safe default).

Data parallelism: `rayon` crate → `v.par_iter().map(f).sum()`.

### 19. Async

```rust
async fn fetch(url: &str) -> Result<String, Error> { /* ... */ }

#[tokio::main]
async fn main() {
    let a = fetch("x").await;                            // run and wait
    let (a, b) = tokio::join!(fetch("a"), fetch("b"));   // concurrently, wait for both
    let h = tokio::spawn(async move { 1 });              // background task ('static + Send)
    let v = h.await.unwrap();
    tokio::select! {                                     // first to finish wins
        r = fetch("a") => {},
        _ = tokio::time::sleep(Duration::from_secs(1)) => {},
    }
    let r = tokio::time::timeout(Duration::from_secs(2), fetch("c")).await;
    let blocking = tokio::task::spawn_blocking(|| heavy()).await;
}

trait Store { async fn get(&self, k: &str) -> Option<String>; }   // async fn in traits (1.75+)
```

| Concept | Meaning |
|---|---|
| `Future` | A value that may be ready later; `poll` returns `Ready(v)` or `Pending` |
| `.await` | Yield until the future is ready |
| Runtime | Executor + reactor that polls futures (Tokio, smol) |
| `Pin` | Guarantees a value won't move; needed for self-referential futures |
| Cancellation | Dropping a future cancels it at its last `.await` point |

**Gotcha:** holding a `std::sync::MutexGuard` across `.await` makes the future `!Send`; use `tokio::sync::Mutex` or drop the guard first.

## Part IV — Tooling

### 20. Cargo

```bash
cargo new app | cargo new --lib mylib     # new package
cargo init                                # in an existing folder
cargo build [--release]                   # target/debug or target/release
cargo run [--release] -- arg1 arg2        # args after --
cargo check                               # fast type-check
cargo test [name] [-- --nocapture]
cargo bench                               # benchmarks
cargo fmt | cargo clippy [-- -D warnings]
cargo doc --open
cargo add serde --features derive | cargo remove rand
cargo update | cargo tree | cargo tree -d   # dependency graph, duplicates
cargo install ripgrep                     # install a binary crate
cargo publish                             # to crates.io
rustup update | rustup target add wasm32-unknown-unknown | rustup component add rust-src
```

```toml
[package]
name = "app"
version = "0.1.0"
edition = "2024"
rust-version = "1.85"           # minimum supported Rust version

[dependencies]
serde = { version = "1", features = ["derive"] }
tokio = { version = "1", features = ["full"], optional = true }
local = { path = "../local" }

[dev-dependencies]
proptest = "1"

[features]
default = []
async = ["dep:tokio"]

[profile.release]
lto = true
codegen-units = 1
panic = "abort"

[workspace]
members = ["crates/*"]
```

Version requirements: `"1.2"` = `^1.2` → `>=1.2.0, <2.0.0`; `"~1.2"` → `<1.3.0`; `"=1.2.3"` exact.

### 21. Testing and docs

```rust
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn works() { assert_eq!(add(2, 2), 4); }
    #[test] #[should_panic(expected = "overflow")] fn panics() {}
    #[test] #[ignore] fn slow() {}                     // cargo test -- --ignored
    #[test] fn fallible() -> Result<(), String> { Ok(()) }
}
```

- `tests/*.rs`: integration tests (public API only).
- `///` examples in fenced code blocks run as doc tests.
- `assert!(cond, "msg {}", x)`, `assert_eq!`, `assert_ne!`, `debug_assert!` (debug builds only).
- Property testing: `proptest`; snapshots: `insta`; benchmarks: `criterion` or `divan`.

### 22. Attributes and macros

```rust
#[derive(Debug, Clone)]
#[allow(dead_code)] #[warn(missing_docs)] #[deny(unsafe_code)]
#[expect(unused_variables)]            // warns if the lint does NOT fire
#[must_use] fn compute() -> u32 { 1 }
#[inline] #[inline(always)] #[cold]
#[cfg(target_os = "linux")] #[cfg(feature = "async")] #[cfg_attr(test, derive(PartialEq))]
#[non_exhaustive] pub enum Error { /* ... */ }
#[repr(C)] #[repr(transparent)] #[repr(u8)]
#[deprecated(note = "use new_fn")]
#![forbid(unsafe_code)]                // inner attribute: applies to the enclosing crate/module

if cfg!(debug_assertions) { /* ... */ }
let path = env!("CARGO_MANIFEST_DIR");
let data = include_str!("data.txt");
todo!(); unimplemented!(); unreachable!();
dbg!(&value);                          // prints file:line and the value, returns it
```

Declarative macro:

```rust
macro_rules! square_all {
    ($($x:expr),* $(,)?) => { [$($x * $x),*] };
}
let a = square_all!(1, 2, 3);          // → [1, 4, 9]
```

Fragment specifiers: `expr ident ty pat path stmt block item literal tt lifetime meta vis`. Procedural macros (derive, attribute, function-like) live in a separate `proc-macro = true` crate, usually built with `syn` and `quote`.

### 23. Unsafe and FFI

```rust
let x = 5;
let p = &raw const x;                  // raw pointer without a reference (1.82+)
let v = unsafe { *p };                 // dereference: needs unsafe

unsafe fn dangerous() {}
unsafe { dangerous(); }

/// # Safety
/// `ptr` must be valid for `len` reads and properly aligned.
pub unsafe fn sum_raw(ptr: *const u32, len: usize) -> u32 {
    let slice = unsafe { std::slice::from_raw_parts(ptr, len) };   // 2024: unsafe ops need their own block
    slice.iter().sum()
}

unsafe extern "C" {                    // 2024 edition: extern blocks are `unsafe extern`
    fn abs(x: i32) -> i32;
    pub safe fn labs(x: i64) -> i64;   // items can be declared safe to call
}

#[unsafe(no_mangle)]                   // 2024: unsafe attribute syntax
pub extern "C" fn rust_add(a: i32, b: i32) -> i32 { a + b }
```

The five unsafe superpowers: dereference raw pointers · call `unsafe` functions · access or modify `static mut` · implement `unsafe` traits (`Send`, `Sync`) · access union fields.

Tools: `cargo miri test` (undefined-behaviour detector), `bindgen` (C headers → Rust), `cbindgen` (Rust → C headers), `cxx` (safe C++ interop).

## References

- [The Rust Programming Language](https://doc.rust-lang.org/book/)
- [Standard library docs](https://doc.rust-lang.org/std/)
- [Rust Reference](https://doc.rust-lang.org/reference/)
- [Cargo Book](https://doc.rust-lang.org/cargo/)
- [Rust API Guidelines](https://rust-lang.github.io/api-guidelines/)
- [Rust Edition Guide: 2024](https://doc.rust-lang.org/edition-guide/rust-2024/index.html)
- [Compiler error index](https://doc.rust-lang.org/error_codes/error-index.html)
