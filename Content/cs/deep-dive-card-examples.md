# CS Fundamentals Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### Cache line

```text
address 0x1000 ─────────── 64 bytes ─────────── 0x103F
        [ a[0] a[1] a[2] a[3] a[4] a[5] a[6] a[7] ]   8 × 8-byte values
reading a[0] loads the whole line: a[1]..a[7] are now free
```

### Spatial locality

```python
total = 0
for x in values:      # next element is next to the last one in memory
    total += x
```

### Temporal locality

```python
for word in text:
    counts[word] = counts.get(word, 0) + 1   # `counts` and hot buckets reused constantly
```

### Cache miss

```text
L1 hit   ~1 ns
L2 hit   ~4 ns
L3 hit   ~15 ns
miss to RAM  ~100 ns   ← a linked-list hop can cost this every node
```

### False sharing

```text
cache line: [ counter_A | counter_B | ... ]
core 1 writes counter_A ─┐
core 2 writes counter_B ─┴─► the line ping-pongs between cores
fix: pad each counter to its own 64-byte line
```

## lecture-02

### Hash function

```python
hash("apple") == hash("apple")   # True: deterministic within a process
hash((1, 2)) % 8                 # picks a bucket in a table of 8
```

### Load factor

```text
entries = 6, buckets = 8  →  load factor 0.75  →  time to grow to 16
```

### Separate chaining

```text
bucket 0: —
bucket 1: ("pear", 3)
bucket 2: ("cat", 1) → ("dog", 4)     ← two keys hashed to 2
bucket 3: —
```

### Open addressing

```text
slots: [ _ _ cat dog emu _ _ _ ]
"dog" hashed to 2 (taken) → probed to 3
"emu" hashed to 3 (taken) → probed to 4
```

### Hash flooding

```text
attacker sends 50,000 form fields whose names all hash to one bucket
each insert scans the whole chain → O(n²) ≈ 10⁹ comparisons
defence: keyed hash (SipHash) with a secret per-process seed
```

## lecture-03

### Tree rotation

```text
        y                x
       / \    right     / \
      x   C  ───────►  A   y
     / \    rotation      / \
    A   B                B   C
inorder stays A x B y C
```

### AVL tree

```text
      4           heights of every node's subtrees differ by ≤ 1
     / \
    2   6
   /   / \
  1   5   7
```

### Red-black tree

```text
         7(B)
        /    \
     3(R)    18(R)
     /  \    /   \
   1(B) 5(B) 10(B) 22(B)
no red node has a red child; every path has 2 black nodes
```

### B-tree

```text
               [ 30 | 60 ]
        /           |            \
[10 | 20]      [40 | 50]      [70 | 80 | 90]
many keys per node, all leaves at the same depth
```

### Fanout

```text
fanout 2:   log₂(10⁹)   ≈ 30 levels
fanout 500: log₅₀₀(10⁹) ≈ 3.3 levels  → 3–4 page reads per lookup
```

## lecture-04

### Relaxation

```python
if dist[u] + w < dist[v]:
    dist[v] = dist[u] + w      # found a shorter way to v through u
```

### Dijkstra's algorithm

```text
S→A 5, S→B 1, B→A 2, A→T 1
pop S(0): A=5, B=1
pop B(1): A=3
pop A(3): T=4      final: A 3, B 1, T 4
```

### Topological order

```text
shirt → tie → jacket
pants → shoes
order: shirt, pants, tie, shoes, jacket   (every arrow points forward)
```

### Union-find

```python
dsu = DSU(5)
dsu.union(0, 1); dsu.union(3, 4)
dsu.find(1) == dsu.find(0)   # True: same set
dsu.find(1) == dsu.find(3)   # False
```

### Minimum spanning tree

```text
edges: A-B 1, B-C 2, A-C 3, C-D 1
MST:   A-B 1, C-D 1, B-C 2   total 4   (A-C 3 would close a cycle)
```

## lecture-05

### Recurrence relation

```text
merge sort: T(n) = 2T(n/2) + n,  T(1) = 1
binary search: T(n) = T(n/2) + 1
```

### Master theorem

```text
T(n) = 2T(n/2) + n    a=2, b=2, d=1, log₂2 = 1 = d  → Θ(n log n)
T(n) = 3T(n/2) + n    log₂3 ≈ 1.58 > 1              → Θ(n^1.58)
T(n) = 2T(n/2) + n²   d = 2 > 1                      → Θ(n²)
```

### Amortized cost

```text
doubling array, cost per append (write + copies): 1 2 3 1 5 1 1 1 9 ...
total after n appends < 3n  →  O(1) amortized per append
```

### Potential method

```text
Φ = 2·size − capacity
normal append:   actual 1, ΔΦ +2  → amortized 3
resize at size c: actual c+1, ΔΦ = 2 − c → amortized 3
```

### Lower bound

```text
comparison sorting n items: a decision tree with ≥ n! leaves
height ≥ log₂(n!) ≈ n log₂ n  →  Ω(n log n) comparisons
```

## lecture-06

### Optimal substructure

```text
shortest path S → T passes through M
⇒ its S → M part is itself a shortest path from S to M
```

### Overlapping subproblems

```text
fib(5)
├─ fib(4)
│  ├─ fib(3) ←┐
│  └─ fib(2)  │ computed twice
└─ fib(3) ────┘
```

### Memoisation

```python
from functools import cache

@cache
def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)   # O(n) instead of O(2^n)
```

### Tabulation

```python
def fib(n):
    dp = [0, 1] + [0] * max(0, n - 1)
    for i in range(2, n + 1):
        dp[i] = dp[i - 1] + dp[i - 2]     # each entry's inputs already filled
    return dp[n]
```

### State space

```text
edit distance of "kitten" (6) and "sitting" (7)
states (i, j): 7 × 8 = 56, O(1) work each  → O(m·n)
```

## lecture-07

### Greedy-choice property

```text
meetings by earliest end: [1,4] [3,5] [0,6] [5,7] [8,9]
take [1,4] → [5,7] → [8,9]   (3 meetings, optimal)
```

### Exchange argument

```text
optimal:  [2,6] [6,8] ...
greedy picks [1,4] (ends first, before 6)
swap [2,6] → [1,4]: still no overlaps, same count ⇒ greedy is safe
```

### Backtracking

```python
def go(path, choices):
    if done(path): record(path); return
    for c in choices:
        path.append(c)     # choose
        go(path, choices)  # explore
        path.pop()         # un-choose
```

### Pruning

```python
if remaining < 0 or suffix_sum[i] < remaining:
    return False           # no completion of this branch can succeed
```

### NP-complete problem

```text
SAT, 3-colouring, subset sum, Hamiltonian cycle, TSP (decision version)
check a proposed answer: fast    find one: no known polynomial algorithm
```

## lecture-08

### Address space

```text
process A: 0x0000… [code][heap→   ←stack]  … 0x7fff…
process B: 0x0000… [code][heap→   ←stack]  … 0x7fff…
same addresses, different physical memory; threads of A all share A's
```

### Context switch

```text
timer interrupt → save A's registers, PC, SP → pick B → load B's → run B
cost: ~µs directly, plus cold caches and TLB afterwards
```

### Preemptive scheduling

```text
A runs ─ 4 ms slice ends ─► B runs ─ blocks on I/O ─► C runs ─► A …
A never yielded; the OS interrupted it
```

### Thread pool

```python
from concurrent.futures import ThreadPoolExecutor

with ThreadPoolExecutor(max_workers=8) as pool:
    results = list(pool.map(fetch, urls))   # 8 threads serve all URLs
```

### Green thread

```go
for _, url := range urls {
    go fetch(url)   // a goroutine: a few KB of stack, scheduled by the Go runtime
}
```

## lecture-09

### Race condition

```text
thread 1: read count (41)          thread 2: read count (41)
thread 1: write 42                 thread 2: write 42     → one increment lost
```

### Critical section

```python
with lock:
    balance -= amount      # only one thread at a time runs this
```

### Mutex

```python
lock = threading.Lock()
with lock:                 # acquire; other threads block here
    shared.append(item)    # released automatically, even on exceptions
```

### Semaphore

```python
downloads = threading.Semaphore(3)
with downloads:            # at most 3 threads inside at once
    fetch(url)
```

### Condition variable

```python
with cond:
    while not queue:       # re-check after every wakeup
        cond.wait()        # releases the lock while sleeping
    item = queue.pop()
```

## lecture-10

### Deadlock

```text
thread 1: holds A, waits for B
thread 2: holds B, waits for A     → neither ever proceeds
```

### Compare-and-swap

```rust
// succeed only if the value is still `cur`
counter.compare_exchange(cur, cur + 1, Ordering::AcqRel, Ordering::Relaxed)
```

### Memory ordering

```rust
DATA.store(42, Ordering::Relaxed);
READY.store(true, Ordering::Release);   // publishes DATA
// other thread:
if READY.load(Ordering::Acquire) { assert_eq!(DATA.load(Ordering::Relaxed), 42); }
```

### Lock-free algorithm

```text
loop { old = top; new.next = old; if CAS(top, old, new) break }
a paused thread can't block others: someone's CAS always succeeds
```

### ABA problem

```text
T1 reads top = A (next B) … paused
T2 pops A, pops B, pushes A again (next C)
T1's CAS(top, A → B) succeeds → top points at removed node B
```

## lecture-11

### Virtual address

```text
virtual 0x7f3a12345678 = page 0x7f3a12345 + offset 0x678
MMU maps page → physical frame 0x1b2c3 → physical 0x1b2c3678
```

### Page table

```text
virtual page   physical frame   flags
0x400          0x1a2            r-x   (code)
0x7f3a12345    0x1b2c3          rw-   (heap)
0x7f3a12346    —                not present
```

### TLB

```text
TLB hit:  translation in ~1 cycle
TLB miss: walk 4 page-table levels, then cache the result
2 MB huge pages: one entry covers 512× more memory
```

### Page fault

```c
char *buf = malloc(1 << 30);   // reserves addresses only
buf[0] = 1;                    // page fault: kernel maps a zeroed frame
```

### Reference counting

```swift
var a: Node? = Node()   // count 1
var b = a               // count 2
a = nil                 // count 1
b = nil                 // count 0 → deinit runs now
```

### Generational garbage collection

```text
young gen: [ ✗ ✗ ✓ ✗ ✗ ✗ ✓ ✗ ]  most dead → copy 2 survivors, wipe the rest
old gen:   collected rarely
```

## lecture-12

### Three-way handshake

```text
client ── SYN (seq=x) ─────────► server
client ◄─ SYN-ACK (seq=y, ack=x+1)
client ── ACK (ack=y+1) ───────►  data can flow
```

### Congestion window

```text
RTT 1: 10 segments → RTT 2: 20 → RTT 3: 40   (slow start)
loss detected → window halved, then grows linearly
```

### Head-of-line blocking

```text
TCP stream: [img1][img2][img3 ✗ lost][img4][img5]
img4 and img5 arrived but wait until img3 is retransmitted
```

### DNS resolution

```bash
dig example.com +trace
# . (root) → com. (TLD) → example.com. (authoritative) → A <IPv4 address>
```

### Forward secrecy

```text
each session: fresh ECDHE key pair → session keys → keys discarded
server's private key stolen next year → old recordings still unreadable
```

## lecture-13

### Replication

```text
writes → leader ──stream──► follower 1 (reads)
                 └────────► follower 2 (reads, failover)
```

### Sharding

```text
user_id % 4 == 0 → shard A     user_id % 4 == 1 → shard B
user_id % 4 == 2 → shard C     user_id % 4 == 3 → shard D
```

### Consistent hashing

```text
ring: … node1 … key k → … node2 …     k belongs to node2 (next clockwise)
add node3 between them: only keys in that arc move to node3
```

### Quorum

```text
N = 3, W = 2, R = 2
write acked by {r1, r2}; read asks {r2, r3}  → r2 overlaps, sees the latest
```

### Eventual consistency

```text
t0: write likes=10 to replica 1
t1: replica 2 still says 9   (stale read)
t2: replication catches up → both say 10
```
