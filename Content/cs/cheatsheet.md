# CS Fundamentals Cheat Sheet

Complexity tables, data structure costs, algorithm templates and systems facts on one page. Examples are in Python; the costs are the same in any language.

## Contents

- [Part I — Complexity](#part-i-complexity) (§1–4)
- [Part II — Data structures](#part-ii-data-structures) (§5–13)
- [Part III — Algorithms and patterns](#part-iii-algorithms-and-patterns) (§14–20)
- [Part IV — Systems](#part-iv-systems) (§21–25)
- [Part V — Design](#part-v-design) (§26–27)

## Part I — Complexity

### 1. Big-O classes

| Class | Name | Typical source | Max n in ~1 s |
|---|---|---|---|
| O(1) | constant | index, hash lookup | any |
| O(log n) | logarithmic | binary search, balanced tree op | any |
| O(√n) | square root | trial division to √n | 10¹⁴ |
| O(n) | linear | one pass | 10⁸ |
| O(n log n) | linearithmic | sorting, divide and conquer | 10⁶–10⁷ |
| O(n²) | quadratic | all pairs | 10⁴ |
| O(n³) | cubic | all triples, Floyd–Warshall | 500 |
| O(2ⁿ) | exponential | all subsets | 20–25 |
| O(n!) | factorial | all permutations | 10–11 |

- Big-O: upper bound. Big-Ω: lower bound. Big-Θ: tight bound.
- Drop constants and lower-order terms: 5n² + 3n → O(n²).
- log base doesn't matter in Big-O: log₂ n = log₁₀ n × 3.32.
- Two independent inputs stay separate: O(n + m), O(n·m).

### 2. Reading complexity from code

| Code shape | Cost |
|---|---|
| sequential blocks | add: O(a + b) |
| nested loops over n | multiply: O(n²) |
| loop that halves or doubles `i` | O(log n) |
| `for i in range(n): for j in range(i, n)` | n(n+1)/2 = O(n²) |
| recursion with b branches, depth d | O(bᵈ) calls |
| recursion T(n) = 2T(n/2) + O(n) | O(n log n) |
| recursion T(n) = T(n/2) + O(1) | O(log n) |
| recursion T(n) = 2T(n/2) + O(1) | O(n) |
| memoised recursion | (number of states) × (work per state) |

Hidden costs in Python: `x in list` O(n), `list.insert(0, x)`/`pop(0)` O(n), slicing O(k), `s + t` on strings O(len), `sorted` O(n log n), `min`/`max`/`sum` O(n).

Master theorem for T(n) = a·T(n/b) + O(nᵈ): if d > log_b a → O(nᵈ); if d = log_b a → O(nᵈ log n); if d < log_b a → O(n^(log_b a)).

### 3. Data structure operation costs

| Structure | Access | Search | Insert | Delete | Notes |
|---|---|---|---|---|---|
| array / dynamic array | O(1) | O(n) | O(n); end amortized O(1) | O(n); end O(1) | contiguous, cache friendly |
| sorted array | O(1) | O(log n) | O(n) | O(n) | binary search |
| singly linked list | O(n) | O(n) | O(1) at head / known node | O(1) after known node | |
| doubly linked list | O(n) | O(n) | O(1) at known node | O(1) at known node | |
| stack / queue / deque | top/ends O(1) | O(n) | O(1) | O(1) | |
| hash table | — | O(1) avg, O(n) worst | O(1) avg | O(1) avg | no order |
| balanced BST | O(log n) | O(log n) | O(log n) | O(log n) | sorted, range queries |
| binary heap | min O(1) | O(n) | O(log n) | pop min O(log n) | build O(n) |
| trie | — | O(k) | O(k) | O(k) | k = key length |
| union-find | — | find ≈ O(1) amortized | union ≈ O(1) | — | with path compression + rank |

### 4. Sorting algorithms

| Algorithm | Best | Average | Worst | Space | Stable | Notes |
|---|---|---|---|---|---|---|
| bubble | O(n) | O(n²) | O(n²) | O(1) | yes | teaching only |
| insertion | O(n) | O(n²) | O(n²) | O(1) | yes | great for tiny or nearly sorted input |
| selection | O(n²) | O(n²) | O(n²) | O(1) | no | fewest swaps |
| merge | O(n log n) | O(n log n) | O(n log n) | O(n) | yes | linked lists, external sort |
| quick | O(n log n) | O(n log n) | O(n²) | O(log n) | no | fastest in practice; random pivot |
| heap | O(n log n) | O(n log n) | O(n log n) | O(1) | no | guaranteed, in place |
| counting | O(n + k) | O(n + k) | O(n + k) | O(n + k) | yes | small integer range k |
| radix | O(d(n + b)) | same | same | O(n + b) | yes | d digits in base b |
| Timsort | O(n) | O(n log n) | O(n log n) | O(n) | yes | Python (Powersort merging since 3.11), Java objects |

Comparison sorts need Ω(n log n) comparisons in the worst case.

## Part II — Data structures

### 5. Arrays and strings

```python
a = [0] * n                  # preallocate
grid = [[0] * cols for _ in range(rows)]   # NOT [[0] * cols] * rows (shared rows)
a[::-1]                      # reversed copy
a[i], a[j] = a[j], a[i]      # swap
"".join(parts)               # build strings in O(total length)
ord("a"), chr(97)            # char <-> code
s.isalnum(), s.lower()
```

Prefix sums: `p[0] = 0; p[i+1] = p[i] + a[i]`; sum of `a[l:r]` = `p[r] - p[l]`.

Difference array (range add): `d[l] += v; d[r] -= v`, then prefix-sum `d`.

### 6. Linked lists

```python
class Node:
    def __init__(self, val, next=None): self.val, self.next = val, next

def reverse(head):
    prev = None
    while head:
        head.next, prev, head = prev, head, head.next
    return prev

dummy = Node(0, head)        # dummy head: no special case for the first node
slow = fast = head           # middle / cycle detection (Floyd)
while fast and fast.next:
    slow, fast = slow.next, fast.next.next
```

Patterns: dummy head, fast/slow pointers, k-ahead pointer (k-th from end), reverse in place, merge two sorted lists.

### 7. Stacks, queues and deques

```python
stack = []; stack.append(x); stack.pop(); stack[-1]
from collections import deque
q = deque(); q.append(x); q.popleft(); q.appendleft(x); q.pop()
```

| Use a stack for | Use a queue for |
|---|---|
| matching brackets, undo | BFS, level order |
| DFS without recursion | producer–consumer buffers |
| monotonic stack: next greater/smaller | sliding window max (monotonic deque) |
| evaluating expressions | round-robin scheduling |

Queue from two stacks: push to `inbox`; pop from `outbox`, refilling it from `inbox` when empty (amortized O(1)).

### 8. Hash tables

```python
d = {}; d.get(k, 0); d.setdefault(k, []).append(v)
from collections import Counter, defaultdict, OrderedDict
Counter("hello").most_common(1)       # [('l', 2)]
groups = defaultdict(list)
s = set(); s.add(x); x in s; a & b; a | b; a - b
```

- Average O(1); worst O(n) under collisions. Resize at load factor ~0.75 (amortized O(1) insert).
- Collision handling: separate chaining (lists per bucket) or open addressing (linear/quadratic probing, Robin Hood).
- Keys must be immutable/hashable: `tuple` yes, `list` no. Equal keys ⇒ equal hashes.
- LRU cache = hash map + doubly linked list (or `OrderedDict` with `move_to_end`).

### 9. Trees and traversals

```python
def dfs(n):                       # template: answer from children, then combine
    if not n: return 0
    l, r = dfs(n.left), dfs(n.right)
    return 1 + max(l, r)

def level_order(root):
    out, q = [], deque([root] if root else [])
    while q:
        out.append([n.val for n in q])
        q = deque(c for n in q for c in (n.left, n.right) if c)
    return out
```

| Traversal | Order | Use |
|---|---|---|
| preorder | node, left, right | copy/serialise a tree |
| inorder | left, node, right | sorted order of a BST |
| postorder | left, right, node | delete, compute heights/sizes |
| level order | by depth (BFS) | shortest depth, right-side view |

Facts: a tree with n nodes has n − 1 edges. Perfect binary tree of height h: 2^(h+1) − 1 nodes. Balanced height: O(log n).

### 10. Binary search trees and balanced trees

- BST invariant: left subtree < node < right subtree (validate with min/max bounds, not just children).
- Search/insert/delete O(h); h = O(log n) balanced, O(n) degenerate (sorted inserts).
- Delete with two children: replace with inorder successor (min of right subtree).
- Self-balancing: **AVL** (strict balance, faster lookups), **red-black** (looser, fewer rotations; `std::map`, Java `TreeMap`, C# `SortedDictionary`), **B-tree/B+ tree** (wide nodes, few disk reads; database and filesystem indexes; Rust `BTreeMap`).
- Python has no built-in sorted map: use `bisect` on a list or the `sortedcontainers` package.

### 11. Heaps

```python
import heapq
heapq.heapify(a)                 # O(n), min-heap in place
heapq.heappush(h, x); heapq.heappop(h); h[0]   # peek
heapq.heappush(h, -x)            # max-heap by negation
heapq.heappush(h, (priority, count, item))     # tie-breaker avoids comparing items
heapq.nlargest(k, a); heapq.nsmallest(k, a)
```

- Array layout: parent `(i - 1) // 2`, children `2i + 1`, `2i + 2`.
- Top k largest: min-heap of size k → O(n log k). k-th largest: its root.
- Merge k sorted lists: heap of list heads → O(n log k).
- Running median: max-heap (low half) + min-heap (high half), rebalance sizes.

### 12. Tries and union-find

```python
class Trie:
    def __init__(self): self.root = {}
    def insert(self, w):
        n = self.root
        for ch in w: n = n.setdefault(ch, {})
        n["$"] = True
    def starts_with(self, p):
        n = self.root
        for ch in p:
            if ch not in n: return False
            n = n[ch]
        return True

parent = list(range(n))
def find(x):
    while parent[x] != x:
        parent[x] = parent[parent[x]]   # path halving
        x = parent[x]
    return x
size = [1] * n
def union(a, b):
    ra, rb = find(a), find(b)
    if ra == rb: return False           # already connected: edge would form a cycle
    if size[ra] < size[rb]: ra, rb = rb, ra
    parent[rb] = ra; size[ra] += size[rb]   # union by size: small tree under big
    return True
```

Union-find with path compression (or halving) and union by size or rank: nearly O(1) per operation (inverse Ackermann).

### 13. Graphs

| Representation | Space | Edge check | Neighbours | Use |
|---|---|---|---|---|
| adjacency list | O(V + E) | O(deg) | O(deg) | default (sparse) |
| adjacency matrix | O(V²) | O(1) | O(V) | dense, small V |
| edge list | O(E) | O(E) | O(E) | Kruskal, Bellman–Ford |

```python
adj = defaultdict(list)
for u, v in edges: adj[u].append(v); adj[v].append(u)
DIRS = ((1, 0), (-1, 0), (0, 1), (0, -1))     # grid neighbours
```

Terms: directed/undirected, weighted, cycle, DAG, connected component, degree (in/out), bipartite (2-colourable, no odd cycle), tree (connected, V − 1 edges).

## Part III — Algorithms and patterns

### 14. Binary search

```python
def first_true(lo, hi, ok):      # ok: False...False True...True
    while lo < hi:               # search space [lo, hi]; hi means "none true"
        mid = (lo + hi) // 2
        if ok(mid): hi = mid
        else: lo = mid + 1
    return lo                    # hi itself if none true (pass hi = len)

import bisect
bisect.bisect_left(a, x)         # first index with a[i] >= x
bisect.bisect_right(a, x)        # first index with a[i] > x
```

- Search on the answer: "minimum x such that feasible(x)", when feasible is monotonic.
- Rotated array: one half is always sorted; check whether target lies in it.
- Overflow-safe midpoint: `lo + (hi - lo) // 2`.

### 15. BFS, DFS and topological sort

```python
def bfs(start):
    seen, q = {start}, deque([start])
    while q:
        u = q.popleft()
        for v in adj[u]:
            if v not in seen: seen.add(v); q.append(v)

def topo_sort(n, edges):         # Kahn's algorithm
    indeg, adj = [0] * n, defaultdict(list)
    for u, v in edges: adj[u].append(v); indeg[v] += 1
    q = deque(i for i in range(n) if indeg[i] == 0)
    order = []
    while q:
        u = q.popleft(); order.append(u)
        for v in adj[u]:
            indeg[v] -= 1
            if indeg[v] == 0: q.append(v)
    return order if len(order) == n else None   # None: cycle
```

- BFS: shortest path in unweighted graphs; multi-source BFS starts with all sources in the queue.
- DFS cycle detection in directed graphs: white/grey/black colouring (a grey neighbour = back edge = cycle).
- Both O(V + E). Mark visited when enqueuing.

### 16. Shortest paths and spanning trees

| Algorithm | Problem | Complexity | Limits |
|---|---|---|---|
| BFS | single source, unweighted | O(V + E) | weights all equal |
| 0-1 BFS | weights 0 or 1 | O(V + E) | deque |
| Dijkstra | single source, weights ≥ 0 | O((V + E) log V) | no negative edges |
| Bellman–Ford | single source, negative weights | O(V·E) | detects negative cycles |
| Floyd–Warshall | all pairs | O(V³) | small V |
| A* | single pair with heuristic | ≤ Dijkstra | consistent (monotone) heuristic |
| Kruskal | minimum spanning tree | O(E log E) | sort edges + union-find |
| Prim | minimum spanning tree | O(E log V) | heap |

```python
def dijkstra(adj, src):          # adj[u] = [(v, w), ...]
    dist, h = {src: 0}, [(0, src)]
    while h:
        d, u = heapq.heappop(h)
        if d > dist.get(u, float("inf")): continue   # stale entry
        for v, w in adj[u]:
            nd = d + w
            if nd < dist.get(v, float("inf")):
                dist[v] = nd; heapq.heappush(h, (nd, v))
    return dist
```

### 17. Two pointers, sliding window, prefix sums

```python
left = 0                          # variable window template
for right, x in enumerate(a):
    add(x)
    while window_invalid():
        remove(a[left]); left += 1
    best = max(best, right - left + 1)
```

| Clue in the problem | Pattern |
|---|---|
| sorted array, pair/triple with a sum | two pointers from both ends |
| contiguous subarray/substring, longest/shortest | sliding window |
| subarray sum equals k (negatives allowed) | prefix sum + hash map of counts |
| in-place filtering | read/write pointers |
| linked list middle or cycle | fast/slow pointers |
| sliding window maximum | monotonic deque |

### 18. Recursion and backtracking

```python
def subsets(nums):
    out, path = [], []
    def go(i):
        if i == len(nums): out.append(path[:]); return
        go(i + 1)                         # skip nums[i]
        path.append(nums[i]); go(i + 1); path.pop()   # take, recurse, undo
    go(0); return out
```

- Template: choose, explore, un-choose. Prune early when a partial choice can't succeed.
- Counts: subsets 2ⁿ, permutations n!, combinations C(n, k) = n! / (k!(n − k)!).
- Duplicates: sort first, then skip `nums[i] == nums[i-1]` at the same depth.
- Classic problems: subsets, permutations, combination sum, N-queens, word search, Sudoku.

### 19. Dynamic programming

Recipe: state in words → transition → base cases → order → answer → space optimisation.

| Problem | State | Transition | Cost |
|---|---|---|---|
| climbing stairs / Fibonacci | `dp[i]` ways to reach i | `dp[i-1] + dp[i-2]` | O(n) |
| house robber | best up to i | `max(dp[i-1], dp[i-2] + a[i])` | O(n) |
| coin change (min coins) | fewest for amount x | `min(dp[x - c] + 1)` | O(amount·coins) |
| 0/1 knapsack | best value with capacity w | `max(dp[w], dp[w - wt] + val)`, w descending | O(n·W) |
| longest increasing subsequence | LIS ending at i | `max(dp[j] + 1)` for j < i, a[j] < a[i] | O(n²); O(n log n) with patience + bisect |
| longest common subsequence | LCS of prefixes i, j | match: `dp[i-1][j-1] + 1`, else `max(dp[i-1][j], dp[i][j-1])` | O(m·n) |
| edit distance | distance of prefixes i, j | `1 + min(insert, delete, replace)` | O(m·n) |
| unique grid paths | paths to (r, c) | `dp[r-1][c] + dp[r][c-1]` | O(R·C) |

```python
from functools import cache
@cache
def solve(i, j): ...              # top-down memoisation
```

Greedy works when an exchange argument holds: interval scheduling by earliest end, Huffman coding, coin systems like `[1, 5, 10, 25]`, jump game.

### 20. Bit manipulation

| Expression | Meaning |
|---|---|
| `x & 1` | odd? |
| `x & (x - 1)` | clear lowest set bit; `== 0` ⇒ power of two (x > 0) |
| `x & -x` | lowest set bit |
| `x ^ x == 0`, `x ^ 0 == x` | XOR cancels: find the single non-duplicate |
| `x >> k`, `x << k` | divide / multiply by 2ᵏ |
| `(x >> i) & 1` | bit i |
| `x \| (1 << i)`, `x & ~(1 << i)`, `x ^ (1 << i)` | set, clear, toggle bit i |
| `bin(x).count("1")`, `x.bit_count()` | popcount |
| `for mask in range(1 << n)` | enumerate all subsets of n items |

Two's complement: −x = ~x + 1. Signed overflow is undefined in C; Python ints don't overflow.

## Part IV — Systems

### 21. Concurrency

| Term | Meaning |
|---|---|
| concurrency vs parallelism | overlapping in time vs simultaneously on several cores |
| race condition | outcome depends on thread timing |
| data race | concurrent access to the same memory, at least one write, no synchronisation |
| critical section | code that touches shared state; one thread at a time |
| mutex | lock with an owner; one holder at a time |
| read–write lock | many readers or one writer |
| semaphore | counter of N permits; `acquire`/`release` (P/V, wait/signal) |
| condition variable | wait (releasing a mutex) until notified; always re-check in a `while` loop |
| monitor | object whose methods run under one lock, with condition variables |
| atomic operation | indivisible read-modify-write (`fetch_add`, compare-and-swap) |
| spinlock | busy-waits; only for very short critical sections |
| deadlock | cycle of threads waiting on each other |
| livelock | threads keep reacting to each other without progress |
| starvation | a thread never gets the resource |
| thread pool | fixed workers pulling tasks from a queue |

Deadlock (Coffman) conditions: mutual exclusion, hold and wait, no preemption, circular wait. Prevent with a global lock order, try-lock with timeout, or acquiring all locks at once.

```python
import threading, queue
lock = threading.Lock()
with lock: ...
sem = threading.Semaphore(3)
with sem: ...
cond = threading.Condition()
with cond:
    while not ready: cond.wait()     # loop: spurious wakeups
q = queue.Queue(maxsize=100)         # thread-safe, blocking producer–consumer
from concurrent.futures import ThreadPoolExecutor, ProcessPoolExecutor
```

Async/await: cooperative tasks on few threads; best for I/O-bound work. Threads: preemptive, for blocking or CPU work. Python's GIL serialises bytecode: use processes for CPU-bound parallelism (free-threaded builds, experimental in 3.13 and supported from 3.14, remove this limit).

| Language | Mutex | Atomics | Async |
|---|---|---|---|
| Rust | `Mutex<T>`, `RwLock<T>` | `AtomicUsize` + `Ordering` | `async`/`.await` + Tokio |
| C# | `lock`, `SemaphoreSlim` | `Interlocked` | `Task`, `async`/`await` |
| Swift | `Mutex` (Synchronization), actors | `Atomic<T>` | `async`/`await`, actors |
| Java | `synchronized`, `ReentrantLock` | `AtomicInteger` | `CompletableFuture`, virtual threads |
| Go | `sync.Mutex` | `sync/atomic` | goroutines + channels |

### 22. Memory

| | Stack | Heap |
|---|---|---|
| holds | call frames, locals of known size | dynamic, shared or long-lived data |
| allocation | move a pointer: very fast | allocator search: slower |
| freed | automatically on return | by you, GC, refcount or owner |
| size | small (1–8 MB per thread) | large |
| failure | stack overflow | out of memory, fragmentation, leaks |

| Strategy | Languages | Pros | Cons |
|---|---|---|---|
| manual | C | full control | leaks, use-after-free, double free |
| RAII / ownership | C++, Rust | deterministic, zero-cost | learning curve (Rust borrow rules) |
| reference counting | Swift ARC, Python, `Rc`/`Arc`, `shared_ptr` | predictable timing | cycles leak (use weak), count updates cost |
| tracing GC (mark-sweep, generational, concurrent) | Java, C#, Go, JS | easy, handles cycles | pauses, extra memory, nondeterministic cleanup |

Generational hypothesis: most objects die young, so collect the young generation often and the old one rarely.

### 23. Operating systems

- **Process**: own address space, file descriptors, ≥1 thread. **Thread**: own stack and registers, shares the heap.
- **Context switch**: save one thread's registers, load another's; thread switches are cheaper than process switches (no address-space change, no TLB flush).
- **System call**: controlled jump from user mode into the kernel (`read`, `write`, `fork`, `mmap`).
- **Scheduling**: FCFS, shortest job first, round robin (time slices), priority, multilevel feedback queues; Linux uses EEVDF (since 6.6), before that CFS.
- **Virtual memory**: each process sees its own address space; the MMU maps pages (usually 4 KB) to physical frames via page tables, cached in the TLB. A **page fault** loads a missing page; **thrashing** = constant paging.
- **Page replacement**: LRU (approximated by the clock algorithm), FIFO, optimal (theoretical).
- **IPC**: pipes, sockets, shared memory, message queues, signals.
- **fork/exec**: `fork` copies the process (copy-on-write), `exec` replaces its program.
- **Memory hierarchy**: registers < L1 (~1 ns) < L2 < L3 < RAM (~100 ns) < SSD (~100 µs) < network.

### 24. Networking

| Layer (TCP/IP) | Protocols | Unit |
|---|---|---|
| application | HTTP, DNS, TLS*, SMTP, SSH, WebSocket | message |
| transport | TCP, UDP, QUIC | segment / datagram |
| internet | IP, ICMP | packet |
| link | Ethernet, Wi-Fi, ARP | frame |

TLS* really sits between transport and application; it's listed here by convention.

| TCP | UDP |
|---|---|
| connection (SYN, SYN-ACK, ACK) | connectionless |
| reliable, ordered, retransmits | best effort, may drop or reorder |
| flow + congestion control | none |
| HTTP/1.1, HTTP/2, databases, SSH | DNS, VoIP, games, video, QUIC (HTTP/3) |

HTTP: methods GET (safe, idempotent), POST, PUT (idempotent), PATCH, DELETE (idempotent). Status: 200 OK, 201 Created, 204 No Content, 301/302 redirect, 304 Not Modified, 400, 401 Unauthorized (meaning not authenticated), 403 Forbidden, 404, 409 Conflict, 429 Too Many Requests, 500, 502 Bad Gateway, 503 Service Unavailable.

URL visit: DNS → TCP (or QUIC) → TLS handshake → HTTP request → response → render (+ subresources). Ports: 80 HTTP, 443 HTTPS, 53 DNS, 22 SSH, 5432 PostgreSQL.

### 25. Databases

| | SQL (relational) | NoSQL |
|---|---|---|
| model | tables, fixed schema, joins | key-value, document, wide-column, graph |
| consistency | ACID transactions | often eventual, tunable |
| scaling | vertical, read replicas, sharding with effort | horizontal by design |
| examples | PostgreSQL, MySQL, SQLite | Redis, DynamoDB, MongoDB, Cassandra |

- **ACID**: atomicity, consistency, isolation, durability.
- **Isolation levels** (weakest → strongest): read uncommitted, read committed, repeatable read, serializable. Anomalies: dirty read, non-repeatable read, phantom, lost update, write skew.
- **Index**: B+ tree (range queries) or hash (equality); speeds reads, slows writes. Composite index (a, b) helps queries on a, or a and b, not b alone.
- **Normalisation** removes duplication; **denormalisation** duplicates for read speed.
- N + 1 query problem: one query per row in a loop; fix with a join or batch load.

```sql
SELECT u.name, COUNT(o.id) AS orders
FROM users u LEFT JOIN orders o ON o.user_id = u.id
GROUP BY u.id, u.name HAVING COUNT(o.id) > 5
ORDER BY orders DESC LIMIT 10;
CREATE INDEX idx_orders_user ON orders(user_id);
```

## Part V — Design

### 26. System design

Steps: requirements (functional, non-functional) → estimates → API → data model → high-level design → deep dive → bottlenecks and trade-offs.

| Building block | Use |
|---|---|
| load balancer (L4/L7) | spread load, health checks; round robin, least connections, consistent hashing |
| cache (Redis, Memcached) | cache-aside, write-through, write-back; eviction LRU/LFU; TTL |
| CDN | static and edge-cached content near users |
| replication | leader–follower (read scaling, failover), multi-leader, leaderless (quorums) |
| sharding / partitioning | by hash (even spread) or range (range scans, hot spots) |
| message queue / log | Kafka, RabbitMQ, SQS: decoupling, buffering, async work, at-least-once delivery |
| rate limiter | token bucket, leaky bucket, sliding window |
| object storage | S3-style blobs: images, video, backups |

- **CAP**: during a partition choose consistency or availability. **PACELC**: else, latency or consistency.
- Consistency models: strong, read-your-writes, monotonic reads, eventual.
- Idempotency keys make retries safe. Exactly-once = at-least-once + idempotent processing.
- Availability: 99.9 % ≈ 8.8 h downtime a year; 99.99 % ≈ 53 min.

| Quantity | Value |
|---|---|
| seconds per day | 86,400 (≈ 10⁵) |
| 1 M requests/day | ≈ 12 req/s |
| L1 / RAM / SSD / same-DC round trip / cross-continent | 1 ns / 100 ns / 100 µs / 0.5 ms / ~100 ms |
| 2¹⁰ / 2²⁰ / 2³⁰ / 2⁴⁰ | KB / MB / GB / TB |

### 27. OOP, SOLID and design patterns

| Pillar | One line |
|---|---|
| encapsulation | hide state behind methods that keep it valid |
| abstraction | expose what, hide how |
| inheritance | is-a reuse of a base class |
| polymorphism | one interface, many implementations (dynamic dispatch) |

| SOLID | Rule |
|---|---|
| S | one reason to change |
| O | extend without modifying |
| L | subtypes honour the base type's contract |
| I | small, focused interfaces |
| D | depend on abstractions; inject dependencies |

| Category | Patterns |
|---|---|
| creational | factory method, abstract factory, builder, singleton, prototype |
| structural | adapter, decorator, facade, proxy, composite |
| behavioural | strategy, observer, command, iterator, state, template method |

Also: composition over inheritance, DRY, KISS, YAGNI, law of Demeter, dependency injection, immutability.
