# CS Fundamentals Placement Quiz

Questions for the course planner's placement quiz. The quiz asks one or two questions per area and uses the answers to decide which lessons a course needs. Each `###` heading is a question ID; the line under it gives the level (1 basic, 2 working, 3 advanced) and the units the question checks. The checked option (`- [x]`) is the answer. A question without options is a short answer: the text after **Model answer** is shown once you've answered, and you grade yourself. Every printed output was produced by running the code with Python 3.14.

## Areas

- intro Part I: interview
- intro Part II: interview
- intro Part III: interview
- intro Part IV: interview, systems, backend
- intro Part V: interview, backend
- deepDive Phase I: systems
- deepDive Phase III: systems, backend
- deepDive Phase IV: systems, backend

## Questions

### p1-1a
Level 1 · intro/lesson-02

What's the time complexity of this function?

```python
def count_pairs(items):
    count = 0
    for a in items:
        for b in items:
            if a < b:
                count += 1
    return count
```

- [ ] O(n)
- [ ] O(n log n)
- [x] O(n²)
- [ ] O(2ⁿ)

The inner loop runs n times for each of the n outer iterations: n × n steps.

### p1-1b
Level 1 · intro/lesson-03

What does this print?

```python
word = "hello"
print(word[1:4])
```

- [ ] `hell`
- [x] `ell`
- [ ] `ello`
- [ ] `el`

A slice includes its start index and stops before its end index: characters 1, 2 and 3.

### p1-2a
Level 2 · intro/lesson-02, intro/lesson-07

What's the average cost of `x in items` when `items` is a Python `list`, and when it's a `set`?

- [ ] O(1) for both
- [x] O(n) for the list, O(1) for the set
- [ ] O(log n) for both
- [ ] O(1) for the list, O(n) for the set

A list is scanned from the start. A set is a hash table, so it jumps straight to the right bucket. That's the usual fix for an O(n²) "is it in there?" loop.

### p1-2b
Level 2 · intro/lesson-04

What does this print?

```python
def f(n):
    if n <= 1:
        return 1
    return n * f(n - 1)

print(f(5))
```

- [ ] `15`
- [x] `120`
- [ ] `24`
- [ ] It recurses forever

`f` computes the factorial: 5 × 4 × 3 × 2 × 1. The base case `n <= 1` stops the recursion.

### p1-3a
Level 3 · intro/lesson-02, intro/lesson-03

Appending to a dynamic array (Python's `list`, Rust's `Vec`) sometimes copies every element into a bigger buffer. Why is `append` still described as O(1)?

**Model answer**

It's O(1) amortized. When the buffer is full, the array allocates a new one that's a constant factor larger (for example double) and copies everything over, which is O(n), but that happens rarely: after a copy of n elements, roughly n more appends are cheap before the next one. Spreading the copying cost over all appends gives a constant average per append (the total for n appends is O(n), since 1 + 2 + 4 + … + n < 2n). Growing by a fixed amount instead of a factor would make it O(n) per append on average. A single append can still be slow, which matters for latency-sensitive code.

### p1-3b
Level 3 · intro/lesson-04

What does this print?

```python
from functools import cache

calls = 0

@cache
def fib(n):
    global calls
    calls += 1
    return n if n < 2 else fib(n - 1) + fib(n - 2)

print(fib(30), calls)
```

- [ ] `832040 1664079`
- [x] `832040 31`
- [ ] `832040 30`
- [ ] `514229 31`

With memoisation each `fib(k)` for k = 0 to 30 is computed once: 31 calls instead of about 1.6 million, turning O(2ⁿ) into O(n).

### p2-1a
Level 1 · intro/lesson-06

What does this print?

```python
stack = []
stack.append(1)
stack.append(2)
stack.append(3)
print(stack.pop(), stack)
```

- [ ] `1 [2, 3]`
- [x] `3 [1, 2]`
- [ ] `3 [1, 2, 3]`
- [ ] `1 [1, 2, 3]`

A stack is last in, first out: `pop` removes the most recently pushed item.

### p2-1b
Level 1 · intro/lesson-07

What's the average time to look up a key in a hash table?

- [x] O(1)
- [ ] O(log n)
- [ ] O(n)
- [ ] O(n log n)

The hash of the key gives the bucket directly. The worst case is O(n), when many keys collide, which is why good hash functions and resizing matter.

### p2-2a
Level 2 · intro/lesson-08

Keys 5, 3, 8, 1 and 4 are inserted in that order into an (unbalanced) binary search tree. In what order does an in-order traversal visit them?

- [ ] 5, 3, 8, 1, 4
- [ ] 5, 3, 1, 4, 8
- [x] 1, 3, 4, 5, 8
- [ ] 1, 4, 3, 8, 5

In-order traversal (left subtree, node, right subtree) of any BST visits the keys in sorted order. The other orders are the insertion order, pre-order and post-order.

### p2-2b
Level 2 · intro/lesson-09

What does this print?

```python
import heapq

heap = []
for x in [5, 1, 4, 2]:
    heapq.heappush(heap, x)
print([heapq.heappop(heap) for _ in range(2)])
```

- [ ] `[5, 1]`
- [x] `[1, 2]`
- [ ] `[5, 4]`
- [ ] `[1, 4]`

`heapq` is a min-heap: each pop returns the smallest remaining item, in O(log n).

### p2-3a
Level 3 · intro/lesson-05

What are the time and extra space costs of reversing a singly linked list in place?

- [ ] O(n) time, O(n) space
- [x] O(n) time, O(1) space
- [ ] O(n²) time, O(1) space
- [ ] O(log n) time, O(1) space

Walk the list once with three pointers (previous, current, next), flipping each `next` link. The recursive version is also O(n) time but uses O(n) stack space.

### p2-3b
Level 3 · intro/lesson-10

A social graph has 10 million users and each has about 200 friends. Which representation fits, and why?

- [ ] An adjacency matrix, because lookups are O(1)
- [x] An adjacency list: it needs memory proportional to V + E (about 2 billion entries), while a matrix needs V² (10¹⁴) cells, almost all empty
- [ ] An edge list sorted by user, because it's the smallest
- [ ] A binary search tree of users

The graph is sparse (each user knows a tiny fraction of everyone). Matrices pay off only for dense graphs or when constant-time "is there an edge?" checks dominate.

### p3-1a
Level 1 · intro/lesson-12

What must be true of a list before you can binary search it?

- [ ] It must have an even number of items
- [x] It must be sorted
- [ ] It must contain no duplicates
- [ ] It must fit in the CPU cache

Binary search discards half of the remaining range at each step, which only works when order tells you which half to keep.

### p3-1b
Level 1 · intro/lesson-11

Which of these sorts is O(n log n) even in its worst case?

- [ ] Quicksort with the first element as pivot
- [x] Merge sort
- [ ] Insertion sort
- [ ] Bubble sort

Merge sort always splits in half and merges in linear time. Quicksort is O(n log n) on average but O(n²) when pivots are chosen badly, such as the first element of an already sorted list.

### p3-2a
Level 2 · intro/lesson-13

What does this print?

```python
from collections import deque

graph = {"A": ["B", "C"], "B": ["D"], "C": ["D"], "D": ["E"], "E": []}
dist = {"A": 0}
queue = deque(["A"])
while queue:
    node = queue.popleft()
    for nxt in graph[node]:
        if nxt not in dist:
            dist[nxt] = dist[node] + 1
            queue.append(nxt)
print(dist["E"])
```

- [ ] `4`
- [x] `3`
- [ ] `2`
- [ ] `5`

Breadth-first search visits nodes in order of distance, so the first time it reaches a node is along a shortest path: A → B → D → E.

### p3-2b
Level 2 · intro/lesson-14

What does this print?

```python
nums = [2, 1, 5, 1, 3, 2]
k = 3
window = sum(nums[:k])
best = window
for i in range(k, len(nums)):
    window += nums[i] - nums[i - k]
    best = max(best, window)
print(best)
```

- [ ] `8`
- [x] `9`
- [ ] `10`
- [ ] `6`

The sliding window adds the new element and removes the one that left, so each step is O(1). The windows sum to 8, 7, 9 and 6.

### p3-3a
Level 3 · intro/lesson-15

Coins are 1, 3 and 4, and the amount is 6. What does "always take the largest coin that fits" give, compared with the best answer?

- [ ] Both use 2 coins
- [x] Greedy uses 3 coins (4 + 1 + 1); the best is 2 coins (3 + 3)
- [ ] Greedy uses 2 coins; the best is 3
- [ ] Greedy fails to find any answer

Greedy is only optimal for some coin systems. Dynamic programming over amounts 0 to 6 finds the minimum for any coins.

### p3-3b
Level 3 · intro/lesson-15

How do you recognise that a problem can be solved with dynamic programming, and what are the steps to write the solution?

**Model answer**

Look for two properties: optimal substructure (the best answer is built from best answers to smaller versions of the problem) and overlapping subproblems (a plain recursive solution would solve the same subproblems many times). Typical signs are "count the ways", "minimum/maximum cost" and "can you reach" over sequences, grids or amounts. Steps: define the state (what a subproblem is, for example `dp[i]` = best answer for the first i items); write the recurrence relating a state to smaller ones; set base cases; choose the evaluation order (memoised recursion top-down, or a table filled bottom-up); then read off the answer, and reduce memory if only the last row or two are needed.

### p4-1a
Level 1 · intro/lesson-16

In a language such as C, Rust or Swift, where do a function's local variables of fixed size usually live?

- [x] In the function's stack frame, freed automatically when it returns
- [ ] On the heap, freed by the garbage collector
- [ ] In the CPU cache only
- [ ] In a global table for the whole program

Each call pushes a frame holding its locals and return address; returning pops it. Data that must outlive the call, or whose size is only known at runtime, goes on the heap.

### p4-1b
Level 1 · intro/lesson-17

What's the key difference between two threads and two processes?

- [ ] Threads can't run at the same time
- [x] Threads of one process share its memory; processes each have their own address space
- [ ] Processes share memory; threads don't
- [ ] There's no difference on modern systems

Shared memory makes threads cheap to communicate between, and also the reason they need locks. Processes are isolated and talk through pipes, sockets or shared-memory regions.

### p4-2a
Level 2 · intro/lesson-17

Two threads each run `counter = counter + 1` 100,000 times on a shared counter, with no lock. What can the final value be?

- [ ] Always exactly 200,000
- [x] Anything from a little over 100,000 up to 200,000, because updates can be lost
- [ ] Always 100,000
- [ ] The program always crashes

The update is a read, an add and a write. If both threads read the same old value, one increment overwrites the other: a race condition. A lock or an atomic increment fixes it.

### p4-2b
Level 2 · intro/lesson-18

What does DNS do when you open `https://example.com`?

- [ ] Encrypts the connection
- [x] Translates the name `example.com` into an IP address the browser can connect to
- [ ] Downloads the page
- [ ] Chooses the fastest route through the internet

The resolver asks DNS servers (using caches along the way) for the name's address records. Encryption is TLS, and routing is done by IP routers.

### p4-3a
Level 3 · intro/lesson-17

Thread 1 locks A and then B. Thread 2 locks B and then A. Sometimes the program hangs. What's happening, and what's the simplest fix?

- [ ] A race condition; make the variables atomic
- [x] A deadlock: each thread holds one lock and waits forever for the other; make every thread take the locks in the same order
- [ ] Starvation; give the threads equal priority
- [ ] The locks are too slow; use a spinlock

Deadlock needs mutual exclusion, hold-and-wait, no preemption and a circular wait. A global lock order removes the circular wait.

### p4-3b
Level 3 · intro/lesson-18

What happens, step by step, between typing `https://example.com/page` into a browser and the page starting to render?

**Model answer**

The browser parses the URL and checks its caches. DNS resolves `example.com` to an IP address (browser, OS and resolver caches first, then recursive lookups). The browser opens a TCP connection to port 443 (SYN, SYN-ACK, ACK), or a QUIC connection over UDP for HTTP/3. A TLS handshake agrees on keys and checks the server's certificate against trusted authorities (one round trip in TLS 1.3). The browser sends an HTTP request (`GET /page` with headers such as `Host` and cookies), possibly through a CDN or load balancer to an application server, which builds the response from caches or databases. The response comes back with a status code, headers and HTML; the browser parses it, requests the CSS, JavaScript and images it references (often reusing the connection), builds the DOM and render tree, and paints.

### p5-1a
Level 1 · intro/lesson-19

What does the single responsibility principle say?

- [ ] Every class should have exactly one method
- [x] A class or module should have one reason to change: it does one job for one group of users
- [ ] Only one object of each class should exist
- [ ] Each responsibility should be in its own process

Mixing, say, report formatting and database access in one class means changes to either can break the other.

### p5-1b
Level 1 · intro/lesson-20

What does a load balancer do?

- [ ] Stores data so it doesn't need to be recomputed
- [x] Spreads incoming requests across several servers, and stops sending traffic to ones that fail health checks
- [ ] Compresses responses
- [ ] Splits a database into shards

Load balancing lets you scale out with identical, stateless servers and survive the loss of one.

### p5-2a
Level 2 · intro/lesson-19

An `OrderService` creates a `PostgresDatabase` object inside its constructor. Which change follows the dependency inversion principle?

- [ ] Make `OrderService` inherit from `PostgresDatabase`
- [x] Have `OrderService` depend on a `Database` interface and receive an implementation from outside (for example through its constructor)
- [ ] Make `PostgresDatabase` a global variable
- [ ] Copy the database code into `OrderService`

High-level policy shouldn't depend on low-level details; both depend on an abstraction. That also lets tests pass in a fake database.

### p5-2b
Level 2 · intro/lesson-20

With a cache-aside (lazy loading) cache in front of a database, what happens on a read whose key isn't cached?

- [ ] The request fails
- [x] The application reads from the database, stores the result in the cache (usually with an expiry), and returns it
- [ ] The cache fetches from the database by itself on every write
- [ ] The database writes every row into the cache at startup

Later reads hit the cache. Writes either update or invalidate the cached entry, and the expiry limits how stale it can get.

### p5-3a
Level 3 · intro/lesson-20

During a network partition between two data centres, what does the CAP theorem say a replicated store must choose between?

- [ ] Speed and cost
- [x] Consistency (every read sees the latest write, so some requests must be refused) and availability (every request gets an answer, which may be stale)
- [ ] Partition tolerance and durability
- [ ] Nothing: modern databases provide all three

Partitions can't be ruled out, so the real choice is what to give up while one lasts. Without a partition, the trade-off becomes latency versus consistency.

### p5-3b
Level 3 · intro/lesson-20

Sketch a design for a URL shortener that handles 1,000 new links and 100,000 redirects per second. What are the key decisions?

**Model answer**

API: `POST /links` returns a short code; `GET /{code}` responds with a 301 or 302 redirect. Codes: 7 base-62 characters give about 3.5 trillion combinations; generate them from a unique ID (a counter handed out in blocks to each server, or a Snowflake-style ID) encoded in base 62, or hash the URL and handle collisions. Storage: a key-value store or a sharded table mapping code to URL, plus creation time and owner; around 30 billion links over a few years at 1,000 per second, so plan for partitioning by code. Reads dominate (100:1), so put a cache (such as Redis) in front of the store and a CDN at the edge; most traffic goes to a few popular links. Stateless app servers sit behind a load balancer. Also consider analytics (write click events to a queue, process asynchronously), rate limiting and abuse checks, expiry, and choosing 301 (cacheable, fewer hits) or 302 (every click counted).

### d1-1
Level 1 · deepDive/lecture-01

Summing a million integers stored in an array is much faster than summing the same integers stored in a linked list, although both are O(n). Why?

- [x] The array is contiguous, so each cache line brings in several neighbouring values and the prefetcher can stream them; list nodes are scattered, so each step can be a cache miss
- [ ] Arrays use less precise integers
- [ ] Linked lists are O(n²) to traverse
- [ ] The compiler can't loop over linked lists

Big-O hides constant factors, and memory access dominates them: a main-memory miss costs on the order of a hundred times a cache hit.

### d1-2
Level 2 · deepDive/lecture-02

In a hash table with open addressing and linear probing, why can't you delete a key by simply emptying its slot?

- [ ] Emptying a slot changes the hash function
- [x] A later lookup for a key that collided and was placed further along would stop at the empty slot and wrongly report "not found"; deletions leave a tombstone (or shift the following entries back)
- [ ] Deleting is fine; open addressing has no such problem
- [ ] The table would have to be resized every time

Probing stops at the first empty slot, so emptying a slot breaks the chain of keys that probed past it.

### d1-3
Level 3 · deepDive/lecture-03

Why do databases index with B-trees rather than binary search trees?

- [ ] B-trees use less CPU per comparison
- [x] A B-tree node holds hundreds of keys and fills one disk page, so the tree is only a few levels deep and a lookup reads very few pages; a binary tree would need about 30 levels for a billion keys, each a separate read
- [ ] Binary search trees can't store strings
- [ ] B-trees don't need to be balanced

The cost that matters is page reads, so the B-tree's high fan-out wins. B+-trees also link their leaves, which makes range scans fast.

### d2-1
Level 1 · deepDive/lecture-05

Merge sort's running time satisfies T(n) = 2T(n/2) + O(n). What does it solve to?

- [ ] O(n)
- [x] O(n log n)
- [ ] O(n²)
- [ ] O(log n)

There are log n levels of halving, and each level does O(n) merging work in total. That's case 2 of the master theorem.

### d2-2
Level 2 · deepDive/lecture-06

What does this print?

```python
def lcs(a, b):
    dp = [[0] * (len(b) + 1) for _ in range(len(a) + 1)]
    for i in range(1, len(a) + 1):
        for j in range(1, len(b) + 1):
            if a[i - 1] == b[j - 1]:
                dp[i][j] = dp[i - 1][j - 1] + 1
            else:
                dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])
    return dp[-1][-1]

print(lcs("ABCBDAB", "BDCABA"))
```

- [ ] `3`
- [x] `4`
- [ ] `5`
- [ ] `6`

The longest common subsequence has length 4 (for example `BCBA`). The table has one cell per pair of prefixes, so it takes O(m × n) time.

### d2-3
Level 3 · deepDive/lecture-07

What does it mean that a problem is NP-complete, and what do you do when you meet one in practice?

**Model answer**

It's in NP (a proposed solution can be checked in polynomial time) and every problem in NP reduces to it in polynomial time, so a polynomial-time algorithm for it would give one for all of NP; none is known, and most believe none exists (P ≠ NP). Proving it usually means reducing a known NP-complete problem, such as SAT or 3-colouring, to yours. In practice: check whether your instances are small or special (trees, bounded parameters) so exact algorithms work; use exponential algorithms with good pruning (backtracking, branch and bound), or hand the problem to SAT, ILP or constraint solvers; use approximation algorithms with guarantees; or use heuristics and local search when good-enough answers are fine.

### d3-1
Level 1 · deepDive/lecture-08

What does the operating system do in a context switch between two threads?

- [x] Saves the running thread's registers (including its stack pointer and program counter) and loads the next thread's, so each continues where it left off
- [ ] Copies the whole process memory to disk
- [ ] Restarts the next thread from the beginning
- [ ] Merges the two threads' stacks

Switching between processes also changes the address space, which is costlier because the TLB and caches lose useful entries.

### d3-2
Level 2 · deepDive/lecture-09

Why is waiting on a condition variable written as `while not ready: cond.wait()` rather than `if not ready: cond.wait()`?

- [ ] `while` is faster than `if`
- [x] A thread can wake without the condition being true: a spurious wakeup, or another thread got there first and changed the state; the loop re-checks after every wake-up
- [ ] `wait` only works inside loops
- [ ] To release the lock more often

`wait` releases the lock while sleeping and re-acquires it before returning, so the re-check happens safely under the lock.

### d3-3
Level 3 · deepDive/lecture-10

A lock-free stack pops by reading the top node A and its next node B, then compare-and-swapping the top from A to B. What's the ABA problem here?

- [ ] Two threads can't both use compare-and-swap
- [x] Between the read and the CAS, other threads may pop A, pop B and push A back; the CAS still sees A and succeeds, installing B, which is no longer in the stack
- [ ] A and B might be the same node
- [ ] The CAS always fails under contention

Equal pointers don't mean nothing changed. Fixes include tagged (versioned) pointers, hazard pointers or epoch-based reclamation, or garbage collection that delays reusing A.

### d4-1
Level 1 · deepDive/lecture-11

What does virtual memory give each process?

- [ ] More physical RAM
- [x] Its own private address space; page tables map its virtual pages to physical frames (or to disk), so processes can't see each other's memory
- [ ] A faster CPU cache
- [ ] Shared access to every other process's memory

The MMU translates every address using the page tables, with the TLB caching recent translations. It also makes lazy allocation, memory-mapped files and copy-on-write `fork` possible.

### d4-2
Level 2 · deepDive/lecture-12

How many network round trips does a fresh HTTPS connection need before the first request can be sent, with TCP and TLS 1.3?

- [ ] One
- [x] Two: one for the TCP handshake and one for the TLS 1.3 handshake
- [ ] Three: TLS 1.3 still needs two
- [ ] None

TLS 1.2 needed two round trips of its own. QUIC (HTTP/3) combines the transport and TLS handshakes into one, and resumed sessions can send data with 0-RTT.

### d4-3
Level 3 · deepDive/lecture-13

A cache cluster places keys with `hash(key) % number_of_servers`. Why switch to consistent hashing before adding a server?

- [ ] Consistent hashing is faster to compute
- [x] With modulo, changing the server count moves almost every key to a different server (a cache stampede on the database); with consistent hashing only about 1/n of the keys move
- [ ] Modulo hashing can't handle string keys
- [ ] Consistent hashing stores every key on every server

Servers sit at points on a hash ring and each key goes to the next server clockwise. Virtual nodes even out the load.
