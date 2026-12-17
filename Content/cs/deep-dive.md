# CS Fundamentals Deep Dive — How It Really Works

Thirteen lectures on what's underneath the interview answers: how caches shape data structure performance, how hash tables and balanced trees are engineered, how to analyse and design algorithms, how locks and atomics really work, and how memory, networks and distributed systems behave. For readers who finished the Introduction (or already know the basics) and want to reason from first principles.

Examples are in Python unless a lecture needs another language to show the mechanism (Rust for atomics, C for raw memory).

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **Code example** and **Walk through** | Runnable code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Experiments and tools to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** Asymptotic results (Big-O bounds, correctness proofs) hold everywhere. Timings, cache sizes and latencies you measure are evidence about one machine, language runtime and workload, not universal facts. Numbers quoted here are typical orders of magnitude.

## Contents

- [Phase I — Data structures under the hood](#phase-i-data-structures-under-the-hood)
  - [01. Memory hierarchy, caches and locality](#lecture-01)
  - [02. Hash tables in depth](#lecture-02)
  - [03. Balanced search trees and B-trees](#lecture-03)
  - [04. Graph algorithms: shortest paths, ordering and union-find](#lecture-04)
- [Phase II — Designing and analysing algorithms](#phase-ii-designing-and-analysing-algorithms)
  - [05. Recurrences, divide and conquer, and amortized analysis](#lecture-05)
  - [06. Dynamic programming, systematically](#lecture-06)
  - [07. Greedy algorithms, backtracking and hard problems](#lecture-07)
- [Phase III — Concurrency](#phase-iii-concurrency)
  - [08. Threads, scheduling and context switches](#lecture-08)
  - [09. Locks: mutexes, semaphores and condition variables](#lecture-09)
  - [10. Deadlock, atomics and memory ordering](#lecture-10)
- [Phase IV — Systems and scale](#phase-iv-systems-and-scale)
  - [11. Virtual memory, allocators and garbage collection](#lecture-11)
  - [12. Networking: TCP, TLS and the life of a request](#lecture-12)
  - [13. Designing scalable systems](#lecture-13)

## Phase I — Data structures under the hood

<a id="lecture-01"></a>
### Lecture 01 — Memory hierarchy, caches and locality

#### You will be able to

- Explain why two algorithms with the same Big-O can differ tenfold in speed.
- Predict which access patterns are cache-friendly and which aren't.
- Explain false sharing and how padding avoids it.

#### Why this matters

Big-O counts operations as if every memory access cost the same. It doesn't: reading a value already in the L1 cache takes about a nanosecond, while fetching it from main memory takes about a hundred. For many programs the memory access pattern, not the operation count, decides performance. That is why arrays beat linked lists in practice, why B-trees exist, and why "iterate rows, not columns" is real advice.

#### Key definitions

- **Cache line**: the unit of transfer between memory and the CPU caches, typically **64 bytes**. Reading one byte brings in its whole line.
- **Spatial locality**: the tendency to access memory **near** recently accessed memory, such as the next element of an array.
- **Temporal locality**: the tendency to access the **same** memory again soon, such as a loop counter or a hot hash table bucket.
- **Cache miss**: an access whose data isn't in a given cache level, so it must be fetched from a slower level; misses in the last-level cache go to main memory.
- **False sharing**: threads on different cores writing **different variables that share a cache line**, forcing the line to bounce between cores although no data is actually shared.

#### How it works

```text
            size          latency (approx.)
registers   < 1 KB        < 1 ns
L1 cache    32–64 KB      ~1 ns      per core
L2 cache    256 KB–2 MB   ~4 ns      per core
L3 cache    8–64 MB       ~15 ns     shared
RAM         GBs           ~100 ns
SSD         TBs           ~100 µs
```

The CPU fetches whole cache lines and **prefetches** lines it predicts you'll need, which works well for sequential and regular strided access. An array scan therefore pays for roughly one miss per 64 bytes, and the prefetcher hides most of those. A linked list or a tree with nodes scattered across the heap pays a potential miss on every pointer it follows, because the next address isn't known until the current node arrives.

On multicore machines, caches are kept **coherent**: before a core writes a line, other cores' copies are invalidated. When two cores keep writing to the same line, it ping-pongs between them, which is the cost behind false sharing and contended locks (Lecture 09).

#### Code example

```python
import time
from array import array

N = 2000
grid = [array("d", [1.0]) * N for _ in range(N)]   # each row is a contiguous array

def sum_rows(g):
    total = 0.0
    for row in g:                 # row by row: walks each array sequentially
        for x in row:
            total += x
    return total

def sum_cols(g):
    total = 0.0
    for c in range(N):            # column by column: jumps between arrays
        for r in range(N):
            total += g[r][c]
    return total

for f in (sum_rows, sum_cols):
    t = time.perf_counter(); f(grid); print(f.__name__, round(time.perf_counter() - t, 3))
```

#### Walk through

- Both functions do exactly N² additions: the same Big-O.
- `sum_rows` reads each row's buffer from start to end, so it uses every byte of every cache line it loads, and the prefetcher streams the next lines.
- `sum_cols` touches one 8-byte value per row and then jumps to the next row's buffer. With 2,000 rows of 16 KB each, a column scan touches 2,000 different lines before returning to the first row, by which time the line may have been evicted.
- In Python the interpreter overhead dominates, so the gap is modest; in C, Rust or C# the same experiment typically shows several times difference, and more for larger grids.

#### Pitfall

```rust
struct Counters { a: AtomicU64, b: AtomicU64 }   // a and b share a cache line
// Thread 1 increments a, thread 2 increments b: no logical sharing,
// but each write invalidates the other core's copy of the line.
```

Per-thread counters packed next to each other in an array or struct suffer the same way. Pad or align each hot, independently written value to its own cache line (`#[repr(align(64))]` in Rust, `[StructLayout]` with explicit size in C#, `alignas(64)` in C++), or give each thread a local counter and combine them at the end.

#### Verify it

- Run the experiment above, then repeat it in a compiled language you know and compare the ratio.
- On Linux, `perf stat -e cache-misses,cache-references ./program` counts misses; `lscpu` shows cache sizes and `getconf LEVEL1_DCACHE_LINESIZE` the line size.
- Time summing a list of numbers versus walking a linked list of the same numbers, for sizes that fit in L2 and sizes that don't.

#### Check your understanding

1. Why can an O(n) traversal of a linked list be much slower than an O(n) traversal of an array of the same values?
2. A 2D matrix in C is stored row-major. Which loop order should a matrix transpose or multiplication prefer, and why?
3. What is false sharing, and why doesn't it cause incorrect results, only slow ones?

#### Discussion question

Big-O deliberately ignores constant factors, but cache effects can be a factor of 10 to 100. Should interview answers mention them? When does the cache-aware choice change which data structure you'd recommend?

#### Summary

Memory is a hierarchy from nanosecond registers to hundred-nanosecond RAM. Caches move 64-byte lines and reward spatial and temporal locality, so contiguous, sequential access is fast and pointer chasing is slow. Coherence makes cores fight over lines that several of them write, even for different variables: false sharing.

<a id="lecture-02"></a>
### Lecture 02 — Hash tables in depth

#### You will be able to

- Explain how a hash function, load factor and resizing together give O(1) average operations.
- Compare separate chaining with open addressing, including deletion.
- Explain hash flooding attacks and how languages defend against them.

#### Why this matters

Hash tables are the most used data structure in interviews and in production. Knowing their internals lets you explain their worst case, choose good keys, size them up front, and avoid subtle bugs such as mutating keys or iterating while inserting.

#### Key definitions

- **Hash function**: a function that maps a key to an integer, **deterministically** (equal keys give equal hashes) and, ideally, spreading different keys uniformly.
- **Load factor**: the number of stored entries divided by the number of buckets; tables resize when it passes a threshold such as **0.75**.
- **Separate chaining**: collision handling where each bucket holds a **list** (or tree) of all entries that hash to it.
- **Open addressing**: collision handling where entries live in the bucket array itself and a collision **probes** other slots in a fixed sequence.
- **Hash flooding**: a denial-of-service attack that sends many keys crafted to collide, turning O(1) operations into O(n).

#### How it works

Insertion computes `h = hash(key)`, then `i = h mod capacity` (or `h & (capacity - 1)` when capacity is a power of two). With chaining, the entry is appended to bucket i's list. With **linear probing**, if slot i is taken it tries i + 1, i + 2, … until it finds the key or an empty slot.

```text
capacity 8, linear probing
insert "cat"  hash → 3          [ _ _ _ cat _ _ _ _ ]
insert "dog"  hash → 3, taken   [ _ _ _ cat dog _ _ _ ]   (probe to 4)
insert "emu"  hash → 4, taken   [ _ _ _ cat dog emu _ _ ] (probe to 5)
lookup "emu"  start at 4: dog ≠ emu, 5: found
```

Expected probe counts grow sharply as the table fills: with linear probing, an unsuccessful search at load factor α needs about ½(1 + 1/(1 − α)²) probes, roughly 8.5 at α = 0.75 and 50 at α = 0.9. So open-addressing tables resize early. When they resize, the capacity doubles and every entry is reinserted, since positions depend on the capacity.

Deletion with open addressing can't simply empty a slot, or later lookups stop early at the hole. Implementations either leave a **tombstone** that lookups skip, or shift following entries back.

Modern designs: Python's `dict` uses open addressing with a perturbed probe sequence and a separate compact array of entries (which keeps insertion order); Rust's `HashMap` uses SwissTable, which stores a byte of hash per slot and checks 16 slots at a time with SIMD; Java's `HashMap` chains and converts long chains into red-black trees.

#### Code example

```python
class LinearProbingMap:
    EMPTY, TOMB = object(), object()

    def __init__(self, capacity=8):
        self.keys = [self.EMPTY] * capacity
        self.vals = [None] * capacity
        self.size = 0

    def _slot(self, key):
        mask = len(self.keys) - 1
        i = hash(key) & mask
        first_tomb = None
        while self.keys[i] is not self.EMPTY:
            if self.keys[i] is self.TOMB:
                first_tomb = i if first_tomb is None else first_tomb
            elif self.keys[i] == key:
                return i, True
            i = (i + 1) & mask
        return (first_tomb if first_tomb is not None else i), False

    def put(self, key, val):
        if (self.size + 1) / len(self.keys) > 0.7:
            self._grow()
        i, found = self._slot(key)
        if not found:
            self.size += 1
        self.keys[i], self.vals[i] = key, val

    def get(self, key):
        i, found = self._slot(key)
        return self.vals[i] if found else None

    def delete(self, key):
        i, found = self._slot(key)
        if found:
            self.keys[i], self.vals[i] = self.TOMB, None
            self.size -= 1

    def _grow(self):
        old = [(k, v) for k, v in zip(self.keys, self.vals)
               if k is not self.EMPTY and k is not self.TOMB]
        self.keys = [self.EMPTY] * (2 * len(self.keys))
        self.vals = [None] * len(self.keys)
        self.size = 0
        for k, v in old:
            self.put(k, v)

m = LinearProbingMap()
for w in ["cat", "dog", "emu", "fox", "gnu", "hen"]:
    m.put(w, len(w))
m.delete("dog")
print(m.get("emu"), m.get("dog"), len(m.keys))   # 3 None 16
```

#### Walk through

- `_slot` walks the probe sequence until it finds the key or an empty slot. Tombstones don't stop the search, because the key may be further along, but the first one is remembered as a place to reuse.
- `put` grows the table before the load factor passes 0.7, keeping probe sequences short.
- `delete` writes a tombstone instead of `EMPTY`, so a later lookup for a key that probed past this slot still finds it.
- `_grow` reinserts live entries into a table twice the size and drops tombstones. Six inserts push the load factor past 0.7 in a table of 8, so it ends with 16 slots.

#### Pitfall

```python
seen = {}
key = [1, 2]
# seen[key] = True        # TypeError: unhashable type: 'list'

class Point:
    def __init__(self, x, y): self.x, self.y = x, y
    def __eq__(self, o): return (self.x, self.y) == (o.x, o.y)
    def __hash__(self): return hash((self.x, self.y))

p = Point(1, 2)
s = {p}
p.x = 5                    # the hash of p changes, but it stays in its old bucket
print(p in s)              # False, although p is "in" the set
```

Never mutate the fields that a key's hash depends on while it's in a table. Make key types immutable (tuples, frozen dataclasses, records, value types), and when you override equality always override hashing consistently.

#### Verify it

- Instrument `LinearProbingMap._slot` to count probes, insert random keys, and plot average probes against load factor.
- Run `python3 -c "print(hash('a'))"` twice: string hashes differ between runs because of hash randomisation (`PYTHONHASHSEED`), a defence against hash flooding.
- Insert many keys whose hashes are equal (a class with `__hash__` returning 0) and time lookups as the count grows.

#### Check your understanding

1. Why does resizing by doubling keep insertion amortized O(1), and why must every entry be reinserted rather than copied?
2. Why can't open addressing delete an entry by simply marking its slot empty?
3. How does randomised hashing (SipHash with a secret per-process key) defend against hash flooding?

#### Discussion question

Java converts long collision chains into balanced trees, bounding the worst case at O(log n); Python and Rust rely on randomised hashing instead. What does each approach protect against, what does it cost, and could a language reasonably do both?

#### Summary

A hash table maps keys through a hash function to buckets. A bounded load factor and resizing by doubling give O(1) average operations; collisions are handled by chaining or by probing, and probing needs tombstones for deletion. Keys must hash consistently with equality and must not change. Adversarial collisions are defeated with secret, randomised hash functions or tree-shaped buckets.

<a id="lecture-03"></a>
### Lecture 03 — Balanced search trees and B-trees

#### You will be able to

- Explain how rotations restore balance without breaking the search-tree order.
- Compare AVL trees, red-black trees and B-trees and say where each is used.
- Explain why databases use B+ trees rather than binary trees or hash tables for indexes.

#### Why this matters

Ordered maps power range queries, leaderboards, schedulers, interval lookups and every database index. A plain binary search tree degrades to a linked list under sorted inserts, so real systems use trees that rebalance themselves. Knowing why they stay O(log n), and why disks prefer wide trees, lets you answer "why not just use a hash map?" with substance.

#### Key definitions

- **Tree rotation**: a local restructuring of a parent and child that changes their **heights** but preserves the inorder (sorted) order of the keys.
- **AVL tree**: a binary search tree in which the heights of every node's two subtrees differ by at most **one**.
- **Red-black tree**: a binary search tree whose nodes are coloured so that no red node has a red child and every root-to-leaf path has the same number of black nodes, which keeps height at most **2 log₂(n + 1)**.
- **B-tree**: a balanced search tree whose nodes hold **many keys** and children, with all leaves at the same depth; nodes split when full and merge when too empty.
- **Fanout**: the number of children per node; a higher fanout means a **shallower** tree.

#### How it works

A right rotation at `y` lifts its left child `x`:

```text
        y                x
       / \              / \
      x   C    ──►     A   y
     / \                  / \
    A   B                B   C
```

Inorder order is A, x, B, y, C before and after, so the tree is still a valid BST, but A moved up a level and C moved down. After an insert or delete, AVL trees walk back up and rotate wherever a height difference reaches 2 (at most two rotations per insert). Red-black trees recolour and rotate under a looser rule, so they do fewer rotations on writes and are slightly taller; they're the usual choice for in-memory ordered maps (C++ `std::map`, Java `TreeMap`, C# `SortedDictionary`).

On disk, each node visit is a block read costing microseconds (SSD) to milliseconds (spinning disk), so the goal is to minimise the number of nodes visited. A **B-tree** packs hundreds of keys into a node sized to a disk page (4–16 KB). With fanout 500, three levels index 500³ = 125 million keys, and the top levels stay cached in memory, so a lookup costs one or two disk reads. **B+ trees** keep all values in the leaves and link the leaves in order, so a range scan finds the first key and then reads leaves sequentially; that's the layout of indexes in PostgreSQL and MySQL InnoDB (SQLite uses B+ trees for tables and plain B-trees for indexes). Rust's `BTreeMap` uses a B-tree in memory for the cache reasons from Lecture 01.

Hash indexes answer only equality. B+ trees answer equality, ranges, prefixes and `ORDER BY`, which is why they're the default.

#### Code example

```python
class Node:
    def __init__(self, key):
        self.key, self.left, self.right, self.height = key, None, None, 1

def h(n): return n.height if n else 0
def fix(n): n.height = 1 + max(h(n.left), h(n.right))

def rotate_right(y):
    x = y.left
    y.left, x.right = x.right, y
    fix(y); fix(x)
    return x

def rotate_left(x):
    y = x.right
    x.right, y.left = y.left, x
    fix(x); fix(y)
    return y

def insert(n, key):                       # AVL insert
    if n is None:
        return Node(key)
    if key < n.key: n.left = insert(n.left, key)
    else:           n.right = insert(n.right, key)
    fix(n)
    balance = h(n.left) - h(n.right)
    if balance > 1:                       # left-heavy
        if key > n.left.key: n.left = rotate_left(n.left)    # left-right case
        return rotate_right(n)
    if balance < -1:                      # right-heavy
        if key < n.right.key: n.right = rotate_right(n.right)
        return rotate_left(n)
    return n

root = None
for k in range(1, 1024):                  # sorted inserts: the worst case for a plain BST
    root = insert(root, k)
print(h(root))                            # 10, not 1023
```

#### Walk through

- `insert` is an ordinary BST insert followed, on the way back up, by a height update and a balance check.
- If the left subtree is two taller, one right rotation fixes the left-left case; the left-right case first rotates the child left to turn it into left-left.
- Inserting 1 to 1,023 in order would build a plain BST of height 1,023. The AVL tree ends at height 10, which is log₂ 1024: every operation now costs about 10 comparisons.

#### Pitfall

Treating "balanced" as "perfectly balanced". A red-black tree can be up to twice as tall as the ideal, and AVL up to about 1.44 times, but both are O(log n), which is what matters. The opposite mistake is assuming a library's ordered map is a plain BST: unless the documentation guarantees O(log n), check. And for a mostly read, rarely written set of keys, a **sorted array** with binary search beats any tree: it's contiguous and has no pointers.

#### Verify it

- Insert sorted keys into the AVL code and into a version with the balancing removed, and print both heights.
- In PostgreSQL, create a table with an index and run `EXPLAIN ANALYZE` on equality and range queries; compare with a hash index (`USING hash`) on the same range query.
- Compute how many levels a B+ tree with fanout 200 needs for one billion keys.

#### Check your understanding

1. Why does a rotation preserve the binary-search-tree property?
2. Why do databases use B+ trees with large nodes instead of red-black trees?
3. When would a sorted array be a better choice than a balanced tree for an ordered set?

#### Discussion question

Skip lists offer O(log n) expected operations with a much simpler implementation and are easier to make concurrent; Redis and some databases use them. Why haven't they replaced balanced trees in standard libraries?

#### Summary

Self-balancing trees keep height O(log n) under any insertion order by rotating after updates. AVL trees are strictly balanced; red-black trees rotate less and are the usual in-memory ordered map. B-trees and B+ trees use huge fanout to stay three or four levels deep, matching disk pages and caches, and support range scans, which is why they index databases.

<a id="lecture-04"></a>
### Lecture 04 — Graph algorithms: shortest paths, ordering and union-find

#### You will be able to

- Implement Dijkstra's algorithm and explain its correctness and complexity.
- Produce a topological order of a DAG and detect cycles.
- Use union-find for connectivity and Kruskal's minimum spanning tree.

#### Why this matters

Routing, dependency resolution, build systems, network design and social graphs all reduce to a handful of graph algorithms. Interviewers expect BFS and DFS from everyone; Dijkstra, topological sort and union-find separate strong candidates, and they're short once the ideas are clear.

#### Key definitions

- **Relaxation**: improving a vertex's tentative distance using an edge: if `dist[u] + w(u, v) < dist[v]`, set `dist[v]` to the smaller value.
- **Dijkstra's algorithm**: a single-source shortest-path algorithm for **non-negative** edge weights that repeatedly finalises the closest unfinished vertex, using a priority queue.
- **Topological order**: an ordering of a directed graph's vertices in which every edge goes from an earlier vertex to a later one; it exists **if and only if** the graph has no cycle.
- **Union-find**: a structure (also called **disjoint set union**) that tracks which elements are in the same set, supporting `find` and `union` in nearly constant amortized time.
- **Minimum spanning tree**: a subset of edges that connects all vertices of a weighted undirected graph with the **least total weight** and no cycles.

#### How it works

**Dijkstra** keeps a heap of `(distance, vertex)` pairs. When a vertex is popped with distance d, d is final: every other route to it passes through some vertex still in the heap, whose distance is already ≥ d, and non-negative edges can only add to that. Each edge is relaxed once and may push a heap entry, so the cost is O((V + E) log V). Implementations push duplicates instead of decreasing keys and skip **stale** entries when popped.

**Topological sort** (Kahn's algorithm) repeatedly removes a vertex with no incoming edges; if vertices remain with incoming edges, they're on a cycle. The DFS alternative outputs vertices in reverse order of finishing.

**Union-find** stores a parent pointer per element; the root names the set. Two tricks make it fast: **path compression** (point nodes on a `find` path closer to the root) and **union by rank or size** (attach the smaller tree under the larger). Together they give O(α(n)) amortized per operation, where α, the inverse Ackermann function, is below 5 for any practical n.

**Kruskal's MST**: sort edges by weight and add each edge whose endpoints are in different sets (union-find), skipping edges that would form a cycle. O(E log E), dominated by sorting.

```mermaid
flowchart LR
    A -- 4 --> B
    A -- 1 --> C
    C -- 2 --> B
    B -- 1 --> D
    C -- 5 --> D
```

#### Code example

```python
import heapq
from collections import defaultdict

def dijkstra(edges, src):
    adj = defaultdict(list)
    for u, v, w in edges:
        adj[u].append((v, w))
    dist, heap = {src: 0}, [(0, src)]
    while heap:
        d, u = heapq.heappop(heap)
        if d > dist[u]:
            continue                          # stale entry
        for v, w in adj[u]:
            nd = d + w
            if nd < dist.get(v, float("inf")):
                dist[v] = nd                  # relaxation
                heapq.heappush(heap, (nd, v))
    return dist

edges = [("A", "B", 4), ("A", "C", 1), ("C", "B", 2), ("B", "D", 1), ("C", "D", 5)]
print(dijkstra(edges, "A"))   # {'A': 0, 'B': 3, 'C': 1, 'D': 4}

class DSU:
    def __init__(self, n):
        self.parent, self.size = list(range(n)), [1] * n
    def find(self, x):
        while self.parent[x] != x:
            self.parent[x] = self.parent[self.parent[x]]   # path halving
            x = self.parent[x]
        return x
    def union(self, a, b):
        ra, rb = self.find(a), self.find(b)
        if ra == rb:
            return False
        if self.size[ra] < self.size[rb]:
            ra, rb = rb, ra
        self.parent[rb] = ra
        self.size[ra] += self.size[rb]
        return True

def kruskal(n, weighted_edges):
    dsu, total = DSU(n), 0
    for w, u, v in sorted(weighted_edges):
        if dsu.union(u, v):
            total += w
    return total

print(kruskal(4, [(1, 0, 1), (3, 1, 2), (4, 0, 2), (2, 2, 3), (5, 1, 3)]))   # 6
```

#### Walk through

- From A, C is popped first (distance 1). Relaxing C→B gives B = 3, beating the direct edge of 4; C→D gives D = 6.
- B is popped at 3 and relaxes B→D to 4. The heap still contains the old entries (4, B) and (6, D); when they're popped, `d > dist[u]` skips them.
- Kruskal sorts edges by weight: (1, 0–1) joins, (2, 2–3) joins, (3, 1–2) joins and connects everything; (4, 0–2) and (5, 1–3) would form cycles and are skipped. Total weight 1 + 2 + 3 = 6.
- `DSU.union` attaches the smaller tree under the larger one, and `find` halves paths as it walks, keeping trees almost flat.

#### Pitfall

Using Dijkstra with negative edge weights, or "fixing" them by adding a constant to every edge. Adding a constant penalises paths with more edges, so it changes which path is shortest. Use Bellman–Ford for negative weights (it also detects negative cycles), or reweight with Johnson's method, which uses potentials rather than a constant.

#### Verify it

- Add an edge with weight −3 to the example and compare Dijkstra's output with a brute-force enumeration of paths.
- Count how many times `heappush` runs versus how many vertices exist, to see the stale entries.
- Remove path compression and union by size from `DSU`, union elements in a chain, and time `find`.

#### Check your understanding

1. Why can Dijkstra's algorithm skip a popped heap entry whose distance is larger than the recorded `dist[u]`?
2. What does it mean if Kahn's algorithm outputs fewer vertices than the graph has?
3. Why does Kruskal's algorithm need union-find, and what would it cost to check for cycles with DFS instead?

#### Discussion question

A map app needs shortest routes on a continental road graph with hundreds of millions of edges, answered in milliseconds. Plain Dijkstra is too slow. What ideas (A*, bidirectional search, precomputation such as contraction hierarchies) would you consider, and what do they trade?

#### Summary

Dijkstra finalises vertices in order of distance with a heap and relaxation: O((V + E) log V), non-negative weights only. A topological order exists exactly when a directed graph is acyclic, and Kahn's algorithm finds it or reveals the cycle. Union-find with path compression and union by size answers connectivity in near-constant time and powers Kruskal's minimum spanning tree.

## Phase II — Designing and analysing algorithms

<a id="lecture-05"></a>
### Lecture 05 — Recurrences, divide and conquer, and amortized analysis

#### You will be able to

- Write and solve the recurrence for a divide-and-conquer algorithm, with the master theorem or a recursion tree.
- Prove an amortized bound with aggregate analysis or the potential method.
- Explain why comparison sorting needs Ω(n log n) comparisons.

#### Why this matters

"What's the complexity?" is asked after every solution. For loops you can count; for recursion and for data structures that sometimes do expensive work (resizing, rebalancing, path compression from Lecture 04), you need recurrences and amortized analysis. Lower bounds tell you when to stop looking for a faster algorithm.

#### Key definitions

- **Recurrence relation**: an equation that defines a function's cost in terms of its cost on smaller inputs, such as **T(n) = 2T(n/2) + n**.
- **Master theorem**: a rule that solves recurrences of the form T(n) = a·T(n/b) + O(nᵈ) by comparing d with **log_b a**.
- **Amortized cost**: the cost per operation averaged over a **worst-case sequence** of operations, which bounds the total even if single operations are expensive.
- **Potential method**: an amortized analysis that stores "prepaid" work in a **potential function** of the data structure's state, charging cheap operations extra to pay for expensive ones later.
- **Lower bound**: a proof that **every** algorithm for a problem, in a given model of computation, needs at least a certain amount of work.

#### How it works

**Recursion trees.** Draw the calls level by level and add up each level's work. For merge sort, T(n) = 2T(n/2) + n: level k has 2ᵏ calls of size n/2ᵏ, so every level costs n, and there are log₂ n levels: Θ(n log n).

**Master theorem.** For T(n) = a·T(n/b) + Θ(nᵈ):

| Case | Result | Example |
|---|---|---|
| d > log_b a (the top level dominates) | Θ(nᵈ) | T(n) = 2T(n/2) + n² → Θ(n²) |
| d = log_b a (every level equal) | Θ(nᵈ log n) | merge sort → Θ(n log n); binary search T(n) = T(n/2) + 1 → Θ(log n) |
| d < log_b a (the leaves dominate) | Θ(n^(log_b a)) | Karatsuba T(n) = 3T(n/2) + n → Θ(n^1.585) |

Recurrences that shrink by subtraction, like T(n) = T(n − 1) + n (selection sort, quicksort's worst case), give Θ(n²); T(n) = 2T(n − 1) + 1 gives Θ(2ⁿ).

**Aggregate analysis** adds up the total cost of n operations and divides. For a doubling dynamic array, the copies cost 1 + 2 + 4 + … + n < 2n over n appends, so each append is amortized O(1).

**Potential method.** Define Φ(state) ≥ 0, starting at 0. An operation's amortized cost is its actual cost plus ΔΦ. If every amortized cost is O(1), the total actual cost is O(n). For the dynamic array, Φ = 2·size − capacity: a normal append costs 1 + 2 = 3; an append that doubles from capacity c costs c + 1 to copy and insert, but Φ drops from c to 2, so the amortized cost is still 3.

**Lower bound for sorting.** A comparison sort is a binary decision tree whose leaves are the n! possible orderings. A binary tree with n! leaves has height at least log₂(n!) ≈ n log₂ n − 1.44n, so some input needs that many comparisons.

#### Code example

```python
def count_ops(n, a, b, d):
    """Total work of T(n) = a*T(n/b) + n^d, counted directly."""
    if n <= 1:
        return 1
    return a * count_ops(n // b, a, b, d) + n ** d

for n in (2**10, 2**12, 2**14):
    ms = count_ops(n, 2, 2, 1)          # merge sort shape
    ka = count_ops(n, 3, 2, 1)          # Karatsuba shape
    print(n, round(ms / (n * n.bit_length()), 2), round(ka / n ** 1.585, 2))

class DynArray:
    def __init__(self):
        self.cap, self.size, self.copies = 1, 0, 0
    def append(self):
        if self.size == self.cap:
            self.copies += self.size    # copy everything into a buffer twice as big
            self.cap *= 2
        self.size += 1

arr = DynArray()
for _ in range(1_000_000):
    arr.append()
print(arr.copies / arr.size)            # about 1.05: amortized O(1) copying per append
```

#### Walk through

- `count_ops` evaluates a recurrence literally. Dividing by n log n for the merge-sort shape gives a ratio that settles near a constant, confirming Θ(n log n); dividing the Karatsuba shape by n^1.585 also settles, confirming the leaves-dominate case.
- `DynArray` counts element copies. After a million appends, the total number of copies is 1 + 2 + 4 + … + 2¹⁹ = 2²⁰ − 1 ≈ 1.05 million: about one copy per append, so appends are amortized O(1) even though the last resize copied over half a million elements at once.

#### Pitfall

Confusing amortized with average-case. Average-case complexity assumes a distribution of inputs (random keys, random pivots) and says nothing about an adversarial input. Amortized complexity is a guarantee for **every** sequence of operations: no input can make a million appends cost more than about two million copies. Also don't use amortized structures where each operation has a hard deadline (audio callbacks, real-time control): a single resize can blow the deadline. Pre-size them, or use structures with worst-case bounds.

#### Verify it

- Change `DynArray` to grow by a fixed 100 slots and rerun: copies per append now grow with n (amortized O(n)).
- Time Python's `list.append` for a million elements and look for occasional slow appends with `time.perf_counter_ns`.
- Compute log₂(n!) for n = 10, 100 and 1,000 with `math.lgamma` and compare with n log₂ n.

#### Check your understanding

1. Solve T(n) = 4T(n/2) + n and T(n) = T(n/2) + n with the master theorem.
2. Why does growing a dynamic array by a factor of 1.5 instead of 2 still give amortized O(1) appends? What does it trade?
3. Why doesn't the Ω(n log n) lower bound apply to counting sort?

#### Discussion question

Many interviewers accept "quicksort is O(n log n)" without qualification. When is it fair to quote average-case or amortized bounds, and when must you give the worst case? Consider a web server's request handler and a hard real-time controller.

#### Summary

Divide-and-conquer costs follow recurrences, solved by recursion trees or the master theorem by comparing the work at the top (nᵈ) with the number of leaves (n^(log_b a)). Amortized analysis, by aggregation or potentials, bounds the total cost of any sequence of operations, which is how doubling arrays, hash table resizing and union-find are justified. Lower bounds such as Ω(n log n) for comparison sorting say when no algorithm in the model can do better.

<a id="lecture-06"></a>
### Lecture 06 — Dynamic programming, systematically

#### You will be able to

- Turn a brute-force recursion into a memoised one and then into a bottom-up table.
- Define DP states precisely and count states × transitions to get the complexity.
- Reduce the memory of a DP table and reconstruct the actual solution, not just its value.

#### Why this matters

Dynamic programming questions scare people because they look like they need a flash of insight. They don't: almost every DP solution follows from the same steps, starting with an honest brute-force recursion. Knowing the method also helps outside interviews, in diff tools, spell checkers, bioinformatics, route planning and resource allocation.

#### Key definitions

- **Optimal substructure**: an optimal solution to the problem contains **optimal solutions to its subproblems**, so they can be combined.
- **Overlapping subproblems**: a plain recursion solves the **same subproblems repeatedly**, which is what makes caching pay off.
- **Memoisation**: top-down DP: the recursion **caches** each subproblem's result the first time it's computed.
- **Tabulation**: bottom-up DP: fill a **table** of subproblem results in an order where every dependency is computed first.
- **State space**: the set of all distinct subproblems, described by the **parameters** that identify one; its size times the work per state gives the complexity.

#### How it works

The method:

1. **Write a brute-force recursion** that tries every choice. Its parameters are the state.
2. **Check for overlap**: if the same parameters recur, cache them (memoisation). The complexity becomes (number of states) × (work per state).
3. **Convert to a table**: order the states so each depends only on states already filled.
4. **Shrink memory**: if row i depends only on row i − 1, keep two rows.
5. **Reconstruct the answer**: store the choice made at each state, or walk back through the table.

Common state shapes:

| Shape | State | Examples |
|---|---|---|
| prefix of one sequence | `dp[i]` | climbing stairs, house robber, longest increasing subsequence |
| prefixes of two sequences | `dp[i][j]` | edit distance, longest common subsequence |
| interval | `dp[l][r]` | burst balloons, matrix-chain order, palindromic substrings |
| item × capacity | `dp[i][w]` | 0/1 knapsack, subset sum |
| subset bitmask | `dp[mask][i]` | travelling salesman for n ≤ 20 |
| grid position | `dp[r][c]` | unique paths, minimum path sum |

#### Code example

Edit distance (Levenshtein): the fewest single-character inserts, deletes and replacements that turn `a` into `b`.

```python
from functools import cache

def edit_distance_top_down(a, b):
    @cache
    def d(i, j):                          # distance between a[:i] and b[:j]
        if i == 0: return j               # insert j characters
        if j == 0: return i               # delete i characters
        if a[i - 1] == b[j - 1]:
            return d(i - 1, j - 1)
        return 1 + min(d(i - 1, j),       # delete a[i-1]
                       d(i, j - 1),       # insert b[j-1]
                       d(i - 1, j - 1))   # replace
    return d(len(a), len(b))

def edit_distance(a, b):
    prev = list(range(len(b) + 1))        # row for i = 0
    for i in range(1, len(a) + 1):
        cur = [i] + [0] * len(b)
        for j in range(1, len(b) + 1):
            if a[i - 1] == b[j - 1]:
                cur[j] = prev[j - 1]
            else:
                cur[j] = 1 + min(prev[j], cur[j - 1], prev[j - 1])
        prev = cur                        # keep only one previous row
    return prev[-1]

print(edit_distance_top_down("kitten", "sitting"), edit_distance("kitten", "sitting"))   # 3 3
```

#### Walk through

- The state `(i, j)` means "the first i characters of `a` versus the first j of `b`". There are (m + 1)(n + 1) states and each does O(1) work, so both versions are O(m·n) time.
- Base cases: turning an empty string into `b[:j]` needs j inserts, and vice versa.
- When the last characters match, they cost nothing. Otherwise try the three edits and take the cheapest.
- The bottom-up version fills row i from row i − 1 and the current row's left neighbour, so it keeps one previous row: O(n) memory instead of O(m·n). The top-down version uses O(m·n) cache plus recursion depth up to m + n.
- "kitten" → "sitting": replace k with s, replace e with i, insert g: 3.

#### Pitfall

A state that doesn't capture everything the future depends on. In "house robber on a circle" (the first and last houses are adjacent), `dp[i]` alone can't know whether the first house was robbed, so the answer comes out wrong. Fix the state (run the linear DP twice: once excluding the first house, once excluding the last) rather than patching the transition. A quick test: if two different histories reach the same state but should lead to different futures, the state is missing a parameter.

#### Verify it

- Count calls to `d` with and without `@cache` for two 12-character strings.
- Write a brute-force solution for small inputs (all edit sequences up to some length) and compare with the DP on random strings.
- Extend `edit_distance` to return the list of edits by storing which branch won at each cell.

#### Check your understanding

1. What is the state, the number of states and the complexity of the 0/1 knapsack DP with n items and capacity W? Why is it called pseudo-polynomial?
2. Why does 0/1 knapsack's one-dimensional version iterate capacities from high to low?
3. Give one advantage of memoisation over tabulation and one of tabulation over memoisation.

#### Discussion question

Dynamic programming and greedy algorithms both rely on optimal substructure. Why does one need to explore all choices at each step while the other commits to one? Pick a problem you know and explain which property decides it.

#### Summary

DP is brute-force recursion plus caching. Define the state as the parameters that identify a subproblem, write the transition from smaller states, and the complexity is states × work per state. Memoisation is quickest to write; tabulation avoids recursion limits and allows rolling arrays. Reconstruct solutions by storing choices, and test states by asking whether they capture everything the future depends on.

<a id="lecture-07"></a>
### Lecture 07 — Greedy algorithms, backtracking and hard problems

#### You will be able to

- Prove a greedy algorithm correct with an exchange argument, or refute it with a counterexample.
- Write backtracking searches with effective pruning.
- Recognise NP-hard problems and respond with exact search for small inputs, approximations or heuristics.

#### Why this matters

Greedy solutions are short and fast but often wrong, and interviewers probe whether you can tell. Backtracking is the fallback when no clever structure exists. And when a problem is NP-hard, recognising it saves you from hunting for a polynomial algorithm that almost certainly doesn't exist, and lets you discuss sensible alternatives instead.

#### Key definitions

- **Greedy-choice property**: some optimal solution **begins with the locally best choice**, so committing to it never rules out an optimum.
- **Exchange argument**: a proof technique that transforms any optimal solution into the greedy one **step by step without making it worse**.
- **Backtracking**: depth-first search over **partial solutions** that undoes each choice after exploring it and abandons candidates that can't succeed.
- **Pruning**: cutting off a branch of the search as soon as it provably **can't lead to a valid or better** solution.
- **NP-complete problem**: a decision problem in NP to which **every** problem in NP can be reduced in polynomial time; no polynomial-time algorithm is known for any of them.

#### How it works

**Greedy proofs.** For interval scheduling (most non-overlapping meetings), greedy picks the meeting with the earliest end time. Exchange argument: take an optimal schedule; its first meeting ends no earlier than greedy's first. Replace it with greedy's first: nothing else overlaps more, so the schedule stays valid and the same size. Repeat for the rest. Choosing by earliest **start** or **shortest** duration fails; find counterexamples to convince yourself.

Problems where greedy works: interval scheduling, Huffman coding, Dijkstra and Prim (greedy on distances and edges), fractional knapsack, canonical coin systems. Where it fails: 0/1 knapsack, general coin change, travelling salesman.

**Backtracking** explores a tree of choices. Its cost is the number of nodes visited, so the craft is in pruning: check constraints as early as possible (N-queens checks attacks when placing, not when the board is full), order choices so good solutions come first, and in optimisation problems use **branch and bound**: abandon a branch when an optimistic estimate of its best outcome can't beat the best found so far.

**Hard problems.** P is the class of problems solvable in polynomial time; NP is the class whose solutions can be **verified** in polynomial time. NP-complete problems are the hardest in NP: SAT, 3-colouring, subset sum, Hamiltonian cycle, the decision version of travelling salesman. Their optimisation versions are NP-hard. If a polynomial algorithm existed for one, it would exist for all (that is the P vs NP question). Practical responses:

| Approach | When |
|---|---|
| exact exponential search (backtracking, bitmask DP) | small n (≤ 20–40) |
| pseudo-polynomial DP | numbers are small (subset sum with small targets) |
| approximation algorithm with a guarantee | e.g. 2-approximation for vertex cover |
| heuristics and local search | large instances, no guarantee needed |
| SAT / ILP solvers | real-world instances are often easier than the worst case |

#### Code example

```python
def subset_sum(nums, target):
    """Backtracking with sorting and pruning: is there a subset summing to target?"""
    nums = sorted(nums, reverse=True)          # big numbers first: fail faster
    suffix = [0] * (len(nums) + 1)
    for i in range(len(nums) - 1, -1, -1):
        suffix[i] = suffix[i + 1] + nums[i]
    calls = 0
    def go(i, remaining):
        nonlocal calls
        calls += 1
        if remaining == 0:
            return True
        if i == len(nums) or remaining < 0 or suffix[i] < remaining:
            return False                       # prune: overshot, or can't reach
        return go(i + 1, remaining - nums[i]) or go(i + 1, remaining)
    found = go(0, target)
    return found, calls

print(subset_sum([8, 6, 7, 5, 3, 10, 9], 15))      # (True, 11)
print(subset_sum(list(range(1, 25)), 1000))       # (False, 1)
```

#### Walk through

- `suffix[i]` is the sum of all numbers from i onward. If it's less than what remains, no choice of the rest can reach the target, so the branch is cut.
- `remaining < 0` cuts branches that overshoot; it's valid because all numbers are positive.
- With the numbers sorted descending, the search takes 10, then tries 9, 8, 7 and 6, each overshooting and cut one call later, and finds 10 + 5 = 15 after 11 calls.
- For `range(1, 25)` the total is 300, below 1,000, so the root is pruned at once. Without pruning, the search would examine up to 2²⁴ ≈ 16 million complete subsets, about 33 million calls.
- Subset sum is NP-complete, but with small integer targets a DP over reachable sums (O(n × target)) is also available: pseudo-polynomial.

#### Pitfall

Accepting a greedy algorithm because it passes the examples. Before committing, try to break it: tiny inputs, ties, items that are locally attractive but block better combinations. Better still, write a brute-force solution and compare them on thousands of random small inputs. A failed random test is a counterexample; a passing one is evidence, and then you still want the exchange argument.

#### Verify it

- Implement greedy coin change and DP coin change; compare them on all amounts up to 100 for coins `[1, 3, 4]` and for `[1, 5, 10, 25]`.
- Remove the `suffix` pruning from `subset_sum` and count calls on 25 random numbers.
- Solve a 20-city travelling salesman instance with bitmask DP (O(n²·2ⁿ)) and measure how time grows from 12 to 20 cities.

#### Check your understanding

1. Give a counterexample showing that "choose the shortest meeting first" doesn't maximise the number of non-overlapping meetings.
2. Why is it valid to prune when `remaining < 0` in `subset_sum`, and when would it be invalid?
3. Subset sum is NP-complete, yet a DP solves it in O(n × target). Why doesn't that prove P = NP?

#### Discussion question

An interviewer gives you a scheduling problem you suspect is NP-hard. How do you say so without sounding like you're dodging the question, and what would you offer instead of an exact polynomial algorithm?

#### Summary

Greedy algorithms commit to the locally best choice and are correct only when an exchange argument shows that choice never loses; otherwise find a counterexample by brute-force comparison. Backtracking searches partial solutions depth-first, and pruning decides whether it's practical. NP-complete problems have no known polynomial algorithms: use exact search for small inputs, pseudo-polynomial DP for small numbers, approximations, heuristics or solvers.

## Phase III — Concurrency

<a id="lecture-08"></a>
### Lecture 08 — Threads, scheduling and context switches

#### You will be able to

- Explain what the OS keeps for a process and for a thread, and what a context switch saves.
- Explain preemptive scheduling and why too many threads hurt throughput.
- Size a thread pool for CPU-bound and I/O-bound work, and compare kernel threads with green threads and async tasks.

#### Why this matters

Every concurrency question rests on knowing what a thread is and what it costs. "Why not one thread per request?", "why did adding threads make it slower?" and "async or threads?" are answered by the scheduler and the context switch, not by API knowledge.

#### Key definitions

- **Address space**: the set of virtual memory addresses a process can use, mapped by its own page tables; threads of one process **share** it.
- **Context switch**: the kernel **saving one thread's CPU state** (registers, program counter, stack pointer) and restoring another's, so the CPU runs a different thread.
- **Preemptive scheduling**: scheduling in which the OS can **interrupt** a running thread at any moment, typically when its time slice ends, to run another.
- **Thread pool**: a fixed set of worker threads that take tasks from a **shared queue**, reusing threads instead of creating one per task.
- **Green thread**: a thread **scheduled in user space** by a language runtime and multiplexed onto fewer kernel threads, such as goroutines and Java virtual threads.

#### How it works

The kernel keeps a **process control block** (address space, open files, credentials) and, per thread, a **thread control block** (saved registers, stack pointer, scheduling state and priority). Each thread is in a state: running, ready (runnable, waiting for a CPU) or blocked (waiting for I/O, a lock or a timer).

A timer interrupt fires every few milliseconds. The scheduler decides whether the running thread's slice is used up and, if so, picks another ready thread and performs a context switch. Threads also give up the CPU voluntarily when they block. A switch between threads of the same process keeps the page tables; a switch to another process changes them, and the TLB entries for the old address space become useless.

```text
thread A running ─┐ timer interrupt          ┌─ thread A resumes
                  ▼                          │
             [save A's registers] → [pick B] → [load B's registers] → B runs ... → A
```

Direct switch cost is around a microsecond or a few; the indirect cost of cold caches and TLB (Lecture 01) can be larger. With more runnable threads than cores, each extra thread adds switches without adding throughput, and memory too: each kernel thread reserves a stack (often 1–8 MB of virtual memory).

**Sizing pools.** For CPU-bound tasks, about one thread per core; more just adds switching. For I/O-bound tasks, threads spend most of their time blocked, so more threads keep the CPU busy: roughly cores × (1 + wait time ÷ compute time). Beyond a few thousand concurrent waits, use non-blocking I/O with an event loop (epoll, kqueue, io_uring) behind async/await, or green threads, which switch in user space in tens of nanoseconds and need only small, growable stacks.

#### Code example

```python
import time
from concurrent.futures import ThreadPoolExecutor, ProcessPoolExecutor

def io_task(_):
    time.sleep(0.1)                 # stands in for a network call: the thread blocks
    return 1

def cpu_task(n):
    return sum(i * i for i in range(n))

def timed(label, pool_cls, workers, fn, args):
    t = time.perf_counter()
    with pool_cls(max_workers=workers) as pool:
        list(pool.map(fn, args))
    print(f"{label:<22} {time.perf_counter() - t:5.2f} s")

if __name__ == "__main__":
    timed("I/O, 1 thread", ThreadPoolExecutor, 1, io_task, range(20))
    timed("I/O, 20 threads", ThreadPoolExecutor, 20, io_task, range(20))
    timed("CPU, 4 threads", ThreadPoolExecutor, 4, cpu_task, [3_000_000] * 4)
    timed("CPU, 4 processes", ProcessPoolExecutor, 4, cpu_task, [3_000_000] * 4)
```

#### Walk through

- Twenty 100 ms sleeps take about 2 s on one thread and about 0.1 s on twenty: blocked threads don't use the CPU, so the pool overlaps the waits.
- The CPU-bound task gains little from four threads in standard CPython, because the global interpreter lock lets only one thread run Python bytecode at a time.
- Four processes each have their own interpreter and run on separate cores, so they finish several times faster (on a machine with four or more cores), at the cost of process start-up and pickling arguments and results.
- In Rust, C#, Java, Go or Swift, threads run Python-free and the CPU-bound threaded case scales with cores; free-threaded CPython builds (experimental in 3.13, officially supported from 3.14) remove the GIL limitation as well.

#### Pitfall

Creating a thread per request or per item: `for url in urls: Thread(target=fetch, args=(url,)).start()` works for ten URLs and falls over at ten thousand, with memory exhausted by stacks, the scheduler thrashing and the remote server overwhelmed. Use a bounded pool or a semaphore (Lecture 09) to cap concurrency, and async I/O for very large numbers of waits.

#### Verify it

- Run the example and vary the worker counts; plot time against workers for the I/O task.
- On Linux, `cat /proc/<pid>/status | grep ctxt` shows voluntary and involuntary context switches for a process; `vmstat 1` shows system-wide switches per second.
- Start 10,000 threads that sleep and watch the process's memory, then do the same with 10,000 `asyncio` tasks.

#### Check your understanding

1. What does a thread switch save and restore, and what extra work does a switch between processes do?
2. Why does adding threads beyond the number of cores not speed up CPU-bound work?
3. How should you size a thread pool for tasks that spend 90 % of their time waiting on the network?

#### Discussion question

Go and Java (virtual threads) give programmers cheap blocking threads; Rust, C#, Swift, JavaScript and Python chose async/await. What does each model make easy and hard, for the programmer and for the runtime?

#### Summary

Processes own address spaces; threads share them and keep their own registers and stacks. A preemptive scheduler switches threads on timer interrupts and when threads block, and each context switch costs time plus cache and TLB warm-up. Use about one thread per core for CPU work, more for blocking I/O, and event loops, async tasks or green threads for very many concurrent waits.

<a id="lecture-09"></a>
### Lecture 09 — Locks: mutexes, semaphores and condition variables

#### You will be able to

- Identify race conditions, including check-then-act and read-modify-write.
- Protect shared state correctly with mutexes, and coordinate threads with semaphores and condition variables.
- Explain how a mutex is implemented on top of atomics and the OS (spinning, then sleeping).

#### Why this matters

Interviews ask about mutexes and semaphores by name, and production bugs come from using them almost correctly: one unprotected read, `if` instead of `while`, a lock held during I/O. Knowing what each primitive guarantees, and how it's built, makes those bugs visible.

#### Key definitions

- **Race condition**: a bug where the program's result **depends on the timing** of threads, typically an unprotected read-modify-write or check-then-act on shared data.
- **Critical section**: a region of code that accesses shared state and must be executed by **at most one thread** at a time.
- **Mutex**: a lock with an **owner** that admits one thread to a critical section; others block until it's released.
- **Semaphore**: a counter of **permits** with atomic `acquire` (wait while zero, then decrement) and `release` (increment and wake a waiter); it has no owner.
- **Condition variable**: a queue of threads **waiting for a condition** on shared state; `wait` atomically releases the associated mutex and sleeps, and `notify` wakes waiters.

#### How it works

A mutex is a small word in memory. Locking tries an atomic compare-and-swap from "unlocked" to "locked" (Lecture 10). If that succeeds, there is no system call at all: uncontended locks cost a few nanoseconds. If it fails, the thread spins briefly (the holder may release soon), then asks the kernel to put it to sleep until the word changes (Linux `futex`, macOS `__ulock_wait`, which `os_unfair_lock` is built on, Windows `WaitOnAddress`). Unlocking stores "unlocked" and, if there are sleepers, wakes one.

Locking also has a memory effect: everything written before an unlock is visible to the thread that next locks the same mutex. That ordering, not just the exclusion, is why every access to shared data must go through the lock.

A **semaphore** generalises the counter to N permits: it bounds concurrency (connections, downloads) and signals between threads (an empty/full count in a bounded buffer). A **condition variable** lets a thread wait for an arbitrary predicate on state protected by a mutex; the mutex plus its condition variables is a **monitor**, built into Java (`synchronized`, `wait`, `notify`) and C# (`lock`, `Monitor.Wait`).

| Need | Tool |
|---|---|
| one thread at a time in a critical section | mutex |
| many readers or one writer | read–write lock |
| at most N concurrent users of a resource | counting semaphore |
| wait until some state is true | condition variable with a mutex |
| hand data from producers to consumers | a blocking queue (built from the above) |
| a single counter or flag | an atomic (Lecture 10) |

#### Code example

```python
import threading

class Account:
    def __init__(self, balance):
        self.balance = balance
        self.lock = threading.Lock()
        self.changed = threading.Condition(self.lock)

    def withdraw(self, amount):
        with self.lock:                        # check and act under one lock
            if self.balance < amount:
                return False
            self.balance -= amount
            return True

    def deposit(self, amount):
        with self.lock:
            self.balance += amount
            self.changed.notify_all()          # wake threads waiting for money

    def withdraw_when_possible(self, amount):
        with self.lock:
            while self.balance < amount:       # re-check after every wakeup
                self.changed.wait()            # releases the lock while sleeping
            self.balance -= amount

acct = Account(0)
waiter = threading.Thread(target=acct.withdraw_when_possible, args=(50,))
waiter.start()
for _ in range(5):
    acct.deposit(20)
waiter.join()
print(acct.balance)   # 50
```

#### Walk through

- `withdraw` does its check and its update inside the same `with self.lock`, so no other thread can change the balance between them; a check outside the lock would be a check-then-act race.
- `Condition(self.lock)` shares the account's mutex, so the predicate (`balance < amount`) is always read under the lock that protects it.
- `wait` releases the lock and sleeps, which lets `deposit` run; when woken, it reacquires the lock before returning, and the `while` loop re-checks because another thread may have taken the money first.
- Five deposits of 20 make 100; the waiter takes 50 once the balance reaches at least 50, leaving 50.

#### Pitfall

Protecting writes but not reads. A thread that reads `balance` without the lock can see a stale or torn value and lacks the memory ordering the lock provides; in C, C++ or Rust `unsafe` it's a data race and undefined behaviour. Another classic: holding a lock while doing slow I/O or calling a callback, which serialises the program and invites deadlock if the callback takes another lock. Copy what you need under the lock, release it, then do the slow work.

#### Verify it

- Remove the lock from `withdraw` in a version with 100 threads each withdrawing 1 from a balance of 50, add a tiny `time.sleep(0)` between check and update, and count successful withdrawals.
- Replace `while` with `if` in `withdraw_when_possible`, add a second waiter, and look for a negative balance.
- Run ThreadSanitizer (`-fsanitize=thread` in C and C++, `-sanitize=thread` in Swift, or `cargo +nightly` with `-Zsanitizer=thread` in Rust) on a small racy program.

#### Check your understanding

1. Why is "check the balance, then withdraw" a race even if each step is individually atomic?
2. Why does `Condition.wait` release the mutex, and why must the waiter re-check the condition in a loop?
3. How can a mutex be both very cheap when uncontended and avoid burning CPU when contended?

#### Discussion question

Rust's `Mutex<T>` owns the data it protects, so you can only reach the data through the lock guard. Java and C# locks are separate from the data. What classes of bug does Rust's design rule out, and what does it make harder?

#### Summary

Race conditions are timing-dependent bugs on shared state. A mutex makes a critical section exclusive and also orders memory between threads, so every access must hold it. Semaphores count permits for bounding and signalling; condition variables wait for predicates under a mutex, always in a loop. Uncontended locks are a single atomic operation, and contended ones spin briefly, then sleep in the kernel.

<a id="lecture-10"></a>
### Lecture 10 — Deadlock, atomics and memory ordering

#### You will be able to

- Diagnose a deadlock from the four Coffman conditions and prevent it with lock ordering.
- Build simple lock-free operations with compare-and-swap, and explain the ABA problem.
- Choose memory orderings (sequentially consistent, acquire/release, relaxed) for atomics.

#### Why this matters

Senior interviews ask "how would you avoid deadlock here?" and "what's a memory barrier?". In production, deadlocks freeze services with no error message, and ordering bugs in lock-free code show up once a week on one machine type. Both are much easier to prevent by design than to debug.

#### Key definitions

- **Deadlock**: a state in which a set of threads each wait for a resource held by another thread in the set, so **none can ever proceed**.
- **Compare-and-swap**: an atomic instruction that writes a new value to a memory location **only if it still holds an expected value**, and reports whether it did.
- **Memory ordering**: the rules for when one thread's writes become **visible** to other threads, and in what order, chosen per atomic operation.
- **Lock-free algorithm**: a concurrent algorithm in which, at any time, **at least one thread** makes progress, regardless of how others are delayed or suspended.
- **ABA problem**: a compare-and-swap succeeding wrongly because a value changed **from A to B and back to A** between the read and the swap.

#### How it works

**Deadlock** needs mutual exclusion, hold and wait, no preemption and circular wait at the same time. Draw a **wait-for graph** (an edge from each waiting thread to the thread holding what it wants); a deadlock is a cycle in it, the same cycle detection as in Lecture 04. Prevention breaks a condition: a **global lock order** removes circular wait; acquiring all locks at once or using try-lock with back-off removes hold and wait. Databases instead detect cycles and abort a victim transaction.

**Atomics.** CPUs provide atomic loads, stores, fetch-and-add and compare-and-swap (CAS) on single words. A CAS loop reads a value, computes a new one and tries to install it, retrying if another thread got there first. No thread ever blocks holding a lock, so a suspended thread can't stall the others: the algorithm is lock-free. Lock-free stacks and queues need care with memory reclamation and the ABA problem; tagged pointers (a version counter beside the pointer), hazard pointers or epoch-based reclamation fix it.

**Ordering.** Compilers and CPUs reorder memory operations that look independent to one thread (store buffers, out-of-order execution). Atomics carry an ordering:

| Ordering | Guarantee | Use |
|---|---|---|
| `Relaxed` | the operation itself is atomic; no ordering with other memory | statistics counters |
| `Release` (store) / `Acquire` (load) | writes before the release are visible to a thread whose acquire load sees the released value | publishing data via a flag, lock implementations |
| `SeqCst` | acquire/release plus a single total order of all SeqCst operations | the safe default; needed for some multi-flag algorithms |

x86 gives acquire/release semantics to ordinary loads and stores, so ordering bugs often hide there and appear on ARM (phones, Apple silicon, cloud ARM servers), which reorders more.

#### Code example

Rust makes the orderings explicit, and its compiler rejects unsynchronised sharing in safe code:

```rust
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::Arc;
use std::thread;

fn main() {
    // A lock-free counter with a CAS loop (fetch_add would do this in one instruction).
    let counter = Arc::new(AtomicU64::new(0));
    let handles: Vec<_> = (0..4).map(|_| {
        let c = Arc::clone(&counter);
        thread::spawn(move || {
            for _ in 0..100_000 {
                let mut cur = c.load(Ordering::Relaxed);
                while let Err(actual) =
                    c.compare_exchange_weak(cur, cur + 1, Ordering::Relaxed, Ordering::Relaxed)
                {
                    cur = actual;                  // someone else won; retry with their value
                }
            }
        })
    }).collect();
    for h in handles { h.join().unwrap(); }
    println!("{}", counter.load(Ordering::Relaxed));   // 400000

    // Publishing data with release/acquire.
    static DATA: AtomicU64 = AtomicU64::new(0);
    static READY: AtomicBool = AtomicBool::new(false);
    let producer = thread::spawn(|| {
        DATA.store(42, Ordering::Relaxed);
        READY.store(true, Ordering::Release);      // everything before this is published
    });
    let consumer = thread::spawn(|| {
        while !READY.load(Ordering::Acquire) {}    // pairs with the Release store
        DATA.load(Ordering::Relaxed)               // guaranteed to see 42
    });
    producer.join().unwrap();
    println!("{}", consumer.join().unwrap());      // 42
}
```

#### Walk through

- Each increment reads the counter and tries `compare_exchange_weak(cur, cur + 1)`. If another thread changed it, the call fails and returns the actual value, which becomes the new `cur`. No update is lost, so the result is exactly 400,000.
- `Relaxed` is enough for the counter: we only need each increment to be atomic, not ordered with other memory.
- In the second part, the `Release` store to `READY` and the `Acquire` load that sees `true` form a synchronises-with edge: the write of 42 to `DATA` happens before the consumer's read, so it can't see 0.
- With `Relaxed` on the flag, the consumer could legally see `READY == true` and still read `DATA == 0` on a weakly ordered CPU.
- The consumer spins; real code would wait with a condition variable, a channel or `thread::park` instead of burning a core.

#### Pitfall

```text
transfer(a, b):  lock(a); lock(b); ...     thread 1: transfer(x, y) holds x, wants y
                                           thread 2: transfer(y, x) holds y, wants x  → deadlock
```

Locking in argument order deadlocks when two transfers run in opposite directions. Lock in a global order instead, such as by account ID: `first, second = sorted([a, b], key=id_of)`. Equally dangerous is calling out to unknown code (callbacks, virtual methods, logging that locks) while holding a lock, which creates lock-order edges you can't see.

#### Verify it

- Write the deadlocking transfer in Python with two `threading.Lock`s and many threads; it will hang. Fix it with ordering and confirm.
- Run the Rust example under `cargo run --release` many times; change the `Release`/`Acquire` pair to `Relaxed` and run it on an ARM machine under a stress harness (or `loom`, a model checker for Rust concurrency) to find the failing interleaving.
- Use a debugger or `py-spy dump` on a hung Python process to see each thread waiting on a lock.

#### Check your understanding

1. Which of the four Coffman conditions does lock ordering break, and which does try-lock with back-off break?
2. Describe a sequence of events in a lock-free stack where the ABA problem corrupts the stack.
3. Why is `Relaxed` ordering sufficient for a statistics counter but not for a "data is ready" flag?

#### Discussion question

Lock-free data structures avoid blocking but are notoriously hard to get right, and under heavy contention they may not even be faster than a good mutex. When would you reach for them, and what would you measure first?

#### Summary

Deadlock requires all four Coffman conditions; a global lock order is the standard prevention, and detection with a wait-for graph is the database approach. Compare-and-swap loops give lock-free updates of single words, with ABA and memory reclamation as the hard parts. Memory orderings say what other threads may observe: relaxed for independent counters, release/acquire for publishing, sequentially consistent as the safe default.

## Phase IV — Systems and scale

<a id="lecture-11"></a>
### Lecture 11 — Virtual memory, allocators and garbage collection

#### You will be able to

- Trace a memory access through page tables and the TLB, including a page fault.
- Explain how a heap allocator manages free memory and why fragmentation happens.
- Compare reference counting with tracing garbage collection, including generational collectors and their pauses.

#### Why this matters

Interview answers about "stack vs heap" and "GC vs ARC" are much stronger with the mechanism behind them. In practice, memory explains out-of-memory kills with free RAM still showing, slow start-up after `fork`, GC pauses in latency graphs, and why Swift and Rust developers worry about cycles and lifetimes while Java developers tune heaps.

#### Key definitions

- **Virtual address**: an address used by a program, translated by the MMU into a **physical address**, so each process sees its own private memory.
- **Page table**: the per-process data structure that maps **virtual pages to physical frames**, together with permission bits (read, write, execute).
- **TLB**: the translation lookaside buffer, a small CPU cache of **recent page translations** that avoids walking the page table on every access.
- **Page fault**: the exception raised when an access touches a page that is **not mapped or not present**, letting the kernel load it, allocate it or kill the process.
- **Reference counting**: memory management that frees an object when the **number of references to it drops to zero**.
- **Generational garbage collection**: tracing collection that splits the heap by object age and collects the **young generation** often, because most objects die young.

#### How it works

**Translation.** With 4 KB pages, the low 12 bits of an address are the offset within the page and the rest select the page. x86-64 and ARM64 use a four- or five-level page table: each level's entry points to the next table. A TLB hit translates in about a cycle; a miss walks the tables (several memory reads, often cached). Huge pages (2 MB, 1 GB) cover more memory per TLB entry, which helps databases and VMs.

**Demand paging.** `malloc` of 1 GB returns at once: the kernel only reserves address space. The first write to each page causes a (minor) page fault, and the kernel maps a zeroed frame. Reading a page that was swapped out or belongs to a memory-mapped file causes a major fault and disk I/O. After `fork`, parent and child share pages marked read-only, and the first write to a page copies it (**copy-on-write**).

**Allocators.** `malloc` and language allocators keep free lists of blocks by size class, carve small objects from per-thread caches (jemalloc, mimalloc, tcmalloc), and ask the kernel for large regions with `mmap`. Mixing lifetimes and sizes creates **fragmentation**: free memory exists but in pieces too small to use.

**Reclamation.** Reference counting frees an object the moment its count hits zero: predictable, but every reference copy updates a count (atomically when shared between threads) and cycles leak unless broken with weak references. Swift (ARC), Python, Objective-C and Rust's `Rc`/`Arc` use it. Tracing collectors start from roots (stacks, globals, registers), mark everything reachable and reclaim the rest. **Generational** collectors (Java, C#, JavaScript engines) collect the young generation often and cheaply by copying its few survivors, and the old generation rarely. Concurrent collectors (Java's ZGC, Go's collector) do most marking while the program runs, trading throughput and memory for short pauses.

```text
virtual address 0x7f3a_1234_5678
 ├─ page number → TLB? ─ hit → frame ─┐
 │                 └ miss → walk page table → frame (or page fault → kernel)
 └─ offset 0x678 ─────────────────────┴→ physical address
```

#### Code example

```python
import gc
import sys
import weakref

class Node:
    def __init__(self, name):
        self.name, self.other = name, None
    def __del__(self):
        print("freed", self.name)

a = Node("a")
print(sys.getrefcount(a) - 1)      # 1 on CPython 3.13: just `a`
del a                              # count hits zero: "freed a" right away

x, y = Node("x"), Node("y")
x.other, y.other = y, x            # a reference cycle
del x, y                           # counts stay at 1: nothing freed yet
print("collected:", gc.collect() > 0)   # the cycle collector finds them: "freed x", "freed y"

p, q = Node("p"), Node("q")
p.other = q
q.other = weakref.ref(p)           # a weak back reference doesn't count
del p                              # "freed p" immediately
print(q.other())                   # None: the weak reference was cleared
```

#### Walk through

- CPython uses reference counting first: deleting the only name for `a` drops its count to zero and frees it at once, running `__del__`.
- `x` and `y` point at each other, so after `del` each still has a count of 1 and isn't freed. CPython's supplementary cycle collector traces from the roots, finds them unreachable and frees both when `gc.collect()` runs (or later, automatically).
- Swift has no cycle collector: the same cycle leaks unless one side is `weak` or `unowned`, which is why delegate and parent references are usually weak.
- `weakref.ref(p)` refers to `p` without keeping it alive, so `p` is freed when its last strong reference goes, and the weak reference then returns `None`.

#### Pitfall

Reading "RSS went down" or "free memory is high" as proof that memory was returned. Allocators often keep freed memory for reuse, GCs keep headroom on purpose, and the kernel uses spare RAM as file cache. Conversely, a container can be OOM-killed while the language's heap looks small, because native buffers, thread stacks and memory-mapped files count too. Measure with the right tool for each layer: heap snapshots for objects, allocator statistics for fragmentation, and `/proc/<pid>/smaps` or Activity Monitor for the process.

#### Verify it

- In C, `malloc` 1 GB, sleep, then write to every 4,096th byte; watch the process's resident memory grow only as pages are touched.
- On Linux, `perf stat -e page-faults,dTLB-load-misses` around a program that randomly accesses a large array, with and without transparent huge pages.
- In Java, enable GC logging with `-Xlog:gc`; in .NET, watch the GC counters with `dotnet-counters monitor --counters System.Runtime` (or record GC events with `dotnet-trace`). Compare young and old collection counts and pause times.

#### Check your understanding

1. What happens, step by step, the first time a process writes to a page of a freshly `malloc`'d large buffer?
2. Why does `fork` followed by `exec` not copy the parent's whole memory?
3. Why are young-generation collections cheap even when the young generation is large?

#### Discussion question

Rust needs neither a garbage collector nor reference counting for most data, yet many large Rust programs still use `Arc` heavily, and Swift spends real effort optimising ARC traffic. Is there a memory management strategy that is best for all programs? What would you choose for a game engine, a web backend and a mobile app?

#### Summary

Virtual memory gives each process private address space via page tables, cached in the TLB; page faults implement demand paging, swapping, memory-mapped files and copy-on-write. Allocators manage free blocks in size classes and suffer fragmentation. Reference counting frees promptly but needs help with cycles; tracing collectors handle cycles, and generational and concurrent designs keep their pauses short at a cost in memory and throughput.

<a id="lecture-12"></a>
### Lecture 12 — Networking: TCP, TLS and the life of a request

#### You will be able to

- Explain TCP's handshake, reliability, flow control and congestion control, and their effect on latency.
- Explain head-of-line blocking and how HTTP/2 and HTTP/3 address it.
- Trace a request end to end, counting round trips for DNS, TCP and TLS.

#### Why this matters

"What happens when you type a URL?" is a favourite because it can go as deep as you can. Latency in real systems is dominated by round trips, not bandwidth, so knowing which steps cost round trips explains connection pooling, keep-alive, CDNs, TLS 1.3 and QUIC.

#### Key definitions

- **Three-way handshake**: TCP's connection setup, **SYN, SYN-ACK, ACK**, in which both sides exchange and acknowledge initial sequence numbers; it costs one round trip before data.
- **Congestion window**: the sender-side limit on **unacknowledged data in flight**, grown by slow start and congestion avoidance and cut when loss signals congestion.
- **Head-of-line blocking**: a delay where one lost or slow item **holds up everything queued behind it**, even items that are ready.
- **DNS resolution**: translating a host name into IP addresses by querying caches and then **root, top-level domain and authoritative** name servers.
- **Forward secrecy**: a property of key exchange (ephemeral Diffie–Hellman) under which a later **theft of the server's long-term key** can't decrypt previously recorded sessions.

#### How it works

**Round trips.** A first visit to `https://example.com` costs, roughly: DNS (one round trip to the resolver, possibly more behind it), TCP handshake (one), TLS 1.3 handshake (one; TLS 1.2 needed two), then the HTTP request and response (one). On a 100 ms path that's 400 ms before the first byte of HTML, regardless of bandwidth. Hence: reuse connections (keep-alive, pools), put content close to users (CDNs cut the round-trip time itself), resolve and connect early (`preconnect`), and use protocols with fewer round trips.

**TCP reliability.** Every byte has a sequence number; the receiver acknowledges the next byte it expects. Missing data is retransmitted after a timeout or after three duplicate ACKs (fast retransmit). Flow control: the receiver advertises its window. Congestion control: slow start doubles the congestion window each round trip until loss or a threshold, then grows it linearly; loss halves it (CUBIC and BBR refine this). So a new connection can't immediately use a fast link, and long-lived connections perform better.

**Head-of-line blocking.** HTTP/1.1 sends one request at a time per connection, so a slow response blocks the next (browsers open about six connections per host to compensate). HTTP/2 multiplexes many streams over one TCP connection, fixing that at the HTTP level, but TCP delivers bytes in order, so one lost packet stalls every stream. HTTP/3 runs over **QUIC**, which implements reliable streams over UDP with per-stream ordering, integrates TLS 1.3 into its handshake (one round trip, zero on resumption) and survives network changes with connection IDs.

**Server side.** Behind the address there's usually a CDN edge, then a layer-7 load balancer that terminates TLS, then application servers, caches and databases (Lecture 13).

#### Code example

```python
import socket
import ssl
import time

host = "example.com"

t0 = time.perf_counter()
ip = socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)[0][4][0]
t1 = time.perf_counter()
raw = socket.create_connection((ip, 443), timeout=5)            # TCP handshake
t2 = time.perf_counter()
tls = ssl.create_default_context().wrap_socket(raw, server_hostname=host)   # TLS handshake
t3 = time.perf_counter()
tls.sendall(f"GET / HTTP/1.1\r\nHost: {host}\r\nConnection: close\r\n\r\n".encode())
first = tls.recv(64)                                            # request + first response bytes
t4 = time.perf_counter()

print(f"DNS {1000*(t1-t0):.0f} ms, TCP {1000*(t2-t1):.0f} ms, "
      f"TLS {1000*(t3-t2):.0f} ms ({tls.version()}), first byte {1000*(t4-t3):.0f} ms")
print(first.split(b"\r\n")[0])                                  # b'HTTP/1.1 200 OK'
tls.close()
```

#### Walk through

- `getaddrinfo` performs DNS resolution through the OS resolver; run it twice and the second time is near zero because the answer is cached.
- `create_connection` completes the three-way handshake, so its time is about one round trip to the server.
- `wrap_socket` performs the TLS handshake, verifying the certificate chain and the host name; with TLS 1.3 it takes about one round trip.
- Sending the request and reading the first bytes takes another round trip plus server processing time.
- Comparing the TCP time with the TLS and first-byte times shows the round-trip time is the unit everything is measured in. (Exact numbers depend on your network; requires internet access.)

#### Pitfall

Opening a new connection per request, for example creating a new HTTP client object inside a loop or per call. Each request then pays DNS, TCP and TLS again, exhausts ephemeral ports (TIME_WAIT sockets), and starts in slow start. Create one client (`requests.Session`, a single `HttpClient` in C#, a shared `reqwest::Client` in Rust, `URLSession` in Swift) and reuse its connection pool.

#### Verify it

- `curl -w "dns %{time_namelookup} connect %{time_connect} tls %{time_appconnect} ttfb %{time_starttransfer}\n" -o /dev/null -s https://example.com`
- `dig example.com +trace` shows resolution from the root servers down.
- In browser developer tools, the Network tab's timing view splits each request into DNS, connect, TLS, waiting and download.

#### Check your understanding

1. How many round trips does a first HTTPS request with TLS 1.3 over TCP need before the response starts, and which steps does HTTP/3 combine?
2. Why does HTTP/2 still suffer head-of-line blocking on a lossy network?
3. What does forward secrecy protect against, and what provides it in TLS 1.3?

#### Discussion question

QUIC moved transport features from the kernel into user-space libraries on top of UDP. What did that make easier (deployment, evolution, encryption of headers), and what did it cost (CPU, middleboxes, debugging)?

#### Summary

Latency is counted in round trips: DNS, the TCP handshake, the TLS handshake and the request each cost one or more. TCP provides reliable ordered streams with flow and congestion control, at the cost of head-of-line blocking. HTTP/2 multiplexes streams on one connection; HTTP/3 over QUIC removes transport-level head-of-line blocking and merges the handshakes. Reuse connections and move content closer to users.

<a id="lecture-13"></a>
### Lecture 13 — Designing scalable systems

#### You will be able to

- Choose between replication strategies and explain their consistency trade-offs.
- Partition data with hashing, ranges or consistent hashing, and handle hot keys.
- Use quorums, idempotency and queues to build reliable systems from unreliable parts.

#### Why this matters

System design rounds decide senior offers, and they're about trade-offs, not memorised architectures. The same few mechanisms (replication, partitioning, caching, queues, quorums) appear in every design; knowing what each guarantees and costs lets you reason about any system, including the URL shortener and rate limiter from the interview guide.

#### Key definitions

- **Replication**: keeping **copies of the same data** on several nodes, for availability, durability and read capacity.
- **Sharding**: splitting a dataset into **partitions** stored on different nodes, so each node holds and serves only part of the data.
- **Consistent hashing**: placing nodes and keys on a **hash ring** so that adding or removing a node moves only about **1/n** of the keys.
- **Quorum**: requiring a minimum number of replicas to acknowledge reads (R) and writes (W) out of N; if **R + W > N**, every read overlaps the latest write.
- **Eventual consistency**: a guarantee that, if writes stop, all replicas **converge to the same value**, without promising when or what a read sees meanwhile.

#### How it works

**Replication.** In **leader–follower** replication, writes go to the leader, which streams changes to followers that serve reads. Synchronous replication waits for followers (durable, slower); asynchronous doesn't (fast, but a failover can lose recent writes, and followers lag, so a user may not see their own write: fix with read-your-writes routing). **Multi-leader** and **leaderless** systems (Dynamo-style: Cassandra, DynamoDB) accept writes on several nodes and resolve conflicts with timestamps, version vectors or CRDTs.

**Partitioning.** Hash partitioning spreads keys evenly but loses range queries; range partitioning keeps ranges together but risks hot spots (all of today's events in one partition). Plain `hash(key) mod n` remaps almost every key when n changes. Consistent hashing puts each node at several points ("virtual nodes") on a ring; a key belongs to the next node clockwise, so a new node takes over only the keys between it and its predecessors. **Hot keys** (a celebrity's profile) defeat any partitioning: cache them, replicate them, or split the key (append a random suffix and merge on read).

**Quorums and CAP.** With N = 3 replicas, W = 2 and R = 2 overlap in at least one replica, so reads see the latest acknowledged write (with care over clocks and failures). Lowering R or W improves latency and availability during failures at the cost of staleness: the CAP and PACELC trade-offs in concrete form.

**Reliability patterns.** Networks drop and duplicate messages, so clients retry, which means operations must be **idempotent** (idempotency keys, upserts, processed-message tables). Queues give at-least-once delivery; combine with idempotent consumers for effectively-once processing. Timeouts, retries with exponential back-off and jitter, circuit breakers, and back-pressure stop one slow dependency from taking down everything.

```mermaid
flowchart LR
    U[Users] --> LB[Load balancer]
    LB --> S1[App]
    LB --> S2[App]
    S1 --> C[(Cache)]
    S2 --> C
    S1 --> R{{Hash ring}}
    S2 --> R
    R --> P1[(Shard A: leader + 2 followers)]
    R --> P2[(Shard B: leader + 2 followers)]
    S1 --> Q[[Queue]] --> W[Workers]
```

#### Code example

```python
import bisect
import hashlib

def h(s):
    return int(hashlib.md5(s.encode()).hexdigest(), 16)

class Ring:
    def __init__(self, nodes, vnodes=100):
        self.points = sorted((h(f"{n}#{i}"), n) for n in nodes for i in range(vnodes))
        self.keys = [p for p, _ in self.points]
    def node_for(self, key):
        i = bisect.bisect(self.keys, h(key)) % len(self.keys)   # next point clockwise
        return self.points[i][1]

keys = [f"user:{i}" for i in range(10_000)]
before = Ring(["a", "b", "c", "d"])
after = Ring(["a", "b", "c", "d", "e"])
moved = sum(before.node_for(k) != after.node_for(k) for k in keys)
print(f"consistent hashing moved {moved / len(keys):.0%}")          # about 20%

mod_moved = sum(h(k) % 4 != h(k) % 5 for k in keys)
print(f"hash mod n moved {mod_moved / len(keys):.0%}")              # about 80%
```

#### Walk through

- Each physical node appears 100 times on the ring as virtual nodes, which evens out how much of the ring each node owns.
- `node_for` hashes the key and binary searches (Lecture 05's tools, via `bisect`) for the next point clockwise, wrapping around at the end.
- Adding a fifth node takes over about one fifth of the ring, so about 20 % of keys move, all of them to the new node.
- With `hash mod n`, changing n from 4 to 5 sends a key to the same node only when both remainders agree, which happens for about 1 in 5 keys, so about 80 % move: a cache cluster would lose most of its hits at once.

#### Pitfall

Designing for scale you don't have. Sharding, multi-region replication and eventual consistency add failure modes, operational cost and harder application code. A single well-indexed PostgreSQL primary with read replicas and a cache serves a very large product. In interviews, start simple, show the numbers that force each step up in complexity (Lecture 01's latencies and the estimates in the Introduction's lesson 20), and say what you'd monitor to know when to take it.

#### Verify it

- Run the ring example with 10, 100 and 1,000 virtual nodes and print how many keys each node owns.
- Simulate N = 3 replicas with random write failures and check which (R, W) choices ever return stale reads.
- Read the replication and failover sections of your database's documentation and find its default for synchronous versus asynchronous replication.

#### Check your understanding

1. Why does `hash(key) mod n` partitioning work badly when nodes are added, and how does consistent hashing fix it?
2. With N = 5 replicas, which values of R and W guarantee that reads see the latest write, and which favour write availability?
3. Why must message consumers be idempotent when the queue guarantees at-least-once delivery?

#### Discussion question

A product manager asks for a globally distributed system that is always available, always consistent and has low latency everywhere. Using CAP and PACELC, explain what you can offer instead, and which parts of a typical product (payments, likes, profile pictures) need which guarantees.

#### Summary

Replication copies data for availability and read scale, with a choice between synchronous durability and asynchronous speed. Sharding spreads data and load; consistent hashing limits reshuffling when nodes change, and hot keys need special handling. Quorums tune consistency against availability and latency. Reliable systems from unreliable parts rely on idempotency, retries with back-off, queues and back-pressure, and on starting simple until the numbers demand more.

## References

- Ulrich Drepper, "What Every Programmer Should Know About Memory" (2007): caches and memory hierarchy.
- Thomas H. Cormen et al., *Introduction to Algorithms*, 4th edition (MIT Press, 2022): recurrences, amortized analysis, graphs, DP, greedy and NP-completeness.
- Robert Sedgewick and Kevin Wayne, *Algorithms*, 4th edition (Addison-Wesley, 2011): hash tables, balanced trees and union-find.
- Remzi and Andrea Arpaci-Dusseau, *Operating Systems: Three Easy Pieces*, ostep.org: scheduling, virtual memory, locks and condition variables.
- Mara Bos, *Rust Atomics and Locks* (O'Reilly, 2023): atomics, memory ordering and how locks are built.
- Richard Jones, Antony Hosking and Eliot Moss, *The Garbage Collection Handbook*, 2nd edition (CRC Press, 2023).
- Ilya Grigorik, *High Performance Browser Networking* (O'Reilly), free at hpbn.co: TCP, TLS and HTTP performance.
- Martin Kleppmann and Chris Riccomini, *Designing Data-Intensive Applications*, 2nd edition (O'Reilly, 2026): replication, partitioning, consistency and stream processing.
