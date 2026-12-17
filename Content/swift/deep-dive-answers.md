# Swift Deep Dive — Model Answers

Model answers for each lecture's "Check your understanding" and "Discussion question". The app shows them behind a "Show Answers" button under the questions.

Format: a `##` heading with the lecture's anchor (`week-NN`), then a `###` heading that repeats the question heading from the lecture, then the answers. Numbered answers follow the numbering of the questions.

## week-01

### Check your understanding

1. **Fields in declared order:** `a: UInt8` is at offset 0. `b: UInt32` needs alignment 4, so 3 padding bytes push it to offsets 4–7. `c: UInt16` (alignment 2) fits at offsets 8–9.
   - The result is **size 10, alignment 4, stride 12**.
   - Reordered by decreasing alignment as `{ b: UInt32, c: UInt16, a: UInt8 }`, the offsets become b 0–3, c 4–5 and a 6. That gives **size 7, alignment 4, stride 8**, which saves 4 bytes per array element.
2. **Why order doesn't change the value:** a record's logical value is its named stored properties and what they hold. Field order only changes the representation: offsets, padding and therefore size and stride.
   - Code reads fields by name, and equality and copying compare or copy those fields. So a reorder is invisible to everything except memory cost and code that wrongly depends on raw bytes.
3. **Stride** gives array element spacing (size rounded up to alignment).
   - An explicit encoder doesn't use layout numbers at all. It needs the **format's** definition: which fields appear, in what order, each field's width, its byte order (for example little-endian), and that there is no padding.
   - A version field is useful so the format can change later.

### Discussion question

Several things add up to more than `count × size`:

- **Tail padding.** Arrays space elements by **stride**, not size. For `Loose` that is 24 bytes instead of 17.
- **Spare capacity.** `Array` grows geometrically, so it may hold up to roughly twice the elements it currently uses.
- **Fixed overhead.** There is an array header, and the allocator rounds blocks up to its own size classes.
- **Out-of-line storage.** References, strings or nested arrays inside a record cost more memory elsewhere, which `MemoryLayout` never shows.

A field reorder recovers only the **padding** part. Moving `Loose` to `Tight` drops the stride from 24 to 16, saving 8 MB per million elements (a third of the element storage). It cannot recover capacity slack or allocator overhead. The stride also can't drop below a multiple of the largest alignment (16 here).

## week-02

### Prompt 1 — Capture list over an array

**Output:** `Number 1`, `Number 2`, `Number 3`.

- **When the capture happens:** the capture list `[numbers]` initializes a new constant when the closure is **created**, from the array value at that moment (`[1, 2, 3]`).
- **What changes the outer variable:** `numbers.append(4)` changes only the outer variable, never the closure's copy.
- **Copy-on-write doesn't matter:** the answer doesn't depend on when the storage is physically copied. Both copies may share one buffer until the append. Copy-on-write then gives the outer variable its own buffer before mutating, so the value semantics are the same either way.

### Prompt 2 — Remove the capture list

**Output:** `Number 1` through `Number 4`.

- **What is captured:** without a capture list the closure captures the **variable** `numbers` itself, so its storage is shared. The closure reads that storage when it runs, after the append.
- **Diagram:** before, the closure held its own value. Now the variable and the closure both point at one heap box holding the array.
- **Assigning instead of appending:** reassigning `numbers = [7]` doesn't change the reasoning. The closure prints whatever the variable holds when it is called.

### Prompt 3 — Snapshot a binding or snapshot an object?

**Output:** `2`.

- **What the snapshot holds:** the capture list copies the **reference** to the first `Counter`, not its contents.
- **Mutation vs. rebinding:** `counter.value = 2` mutates that same object, so the closure sees it. `counter = Counter()` rebinds only the outer variable, and `counter.value = 3` changes the new object, which the closure never saw.
- **As a struct:** the snapshot is a copy of the value `{ value: 1 }`, so later mutations of the outer variable are invisible and it prints `1`.

### Prompt 4 — Arrays of references

**Output:** `[9]`.

- **What the snapshot holds:** the array value, one element that refers to object A.
- **What the closure sees:** `items[0].score = 9` mutates object A through the outer array. Both arrays refer to A, so the change is visible. `append` changes only the outer array's value, so the snapshot still has one element.
- **As a struct:** `items[0].score = 9` mutates the outer array's own element (copy-on-write separates the buffers first). The snapshot keeps `score == 1` and prints `[1]`.

### Prompt 5 — Two closures from one scope

**Output:** `2`.

- **What survives:** `count` is captured by two escaping closures, so Swift moves it into a heap box that lives as long as either closure. Both closures share that one box after `makePair` returns.
- **Adding a capture list to the reader:** with `{ [count] in count }`, the reader snapshots `0` when it is created and always returns `0`. It no longer shares storage with the writer, so the output would be `0`.

### Prompt 6 — Weak capture after the owner disappears

**Output:** `Gone`.

- **At creation:** the variable `owner` holds the only strong reference, and the closure holds a weak one.
- **At invocation:** `owner = nil` removes the last strong edge, the object is freed, and the weak reference reads `nil`. The closure prints the fallback.
- **With `unowned`:** reading a freed `unowned` reference traps at run time. You would have to prove the owner outlives **every** call of the closure. In this snippet that is false.

### Check your understanding

1. **With the capture list:** `panel` (local) ──strong──▶ object ──strong──▶ `onRefresh` closure ┄┄weak┄┄▶ object. When the local ends, nothing strong reaches the object, and it is freed.
   - **Without it:** object ──strong──▶ closure ──strong──▶ object. That cycle keeps both alive after the local is gone.
2. **After the panel closes,** the callback shouldn't do work for a panel that no longer exists. It returns a harmless result, as here, or better, it is no longer registered at all.
   - The owner that registered it removes it. Here that is the panel itself, by setting `onRefresh = nil` in a `close()` or teardown method.
   - In general, removal should sit next to registration, for example through a subscription token the owner keeps.
3. **When weak capture is wrong:** an operation that must finish even if the screen goes away.
   - For example, a save or upload whose completion handler writes the result to a store, or a writer object that flushes and closes a file.
   - Capturing the store or writer weakly could free it mid-operation, and the result would be dropped silently. That operation must own its dependencies strongly until it completes, then release them.

### Discussion question

Start from evidence, not guesses:

1. **Find the cycle.** Open Xcode's memory graph debugger (or the Leaks instrument) after closing the screen. Find the leaked objects and the cycle that keeps them alive.
2. **Mark each edge.** Any single edge on the cycle would break it, so the question is which edge **shouldn't be an owner** given the intended lifetimes. Mark each edge: does the source really need to keep the target alive?
3. **Pick the back-reference.** The wrong edge is usually one that points back toward a longer-lived owner. Typical examples:
   - a closure that captures the screen;
   - a strong delegate;
   - a timer or notification observer whose target is the screen;
   - a child holding its parent strongly.
4. **Confirm the fix.** Make that edge weak, or clear it at teardown. Then add a weak-probe test: hold the screen in a `weak var` probe, dismiss it, and expect the probe to be `nil`. That proves the whole group is now freed.

## week-03

### Check your understanding

1. **A third scorer:** each scorer adds its own total over `[1, 2, 3]`. A `Doubler` adds 12 and an `Offset(amount: k)` adds `(1 + 2 + 3) + 3k = 6 + 3k`.
   - Adding `Offset(amount: 1)` gives 48 + 9 = **57**.
   - Adding a second `Doubler()` gives 48 + 12 = **60**.
2. **One generic parameter, one type:** the **caller** binds a generic parameter once per call, and it names one type for the whole body.
   - Unoptimized code receives exactly one metadata pointer and one witness table for `S`.
   - An `[S]` array is therefore homogeneous: every element is the same `S`.
   - To vary the type per element, each element must carry its own type information. That is an existential `[any Scorer]`, where each box holds metadata and a witness table, or an enum with one case per kind.
3. **`farewell()` as a requirement:** it now has a witness-table slot, and `French`'s implementation fills it.
   - `concrete.greet(), concrete.farewell()` prints `Bonjour Au revoir`.
   - `boxed.greet(), boxed.farewell()` **also** prints `Bonjour Au revoir`.
   - The extension's `"Bye"` becomes only a default, used by conformers that don't provide their own.
4. **What a unit test can check:** that **the correct witness runs**, because that is semantics and shows up in the output.
   - It can't check whether a call was specialized. That is mechanism: the same source may or may not be specialized depending on flags, module boundaries and compiler version, and the result is identical.
   - Check specialization by reading the compiler's output (`-emit-sil`) for the exact build configuration.

### Discussion question

To turn a lookup into a direct call, the compiler must know **which implementation** will run:

- **For a generic:** both the generic function's **body** and the **concrete type** at the call site, so it can specialize.
- **For an existential:** what was **put into the box**, for example because the box is created right before the use.
- **For a class method:** proof that **no override exists**: `final`, `private`/`fileprivate`, or whole-module optimization seeing every subclass of an `internal` class.

Boundaries that hide that information:

- **A separate module.** A public generic that isn't `@inlinable` exposes only its unspecialized entry point. This also applies to binary frameworks built with library evolution, unless cross-module optimization is on.
- **Values from elsewhere.** Existentials that come from another module, a file, user input or a heterogeneous collection.
- **`open` classes,** which can be subclassed in other modules.
- **Debug (`-Onone`) builds,** which don't specialize or devirtualize at all.

## week-04

### Check your understanding

1. **Tracing `first` and `second` line by line:**
   - `var first = NumberList([1, 2])`: first → S1 `[1, 2]`.
   - `var second = first`: first → S1 ◀ second. One storage object with two owners, and nothing is copied.
   - `second.append(3)`: `makeUnique` sees S1 is shared, so second → S2, a copy `[1, 2]`. The append then makes S2 `[1, 2, 3]`. first still → S1 `[1, 2]`.
   - `second[0] = 99`: second is now S2's only owner, so the setter writes in place and S2 becomes `[99, 2, 3]`.
   - The prints show `[1, 2]` and `[99, 2, 3]`.
2. **`removeLast()`:**
   - **Checks first:** `precondition(count > 0)`, then make the buffer unique if it is shared, copying to the same capacity just as `append` does.
   - **Ending the lifetime:** decrement `count`, then end the lifetime of the element at the new `count` index. Use `(elements + count).move()` to return it, or `deinitialize(count: 1)` to discard it.
   - **The slot:** it goes back to being **raw, uninitialized memory** inside the same allocation. Capacity doesn't change, and the next `append` may initialize it again.
3. **Initialize, don't assign:** assignment first **destroys the old value** in the destination, then stores the new one. The slot past `count` holds no value, only leftover bytes.
   - For a `String` or a class reference, "destroying" those bytes would release a garbage pointer, which is undefined behavior and usually a crash.
   - `initialize(to:)` writes into raw memory without destroying anything.

### Discussion question

**Any write that skips `makeUnique`** while storage is still shared breaks value semantics. Examples:

- the subscript setter or `append` with the call removed;
- the pitfall's non-mutating `clearEverything()`, which writes through the class reference.

For example, `var b = a; b[0] = 99` would also change `a[0]`.

**A test that catches it:** for **every** mutating entry point, make a copy, mutate one side and assert the other side still has its old value. Repeat with the roles swapped.

Checking object identity alone isn't enough. A mutator that skips the check leaves identities looking fine while the values leak across copies. Comparing values after each mutation is what catches it.

## week-05

### Check your understanding

1. **The diagnostic:** the compiler reports **`'token' used after consume`**.
   - `finish` takes its parameter `consuming`, so the call `finish(token)` ends the caller's ownership of the noncopyable value. Any later use on any path is a use of a binding that no longer holds a value.
   - The compiler proves this statically by tracking the binding through the function. No runtime flag exists.
   - **Fixes:** read `token` before `finish`, or have `finish` return a new token for the caller to keep using.
2. **Why `token.id` can be copied:** `id` is an `Int`, which is copyable. Copying it creates an independent integer, not a second token.
   - Non-copyability belongs to `WorkToken` as a whole: there must never be two values that both claim to be "the token".
   - Reading a copyable field doesn't duplicate that claim, so it is allowed even while borrowing.
3. **The fix:** take a snapshot first, so only one access to `account.value` is active at a time:
   ```swift
   let current = account.value                // read access starts and ends here
   add(&account.value) { current }            // only the modification is active now
   // or simply: account.value += account.value
   ```
   The author wanted to add the current value to itself, giving 20. The snapshot does exactly that without a read overlapping the `inout` modification.

### Discussion question

**What the caller must stop doing:** after passing a noncopyable value to a `consuming` parameter (or writing `consume x`), the caller must not use that binding at all.

- No reads, no borrows, no passing it again, and no second consume.
- The caller also stops being responsible for its cleanup: the receiver now owns that obligation.
- A `var` binding may be **reinitialized** with a new value and then used again.

**How the compiler knows:** it combines two facts at compile time.

1. The type is `~Copyable`, so it can't satisfy the transfer by making a copy.
2. The callee's signature declares the parameter `consuming`.

From these it runs a move-checking analysis over the caller's code. The value is consumed on that path, so every later use is an error. Nothing is checked at run time.

## week-06

### Check your understanding

1. **Where the obligation begins:** the OS creates the obligation when `open` succeeds, returning a descriptor `>= 0`. The `ReadHandle` takes it over at **`descriptor = result`**, the line that completes the initializer.
   - Nothing between those two points can throw. So there is no gap where a real descriptor exists but no owner is responsible for it.
   - On the failure path (`result < 0`), the initializer throws before that line and no obligation exists.
2. **No half-valid owners:** a throwing initializer must either fully acquire the resource or throw with no owner.
   - If it could produce an owner holding `-1`, an already-closed descriptor or a number it doesn't own, callers would use an invalid handle.
   - Worse, `deinit` would later call `close` on that number. By then the number may have been **reused** for a different file or socket that belongs to someone else, and closing it is a silent, hard-to-trace bug.
3. **The contract for concurrent use:**
   - **Transfer between tasks:** the type must be `Sendable`, or be passed as `sending`, so the compiler allows moving it into another task.
   - **Serialized use:** while several tasks can reach it, use must be serialized, for example behind an actor. Reads and seeks share **one file offset**. Alternatively, use only positional calls such as `pread` that don't touch the shared offset.
   - **A defined last user:** `close` can only happen after every task has finished using the descriptor. A structured scope or a single owning actor guarantees that close never races a read.

### Discussion question

Copying an ordinary measurement such as a temperature duplicates **information**. Both copies are equally true and neither one has to *do* anything.

A descriptor number is different: it is a **capability with an obligation**. It must be closed exactly once, and it is tied to live OS state.

- **Two owners:** copying the integer creates two parties that both think they own the close.
- **Number reuse:** after the first close, the OS may hand the same number to an unrelated `open` elsewhere in the process. The second copy then reads, writes or closes **someone else's** file or socket.
- **No error to warn you:** nothing fails at the moment of the bug. The result is data corruption or a mysterious "bad file descriptor" in unrelated code.

A noncopyable owner makes the compiler refuse this copy.

## week-07

### Check your understanding

1. **Predicting the sum:** element 0 is overwritten with 10 before the sum, so the result is **10 + the other three**.
   - Starting from `[1, 3, 5, 7]`, the span sees `[10, 3, 5, 7]` and the sum is **25**.
   - Starting from `[0, 0, 0, 0]`, the sum is **10**.
2. **Count vs. elements:** the count is a generic **value parameter** of `InlineArray<count, Element>`. It decides the value's layout: its size is roughly `count × stride` of the element, stored inline.
   - Layout must be known at compile time, so a different count means a different size and therefore a different type.
   - Element values are runtime data held inside that fixed layout. Changing one never changes the size, so the type stays the same.
3. **Functions that must return an owned array:** any function whose result has to outlive the storage it read. Examples:
   - `firstTwo(_:)` from the pitfall;
   - a function that reads a network packet into a reusable receive buffer and returns the decoded fields, which must be copied out before the buffer is reused;
   - a function that loads a file into a temporary local buffer and returns the parsed records.

### Discussion question

**What must stay alive:** a returned view is valid only while its **owner** stays alive and isn't mutated or moved for the whole time the view is used. That is the storage it points into: the array, the `InlineArray` or the buffer.

**How an API can say so:** it can make that dependency part of its signature, in two ways.

- **A lifetime dependency.** `Span` is a non-escapable type (`~Escapable`). An API that returns one declares that the result depends on borrowing a specific owner. The standard library's `span` properties use the lifetime-dependency annotation `@lifetime(borrow self)`, which is an experimental feature to adopt in your own APIs. The compiler then rejects any use of the span after the owner ends or is mutated.
- **A scoped closure.** `withSpan { span in … }` (or the older `withUnsafeBufferPointer`) lends the view only inside the closure. Code can't hold on to it after the closure returns.

If the data must outlive the owner, the API should return an owned copy instead.

## week-08

### Check your understanding

1. **Slot states when `make` throws on index 1** (for example `count: 3`):
   - **After `allocate`:** slots 0, 1 and 2 are all uninitialized, and `initialized = 0`.
   - **`make(0)` succeeds:** slot 0 is initialized with `"item-0"`, and `initialized = 1`.
   - **`make(1)` throws:** nothing was written, so slot 1 stays uninitialized, and so does slot 2. `initialized` is still **1**.
   - **The `defer` block runs:** `deinitialize(count: 1)` ends slot 0's String, which releases its storage, so slot 0 is uninitialized again. Then `deallocate` frees all three slots.
   - **The error propagates** to the caller. No value leaked and no garbage was destroyed.
2. **Why the pointer can't be returned:** an `UnsafeBufferPointer` is a **view**, not an owner. It points into `storage`, which the `defer` block deinitializes and deallocates as the function returns.
   - A returned pointer would dangle: reading through it is a use-after-free.
   - The function returns `Array(…)` instead, which **copies** the strings into storage the array owns.
3. **Assigning instead of initializing:** `storage[initialized] = label` is **assignment**. It first destroys the "old" String in the slot, then stores the new one.
   - The slot is uninitialized, so its bytes are garbage. Destroying them means interpreting garbage as a String and releasing whatever "reference" it seems to contain.
   - That is undefined behavior: a crash, memory corruption, or worse, appearing to work. Trivial types like `Int` hide the bug because destroying them does nothing.

### Discussion question

**Which slots are legal:** exactly the **initialized prefix**, slots `0..<initialized`. Those may be read or deinitialized.

The slots from `initialized` up to the capacity are raw memory. They may only be initialized or deallocated, never read and never deinitialized.

**Where the code records it:** in the `initialized` counter.

- It is incremented only after each successful `initialize`, so it is always accurate, even at the moment an error is thrown.
- The `defer` cleanup reads it, so cleanup and construction can't disagree.
- In Week 04's `TinyVector` the same fact lives in the buffer header's `count`.

## week-09

### Check your understanding

1. **Both inputs fail with `DecodeError.truncated`:**
   - **Empty array:** `readUInt8` finds `remaining == 0`, which is less than 1.
   - **One byte**, for example `[7]`: the kind byte is read, then `readUInt16LE` finds `remaining == 0`, which is less than 2.

   In both cases no out-of-bounds read happens, and the cursor never moves past the end.
2. **What a raw-pointer struct read assumes:** reinterpreting input bytes as a Swift struct reads Swift's **in-memory layout**, which is not the format.
   - **Alignment:** the input address must be aligned for the struct's fields. Packets put fields at arbitrary offsets, so it often isn't.
   - **Padding:** Swift may insert padding, and its layout isn't a documented, stable format. The format's field positions would have to match Swift's offsets exactly.
   - **Byte order:** multi-byte fields would be read in the **host** byte order (little-endian on Apple hardware), regardless of what the format specifies.
   - Byte-wise decoding makes all three explicit instead.
3. **The cursor policy.** Recommended: **fields are atomic and messages are all-or-nothing.**
   - Within the reader, a failed read leaves the cursor at the start of the failed field. That is what `ByteReader` does, and it makes errors easy to report.
   - At message level, decode into a **local** reader and commit nothing until the whole message validates, as `decodeMessage` does.
   - The caller then sees either a complete `Message` or no change at all. For a stream, it can wait for more bytes and retry the whole message from its start.
   - Write the chosen policy in the decoder's documentation.

### Discussion question

**What must be true before the cursor advances, and who checks it:**

| Fact | Responsible code |
|---|---|
| Enough bytes remain for the field, checked without overflow (`count <= remaining`) | The reader primitive (`readUInt8`, `readBytes`) |
| A declared length is within the **format's** limit | `readBytes(count:limit:)`, with the limit supplied by the message decoder from the format spec |
| The bytes are interpreted in the format's byte order | The typed read functions (`readUInt16LE`) |
| The value is meaningful: magic and version match, the kind is known, the checksum agrees, no trailing bytes | The message decoder (`decodeMessage`, `parse`) |
| The cursor never exceeds the input (`offset <= count`) | `ByteReader` alone, because `offset` is private and only its checked methods move it |

## week-10

### Check your understanding

1. **Tracing the 10-byte read** (`limit: 10`):
   - The first call asks for 10 bytes and gets 3, so `received = 3`.
   - The next call asks for the remaining 7, into offset 3, and gets 4, so `received = 7`.
   - The next call asks for 3 and gets **0**, which means EOF, and the loop breaks.

   It returns the **7 bytes** received, in order. It doesn't throw. Whether 7 bytes is acceptable is for the caller to decide.
2. **Why one `read` isn't enough:** a successful `read` only says "these `n` bytes are available now". It knows nothing about records.
   - Pipes, sockets, terminals, signals and kernel buffer sizes can all split one record across several reads. Several records can also arrive in a single read.
   - Only the **format** knows where a record ends, through a length field or a delimiter. The code must keep reading until it has that many bytes, or reach EOF and report truncation.
3. **The format decoder above the I/O loop** turns a short prefix into an error, as in Week 09.
   - The read loop only reports the bytes it got and whether EOF was reached.
   - The decoder knows how many bytes the record needed, so it is the layer that can say "truncated".
   - This keeps one generic, reusable I/O loop for every format.

### Discussion question

**What goes wrong:** the receiver gets the already-sent prefix twice. With 4 of 10 bytes accepted, a restart sends bytes 0–3 again, then all 10, so the stream contains `0…3, 0…9`.

- In a file, that is silent corruption.
- In a framed protocol, the parser loses its place: lengths and fields shift, and every later message decodes wrongly.
- With a command protocol, an action could even run twice.

**Who notices:** almost never the sender. Every one of its `write` calls "succeeded". The problem surfaces on the receiving side, sometimes much later:

- a checksum or decode failure;
- a corrupted file the user opens later;
- duplicated work.

That distance between cause and symptom is why the write loop must track `sent` exactly.

## week-11

### Check your understanding

1. **All three are expected environmental outcomes, not bugs.** A filesystem shared with other processes and users produces them routinely:
   - **A broken link:** `lstat` reports a link. Following it fails with `ENOENT`.
   - **An unreadable directory:** opening it fails with `EACCES`.
   - **A directory renamed mid-traversal:** later lookups by the old path fail with `ENOENT`, or find a different object.

   Each needs a defined policy, such as report it, skip it and continue. The **bugs** would be crashing, looping forever on a link cycle, silently miscounting, or reporting stale data as current.
2. **Why `..` is rejected:** `O_NOFOLLOW` only refuses a **symbolic link in the final component**. `..` isn't a link; it is a real directory entry that names the parent.
   - `openat(directory, "..")` would therefore succeed and climb out of the directory the caller meant to stay inside.
   - Slashes are rejected for a related reason: `O_NOFOLLOW` doesn't apply to intermediate components, so `"a/b"` could pass through a planted link at `a`.
3. **Everything can change,** because opening by path performs a fresh lookup:
   - the entry can be deleted, renamed, or replaced by a different file, a directory or a symbolic link;
   - its size, permissions or owner can change;
   - a directory earlier in the path can be swapped for a link, or a filesystem mounted over it.

   The metadata described the old object; the open gets whatever is there now.

### Discussion question

**The step to change first:** the **descent into a child directory**. Open each subdirectory with `openat(parentFD, name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)` instead of building a path string and opening that.

**Why that one:** it has the most leverage.

- If an attacker or a concurrent process swaps a directory for a link at that moment, a path-based traversal follows it. **Every** later operation in that subtree then happens in the wrong place, for example under `/etc`.
- Once each directory is held as a descriptor obtained relative to its verified parent, all child operations are anchored to the real object. Files opened later inherit that safety.
- Opening files descriptor-relative comes next, but it protects only one file at a time.

## week-12

### Check your understanding

1. **Why it copies:** the mapping is **unmapped by the `defer` block** when the function returns.
   - Any view or pointer into the range would dangle immediately, so the only safe thing to return is an owned copy.
   - The copy buys a simple API with no lifetime obligations. Truly avoiding copies needs a longer-lived owner, such as a mapped-file type that keeps the mapping and lends scoped access to it.
2. **The window:** 8192 is already a multiple of 4096. So `fileOffset = 8192`, `displacement = 0` and `length = 10 + 0 = 10`. That means map 10 bytes at 8192 and read from the start of the mapping.
3. **Unmapping** ends it, through `munmap` (or process exit).
   - Closing the descriptor after a successful `mmap` doesn't affect the mapping.
   - One caveat: if the file is **truncated**, the address stays mapped, but touching pages past the new end faults with `SIGBUS`.

### Discussion question

**My choice: start with chunked `read`.** Use a reused buffer of a few MiB, and carry over a small overlap so that a match spanning two chunks isn't missed.

- For a single sequential pass, the copy into the buffer is cheap next to disk and page-cache costs.
- Memory use stays bounded.
- If the file shrinks while it is being read, the result is a short read to handle, not an uncatchable `SIGBUS`.

`mmap` with `madvise(MADV_SEQUENTIAL)` is a reasonable candidate to compare against. It avoids the copy, but pays page faults and exposes the code to truncation faults.

**What to measure,** using a release build, the same search code for both, and several runs:

- **Wall-clock time and throughput,** with a **cold** cache (purge between runs) and a **warm** one.
- **User and system CPU time.**
- **Major and minor page faults.**
- **Peak memory footprint.**

Decide on the cold-cache numbers if the real workload is a one-off search of a file that isn't already cached.

## week-13

### Interview practice — explain the guarantee

1. **Replacing two sequential loads with `async let`:** overlap is correct when the loads are **independent**.
   - Neither needs the other's result, and neither needs to happen first.
   - They don't write shared mutable state.
   - The service accepts concurrent requests.

   It becomes **incorrect** when order is part of the meaning, for example:
   - the first load creates or authorizes something the second one reads, such as log in, then fetch;
   - both write to the same file or record;
   - the operations aren't idempotent, or a rate limit counts them;
   - the first one's failure should stop the second from starting at all.
2. **A fast failure behind a slow sibling:** the parent sees the error only when it **awaits the failing child**. With `try await (slow, fast)`, that is after the slow sibling finishes.
   - Nothing cancels the slow sibling early, because the error sits unobserved in the fast child.
   - Once the error propagates and the scope unwinds, any `async let` child that hasn't been awaited is **implicitly cancelled and then awaited** before the function exits. Errors from those siblings are discarded.
   - So the error arrives late, and exit waits for every child.
3. **Returning after the first value:** all the other children are still running.
   - When a task-group body **returns normally**, the group **awaits every remaining child without cancelling it**. The function doesn't actually return until they all finish.
   - The fix is to call `group.cancelAll()` right after taking the first value, before `return`. Cancelled children that observe cancellation then finish quickly.
4. **A child that ignores cancellation:** no, the scope can't return on time.
   - Cancellation is only a request, and Swift never forcibly stops a task. A structured scope must await all its children, so it waits as long as the stubborn child runs, possibly forever.
   - A **process** is different: the OS can kill it (`SIGTERM`, then `SIGKILL`) whether or not it cooperates. Even then the parent must still reap it, and its descendants may survive.
5. **A discarded `Task { … }` in a button action:**
   - **Owner:** none. The handle is dropped, so nobody can cancel the work or await its result, and errors thrown inside are silently lost.
   - **Isolation:** the task inherits the button's `@MainActor` context. Synchronous heavy work inside it blocks the UI, while each `await` lets other main-actor work interleave and see half-finished state.
   - **Lifetime:** it runs to completion even after the screen is dismissed. A strong capture of `self` keeps the screen's model alive until then.
   - **Cancellation:** nothing ever cancels it. Repeated taps start several copies that race each other.
   - **The fix:** keep the handle and cancel the previous one before starting a new one, or use SwiftUI's `.task` / `.task(id:)`, which ties the work to the view's lifetime.
6. **A bounded batch-loader test without timing:**
   - **The fake loader:** inject a fake `loadSummary` backed by an actor. Each call records "started", updates an **in-flight counter and its maximum**, then waits on a **gate** (a continuation) that the test opens.
   - **Check the window:** run `summaries(ids: Array(0..<10), limit: 3)` in a task. Wait on an async stream of "started" events until exactly 3 have started. Assert that no 4th has started and that the maximum in flight is 3.
   - **Check the order:** release the gates in a scrambled order, for example 2, 0, 1. Assert the output is still in input order and the maximum in flight never exceeded 3.
   - **Add the edge cases:** empty input, `limit: 0`, a child that throws (the error propagates and the rest are cancelled), and parent cancellation (children observe it, and cleanup is checked after they finish).
   - **Timeouts:** only as a guard against hangs, never as the assertion.

### Check your understanding

1. **The deadlock:**
   ```text
   parent: waitUntilExit()  ── waits for ──▶  child exit
   child:  write(stdout)    ── blocks: pipe buffer (≈64 KiB) is full, waits for ──▶ parent read
   parent never reads (it is waiting)  →  circular wait, neither side can proceed
   ```
2. **What to close when:**
   - **Launch failure** (`run()` throws): there is no child to reap. Close **both ends of every pipe** created for it, so no descriptors leak.
   - **Cancellation or timeout:** terminate the child, escalating from `SIGTERM` to `SIGKILL` after a grace period. Keep draining, or close the read ends. **Wait for the child and reap it.** Cancel any reader tasks. Clean up temporary files and other per-run resources.
   - **Normal completion:** read every pipe to EOF, wait for and reap the child, then close the parent's read ends.

   In every case, the parent must have closed its own copy of each pipe's **write** end right after the spawn. Otherwise EOF never arrives. Foundation's `Process` does this for you.
3. **Direct child vs. all descendants:** terminating the direct child signals one PID and, once it is reaped, proves that one process ended.
   - Anything it started, such as a shell's subcommands or a build tool's workers, is **re-parented** and keeps running. Those processes may even hold the pipe open, so EOF never comes.
   - Guaranteeing **no descendant remains** needs a mechanism that covers the whole tree:
     - start the child in its own **process group** and signal the group (`kill(-pgid, …)`);
     - or use OS containment, such as Linux cgroups or a child subreaper;
     - then confirm that every member has exited.

### Discussion question

**Why waiting before reading deadlocks:** a pipe has a **fixed kernel buffer**. Once the child fills it, the child's `write` blocks until someone reads. If the parent waits for exit **before** reading, each side waits for the other.

**Why piping stderr makes it harder:** there are now **two** buffers, and both must be drained **concurrently**.

- Reading stdout to EOF first still deadlocks if the child fills stderr in the meantime. The child blocks writing stderr, so it never closes stdout, so EOF never arrives.
- The parent needs to read both at once: two reader tasks or threads, or `poll`/`kqueue`, or readability handlers.
- Alternatively, merge stderr into stdout, or send it to a file or to `/dev/null`.

## week-14

### Check your understanding

1. **A delimiter split across two chunks.** Take chunk 1 as `"A\r\n\r"` = `[65, 13, 10, 13]` and chunk 2 as `"\n"` = `[10]`.

   **Chunk 1:**
   - `pending` = `[65, 13, 10, 13]` and `end = max(0, 3) = 3`.
   - The bytes at 0…3 are `65, 13, 10, 13`, not a match.
   - `end` becomes 4, which isn't less than 4, so the loop stops.
   - `scanned = 4`, and the call returns `nil` (need more input).

   **Chunk 2:**
   - `pending` = `[65, 13, 10, 13, 10]` and `end = max(4, 3) = 4`.
   - The bytes at 1…4 are `13, 10, 13, 10`, a **match**.
   - The header is `pending[0...4]`, all 5 bytes. `pending` becomes empty and `scanned = 0`.

   The look-back of 3 bytes is what finds a delimiter whose first three bytes arrived earlier.
2. **Two headers in one chunk:** `append` returns the **first** header and leaves the rest in `pending`, with `scanned = 0`.
   - The caller calls **`append([])`** (an empty chunk) to extract the next header that is already buffered.
   - It repeats until the call returns `nil`, which means the remaining bytes need more input.
3. **Why leftover bytes are kept:** those bytes have already been read from the socket and can't be read again.
   - They are the **start of the next message** or the **body** of this one.
   - Only the protocol state machine knows which: for example, "expecting a 120-byte body" or "expecting the next request line".
   - Discarding them corrupts the stream. The next request loses its beginning, or the body is framed wrongly, and the two sides now disagree about message boundaries.

### Discussion question

These must survive between reads, per connection:

- **Unconsumed bytes** (`pending`), including the **partial delimiter**, for example a trailing `\r` whose `\n` hasn't arrived yet.
- **The scan position** (`scanned`), so work isn't repeated. It must still allow the 3-byte look-back across the split.
- **The amount buffered so far,** checked against the **limit**.
- **The parser's phase:** reading the request line, reading headers, or reading a body, plus **how many body bytes remain**.
- **Whether EOF has been seen,** which turns "need more" into "truncated".

## week-15

### Applied design exercise

A model design, piece by piece:

- **Task owner:** the screen owns **one** loading task, using `.task(id: query)` in SwiftUI or a stored `Task` handle that is cancelled before a new one starts.
  - Changing the search cancels the old task automatically, and leaving the screen cancels everything.
  - Child work is structured under that task, so cancellation reaches it.
- **Bounded loading:** inside that task, a throwing task group with a sliding window of `limit` children (Week 13) loads summaries and restores input order.
- **Cache actor:** `SummaryCache` owns the dictionary and a **revision**.
  - `invalidate()` bumps the revision.
  - A load stores its result only if the revision is unchanged **after** its `await`. Otherwise it returns `nil`, meaning stale.
- **Sendable values:** only immutable values cross boundaries: `LessonSummary`, the query and request ID, and a `Progress` struct. No view models or class instances.
- **Cancellation:** task cancellation itself, checked with `try Task.checkCancellation()` after each suspension and before writing to the cache or the UI.
- **Progress stream:** an `AsyncStream<Progress>` consumed in its own child task tied to the same owner.
  - A `.bufferingNewest(1)` policy suits progress, because only the latest value matters.
  - `onTermination` unsubscribes from the source.
- **Stale responses:** each search gets an increasing **request ID**. The `@MainActor` view model records `currentRequestID`.
  - Results are applied only if the task isn't cancelled **and** `requestID == currentRequestID`, checked **after every await**, right before the state is written.
  - An older response that arrives late is discarded instead of replacing newer results.

### Interview practice — diagnose before changing code

1. **The actor balance race:** an actor runs isolated code one piece at a time **between suspension points**. It doesn't hold the actor across an `await`.
   - **How it breaks:**
     1. Caller A reads 100 and suspends for approval.
     2. Caller B runs, also reads 100 and suspends.
     3. A resumes and writes 100 − 60 = 40.
     4. B resumes and writes 100 − 70 = 30.
   - **The result:** both withdrawals were approved against money that only covered one, and A's write was lost. The invariant spanned an `await`, so serial execution couldn't protect it.
   - **Fixes:**
     - **Reservation:** check and **deduct a hold synchronously**, with no `await` in between, **before** awaiting approval. Then commit the hold, or release it on rejection.
     - **Revalidation:** after the approval `await`, re-read the balance and re-check that it is sufficient. Write only if it still holds, with no `await` between that check and the write.
2. **A `let` array of class instances:**
   - **Value semantics:** the array itself has value semantics. Its count, its order and **which references it holds** can't change through a `let`, and copying the array copies the references.
   - **Shared identities:** the **objects** are shared. Anyone holding a reference can mutate their properties, and every copy of the array sees it.
   - **The capture list doesn't help:** it copies the array, which means the references, so the same objects are still shared. The class itself must be `Sendable`: immutable `final` with `let` properties, internally synchronized, or an actor. Otherwise the transfer is unsafe.
3. **Weak capture in a long task:** it stops the task from **keeping the owner alive**. If the screen goes away, the owner can be freed, and after resuming the task finds `self == nil` and skips its UI update.
   - **What it doesn't do:** the request keeps running to completion, using the network, CPU and battery, and its result is thrown away.
   - **A trap:** `guard let self` **before** the long `await` turns it back into a strong reference across the await.
   - **Cancellation is still needed:** store the handle and cancel it on disappear or deinit, or use `.task`, which cancels automatically.
4. **Three different guarantees:**
   - **Bounded buffering** limits how many pending values are held by **dropping** some, newest or oldest. Memory is safe, but values are lost. `.bufferingNewest(n)` is this.
   - **Backpressure** **slows or suspends the producer** when the consumer falls behind. Nothing is lost and memory stays bounded, but the producer must be able to wait: a pull-based sequence, or a producer that suspends before producing more.
   - **Lossless delivery** means every value arrives, exactly once. It needs either backpressure or an **unbounded** buffer, which only moves the risk into memory.
5. **A callback that can complete twice, racing cancellation:**
   ```text
   waiting ──completion(value)──▶ resumed(value)    later completion / cancel → ignored
   waiting ──cancel────────────▶ resumed(CancellationError)  (also cancel the legacy request)
                                                    later completion → ignored, release its result
   ```
   Keep the continuation in a small locked state (a `Mutex` holding an optional continuation). **Whoever takes it first resumes it**, and every later path finds `nil` and does nothing. That guarantees exactly one resume, whether the winner is the first completion, the second completion or cancellation. Log unexpected second completions.
6. **Replacing the sleep with signals:**
   - **Inject a dependency** that suspends on a **gate** the test controls, such as a continuation or an `AsyncStream` the test resumes.
   - **Have the code signal** when it reaches the interesting point, such as "load started", through a stream the test awaits.
   - **Run the test:**
     1. Start the task.
     2. `await` the "started" signal.
     3. Assert the actor's intermediate state.
     4. Open the gate.
     5. `await task.value`.
     6. Assert the final state.
   - **No timing assumptions,** so the test is deterministic on a loaded CI machine. Use a timeout only to catch hangs.

### Check your understanding

1. **When reads pause and resume:**
   - **Queue 120:** 120 ≥ 100 (the high mark), so reads **pause**.
   - **Send 50:** 70 bytes queued, still above 40, so reads stay paused.
   - **Send 30:** 40 queued, and 40 ≤ 40 (the low mark), so reads **resume**.
2. **A hard maximum** that is enforced **at enqueue time**: refuse any append that would push the queue past a fixed cap.
   - `ByteRing.enqueue` does this by returning `false` when the bytes don't fit.
   - The producer must react to the refusal: wait for space, split its output, or fail the connection.
   - Watermarks alone only pause **reading** after the queue has already grown. They can't stop a producer that is already holding a million bytes from appending them.
3. **Memory** is protected by the queue bounds: the ring's fixed capacity or hard cap, plus watermark backpressure.
   - **Other clients' turn** is protected by the **per-turn budget**, for example at most 2 KiB per connection per pass of the loop.

### Discussion question

They are two independent limits, and each fails without the other.

**Memory** is protected by **bounded queues**:
- a per-connection hard cap, such as the ring buffer's capacity;
- watermarks that pause reading from a client whose output backs up;
- usually also a cap on the number of connections.

**Fairness** is protected by a **per-turn work budget**: bytes or operations per connection on each pass of the event loop. A busy connection then yields and continues on the next pass.

Why both are needed:
- A connection can stay well inside its memory limit and still monopolize the loop, if it always has data and the loop drains it completely.
- A budget alone doesn't stop a queue from growing without bound.

## week-16

### Check your understanding

1. **Returning the pointer:** `withCString` hands the closure a pointer to a **temporary** NUL-terminated buffer, or to the string's own storage, that is only guaranteed valid **inside the closure**.
   - Once the closure returns, that memory can be freed, reused or moved.
   - A returned pointer would dangle, and reading it later is a use-after-free.
   - Copy what you need, such as the length or a new `String`, before the scope ends.
2. **Retain and release for a delayed callback:**
   ```text
   register:    ctx = Unmanaged.passRetained(obj).toOpaque()   // +1: the registration now owns obj
                c_register(callback, ctx)
   callbacks:   Unmanaged<T>.fromOpaque(ctx).takeUnretainedValue()   // borrow; no count change
                … any number of times, possibly on other threads …
   unregister:  c_unregister(…)  — returns only when no callback is running or pending
                Unmanaged<T>.fromOpaque(ctx).release()          // −1, exactly once
   ```
   Releasing before the library guarantees no more callbacks risks a use-after-free. Releasing twice over-releases. Never releasing leaks the object.
3. **A late callback with a borrowed context:** when `collect` returns, its local `collector` was the only owner, so the object is freed.
   - A later callback converts a **dangling** pointer back into a reference with `takeUnretainedValue()` and appends to freed memory. That is a use-after-free: a crash, heap corruption, or writing into an unrelated object that reused the address.
   - On top of that, the appended values would never appear in the array that was already returned.

### Discussion question

**Ownership:** the context can no longer be **borrowed** for the duration of the call. The **registration must own it**.

- Retain it with `passRetained` when registering.
- Release it exactly once, after an unregister that **guarantees** no callback is running or pending.

**What else changes:**

- **Unregistering becomes part of the API.** Teardown must call it, and it must not race a callback in progress, including one that is still running when the object is being torn down.
- **The library chooses the thread.** Everything the callback touches must be safe to access from that thread: `Sendable` state, a lock, or a hop to an actor.
- **Errors can't propagate.** A callback can't throw across C, so errors must be recorded in the context and reported later.
- **Lifetime extends to everything reachable** from the context, not just the context object itself.

## week-17

### Check your understanding

1. **Needs the C++ target:** `Counter.hpp` (the C++ declaration, exported as the `CxxSupport` module) and `CounterAdapter.swift`. The adapter imports that module, calls `counter.doubled()`, and needs C++ interoperability turned on for its target.
   - **Ordinary Swift:** `CounterSnapshot` and everything that uses it. Callers of `snapshot(_:)` work only with a plain Swift value and don't need C++ interop at all.
2. **A pointer to an internal array** would be a **view into that particular `Counter` instance's storage**. Callers would have to:
   - use it only while that exact instance is alive;
   - avoid anything that could move or reallocate the storage;
   - never store it or let it escape.

   Because Swift freely copies and moves imported value types, a pointer obtained from a temporary copy could dangle **immediately**. That is why such access belongs in a scoped closure, or should return a copy.
3. **Operations that invalidate without destroying the container:**
   - `std::vector`: `push_back`/`emplace_back`/`insert`/`resize`/`reserve` when they exceed capacity (reallocation); `insert`/`erase`, which invalidate positions from that point on; `clear`; `shrink_to_fit`; assigning a new value.
   - `std::string`: the same kinds of operations.
   - Unordered containers: rehashing invalidates iterators.
   - In every case the container object still exists, but references into its old storage don't.

### Discussion question

**The operation:** a **growing mutation** such as `push_back` that exceeds capacity. The vector allocates a new buffer, moves the elements and frees the old one. The vector is fine, but every reference, pointer and iterator into the old buffer now dangles. `insert`, `erase`, `reserve` and `shrink_to_fit` can do the same.

**How the API prevents misuse,** from safest to least safe:

1. **Return values, not views.** Copy elements or counts into Swift types at the boundary, as `snapshot` does.
2. **Scoped access.** Offer `withElement(at:) { … }` or `withElements { span in … }`. The view only exists inside the closure, and the wrapper forbids mutating the container during it.
3. **Indices instead of references.** Re-read through the container on every access.
4. **If a view must be returned,** say so in its type and name (`unsafe…`). Annotate the C++ declaration with lifetime attributes where the toolchain supports them, so Swift can tie the view to its owner. Document exactly which operations end its validity.

## week-18

### Check your understanding

1. **Where the inlined work went:** inlining **copies the callee's body into the caller**. The *call* disappears, but the operations it performed now appear in the caller's code: the multiply, its overflow check, the memory accesses.
   - The semantics are preserved; only the function boundary is gone.
   - To check that an operation still happens, look for it in the **caller**.
   - It can vanish entirely only when the optimizer proves it has no observable effect, for example a constant-folded result or an unused value.
2. **Comparing the two builds:**
   - **Single-module optimized build:** expect `apply` inlined into the loop, `map` specialized for `Int`, and `Scale`'s field accessed directly.
   - **Library built with evolution enabled:** the client calls `transformed` through its public symbol. It can't inline it or see `Scale`'s layout, so values are passed indirectly and accessed through accessors.

   That evidence supports a claim about **mechanism, for that compiler, target and set of flags**: what was inlined, specialized or accessed indirectly. It doesn't support a claim that one build is faster. That needs a measurement (Weeks 03 and 35).
3. **A retain:** check **optimized SIL** (`strong_retain`/`copy_value`, or `release`/`destroy_value`) or the `swift_retain` calls in LLVM IR.
   - **Vectorization:** check the **assembly** for the target, for example AArch64 `fmul v0.4s, …`. Vector types may appear earlier in IR, but the instructions finally chosen only exist in assembly.

### Discussion question

- **Ownership questions** (where a copy, retain, borrow or release happens, and whether the optimizer removed it): **SIL**, especially optimized SIL. Ownership is represented explicitly there, with `copy_value`, `begin_borrow`, `destroy_value` and retain/release.
- **Target-specific instructions** (vector instructions, instruction selection, register use): the **assembly** for that specific target and flag set. The same source can produce different instructions on arm64 and x86-64, or at different optimization levels.

## week-19

### Check your understanding

1. **The trace:**
   - **press:** idle becomes `.waiting(generation: 1)`, and the output is `startTimer(generation: 1)`.
   - **release:** the state becomes `.idle`.
   - **timer(1):** the guard fails because the state isn't `.waiting`, so the output is `.none`.

   The final state is **`.idle`**. The timer from a press that was already released never confirms anything.
2. **A host test can establish the controller's logic:**
   - every state transition;
   - the output for any scripted sequence and timing of events;
   - that stale timers are ignored;
   - what happens on edge cases such as generation wrap-around.

   **A board is needed for** real switch bounce, interrupt latency and priorities, timer accuracy and clock configuration, correct register addresses and bit fields, how volatile accesses are actually generated, startup code, the linker script and vector table, and electrical behavior.
3. **Why an ordinary write isn't enough:** the compiler assumes ordinary memory has **no side effects** besides holding a value. It may:
   - drop a write that is never read back;
   - merge repeated writes into the last one;
   - cache reads;
   - reorder accesses.

   A device register is different: every single read or write *does* something, like toggling a pin or popping a FIFO. Register access needs **volatile** operations of the right width from the toolchain or a support library (Swift MMIO, for example), plus barriers where the hardware requires ordering.

### Discussion question

A host test proves the **logic**: the blink schedule, the debouncer's states and outputs, and the exact bytes a UART formatter produces. It can't establish:

- **Blink:** that the LED actually toggles. That depends on clock enabling, GPIO pin configuration and the right register addresses. Nor that the period is accurate, which depends on clock and timer configuration.
- **Button:** real contact bounce, interrupt wiring and priority, and the race between the interrupt handler and the main loop.
- **UART:** the baud rate's accuracy, the framing and voltage levels on the wire, and that another device actually receives the bytes.
- **All three:** startup code, the linker layout, the vector table and that the image boots from flash.

Those need the board, with a scope or logic analyzer where timing matters.

## week-20

### Check your understanding

1. **In bounds isn't the same as valid:** the range check proves only that the bytes **exist** inside linear memory. It says nothing about what they contain.
   - The length field may be wrong, or the text may be invalid UTF-8.
   - A buggy but in-bounds offset may point into a *different* object's data.
   - A hostile module may have written anything at all.

   The host still has to **decode and validate** the message, as a format parser does (Week 09).
2. **Portable Swift:** `RegionError`, `LinearRegion` and its `checked(in:)` method, and the `Week20.i32add` pitfall. This is ordinary Swift running on the host.
   - **WebAssembly text (WAT):** the `(module … (func (export "add") …))` block.
3. **2³¹ + 2³¹ = 2³²**, which wraps modulo 2³² to **0**. It is 0 whether you read the bits as signed or unsigned.

### Discussion question

**The host provides** every **capability with an effect outside the module**, explicitly as imports:

- logging and printing;
- files and the network (for example through WASI);
- clocks and randomness;
- graphics or the DOM;
- any callback into the host application.

A module that imports nothing can do none of these.

**The module can compute alone** anything that is a pure calculation over its parameters and its own linear memory: arithmetic like `add`, checksums, layout math, and parsing or transforming bytes the host copied in.

## week-21

### Check your understanding

1. **The two predictions:**
   - **Empty string:** splitting `""` with `omittingEmptySubsequences: false` gives one empty piece, `[""]`. The result is **0 nonempty lines, 0 UTF-8 bytes**.
   - **`"\n"`:** this gives two empty pieces, `["", ""]`. The result is **0 nonempty lines, 1 UTF-8 byte**.
2. **Tests that need no WASI runtime:** everything in the **pure core**, which runs natively with `swift test`:
   - `summarize`, including edge cases like the empty string, whitespace-only lines and multibyte text;
   - `present`;
   - `checksum`;
   - any other logic that takes values and returns values.

   Only tests of the **adapters** that use capabilities (reading files, stdin, a preopened directory) need the runtime.
3. **Evidence for "reads only its preopened directory":**
   1. Run the **actual Wasm artifact** in the specific runtime, granting exactly one directory.
   2. Deliberately try to read outside it: an absolute path, `../`, and a symbolic link inside the directory that points out. Observe that each attempt fails with a capability error.
   3. List the module's **imports** with a tool like `wasm-tools` or `wasm-objdump` to confirm which host functions it can call at all.
   4. Record the runtime, its version and the exact flags.

   Even then, the evidence covers the paths you tried under that configuration. It isn't a proof for every runtime.

### Discussion question

A native test pass only shows that the shared calculation is right. Beyond it you need:

**Artifact facts:**
- The `.wasm` file was actually built with the selected Wasm Swift SDK, for a `wasm32` WASI target.
- The toolchain and SDK versions.
- Its **imports**: which WASI functions and host modules it requires.
- Its size.
- That it behaves correctly where **`Int` is 32 bits** on wasm32. Native tests ran with 64-bit `Int`, so large counts and overflow may differ.

**Runtime facts:**
- Which runtime and version executes the artifact.
- Exactly which capabilities it grants: preopened directories, arguments, environment, standard input and output.
- A run of the real artifact in that runtime that produces the same output as native for the same input.
- What happens when a capability is missing: a clear error, not a "parser bug".

## week-22

### Check your understanding

1. **An invalid browser message** fails the adapter's **decoding contract**. For example, `x` is `3.5`, `NaN` or `1e300`, or the coordinates fall outside the grid.
   - That points to a bug in the host code or to hostile input.
   - `decodeHostCommand` rejects it at the boundary, the error is logged, and the engine never sees it.

   **A valid command the simulation rejects** is well-formed and in bounds, but the **domain rules** refuse it: the cell is already occupied, the game is paused, or it isn't that player's turn.
   - That is a normal, expected outcome.
   - The engine returns it as a domain result the UI can show the user.

   Keep the two separate. They come from different layers, and they need different handling.
2. **A registered callback's lifetime:**
   ```text
   register:   owner → registry.add() → id
               bridge retains the Swift closure (closure keeps engine state reachable)
               browser stores the JS function (addEventListener / requestAnimationFrame)
   active:     browser event → JS function → Swift closure → validate → engine
   teardown:   owner → registry.remove(id)
               1. browser unregisters (removeEventListener / cancelAnimationFrame)
               2. wait out / guard against a callback already in flight
               3. bridge releases the Swift closure, exactly once
               engine drops its handle to the host
   ```
3. **Why caching a `Uint8Array` is risky:**
   - **Memory growth:** if the module's memory grows between frames, the old `ArrayBuffer` is **detached**. The cached view becomes zero-length or throws, so reads silently return wrong data or fail.
   - **Reused memory:** the Swift allocation it covered may have been freed and reused for something else.

   Re-create the view from the current `memory.buffer`, using a fresh pointer and length, every time you need it.

### Discussion question

**A registration that was never torn down.** The browser holds a JavaScript function: an animation-frame callback, an event listener or an interval timer. That function holds the bridged Swift closure, and the closure captures the engine. As long as the browser keeps the listener, the engine stays reachable, whatever its "stopped" flag says.

**It gets worse with a cycle across the boundary.** If the engine also holds a handle back to the host object that owns the listener, the cycle spans JavaScript and Swift. Neither the JavaScript garbage collector nor ARC can see the whole loop, so neither can break it.

**Stopping must therefore:**

- unregister every listener and cancel every scheduled frame or timer;
- release each bridged closure exactly once;
- drop the engine's host handle.

Use weak captures where a callback shouldn't own the engine.

## week-23

### Check your understanding

1. **Comparing the step sizes,** starting from position 0, velocity 1 and acceleration 2:
   - **One 0.5 s step:** velocity becomes 1 + 2 × 0.5 = 2, and position becomes 0 + 2 × 0.5 = **1.0**.
   - **Two 0.25 s steps:**
     - Step 1: velocity becomes 1.5, and position becomes 0 + 1.5 × 0.25 = 0.375.
     - Step 2: velocity becomes 2.0, and position becomes 0.375 + 2.0 × 0.25 = **0.875**.
   - **The exact continuous answer** is 0 + 1 × 0.5 + ½ × 2 × 0.5² = 0.75.

   Each integrator step approximates the curve with a straight segment, and the error depends on the step size. That is an **accuracy** difference, not a determinism failure. Determinism means *the same inputs*, including step size and step count, always give the same result. Two 0.25 s steps and one 0.5 s step are different inputs.
2. **Hidden inputs that would break replay** if read inside `step`:
   - the **wall clock** (`Date()`, `ContinuousClock.now`) or the real frame duration instead of the fixed step;
   - **unseeded randomness** (`Double.random`);
   - iterating a `Dictionary` or `Set` where the order affects results;
   - global mutable state, user defaults or environment variables;
   - file or network reads;
   - anything that depends on thread timing.

   Floating-point results that differ between targets break replay in a similar way, even though they aren't an "input".
3. **A replay record** needs everything `stateₙ₊₁ = step(stateₙ, inputₙ)` depends on:
   - the **initial state**, in a canonical encoding;
   - the **configuration and rules version**: step size, max steps per frame, integrator and arithmetic contract;
   - the **random seed and generator algorithm**;
   - **every input, tagged with its tick number**, in order;
   - ideally, **periodic hashes of the canonical state**, so a divergence can be pinned to a specific tick.

### Discussion question

To explain every transition, a replay record must contain every input to the step function, keyed by time in **ticks**, not seconds:

- **The starting point:** the canonical initial state.
- **The rules:** a simulation version or build identifier, the fixed step, the catch-up policy, and the arithmetic and wrapping contract.
- **Randomness:** the seed and the generator algorithm. Any random values drawn come only from that generator.
- **External input:** every player or host input, with the tick it applies to.
- **Verification:** checksums of the canonical state every N ticks.

Recorded checksums let a replay **find the first tick that diverges** instead of just reporting that the ending differs. If a transition can't be explained from the record, the code has a hidden input.

## week-24

### Check your understanding

1. **Fewer crossings isn't a better algorithm:** batching shrinks only the **per-crossing overhead** term, `crossings × overhead`.
   - The `items × work per item` term doesn't change. Packing and copying may even add cost.
   - So a faster total says the boundary got cheaper to use, not that the computation improved.
   - To claim an algorithmic improvement, measure the per-item work on its own, with no crossings involved.
2. **Separating transfer from computation:**
   1. **Transfer only:** cross the boundary with batches of N items and do no work (echo the data back).
   2. **Computation only:** run `transformBatch` entirely on one side, in a loop, with no crossings.
   3. **Combined:** the real path.

   Vary **batch size** and **item count** independently. Fit `time ≈ crossings × c + items × w + bytes × p` to estimate each term.

   For every variant: a release build, warm-up runs, identical inputs, many samples (report the median **and** high percentiles), a checksum so work can't be optimized away, and a record of the environment.
3. **When a bigger batch feels worse:** once a batch takes longer than the latency the user can perceive.
   - **Frame budget:** about 16.7 ms at 60 Hz, or 8.3 ms at 120 Hz, if the batch runs on the frame's thread. Longer causes dropped frames.
   - **Direct-manipulation feedback:** roughly 100 ms for a response to input such as typing or dragging.

   Beyond that point, each result waits for its whole batch. Throughput improves while **time to first result** and smoothness get worse.

### Discussion question

**What batching reduces:** the **fixed cost per crossing**. That covers the call overhead, setting up marshaling, synchronization and context switches. It is paid once per batch instead of once per item.

**What it can increase:**

- **Latency:** each item's result waits until its whole batch is done, so the *first* visible result arrives later.
- **Frame spikes:** a large batch processed in one go can stall a frame and cause visible jank.
- **Memory peaks:** larger packing buffers.

The right batch size balances throughput against how quickly the user must see something happen.

## week-25

### Check your understanding

1. **The version handshake** fails: `negotiate`, or the manifest's version check.
   - It must fail **before the host sends any command or reads or writes any shared memory** in the version-2 layout.
   - The host then reports a clear "incompatible module version" error (and can force a reload that bypasses the cache) instead of producing corrupt state.
2. **Three different checks:**
   - **Build check**, about the *artifact*: does the module compile for the target, and does the built file export the expected functions with the expected signatures, plus memory? Verified by inspecting the `.wasm` file.
   - **Protocol check**, about the *conversation at run time*: do this host and this module agree on an interface version, and therefore on message and memory layouts? Verified by the handshake before any exchange.
   - **Deployment check**, about *what users actually receive*:
     - correct paths;
     - `application/wasm` MIME type;
     - cache headers or versioned file names, so host and module always come from the same release;
     - required browser features available.

     Verified by loading the deployed URL in a real browser.
3. **Why compatibility comes first:** a shared memory layout has **no meaning without its version**. The version defines which fields exist, their order, sizes, offsets and byte order.
   - Reading a version-1 layout with version-2 rules turns arbitrary bytes into "lengths" and "offsets". That can index past buffers, corrupt state or crash, and it shows up as a confusing symptom far from the cause.
   - The only field whose meaning is stable across versions is the version itself, at a fixed location. So: check it first, then decode with the matching decoder.

### Discussion question

**Because every other byte is interpreted according to the version.**

Until host and module agree on it, any length, offset or count read from shared memory is meaningless. It may be in bounds and wrong, or far out of bounds. Acting on it can:

- read or write the wrong object;
- trap;
- silently corrupt the module's state;
- turn "old cached module" into a mysterious rendering bug instead of a clear error.

**The safe protocol:**

1. Read the version from a location that never changes.
2. Accept or reject it.
3. Only then decode, using the decoder for that version.

## week-26

### Check your understanding

1. **Why no default axis:** a zero vector **has no direction**, so there is no correct unit vector to return.
   - A default axis such as `+x` would be a made-up answer that looks valid. A stationary object would suddenly face `+x`, and a degenerate triangle would get a plausible-looking normal. The bug becomes invisible.
   - Returning `nil` forces the **caller** to apply a policy that fits its context: keep the previous facing, skip the light contribution, or drop the triangle.
2. **Flipping `motion.x`:** `(-3, 4, 0)` normalizes to `(-0.6, 0.8, 0)`, so the projection onto `right` is **approximately −0.6**.
   - The magnitude is the same, and the sign shows the motion now points partly against `+x`.
3. **Wrong lighting from correct math:** normals are often built with a cross product of two triangle edges. Under the other handedness, or with the other winding order, the same formula yields a normal pointing **into** the surface instead of out of it.
   - The dot product with the direction to the light is then computed correctly, but on a vector that points the wrong way.
   - Lit faces get negative values that clamp to 0 and look dark, while faces turned away appear lit.
   - The arithmetic is right; the convention is mixed.

### Discussion question

**Zero-length input is a normal case, not an exotic one.** A stationary object has zero velocity, two coincident points have a zero difference, and a degenerate triangle has a zero cross product.

**Without a deliberate policy,** dividing by a zero length produces NaN or infinity. These **propagate silently**: through transforms, physics and shading, until geometry disappears or flickers far from the cause, often frames later.

**A deliberate policy means:**

- **Report it in the type:** return an optional (or throw), so callers can't miss the case.
- **Keep the fallback at the call site,** where its meaning is known: keep the last direction, skip the contribution, drop the primitive.
- **Choose "near zero" from the scene's units:** what counts as too short depends on scale, so pick a documented threshold rather than a copied magic epsilon.

## week-27

### Check your understanding

1. **Why the direction doesn't move:** with column vectors, `M * v` adds the matrix's columns weighted by the vector's components. The fourth column, which holds the offset `(2, 3, 4)`, is multiplied by **w**.
   - A direction has w = 0, so the offset contributes nothing.
   - That is exactly right: a displacement such as "1 unit to the right" doesn't depend on where the origin is, so moving the origin must not change it.
2. **The order:** `projection * view * model * vertex`.
   - It reads right to left: **model** first (object to world), then **view** (world to camera), then **projection** (camera to clip space).
3. **Dividing before clipping:** a triangle that crosses the camera plane has a vertex with **w ≤ 0**.
   - **w < 0** (behind the camera): dividing flips the signs of x and y. The vertex lands mirrored on the opposite side of the screen, and the edges connecting it become huge streaks across the image.
   - **w = 0**: it divides by zero and produces infinities.
   - Interpolation between such vertices is meaningless.

   Clipping in clip space first cuts the triangle at the near plane, creating new vertices that all have w > 0. Only then is the division safe.

### Discussion question

**The sign and size of w.** Dividing `(x, y, z, w)` by w maps both `(x, y, z, w)` and `(−x, −y, −z, −w)` to the **same** normalized point. So after dividing, a vertex behind the camera can't be told apart from its mirror image in front of it, and a vertex with `w = 0` has no result at all.

Clipping also needs the undivided values:

- Its inequalities, such as `−w ≤ x ≤ w` and `0 ≤ z ≤ w`, are written in clip space, where they hold for every vertex.
- Cutting an edge at a plane uses **linear** interpolation, and that is only valid **before** the nonlinear division.

Perspective-correct attribute interpolation also relies on the per-vertex `w`.

## week-28

### Check your understanding

1. **Reconstructing p:** `0.5·(0,0) + 0.25·(2,0) + 0.25·(0,2) = (0 + 0.5 + 0, 0 + 0 + 0.5) = (0.5, 0.5)`, which is exactly `p`.
   - The weights also sum to `0.5 + 0.25 + 0.25 = 1`.
   - All are positive, so `p` lies strictly inside the triangle.
2. **A sample on a shared edge** must be drawn **exactly once**: by one of the two triangles, never both and never neither.
   - A **shared-edge (tie-breaking) rule** chooses which one, based on the edge's orientation. The usual convention is the "top-left" rule: accept samples on top and left edges, reject them on bottom and right edges.
   - Both triangles see the same edge with opposite orientation, so exactly one of them accepts it.
3. **From the math helper:** the three weights, their signs (which side of each edge the sample is on), and detection of a zero-area triangle.
   - **From the rasterizer's coverage rule:** which sample positions are tested (for example pixel centers), whether a weight of **exactly 0** counts as inside (the tie-break), and the policy for degenerate or tiny triangles.

### Discussion question

**Each triangle decides its edge samples on its own,** and both choices that are "safe" for one triangle fail for the pair:

- **Strict `> 0` on every edge:** a sample exactly on the shared edge has weight 0 in **both** triangles. Both reject it, which leaves a **crack**.
- **`≥ 0` on every edge:** both accept it, which **double-covers** the edge. That shows up with blending or transparency.

**Rounding makes it worse.** If the two triangles evaluate the shared edge with different expressions or vertex order, a point on the line can come out as `−0.0000001` in both, which also leaves a crack.

**The fix is consistency across the pair:**

- compute the shared edge function identically, up to sign;
- apply one tie-break rule;
- ideally, use fixed-point vertex coordinates, so the decisions are exact.

## week-29

### Check your understanding

1. **0.2 is stored:**
   - 0.7 is less than ∞, so it is accepted and stored.
   - 0.2 is less than 0.7, so it is accepted and stored.
   - 0.5 isn't less than 0.2, so it is **rejected**.
2. **Greater-is-nearer (reversed-Z):**
   - The projection maps near to 1 and far to 0.
   - The comparison flips to `depth > stored`.
   - The clear value must become the new "farthest" value, **0** (or −∞).

   If the buffer were still cleared to `+∞`, no depth could ever be greater, so every fragment would be rejected and the screen would stay empty. The comparison, the clear value and the projection form one convention, and they must change together. Any equal-depth policy must flip with them.
3. **With w = (1, 1, 1):**
   - The numerator is `0.5·0·1 + 0.5·1·1 = 0.5`.
   - The denominator is `0.5·1 + 0.5·1 = 1`.
   - The result is **0.5**, identical to affine interpolation.

   Equal w's cancel out, which is why the perspective error only shows when depth varies across the triangle.

### Discussion question

Test each stage on its own, so a failure points at one stage:

- **Coverage only:** turn depth testing off, or give everything the same depth. Draw two triangles that share an edge and count how many times each sample is written. Every sample along the mesh should be written **exactly once**. Zero writes means a crack, two means double coverage.
- **Depth only:** use geometry whose coverage is trivially known, such as two overlapping full-screen quads at constant, different depths. Draw them in **both orders**. The nearer color must win in both orders, and a quad at **equal** depth must follow the documented tie policy. `DepthSurface.testAndWrite` can also be unit-tested directly with scripted sequences, with no rasterizer involved.
- **Interpolated depth:** at a few known samples, compare the interpolated depth against values computed analytically.

A visual "looks wrong" mixes all of these. Separate counts and buffers tell you which stage failed.

## week-30

### Check your understanding

1. **Creating a command buffer** makes an **empty container** for commands. Nothing is recorded and nothing runs.
   - **Encoding** then records commands into it.
   - **Committing** submits the finished buffer to its queue, and no more encoding is allowed after that. The GPU executes it **asynchronously, later**. Committed means "submitted", not "done".
2. **The buffer indices:** in Swift, `encoder.setBuffer(buffer, offset: 0, index: 0)`; in the shader, `device float* values [[buffer(0)]]`. Both use index **0**.
   - The per-thread `id` comes from `[[thread_position_in_grid]]`, which is filled in by `dispatchThreads`.
3. **What the caller waits for:** the command buffer's **completion**, either `waitUntilCompleted()` returning or the completed handler being called.
   - **What it must also check:** `command.status == .completed`, inspecting `command.error` otherwise. A buffer that finished with an error may hold partial or garbage results.
   - **Where it reads from:** storage the CPU can access, such as `.storageModeShared`. On Macs with discrete GPUs, managed storage also needs an explicit synchronization before the CPU reads (Week 31).

### Discussion question

**The command buffer's completion, with a successful status:** the completed handler runs, or `waitUntilCompleted()` returns, and `status == .completed`.

None of the earlier events establish it:

- **`endEncoding()`** only closes a pass;
- **`commit()`** only submits;
- **a scheduled handler** only means the work was scheduled.

And the result must be in memory the CPU can see. For a managed resource, that means after a blit synchronization that also completed.

## week-31

### Check your understanding

1. **The temporary pointer** from `withUnsafeBytes` points into the Swift array's storage, and it is only valid **inside the closure**. After that, the array may be mutated, moved or freed, so a returned pointer dangles.
   - **The Metal buffer is fine,** because `makeBuffer(bytes:length:options:)` **copies** the bytes into a new allocation that the `MTLBuffer` object owns. Its lifetime is managed by references to that buffer and is independent of the array.
2. **Inserting a scalar `flag`** (for example `UInt32`/`uint`) between the vectors, **on both sides consistently:**
   - `position` is at 0–15 and `flag` at 16–19.
   - `color` needs 16-byte alignment, so 12 padding bytes push it to **offset 32**.
   - The size becomes 48 and the **stride 48**.

   Swift and Metal agree on this. The existing preconditions (stride 32, `color` at 16) **fail**, which is their job: they force the contract to be updated deliberately.

   If only **one** side changes, the shader reads `color` from the wrong offset (from the flag and padding) and every record after the first from the wrong stride.
3. **Shared storage still races:** it gives both processors **access** to the same bytes, but no **ordering**.
   - If the CPU writes next frame's data while a committed command buffer that reads those bytes is still running, the GPU may see a mix of old and new values (torn data).
   - Overwriting is only safe after that command buffer **completes**. In practice that means rotating several buffers and gating reuse with a semaphore (Week 34).

### Discussion question

**Element 0 starts at byte 0 in both layouts,** so a stride or offset mismatch can't show there.

The error grows with the index. Element `i` is written at `i × 16` and read at `i × 12`, so it drifts by `4 × i` bytes. Record 1 is already wrong, and the error gets worse further on. Likewise, a field at offset 0 looks right even when later fields are misplaced.

So "the first one looks right" proves almost nothing. Test with **distinct sentinel values** in several records, including the **last** one, and read back every field.

## week-32

### Check your understanding

1. **257 elements with groups of 256:** that needs `257 / 256 + 1 = 2` groups, which is **512 threads**.
   - **257 are valid**, with indices 0…256.
   - **255 are extra**, with indices 257…511.
2. **Why the early return doesn't carry over:**
   - **Barriers:** a threadgroup barrier requires **every thread in the group to reach it**. A lane that returned early never arrives, so the others wait for it. That is undefined behavior: a hang, or synchronization that silently doesn't happen.
   - **Garbage slots:** the returned lane never writes its `scratch` slot, so the reduction would add whatever garbage is in it.

   In elementwise work no thread depends on another, so leaving early is harmless. In a reduction, the extra lanes must stay and contribute the **identity** value, 0.
3. **A test that exposes a missing barrier:**
   - Use inputs whose correct sums are **exact** in floating point: all `1.0`, or small integers. Then any deviation is a real error, not rounding.
   - Use counts that **aren't** multiples of the group size.
   - Run the kernel **many times**, and with the largest group size.

   A missing barrier is a data race, so results vary from run to run and are occasionally wrong. Repeated runs compared against the exact expected partial sums catch it. Metal's shader validation and the GPU debugger help find the line.

### Discussion question

**Elementwise threads are independent:** an extra thread that leaves early affects no one.

**A barrier-based reduction is a group activity:**

- **Every barrier must be reached by every thread in the group.** Lanes that return early leave the rest waiting at a barrier they can never pass, which is undefined behavior, typically a hang or broken synchronization.
- **Missing slots corrupt the sum.** The early leavers never write their scratch slots, so other lanes read garbage in the folding rounds.

The fix is to keep every lane in the loop. Lanes without data load the **identity value** (0 for a sum) and take part in every round.

## week-33

### Check your understanding

1. **Why `.store` matters:** the store action decides whether the pass's results are **written back** to the texture's memory when the pass ends.
   - Apple GPUs render into on-chip tile memory. With `.dontCare`, those results may simply be discarded.
   - A later pass that samples the texture, or a blit readback, would then see undefined contents, even though the drawing itself was correct.
2. **The format is chosen by the pipeline state,** through `MTLRenderPipelineDescriptor.colorAttachments[0].pixelFormat`, which is fixed when the pipeline is created.
   - **The actual texture is chosen by the render pass descriptor,** through `colorAttachments[0].texture`.
   - That texture's format must match the pipeline's declared format.
3. **Before a CPU test can read a private texture:**
   1. Render with `storeAction = .store`.
   2. In the same command buffer, after the pass, **blit** the texture into a buffer the CPU can read (shared storage).
   3. End encoding, then **commit**.
   4. **Wait for completion** and check `status == .completed`.
   5. Read the bytes using the buffer's row layout: `bytesPerRow`, RGBA order for `rgba8Unorm`.

### Discussion question

**Read back at least two pixels with known expected values:**

- **One outside the geometry** must equal the **clear color**. That proves the clear and the store worked.
- **One inside the geometry** must equal the **draw color**. That proves the draw worked.

Reading the two together:

| Outside pixel | Inside pixel | Meaning |
|---|---|---|
| Clear color | Clear color | The **draw** failed (viewport, culling, coordinates or vertex data) |
| Garbage or unexpected | Anything | The **clear or store** failed |
| Clear color | Draw color | Both worked |

**Use a distinctive clear color** such as magenta, not black. Black is also what an uninitialized texture, a failed shader or a missing store can produce, so it can't distinguish those cases.

## week-34

### Check your understanding

1. **Two overlapping frames on separate slots:**
   ```text
   CPU:  [encode F1 → slot 0][encode F2 → slot 1][wait…]       [encode F3 → slot 0]
   GPU:                     [run F1, reads slot 0][run F2, reads slot 1]
   events:                                       ▲ F1 complete → slot 0 released ──┘
   ```
   The CPU prepares F2 while the GPU runs F1. Neither touches the other's slot. F3 reuses slot 0 only after F1 has completed.
2. **Cycling the index without waiting:** there are three slots, the CPU is fast and the GPU is slow.
   - Frames A, B and C are committed to slots 0, 1 and 2, and A is **still running** on the GPU.
   - Frame D computes `3 % 3 = 0` and writes its uniforms into slot 0 **while the GPU is reading A's**.
   - A renders with D's data, or with a torn mix of both. The symptoms are flicker, objects jumping and intermittent glitches that disappear when the debugger slows things down.
3. **Leaking a slot:** the frame acquires a slot (`inFlight.wait()`), then an error path exits **without returning it**. For example:
   - `makeCommandBuffer()` fails and nothing signals;
   - encoding throws;
   - the command buffer is never committed, so its completion handler never runs.

   Each such error permanently lowers the semaphore's count. After `N` of them, `wait()` blocks forever and rendering stops with no crash and no error. The fix is to release the slot on **every** path: signal on early exit, or use `defer` until ownership passes to the completion handler.

### Discussion question

**The completion of the command buffer that last used the slot.** That is its completed handler running: the GPU has finished every read and write of that slot's resources. The handler signals the semaphore, or releases the slot.

A modulo calculation only *names a candidate*. It doesn't know whether the GPU is done with it.

Completion even with an error status still means the resources are no longer in use. Check the status separately, to report the failure.

## week-35

### Check your understanding

1. **A faster median and worse responsiveness:** the median describes the **typical** frame. Responsiveness is felt in the **tail** (p95, p99, the maximum) and in **latency**. An optimization can:
   - make most frames faster while adding occasional long hitches, for example by batching work, compiling shaders on first use or spiking allocations, so the median improves while the p99 and the maximum get worse;
   - raise throughput by letting **more frames run ahead**. Each frame then takes longer from input to screen, so the app feels laggier even though frames are cheaper.
2. **Evidence for "bandwidth-bound":** **hardware counters from the profiler on the target device.** They should show:
   - memory or texture bandwidth near that GPU's practical peak;
   - the memory or texture unit reported as the limiter;
   - shader arithmetic utilization comparatively low.

   Back that with an **experiment**: reducing the bytes moved (smaller pixel formats, lower-resolution textures, fewer attachments) should speed the pass up roughly in proportion, while reducing arithmetic should barely matter. Without device counters it is only a guess.
3. **Checking the image is unchanged:** render the **same deterministic inputs** before and after the change, then **read back the outputs** and compare pixels.
   - Either require exact equality, or define a tolerance in advance, such as maximum per-channel difference or PSNR, and report it.
   - Keep reference images for several scenes, including edge cases: depth ties, blending, extreme values.
   - A speedup only counts if the image is unchanged, or the difference is understood and accepted.

### Discussion question

**GPU execution time itself.** That means GPU timestamps such as `gpuStartTime`/`gpuEndTime`, or the profiler's per-pass timings, for **both** the baseline and the candidate.

- **CPU-side times don't count:** encoding or `commit()` durations show only how quickly work was *queued*.
- **Comparable conditions:** the same device, settings and warm-up state.
- **A distribution:** many samples with percentiles, not one number.
- **A correctness check:** that the output is unchanged.

Without these, a claim of "faster on the GPU" isn't supported.

## week-36

### Check your understanding

1. **Flipping the light:** with `towardLight = (0, 0, -1)`, `n·l = −1`, which clamps to **0** and gives `Optional(0.0)`. The surface faces away from the light and receives no diffuse light.
2. **Encoded values aren't light:** sRGB values are a **nonlinear encoding** of intensity, roughly a 2.2 gamma curve chosen for display and perception. Light adds **linearly** in physical intensity.
   - Two encoded `0.5` values are each about `0.214` in linear terms. Physically together they make about `0.428` linear, which encodes to about `0.686`.
   - Adding the encoded numbers gives `1.0`, full white, which is far too bright.

   Decode to linear, add, then encode once.
3. **Exactly once, at the very end, done by the hardware.** The shader outputs **linear** values, and writing them to an sRGB-format attachment (for example `.bgra8Unorm_srgb`) encodes them automatically.
   - The shader must **not** call `linearToSRGB` as well, or the image is encoded twice and looks washed out and too bright.
   - All blending and post-processing happen in linear space before that final write.

### Discussion question

**Coordinate spaces:** `n·l` equals the cosine of the angle between the surface and the light only if both vectors are measured **in the same basis**.

If the normal is in object space and the light direction in world or view space, the numbers are still multiplied and summed, but the result has no geometric meaning:

- rotating the object leaves its shading frozen, as if the light rotated with it;
- moving the camera makes highlights swim.

Both vectors must be brought into one common space (world or view) before the dot product. Positions and directions use the model or view matrix, normals use the **inverse transpose**, and both are renormalized.

## week-37

### Check your understanding

1. **A ray parallel to a face, starting outside that slab.** Take origin `(2, 0, 0)`, direction `(0, 1, 0)` and the box `[−1, 1]³`.
   - On the x axis the direction is 0, so the ray's x coordinate is `2 + t·0 = 2` **for every t**.
   - 2 is outside `[−1, 1]`, so the ray is never inside the x slab, and the function returns `false` immediately.
   - No division is needed because the answer doesn't depend on t. Dividing would be risky anyway: `(lo − o) / 0` is ±∞, and if `o` were exactly on a plane it would be `0 / 0 = NaN`, which makes every later comparison false.
2. **A containment check over the whole tree.** After building or updating the hierarchy, assert `parent.contains(child)` for **every** node and child, and that each leaf's box contains its primitives' bounds.
   - A complementary end-to-end test: for many random rays, compare BVH traversal hits with a **brute-force** test against every primitive. Any missing hit points to a bound that is too small.
3. **A false negative** says "miss" when the ray actually hits something inside. Traversal skips that subtree, and the primitive **silently disappears**: a wrong image or a missed collision, with no error.
   - **A false positive** only means testing a few primitives that turn out not to be hit. The result is still correct; it just costs some extra work.

### Discussion question

**A definite miss.** The ray's coordinate on that axis never changes, so it can never be between that slab's two planes for **any** `t`. The intervals can't overlap however the other axes behave.

The test should return "no hit" right away, without computing any plane-crossing distances, which would require dividing by zero.

The opposite case, parallel with the origin **inside** the slab, places no constraint on that axis, and the test continues with the others.

## week-38

### Check your understanding

1. **What `CountingRenderer` can and can't show:** it only records how many points it was **handed**.
   - It **does** verify the caller's side of the contract: a snapshot is produced, it has the expected number of points and sequence, it is submitted under the right isolation, and errors propagate.
   - It **doesn't** prove anything about Metal. It never encodes commands, touches the GPU or produces pixels. Proving Metal output needs a test of the **real** Metal renderer with a pixel readback (Week 33).
2. **The composition root,** the application layer, chooses it. For example, the app's entry point picks the Metal renderer or the software renderer by platform or configuration and injects it. The core never knows which concrete renderer is in use.
3. **When `submit` returns early,** the contract must expose **completion** or remove the dependency. Options:
   - **Report completion:** return a frame ticket or token that completes later, take a completion handler, or make `submit` `async` and resume only when the frame's resources are free.
   - **Own the data:** the renderer copies the snapshot into **its own** pacing-managed resources (Week 34), so nothing the caller holds needs to wait. Because `FrameSnapshot` is an immutable value, this is the natural choice here.

   Either way, the doc comment must say which ownership rule applies.

### Discussion question

**An end-to-end observation through the real implementations,** with known input and an output checked against it. For example:

1. The core produces a versioned snapshot with a point at a known position.
2. The real software renderer consumes it.
3. A pixel readback shows that exact pixel lit, and a mismatched version is rejected with a clear error.

Equivalently: a canonical encoding written by one module and decoded by the other reproduces the same state bytes.

What isn't enough:

- That both modules compile against shared types.
- That each passes tests against its own test doubles.

Agreement is shown only when data actually flows across the boundary and comes out meaning what the producer intended.

## week-39

### Check your understanding

1. **Why relative tolerance fails near zero:** relative error divides the difference by the magnitude, `|a − b| / max(|a|, |b|)`. Near zero that magnitude is tiny, so even pure rounding noise becomes a **huge relative error**.
   - `0` vs `1e-9` is a 100% difference.
   - If the expected value is exactly 0, **every** nonzero result fails, however small.

   Values near zero need an **absolute** tolerance that says how close to zero is close enough.
2. **Bugs a mean pixel error hides:** anything wrong in **only a few pixels**. Averaged over a million pixels, the mean barely moves. Examples:
   - a crack along a shared triangle edge (Week 28);
   - a single NaN pixel that renders black, or "fireflies";
   - a small z-fighting patch;
   - a missing or misplaced small object;
   - a wrongly colored icon.

   The maximum channel error and the count of pixels over tolerance expose them.
3. **Minimum evidence for "equivalent output on this CPU and this GPU":**
   - **The run itself:** the exact revision (commit) and the exact inputs, meaning scene version, seed and tick count.
   - **The environment:** CPU and GPU model, OS, toolchain and build flags.
   - **State:** an **exact** match of the canonical state bytes, or their hashes.
   - **Image:** the same resolution, pixel format, color space and alpha convention on both sides. Report the **maximum channel error and the pixel count over a tolerance documented in advance**, not a single "pass".
   - **An oracle:** at least one **analytical** case with an independently known answer, because two backends can share a bug.
   - **Confirmation that the tests ran.** A skipped test is not evidence.

### Discussion question

**Compare exactly:**

- integer and fixed-point simulation state, and its **canonical encoding** (or a hash of it);
- counts, IDs and sequence numbers;
- decoded file or network formats;
- integer-only pipelines with defined rounding.

Any difference in these is a real bug.

**Compare approximately,** with a stated reason for each tolerance:

- **Floating-point math across hardware or compilers.** Fused multiply-add, different operation orders (as in GPU reductions, Week 32), and differing math-library implementations all move the last bits. Justify the tolerance in ULPs or from a known error bound for the algorithm.
- **8-bit image output.** Quantization and rounding justify **±1** per channel.
- **Rasterization at edges and texture filtering.** Rules legitimately differ between implementations. Bound and count the pixels affected.

Each tolerance should be **as tight as its justification allows**, decided **before** looking at the results, and reported with the actual maximum observed.

## week-40

### Check your understanding

1. **A claim and its counterexample.** Your claim depends on your project. A model using Week 09's decoder:
   - **Claim:** "`decodeMessage` never returns a `Message` whose payload length differs from the length field in the input, and it rejects every truncated prefix of a valid message."
   - **Counterexample that would disprove it:** any input for which `decodeMessage` succeeds and `payload.count` differs from the declared length, or any strict prefix of a valid message that decodes successfully.

   A good claim is narrow enough that **one** concrete input could break it.
2. **What another developer needs to reproduce the check:**
   - **The code:** the exact **source revision** (commit hash) and a clean checkout, with dependencies pinned (`Package.resolved`).
   - **The environment:** **toolchain version, OS, architecture**, and the device if it matters.
   - **The command:** the **exact command and flags**, for example `swift test --filter TruncationTests -c release`, plus any environment variables or seeds.
   - **The inputs:** the **fixture set**, with its location and a content hash.
   - **The expected result:** what observation counts as success, for example "N/N prefixes rejected", and where the log or artifact is stored.
3. **Why the hardware check stays "not run":** the CPU model checks a **different implementation in a different environment**. Errors that only exist on the GPU path can't show up there:
   - layout and stride mismatches (Week 31);
   - missing barriers (Week 32);
   - synchronization and pacing bugs (Week 34);
   - driver and precision differences.

   Marking the hardware check "passed" would record evidence that doesn't exist. "Not run" keeps the release honestly **unresolved** and names the next action: run it on the hardware. The CPU pass remains valid evidence for the **CPU path only**.

### Discussion question

**Everything needed to rerun the check independently and get the same observation,** without asking you:

- **The claim:** stated precisely, with the counterexample that would disprove it.
- **The revision:** the exact source revision, with dependencies pinned.
- **The environment:** OS, architecture, device and toolchain version.
- **The procedure:** the exact commands and flags, and the inputs (fixtures, seeds, scene versions) with content hashes.
- **The result:** what was observed (counts, maximum errors, hashes), where the raw log or artifact is stored, and what result would have meant failure.
- **The gaps:** an explicit list of checks that were **not run**, and why.

If any of these is missing, the claim rests on trust instead of evidence.

## week-41

### Check your understanding

1. **Same struct, different position.** `BranchingParent` writes `Counter` in the two branches of an `if`. The resulting conditional type has two slots, so the counter in the `true` branch and the one in the `false` branch are **different identities**. Flipping the toggle ends one identity, which discards its `@State` storage, and creates the other with a fresh `count = 0`.
   - `ModifierParent` has a single `Counter` at a single position. Flipping the toggle only changes the font value passed to the same identity, so its storage, and the count, survive.
   - In both parents a new `Counter` struct is created on every body run. That is irrelevant: state follows identity, not the struct.
2. **`.id(_:)` for deliberate resets.** It is the right tool when "new input means start over" is the intended rule. Examples: a form that must clear when a different record is selected, or a detail view keyed to the selected item's ID.
   - It resets everything attached to the identity, not just `@State`:
     - `.task` work is cancelled and started again;
     - focus is lost;
     - scroll positions inside reset;
     - `@StateObject` and `@State`-held models are recreated;
     - insertion and removal transitions play.
3. **What `AnyView` loses.** A `@ViewBuilder` returns a concrete type such as `_ConditionalContent<Text, Image>`. SwiftUI knows statically which slots exist and can match each branch's identity across updates.
   - `AnyView` hides the wrapped type. When the wrapped type stays the same, SwiftUI can still compare the contents. When it changes, nothing can be matched, so the whole subtree is replaced.
   - The erasure also adds a dynamic check and removes structure SwiftUI would otherwise use.

### Discussion question

**Where `@State` lives:** in storage that SwiftUI keeps in its own long-lived graph, attached to the view's **identity**. The view struct holds only a handle to that storage. That is why recreating the struct many times per second doesn't reset anything, and why the initial value expression is ignored after the first appearance.

**When it is discarded:** when that identity disappears from the view hierarchy. That happens when:

- the branch containing it is no longer taken;
- its `ForEach` element is removed;
- its explicit `.id` changes;
- an ancestor's identity ends.

The struct's own lifetime plays no part. Since SwiftUI's graph is private, this is Apple's published model of the behavior, not something you can inspect directly. But `_printChanges()` and experiments like the three parents confirm it.

## week-42

### Check your understanding

1. **The child shows 5, then its own increments, never 9:**
   1. On first appearance, `State(initialValue: 5)` creates the storage, and it shows 5.
   2. When the parent changes `initial` to 9, the child struct is recreated, and its initializer runs `_value = State(initialValue: 9)`. But storage already exists for that identity, so the new initial value is discarded. It still shows 5.
   3. Tapping +1 changes the child's storage to 6.

   The parent and child now hold two different values for one concept.
2. **The truth is `celsius`:** the only stored value. Fahrenheit is derived on every read (`c × 9/5 + 32`) and converted back on every write (`(f − 32) × 5/9`).
   - Dragging the Fahrenheit slider writes Celsius values that may not be "round", for example 21.11…, because the conversion isn't exact in steps of whole degrees.
   - Precision is preserved because nothing is rounded in storage. Only the displayed text rounds, with `.fractionLength(1)`.
   - The sliders can never disagree, because both read the same stored number.
3. **Why `ForEach($tasks)` is safer:**
   - `ForEach(tasks.indices)` with `$tasks[i]` binds each row to a **position**. After a deletion, a row that is still on screen during the update can read or write an index that is now past the end, which crashes. Or it writes into the element that slid into its position.
   - `ForEach($tasks)` produces bindings that locate each element by its **ID**, so each row reads and writes its own element even when others are inserted, removed or moved.

### Discussion question

**A draft in the form's `@State`:**

- **Easy:** Cancel, which simply discards the draft. Validation before saving. An explicit Save that commits once. Nothing else on screen changes while the user types.
- **Hard:** keeping the draft in sync if the model changes underneath it, for example a sync from another device. You must decide whether to overwrite the draft, merge, or warn. There is also a second copy of the truth to manage on purpose.

**A binding to the model:**

- **Easy:** live updates everywhere, and no copy to keep in sync.
- **Hard:** Cancel, because you need to snapshot and restore. Validation, because invalid intermediate values are already in the model, and may be saved or synced. Avoiding expensive work on every keystroke.

**Rule of thumb:** use a draft when edits need an explicit commit or cancel, and bindings for direct manipulation such as toggles, sliders and in-place renames. When you use a draft, name it as one and commit it in exactly one place.

## week-43

### Check your understanding

1. **Which mutations invalidate the body:**
   - **Appending a book: yes.** The body read `books` through `books.count`, and appending mutates the `books` property.
   - **Changing the filter: yes.** It was read directly.
   - **Setting an `@ObservationIgnored` property: no.** The registrar never reports it.
   - **Changing one book's title in place: yes**, because `Book` is a struct. `library.books[0].title = …` mutates the `books` property of the library, which the body read.

   If `Book` were an `@Observable` class, changing a book's title would not invalidate this body, which never read any book's `title`. It would only invalidate views that did.
2. **Re-registering `onChange`:**
   - **Why it must re-register:** `withObservationTracking` is a **one-shot** registration. It records the properties read during `apply`, and after the first change to any of them it calls `onChange` once and drops the registration. To keep observing, you must call it again.
   - **Why the new value isn't visible:** `onChange` is called with **will-set** semantics, before the mutation is stored. Reading the property inside `onChange` would return the old value. The handler therefore schedules work for later, such as a `Task` on the main actor, which reads the new value and registers again.
3. **`Observations` vs `onChange(of:)`:**
   - **`onChange(of:)`** reacts to a value inside a view's lifetime: it compares the value across updates and runs an action. It suits UI reactions such as scrolling when a selection changes.
   - **`Observations`** is an async sequence. It works **outside views**, in models, services and tasks, and keeps running as long as the consuming task does. It emits the initial value, then coalesces changes made within one transaction into one value.

   Use `Observations` for model-level pipelines such as persisting, syncing or logging, or for an async loop owned by a `.task`. It requires OS 26 or later.

### Discussion question

**What changes:** update granularity goes from **per object** to **per property per instance**.

- With `ObservableObject`, any `@Published` change sends `objectWillChange` and updates every observing view.
- With `@Observable`, only views that **read** the changed property update.

The result is fewer updates, and `@Published`, `@ObservedObject` and `objectWillChange` plumbing disappears.

**Bugs the migration can expose or create:**

- **Views relying on incidental updates.** A view that displayed a value it never read through the model, for example by caching it in a local variable or a formatter, used to refresh on any change and now won't.
- **Code that subscribed to `objectWillChange` for side effects.** That signal no longer exists. It needs `withObservationTracking`, `Observations` or `didSet`.
- **`@StateObject` becoming `@State`.** `@StateObject` takes an autoclosure and creates the object once. `@State`'s initial expression is evaluated on every view initialization, and only the first result is kept, so expensive or side-effecting initializers now run repeatedly.
- **Passing models into `@State` in child views.** The child keeps the first instance it receives.
- **Nested observable classes.** Changes to a nested object's properties invalidate only views that read those properties. That is usually what you want, but surprising if you expected the parent object to "change".

## week-44

### Check your understanding

1. **What can be compared:** stored properties with value semantics and well-defined equality, such as strings, numbers, structs of those, and `Equatable` types. SwiftUI can compare these between the old and new view values and skip the body when they are equal.
   - **Closures** can't be compared meaningfully. Two closures with the same code are not "equal", and a new closure is created whenever the parent's body runs.
   - So a child with a closure property often looks changed and re-runs its body. Conforming to `Equatable` (comparing only the data) with `.equatable()`, or moving the action out of the child, avoids that.
2. **One keystroke in the original version:**
   - The search binding writes `query`.
   - The parent's body, which read `query`, is invalidated and runs: it **filters and sorts all 1,000 products** and builds the rows.
   - SwiftUI compares each row's new value with its old one. Rows whose product didn't change skip their bodies; new or changed rows run theirs.
   - Then layout and rendering run for what changed.

   The dominant cost is the filter and sort inside the parent's body, every keystroke.
3. **In the improved version:** the sort runs in `Catalog.recompute()`, which is called from `query`'s `didSet` and from `replaceProducts`. That is **once per change of the query or the data**, not once per body evaluation.
   - Other reasons the list's body might run, such as an environment change, now only read the stored `visible` array.

### Discussion question

**An extra body evaluation matters only if it costs something the user can feel:**

- it pushes the main thread past the frame budget (about 8 ms at 120 Hz) during an interaction, causing a hitch;
- it repeats expensive work such as sorting, decoding or formatting;
- it causes side effects.

Building a few small view structs is cheap, so the count alone is not evidence.

**Evidence that it matters:**

- a hitch or long-update report in Instruments, from the SwiftUI instrument or the Hitches instrument, pointing at that body;
- Time Profiler samples inside the body's work;
- a measurable difference in frame times or responsiveness after removing it, in a release build on a device, with realistic data.

Without that evidence, prefer the clearer code.

## week-45

### Check your understanding

1. **With a 200 pt proposal:** available width is 200 − 8 = 192.
   - The image, the least flexible child, is offered 192 / 2 = 96 and takes 100. It ignores the proposal because it isn't resizable.
   - The text receives what remains: 192 − 100 = **92 pt**, and wraps or truncates to fit.

   The HStack reports 100 + 8 + 92 = 200 wide.
2. **What happens on screen:** the layout reports its ideal width even when proposed less. Its parent, say a 300 pt screen holding a layout that wants 420, places it anyway.
   - The content overflows its bounds, typically centered, so it is clipped by the screen edges or overlaps neighbours. Layout itself doesn't clip.
   - Fixing it belongs to whoever chose this layout for a space that is too small:
     - wrap it in a horizontal `ScrollView`;
     - choose a different layout with `ViewThatFits` or `AnyLayout` (Week 46);
     - or make the layout honor narrower proposals by shrinking cells and proposing the cell width to children.
3. **`.fixedSize()` vs `.frame(width:)`:**
   - **`.fixedSize()`** proposes `nil`, the ideal size, to the text. The text reports its single-line ideal width and doesn't wrap, even if that is wider than the screen.
   - **`.frame(width: 200)`** proposes exactly 200 to the text and reports 200 to its own parent. The text wraps or truncates to fit 200, and the frame keeps that width whatever the text chose.

   One lets the content decide; the other imposes a size.

### Discussion question

**The child decides.** The parent proposes a size, the child chooses its own size in response (and may ignore the proposal entirely), and the parent then places it.

**When the child's choice doesn't fit, the parent can:**

- **propose differently:** a smaller or flexible frame, or `fixedSize` along one axis;
- **adjust priorities:** `layoutPriority` gives a sibling space first;
- **constrain how the child draws:** `.resizable()` plus `.scaledToFit()` for images, `.lineLimit` and `.minimumScaleFactor` for text;
- **clip it:** `.clipped()`;
- **make it scroll:** wrap it in a `ScrollView`;
- **replace it:** choose a different layout or alternative with `ViewThatFits` or `AnyLayout`.

What a parent can't do is set the child's size directly. Even `.frame(width:)` only sets the frame's own size, and the child may overflow it.

## week-46

### Check your understanding

1. **What `AnyLayout` preserves:** the **identity of the children**. With `AnyLayout`, there is one container whose layout value changes, so the image and `NameField` stay at the same positions in the hierarchy. Their state (typed text), focus and running tasks survive, and with `withAnimation` they **move** from the old arrangement to the new one.
   - With `if`/`else`, the horizontal and vertical stacks are different branches, so every child is a new identity. The text resets, focus is lost, tasks restart, and the change cross-fades instead of moving.
2. **Which child `ViewThatFits` shows:**
   - **150 pt:** child 2. The first (200) doesn't fit, the second (120) does.
   - **90 pt:** child 3, the only one that fits (50).
   - **40 pt:** none fits, so it shows **the last child**, child 3, anyway. That child then truncates, wraps or overflows, depending on its modifiers.
3. **`ViewThatFits` vs `AnyLayout`:**
   - **`ViewThatFits`** is **content-driven**: the right form depends on the content's own size, such as a full label, a short label or an icon. It suits **stateless** alternatives, because each alternative is a separate identity.
   - **`AnyLayout`** is **container-driven**: the decision comes from outside, such as a size class, a measured width or Dynamic Type, and the children contain state that must survive, or should animate between arrangements.

### Discussion question

**Why the ternary fails:** `HStack { … }` and `VStack { … }` are different types (`HStack<Content>` and `VStack<Content>`), and a ternary needs one type, so it doesn't compile.

- Wrapping both in `AnyView` compiles, but when the wrapped type switches, SwiftUI can't match the old subtree with the new one, so it replaces it and the children lose their state.
- An `if`/`else` compiles too, but its two branches are two identities.

**What `AnyLayout` changes:** only the container's **layout algorithm**, the value that computes sizes and positions. The container keeps one type (`AnyLayout`) and one position, and its children keep theirs. Identity is untouched; the arrangement is just a different parameter.

## week-47

### Check your understanding

1. **The reader and the text:** the `GeometryReader` is fully flexible, so it takes **all the space the `VStack` offers it**. That is the full 400 pt width, and all the height left after its siblings; with no siblings, the full 800 pt.
   - The `Text` inside is placed at the reader's **top-leading corner**, not centered, at its own ideal size.
   - The reader reports the large size, which pushes siblings away.
2. **Writing a measured size from inside `body`:** that changes state **during a view update**, which SwiftUI warns about ("Modifying state during view update"). It schedules another update, and if the new state changes the layout being measured, it can loop or oscillate.
   - `onGeometryChange` runs **after layout**, outside body evaluation. It compares the transformed value with the previous one and calls the action only when it changes, so a stable layout produces one call, not an endless chain.
   - It still can't save you from a genuine dependency cycle. Measure values that don't depend on what you write.
3. **When to use a preference:** when the **parent** needs a value combined from **several children**, or needs it without the children knowing about the parent's state.
   - Preferences flow up and combine with `reduce`, for example "the tallest card". Anchor preferences let the parent resolve positions in its own coordinate space.
   - `onGeometryChange` is simpler when a view stores its own measurement, or one known child's size, in state that it, or its parent through a binding, owns.

### Discussion question

**Most of the time, a view doesn't need to know its own size.** Layout already gives it a size and places it. Measuring creates a second channel of information, from layout back into state, that can form loops and makes the view's appearance depend on more than its inputs.

**What letting the container decide gains:**

- **Composability:** the same view works in any container.
- **One layout pass:** no second update caused by stored measurements.
- **Correct adaptation:** resizing, rotation and Dynamic Type just work.

Tools like `frame`, `Layout`, `containerRelativeFrame` and `ViewThatFits` express "relative to my container" without reading numbers.

**Views that do need their size** are those that **draw** according to it, such as charts, gauges and custom paths, or position-dependent effects. These use `GeometryReader` or `Canvas` to fill their space, or `visualEffect`, without feeding the measurement back into layout.

## week-48

### Check your understanding

1. **With `id: \.offset`, after deleting the first element:** the IDs are positions, so the old IDs `0, 1, 2` become `0, 1`.
   - SwiftUI concludes that the elements with IDs 0 and 1 still exist and that ID **2** was removed. So:
     - the **last** row animates out, although the user deleted the first;
     - the row now showing "B" has ID 0 and inherits "A"'s state, for example its expanded flag;
     - the row showing "C" inherits "B"'s.
   - Every row's state shifts by one.
2. **Why the indicator jumps:** a lazy stack doesn't measure rows it hasn't created. It **estimates** their sizes to compute the total content height and the scroll indicator.
   - As rows are created and measured, the estimate is corrected, so the content size changes and the indicator jumps or resizes.
   - It is most visible with rows of very different heights.
3. **When to choose `List`:** when you want platform list behavior: selection, edit mode, swipe actions, separators, section styles, the system's list appearance, and cell reuse from the platform's collection view.
   - Choose `ScrollView` + `LazyVStack` for custom layouts and appearance, such as chat bubbles, cards and mixed content, when you control styling completely.
   - Both are lazy. Both key state by row identity.

### Discussion question

**Stability:** the same element keeps the same ID across updates. That protects **continuity**:

- state stays with its element;
- insertions, removals and moves are detected correctly and animate the right rows;
- scroll position and focus stay attached to the right element.

**Uniqueness:** no two elements share an ID at the same time. That protects **correctness of the diff**: with duplicates, SwiftUI can't tell which element is which. Behavior is undefined, rows may show the wrong content or state, and SwiftUI logs a warning.

**The common failures:**
- positions as IDs break stability;
- `UUID()` generated in `body` breaks stability completely;
- `id: \.self` breaks stability when values change, and uniqueness when values repeat.

## week-49

### Check your understanding

1. **Size classes:**
   - **A typical iPhone in landscape:** horizontal **compact**, vertical **compact**. The largest iPhone models report regular width in landscape.
   - **An iPad app in Slide Over:** horizontal **compact**, vertical **regular**. The window is a narrow column, even though the device is an iPad.
2. **Why a sibling isn't invalidated:** environment reads create dependencies **per key, per view**. A view that never read `dynamicTypeSize` has no dependency on it.
   - When it changes, only views that read it update, plus whatever their changes cause.
   - The sibling still updates if it uses text styles whose rendering changes with the size. That happens through the text it displays, not through a body re-run caused by a dependency it doesn't have.
3. **What `@ScaledMetric` adds:** it scales **your own numbers**, such as icon sizes, spacing and paddings, along with the user's Dynamic Type size, relative to a text style.
   - A fixed constant stays the same while text grows. Icons then look tiny next to large text, and spacing feels cramped.
   - With `@ScaledMetric`, proportions are preserved at every size, including the accessibility sizes.

### Discussion question

**Size classes describe the space the app actually has, and the window is that space.** On iPad, the same device runs apps full screen, in Split View, in Slide Over and in resizable Stage Manager windows. Each gives a different width, and the width can change while the app runs. A layout keyed to the device would be wrong in most of those configurations. A layout keyed to the window's size class is right in all of them.

**What follows for testing:**

- Test each window size: full screen, every Split View proportion, Slide Over and small and large Stage Manager windows.
- Test **transitions between them while the app is running**, because state must survive layout changes (Weeks 41 and 46).
- Test both orientations.
- Previews with an explicit `horizontalSizeClass` environment cover the logic. Real multitasking on a device or in the Simulator covers the transitions.

## week-50

### Check your understanding

1. **Three tasks start and one request is sent:**
   - Task 1 ("s") is cancelled at t = 100 ms while sleeping; `Task.sleep` throws `CancellationError`.
   - Task 2 ("sw") is cancelled at t = 200 ms, also while sleeping.
   - Task 3 ("swi") sleeps until t = 500 ms, sends **one** request, and writes results if it hasn't been cancelled by then.
2. **Where the code after `await search(query)` runs:** on the **main actor**. The task closure inherits the view's isolation, `View` is main-actor isolated, and after each suspension the closure resumes on the actor it is isolated to.
   - So it can write `@State` directly. No hop is needed and there is no data race.
   - The awaited `search` itself may run elsewhere, depending on its own isolation.
3. **Why check cancellation after `search` returns:** cancellation is cooperative. If `search` doesn't observe cancellation, for example a custom API or a cache lookup that ignores it, it can **return normally after the task was cancelled**.
   - Without the check, a slow response for an older query would still write its results, possibly after newer results were shown, and replace them.
   - `try Task.checkCancellation()` right before writing ensures only a still-current task updates the UI.

### Discussion question

**Who owns it:** with `.task`, the **view's identity** owns the work.

- SwiftUI starts it when the view appears.
- It cancels it when the view disappears or the identity ends.
- With `.task(id:)`, it cancels and restarts it when the ID changes.

The work should end when its result is no longer wanted by that view.

**Work the view should not own:** anything that must finish or persist **independently of the screen**. Examples:

- saving a document or uploading a file;
- completing a purchase;
- syncing changes;
- writing to a database.

If the user navigates away, that work must continue, or be cancelled deliberately by the app's own policy, not by a view disappearing. It belongs to a model, service or actor that owns its tasks and exposes progress the view can observe.

## week-51

### Check your understanding

1. **Fully decoded:** 3000 × 2000 × 4 bytes = **24,000,000 bytes ≈ 22.9 MiB**.
   - **At 100 × 100 pt on a 2× display:** 200 × 200 pixels are needed.
   - Downsampled with a maximum dimension of 200 px, the 3:2 image becomes 200 × 133 for an aspect-fit decode: 200 × 133 × 4 ≈ **106 KB**.
   - For an aspect-*fill* square you may decode the short side to 200: 300 × 200 × 4 = **240 KB**.

   Either way, about 100–200 times less than the full decode.
2. **Why decode before reaching the main actor:** decoding a large image is CPU work that can take tens of milliseconds. Done on the main thread at first draw, it blocks the frame and causes a hitch while scrolling.
   - Decoding in the background, in the `@concurrent` loader, hands the main actor a ready bitmap.
   - `kCGImageSourceShouldCacheImmediately` makes ImageIO decode **at creation time**, on the thread that calls it, instead of deferring the decode until the image is first drawn, which would put it back on the main thread.
3. **What `AsyncImage` caches:**
   - **It does:** it downloads with `URLSession`, so responses can be stored in the shared **URL cache** (encoded bytes, subject to HTTP caching headers), and a repeated request may skip the network.
   - **It doesn't:** keep **decoded images in memory** across views or reappearances, so each appearance decodes again. It doesn't **downsample**. It doesn't let you control decoding or prioritization.

### Discussion question

**Where it lives:** in an image-loading **service** shared by the views, not in the views. Views come and go, and a cache that dies with each row is useless. An actor, or a type that wraps a thread-safe `NSCache`, works well. Views ask the service for an image at a size.

**What the key contains:** the **source** and the **decoded variant**: URL (or asset identifier), **pixel size** (the maximum dimension), and anything else that changes the bitmap, such as crop, content mode or color space. The same URL at 200 px and 1200 px are different entries. Using only the URL either wastes memory, by serving big images to thumbnails, or looks blurry, by serving thumbnails to full screen.

**Under memory pressure** it should **give memory back**:

- `NSCache` evicts automatically under pressure, and also respects cost limits if you report each image's byte size as its cost;
- clear or trim it on memory warnings and when the app goes to the background;
- keep encoded bytes in the disk URL cache, so an evicted image can be re-decoded cheaply instead of re-downloaded.

## week-52

### Check your understanding

1. **Removing the periodic observer:** the player **retains** the observer and calls its closure while time advances. Without `removeTimeObserver`:
   - the closure, and anything it captures, stays alive as long as the player;
   - updates keep arriving after the screen is gone;
   - removing it later from the wrong player is a programming error.

   **The token's owner** should be the object that owns the player's lifetime, here the `Playback` model, so registration and removal sit in `load`/`stop` next to each other.
2. **`status` vs `timeControlStatus`:**
   - **`status`** reports whether the item, or player, **can** play: `.unknown`, `.readyToPlay` or `.failed`. It is about loading.
   - **`timeControlStatus`** reports what the player is **doing**: `.paused`, `.waitingToPlayAtSpecifiedRate` (for example buffering) or `.playing`.

   Moving video means `timeControlStatus == .playing`. An item can be `.readyToPlay` while paused, or while waiting for more data.
3. **Why not one player per row:** each player with a current item holds **decoding and buffering resources**: hardware decoders, network buffers, memory. Those are limited.
   - A feed with a player per row multiplies memory and network use, can exhaust decoders, and starts loading for rows the user just scrolls past.
   - Share one player, or a small pool, and attach it to the visible or most-visible row. Rows that aren't playing show a poster image.

### Discussion question

**The lifetimes, from shortest-lived:**

- **The view struct:** recreated constantly; irrelevant to ownership.
- **The view's identity:** exists while the player screen is on screen.
- **The `Playback` model:** held in the screen's `@State`, so its lifetime equals the screen identity's.
- **The player:** owned by the model, so the same lifetime.
- **The current item:** owned by the player while it is the current item; replaced on `load` and released by `replaceCurrentItem(with: nil)`.
- **The KVO observations:** owned by the model; observation ends when they are released.
- **The periodic time observer:** owned by the player, which retains it until `removeTimeObserver`; its **token** is owned by the model.

**What ends first, and what must happen:** when the user closes the screen, the **view's identity** ends first, and `onDisappear` runs at that moment. The model must then:

1. **pause** the player, or audio may continue;
2. **remove** the periodic observer with its token;
3. **release** the KVO observations;
4. **release** the item.

Only then can the model and player be deallocated without leaving callbacks, audio or decoders behind.

## week-53

### Check your understanding

1. **`body` runs once,** when the state changes, producing `ProgressArc(progress: 1)`.
   - **`path(in:)` runs on every frame** of the animation, with interpolated `animatableData`: about 60 times for a one-second animation at 60 Hz, or 120 times at 120 Hz, plus a call with the final value.
2. **Why an `if` transitions:** the views in an `if` branch exist only while the branch is taken. Flipping it **ends** one identity and **creates** another; it doesn't change a property of a view that existed before and after.
   - Interpolation needs an old and a new value for the **same** view. For views that appear or disappear, SwiftUI applies their **transitions** instead: the inserted view transitions in, the removed one transitions out.
3. **Changing one value without animation:** attach `.transaction { $0.animation = nil }`, or `.transaction { $0.disablesAnimations = true }`, to the subtree that should change instantly, as with the status text.
   - Alternatively, perform that change outside the `withAnimation` closure, in a separate, non-animated transaction.
   - To animate only some changes, scope animation with `.animation(_:value:)` on the parts that should animate.

### Discussion question

**Why identity decides:** interpolation needs **one view with two values**: where it was and where it is. SwiftUI can only pair an old and a new value when the view kept its identity. When identity changes, there is no "same view" to interpolate, so SwiftUI can only remove the old one and insert the new one, which means a transition.

**Making a reorder animate as movement:** give the rows **stable identities** with `ForEach` over elements with persistent IDs (Week 48), and perform the reorder inside `withAnimation`. Each row keeps its identity and only its position changes, so SwiftUI interpolates the positions and the rows **move**.

If IDs are positions or regenerated values, the reordered rows look like removals and insertions and fade instead.

## week-54

### Check your understanding

1. **The order:** `makeCoordinator` runs first, then `makeUIView`, then `updateUIView` immediately after creation. Later, `updateUIView` runs again whenever any input changes: a property of the representable, a binding's value, an environment value.
   - `makeCoordinator` and `makeUIView` run **once per identity**.
   - `updateUIView` runs **many times**.
   - `dismantleUIView` runs once, when the identity ends.
2. **Why compare before setting:** the update is often caused by the view itself. Typing calls the delegate, which writes the binding, which triggers `updateUIView` with the text the view **already has**.
   - Setting `uiView.text` unconditionally replaces the text storage: the cursor jumps to the end, the selection is lost, the undo history is cleared, and marked text from input methods (for example Japanese input) can be broken.
   - Comparing first makes the update idempotent: it applies only real changes from SwiftUI.
3. **Why refresh the coordinator's binding:** the coordinator is created **once**, with the binding the representable had at that time. The representable is a value that SwiftUI recreates, and it may receive a **different binding** later, for example when the parent starts editing a different model, or when the binding was built from a key path on a value that has since been replaced.
   - Without the refresh, delegate callbacks keep writing through the stale binding, into the old source.

### Discussion question

**SwiftUI owns the text**, the value the rest of the app cares about. It is the source of truth (Week 42): the editor mirrors it in `updateUIView` and reports user edits back through the binding.

**The text view owns the transient editing state:**

- **The selection** and cursor position change on every tap and keystroke, are meaningful only inside the text view, and round-tripping them through SwiftUI on every change would create loops and churn. Keep them in UIKit. Expose a separate binding only when the app genuinely needs to read or set them, for example "insert at cursor", and update it carefully in both directions with the same compare-first rule.
- **The scroll position** belongs to the text view too, unless the app must restore or drive it, for example across launches. In that case expose it explicitly and apply it only when it differs.

**The boundary:** app data in SwiftUI, interaction state in UIKit, and every value crossing the boundary in exactly one direction at a time.

## week-55

### Check your understanding

1. **Starting from `[]`:**
   - Open lesson 3: `[.lesson(3)]`.
   - Next: the top is replaced, giving `[.lesson(4)]`.
   - Open a reference: `[.lesson(4), .reference(url)]`.
   - Back: `[.lesson(4)]`.
2. **Why Next replaces the top:** the user is moving **sideways** through lessons, not deeper. Replacing the top keeps the stack one level deep, so Back returns to the list in one step, whichever lesson the user stopped at.
   - Appending instead would grow the stack with each Next: `[3, 4, 5, 6]`. Back would then step back through every lesson visited, one at a time, before reaching the list, and the stack would grow without bound in long sessions.
3. **Why not declare destinations in a lazy container:** a lazy container creates rows only near the viewport, and may release them.
   - A `navigationDestination` declared inside a row exists only while that row exists. When a value is pushed, the stack looks up a destination for its type. If the row that declared it is scrolled away or not created yet, there is no destination, and the push fails or shows nothing.
   - Every row declaring the same destination also registers it repeatedly. SwiftUI warns about destinations declared inside lazy containers.
   - Declare destinations once, on a view that is always present inside the stack.

### Discussion question

**What it buys:**

- **Deep links** become **one assignment** (`path = [.lesson(12)]`), handled by the same code as taps, so they can't drift from normal navigation.
- **State restoration** is encoding and decoding the path, given a `Codable` route type.
- **Tests** can drive the navigator's intents and assert the resulting path without UI automation.
- Navigation bugs such as duplicate pushes or wrong Back targets become **visible** as wrong arrays.
- One model can coordinate navigation with other state, such as clearing the stack on logout.

**What it costs:**

- You must design a **route type** that is `Hashable`, and `Codable` for restoration, and keep it in step with the screens.
- Values in the path should be **identifiers**, not large or live objects. Restoring a path needs a way to resolve IDs back into data, which may no longer exist.
- Navigation logic moves out of views into a model, which is more code for very simple apps.
- Some system behaviors (`List` selection on macOS, sheets, split-view columns) need extra state alongside the path.

## week-56

### Check your understanding

1. **A 180° turn about +Y** maps +X to −X.
   - The planet's **local** position is unchanged: `(0.4, 0, 0)`. Rotating the pivot changes the pivot's transform, not the planet's.
   - In pivot space the planet is now at `(−0.4, 0, 0)`. Adding the sun's position gives the **world** position `(−0.4, 0, −1)`.
2. **Why 5 cm:** `convert(position:to:)` interprets `[0, 0.1, 0]` in the **planet's** space, and the planet has a scale of 0.5. One unit along the planet's Y axis is half a meter in world space, so 0.1 planet units are 0.05 m.
   - To place something 10 cm above in world units, convert the planet's center to world space and add `[0, 0.1, 0]` there.
3. **Why a pivot:**
   - The orbit is a single rotation of one entity; the planet's own transform stays simple, and any children (a moon) follow automatically.
   - It composes with systems and animations (Weeks 58 and 63): a spin component or a `move(to:)` on the pivot is enough.
   - There is no per-frame trigonometry to get wrong, and the radius can't drift, because the offset is stored once.

### Discussion question

**Wrap the model in a container entity with scale 1**, and make the authored model (with its 0.01 scale) a child of it. Work in meters on the container.

- **The label** goes on the container, as a sibling of the model, not under the model. Under the model, every offset would be multiplied by 0.01: a "10 cm" offset would be 1 mm. Position it from `visualBounds(relativeTo: container)` plus 0.1 m.
- **The collider** also goes on the container, with shapes sized in meters from the same bounds. Shapes generated on the model would be scaled by 0.01 as well. That works for uniform scale, but it hides units in two places, and non-uniform scale on an ancestor can distort physics shapes.

The rule: **normalize units at one root**, and keep your own content outside the artist's scaled subtree.

## week-57

### Check your understanding

1. **Why `update` reruns:** SwiftUI tracks the state that `update` **reads**. It reads `isRed`, so a change schedules another `update`.
   - `make` runs once for the view's identity. Its reads aren't tracked as dependencies, because it never runs again for the same identity.
2. **The cube would keep its first color forever.** `make` would read `isRed` once, when the view appeared, and paint the cube. Later toggles would change the state but nothing would apply it to the scene.
   - The toggle would appear to do nothing until the view gets a new identity, for example after navigating away and back.
3. **Why `make`:**
   - `make` is `async`, so it can `await` the file without blocking the main thread; `update` is synchronous.
   - `make` runs once; `update` runs on every relevant state change, so loading there would reload the file repeatedly.
   - **The placeholder** (`ProgressView`) is shown from the moment the view appears until `make` returns.

### Discussion question

**What happens:** navigating away ends the view's identity (Week 41). The work started for that identity should not continue: treat the load as cancelled, and make sure your code checks for cancellation after each `await` (Week 50). If the load isn't cancellation-aware, it may finish and its result is simply discarded with the old scene. Navigating back creates a **new identity**, so `make` runs again and starts a second load of the same 40 MB.

**Avoiding the double load:**

- Keep loaded prototypes in a model **above** the view, such as an asset cache in the environment (Week 60).
- In `make`, ask the cache for an instance: the first request loads, later ones return **clones** immediately.
- If a load is already in flight, have the cache store the `Task` and await it, so two requests share one load.
- Check `Task.checkCancellation()` after each `await` so a cancelled view doesn't add content to a scene that's gone.

## week-58

### Check your understanding

1. **Because each step is `speed × deltaTime`.** At 120 Hz, `deltaTime` is half as long, so each frame turns half as far, and twice as many frames per second give the same angle per second.
2. **Nothing spins, and nothing reports an error.** RealityKit only creates systems that are registered, so `update(context:)` never runs.
   - You'd notice by the missing motion, or a breakpoint in `update` that is never hit.
   - Prevent it by registering everything in one place at launch (the App initializer) and by testing that a spinning entity's orientation changes after a frame.
3. **Optional chaining through a settable subscript writes back.** The expression reads the component (a copy), modifies the copy, and assigns it back through the subscript's setter, as a single read-modify-write.
   - If the entity has no `SpinComponent`, the chain stops at `nil` and nothing is written.

### Discussion question

**Components (data):** `PatrolComponent(waypoints, index)`, `ShooterComponent(range, cooldown, timeSinceShot)`, `FleeComponent(threshold)`, `HealthComponent(current, max)`.

**Systems (behavior):**

- `PatrolSystem` moves entities with `PatrolComponent` along their waypoints.
- `ShootSystem` fires from entities with `ShooterComponent` when a target is in range and the cooldown has passed.
- `FleeSystem` checks `HealthComponent` against `FleeComponent.threshold` and steers away from the player. It runs **after** the patrol system (`dependencies`), so its movement wins for fleeing entities, or it adds a `FleeingComponent` that the patrol query excludes (`.has(Patrol) && !.has(Fleeing)`).

**An enemy type is a set of components:** a patroller has Patrol; a gunner has Patrol and Shooter; a coward has Patrol, Health, and Flee.

**Adding a fourth behavior** (say, calling for help) means one new component and one new system. Existing components, systems, and enemies don't change; you add the component to whichever enemies need it.

With a class hierarchy, "patrols and shoots and flees" needs multiple inheritance or duplicated code, and adding a behavior means editing the hierarchy and every affected subclass.

## week-59

### Check your understanding

1. **Why store it:** `EventSubscription` is a value with a `cancel()` method. Storing it in `@State`, as Apple's samples do, keeps a handle to the handler for as long as the view's identity lives, and lets you stop it.
   - **To stop counting** when a round ends, call `subscription?.cancel()` (and set it to `nil`) from the code that ends the round, and subscribe again when a new round starts.
2. **Mirroring from a system** writes an observable property every frame. Every view that reads it re-evaluates 60–120 times per second, whether or not the value changed enough to matter, and the system needs a way to reach the model.
   - **Reading `entity.observable.position`** in a small view lets Observation track that one read. Only that view updates, and only when the entity actually moves. No bridge code is needed. It requires iOS 26 or macOS 26.
3. **One direction per value:**
   - The slider owns the **target** value, in app state. `update` copies the target into a component.
   - The system owns the **current** value, on the entity, and moves it toward the target each frame.
   - The UI shows the target. Nothing writes the current value back into app state, so there is no loop.

### Discussion question

**App state (SwiftUI or an `@Observable` model):**

- The **game model**: board position, side to move, move list, captured pieces. It is the source of truth and is what's saved and restored.
- The **selected piece** and the computed **legal moves** for it, derived from the game model.

**Scene state (components on entities):**

- Each piece entity carries a component with its piece ID or square, so taps can be mapped back to the model.
- Highlight entities or materials on target squares.
- Animation state: in-flight moves belong to RealityKit (Week 63).

**Flow:**

- A tap on a piece is an **event**: it sets `selectedID` in the model. `update` reads the selection and legal moves and highlights the squares (SwiftUI → scene).
- A tap on a legal square applies the move **to the model**. `update`, or the move handler, starts the piece's animation toward the new square.
- When the animation completes, nothing needs to flow back, because the model already holds the move. The move list in SwiftUI updated when the model changed.
- No value is mirrored every frame.

## week-60

### Check your understanding

1. **Copied:** the entities, the hierarchy, and each component's value (transform, model component, and so on), so each clone can move and change independently.
   - **Shared:** the resources those components refer to: meshes, textures, materials' textures, animations. They are the large part, so a clone costs little more than its entities.
2. **Why check after the `await`:** loading takes time, and the view that asked may be gone by the time it finishes.
   - Without the check, the cache would still store the result (which is fine), but callers would continue as if the scene still existed: adding content to a discarded scene, or doing more work for a view the user left.
   - Checking right after the `await` makes the cancelled caller stop immediately with `CancellationError`, which the view treats as a normal outcome.
3. **Change its material.** Setting a new material on clone #7's model component changes only that clone's component value.
   - Changing the **texture resource**, which is shared, would turn every tree that uses it red.

### Discussion question

**When to load:** load models **on demand** for the rows and pages near the viewport, not all 500 at launch. Show thumbnails (images, Week 51) in the list, and load the 3D model only when a product is opened or about to be.

**What to cache:**

- Prototypes of recently viewed models, in an LRU cache bounded by **estimated memory** (file size is a rough proxy), not by count.
- Thumbnails separately, since they are cheap.

**When to evict:** on memory warnings, when the cache exceeds its budget (least recently used first), and when leaving the catalog. Never evict a prototype whose clones are on screen.

**Keeping scrolling smooth:**

- Load asynchronously, cancel loads for rows that scrolled away (Week 50), and limit concurrent loads to two or three.
- Normalize and prepare models off the scrolling path; don't add heavy content to a scene while the user is flinging the list.

**Like image decoding,** the expensive step is turning a file into GPU-ready data. Do it once, at the size you need, off the critical path, and keep the result while it's useful.

## week-61

### Check your understanding

1. **Metals have no diffuse reflection;** all their visible light is specular reflection of the surroundings.
   - A perfectly smooth metal reflects each light as a single tiny highlight and otherwise reflects the environment.
   - Under one directional light and no environment, there is nothing else to reflect, so most of the sphere is close to black.
2. **Nothing changes.** In RealityKit, image-based light affects only entities that have an `ImageBasedLightReceiverComponent` pointing at an entity with the light. The environment is attached, but no sphere uses it.
3. **The shadow map's resolution is spread over the range.** A directional shadow renders depth into a texture of fixed size covering `maximumDistance`.
   - Doubling the distance halves the texels per meter, so shadow edges become blockier or blurrier, and small objects can lose their shadows.
   - Fit the range to the area where shadows matter.

### Discussion question

**Studio product viewer:**

- **Environment:** an HDR studio environment through image-based lighting. A gold watch is metal, so the environment is what makes it look like gold; choose an HDR with soft, large light sources for smooth highlights.
- **Key light:** a directional light with a shadow fitted tightly to the watch and table, for a crisp contact shadow, plus a `GroundingShadowComponent` for softness.
- **Materials:** gold as metallic 1, base color gold, low roughness (about 0.15–0.3) with a roughness map for wear. The table is a dielectric with moderate roughness.
- **Baked versus real time:** bake the static table's lighting and ambient occlusion into a lightmap (iOS 27 / macOS 27) or into its textures. Keep the watch lit in real time so it reacts as the user rotates it.

**In AR on the user's table:**

- Drop the virtual table; the real one replaces it.
- Replace the studio HDR with lighting that matches the room. A studio reflection in a dim kitchen looks pasted on.
- Keep the grounding shadow (it ties the watch to the real surface); a fixed studio key light no longer makes sense.
- Scale must be real: the watch must be its true size (Week 66).

## week-62

### Check your understanding

1. **Because of `SIMD3<Float>`'s layout.** It holds three floats (12 bytes), but Swift gives it a size, stride, and alignment of 16.
   - The first field occupies bytes 0–15, so the normal starts at 16. The struct is 32 bytes, and its stride is 32.
   - A packed layout of 12 + 12 = 24 bytes would need a type without that padding. The descriptor must describe the Swift type's actual layout, which is why it's computed with `MemoryLayout`.
2. **The mesh can be culled while it is visible.** The renderer uses the part's bounds to decide whether the mesh is in view.
   - If a crest rises above the declared bounds, and only the crest is in view (looking at the top of the wave from below the bounds, for example), the mesh is skipped and the crest disappears.
   - Bounds that are too small can also affect shadows and anything else that uses them.
3. **When the CPU loop shows up in profiles** (Week 35): for example, at hundreds of thousands of vertices, or when other per-frame work leaves no headroom.
   - `replace(bufferIndex:using:)` gives you a Metal buffer to write in a command buffer, so a compute kernel can generate the vertices on the GPU. The data never round-trips through the CPU, and RealityKit draws it once the command buffer completes.

### Discussion question

**Instancing is the natural first choice** for a point chart: one small mesh (a sphere or quad) drawn 100,000 times with a transform per instance (Week 67).

- Each update writes 100,000 matrices: 6.4 MB, once per second. That's a trivial amount of work and bandwidth at that rate.
- **Color** per point would need per-instance data beyond transforms; if the instance API doesn't cover it, encode the value into the transform (scale) or use a mesh approach.

**`LowLevelMesh` from the CPU** also works: merge all points into one mesh, for example 100,000 quads = 400,000 vertices at 32 bytes = 12.8 MB, rewritten once per second. Per-vertex color is easy here.

- At one update per second, CPU cost is acceptable, though rebuilding 400,000 vertices takes milliseconds and may cause a hitch on slower devices if done in one frame.

**A compute kernel** is the right choice if updates become per-frame or the point count grows by another order of magnitude.

**`MeshDescriptor`** is the wrong tool: regenerating a 400,000-vertex resource every second allocates and uploads a new mesh each time.

**Decision:** start with instancing, or a CPU-written `LowLevelMesh` if per-point color is required. Measure the update on the slowest supported device, and move the update to a kernel if it doesn't fit in a frame.

## week-63

### Check your understanding

1. **The animation starts from the current pose.** Building the target from `hinge.transform` changes only the rotation, and `move(to:)` interpolates from wherever the hinge is now.
   - A tap mid-swing simply starts a new animation from the current angle toward the other target. There's no jump back to fully open or fully closed first.
2. **Completions from older animations could trigger the next step.** If the user taps twice quickly, the first animation is interrupted. Its completion, or a completion event for the wrong animation, must not turn on the light.
   - Comparing the event's controller with the one just started ensures that only the **current** animation's completion triggers `onFinished`.
3. **`update` reads `highlighted`.** Toggling the highlight reruns `update`, which calls `move(to:)` again. Each call starts a fresh 0.8 s animation from the current pose toward the same target. The door visibly restarts or crawls, and if it was already at the target, an animation is still started.
   - Start the animation from the toggle's action, or remember the last target and animate only when it changes.

### Discussion question

**Authored animation:** the walk and idle clips (and turns, if the character has them). They're skeletal animations from the artist, played with `playAnimation` and blended with transition durations.

**Code animation:** small one-off moves, such as turning to face the next waypoint with a short `move(to:)` on the rotation.

**A system:** moving the character's root along the path at walking speed each frame, scaled by `deltaTime`, and choosing which clip plays: walk while moving, idle at the end. A system handles interruption (a new tap) and keeps root motion and clip choice consistent.

Give the root transform one owner: the system moves the root, and the clips animate the skeleton below it.

**With Week 68's navigation API,** the path comes from `NavigationController.computePath(to:)` instead of a straight line. The system follows the returned nodes, so the character walks around obstacles. Recompute the path when the user taps again, not every frame.

## week-64

### Check your understanding

1. **A trigger detects contacts without a physical response.** The goal should count goals, not stop the ball like a wall.
   - With a normal collider, the ball would bounce off the goal's box instead of passing into the net.
2. **Each one's group isn't in the other's mask.** Both balls are in `ballGroup`, and their mask is `floorGroup ∪ goalGroup`.
   - Two entities collide only if each one's group is in the other's mask. Neither ball's mask contains `ballGroup`, so the pair is filtered out before collision detection.
3. **An impulse changes momentum through the solver.** The ball's velocity changes; the simulation then moves it, detects contacts along the way, and resolves them.
   - **Setting the position** teleports the body. It skips contact detection between the old and new positions, so it can tunnel through thin geometry or land overlapping another body. The solver then pushes the bodies apart with large, unphysical velocities.

### Discussion question

**Static:** the lane, gutters, and the back wall: they never move.

**Kinematic:** the pinsetter and sweep bar: they're moved by your code on a script and must push pins without being pushed back.

**Dynamic:** the ball and the pins.

**Starting values:**

- **Ball:** a sphere shape, about 6–7 kg (a standard ball is up to 7.26 kg), radius about 0.11 m, low restitution.
- **Pins:** about 1.5 kg each and 0.38 m tall. Use a capsule or a convex hull per pin; a mesh shape would be slow and unstable. Moderate restitution, so pins scatter.
- **Lane:** low friction where it's oiled, higher friction at the far end, which is what makes a ball hook.

**Tune by measurement, not feel:**

- Ball speed (real throws are about 7–9 m/s) and travel time down an 18.3 m lane.
- Pin mass and restitution, by comparing pin scatter with reference video.
- Friction, by measuring where the hook begins.

Feel can then tune presentation (camera, sound) without breaking the physics.

## week-65

### Check your understanding

1. **`CollisionComponent` and `InputTargetComponent`.**
   - The collision component provides the **shape** the ray is tested against. Without it, nothing can be hit, whatever the mesh looks like.
   - The input target component marks the entity as **eligible** to receive input, so targeted gestures consider it. Without it, the ray passes through the entity.
2. **Direction** `normalize(0, −1, −1) ≈ (0, −0.707, −0.707)`.
   - `t = (0 − 1) / −0.707 ≈ 1.414`.
   - `hit = (0, 1, 0) + 1.414 × (0, −0.707, −0.707) ≈ (0, 0, −1)`: one meter in front of the camera's foot on the floor.
3. **To keep the grab point under the pointer.** The user rarely grabs a piece at its exact center.
   - Setting the position to the hit point would snap the center to the pointer at the start of the drag: a visible jump equal to the grab offset.
   - Recording the offset once and adding it on every update moves the piece exactly as the pointer moves.

### Discussion question

**Intersect with the board's plane instead of the floor's.**

- The plane passes through the board's origin, with normal = the board's up axis.
- Get them in world space: `planePoint = board.position(relativeTo: nil)` and `planeNormal = board.convert(direction: [0, 1, 0], to: nil)`. The normal is now tilted 20°.
- Intersect the ray with that plane exactly as before.

**Which space:**

- Either intersect in **world space** and convert the hit into the board's space with `board.convert(position:from: nil)` to place the piece as a child of the board.
- Or convert the ray's origin and direction into the board's space first; there the board is the plane `y = 0` with normal `(0, 1, 0)`, and the intersection is the simple case.

The second approach also makes it easy to clamp the piece to the board's extents and snap it to squares, because those are simple rectangles in the board's own space.

## week-66

### Check your understanding

1. **The cube's origin is its center.** A 10 cm cube at y = 0 would be half inside the table.
   - Raising it by half its height (5 cm) puts its bottom face exactly on the anchored surface.
2. **Anchors place content without it; the session makes the anchors' transforms readable by your code** and reports unavailable capabilities.
   - Without a running `SpatialTrackingSession`, the anchor positions its children, but your code can't read where the table actually is, for example to place other content relative to it or to compute distances.
   - The `run` result tells you which requested capabilities are unavailable, so you can explain or fall back instead of waiting forever.
3. **The scene origin is wherever tracking started.** It depends on where the phone was and which way it pointed when the session began.
   - A fixed scene position is fixed relative to that starting pose, not to anything in the room, so it lands somewhere different on every launch.

### Discussion question

**Failure states and UI:**

- **Camera permission denied:** explain why the camera is needed and link to Settings. Offer a non-AR 3D preview (a virtual camera with orbit controls). **Blocks placement** in AR.
- **No floor found yet:** coaching ("Move your iPhone slowly to scan the floor"), with an animation. Not an error; waiting is expected. Blocks placement until a plane is found.
- **Poor light or limited tracking:** an inline message ("More light needed", "Move more slowly"). Keep any placed sofa where it was, but don't let the user place a new one until tracking recovers, since a placement now could be wrong.
- **Sofa larger than the room** (or the detected floor area): place it anyway, because users want to see the overlap, but **warn** with dimensions ("This sofa is 2.4 m; the space you scanned is 2.1 m"). Don't block placement.
- **Device without the needed capability:** detect it from the session's unavailable capabilities, and offer the non-AR preview.

**Blocking:** permission denied, no surface, and limited tracking block placement. Size conflicts don't: they're the information the user came for.

## week-67

### Check your understanding

1. **There's one entity instead of thousands.** Per-entity CPU costs (transform propagation, systems visiting components, culling, and encoding draw calls) are paid once.
   - The per-instance data is a single buffer of matrices that the GPU reads directly.
2. **Most tufts are far away, and far tufts become very cheap.**
   - 3,000 of the 5,000 tufts are beyond 15 m and drop from 200 to 8 triangles, a 25× reduction for 60% of the field.
   - Only 400 near tufts keep full detail. The total falls from 1,000,000 to about 168,000 triangles while every tuft is still drawn.
3. **The CPU side.** An idle GPU with a low frame rate means frames aren't being submitted fast enough.
   - Look at CPU time per frame in the RealityKit Trace template: systems (per-frame searches, allocations), entity count, animation and physics cost, and main-thread work outside RealityKit, such as SwiftUI updates triggered every frame (Week 59).
   - Reducing triangles won't help.

### Discussion question

**Instance:** street furniture, trees, and repeated building pieces that never move individually. If buildings are unique, don't instance them; batch or merge static geometry instead.

**Level of detail:** the 2,000 buildings, with full detail near the camera, simplified meshes at medium distance, and boxes or impostors far away. Cars also get LOD, since they're small at a distance.

**Individual entities:** the 50 interactive characters, each with behavior, animation, collision, and input. The 500 cars stay entities if they need physics or individual behavior; if they only follow paths and are never interacted with, they can be instances whose transforms a system rewrites every frame.

**Measure for each decision:**

- Frame time split between CPU and GPU, on the slowest device.
- Draw calls and triangles before and after instancing and LOD.
- The distance thresholds at which LOD switches become visible (adjust until they aren't).
- The CPU cost of updating 500 car transforms per frame as entities versus as instance data.

## week-68

### Check your understanding

1. **So that paths keep the agent's body clear of obstacles.** The path describes where the agent's **center** goes.
   - Shrinking the walkable area by the radius means any point on the navmesh is at least one radius from walls, so the whole body fits.
   - Without it, paths hug walls and corners: the agent's body clips into geometry, and paths go through gaps narrower than the agent.
2. **Polygons cover large areas.** A 10 × 10 m room at 0.1 m cells is a 100 × 100 grid with 10,000 nodes.
   - The same room as a navmesh might be a handful of convex polygons around the obstacles. A* explores far fewer nodes, and the smoothed path has only a few points.
3. **For constant speed.** `move(to:duration:)` takes a duration, not a speed.
   - A fixed duration per segment would make the agent move fast on long segments and slowly on short ones. Duration = length / speed keeps walking speed the same everywhere.

### Discussion question

**Rebuilding the navmesh** whenever a door opens or closes is the most accurate, but it's expensive for large levels and causes hitches if done synchronously. It suits rare changes, or small tiles rebuilt incrementally.

**Area costs and flags** are the usual approach for doors:

- Build the navmesh **with doorways open**.
- Mark each doorway's area with a flag, using `markFlagInBox` or `markFlagInCylinder`.
- When a door closes, agents' `NavigationComponent` filters **exclude** that flag; when it opens, include it. Changing a filter is cheap, and the geometry doesn't change.
- Area costs can make some doors merely undesirable, such as locked doors only certain enemies can open, without forbidding them.

**Off-mesh connections** suit links that aren't walkable surface: a door between disconnected floors, a ladder, or a jump. They can be labeled, and an agent reaching one can play the door-opening animation before continuing.

**Keeping paths valid:** when a door changes state, recompute paths for agents whose current path crosses that doorway, not for all agents every frame.
