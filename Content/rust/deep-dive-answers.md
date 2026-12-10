# Rust Deep Dive — Model Answers

Answers to each lecture's questions. Each `##` heading names a lecture by its anchor; each `###` heading repeats the question heading in that lecture. The app shows these behind **Show Answers**.

## lecture-01

### Check your understanding

1. With the default layout, the compiler can reorder to `(u64, u8, u8)`: 8 + 1 + 1 = 10 bytes, rounded up to the alignment of 8, so **16** is likely. Nothing smaller than 16 is possible: the size must be a multiple of 8 and hold at least 10 bytes. In declaration order (as `repr(C)` would require) it would be 24. Only the minimum follows from the rules; the actual 16 is an observation about the current compiler.
2. `Box<String>` is a non-null pointer, so the all-zero bit pattern is a niche. `Option` uses null to represent `None`, so it needs no separate tag and is the same 8 bytes.
3. Use `repr(C)` whenever the layout must match something outside Rust's control: C structs passed over FFI, memory-mapped hardware registers, on-disk or wire formats read in place. `repr(transparent)` guarantees that a single-field wrapper (plus zero-sized fields) has exactly the same layout **and ABI** as that field, so a newtype like `struct Fd(i32)` can be passed where C expects an `int`.

### Discussion question

Fixing declaration order would make layout predictable and FFI-compatible by default, and some `unsafe` code simpler to reason about. Rust would lose automatic padding reduction (every struct would cost what its field order happens to cost, as in C, where programmers sort fields by hand), and the freedom for future optimisations such as field reordering for niche placement or randomised layout for testing (`-Zrandomize-layout`). Rust's choice is to optimise by default and make predictability opt-in with `repr(C)`, which keeps the cost in the few places that need it.

## lecture-02

### Check your understanding

1. Locals are dropped in reverse declaration order: `z`, then `y`, then `x`. A struct's own `Drop::drop` runs first (if it has one), then its fields are dropped in **declaration** order.
2. A drop flag is a hidden boolean that records at runtime whether a variable still owns its value. The compiler needs one when ownership depends on control flow, for example when a value is moved inside one branch of an `if` but not the other, so it can't know statically whether to drop it at the end of the scope.
3. `Drop::drop` takes `&mut self` and may use every field, so it must always run on a complete value. Moving a field out would leave a hole that `drop` would then read. Instead, use `std::mem::take`/`mem::replace` to swap the field for a placeholder, wrap the field in `Option` and `take()` it, or destructure the value in a method that consumes `self` (possible only through tricks such as `ManuallyDrop` for `Drop` types, so the first two options are the usual answer).

### Discussion question

Before Rust 1.0, it was discovered that `Rc` cycles and other safe code could already leak values, so "destructors always run" couldn't be guaranteed by the type system (the "leakpocalypse"). Rather than make safe code unable to create cycles, Rust declared leaking safe and made `mem::forget` a safe function. Consequence for API design: **safety must never depend on a destructor running**. Correctness may (a file is flushed, a lock released), but if forgetting a guard could cause undefined behaviour, the API is unsound. That's why `thread::scope` uses a closure that joins threads before returning instead of a guard object whose `Drop` joins them, and why `Vec::drain` sets the vector's length to a safe value before handing out the iterator.

## lecture-03

### Check your understanding

1. Because of **two-phase borrows**: the `&mut v` needed by `push` is first only *reserved* while the arguments are evaluated, during which shared reads like `v.len()` are allowed. It's *activated* only when `push` actually runs, after `v.len()` has finished.
2. Reborrowing creates a new reference `&mut *r` from an existing one, with a shorter lifetime. When you pass `r` to a function expecting `&mut i32`, the compiler inserts an implicit reborrow, so the callee gets a temporary borrow that ends when the call returns, and `r` itself (which is not `Copy`) isn't moved.
3. When you write `&mut p.0` and `&mut p.1` directly, the borrow checker sees two different **places** that don't overlap. A method signature like `fn first_mut(&mut self) -> &mut Vec<i32>` says only that it borrows all of `self`; the checker doesn't look inside function bodies, so two such calls conflict.

### Discussion question

A more precise checker (Polonius, or one that reasons inside function bodies) accepts more correct programs and removes workarounds. But precision has costs: rules that depend on whole-program reasoning are harder to predict, small changes to a function body could break callers (if signatures no longer fully describe borrows, they stop being a stable contract), and compile times grow. Rust's design keeps **function signatures as the boundary**: callers rely only on signatures, which keeps reasoning local and API changes explicit, while improving precision *within* function bodies over time (NLL, then Polonius).

## lecture-04

### Check your understanding

1. `&'a T` is covariant in `'a`, and `'static` outlives every `'a`, so `&'static str` is a subtype of `&'a str` and can be used wherever the shorter one is expected. Using a reference for less time than it's valid is always safe.
2. `Vec<T>`: covariant. `Cell<T>`: invariant (it allows writing a `T` through a shared reference). `fn(T)`: contravariant in `T`.
3. If `&mut T` were covariant in `T`, then `&mut &'static str` could be used as `&mut &'short str`. Through it you could store a reference to a short-lived `String` into a variable declared as `&'static str`:

   ```rust
   let mut forever: &'static str = "ok";
   {
       let local = String::from("temp");
       let slot: &mut &str = &mut forever;   // would be allowed with covariance
       *slot = &local;                       // stores a short-lived reference
   }
   println!("{forever}");                    // dangling: local was dropped
   ```

   Invariance forces the inner type to match exactly, so this is rejected.

### Discussion question

Arguments for explicit annotations: variance becomes part of the visible API contract, and an `unsafe` author can't change it accidentally by changing a private field. Arguments against: almost nobody needs to think about variance, inference from fields is almost always right, and annotations add noise to every generic type. Rust's compromise is inference plus `PhantomData` for the cases where the inferred variance is wrong, which concentrates the complexity in the small amount of `unsafe` code that needs it. A reasonable position is that explicit variance would mostly help library authors who need semver-stable guarantees, and could be an optional lint rather than required syntax.

## lecture-05

### Check your understanding

1. The concrete type's **size and alignment** (needed for `size_of_val`, `Box<dyn Trait>` deallocation and `Layout`), its **`drop_in_place` function** (to drop the value when the box or `Rc` is dropped), and then one function pointer per trait method, including supertrait methods.
2. `&Circle` is a thin pointer: the type is known statically. `&dyn Shape` must also carry the vtable pointer, because the concrete type is only known at runtime: two words, 16 bytes on 64-bit targets.
3. An enum is better when the set of types is closed and known to you (all variants in your crate), when you want to avoid a heap allocation per value, and when hot loops benefit from inlining through a `match`. `dyn Trait` is better when other crates or plugins must be able to add their own implementations, which an enum can't allow.

### Discussion question

Rust's explicit choice gives predictable performance and no hidden runtime: you can tell from the code whether a call is specialised. It costs ergonomic friction (choosing between generics and `dyn` up front, and changing an API when you change your mind) and can lead to over-generic code with long compile times. Runtime-chosen strategies (Swift's specialisation with a fallback to shared witness-table code, .NET's shared generics for reference types) keep APIs simpler but make performance harder to predict and need a richer runtime. For a large codebase, a common answer is: generics at the core for performance, `dyn` at module and plugin boundaries to cut compile time and keep APIs stable, enforced by review guidelines.

## lecture-06

### Check your understanding

1. Coherence guarantees that for any trait and type there is at most one impl, so a call always resolves the same way no matter which crates are linked. Without the orphan rule, two unrelated crates could both implement, say, `Display for Vec<u8>`, and a program depending on both would be ambiguous, or adding a dependency would silently change behaviour.
2. `Send` is an auto trait: the compiler checks each field. `Rc<Vec<u8>>` isn't `Send` because its reference count isn't atomic (std declares `impl !Send for Rc<T>`), so `Job` isn't `Send` either. Making it `Send` would require replacing `Rc` with `Arc`.
3. `PhantomData<T>` acts as if the type owns a `T`: it inherits `T`'s `Send`/`Sync`, is covariant, and tells the drop checker a `T` may be dropped. `PhantomData<fn() -> T>` acts as if the type *produces* a `T`: always `Send + Sync`, covariant, no ownership for drop checking. `PhantomData<*const T>` is neither `Send` nor `Sync` and is covariant: useful to opt a handle out of thread safety.

### Discussion question

Haskell allows orphan instances with warnings, and conflicts surface when modules are combined. Swift allows retroactive conformances and resolves conflicts in ways that can depend on link order (it recently added warnings for this). Rust prefers to forbid the possibility: no conflicts are ever possible, at the cost of newtype boilerplate or features like `serde`'s "remote derive". In practice the ecosystem mitigates it: popular trait crates (`serde`) are optional features of type crates, or vice versa. The restriction is worth it for a language that cares about large dependency graphs being stable, but it does push complexity to library authors, which is why relaxations (e.g. for binary crates) keep being discussed.

## lecture-07

### Check your understanding

1. An anonymous struct with one field per captured variable, here a reference (`&T`) to the variable, plus implementations of the closure traits it qualifies for (`Fn`, `FnMut`, `FnOnce`), where `call` runs the body using the stored reference.
2. It captures nothing, so its struct has no fields and occupies 0 bytes. A generic function taking `F: Fn() -> i32` is monomorphized for that unique closure type, so the call is a direct call that's inlined, and passing or storing the closure costs nothing, not even a pointer.
3. A slice iterator keeps a pointer to the current element and a pointer to the end; it stops when they meet, so every element it yields is in bounds by construction. Indexing `v[i]` must check `i < v.len()` on each access unless the optimiser proves it's redundant, which it often but not always can.

### Discussion question

Costs: stack traces through iterator chains show library frames (`Filter::next`, `Map::next`), stepping through them in a debugger is tedious, and long chains with complex closures can be harder to read than a loop with named variables and early `break`s. Benefits: each step states its intent (`filter`, `map`, `take_while`), there's no index bookkeeping, and bounds bugs disappear. A practical team rule: use chains for straightforward transformations of up to four or five steps; switch to a `for` loop when the body needs several statements, multiple outputs, complex early exits or error handling that `try_fold` would obscure; and name intermediate closures when they grow beyond one line.

## lecture-08

### Check your understanding

1. The compiler assumes data behind a live `&T` doesn't change, and uses that to optimise (caching loads in registers, reordering reads). Mutating it some other way makes those optimisations produce wrong results, which the language defines as undefined behaviour. `UnsafeCell` is the one type the compiler knows to treat differently: data inside it may change even while shared references to the cell exist.
2. It never gives out references to its contents (only copies in and out, or swaps), so no reference can observe a change; and it's `!Sync`, so only one thread can access it, which rules out data races.
3. `RefCell`'s borrow counter is a plain integer updated without atomic operations, so two threads borrowing at once could corrupt it and both get `&mut`. Across threads, use `Mutex<T>` or `RwLock<T>` (or atomics for single values), usually inside an `Arc`.

### Discussion question

Acceptable when borrows are short, local and obviously non-overlapping (e.g. a cache updated inside one method), when the alternative would be a large redesign, and when tests cover the code paths. It's risky when borrows are held across callbacks or re-entrant calls, because a panic then depends on the call graph. Designs that avoid it: pass `&mut` explicitly (context parameters), restructure ownership so one owner mutates and others hold IDs into an arena, use message passing, split data into independently borrowed parts, or use `Cell` for simple `Copy` state. When you do use `RefCell`, keep each borrow in the smallest scope and never hold one across a call into unknown code.

## lecture-09

### Check your understanding

1. The previous holder's writes happen before its `Release` store of `false` in `Guard::drop`. Our successful `compare_exchange` with `Acquire` reads that `false`, which creates a happens-before edge: everything before the release is visible after the acquire. So the plain writes are ordered by the atomic operations around them.
2. The lock gives `&mut T` (via `DerefMut`) to one thread at a time. Handing out exclusive access to a `T` from different threads in turn is equivalent to sending the `T` between them, so `T: Send` is what's required. `T: Sync` isn't needed because two threads never hold `&T` simultaneously. This mirrors `std::sync::Mutex`.
3. `Relaxed` is sufficient when the atomic value doesn't guard any other data: statistics counters, unique ID generators, a progress counter read only for display. Correct: `REQUESTS.fetch_add(1, Relaxed)`. Incorrect: setting a `ready` flag with `Relaxed` after writing a buffer, and having another thread read the flag with `Relaxed` and then read the buffer; it may see the flag set but stale buffer contents.

### Discussion question

Spinning wins only when the wait is shorter than the cost of sleeping and waking a thread (a syscall and a context switch, microseconds), the lock holder is guaranteed to be running on another core, and contention is low; typical in kernels with interrupts disabled. In user space, the OS can preempt the lock holder; spinners then burn their whole time slices while the holder can't run, and with more threads than cores, throughput can collapse and priority inversion can occur. Blocking (parking) lets the scheduler run the holder instead. That's why `std::sync::Mutex` spins briefly and then parks via futex, giving the best of both.

## lecture-10

### Check your understanding

1. An anonymous type, roughly an enum with one variant per suspension point (plus start and done states), that implements `Future`. Each variant holds the local variables and arguments that are still alive across that `.await`, plus the inner future being awaited. Locals not alive across any `.await` don't need to be stored.
2. It must arrange for the task to be woken when progress is possible: store `cx.waker().clone()` (or register it with a reactor, timer or channel) so that some event source calls `wake()` later. If it doesn't, nothing will poll the future again and the task hangs forever, silently.
3. An `async` state machine can contain references from one of its fields to another (a local borrowed across an `.await`). If the future were moved after polling started, those internal references would dangle. `Pin<&mut Self>` guarantees the future stays at the same address from its first poll until it's dropped, unless the type is `Unpin` (safe to move).

### Discussion question

Poll-based, lazy futures need no allocation per task and no built-in runtime, which makes async usable on microcontrollers (embassy) and in kernels, and lets futures be combined into one state machine without heap allocations. Cancellation is simple: drop the future. The costs: cancellation can happen at any `.await`, which makes "cancellation safety" a design concern; the language ships no runtime, so the ecosystem split into incompatible runtimes (Tokio, async-std, smol), and libraries often tie themselves to one; and concepts like `Pin` and `Send` futures leak into APIs. Eager, runtime-scheduled tasks (JavaScript promises, C# tasks) are simpler to use and have one runtime, but require a GC or allocation per task and can't run without that runtime.

## lecture-11

### Check your understanding

1. (1) `ptr` points to an allocation of `cap` slots of `T` (or is dangling when `cap == 0`); (2) the first `len` slots are initialised and the rest aren't; (3) `len <= cap`. `grow` temporarily breaks invariant 1 between reallocating and updating `ptr`/`cap`, and `pop` breaks invariant 2 between decrementing `len` and reading the slot. Both restore them before returning.
2. The slot is uninitialised. `*ptr = value` is an assignment, which first drops the old value at that location; dropping uninitialised memory is undefined behaviour (it might "free" a garbage pointer). `ptr::write` stores the new value without reading or dropping the old contents.
3. If `len` were decremented after the read and something in between panicked, the vector would still count the slot as initialised while the value has already been moved out, so `Drop` would drop it a second time: a double drop (UB). Decrementing first means the worst outcome of an interruption is a leak, which is safe.

### Discussion question

Invariants and `SAFETY` comments make the argument reviewable: each `unsafe` block should cite which invariant justifies it, and each method should show it restores them. Miri executes tests and detects UB on the paths the tests cover (out-of-bounds, use of uninitialised memory, aliasing violations), but only those paths. Fuzzing (cargo-fuzz) and property tests drive many more paths, ideally under Miri or sanitizers. Formal tools (Kani model checking, Verus, Prusti, Creusot) can prove properties for all inputs within bounds, at higher effort. None proves the *specification* is right. A convincing case combines a small, documented `unsafe` surface, tests under Miri, fuzzing for complex logic, and a reviewer walking through each `unsafe` block against the stated invariants.

## lecture-12

### Check your understanding

1. Rust's global allocator and C's `malloc`/`free` may be different allocators with different bookkeeping, so freeing memory with the wrong one is undefined behaviour. `counter_new` allocates with `Box::new` and hands out a raw pointer; `counter_free` is the only way back and calls `Box::from_raw`, so Rust's allocator frees what Rust's allocator allocated. C code is documented never to call `free()` on it.
2. Since Rust 1.81, a panic that tries to unwind out of an `extern "C"` function aborts the process (unwinding into C frames is undefined behaviour). To report errors, catch panics inside the function with `std::panic::catch_unwind` and convert them, along with ordinary `Result` errors, into return codes, a null pointer, or an out-parameter error object the C side can inspect. (`extern "C-unwind"` exists for cases where unwinding across the boundary is intended.)
3. `CString::new("x").unwrap()` creates a temporary that's dropped at the end of the full expression or statement. `as_ptr()` only borrows it, so if the pointer is stored and used later, or the temporary is dropped before C finishes with it, C reads freed memory. Bind the `CString` to a variable that outlives every use of the pointer.

### Discussion question

Keep the trusted surface small and mechanical: generate declarations with `bindgen`/`cbindgen` (or `cxx`/UniFFI/swift-bridge for C++ and Swift) instead of handwriting them; put all `extern` functions in one thin `ffi` module that only converts types, catches panics and checks null pointers; build a safe, idiomatic Rust API on top and keep all business logic there; use opaque handles with explicit create/free functions rather than exposing struct layouts; and document ownership for every pointer. Then test the boundary from the foreign side, run sanitizers, and review the `ffi` module with extra care, since it is the only place the compiler can't help.

## lecture-13

### Check your understanding

1. Debug builds have no optimisation and add checks (overflow checks, debug assertions), so they can be 10–50× slower, and the slow parts differ from release builds; profiling them points at the wrong code. `debug = true` in the release profile only adds debug symbols so profilers can map samples to source lines; the optimised machine code is unchanged (the binary gets bigger).
2. Examples: `to_string()`/`to_owned()`/`clone()` to satisfy the borrow checker (borrow instead, or use `Cow`); `format!` in loops (use `write!` into a reused buffer or straight into a `BufWriter`); `Vec`s and `String`s created per iteration (hoist them and `clear()` to keep capacity); `collect()` between iterator steps (keep one chain); growing collections one element at a time without `with_capacity`; `Box<dyn Trait>` per item (use generics or an enum).
3. It hides the value from the optimiser, so the compiler can't constant-fold the computation from known inputs or delete a computation whose result is unused. Without it, a micro-benchmark may end up measuring an empty loop.

### Discussion question

A common position: write the simple, idiomatic version first; optimise only code that a profile shows is hot, and keep that code well commented and tested. Express requirements as numbers tied to user-visible outcomes (p99 latency, throughput, memory per connection, startup time), not as code style rules. Enforce them with benchmarks in CI compared against a baseline (with noise thresholds, ideally on dedicated hardware), allocation-count tests for hot paths, and periodic profiling reviews of production traces. Agree on a few cheap defaults everyone follows (borrow parameters, buffered I/O, `with_capacity` when the size is known) so that "simple" code is already reasonably efficient.
