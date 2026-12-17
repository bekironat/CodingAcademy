# CS Fundamentals Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. Predicted outputs were produced with CPython 3.13 (and Rust 1.9x for the Rust exercise).

## lecture-01

### Choose the faster loop

A 4,000 × 4,000 matrix of 8-byte numbers is stored row-major in one contiguous block (`m[r * N + c]`). Which loop sums it fastest in C or Rust?

- [x] Outer loop over rows, inner loop over columns
- [ ] Outer loop over columns, inner loop over rows
- [ ] Both are equally fast because both are O(N²)
- [ ] It depends only on the number of additions

With the column index in the inner loop, consecutive iterations read consecutive addresses, so each 64-byte cache line serves eight values and the prefetcher streams ahead. The other order jumps 32,000 bytes between reads and misses the cache on almost every access.

### Spot the slowdown

Four threads each increment their own counter in `counters = [0, 0, 0, 0]`, stored as four adjacent 8-byte integers in a native array. Adding threads makes the program slower. What is the most likely cause?

- [ ] A race condition losing increments
- [ ] Deadlock between the threads
- [x] False sharing: all four counters sit in one cache line
- [ ] The array is too large for the L3 cache

The four counters occupy 32 bytes, inside one 64-byte line. Each write invalidates the line in the other cores' caches, so it bounces between cores. Results stay correct; padding each counter to its own line fixes the speed.

## lecture-02

### Predict the probe

A hash table with linear probing has 8 slots. Keys hash to slots as follows: `A` → 2, `B` → 2, `C` → 3. They are inserted in the order A, B, C. In which slot does `C` end up?

- [ ] 2
- [ ] 3
- [x] 4
- [ ] 5

A takes slot 2. B collides at 2 and probes to 3. C's home slot 3 is now taken by B, so it probes to 4. Clusters like this are why linear probing slows down sharply at high load factors.

### Predict the output

```python
class Key:
    def __init__(self, v): self.v = v
    def __eq__(self, o): return self.v == o.v
    def __hash__(self): return hash(self.v)

k = Key(1)
s = {k}
k.v = 2
print(k in s, Key(1) in s)
```

- [ ] `True True`
- [ ] `True False`
- [ ] `False True`
- [x] `False False`

After mutation, `k` hashes like 2, so the lookup goes to the wrong bucket and fails. `Key(1)` goes to the right bucket and finds the stored object, but that object now has `v == 2`, so equality fails too. The entry is unreachable: never mutate a key while it's in a hash table.

## lecture-03

### Count the height

Keys 1 to 15 are inserted in increasing order into a plain (unbalanced) binary search tree and into an AVL tree. What are their heights, counting nodes on the longest root-to-leaf path?

- [ ] 4 and 4
- [x] 15 and 4
- [ ] 15 and 8
- [ ] 8 and 4

Each sorted insert goes to the right of the previous key in a plain BST, making a chain of 15. The AVL tree rotates to stay balanced; with 15 keys it becomes a perfect tree of height 4 (2⁴ − 1 = 15).

### Pick the index

A query runs `SELECT * FROM orders WHERE created_at BETWEEN '2026-01-01' AND '2026-01-31' ORDER BY created_at`. Which index type helps most?

- [ ] A hash index on `created_at`
- [x] A B+ tree index on `created_at`
- [ ] A hash index on `id`
- [ ] No index helps range queries

A B+ tree keeps keys sorted with linked leaves, so the database finds the first date and reads matching rows in order, which also satisfies the `ORDER BY`. A hash index supports only equality lookups.

## lecture-04

### Predict the output

```python
import heapq

adj = {"S": [("A", 5), ("B", 1)], "A": [("T", 1)], "B": [("A", 2), ("T", 6)], "T": []}
dist, heap = {"S": 0}, [(0, "S")]
while heap:
    d, u = heapq.heappop(heap)
    if d > dist[u]:
        continue
    for v, w in adj[u]:
        if d + w < dist.get(v, float("inf")):
            dist[v] = d + w
            heapq.heappush(heap, (d + w, v))
print(dist["A"], dist["T"])
```

- [ ] `5 6`
- [ ] `3 7`
- [x] `3 4`
- [ ] `5 7`

From S, B is reached at 1 and A at 5. Popping B relaxes A to 1 + 2 = 3 and T to 7. Popping A at 3 relaxes T to 4. The stale entry (5, A) is skipped later.

### Count the components

Union-find starts with elements 0–5 in separate sets. After `union(0, 1)`, `union(2, 3)`, `union(1, 3)` and `union(4, 4)`, how many sets are there?

- [ ] 2
- [x] 3
- [ ] 4
- [ ] 5

0–1 and 2–3 merge into two sets, then `union(1, 3)` joins them into {0, 1, 2, 3}. `union(4, 4)` changes nothing. The sets are {0, 1, 2, 3}, {4} and {5}.

## lecture-05

### Solve the recurrence

What is the solution of T(n) = 8T(n/2) + n²?

- [ ] Θ(n² log n)
- [ ] Θ(n²)
- [x] Θ(n³)
- [ ] Θ(n log n)

Here a = 8, b = 2 and d = 2. log₂ 8 = 3 > d, so the leaves dominate: Θ(n^(log_b a)) = Θ(n³). This is the recurrence of naive divide-and-conquer matrix multiplication; Strassen reduces a to 7 and gets Θ(n^2.81).

### Count the copies

A dynamic array starts with capacity 1 and doubles whenever it's full; each resize copies every existing element. How many element copies happen in total during 17 appends?

- [ ] 16
- [x] 31
- [ ] 17
- [ ] 136

Resizes happen when appending the 2nd, 3rd, 5th, 9th and 17th elements, copying 1, 2, 4, 8 and 16 elements: 31 in total, under 2 × 17. That's why appends are amortized O(1).

## lecture-06

### Predict the output

```python
from functools import cache

@cache
def ways(n):
    if n < 0:
        return 0
    if n == 0:
        return 1
    return ways(n - 1) + ways(n - 2) + ways(n - 3)

print(ways(5))
```

- [ ] 8
- [ ] 7
- [ ] 24
- [x] 13

This counts ways to climb 5 steps taking 1, 2 or 3 at a time. The values for n = 0 to 5 are 1, 1, 2, 4, 7, 13 (each the sum of the previous three).

### Find the state

You must find the minimum cost to paint n houses in a row with k colours, where no two adjacent houses share a colour and `cost[i][c]` is given. Which DP state works?

- [ ] `dp[i]`: minimum cost to paint houses 0..i
- [x] `dp[i][c]`: minimum cost to paint houses 0..i with house i painted colour c
- [ ] `dp[c]`: minimum cost of using colour c anywhere
- [ ] `dp[i][j]`: minimum cost to paint houses i..j

The next house's options depend on the current house's colour, so the colour must be part of the state. Then `dp[i][c] = cost[i][c] + min(dp[i-1][c'])` over c' ≠ c, in O(n·k²), or O(n·k) by tracking the two smallest values of the previous row.

## lecture-07

### Break the greedy

Greedy coin change always takes the largest coin that fits. For which coin system does it fail to find the fewest coins for some amount?

- [ ] `[1, 5, 10, 25]`
- [ ] `[1, 2, 4, 8]`
- [x] `[1, 3, 4]`
- [ ] `[1, 10, 100]`

For amount 6, greedy takes 4 + 1 + 1 (three coins) but 3 + 3 uses two. The other systems are canonical: greedy is optimal for every amount.

### Count the search

A backtracking search builds subsets of 20 items, choosing "take" or "skip" for each, and never prunes. At most how many complete subsets does it examine?

- [ ] 20
- [ ] 400
- [ ] 20!
- [x] 1,048,576

Each of the 20 items has two choices, so there are 2²⁰ = 1,048,576 leaves. Pruning is what makes such searches practical; at 40 items, 2⁴⁰ is about a trillion.

## lecture-08

### Size the pool

A service runs on 8 cores. Each request spends 20 ms computing and 180 ms waiting on a database. Using cores × (1 + wait ÷ compute), roughly how many worker threads keep the CPUs busy?

- [ ] 8
- [ ] 16
- [x] 80
- [ ] 800

The wait-to-compute ratio is 180 ÷ 20 = 9, so 8 × (1 + 9) = 80 threads. Fewer leaves cores idle while threads wait; many more only add switching and memory. Measure to confirm.

### Predict the timing

In standard CPython (with the global interpreter lock), a pure-Python CPU-bound function takes 1 s. About how long do four calls take on a `ThreadPoolExecutor` with 4 workers on a 4-core machine?

- [ ] About 0.25 s
- [ ] About 0.5 s
- [x] About 4 s
- [ ] About 16 s

The GIL lets only one thread run Python bytecode at a time, so the four calls effectively run one after another. A `ProcessPoolExecutor` (or a free-threaded build such as `python3.14t`) would take about 1 s.

## lecture-09

### Find the bug

```python
import threading
lock = threading.Lock()
items = []

def take():
    if items:                 # line A
        with lock:
            return items.pop()   # line B
    return None
```

Two threads call `take()` when `items` holds one element. What can happen?

- [ ] Nothing: the lock protects `pop`
- [ ] A deadlock
- [x] Both threads pass line A, and the second `pop` raises `IndexError`
- [ ] Both threads get the same element

The check at line A is outside the lock: a check-then-act race. Both can see a non-empty list; the first pops the element and the second pops from an empty list. The check must be inside the lock with the `pop`.

### Choose the primitive

You must allow at most 5 concurrent calls to a rate-limited external API from a pool of 50 worker threads. Which primitive fits best?

- [ ] A mutex around each call
- [x] A counting semaphore with 5 permits
- [ ] A condition variable without a mutex
- [ ] An atomic boolean flag

A semaphore with 5 permits lets up to five threads in and blocks the rest until a permit is released. A mutex would allow only one call at a time.

## lecture-10

### Fix the deadlock

Two threads run `transfer(a, b)` and `transfer(b, a)` at the same time, and each call locks its first argument's account, then its second. What is the standard fix?

- [ ] Add `time.sleep` between the two locks
- [ ] Use a read–write lock instead
- [ ] Lock only the account being debited
- [x] Always lock the account with the lower ID first

Locking in a fixed global order removes circular wait, one of the four conditions deadlock needs. Sleeping only changes the timing; locking one account breaks correctness.

### Pick the ordering

Thread 1 writes `config = load()` and then sets an atomic flag `ready = true`. Thread 2 spins until `ready` is true, then reads `config`. Which orderings are the minimum that guarantee thread 2 sees the new `config`?

- [x] Release on the store to `ready`, Acquire on the load of `ready`
- [ ] Relaxed on both
- [ ] Acquire on the store, Release on the load
- [ ] SeqCst on the store only, Relaxed on the load

A release store publishes all earlier writes to any thread whose acquire load reads the stored value. Relaxed gives no ordering, and both sides must participate.

## lecture-11

### Predict the output

```python
import weakref

class Thing:
    pass

t = Thing()
r = weakref.ref(t)
print(r() is t, end=" ")
del t
print(r())
```

- [ ] `True <Thing object>`
- [x] `True None`
- [ ] `False None`
- [ ] It raises `ReferenceError`

While `t` exists, the weak reference returns it. A weak reference doesn't keep the object alive, so deleting the only strong reference frees it immediately in CPython (reference counting), and the weak reference then returns `None`.

### Count the faults

A process `malloc`s a 40 KB buffer, which the allocator maps fresh from the kernel, and writes one byte at the start of each 4 KB page. About how many page faults occur because of these writes?

- [ ] 0
- [ ] 1
- [x] 10
- [ ] 40,960

The kernel maps physical memory lazily, page by page, on first touch: 40 KB ÷ 4 KB = 10 pages, each faulting once. Huge pages or pre-faulting (`MAP_POPULATE`) would change that.

## lecture-12

### Count the round trips

A browser makes its first HTTPS request to a host over TCP with TLS 1.3. The DNS answer is already cached. How many round trips pass before the first byte of the response arrives?

- [ ] 1
- [ ] 2
- [x] 3
- [ ] 4

One for the TCP handshake, one for the TLS 1.3 handshake, and one for the HTTP request and response. HTTP/3 merges the transport and TLS handshakes, saving one.

### Explain the stall

A page loads 30 images over a single HTTP/2 connection on a lossy mobile network. One packet carrying part of image 3 is lost. What happens?

- [ ] Only image 3 waits for the retransmission
- [x] All streams wait, because TCP delivers bytes in order
- [ ] HTTP/2 drops image 3 and continues
- [ ] The browser opens 30 new connections

TCP won't deliver any later bytes until the missing segment is retransmitted, so every stream multiplexed on the connection stalls: transport-level head-of-line blocking. QUIC (HTTP/3) orders each stream separately.

## lecture-13

### Estimate the reshuffle

A cache cluster of 9 nodes uses consistent hashing with many virtual nodes. One node is added. Roughly what fraction of keys move?

- [x] About 10 %
- [ ] About 50 %
- [ ] About 90 %
- [ ] None

The new node takes over about 1/10 of the ring (its share among 10 nodes), and only keys in those arcs move, all to the new node. With `hash mod n`, about 90 % would move.

### Pick the quorum

A store keeps N = 3 replicas. Which read and write quorum sizes guarantee that every read sees the latest acknowledged write?

- [ ] R = 1, W = 1
- [ ] R = 1, W = 2
- [x] R = 2, W = 2
- [ ] R = 2, W = 1

Reads and writes are guaranteed to overlap in at least one replica when R + W > N: 2 + 2 = 4 > 3. With 1 + 2 = 3 or less, a read can hit only replicas that missed the write.
