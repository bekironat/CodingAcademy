# CS Fundamentals Deep Dive — Model Answers

Answers to each lecture's questions. Each `##` heading names a lecture by its anchor; each `###` heading repeats the question heading in that lecture. The app shows these behind **Show Answers**.

## lecture-01

### Check your understanding

1. Array elements are contiguous, so each 64-byte cache line brings several elements at once and the hardware prefetcher streams the next lines ahead of use. Linked-list nodes are scattered across the heap, and the address of the next node is only known after the current one arrives, so each step can be a full cache miss of around 100 ns that prefetching can't hide. Same Big-O, very different constant.
2. Row-major means each row is contiguous, so the innermost loop should run along a row (over the column index). For multiplication `C = A × B`, the i-k-j loop order reads both `A[i][k]` and `B[k][j]` row-wise; the textbook i-j-k order walks `B` down a column with one cache miss per element. Transposes are tiled (blocked) so that both the read and the write side stay within cached blocks.
3. False sharing is when cores write different variables that sit in the same cache line. The coherence protocol keeps the line consistent, so each core sees correct values, but it must invalidate and transfer the whole line on every write by another core. The result is correct but slow, because the line bounces between cores instead of staying in each core's cache.

### Discussion question

Mention them briefly, after the asymptotic answer, when they change the recommendation. They usually do for: arrays versus linked lists (arrays win almost always), sorted arrays with binary search versus trees for read-mostly data, B-trees over binary trees for large ordered maps, open addressing over chaining for hash tables, struct-of-arrays layouts for hot loops, and per-thread data to avoid false sharing. They rarely matter when the asymptotic gap is large (O(n log n) versus O(n²) on big inputs) or when I/O dominates. A good interview answer is "both are O(n), but the array version is typically several times faster because of cache locality", which shows you know Big-O is a model, not the whole truth.

## lecture-02

### Check your understanding

1. With doubling, resizes happen at sizes 1, 2, 4, …, n, and the total work to copy everything is 1 + 2 + … + n < 2n, so n inserts cost O(n) in total: amortized O(1) each. Entries must be reinserted because an entry's bucket is `hash mod capacity`; when the capacity changes, most entries belong in a different bucket, so copying the array as is would put them where lookups won't look.
2. A lookup follows the probe sequence until it finds the key or an empty slot. If a deleted slot became empty, a later lookup for a key that had probed past it would stop early at the new hole and wrongly report the key missing. Tombstones keep the chain unbroken (and can be reused for inserts); alternatively, backward-shift deletion moves later entries in the cluster back to fill the gap.
3. With a fixed, known hash function, an attacker can precompute many keys with the same bucket and send them (as form fields or JSON keys), turning each insert into an O(n) scan and the request into O(n²) work. A keyed hash such as SipHash uses a secret random key chosen at process start, so the attacker can't predict which keys collide without that key, and colliding sets found offline don't work against the server.

### Discussion question

Tree-shaped buckets (Java) bound the worst case at O(log n) per operation whatever the keys, including accidental clustering from a poor `hashCode`, but they cost complexity, extra memory and need keys to be comparable for the best behaviour. Randomised hashing (Python, Rust) keeps buckets simple and fast and defeats attackers who don't know the key, but it gives no bound if the hash is poor or the secret leaks, and a slower keyed hash costs some throughput on every operation (Rust lets you swap in a faster hasher like FxHash where inputs are trusted). Doing both is reasonable and some systems effectively do: Java's `String.hashCode` is fixed, so the tree fallback is its defence, while a language with a randomised hash could add tree fallback as a second line for poor user-defined hashes.

## lecture-03

### Check your understanding

1. A rotation only changes parent–child links among x, y and the subtree B between them. Before and after, the inorder sequence is A, x, B, y, C: every key in A is less than x, B lies between x and y, and C is greater than y. Since inorder order is unchanged, every node still has smaller keys on its left and larger keys on its right.
2. Each node visit in a disk-based index is a page read, which costs far more than comparisons. A red-black tree of a billion keys is about 30–60 levels deep, so a lookup could need dozens of page reads. A B+ tree with a fanout of several hundred is three or four levels deep, its top levels stay in memory, and its node size matches the page size. Linked leaves also make range scans sequential reads.
3. When the set is built once (or rarely changed) and then queried many times: binary search on a sorted array is O(log n) like the tree, uses no pointers or per-node overhead, and is contiguous, so it's faster and smaller. Inserts and deletes are O(n), so it loses when updates are frequent. Batch updates (rebuild periodically) or a sorted array plus a small buffer of recent changes are middle grounds.

### Discussion question

Skip lists are probabilistic: their O(log n) is expected, not worst case, and their memory layout (towers of forward pointers per element) is less cache-friendly than B-trees or arrays, so for single-threaded ordered maps they're usually slower. Standard libraries prize predictable worst-case bounds and good constants, which red-black trees and B-trees give. Skip lists shine where their simplicity helps: concurrent ordered maps (Java's `ConcurrentSkipListMap`), because local pointer updates are easy to make lock-free, and in-memory stores like Redis sorted sets and LSM-tree memtables, where simple code and easy range iteration matter more than the last bit of speed.

## lecture-04

### Check your understanding

1. Dijkstra pushes a new heap entry every time it improves a vertex's distance, without removing the old entry. An entry whose distance is larger than `dist[u]` was pushed before a better path was found, so the vertex was already (or will be) processed with the better distance. Processing the stale entry would only relax edges with a worse distance, which can't improve anything, so skipping it is safe and keeps the cost at O((V + E) log V).
2. The remaining vertices all still have incoming edges from other remaining vertices, which is only possible if they contain a cycle (every vertex in the remainder has a predecessor in the remainder, so following predecessors must eventually repeat). The graph has no topological order, and those vertices can be reported as the part involved in the cycle.
3. For each edge, Kruskal must know whether its endpoints are already connected by the edges chosen so far; if so, the edge would close a cycle. Union-find answers that in near-constant amortized time, so the total is dominated by sorting, O(E log E). Checking with DFS on the forest built so far costs O(V) per edge, so O(E·V) overall, far slower on large graphs.

### Discussion question

Plain Dijkstra explores a disk of vertices around the source until it reaches the target, which on a continental graph is millions of vertices. A* adds a lower-bound estimate of the remaining distance (straight-line distance divided by the maximum speed), steering the search toward the target. Bidirectional search runs from both ends and stops when they meet, roughly halving the explored area. The big wins come from precomputation: contraction hierarchies order vertices by importance and add shortcut edges so queries only climb to important roads and back down, answering in milliseconds after minutes or hours of preprocessing; landmarks (ALT) and transit-node routing are related ideas. They trade preprocessing time, memory and the cost of updating when roads or traffic change for query speed, so real systems combine a static hierarchy with customisable metrics for live traffic.

## lecture-05

### Check your understanding

1. For T(n) = 4T(n/2) + n: a = 4, b = 2, log_b a = 2, d = 1 < 2, so the leaves dominate: Θ(n²). For T(n) = T(n/2) + n: a = 1, log_b a = 0, d = 1 > 0, so the top level dominates: Θ(n) (the work n + n/2 + n/4 + … is a geometric series below 2n).
2. Any constant factor greater than 1 keeps the resizes geometric: with factor 1.5, the copy sizes form a geometric series summing to about 3n, still O(n) in total, so appends stay amortized O(1). The trade-off: a smaller factor wastes less memory (at most about a third unused instead of half) and, with some allocators, lets freed old blocks be reused for later growth, but resizes happen more often and copy more in total.
3. The lower bound applies to algorithms that learn about the input only by comparing pairs of elements. Counting sort never compares elements; it uses each key's value as an array index, which gives far more information than a yes/no comparison. That works only when keys are integers in a known, small range, so it doesn't contradict the bound, it's outside its model.

### Discussion question

Average-case bounds are fair when inputs aren't adversarial or the algorithm randomises itself: randomised quicksort's expected O(n log n) holds for every input, with only negligible probability of slow runs, so quoting it is honest if you say "expected". Amortized bounds are fair whenever only the total time matters, which is true of most batch jobs and of a request handler's throughput. But a web server facing the internet can face adversarial inputs, so worst cases matter where users control input (hash flooding, regex backtracking, quicksort on attacker-chosen data with a deterministic pivot). A hard real-time controller must meet a deadline on every single operation, so amortized and expected bounds aren't enough: preallocate, avoid resizing structures and GC, and use algorithms with worst-case guarantees. The good answer states which kind of bound you're quoting and why it's appropriate.

## lecture-06

### Check your understanding

1. The state is (i, w): the best value using the first i items with capacity w. There are (n + 1)(W + 1) states, each doing O(1) work (take or skip item i), so O(n·W) time, and O(W) space with a single row. It's called pseudo-polynomial because W is a number, not the length of the input: writing W takes only about log₂ W bits, so O(n·W) is exponential in the input size. Doubling the number of bits in W squares the running time.
2. In the one-row version, `dp[w]` is updated from `dp[w - weight]`. Iterating w from high to low means `dp[w - weight]` still holds the value from the previous item's row, so each item is used at most once. Iterating low to high would read values already updated for the current item, allowing the same item to be taken repeatedly, which solves the unbounded knapsack instead.
3. Memoisation's advantages: it's a direct translation of the recursive definition (fewer mistakes), and it computes only reachable states, which helps when most of the table is never needed. Tabulation's advantages: no recursion depth limit or call overhead, often faster in practice, and an explicit order that makes rolling-array space reduction straightforward.

### Discussion question

Both need optimal substructure: an optimal solution contains optimal solutions to subproblems. The difference is whether you know in advance which subproblem the optimal solution uses. Greedy problems also have the greedy-choice property, so a local rule identifies a choice that some optimal solution makes, and only one subproblem remains. Without it, the best first choice depends on how the rest turns out, so DP must solve every subproblem a first choice could lead to and compare. Example: coin change with `[1, 5, 10, 25]` has the greedy-choice property (taking the largest coin that fits is always part of some optimum), but with `[1, 3, 4]` and amount 6 it doesn't: 4 looks best but leads to three coins, while 3 + 3 uses two, so DP must try each coin as the first one.

## lecture-07

### Check your understanding

1. Meetings [1, 5], [4, 7] and [6, 10]: the shortest is [4, 7] (3 units), but it overlaps both others, so choosing it first gives 1 meeting, while [1, 5] and [6, 10] are compatible and give 2. Earliest end time picks [1, 5] (ending at 5), then [6, 10], which is optimal.
2. All numbers are positive, so once the remaining amount is negative, adding more numbers only makes it more negative and can never return to zero; every completion of that branch fails. With negative numbers allowed, a later negative number could bring the sum back, so the pruning would cut off valid solutions and would be wrong (and the suffix-sum bound would need to be replaced with bounds on both sides).
3. Its running time is polynomial in the numeric value of the target, not in the size of the input. The target is written in about log₂(target) bits, so O(n × target) is exponential in the number of bits; a polynomial-time algorithm would have to run in time polynomial in n and log(target). Subset sum with huge numbers (hundreds of bits) remains hard, and NP-completeness is about that general case.

### Discussion question

Say it as a finding, with evidence and a plan: "This looks like it contains a known NP-hard problem, because each machine is a bin and each job an item, so it's bin packing in disguise; I don't expect an exact polynomial algorithm. Here's what I'd do." Then offer options matched to the constraints you ask about: exact backtracking or bitmask DP with pruning if inputs are small (and estimate the limit), a pseudo-polynomial DP if durations are small integers, a greedy heuristic with a known guarantee (first-fit decreasing for bin packing, longest processing time first for machine scheduling) if inputs are large, or an integer-programming or constraint solver in production. Then write one of them. Interviewers often use such problems precisely to see whether you recognise hardness and still deliver something practical.

## lecture-08

### Check your understanding

1. A thread switch saves the outgoing thread's registers, program counter, stack pointer and flags (plus floating-point and vector state when used) into its thread control block, and loads the incoming thread's saved state. A switch to a thread of another process also switches the address space: it loads the new page-table root (CR3 on x86), which makes the old TLB entries useless (or requires tagged entries), and the new process starts with cold caches and TLB for its working set.
2. With one runnable thread per core, every core is already busy all the time. Extra threads can't add compute; they only take turns, adding context switches, cache and TLB pollution and memory for their stacks, and they increase contention on any shared locks. Throughput stays flat or drops, and latency per task rises.
3. Each task computes for 10 % of its time and waits for 90 %, so the wait-to-compute ratio is 9. Using cores × (1 + wait/compute), an 8-core machine wants about 8 × 10 = 80 threads to keep the CPUs busy. Treat it as a starting point and measure: the remote service's own limits, connection pools and memory usually cap it, and at thousands of concurrent requests async I/O is a better fit.

### Discussion question

Cheap blocking threads (Go's goroutines, Java's virtual threads) keep ordinary sequential code: no `async` keyword spreading through call chains, existing blocking libraries mostly work, and stack traces look normal. The runtime takes on the hard work: growable stacks, a scheduler that multiplexes threads onto cores, and hooks that turn blocking calls into scheduling points (calls into native code or holding certain locks can still pin a carrier thread). Async/await makes suspension points explicit and compiles tasks into small state machines, which allows very low memory per task and works without a special runtime in the language core (important for Rust in embedded and systems code, and for interop with C and with UI threads in C# and Swift). Its costs are function colouring, harder debugging and the risk of blocking the event loop accidentally. Neither is free: one moves complexity into the runtime, the other into the programmer's code.

## lecture-09

### Check your understanding

1. Because the invariant spans the two steps. Thread 1 checks that the balance is at least the amount, then thread 2 runs the same check and both pass before either subtracts, so both withdraw and the balance goes negative. Each individual read and write being atomic doesn't help; the check and the update must be one indivisible unit, which is what holding a lock across both provides (or a single atomic conditional operation such as a compare-and-swap loop).
2. The waiting thread holds the mutex while checking the condition; if it slept holding it, no other thread could ever change the state and signal, so it would wait forever. `wait` releases the mutex and goes to sleep as one atomic step, so a notification can't slip in between the check and the sleep (a lost wakeup). After waking, it reacquires the mutex, but by then another thread may have changed the state again, `notify_all` may have woken it for someone else's condition, or the wakeup may be spurious, so it re-checks in a `while` loop.
3. The fast path is a single atomic compare-and-swap on a word in user space: if the lock is free, the thread takes it with no system call, costing a few nanoseconds. Only on contention does it fall back: spin briefly in case the holder releases soon, then make a system call (such as `futex` wait) that puts the thread to sleep until the lock word changes, so it uses no CPU while waiting. Unlock is a store, plus a wake-up system call only if someone is sleeping.

### Discussion question

Owning the data means the only path to it is through a guard returned by `lock()`, so forgetting to lock, reading without the lock, or using a different lock for the same data won't compile, and the guard unlocks automatically when it goes out of scope, including on early returns and panics (with poisoning to flag possibly broken invariants). Combined with `Send` and `Sync`, data races on the protected data are ruled out in safe code. It makes some things harder: a lock that guards several separate objects, or an invariant across two independently locked structures, must be restructured (group the data into one struct, or lock in a defined order), and holding references into the data beyond the guard's lifetime is impossible by design. It also doesn't prevent deadlocks or logic races between separate critical sections.

## lecture-10

### Check your understanding

1. A global lock order breaks **circular wait**: if every thread acquires locks in increasing order, no cycle of threads each waiting for the next can form. Try-lock with back-off breaks **hold and wait**: a thread that can't get its next lock releases the ones it holds before trying again (it can also be seen as voluntary preemption).
2. A stack's top is A, with A.next = B. Thread 1 reads top = A and next = B, then is paused before its CAS. Thread 2 pops A, pops B (freeing B), then pushes A back (or a new node allocated at A's address). Now top is A again, but A.next is C, not B. Thread 1 resumes and its CAS(top, A → B) succeeds because top is still A, setting top to the freed node B: the stack is corrupted and points at freed memory. Version-tagged pointers make the second A differ from the first, so the CAS fails.
3. A counter only needs each increment to be atomic so that no update is lost; nothing else in memory depends on when other threads see each increment, and the final value is read after joining the threads, which synchronises. A ready flag is used to publish other data: the consumer must see the data written before the flag. `Relaxed` permits the flag store to become visible before the data store (or the consumer's data load to be performed before its flag load), so the consumer could see the flag set and stale data. Release on the store and acquire on the load forbid exactly that.

### Discussion question

Reach for lock-free structures when blocking itself is the problem: code that must not wait on a thread that might be descheduled (real-time audio, interrupt handlers, kernel paths), very short operations under extreme contention where a mutex's sleep and wake cost dominates, or progress guarantees when threads can be killed or paused. Prefer well-tested library implementations (concurrent queues, atomic counters, `crossbeam`, `java.util.concurrent`) over writing your own. Measure first: the contention level (are threads actually waiting on the lock?), the critical-section length, throughput and tail latency under realistic load, and cache-line traffic. Often the better fix is to reduce sharing (sharding counters per thread or core, batching, message passing) rather than to make shared access lock-free.

## lecture-11

### Check your understanding

1. `malloc` for a large size typically calls `mmap`, and the kernel only records a new range of virtual addresses; no physical memory is assigned. On the first write, the MMU finds no valid mapping and raises a page fault. The kernel checks the address belongs to a valid region with write permission, allocates a physical frame, zeroes it (so no data leaks from other processes), installs the page-table entry, and returns; the CPU retries the write, which now succeeds. Each subsequent first touch of another page repeats this, so resident memory grows only as pages are touched.
2. `fork` copies the page tables but not the pages: both processes map the same physical frames, marked read-only and copy-on-write. Only pages that one side writes to get copied, on the fault that the write causes. `exec` then discards the child's whole address space and loads the new program, so almost nothing of the parent was ever copied. (`vfork` and `posix_spawn` avoid even the page-table copy.)
3. A copying young-generation collector does work proportional to the **live** objects, not the generation's size: it traces from roots (plus a remembered set of old-to-young references), copies the survivors out, and reclaims the whole area at once. Most young objects are already dead, so few are traced and copied. Allocation in the young generation is also a pointer bump into the freshly emptied area.

### Discussion question

No single strategy wins everywhere. A game engine needs predictable frame times and control over layout: manual or ownership-based management, arenas and pools per frame or level, and no GC pauses during frames (engines with GC'd scripting languages limit allocation in hot paths). A web backend usually optimises developer productivity and throughput, with latency budgets in milliseconds: a modern tracing GC (Java, C#, Go) is a good fit, or Rust where tail latency and memory cost matter a lot. A mobile app needs low memory and smooth UI on constrained devices: ARC (Swift) gives deterministic release and no collector threads, at the cost of reference-count traffic and having to break cycles; Android's ART uses a concurrent GC tuned for pauses. Even within one program, mixed strategies are normal: Rust uses ownership by default and `Arc` where sharing is genuinely dynamic.

## lecture-12

### Check your understanding

1. With a cold cache: DNS (about one round trip to a resolver, possibly more behind it), the TCP handshake (one), the TLS 1.3 handshake (one), then the HTTP request, whose response starts arriving one round trip later. That's about three round trips plus DNS before the first response byte. HTTP/3 merges the transport and TLS handshakes in QUIC into a single round trip (zero with resumption, for replay-safe requests), so the request can go out after one round trip.
2. HTTP/2 multiplexes streams within one TCP connection, and TCP guarantees in-order delivery of the whole byte stream. If one packet is lost, the receiver's TCP stack holds back all later bytes, including frames for other streams that arrived intact, until the retransmission arrives. One loss therefore stalls every stream; on lossy networks, HTTP/2 over a single connection can be worse than HTTP/1.1 with several connections. QUIC orders streams independently, so a loss only stalls its own stream.
3. It protects past traffic against a future compromise of the server's long-term private key (stolen, leaked or legally demanded): an attacker who recorded encrypted sessions can't decrypt them later. TLS 1.3 provides it by allowing only ephemeral (EC)DHE key exchange: each session's keys come from fresh Diffie–Hellman key pairs that are discarded afterwards; the long-term key only signs the handshake to prove identity.

### Discussion question

Moving transport into user space on UDP made deployment and evolution fast: browsers and servers ship new congestion control and features with application updates instead of waiting years for operating systems and middleboxes to change. Encrypting almost all transport headers stops middleboxes from depending on (and ossifying) them, and lets QUIC add features like connection migration and 0-RTT. Costs: more CPU per byte (user-space processing, encryption, fewer hardware offloads, though segmentation offloads for UDP help), some networks block or throttle UDP so a TCP fallback is required, and encrypted headers make network debugging and operator tooling harder, since packet captures need keys to interpret.

## lecture-13

### Check your understanding

1. With `hash(key) mod n`, a key's node depends on n, so going from n to n + 1 nodes changes the node of almost every key (about n/(n + 1) of them), causing a mass migration or, for caches, a near-total miss storm. Consistent hashing maps keys and nodes onto a ring; a key belongs to the next node clockwise, so adding a node only takes over the arc just before it (about 1/(n + 1) of the keys), and removing a node only moves its own keys to its successor. Virtual nodes spread each node's share evenly.
2. Reads are guaranteed to overlap the latest acknowledged write when R + W > N: with N = 5, for example W = 3, R = 3, or W = 5, R = 1, or W = 1, R = 5. Write availability is favoured by a small W (writes succeed while most replicas are down), so W = 1, R = 5 keeps strong reads with maximum write availability but fragile reads, while W = 1, R = 1 favours both availability and latency but only gives eventual consistency, since the sets need not overlap.
3. At-least-once means a message can be delivered more than once: a consumer may process it and crash before acknowledging, or an acknowledgement may be lost, so the queue redelivers. If processing isn't idempotent, a redelivery charges a card twice or sends a second email. Making processing idempotent (record processed message IDs in the same transaction as the effect, use upserts or idempotency keys with downstream services) makes duplicates harmless, which is what "effectively once" means in practice.

### Discussion question

CAP says that during a network partition the system must choose, for each operation, between answering (availability) and guaranteeing the latest data (consistency); PACELC adds that even without partitions, global consistency costs latency, because replicas on different continents need round trips of 100 ms or more to agree. So offer per-feature guarantees: payments and balances need strong consistency (a single leader or consensus per account, accepting higher latency and refusing writes in a partition); likes and view counts can be eventually consistent and merged later (counters or CRDTs, low latency everywhere); profile pictures are immutable blobs served from a CDN, where caching makes them fast and staleness lasts only until the cache expires. Add read-your-writes for a user's own changes so the product feels consistent. Explain that "always available, always consistent, low latency everywhere" isn't achievable for all data, and turn it into explicit choices for each kind of data.
