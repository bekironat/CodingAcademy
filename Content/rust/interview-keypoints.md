# Rust Interview Guide — Key points

What a good answer to each interview question says. The app checks typed and spoken mock-interview answers against these points on the device. Each point reads `- must: point | phrases` or `- bonus: point | phrases`; any phrase (in any word form) counts as making the point. See docs/content-spec/SPEC.md §7.7.

## 1. Ownership and moves

### What is ownership in Rust, and what problem does it solve?

- must: Every value has exactly one owner | one owner; single owner; owner
- must: The value is dropped when its owner goes out of scope | out of scope; dropped; drop
- must: Memory is managed without a garbage collector | garbage collector; no gc; without gc; deterministic
- must: Prevents double frees and use after move or free | double free; use after free; use after move; dangling
- bonus: Applies to any resource through Drop (RAII) | raii; files; locks; sockets

### What's the difference between a move, a copy and a clone?

- must: A move transfers ownership and the source can no longer be used | transfers ownership; source unusable; can't use; moved from
- must: A copy is an implicit bitwise copy for Copy types, and the source stays usable | implicit; copy trait; integers; source still usable
- must: A clone is an explicit, possibly deep and expensive duplicate | explicit; deep copy; expensive; clone method
- bonus: A move is a shallow bitwise copy of the bytes, no heap data copied | shallow; bitwise; memcpy; pointer length capacity

### Why can't a type be both `Copy` and implement `Drop`?

- must: Drop means cleanup must happen exactly once | exactly once; once; cleanup
- must: Implicit copies would each run drop and cause double frees | double free; each copy; run drop twice
- bonus: The compiler rejects it with error E0184 | e0184; compiler rejects; not allowed

### What does this print, and why?

- must: It doesn't compile | doesn't compile; does not compile; compile error; won't compile
- must: The vector was moved into w, so v is used after a move | moved; use after move; borrow of moved value; e0382
- bonus: Fix by borrowing, cloning or using w | borrow; clone; use w

## 2. Borrowing and references

### State the borrowing rules.

- must: Any number of shared references, or exactly one mutable reference, at a time | many shared; one mutable; either; aliasing xor mutation
- must: References must always be valid and never outlive the value | always valid; outlive; dangling
- bonus: Shared references give read-only access | read only; immutable

### Give a concrete bug the borrow checker prevents.

- must: Names a real bug such as iterator invalidation, a dangling reference or a data race | iterator invalidation; dangling; data race; use after free
- must: Explains how a mutation or reallocation invalidates an existing reference | push; reallocate; invalidate; while borrowed
- bonus: Mentions the compile error that results | compile error; e0502; cannot borrow

### What are non-lexical lifetimes (NLL)?

- must: A borrow lasts until its last use, not until the end of the scope | last use; end of scope; lexical scope
- must: So more correct programs compile | more programs; accepts; less strict
- bonus: Arrived with the 2018 edition / MIR borrow checker | 2018; mir

### `&String` versus `&str` as a parameter: which and why?

- must: Prefer &str | prefer str; use str; &str
- must: A &str accepts more inputs: string literals, slices and Strings through deref coercion | literals; slices; deref coercion; more flexible
- bonus: &String adds an extra indirection and says nothing more | indirection; double pointer

## 3. Lifetimes

### What is a lifetime annotation, and does it change how long a value lives?

- must: It names how references relate so the compiler can check them | relationship; relate; describe; constraint
- must: It does not change how long a value lives | does not change; doesn't change; descriptive; no effect

### Explain lifetime elision.

- must: Rules let the compiler infer lifetimes in common function signatures | infer; rules; omitted; elided
- must: Each input reference gets its own lifetime | each input; own lifetime; each parameter
- must: With one input lifetime, or a &self, the output gets that lifetime | one input; self; output lifetime
- bonus: Otherwise you must annotate | annotate; explicit

### What does `T: 'static` mean? Does it mean "lives forever"?

- must: T holds no non-static borrows, so it can live as long as needed | no borrows; no references; owned; can live
- must: It does not mean the value lives forever | not forever; doesn't live forever; can be dropped
- bonus: Owned types like String satisfy it | string; owned type

### Why doesn't this compile, and how do you fix it?

- must: The shared borrow from map.get stays alive across the match because it may be returned | conditional return; borrow alive; returned borrow; whole match
- must: The None arm then needs a mutable borrow while the shared one is still alive | mutable borrow; insert; e0502; both borrows
- must: Fix it with the entry API | entry; or_default; or_insert
- bonus: Polonius accepts it | polonius
- bonus: Or check contains_key first at the cost of a second lookup | contains_key; second lookup

## 4. Strings

### What's the difference between `String`, `&str`, `&'static str` and `Box<str>`?

- must: String is an owned, growable UTF-8 buffer on the heap | owned; growable; heap; buffer
- must: &str is a borrowed slice of UTF-8 | borrowed; slice; view
- must: &'static str lives for the whole program, like string literals | literal; static; whole program; binary
- bonus: Box<str> is owned but fixed size, without capacity | fixed size; no capacity; boxed

### Why can't you index a `String` with `s[0]`?

- must: Strings are UTF-8, so a character can take several bytes | utf8; utf 8; several bytes; multi byte; variable width
- must: Indexing by position would be ambiguous or O(n) | ambiguous; byte or char; o(n); linear
- bonus: Use chars(), bytes() or slicing on char boundaries | chars; bytes; char boundary; slicing

### What does `"héllo".len()` return?

- must: 6 | 6; six
- must: len counts bytes, and é takes two bytes in UTF-8 | bytes; two bytes; utf8; utf 8
- bonus: chars().count() gives 5 | chars count; five

## 5. Structs, enums and pattern matching

### Why are Rust enums more powerful than C enums?

- must: Each variant can carry its own data | carry data; hold data; payload; associated data
- must: Matching is exhaustive, so the compiler checks every case | exhaustive; every case; all cases
- bonus: They are algebraic data types or tagged unions, like Option and Result | algebraic; tagged union; sum type; option; result

### What is `#[non_exhaustive]` for?

- must: Lets a library add variants or fields later without a breaking change | add variants; add fields; breaking change; semver; future
- must: Users must add a wildcard arm and can't build the struct directly | wildcard; underscore arm; catch all; can't construct

### How do you match on a `String` field against string literals?

- must: Match on a &str with as_str() or as_ref() | as_str; as str; as_ref; deref
- bonus: Because a String can't be compared with a literal pattern directly | literal pattern; can't match string

## 6. Error handling

### When do you use `panic!` versus returning `Result`?

- must: Result for errors the caller can expect and handle | expected; recoverable; caller can handle; result
- must: panic for bugs and broken invariants that should never happen | bug; invariant; unrecoverable; never happen
- bonus: Tests, examples and prototypes may unwrap | unwrap; tests; prototype

### What does the `?` operator actually do?

- must: On Err it returns early from the function | return early; early return; returns the error
- must: It converts the error with From | from; into; convert
- must: On Ok it unwraps the value | unwrap; ok value
- bonus: Also works with Option | option; none

### `thiserror` versus `anyhow`: which, when?

- must: thiserror derives typed error enums for libraries | library; typed; derive; enum
- must: anyhow gives one easy error type for applications | application; binary; easy; one type
- bonus: anyhow adds context to errors | context

### What is `Box<dyn Error + Send + Sync + 'static>` and why those bounds?

- must: A boxed trait object that can hold any error type | trait object; any error; boxed; type erased
- must: Send and Sync let it cross threads | threads; send sync; thread safe
- must: 'static means it holds no borrowed data | static; no borrows; owned
- bonus: Needed for downcasting and async tasks | downcast; spawn; async

## 7. Closures

### What are `Fn`, `FnMut` and `FnOnce`?

- must: FnOnce can be called once and may consume what it captured | once; consume; takes ownership
- must: FnMut mutates its captures and can be called many times | mutates; mutable; many times
- must: Fn only reads its captures | only reads; shared; immutable
- bonus: Every Fn is FnMut and every FnMut is FnOnce | supertrait; hierarchy; every fn

### What does `move` do on a closure? Does a `move` closure always implement only `FnOnce`?

- must: move makes the closure take ownership of what it captures | ownership; take ownership; moves captures
- must: No, the traits depend on what the body does with the captures, not on move | no; depends on body; body; not on move
- bonus: Used for threads and async tasks that outlive the scope | thread; spawn; outlive

### How do you return a closure from a function?

- must: Return impl Fn | impl fn; impl trait
- must: Or a Box<dyn Fn> when the concrete types differ | box dyn; trait object; different closures
- bonus: Usually with a move closure | move

## 8. Iterators

### What's the difference between `iter()`, `iter_mut()` and `into_iter()`?

- must: iter yields shared references | shared reference; &t; borrow
- must: iter_mut yields mutable references | mutable reference; &mut
- must: into_iter takes ownership and yields values | ownership; owned values; consumes
- bonus: for loops call into_iter, and on &v it yields references | for loop; intoiterator

### Why are iterator adapters lazy, and what are the consequences?

- must: Adapters build a pipeline and nothing runs until something consumes it | consume; collect; nothing happens; until
- must: An unconsumed chain does nothing, and the compiler warns | unused; does nothing; must_use; warning
- bonus: Lets chains fuse into one pass with no intermediate collections | one pass; no intermediate; fuse; efficient

### Are iterator chains slower than hand-written loops?

- must: Usually no, they compile to the same code | no; same speed; same code; as fast
- must: Because of inlining and monomorphization | inline; monomorphization
- bonus: They can be faster by removing bounds checks | bounds check; faster

### Implement an iterator over the Fibonacci numbers.

- must: A struct holds the current and next values | struct; state; current; next
- must: Implement Iterator with type Item and fn next | impl iterator; type item; fn next
- bonus: Handles overflow with checked_add or ends the iterator | overflow; checked_add
- bonus: Mentions std::iter::successors or from_fn | successors; from_fn

## 9. Traits basics

### What is a trait, and how is it different from an interface?

- must: A trait defines shared behaviour that types implement | shared behaviour; behavior; methods; implement
- must: Traits can be implemented for existing types, including ones you don't own | existing types; foreign types; implement for
- bonus: Default methods, associated types and static or dynamic dispatch | default method; associated type; static dispatch; generic

### What is the orphan rule, and how do you work around it?

- must: You can implement a trait for a type only if the trait or the type is local to your crate | local; your crate; trait or type
- must: Work around it with a newtype wrapper | newtype; wrapper
- bonus: It keeps implementations coherent so two crates can't conflict | coherence; conflict

### What are blanket implementations? Give a standard-library example.

- must: An implementation for every type that meets a bound | every type; all types; impl<t>; bound
- must: Names a std example such as ToString for Display or Into from From | tostring; display; into; from
- bonus: Can't be overridden for a specific type | overlap; specialization

## 10. Static vs dynamic dispatch

### Compare `impl Trait` / generics with `dyn Trait`.

- must: Generics are monomorphized: static dispatch, inlining, bigger binaries | monomorphization; static dispatch; inline; code bloat
- must: dyn Trait uses a vtable: dynamic dispatch, one copy of the code | vtable; dynamic dispatch; runtime
- must: dyn allows mixed types in one collection | heterogeneous; mixed types; collection; vec box dyn
- bonus: dyn needs a pointer like Box or & | box; pointer; fat pointer

### What is a fat pointer?

- must: A pointer that carries extra data, two words wide | two words; extra data; double width
- must: Slices carry a length and trait objects carry a vtable pointer | length; vtable

### What makes a trait dyn-compatible (object-safe)?

- must: Methods must not be generic | generic method; type parameters
- must: Methods can't return Self or use Self by value | return self; self by value
- must: The trait can't require Sized | sized
- bonus: Use where Self: Sized to exclude a method | where self sized

## 11. Generics and associated types

### Associated type versus generic parameter: when to use which?

- must: Associated type when each type implements the trait once, with one output | one implementation; once; single
- must: Generic parameter when a type can implement the trait many times for different types | many implementations; several; from<t>
- bonus: Iterator::Item versus From<T> | iterator; item; from

### What is monomorphization, and what are its costs?

- must: The compiler makes a separate copy of generic code for each concrete type | copy; each type; separate; specialized
- must: Costs: bigger binaries and longer compile times | binary size; code bloat; compile time
- bonus: Benefit: static dispatch and inlining | static dispatch; inlining; fast

### What are const generics? Give a use case.

- must: Generics over constant values such as array lengths | constant values; const n; array length
- must: Gives a real use case such as fixed-size arrays, matrices or buffers | array; matrix; buffer; fixed size

### What are GATs?

- must: Generic associated types: associated types with their own generic or lifetime parameters | generic associated type; own parameters; lifetime parameter
- must: Example: a lending iterator that returns items borrowing from itself | lending iterator; borrow from self; streaming iterator
- bonus: Stable since Rust 1.65 | 1.65

## 12. Important standard traits

### `Clone` vs `Copy`, `PartialEq` vs `Eq`, `PartialOrd` vs `Ord`?

- must: Copy is an implicit bitwise copy, Clone is explicit and may be deep | implicit; explicit; bitwise
- must: Eq adds that equality is reflexive, which floats break with NaN | reflexive; nan; float; total equality
- must: Ord is a total order, PartialOrd allows incomparable values | total order; incomparable; partial
- bonus: Ord is needed for sort and BTreeMap keys, Eq and Hash for HashMap keys | sort; btreemap; hashmap; hash

### `From`/`Into`, `AsRef`, `Borrow`: when do you implement each?

- must: From for value conversions, which gives Into for free | conversion; into for free; implement from
- must: AsRef for cheap reference conversions in generic parameters | cheap; reference conversion; generic parameter
- must: Borrow when the borrowed form keeps the same Eq, Hash and Ord, as for map lookups | hash; eq; same; map lookup; hashmap key

### What does `Deref` do, and why is "Deref polymorphism" an anti-pattern?

- must: Deref lets * and method calls reach the inner value, with auto-deref coercion | coercion; auto deref; inner value; smart pointer
- must: Using it to fake inheritance is confusing and surprising | inheritance; confusing; surprising; fake
- bonus: Meant for smart pointers and wrappers | smart pointer; wrapper

### What does `Sized` mean, and what is `?Sized`?

- must: Sized means the size is known at compile time | known size; compile time
- must: Generics are Sized by default; ?Sized relaxes that | default; implicit; relax; opt out
- bonus: str, [T] and dyn Trait are unsized and used behind pointers | str; slice; dyn; unsized

## 13. Smart pointers

### When would you use `Box`, `Rc`, `Arc`?

- must: Box for one owner on the heap, recursive types and trait objects | heap; recursive; trait object; single owner
- must: Rc for shared ownership on one thread | shared ownership; reference count; single thread
- must: Arc for shared ownership across threads | threads; atomic; thread safe

### What is interior mutability? Compare `Cell`, `RefCell`, `Mutex`.

- must: Mutating through a shared reference | shared reference; &self; through &
- must: Cell copies values in and out with no borrowing | cell; copy; get set
- must: RefCell checks borrows at run time and panics on a violation | runtime; run time; panic; borrow_mut
- must: Mutex is the thread-safe version that locks | thread; lock; thread safe

### How do you create a memory leak in safe Rust?

- must: Rc or Arc reference cycles | cycle; reference cycle
- must: Or mem::forget or Box::leak | forget; leak
- bonus: Leaks are memory safe, so they are allowed in safe code | memory safe; safe; allowed; weak

## 14. Cow and borrowing APIs

### What is `Cow` and when is it useful?

- must: Clone on write: holds either borrowed or owned data | clone on write; borrowed or owned; either
- must: Useful when you usually return the input unchanged and only sometimes need to allocate | sometimes allocate; avoid allocation; unchanged; only when needed
- bonus: Example: escaping or normalising a string | escape; normalize

### How would you design a function that accepts both `String` and `&str` efficiently?

- must: Take &str when you only read | &str; read only; borrow
- must: Take impl Into<String> when you need to own it | into string; impl into
- bonus: Or AsRef<str> or Cow | asref; cow

## 15. Macros

### Declarative versus procedural macros?

- must: Declarative macros (macro_rules!) match patterns on tokens | macro_rules; pattern; match
- must: Procedural macros are Rust functions that transform token streams | token stream; function; proc macro
- must: Procedural macros are derive, attribute or function-like | derive; attribute; function like
- bonus: Proc macros need their own crate and slow compiles | separate crate; compile time

### Why is `println!` a macro and not a function?

- must: It takes a variable number of arguments | variable number; variadic; any number
- must: The format string is checked at compile time | compile time; checked; format string
- bonus: It can capture variables by name in the string | inline; capture; named

## 16. Stack, heap and layout

### Where do Rust values live: stack or heap?

- must: On the stack by default | stack; default
- must: On the heap only through types like Box, Vec and String | heap; box; vec; string; allocate
- bonus: Statics live in the binary's data | static; data segment

### What is the niche optimisation? Why is `Option<&T>` the same size as `&T`?

- must: Unused bit patterns store the enum tag | unused bit; invalid value; niche; tag
- must: A reference can never be null, so None is stored as null | null; never null; non null
- bonus: Also NonZero types and Box | nonzero; box

### What does `#[repr(C)]` do, and when do you need it?

- must: Lays the type out like C, with fields in order | c layout; field order; in order; predictable
- must: Needed for FFI and when the layout must be stable | ffi; c code; interop; stable layout
- bonus: Default repr(Rust) may reorder fields | reorder

## 17. Performance

### Name common performance pitfalls in Rust code.

- must: Unneeded clones and allocations | clone; allocation; allocate
- must: Measuring debug builds instead of release | debug build; release
- must: Names at least one more, such as unbuffered I/O, many small Strings or locking contention | buffered; bufwriter; lock; string; collect
- bonus: Profile before optimising | profile; benchmark; criterion

### What does "zero-cost abstraction" mean in Rust?

- must: You pay nothing at run time for using the abstraction | no runtime cost; pay nothing; zero overhead
- must: The result is as good as hand-written code | hand written; as fast; same as
- bonus: Iterators and generics are examples | iterator; generics; monomorphization

### How do you reduce binary size or compile times?

- must: Binary size: opt-level z, LTO, strip symbols, panic abort | opt level; lto; strip; panic abort
- must: Compile time: fewer dependencies and generics, split crates, incremental or faster linker | dependencies; split crates; linker; incremental
- bonus: Use cargo bloat or timings to measure | cargo bloat; timings

## 18. Unsafe Rust

### What does `unsafe` allow, and what doesn't it turn off?

- must: It allows raw pointer dereferences, calling unsafe functions and accessing mutable statics | raw pointer; unsafe function; mutable static; union
- must: It doesn't turn off the borrow checker or type checking | borrow checker; not turn off; still checked
- bonus: You take on the job of upholding the invariants | invariant; responsibility

### What is undefined behaviour in Rust? Give examples.

- must: Code the compiler assumes never happens, so anything can result | assume; anything; no guarantees
- must: Gives examples such as data races, dangling or misaligned pointers, invalid values or aliased &mut | data race; dangling; aliasing; invalid value; misaligned
- bonus: Miri detects it | miri

### What does "a safe abstraction over unsafe code" mean?

- must: Unsafe code wrapped in a safe API | safe api; wrap; encapsulate
- must: No use of the safe API can cause undefined behaviour | no undefined behaviour; can't cause; sound
- bonus: Vec and Mutex are examples | vec; mutex

### What changed about `unsafe` in the 2024 edition?

- must: extern blocks must be written unsafe extern | unsafe extern
- must: Unsafe operations inside unsafe fn need their own unsafe block | unsafe block; unsafe_op_in_unsafe_fn
- bonus: Some attributes like no_mangle must be marked unsafe | no_mangle; unsafe attribute
- bonus: References to static mut are denied | static mut

## 19. Drop, RAII and resource management

### In what order are values dropped?

- must: Local variables drop in reverse order of declaration | reverse order; last declared first
- must: Struct fields drop in declaration order | declaration order; fields in order
- bonus: Temporaries drop at the end of the statement | temporary; end of statement

### Why might `let _ = lock.lock().unwrap();` be a bug?

- must: Binding to underscore drops the guard immediately | dropped immediately; immediately; underscore
- must: So the lock is released right away and doesn't protect what follows | released; not held; unlocked
- bonus: Use a named binding like _guard | _guard; named

### What is `mem::take`/`mem::replace` for?

- must: Moving a value out of a mutable reference by putting another in its place | out of a mutable reference; &mut; leave
- must: take leaves Default, replace leaves the value you give | default; replacement; value you give
- bonus: Common in state machines and with Option | state machine; option

## 20. Collections in depth

### How does `Vec` grow, and what does `capacity` mean?

- must: Capacity is the allocated room, length is what is used | allocated; room; length
- must: When full it reallocates, roughly doubling | double; reallocate; grows
- bonus: Push is amortised O(1); use with_capacity or reserve | amortized; with_capacity; reserve

### `HashMap` vs `BTreeMap`?

- must: HashMap is unordered with average O(1) lookups | unordered; o(1); constant; hash
- must: BTreeMap keeps keys sorted, with O(log n) and range queries | sorted; ordered; log n; range
- bonus: HashMap's default hasher resists HashDoS | hashdos; siphash; default hasher

## 21. Threads, Send and Sync

### Explain `Send` and `Sync`.

- must: Send means the value can be moved to another thread | moved to another thread; transfer; send
- must: Sync means a shared reference can be used from several threads | shared reference; &t; several threads; share
- must: Both are auto traits checked by the compiler | auto trait; automatic; compiler
- bonus: Rc is neither, Arc is both when T allows | rc; arc

### Does Rust prevent all concurrency bugs?

- must: No | no; not all
- must: It prevents data races | data race
- must: It does not prevent deadlocks or logic race conditions | deadlock; race condition; logic

### `std::thread::scope`: what problem does it solve?

- must: Scoped threads can borrow local data | borrow; local data; stack data
- must: Because all threads are joined before the scope ends | joined; before scope ends; guaranteed
- bonus: No need for Arc or 'static | arc; static

### `Mutex` poisoning: what is it?

- must: A Mutex is poisoned when a thread panics while holding the lock | panic; holding the lock
- must: lock then returns an error, because the data may be inconsistent | error; inconsistent; poisonerror
- bonus: You can recover with into_inner | into_inner; recover

## 22. Atomics and memory ordering

### When would you use atomics instead of a `Mutex`?

- must: For a single simple value like a counter or a flag | counter; flag; single value
- must: They avoid locking and blocking | lock free; no lock; no blocking; faster
- bonus: Complex invariants across several values still need a Mutex | several values; invariant

### Explain `Relaxed`, `Acquire`/`Release` and `SeqCst`.

- must: Relaxed only makes the single operation atomic, with no ordering | no ordering; only atomic; counter
- must: Release on a store pairs with Acquire on a load to make earlier writes visible | release; acquire; visible; happens before
- must: SeqCst adds one total order of all SeqCst operations | total order; sequentially consistent; strongest
- bonus: Use the weakest ordering that is correct | weakest; default

## 23. Async fundamentals

### What is a `Future`, and how does `async`/`.await` work?

- must: A Future is a value that will be ready later and is polled | poll; ready later; pending
- must: async fn compiles to a state machine | state machine
- must: .await yields until the future is ready, and a waker wakes the task | yield; waker; wake
- bonus: Futures are lazy and do nothing until polled | lazy; until polled

### Why does Rust need an external runtime like Tokio?

- must: The language only defines futures, not an executor | executor; no runtime; not built in
- must: The runtime polls tasks and does I/O and timers | poll; io; timers; reactor
- bonus: So you can choose a runtime for your target, such as embedded | choose; embedded; small

### What is `Pin` and why do futures need it?

- must: Pin guarantees a value won't move in memory | won't move; not move; fixed address
- must: Futures can borrow from themselves, so moving them would break those references | self referential; self reference; borrow from themselves
- bonus: Unpin types can move freely | unpin

### What happens if you call blocking code inside an async task?

- must: It blocks the worker thread, so other tasks stall | blocks the thread; stall; starve; other tasks
- must: Use spawn_blocking or an async version | spawn_blocking; async version
- bonus: Example: std::thread::sleep instead of tokio::time::sleep | thread sleep; tokio sleep

## 24. Async in practice

### `tokio::join!`, `tokio::spawn`, `select!`: what's the difference?

- must: join! runs futures concurrently in the same task and waits for all | waits for all; same task; concurrently
- must: spawn starts an independent task that can run in parallel | independent task; parallel; joinhandle
- must: select! waits for the first one to finish and cancels the rest | first; cancels; drops the others

### What does cancellation mean in async Rust, and what is "cancellation safety"?

- must: Dropping a future cancels it at its current await point | drop; dropped; await point
- must: Cancellation-safe means no data is lost if it is dropped mid-way | lost; mid way; select
- bonus: Matters in select! loops | select

### Why can't you hold a `std::sync::MutexGuard` across an `.await` in a spawned task?

- must: MutexGuard is not Send | not send
- must: spawned futures must be Send because they can move between threads | send; move between threads; work stealing
- bonus: Drop the guard before await or use tokio::sync::Mutex | drop the guard; tokio mutex; scope

### Can traits have `async fn` methods?

- must: Yes, since Rust 1.75 | yes; 1.75
- must: But you can't use them as dyn Trait or require Send on the futures easily | dyn; send; trait object
- bonus: The async-trait crate boxes the futures | async trait; box

## 25. Channels and patterns

### Which channel types exist, and how do you choose?

- must: mpsc for many producers and one consumer | mpsc; many producers
- must: oneshot for a single reply | oneshot; single value; reply
- must: broadcast for every receiver getting each message, and watch for the latest value | broadcast; watch; latest value
- bonus: Bounded channels give backpressure | bounded; backpressure

### How do you implement graceful shutdown of worker tasks?

- must: Send a shutdown signal, like a cancellation token or a channel | cancellation token; signal; broadcast; watch
- must: Workers select on the signal and finish their current work | select; finish; current work
- must: Then wait for them all to finish | join; wait; joinset
- bonus: Dropping the sender closes the channel | drop the sender; closed

## 26. Cargo and crates

### What is the difference between a package, a crate and a module?

- must: A crate is one compilation unit, a library or a binary | compilation unit; library; binary
- must: A package is a Cargo.toml with one or more crates | cargo toml; one or more crates
- must: A module organises code inside a crate | inside a crate; organize; mod
- bonus: A workspace groups several packages | workspace

### What are Cargo features, and what is the main rule for designing them?

- must: Features are optional parts and dependencies that you turn on at compile time | optional; conditional compilation; cfg
- must: Features must be additive | additive
- bonus: Cargo unifies features across the dependency graph | unify; union

### What are editions, and can crates on different editions work together?

- must: Editions are opt-in language changes, chosen per crate | opt in; per crate; 2018; 2021; 2024
- must: Yes, crates on different editions work together | yes; work together; interoperate
- bonus: cargo fix --edition migrates code | cargo fix

## 27. Testing and tooling

### How do you structure tests in a Rust project?

- must: Unit tests in a #[cfg(test)] module in the same file | cfg test; same file; unit test
- must: Integration tests in the tests directory | tests directory; tests folder; integration
- bonus: Doc tests in documentation comments | doc test; doctest

### What is Clippy, and name a few lints it catches.

- must: Clippy is Rust's linter | linter; lints
- must: Names a few real lints, such as needless clone, redundant closure or a manual loop | needless; redundant; manual; unwrap; clone
- bonus: Run it in CI with -D warnings | ci; deny warnings

## 28. API and program design

### What makes a good Rust API?

- must: It is hard to misuse, using types to encode rules | hard to misuse; types; newtype; typestate
- must: It follows conventions: standard traits, naming, returning Result | conventions; standard traits; result; naming
- bonus: Accepts generic inputs like AsRef and documents with examples | asref; documentation; examples

### What is the typestate pattern?

- must: The state is part of the type, so invalid transitions don't compile | type; invalid; compile time; state
- must: Methods consume self and return the next state's type | consume self; next state; transition
- bonus: Uses PhantomData or generic marker types | phantomdata; marker

### How do you handle a "graph with cycles" or "doubly linked list" in Rust?

- must: Use indices into a Vec, or an arena | indices; arena; vec; index
- must: Or Rc with RefCell, with Weak for back links | rc; refcell; weak
- bonus: Or unsafe code, or a crate like petgraph | unsafe; petgraph

## 29. Coding round: classic problems

### Reverse the words in a sentence.

- must: Split on whitespace, reverse and join | split_whitespace; split; reverse; rev; join
- bonus: Mentions UTF-8 and allocation | utf8; allocate

### Two-sum: return indices of two numbers adding to a target.

- must: Use a HashMap from value to index | hashmap; map; index
- must: For each number, look up target minus the number | target minus; complement; difference
- bonus: O(n) time | o(n); linear; one pass

### Check whether brackets are balanced.

- must: Use a stack | stack; vec; push pop
- must: Push opening brackets and pop to match closing ones | push; pop; matching; closing
- must: Balanced only if the stack is empty at the end | empty at the end; empty

### Find the k most frequent words.

- must: Count words with a HashMap | hashmap; count; entry
- must: Sort by count or use a heap to pick the top k | sort; heap; binaryheap; top k
- bonus: Break ties by word | tie; alphabetical

## 30. Coding round: Rust-specific tasks

### Implement a thread-safe counter shared by 10 threads.

- must: Share it with Arc | arc
- must: Protect it with a Mutex or use an AtomicUsize | mutex; atomic; atomicusize; fetch_add
- must: Join all threads before reading | join; scope; wait
- bonus: thread::scope avoids Arc | scope

### Write a generic function that returns the largest element of any iterator of comparable items, without cloning.

- must: Generic over IntoIterator or Iterator with Item: Ord or PartialOrd | intoiterator; iterator; ord; partialord
- must: Return an Option for the empty case | option; empty; none
- must: Keep the best item seen while iterating, moving rather than cloning | fold; max; reduce; compare
- bonus: Mentions Iterator::max | max

### Implement a simple LRU cache.

- must: A HashMap for lookups plus a structure that tracks recent use | hashmap; recent; order
- must: On get or put, mark the key as most recently used, and evict the least recently used when full | evict; least recently used; capacity
- bonus: O(1) needs a linked list or index-based list | o(1); linked list; vecdeque
