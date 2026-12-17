# CS Fundamentals Interview Guide

Computer science questions you are likely to be asked in technical interviews, from screening calls to senior rounds, with model answers: complexity, data structures, algorithms, concurrency, memory, operating systems, networking, databases and design. Code is in Python unless a question is about another language.

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, write the code in a scratch file and run it on your own examples, including edge cases, before reading the solution.

A good spoken answer has three parts: a one-sentence definition, the cost or trade-off (time, memory, complexity of the code), and a short example of when you would use it.

## Contents

- [Part I — Complexity and data structures](#part-i-complexity-and-data-structures) (§1–8)
- [Part II — Algorithms](#part-ii-algorithms) (§9–15)
- [Part III — Concurrency](#part-iii-concurrency) (§16–20)
- [Part IV — Memory, operating systems and networking](#part-iv-memory-operating-systems-and-networking) (§21–25)
- [Part V — Design](#part-v-design) (§26–30)

## Part I — Complexity and data structures

### 1. Big-O and complexity analysis

#### What does Big-O notation describe, and why don't we just measure seconds?

<details>
<summary>Answer</summary>

Big-O describes how an algorithm's cost (steps or memory) **grows** as the input size n grows, as an upper bound that ignores constant factors and smaller terms. O(n²) means "at most proportional to n² for large n".

Seconds depend on the hardware, language, compiler and load, so they don't compare algorithms. Growth does: an O(n log n) sort beats an O(n²) sort for large enough n on any machine. Constants still matter in practice (that's why insertion sort is used for tiny arrays inside real sort functions), so Big-O is where the analysis starts, not where it ends.

</details>

#### What is the time complexity of this function?

```python
def f(n):
    count = 0
    i = 1
    while i < n:
        for j in range(i):
            count += 1
        i *= 2
    return count
```

<details>
<summary>Answer</summary>

**O(n).** The outer loop runs log n times with i = 1, 2, 4, …, but the inner loop runs i times, so the total work is 1 + 2 + 4 + … + n/2, a geometric series that sums to less than n.

The trap is to multiply "log n outer iterations" by "up to n inner iterations" and answer O(n log n). That's an upper bound, but not tight. When the inner work changes with each outer iteration, add up the actual work instead of multiplying the maxima.

</details>

#### What is amortized complexity? Give an example.

<details>
<summary>Answer</summary>

Amortized complexity is the average cost per operation over a **worst-case sequence** of operations, as opposed to the worst case of a single operation. It's not about random inputs: it's a guarantee for any sequence.

The standard example is appending to a dynamic array (Python `list`, Rust `Vec`, C# `List<T>`). Most appends write into spare capacity in O(1). When the array is full, it allocates a larger block and copies all n elements: O(n). With doubling (Rust's `Vec`, C#'s `List<T>`), those copies happen at sizes 1, 2, 4, …, n, and their total is under 2n. Spread over n appends, that's O(1) amortized per append. Any constant growth factor works the same way; CPython's `list` grows by about an eighth each time, which wastes less memory but copies a little more in total.

If the array grew by a constant number of slots (say 10) instead of a constant factor, the copies would total O(n²) and appends would be O(n) amortized. Hash table resizing works the same way.

</details>

#### What does space complexity include? Is recursion free in terms of memory?

<details>
<summary>Answer</summary>

Space complexity counts the **extra memory** an algorithm uses as a function of n: new arrays, hash maps, strings, and the **call stack**. Whether the input itself counts varies; say which convention you're using ("O(1) auxiliary space").

Recursion isn't free: each active call keeps a stack frame, so recursion depth d costs O(d) space. A recursive DFS on a linked-list-shaped tree with n nodes uses O(n) stack and can overflow; recursive binary search uses O(log n), while the iterative version uses O(1). Python's default recursion limit is about 1,000 frames, which is a practical reason to convert deep recursion to a loop with an explicit stack.

</details>

### 2. Arrays and strings

#### Why is indexing an array O(1) but inserting at the front O(n)?

<details>
<summary>Answer</summary>

An array stores elements **contiguously**, all the same size. The address of element i is `base + i × size`, one multiplication and one addition, whatever i is: O(1).

Inserting at the front means every existing element must move one slot to the right to keep the elements contiguous: n moves, O(n). The same applies to deleting from the front or the middle. If you need fast insertion and removal at both ends, use a deque (a ring buffer); if you need it in the middle at a position you already hold, a linked list; if you need it at sorted positions, a balanced tree.

</details>

#### Find two numbers in an array that add up to a target. Return their indices.

<details>
<summary>Answer</summary>

Brute force checks every pair: O(n²) time, O(1) space. Better: one pass with a hash map from value to index, looking up each number's complement.

```python
def two_sum(nums, target):
    index_of = {}
    for i, x in enumerate(nums):
        j = index_of.get(target - x)
        if j is not None:
            return j, i
        index_of[x] = i
    return None

print(two_sum([2, 7, 11, 15], 9))   # (0, 1)
```

O(n) time and O(n) space. Storing after the lookup prevents using the same element twice. If the array were sorted, two pointers from both ends would give O(n) time and O(1) space. Ask whether there can be several answers and what to return if there's none.

</details>

#### Why can building a string with `+=` in a loop be slow, and what do you do instead?

<details>
<summary>Answer</summary>

In Python, Java, C# and JavaScript, strings are **immutable**, so `s += piece` may create a new string and copy everything so far. Over n appends of similar size, the copying totals 1 + 2 + … + n = O(n²) characters.

Instead, collect pieces and join once (`"".join(parts)` in Python), or use a mutable builder: `StringBuilder` in C# and Java, `String::push_str` in Rust (a growable buffer with amortized O(1) appends). Swift's `String` is already a mutable value type: `s += piece` on a uniquely held `var` appends in place, amortized O(1), so the problem only appears when the string's storage is shared and must be copied first. CPython sometimes optimises `+=` in place when there's only one reference, but relying on that is fragile, and an interviewer wants to hear that you know the general cost.

</details>

### 3. Linked lists

#### When would you choose a linked list over a dynamic array?

<details>
<summary>Answer</summary>

Rarely, and it's worth saying so. A linked list gives O(1) insertion and deletion **at a node you already hold** and O(1) splicing of whole sublists, and its nodes never move, so pointers to them stay valid. A dynamic array gives O(1) indexing, much better cache behaviour (contiguous memory) and less memory overhead per element.

In practice arrays win even for many workloads with insertions, because walking to the insertion point in a list is O(n) with a cache miss per node. Good uses of linked lists: an LRU cache (a hash map points to nodes, which move to the front in O(1)), free lists in allocators, intrusive lists in kernels, and lock-free queues.

</details>

#### Reverse a singly linked list. Then do it recursively.

<details>
<summary>Answer</summary>

Iteratively, walk the list once and point each node back at its predecessor:

```python
def reverse(head):
    prev = None
    while head:
        nxt = head.next
        head.next = prev
        prev, head = head, nxt
    return prev
```

O(n) time, O(1) space. Recursively, reverse the rest, then hook the current node onto the end of it:

```python
def reverse_rec(head):
    if head is None or head.next is None:
        return head
    new_head = reverse_rec(head.next)
    head.next.next = head      # the node after us now points back to us
    head.next = None
    return new_head
```

The recursive version is also O(n) time but uses O(n) stack space, so it can overflow on long lists. Mention that trade-off.

</details>

#### How do you detect a cycle in a linked list, and find where it starts?

<details>
<summary>Answer</summary>

Use **Floyd's tortoise and hare**: one pointer moves one step at a time, another moves two. If there's no cycle, the fast pointer reaches the end. If there is one, the fast pointer gains one step per iteration inside the loop and must land on the slow one.

To find the start: when they meet, move one pointer back to the head and advance both one step at a time; they meet again at the cycle's first node. (If the tail before the cycle has length a and they met b steps into the cycle of length c, then a ≡ c − b mod c, so both reach the start together.)

```python
def cycle_start(head):
    slow = fast = head
    while fast and fast.next:
        slow, fast = slow.next, fast.next.next
        if slow is fast:
            slow = head
            while slow is not fast:
                slow, fast = slow.next, fast.next
            return slow
    return None
```

O(n) time and O(1) space; a set of visited nodes also works in O(n) space.

</details>

### 4. Stacks and queues

#### Implement a queue using two stacks. What's the cost per operation?

<details>
<summary>Answer</summary>

Push new items onto an `inbox` stack. To dequeue, pop from an `outbox` stack; if `outbox` is empty, first move everything from `inbox` to `outbox`, which reverses the order so the oldest item is on top.

```python
class Queue:
    def __init__(self):
        self.inbox, self.outbox = [], []
    def push(self, x):
        self.inbox.append(x)
    def pop(self):
        if not self.outbox:
            while self.inbox:
                self.outbox.append(self.inbox.pop())
        return self.outbox.pop()
```

A single `pop` can be O(n), but each element is moved from inbox to outbox **at most once**, so every operation is **amortized O(1)**. The same two-stack idea appears in functional languages, where immutable queues are built from two lists.

</details>

#### Design a stack that returns its minimum element in O(1).

<details>
<summary>Answer</summary>

Store, next to each element, the minimum of the stack up to and including it. Push, pop and `min` are then all O(1), because the minimum below the top never changes while the top is there.

```python
class MinStack:
    def __init__(self):
        self.items = []                # (value, min so far)
    def push(self, x):
        m = min(x, self.items[-1][1]) if self.items else x
        self.items.append((x, m))
    def pop(self):
        return self.items.pop()[0]
    def min(self):
        return self.items[-1][1]
```

This uses O(n) extra space. A variant keeps a second stack that only records a new value when it's ≤ the current minimum, which saves space when the minimum rarely changes.

</details>

#### When would you use a stack and when a queue? Give real examples.

<details>
<summary>Answer</summary>

Use a **stack** (last in, first out) when the most recent item must be handled first: the call stack, undo/redo, matching brackets and tags, evaluating expressions, backtracking, and depth-first search.

Use a **queue** (first in, first out) when items must be handled in arrival order: breadth-first search, job and print queues, request buffers between a producer and a consumer, rate-limited work, and message queues between services. A **priority queue** generalises the queue to "most important first", and a **deque** supports both ends (sliding window maximum, work-stealing schedulers).

</details>

### 5. Hash tables

#### How does a hash table work, and why is lookup O(1) on average but O(n) in the worst case?

<details>
<summary>Answer</summary>

A hash table keeps an array of buckets. A hash function turns a key into an integer, and `hash mod capacity` selects a bucket. Lookup hashes the key, goes to the bucket and compares the few keys there.

With a good hash function and a bounded **load factor** (entries ÷ buckets, kept below about 0.75 by resizing), each bucket holds O(1) keys on average, so operations are O(1) on average. Resizing doubles the capacity and rehashes everything, an O(n) step that is amortized O(1) per insert.

In the worst case, all keys collide into one bucket, and every lookup scans them all: O(n). That can happen with a bad hash function or with keys chosen by an attacker, which is why languages use randomised hashing (SipHash in Rust and Python strings) and why Java turns long bucket chains into balanced trees.

</details>

#### How are collisions handled?

<details>
<summary>Answer</summary>

Two main strategies:

- **Separate chaining**: each bucket holds a list (or a small tree) of entries. Simple, degrades gracefully at high load, but every entry is a separate allocation and lookups chase pointers. Java's `HashMap` and C#'s `Dictionary` (with arrays of entries and next indices) work this way.
- **Open addressing**: all entries live in the bucket array itself; on a collision, probe other slots in a fixed sequence (linear probing, quadratic probing, double hashing). Better cache behaviour and less memory, but it needs a lower load factor, and deletion needs tombstones or backward shifting. Python's `dict` and Rust's `HashMap` (SwissTable, which probes groups of slots with SIMD) use open addressing.

</details>

#### What makes a good hash key? What goes wrong if you mutate a key after inserting it?

<details>
<summary>Answer</summary>

A key needs an equality test and a hash function that **agree**: if `a == b`, then `hash(a) == hash(b)`. The hash should also spread keys evenly and be fast to compute.

If you change a key's contents after inserting it, its hash changes, so lookups go to a different bucket and the entry becomes unreachable, even though it's still in the table (and an equal new key may be inserted as a duplicate). That's why Python refuses lists as dict keys but accepts tuples, why Java documents that mutable keys break `HashMap`, and why Rust's borrow rules stop you from mutating a key in place. In C# and Java, overriding `Equals`/`equals` without `GetHashCode`/`hashCode` breaks the same rule.

</details>

### 6. Trees and binary search trees

#### Check whether a binary tree is a valid binary search tree.

<details>
<summary>Answer</summary>

Comparing each node only with its children isn't enough: a node deep in the left subtree must also be smaller than the root. Pass down the allowed range:

```python
def is_bst(node, lo=float("-inf"), hi=float("inf")):
    if node is None:
        return True
    if not (lo < node.val < hi):
        return False
    return is_bst(node.left, lo, node.val) and is_bst(node.right, node.val, hi)
```

O(n) time, O(h) stack space for height h. An alternative is an inorder traversal that checks each value is greater than the previous one, since inorder visits a valid BST in sorted order. Ask whether duplicates are allowed and on which side.

</details>

#### Why do balanced trees matter? Name some self-balancing trees and where they're used.

<details>
<summary>Answer</summary>

BST operations cost O(h), the height. Inserting keys in sorted order into a plain BST makes every node the right child of the previous one: a linked list with h = n, so every operation becomes O(n). Self-balancing trees restructure themselves with rotations or splits to keep h = O(log n) for any insertion order.

- **AVL trees** keep subtree heights within 1 of each other: faster lookups, more rotations on writes.
- **Red-black trees** have a looser rule (no path more than twice as long as another): fewer rotations, used by C++ `std::map`, Java `TreeMap`, C# `SortedDictionary` and the Linux scheduler.
- **B-trees and B+ trees** store many keys per node, so the tree is very shallow and each node fits a disk page: database indexes, filesystems, and Rust's `BTreeMap` (for cache efficiency).

</details>

#### Find the lowest common ancestor of two nodes in a binary tree.

<details>
<summary>Answer</summary>

For a general binary tree, recurse: if the current node is one of the targets, return it; otherwise ask both subtrees. If both return something, the current node is where the paths split, so it's the LCA. If only one does, pass that result up.

```python
def lca(root, p, q):
    if root is None or root is p or root is q:
        return root
    left = lca(root.left, p, q)
    right = lca(root.right, p, q)
    if left and right:
        return root
    return left or right
```

O(n) time and O(h) space. In a **BST** it's simpler: walk down from the root; if both values are smaller go left, if both are larger go right, otherwise the current node is the LCA. That's O(h) and can be iterative.

</details>

### 7. Heaps and priority queues

#### How does a binary heap work, and what are the costs of its operations?

<details>
<summary>Answer</summary>

A binary heap is a **complete binary tree** (every level full except possibly the last, filled left to right) with the heap property: each parent is ≤ its children (min-heap). Because it's complete, it's stored in a plain array: the children of index i are 2i + 1 and 2i + 2, and its parent is (i − 1) / 2.

- **Peek** at the minimum: the root, O(1).
- **Push**: append at the end and **sift up** (swap with the parent while smaller): O(log n).
- **Pop**: move the last element to the root and **sift down** (swap with the smaller child while larger): O(log n).
- **Build** from n items: sift down from the last parent to the root, O(n), because most nodes are near the bottom.

Searching for an arbitrary value is O(n): a heap is only partially ordered.

</details>

#### Find the k largest elements of a large array or stream.

<details>
<summary>Answer</summary>

Keep a **min-heap of size k**. For each element, push it; if the heap grows beyond k, pop the smallest. At the end, the heap holds the k largest, and its root is the k-th largest.

```python
import heapq

def k_largest(stream, k):
    heap = []
    for x in stream:
        if len(heap) < k:
            heapq.heappush(heap, x)
        elif x > heap[0]:
            heapq.heapreplace(heap, x)   # pop the smallest, push x
    return sorted(heap, reverse=True)
```

O(n log k) time and O(k) memory, and it works on a stream you can't store. Alternatives: sort (O(n log n), needs all data) or **quickselect** (O(n) average, in place, but needs the whole array and is O(n²) in the worst case).

</details>

#### Merge k sorted lists into one sorted list.

<details>
<summary>Answer</summary>

Put the first element of each list into a min-heap, tagged with which list and position it came from. Repeatedly pop the smallest, append it to the output, and push the next element from the same list.

```python
import heapq

def merge_k(lists):
    heap = [(lst[0], i, 0) for i, lst in enumerate(lists) if lst]
    heapq.heapify(heap)
    out = []
    while heap:
        val, i, j = heapq.heappop(heap)
        out.append(val)
        if j + 1 < len(lists[i]):
            heapq.heappush(heap, (lists[i][j + 1], i, j + 1))
    return out
```

With n total elements, each push and pop is O(log k), so O(n log k) time and O(k) extra space (plus the output). The list index in the tuple breaks ties so values never need to compare items that can't be compared. This is also the merge step of an external sort.

</details>

### 8. Graphs and tries

#### How would you represent a graph, and how do you choose between the options?

<details>
<summary>Answer</summary>

- **Adjacency list**: for each vertex, a list of its neighbours (and weights). O(V + E) space, iterating neighbours is O(degree), checking a specific edge is O(degree). The default, because most real graphs are sparse.
- **Adjacency matrix**: a V × V grid of booleans or weights. O(V²) space, O(1) edge check, O(V) to list neighbours. Good for dense graphs, small V, or algorithms like Floyd–Warshall.
- **Edge list**: just the edges. Good for algorithms that sort or scan edges (Kruskal, Bellman–Ford).

Also say when the graph is implicit: a grid, or states generated on the fly (word ladder, puzzle positions), where you compute neighbours instead of storing them.

</details>

#### What is a trie and when is it better than a hash set of strings?

<details>
<summary>Answer</summary>

A **trie** (prefix tree) stores strings character by character along paths from the root; each node has children keyed by the next character and a flag that marks the end of a word. Inserting or looking up a word of length k is O(k), independent of how many words are stored.

A hash set also looks up a whole word in O(k) (to hash it). A trie wins when you need **prefix** operations: "all words starting with `pre`" (autocomplete), "is this a prefix of any word" (pruning in word search on a board), longest common prefix, or IP routing by longest prefix match. Its costs are memory (a node per character) and pointer chasing; compressed tries (radix trees) merge single-child chains to save space.

</details>

#### How do you detect a cycle in a directed graph? In an undirected graph?

<details>
<summary>Answer</summary>

**Directed**: DFS with three states per vertex: unvisited, *in progress* (on the current DFS path) and done. Reaching an in-progress vertex means you found a back edge, which is a cycle. Alternatively, run **Kahn's topological sort**: if it can't output all vertices, the rest are in a cycle.

```python
def has_cycle(n, adj):
    state = [0] * n                      # 0 unvisited, 1 in progress, 2 done
    def dfs(u):
        state[u] = 1
        for v in adj[u]:
            if state[v] == 1 or (state[v] == 0 and dfs(v)):
                return True
        state[u] = 2
        return False
    return any(state[u] == 0 and dfs(u) for u in range(n))
```

**Undirected**: DFS that ignores the edge back to the vertex's parent; any other visited neighbour means a cycle. Or **union-find**: for each edge, if both ends already have the same root, adding it would close a cycle. Both are O(V + E).

</details>

## Part II — Algorithms

### 9. Sorting

#### Compare merge sort and quicksort. Which would you use, and when?

<details>
<summary>Answer</summary>

Both are divide-and-conquer and O(n log n) on average.

- **Merge sort** splits in half, sorts both halves, then merges. It's always O(n log n), **stable**, and works well on linked lists and for external sorting (data on disk), but needs O(n) extra memory for arrays.
- **Quicksort** partitions around a pivot, then sorts each side. It's in place (O(log n) stack), has excellent cache behaviour and small constants, so it's usually fastest in practice, but it's not stable and degrades to O(n²) with consistently bad pivots (mitigated by random or median-of-three pivots, or introsort's fallback to heapsort).

Choose merge sort (or Timsort) when stability or a guaranteed bound matters, or the data is a linked list or on disk; quicksort variants for in-memory arrays of primitives. Most standard libraries already made this choice for you.

</details>

#### What does it mean for a sort to be stable, and when does it matter?

<details>
<summary>Answer</summary>

A sort is **stable** if elements that compare equal keep their original relative order.

It matters when you sort records by one key and the input order carries meaning. Classic case: sort employees by name, then stably by department; within each department they remain in name order. That's how multi-key sorting by successive passes works (and how radix sort works internally). It also matters in UIs, where rows with equal values shouldn't jump around when the user re-sorts.

Merge sort, insertion sort, Timsort and counting sort are stable; quicksort, heapsort and selection sort are not. Python's `sorted` and Rust's `sort` are stable; Rust's `sort_unstable` and C#'s `Array.Sort` are not.

</details>

#### Can you sort faster than O(n log n)?

<details>
<summary>Answer</summary>

Not with comparisons alone. A comparison sort must distinguish all n! possible orderings, and each comparison has two outcomes, so it needs at least log₂(n!) ≈ n log n comparisons in the worst case.

You can beat it by **not comparing**, when keys have structure:

- **Counting sort**: integers in a small range k, O(n + k).
- **Radix sort**: sort by each digit with a stable counting sort, O(d·(n + b)) for d digits in base b. Good for fixed-width integers or strings.
- **Bucket sort**: uniformly distributed values spread into buckets, O(n) on average.

Mention the cost: extra memory, and they only apply to suitable keys.

</details>

### 10. Binary search

#### Write a binary search. What are the common bugs?

<details>
<summary>Answer</summary>

```python
def binary_search(a, target):
    lo, hi = 0, len(a) - 1            # inclusive range [lo, hi]
    while lo <= hi:
        mid = lo + (hi - lo) // 2
        if a[mid] == target:
            return mid
        if a[mid] < target:
            lo = mid + 1
        else:
            hi = mid - 1
    return -1
```

Common bugs:

- **Mixing range conventions**: `hi = len(a)` (half-open) with `while lo <= hi` (inclusive) reads past the end; `hi = mid` with an inclusive range can loop forever.
- **Infinite loops** when the range doesn't shrink, for example `lo = mid` with `mid` rounded down.
- **Overflow** in `(lo + hi) / 2` with fixed-size integers (a real bug in Java's library for years); use `lo + (hi - lo) / 2`.
- Forgetting that the input must be **sorted** (or at least monotonic for the condition).

</details>

#### Search for a target in a sorted array that has been rotated, such as `[4, 5, 6, 7, 0, 1, 2]`.

<details>
<summary>Answer</summary>

At every step, at least one half of `[lo, hi]` is sorted. Check which, then whether the target lies inside that sorted half; if so search there, otherwise search the other half.

```python
def search_rotated(a, target):
    lo, hi = 0, len(a) - 1
    while lo <= hi:
        mid = (lo + hi) // 2
        if a[mid] == target:
            return mid
        if a[lo] <= a[mid]:                       # left half sorted
            if a[lo] <= target < a[mid]:
                hi = mid - 1
            else:
                lo = mid + 1
        else:                                     # right half sorted
            if a[mid] < target <= a[hi]:
                lo = mid + 1
            else:
                hi = mid - 1
    return -1

print(search_rotated([4, 5, 6, 7, 0, 1, 2], 0))   # 4
```

O(log n) with distinct values. With duplicates (`[1, 1, 1, 0, 1]`) you sometimes can't tell which half is sorted and must shrink by one, so the worst case becomes O(n).

</details>

#### What is "binary search on the answer"? Give an example.

<details>
<summary>Answer</summary>

When a problem asks for the minimum (or maximum) value that satisfies a condition, and the condition is **monotonic** (if x works, every larger x works too), you can binary search over candidate values instead of over an array, checking feasibility at each midpoint.

Example: ship packages in order within D days; find the smallest ship capacity. A capacity is feasible if a greedy pass that fills each day up to the capacity needs ≤ D days. Feasibility is monotonic in capacity, so binary search between `max(weights)` and `sum(weights)`:

```python
def ship_capacity(weights, days):
    def ok(cap):
        need, load = 1, 0
        for w in weights:
            if load + w > cap:
                need, load = need + 1, 0
            load += w
        return need <= days
    lo, hi = max(weights), sum(weights)
    while lo < hi:
        mid = (lo + hi) // 2
        if ok(mid): hi = mid
        else: lo = mid + 1
    return lo

print(ship_capacity([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 5))   # 15
```

O(n log(sum)) in total. Signals in the wording: "minimum largest", "maximum minimum", "smallest speed/capacity/time such that".

</details>

### 11. Recursion and backtracking

#### What is backtracking? Generate all permutations of a list.

<details>
<summary>Answer</summary>

**Backtracking** builds candidate solutions one choice at a time with DFS, and undoes each choice after exploring it ("choose, explore, un-choose"). It abandons a partial candidate as soon as it can't lead to a valid solution, which is what makes it faster than generating everything and filtering.

```python
def permutations(nums):
    out, path, used = [], [], [False] * len(nums)
    def go():
        if len(path) == len(nums):
            out.append(path[:])
            return
        for i, x in enumerate(nums):
            if not used[i]:
                used[i] = True; path.append(x)      # choose
                go()                                 # explore
                path.pop(); used[i] = False         # un-choose
    go()
    return out

print(len(permutations([1, 2, 3])))   # 6
```

There are n! permutations, each copied in O(n), so O(n · n!) time. Backtracking problems are inherently exponential; the interview is about clean state handling and pruning.

</details>

#### What is the risk of deep recursion, and how do you avoid it?

<details>
<summary>Answer</summary>

Each call uses a stack frame, and the stack is small (often 1–8 MB for the main thread, less for others). Recursion as deep as the input (a DFS on a long path, a recursive linked-list traversal, naive recursion on n = 100,000) can overflow it: `RecursionError` in Python (limit about 1,000), `StackOverflowError` in Java, a crash in C, C#, Rust or Swift.

Fixes: rewrite with a loop and an explicit stack (a list on the heap), use an iterative algorithm (BFS instead of DFS, bottom-up DP instead of memoised recursion), or reduce depth (recurse on the smaller half first, as quicksort implementations do). Raising the limit or the thread's stack size is a last resort. Don't count on tail-call optimisation: Python, Java, C# and Rust don't guarantee it.

</details>

#### Solve the N-queens problem. How do you prune?

<details>
<summary>Answer</summary>

Place one queen per row. For each row, try every column that isn't attacked, recurse to the next row, then remove the queen. Track attacked columns and both diagonals in sets so each check is O(1): squares on the same "\\" diagonal share `row - col`, and on the same "/" diagonal share `row + col`.

```python
def n_queens(n):
    cols, d1, d2, count = set(), set(), set(), 0
    def place(r):
        nonlocal count
        if r == n:
            count += 1
            return
        for c in range(n):
            if c in cols or r - c in d1 or r + c in d2:
                continue                       # prune: attacked
            cols.add(c); d1.add(r - c); d2.add(r + c)
            place(r + 1)
            cols.remove(c); d1.remove(r - c); d2.remove(r + c)
    place(0)
    return count

print(n_queens(8))   # 92
```

Placing one queen per row already prunes the n²-choose-n placements down to at most n! orderings, and the attack checks cut most branches early.

</details>

### 12. Graph traversal and shortest paths

#### When do you use BFS and when DFS?

<details>
<summary>Answer</summary>

Both visit every reachable vertex in O(V + E).

- **BFS** (queue) explores in order of distance from the start, so it finds **shortest paths by number of edges**, the minimum number of moves in a puzzle, or the nearest matching node. Its memory is the size of the widest frontier.
- **DFS** (recursion or stack) goes deep first. It's the natural fit for exploring a whole component, cycle detection, topological sort, finding bridges and articulation points, and backtracking. Its memory is the depth of the path, but recursive DFS can overflow on deep graphs.

If the question says "shortest" or "minimum steps" on an unweighted graph, it's BFS. If it says "all paths", "any path", "connected" or "order with dependencies", DFS (or BFS) works and DFS is usually shorter to write.

</details>

#### How does Dijkstra's algorithm work, and why does it fail with negative edges?

<details>
<summary>Answer</summary>

Dijkstra finds shortest paths from one source when all edge weights are **non-negative**. It keeps a tentative distance for each vertex and a min-heap of vertices by distance. It repeatedly pops the closest unfinished vertex, which is now final, and **relaxes** its edges: if going through it gives a neighbour a shorter distance, update that distance and push the neighbour.

With a binary heap it runs in O((V + E) log V).

The correctness argument is that when a vertex is popped, no shorter path to it can exist, because any other path would have to go through a vertex that is already at least as far away, and adding non-negative edges can't make it shorter. A negative edge breaks that: a longer-looking path can become shorter later, after the vertex has been finalised. With negative weights, use **Bellman–Ford** (O(V·E), and it detects negative cycles).

</details>

#### Given courses and their prerequisites, find an order to take them, or report that it's impossible.

<details>
<summary>Answer</summary>

It's a **topological sort** of a directed graph with an edge from each prerequisite to the course that needs it. If the graph has a cycle, no order exists.

Kahn's algorithm: count incoming edges for each course, start with the courses that have none, and repeatedly take one, appending it to the order and decrementing its dependants' counts; any dependant that reaches zero becomes available.

```python
from collections import defaultdict, deque

def course_order(n, prereqs):                 # prereqs: (course, needs)
    adj, indeg = defaultdict(list), [0] * n
    for course, needs in prereqs:
        adj[needs].append(course)
        indeg[course] += 1
    q = deque(c for c in range(n) if indeg[c] == 0)
    order = []
    while q:
        c = q.popleft()
        order.append(c)
        for nxt in adj[c]:
            indeg[nxt] -= 1
            if indeg[nxt] == 0:
                q.append(nxt)
    return order if len(order) == n else []   # [] means a cycle

print(course_order(4, [(1, 0), (2, 0), (3, 1), (3, 2)]))   # [0, 1, 2, 3]
```

O(V + E). Build systems, package managers and spreadsheet recalculation do the same thing.

</details>

### 13. Dynamic programming

#### What is dynamic programming, and how do you recognise a DP problem?

<details>
<summary>Answer</summary>

Dynamic programming solves a problem by combining solutions to subproblems, computing each subproblem **once** and storing it. It applies when a problem has **optimal substructure** (an optimal solution is made of optimal solutions to subproblems) and **overlapping subproblems** (the same subproblems recur, which is what makes plain recursion exponential).

Signals: "count the number of ways", "minimum or maximum cost", "is it possible", "longest or shortest subsequence", and choices where an earlier choice limits later ones, especially when a greedy choice can be shown to fail. The approach: define the state in words, write the recurrence, set base cases, then implement top-down (recursion plus memoisation) or bottom-up (fill a table in dependency order). Complexity is (number of states) × (work per state).

</details>

#### Find the length of the longest common subsequence of two strings.

<details>
<summary>Answer</summary>

Let `dp[i][j]` be the LCS length of the first i characters of `a` and the first j of `b`. If `a[i-1] == b[j-1]`, that character extends the LCS of both shorter prefixes; otherwise drop one character from either string and take the better result.

```python
def lcs(a, b):
    m, n = len(a), len(b)
    dp = [[0] * (n + 1) for _ in range(m + 1)]
    for i in range(1, m + 1):
        for j in range(1, n + 1):
            if a[i - 1] == b[j - 1]:
                dp[i][j] = dp[i - 1][j - 1] + 1
            else:
                dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])
    return dp[m][n]

print(lcs("abcde", "ace"))   # 3
```

O(m·n) time and space; since each row only needs the previous one, space drops to O(min(m, n)). This table is the basis of `diff` tools, and edit distance uses the same shape with a different recurrence.

</details>

#### Top-down memoisation or bottom-up tabulation: which do you prefer?

<details>
<summary>Answer</summary>

They have the same asymptotic complexity; the trade-offs are practical.

- **Top-down** (recursion + cache) is closest to the recurrence, so it's quicker to write correctly, and it only computes the states that are actually reached. Costs: function-call overhead and recursion depth (stack overflow on large inputs).
- **Bottom-up** (iterating over a table) has no recursion limit, is usually faster, and makes space optimisation obvious (keep only the last row or two). Cost: you must work out an order in which every state's dependencies are computed first.

In an interview, a good path is to write the recursion, add memoisation, state the complexity, then convert to bottom-up if asked about stack depth or space.

</details>

### 14. Greedy, two pointers and sliding windows

#### What is a greedy algorithm, and how do you know it's correct?

<details>
<summary>Answer</summary>

A greedy algorithm builds a solution by making the choice that looks best right now and never revisiting it. It's correct only when the problem has the **greedy-choice property**: some optimal solution starts with the greedy choice.

You show that with an **exchange argument**: take any optimal solution that differs from the greedy one, swap in the greedy choice, and show the result is no worse. For interval scheduling, choosing the meeting that ends first leaves the most room for the rest, so swapping it in never reduces the count.

If you can't argue it, test greedy against brute force on small cases. Coin change with coins `[1, 3, 4]` and amount 6 is the standard counterexample: greedy takes 4 + 1 + 1 (three coins), while 3 + 3 uses two.

</details>

#### Find the length of the longest substring without repeating characters.

<details>
<summary>Answer</summary>

Use a **sliding window** `[left, right]` that always has unique characters, and a map from character to its last index. When the new character was already seen inside the window, move `left` just past that earlier occurrence.

```python
def longest_unique(s):
    last, left, best = {}, 0, 0
    for right, ch in enumerate(s):
        if last.get(ch, -1) >= left:
            left = last[ch] + 1
        last[ch] = right
        best = max(best, right - left + 1)
    return best

print(longest_unique("pwwkew"))   # 3 ("wke")
```

O(n) time, because both edges only move forward, and O(min(n, alphabet)) space. Brute force over all substrings would be O(n²) or O(n³).

</details>

#### How do you solve three-sum (all unique triples that sum to zero)?

<details>
<summary>Answer</summary>

Sort the array. For each index i, find pairs in the rest that sum to `-a[i]` with two pointers moving inward. Skip equal neighbours to avoid duplicate triples.

```python
def three_sum(a):
    a.sort()
    out = []
    for i in range(len(a) - 2):
        if i > 0 and a[i] == a[i - 1]:
            continue
        lo, hi = i + 1, len(a) - 1
        while lo < hi:
            s = a[i] + a[lo] + a[hi]
            if s < 0: lo += 1
            elif s > 0: hi -= 1
            else:
                out.append([a[i], a[lo], a[hi]])
                while lo < hi and a[lo] == a[lo + 1]: lo += 1
                lo += 1; hi -= 1
    return out

print(three_sum([-1, 0, 1, 2, -1, -4]))   # [[-1, -1, 2], [-1, 0, 1]]
```

O(n²) time instead of O(n³), O(1) extra space apart from sorting and the output.

</details>

### 15. Bit manipulation and numbers

#### How do you check whether a number is a power of two?

<details>
<summary>Answer</summary>

A power of two has exactly one bit set. Subtracting 1 flips that bit and sets every bit below it, so `n & (n - 1)` clears the lowest set bit; for a power of two the result is zero.

```python
def is_power_of_two(n):
    return n > 0 and n & (n - 1) == 0

print([x for x in range(20) if is_power_of_two(x)])   # [1, 2, 4, 8, 16]
```

The `n > 0` check excludes 0 (and negative numbers in two's complement). The same trick counts set bits by repeatedly clearing the lowest one (Kernighan's method), though languages also have a built-in popcount (`int.bit_count()`, `u32::count_ones`, `BitOperations.PopCount`).

</details>

#### Every number in a list appears twice except one. Find it in O(1) space.

<details>
<summary>Answer</summary>

XOR all the numbers. XOR is commutative and associative, `x ^ x == 0` and `x ^ 0 == x`, so every pair cancels and only the single number remains.

```python
from functools import reduce
from operator import xor

print(reduce(xor, [4, 1, 2, 1, 2]))   # 4
```

O(n) time and O(1) space; a hash set or counter would be O(n) space. Variants: if two numbers appear once, XOR everything to get `a ^ b`, pick any set bit of it (`x & -x`) and split the numbers into two groups by that bit.

</details>

#### What is integer overflow, and how do languages handle it?

<details>
<summary>Answer</summary>

Fixed-width integers hold a limited range: a signed 32-bit integer goes from −2³¹ to 2³¹ − 1. An operation whose true result falls outside the range **overflows**. In two's complement hardware it wraps around, so `INT_MAX + 1` becomes `INT_MIN`.

Languages differ: in **C and C++** signed overflow is undefined behaviour, which the optimiser may exploit. **Java** and **C#** wrap silently by default (C# can trap with `checked`). **Rust** panics in debug builds and wraps in release builds, and offers explicit `checked_add`, `wrapping_add` and `saturating_add`. **Swift** traps on overflow unless you use `&+`. **Python** integers have arbitrary precision and never overflow.

Interview-relevant consequences: the binary search midpoint bug, summing large arrays, multiplying before taking a modulus, and reversing an integer's digits.

</details>

## Part III — Concurrency

### 16. Processes and threads

#### What is the difference between a process and a thread?

<details>
<summary>Answer</summary>

A **process** is an instance of a running program with its own virtual address space, open files and other resources, and at least one thread. Processes are isolated from each other: one can't read another's memory, and a crash in one doesn't corrupt the others.

A **thread** is a unit of execution within a process. Threads of the same process share the address space (heap, globals, open files) but each has its own stack, registers and program counter.

Consequences: threads are cheaper to create and switch between, and sharing data is just sharing memory, which is fast but needs synchronisation to avoid races. Processes are more expensive and communicate through IPC (pipes, sockets, shared memory), but give isolation and fault tolerance; browsers run each site in its own process for that reason.

</details>

#### What is the difference between concurrency and parallelism?

<details>
<summary>Answer</summary>

**Concurrency** is about structure: a program handles several tasks whose lifetimes overlap, making progress on each, for example a server handling many connections. **Parallelism** is about execution: several computations literally run at the same instant on different cores.

A single-core machine can run a concurrent program by interleaving tasks, but not in parallel. A parallel program (splitting a matrix multiplication across eight cores) needs several cores. Async I/O is a common form of concurrency without parallelism: one thread juggles thousands of connections while they wait on the network. Rob Pike's summary: concurrency is dealing with lots of things at once, parallelism is doing lots of things at once.

</details>

#### What happens during a context switch, and why is it expensive?

<details>
<summary>Answer</summary>

When the OS scheduler stops one thread and runs another, it saves the current thread's CPU state (registers, program counter, stack pointer) into its kernel data structure and restores the next thread's state. If the new thread belongs to a different process, it also switches the address space (page tables), which typically invalidates much of the TLB.

The direct cost is roughly microseconds. The indirect cost is often larger: the new thread finds the CPU caches and TLB full of the previous thread's data, so it runs slowly until they warm up. That's why thousands of busy threads perform worse than a small pool, why thread switches are cheaper than process switches, and why async runtimes and green threads (goroutines, Java virtual threads) switch tasks in user space instead of in the kernel.

</details>

### 17. Race conditions and mutexes

#### What is a race condition? Give an example.

<details>
<summary>Answer</summary>

A race condition is a bug where the result depends on the relative timing of threads. The common form is a **non-atomic read-modify-write** on shared data:

```python
balance = 100
def withdraw(amount):
    global balance
    if balance >= amount:        # 1. check
        balance -= amount        # 2. act: another thread may have run in between
```

Two threads withdraw 80 at the same time: both pass the check with balance 100, and the balance ends at −60. This is a **check-then-act** race. Another is the lost update: two threads read `count = 41` and both write 42.

A **data race** is the narrower, memory-level case: two threads access the same memory location concurrently, at least one writes, and nothing orders them. In C, C++ and Rust's `unsafe` that's undefined behaviour; Rust's type system rules it out in safe code. You can have a race condition without a data race (each access is atomic, but the sequence isn't), so atomics alone don't fix logic races.

</details>

#### What is a mutex, and what are the rules for using one correctly?

<details>
<summary>Answer</summary>

A **mutex** (mutual exclusion lock) ensures that only one thread at a time executes a critical section. A thread calls `lock` (blocking if another thread holds it), works on the shared data, then calls `unlock`.

Rules:

1. **Every** access to the protected data, reads included, holds the same mutex. One unprotected read can see a half-updated state.
2. Keep critical sections **short**: don't do I/O or call unknown code while holding a lock.
3. Always unlock, even when an error is thrown: use scoped constructs (`with lock:` in Python, `lock` in C#, `MutexGuard` in Rust, `defer` in Go and Swift).
4. Acquire multiple locks in a **consistent order** to avoid deadlock.
5. Only the owner unlocks a mutex.

Rust ties the data to the lock (`Mutex<T>`), so you can't reach the data without locking, which enforces rule 1 at compile time.

</details>

#### What is a read–write lock, and when does it help?

<details>
<summary>Answer</summary>

A read–write lock allows **many concurrent readers or one writer**. Readers share the lock; a writer needs it exclusively and waits for current readers to finish.

It helps when reads vastly outnumber writes and read critical sections are long enough for the parallelism to matter, such as a configuration table or an in-memory cache read by many request threads. It doesn't help, and can hurt, when critical sections are tiny (it's more expensive than a plain mutex) or writes are frequent. Watch for **writer starvation**: if readers keep arriving, a writer may wait forever, so many implementations block new readers once a writer is waiting. Alternatives for read-heavy data: immutable snapshots swapped atomically (copy-on-write), or read-copy-update (RCU) in kernels.

</details>

### 18. Semaphores and condition variables

#### What is a semaphore, and how does it differ from a mutex?

<details>
<summary>Answer</summary>

A **semaphore** is a counter with two atomic operations: `acquire` (also called wait or P) decrements it, blocking while it's zero, and `release` (signal or V) increments it, waking a waiter. A **counting semaphore** initialised to N lets up to N threads proceed at once; a **binary semaphore** has values 0 and 1.

Differences from a mutex:

- A mutex protects a critical section for **one** thread; a counting semaphore limits access to **N** units of a resource (database connections, concurrent downloads, slots in a buffer).
- A mutex has an **owner**: the thread that locked it must unlock it. A semaphore has no owner; any thread can release it, which makes it usable for **signalling** between threads ("an item is ready").
- Mutexes can support priority inheritance and recursion checks precisely because they know their owner.

</details>

#### Implement a bounded producer–consumer buffer.

<details>
<summary>Answer</summary>

Two counting semaphores track free slots and filled slots, and a mutex protects the buffer itself:

```python
import threading
from collections import deque

class BoundedBuffer:
    def __init__(self, capacity):
        self.items = deque()
        self.lock = threading.Lock()
        self.free = threading.Semaphore(capacity)   # empty slots
        self.full = threading.Semaphore(0)          # filled slots

    def put(self, item):
        self.free.acquire()              # wait for space
        with self.lock:
            self.items.append(item)
        self.full.release()              # signal: one more item

    def get(self):
        self.full.acquire()              # wait for an item
        with self.lock:
            item = self.items.popleft()
        self.free.release()              # signal: one more space
        return item
```

Producers block when the buffer is full, consumers when it's empty, so a fast producer can't exhaust memory (back-pressure). The order matters: acquiring the semaphore **before** the lock avoids deadlock. In real Python code use `queue.Queue(maxsize=n)`, which does exactly this.

</details>

#### What is a condition variable, and why must you wait in a loop?

<details>
<summary>Answer</summary>

A **condition variable** lets a thread sleep until some condition on shared state becomes true. It's always used with a mutex: the waiter holds the mutex, checks the condition, and if it's false calls `wait`, which **atomically releases the mutex and sleeps**, then reacquires the mutex before returning. A thread that changes the state calls `notify` (wake one) or `notify_all`.

```python
cond = threading.Condition()
ready = False

def consumer():
    with cond:
        while not ready:          # not `if`
            cond.wait()
        ...                       # ready is true here, and we hold the lock

def producer():
    global ready
    with cond:
        ready = True
        cond.notify_all()
```

Wait in a `while` loop because: the condition may be false again by the time the woken thread reacquires the mutex (another thread got there first), `notify_all` wakes threads whose condition isn't met, and implementations may have **spurious wakeups**. A mutex plus condition variables is the classic **monitor**.

</details>

### 19. Deadlock, livelock and starvation

#### What is a deadlock, and what conditions cause it?

<details>
<summary>Answer</summary>

A deadlock is a state where a set of threads each waits for a resource held by another in the set, so none can proceed. Example: thread 1 locks A then waits for B; thread 2 locks B then waits for A.

It requires all four **Coffman conditions** at once:

1. **Mutual exclusion**: a resource can be held by only one thread.
2. **Hold and wait**: a thread holds one resource while waiting for another.
3. **No preemption**: resources can't be taken away; they're released voluntarily.
4. **Circular wait**: there's a cycle of threads, each waiting for the next.

Breaking any one prevents deadlock. Deadlocks are hard to reproduce because they depend on timing, so the defence is design (lock ordering), not testing.

</details>

#### How do you prevent or handle deadlocks in practice?

<details>
<summary>Answer</summary>

- **Lock ordering**: give locks a global order and always acquire them in that order, which breaks circular wait. For two accounts in a transfer, lock the one with the lower ID first, whichever direction the money goes.
- **Try-lock with timeout**: if you can't get the second lock, release the first, back off and retry (breaks hold and wait; watch for livelock).
- **Acquire everything at once** or use one coarser lock.
- **Avoid holding locks while calling unknown code**: callbacks or virtual methods may take other locks.
- **Avoid shared locks altogether**: message passing, actors, immutable data, or lock-free structures.
- **Detect and recover**: databases build a wait-for graph, detect cycles and abort one transaction as the victim, which then retries.

Also mention async deadlocks: blocking on a task (`.Result` in C#, `block_on` inside an async runtime) from a thread the task needs to complete.

</details>

#### What are livelock and starvation?

<details>
<summary>Answer</summary>

In a **livelock**, threads aren't blocked; they keep running and changing state in response to each other, but make no progress. Example: two threads each grab lock A, fail to get lock B, politely release A and retry at the same moment, forever, like two people stepping aside in a corridor in the same direction. Randomised back-off fixes it.

**Starvation** is when a thread is ready but never gets the resource because others keep getting it first: low-priority threads under a strict priority scheduler, writers behind a stream of readers in a read–write lock, or an unfair lock that keeps handing itself back to the thread that just released it. Fixes are fairness (FIFO locks, ageing priorities) at some cost in throughput.

A related problem is **priority inversion**: a high-priority thread waits for a lock held by a low-priority thread, which a medium-priority thread keeps preempting. Priority inheritance (the holder temporarily gets the waiter's priority) solves it; it famously caused resets on the Mars Pathfinder lander.

</details>

### 20. Atomics, memory models and async

#### What is an atomic operation, and what is compare-and-swap?

<details>
<summary>Answer</summary>

An **atomic** operation happens indivisibly: other threads see it either not started or complete, never halfway. CPUs provide atomic loads and stores, atomic read-modify-write instructions such as fetch-and-add, and **compare-and-swap (CAS)**: "if the value at this address is still `expected`, replace it with `new`; tell me whether it worked".

CAS is the building block of **lock-free** algorithms: read the current value, compute a new one, CAS it in, and retry if another thread changed it in the meantime.

```text
loop:
    old = counter.load()
    if counter.compare_exchange(old, old + 1): break   # else someone else won; retry
```

Atomics avoid the cost of blocking and can't deadlock, but they only protect a **single** memory word. Updating two related values consistently still needs a lock (or a more complex lock-free design). Lock-free code also has subtle problems such as the **ABA problem** (the value changed from A to B and back to A, so CAS wrongly succeeds), solved with version counters or safe memory reclamation.

</details>

#### What is a memory model, and why can a CPU reorder your instructions?

<details>
<summary>Answer</summary>

Compilers and CPUs reorder memory operations for speed: a store can sit in a store buffer while later loads go ahead, and a compiler can move independent statements. A single thread can't tell, but another thread can observe the writes in a different order from the one in the source.

A **memory model** is the language's contract for what other threads may observe. Data-race-free programs (all shared access synchronised by locks or atomics) behave as if sequentially consistent. With atomics you choose an **ordering**: `SeqCst` (one global order, the safe default), `Acquire`/`Release` (a release store "publishes" all earlier writes to a thread that acquire-loads the same value, which is how a lock or a ready flag works), and `Relaxed` (atomicity only, no ordering, fine for counters).

Classic bug: thread 1 writes `data = 42` then `ready = true`; thread 2 sees `ready == true` but reads stale `data`, because the flag wasn't a release/acquire atomic. Java's `volatile`, C#'s `Volatile`, and C++/Rust `std::atomic`/`Atomic*` exist for this.

</details>

#### Async/await versus threads: when would you use each?

<details>
<summary>Answer</summary>

**Threads** are scheduled preemptively by the OS. Each needs its own stack (often around 1 MB reserved) and kernel resources, and switching costs a kernel context switch. They suit **CPU-bound** work that should run in parallel on several cores, and code that calls blocking APIs.

**Async/await** runs many tasks cooperatively on a few threads. A task runs until it hits `await` on something that isn't ready (a network response, a timer), then yields so the runtime can run another task. Tasks are small state machines, so you can have hundreds of thousands. It suits **I/O-bound** work with many concurrent waits: web servers, clients making many requests, chat systems.

Pitfalls of async: a blocking call or long computation inside a task stalls every task on that thread (offload it to a thread pool), "function colouring" (async spreads up the call chain), and harder debugging. Use a thread pool for CPU work and async for I/O, often both in the same program. Rust (Tokio), C# (`Task`), Swift (structured concurrency), JavaScript and Python (`asyncio`) all follow this model; Go and Java's virtual threads give cheap threads instead.

</details>

## Part IV — Memory, operating systems and networking

### 21. Memory management

#### What's the difference between the stack and the heap?

<details>
<summary>Answer</summary>

The **stack** is a per-thread region used for function calls. Each call pushes a frame with its local variables, arguments and return address, and pops it on return. Allocation is a pointer bump, so it's nearly free, memory is reclaimed automatically and access is cache-friendly. Limits: sizes must be known when the frame is created, data can't outlive the call, and the stack is small (typically 1–8 MB), so deep recursion or huge local arrays overflow it.

The **heap** is a large shared region for data whose size or lifetime isn't known at compile time: growable collections, objects shared between threads or that outlive their creator. Allocation goes through an allocator (slower, can fragment), and something must free it: the programmer, a garbage collector, reference counting or an ownership system.

In many languages the decision is made for you: in Java and Python almost all objects live on the heap; C#, Swift and Rust let value types (structs) live on the stack or inline in other objects.

</details>

#### Compare garbage collection, reference counting and ownership.

<details>
<summary>Answer</summary>

- **Tracing garbage collection** (Java, C#, Go, JavaScript): periodically find every object reachable from roots (stacks, globals) and free the rest. Handles cycles and is easy for the programmer. Costs: pauses (minimised by generational, concurrent and incremental collectors), extra memory headroom, and non-deterministic timing of cleanup, so files and sockets need explicit `close`/`using`/`with`.
- **Reference counting** (Swift ARC, Python, Objective-C, `Rc`/`Arc` in Rust, `shared_ptr` in C++): each object counts references and is freed the moment the count reaches zero. Deterministic and incremental, but every copy of a reference updates a count (atomically if shared between threads), and **cycles leak** unless broken with weak references (Python adds a cycle collector).
- **Ownership** (Rust; RAII in C++): the compiler tracks a single owner and inserts the free when the owner goes out of scope; borrowing rules prevent use-after-free and data races at compile time. No runtime overhead, but the programmer must structure code to satisfy the checker, and shared ownership falls back to reference counting.

</details>

#### How can a program in a garbage-collected language leak memory?

<details>
<summary>Answer</summary>

A garbage collector frees **unreachable** objects; a leak in a GC language is memory that's still reachable but never used again. Common causes:

- **Unbounded caches and collections**: a static map that only grows (keyed by request ID, user session). Use a bounded cache with eviction, or weak references.
- **Listeners and callbacks never removed**: an object subscribed to a long-lived event source stays alive as long as the source does.
- **Closures capturing more than they need**: a lambda stored long-term that captures a large object or `this`.
- **Thread-locals and thread pools**: values in a thread-local on a pooled thread live as long as the thread.
- **Unclosed native resources**: file handles, sockets, native buffers that the GC doesn't track promptly.

To find them, take heap snapshots at two points and compare what grew, then follow the retention path back to a GC root.

</details>

### 22. Operating systems

#### What is virtual memory, and what are its benefits?

<details>
<summary>Answer</summary>

**Virtual memory** gives each process its own private address space. The CPU's memory management unit (MMU) translates virtual addresses to physical ones in fixed-size **pages** (usually 4 KB), using page tables maintained by the OS and cached in the **TLB**.

Benefits:

- **Isolation**: a process can't access another's memory; a bad pointer faults instead of corrupting someone else.
- **Simpler programming**: every process sees a large, contiguous address space regardless of physical fragmentation.
- **Overcommit and paging**: pages are only backed by RAM when touched (demand paging), and rarely used pages can be swapped to disk.
- **Sharing**: the same physical pages (shared libraries, copy-on-write pages after `fork`) can be mapped into many processes.
- **Memory-mapped files**: `mmap` maps a file into memory and lets the OS page it in.

A **page fault** occurs when a page isn't mapped or present; the OS loads it or kills the process (segmentation fault). Too much paging is **thrashing**.

</details>

#### What is a system call, and why is it more expensive than a function call?

<details>
<summary>Answer</summary>

A **system call** is how a user program asks the kernel to do something privileged: read a file, send on a socket, allocate pages, create a process. The program puts arguments in registers and executes a special instruction (`syscall` on x86-64, `svc` on ARM) that switches the CPU into kernel mode at a fixed entry point; the kernel validates the arguments, does the work and returns to user mode.

It costs more than a function call because of the mode switch, saving and restoring state, argument validation, security mitigations (such as page-table isolation) and the cache and TLB disturbance. That's why I/O libraries buffer (one `write` of 64 KB instead of thousands of tiny ones), why `io_uring` batches syscalls, and why some calls (like reading the time) are served from user space through the vDSO.

</details>

#### Name some CPU scheduling algorithms and their trade-offs.

<details>
<summary>Answer</summary>

- **First-come, first-served**: simple, but short jobs stuck behind a long one wait (the convoy effect).
- **Shortest job first** / shortest remaining time: minimises average waiting time, but needs to know job lengths and can starve long jobs.
- **Round robin**: each ready thread runs for a time slice, then goes to the back of the queue. Fair and responsive; a slice too short wastes time on context switches, too long feels like FCFS.
- **Priority scheduling**: highest priority first; risks starvation, fixed by **ageing** (priority rises with waiting time).
- **Multilevel feedback queue**: several queues of different priorities; threads that use their whole slice move down (CPU-bound), threads that block early stay up (interactive). Approximates SJF without knowing lengths; used in classic Unix, Windows and macOS designs.
- **Fair share** (Linux's CFS, replaced by EEVDF in 6.6): track how much CPU each thread has received, weighted by priority, and run the one that is furthest behind.

The trade-offs are throughput, latency (responsiveness), fairness and overhead.

</details>

### 23. TCP, UDP and the transport layer

#### What is the difference between TCP and UDP? When would you choose each?

<details>
<summary>Answer</summary>

**TCP** is connection-oriented and gives a **reliable, ordered byte stream**: it numbers bytes, acknowledges them, retransmits lost segments, reorders out-of-order ones, and applies flow control (don't overwhelm the receiver) and congestion control (don't overwhelm the network). The cost is a handshake before data flows and head-of-line blocking: one lost packet delays everything after it.

**UDP** sends independent **datagrams** with no connection, no ordering, no retransmission and no congestion control. It adds little more than ports and a checksum to IP, so it has minimal latency and overhead.

Choose TCP when every byte must arrive in order: web pages and APIs (HTTP/1.1, HTTP/2), file transfer, email, databases, SSH. Choose UDP when timeliness beats completeness or you want your own reliability: DNS queries, voice and video calls, online games, live streaming, and QUIC, which implements reliable, multiplexed streams on top of UDP for HTTP/3.

</details>

#### Explain the TCP three-way handshake. Why three steps?

<details>
<summary>Answer</summary>

1. The client sends **SYN** with its initial sequence number x.
2. The server replies **SYN-ACK**: its own sequence number y, acknowledging x + 1.
3. The client sends **ACK** acknowledging y + 1. Data can flow (the client may send data with this ACK).

Three steps are the minimum for **both** sides to announce their initial sequence numbers and confirm the other side received them; with two, the server couldn't know the client got its sequence number, and stale duplicate SYNs from old connections could open bogus connections. Random initial sequence numbers make spoofing harder.

The handshake costs one round trip before the request, which is why connections are reused (keep-alive, HTTP/2 multiplexing), and why TLS 1.3 and QUIC cut their own handshakes to one round trip or zero. Closing uses FIN and ACK from each side; the side that closes first waits in TIME_WAIT. A flood of SYNs without the final ACK is a SYN flood attack, mitigated with SYN cookies.

</details>

#### What are flow control and congestion control in TCP?

<details>
<summary>Answer</summary>

**Flow control** protects the **receiver**: each ACK advertises a receive window, how many more bytes the receiver can buffer, and the sender never has more unacknowledged data in flight than that.

**Congestion control** protects the **network**: the sender keeps a congestion window that limits data in flight. It starts small and grows exponentially (**slow start**), then linearly (congestion avoidance); when it detects loss (a timeout or duplicate ACKs) it cuts the window, because loss usually means a router queue overflowed. The classic scheme is additive increase, multiplicative decrease (AIMD), which shares bandwidth fairly; modern algorithms include CUBIC (Linux default) and BBR, which models bandwidth and round-trip time instead of reacting to loss.

The effective sending rate is limited by the smaller of the two windows, which is why a new connection is slow at first and why long-lived connections are faster.

</details>

### 24. HTTP, TLS and the web

#### What happens when you type a URL into a browser and press Enter?

<details>
<summary>Answer</summary>

1. **Parse the URL** into scheme, host, port and path; check HSTS (whether the site must use HTTPS).
2. **DNS resolution**: look up the host's IP address in the browser cache, the OS cache and the configured resolver, which, on a miss, asks a root server, then the TLD server (`.com`), then the domain's authoritative server. Answers are cached for their TTL.
3. **Connect**: open a TCP connection to port 443 with the three-way handshake (or QUIC over UDP for HTTP/3).
4. **TLS handshake**: negotiate a cipher and exchange keys (ECDHE); the server presents its certificate, which the browser verifies against trusted certificate authorities and the host name.
5. **Send the HTTP request**: `GET /path` with headers such as `Host`, cookies, `Accept-Encoding`.
6. **Server side**: the request may hit a CDN, then a load balancer, then an application server that reads from caches and databases and returns a response.
7. **Response**: status code, headers (content type, caching, cookies) and a body, often compressed.
8. **Render**: parse HTML into the DOM, CSS into the CSSOM, run JavaScript, compute layout and paint; each referenced CSS, script and image triggers more requests, reusing the connection.

Pick one step to go deeper on if the interviewer is interested: DNS, TLS, or the server side.

</details>

#### What does it mean that HTTP is stateless, and how do sites keep you logged in?

<details>
<summary>Answer</summary>

**Stateless** means each request is independent: the protocol itself doesn't remember earlier requests from the same client. That makes servers easy to scale (any server can handle any request) and caching straightforward.

State is carried by the client with every request:

- **Session cookies**: after login, the server stores a session record and sends a random session ID in a cookie (`HttpOnly`, `Secure`, `SameSite`). The browser sends it back automatically; the server looks up the session. Needs shared session storage (like Redis) when there are many servers.
- **Tokens** such as JWTs: the server signs a token containing the user's identity and expiry; the client sends it in an `Authorization: Bearer` header, and any server can verify the signature without a lookup. Harder to revoke before expiry, so they're kept short-lived with refresh tokens.

Mention security: cookies need CSRF protection (SameSite, CSRF tokens), and tokens kept in JavaScript-accessible storage are exposed to XSS.

</details>

#### What does TLS provide, and how does the handshake establish trust?

<details>
<summary>Answer</summary>

TLS provides **confidentiality** (encryption), **integrity** (tampering is detected) and **authentication** of the server (and optionally the client).

In a TLS 1.3 handshake, the client sends supported cipher suites and a key share (an ephemeral Diffie–Hellman public value); the server picks a suite, sends its own key share, and both derive the same symmetric session keys without ever sending them. Ephemeral keys give **forward secrecy**: stealing the server's private key later doesn't decrypt recorded traffic. The server also sends its **certificate** and signs the handshake with the matching private key.

The client trusts the certificate if it chains up to a root certificate authority in its trust store, is valid for the requested host name, hasn't expired and isn't revoked. Bulk data is then encrypted with fast symmetric ciphers (AES-GCM, ChaCha20-Poly1305). TLS 1.3 needs one round trip (zero with session resumption, at some replay risk).

</details>

### 25. Databases

#### What do the ACID properties mean?

<details>
<summary>Answer</summary>

ACID describes guarantees of database **transactions**:

- **Atomicity**: all of the transaction's changes happen, or none do. A transfer never debits one account without crediting the other. Implemented with a write-ahead log and rollback.
- **Consistency**: a transaction moves the database from one valid state to another, respecting constraints (foreign keys, uniqueness, checks). This is partly the application's responsibility.
- **Isolation**: concurrent transactions don't see each other's partial work; the result is as if they ran in some order, to the degree the **isolation level** promises.
- **Durability**: once committed, changes survive crashes, because the log was flushed to stable storage.

Many NoSQL systems relax some of these (often isolation across keys, or immediate consistency across replicas) in exchange for scalability and availability, sometimes summarised as BASE.

</details>

#### How does a database index work, and what does it cost?

<details>
<summary>Answer</summary>

An index is a separate data structure that maps column values to the rows that contain them, so the database can find rows without scanning the whole table. Most are **B+ trees**: wide, shallow trees whose leaves are sorted and linked, so an equality lookup or a range query (`WHERE created_at > ...`, `ORDER BY`) takes O(log n) page reads. Hash indexes support only equality.

Costs: every insert, update and delete must also update each index, so writes get slower; indexes use disk and memory; and the planner may ignore an index that isn't selective enough. A **composite index** on (a, b) serves queries on `a` or on `a` and `b`, but not on `b` alone (the leftmost-prefix rule). A **covering index** contains all the columns a query needs, so the table itself isn't touched. Use `EXPLAIN` to check whether a query uses the index you expect.

</details>

#### SQL or NoSQL: how do you choose?

<details>
<summary>Answer</summary>

Choose a **relational (SQL)** database by default when data is structured and related, you need joins, ad hoc queries, constraints and multi-row ACID transactions: users, orders, payments, inventory. PostgreSQL scales a long way with indexes, read replicas and partitioning.

Choose **NoSQL** for a specific reason:

- **Key-value** (Redis, DynamoDB): very fast lookups by key, caching, sessions, counters.
- **Document** (MongoDB): self-contained, variable-shaped records read and written as a whole.
- **Wide-column** (Cassandra, Bigtable): huge write volumes spread across many nodes, such as time series and event logs, with queries designed around the partition key.
- **Graph** (Neo4j): queries that traverse many relationships.

The trade-off is usually flexibility and horizontal scaling against joins, rich queries and strong consistency. Many systems use both: SQL as the source of truth, plus a cache, a search index and a NoSQL store for specific access patterns.

</details>

## Part V — Design

### 26. Object-oriented principles

#### Explain the four pillars of object-oriented programming.

<details>
<summary>Answer</summary>

- **Encapsulation**: bundle data with the methods that operate on it, and hide the internals so the object can keep its invariants. A `BankAccount` exposes `deposit` and `withdraw`, not a public `balance` field anyone can set.
- **Abstraction**: present a simple interface and hide how it works. Callers use `send(message)` without knowing about sockets or retries.
- **Inheritance**: a class reuses and extends another's behaviour (an is-a relationship). Useful, but it couples the subclass tightly to the base class.
- **Polymorphism**: the same call works on objects of different types, each responding in its own way, usually through dynamic dispatch on an interface or virtual method. A list of `Shape`s can be drawn without knowing which shapes they are.

Mention that modern practice favours interfaces (protocols, traits) and composition over deep inheritance hierarchies.

</details>

#### What are the SOLID principles? Give an example of one being violated.

<details>
<summary>Answer</summary>

- **Single responsibility**: a class should have one reason to change.
- **Open/closed**: open for extension, closed for modification: add behaviour by adding code, not editing working code.
- **Liskov substitution**: code that works with a base type must work with any subtype.
- **Interface segregation**: clients shouldn't depend on methods they don't use; prefer small interfaces.
- **Dependency inversion**: high-level code depends on abstractions, not concrete implementations, which are injected.

Violation example (open/closed): a `calculate_shipping(order)` function with an `if carrier == "ups" ... elif carrier == "fedex" ...` chain must be edited, and retested, for every new carrier. Refactor to a `Carrier` interface with a `cost(order)` method and one class per carrier; adding a carrier is then a new class, and the existing code is untouched. The same refactor also makes the code testable with a fake carrier (dependency inversion).

</details>

#### Why is composition often preferred over inheritance?

<details>
<summary>Answer</summary>

Inheritance creates a tight, compile-time coupling: the subclass depends on the base class's implementation details (the "fragile base class" problem), the hierarchy is fixed, and combining behaviours leads to a class explosion (`FlyingSwimmingDuck`, `FlyingDuck`, …) or the multiple-inheritance diamond problem.

**Composition** builds an object from other objects it holds and delegates to: a `Duck` has a `FlyBehaviour` and a `SwimBehaviour`. Behaviours can be mixed, swapped at run time and tested in isolation, and each part has a small interface.

Inheritance still fits a true is-a relationship with a stable base class and shared behaviour (UI framework views, exception hierarchies). Rust and Go have no class inheritance at all; Swift and C# lean on protocols or interfaces with default implementations plus composition.

</details>

### 27. Design patterns

#### Describe the strategy and observer patterns, with an example of each.

<details>
<summary>Answer</summary>

**Strategy** defines a family of interchangeable algorithms behind one interface and lets the caller choose one at run time. Example: a checkout uses a `PricingStrategy` (regular, sale, member discount); the checkout code doesn't change when a new pricing rule is added. In languages with first-class functions, a strategy is often just a function you pass in (`sorted(items, key=...)`).

**Observer** lets an object (the subject) notify any number of dependants (observers) when it changes, without knowing what they are. Example: a stock price feed notifies charts, alerts and a logger; each subscribes and unsubscribes independently. It underlies event systems, UI data binding and reactive frameworks. Pitfalls: observers that are never unsubscribed leak memory, and notification order and reentrancy can surprise you.

</details>

#### What is the singleton pattern, and why is it often considered an anti-pattern?

<details>
<summary>Answer</summary>

A **singleton** guarantees a class has exactly one instance and provides a global access point to it, for things like a configuration object, a logger or a connection pool.

It's criticised because it's **global mutable state** in disguise: any code can reach it, so dependencies are hidden in method bodies instead of visible in constructors; it couples code to one concrete class, which makes **testing** hard (you can't easily substitute a fake, and state leaks between tests); and lazy initialisation needs to be thread-safe (double-checked locking pitfalls).

The usual alternative is **dependency injection**: create one instance at startup and pass it to whatever needs it. You still have one instance, but it's explicit and replaceable. A DI container's "singleton lifetime" gives the same benefit without a global.

</details>

#### What is dependency injection, and why does it help testing?

<details>
<summary>Answer</summary>

**Dependency injection** means an object receives the things it depends on (a database, an HTTP client, a clock) from outside, usually through its constructor, instead of creating or looking them up itself.

```python
class SignupService:
    def __init__(self, users, mailer, clock):      # injected dependencies
        self.users, self.mailer, self.clock = users, mailer, clock

    def sign_up(self, email):
        user = self.users.create(email, created_at=self.clock.now())
        self.mailer.send_welcome(user)
        return user
```

In production you pass real implementations; in tests you pass fakes: an in-memory user store, a mailer that records messages, a clock fixed at a known time. The test is fast, deterministic and needs no network. It also applies dependency inversion: the service depends on what a mailer does, not on a particular email provider. Frameworks (ASP.NET Core, Spring) automate the wiring, but plain constructor parameters are the core idea.

</details>

### 28. System design fundamentals

#### How do you approach a system design interview question?

<details>
<summary>Answer</summary>

Follow a structure and say it out loud:

1. **Clarify requirements** (about 5 minutes): the core features in scope, and non-functional requirements such as number of users, read/write ratio, latency targets, availability and consistency needs.
2. **Estimate** scale: requests per second (average and peak), storage per year, bandwidth. These decide whether one database is enough.
3. **Define the API**: the main endpoints and their inputs and outputs.
4. **Data model**: the main entities, access patterns and database choice.
5. **High-level design**: clients, load balancer, services, cache, database, queues; walk a request through it.
6. **Deep dive** into the hardest part, often chosen by the interviewer: the feed fan-out, generating unique IDs, a hot partition.
7. **Bottlenecks and trade-offs**: single points of failure, what breaks at 10× load, monitoring.

Interviewers judge the reasoning about trade-offs more than the final diagram; there is no single right answer.

</details>

#### What is the difference between vertical and horizontal scaling?

<details>
<summary>Answer</summary>

**Vertical scaling** (scaling up) means a bigger machine: more CPU, RAM, faster disks. It's simple (no code changes, no distributed-systems problems) but has a hard ceiling, gets expensive at the top end, and the machine remains a single point of failure.

**Horizontal scaling** (scaling out) means more machines sharing the load. It's nearly unlimited and adds redundancy, but requires the design to allow it: **stateless** application servers behind a load balancer (sessions in a shared store), and data split across nodes with **replication** (copies for reads and failover) and **sharding** (partitions of the data). It introduces network latency, partial failures, and consistency problems.

A typical path: scale the database vertically and add read replicas and caching first, then shard only when writes or data size demand it.

</details>

#### How does a load balancer work, and what algorithms can it use?

<details>
<summary>Answer</summary>

A load balancer sits in front of a pool of servers, spreads incoming requests across them, health-checks them and stops sending traffic to failed ones. It allows horizontal scaling and rolling deployments.

- **Layer 4** balancers route by IP address and port (TCP/UDP) without looking at content: very fast.
- **Layer 7** balancers understand HTTP: they can route by path or header, terminate TLS, retry, and add cookies for sticky sessions.

Algorithms: **round robin** (rotate; weighted for unequal servers), **least connections** (pick the least busy, good for long or uneven requests), **IP or consistent hashing** (the same client or key goes to the same server, useful for caches; consistent hashing moves only a fraction of keys when servers change), and **power of two choices** (pick two at random and use the less loaded). The load balancer itself must not be a single point of failure: run several, behind DNS or a floating IP.

</details>

### 29. Caching, queues and consistency

#### Where can you cache in a web system, and what are the main caching strategies?

<details>
<summary>Answer</summary>

Caches appear at every layer: the browser (HTTP cache headers), a CDN at the edge, a reverse proxy, an in-memory cache inside the application, a distributed cache (Redis, Memcached), the database's own buffer pool, and the CPU.

Strategies for a cache in front of a database:

- **Cache-aside** (lazy loading): the app reads the cache; on a miss it reads the database and fills the cache. Simple and the most common; the first read is slow and data can be stale until it expires.
- **Read-through**: the cache itself loads missing data from the database.
- **Write-through**: writes go to the cache and the database synchronously; the cache stays fresh, writes are slower.
- **Write-back** (write-behind): writes go to the cache and are flushed later; fast, but data can be lost if the cache fails.

Choose an **eviction policy** (LRU is the default; LFU for skewed popularity), set **TTLs**, and plan for **invalidation** (delete the key on update). Watch for the thundering herd (many misses at once for a hot key), solved with request coalescing or early refresh.

</details>

#### Explain the CAP theorem.

<details>
<summary>Answer</summary>

For a distributed data store, CAP says that when a **network partition** occurs (some nodes can't reach others), the system must choose between:

- **Consistency**: every read returns the most recent write (linearizability), so nodes that can't confirm they're up to date must refuse or wait.
- **Availability**: every request to a non-failing node gets a response, even if it might be stale.

Partition tolerance isn't optional in a real network, so the real choice is C or A **during a partition**. A banking ledger or a lock service (etcd, ZooKeeper) chooses consistency; a shopping cart or social feed often chooses availability and reconciles later (eventual consistency).

**PACELC** extends it: even without a partition, you trade **latency** against consistency, because waiting for replicas to agree takes time. Most systems offer tunable choices, such as quorum reads and writes (R + W > N for strong consistency).

</details>

#### Why use a message queue between services?

<details>
<summary>Answer</summary>

A message queue (RabbitMQ, SQS) or log (Kafka) lets a producer hand off work without waiting for the consumer:

- **Decoupling**: producer and consumer don't need to know each other or be up at the same time.
- **Buffering spikes**: a burst of orders queues up and workers process them at their own pace, instead of overloading a downstream service.
- **Asynchronous work**: the user gets a fast response while slow tasks (emails, video encoding, reports) happen in the background.
- **Scaling**: add more consumers to drain the queue faster.
- **Fan-out**: with publish/subscribe, one event reaches several independent consumers.

Trade-offs: eventual rather than immediate processing, more infrastructure to run, and delivery semantics. Most systems give **at-least-once** delivery, so consumers must be **idempotent** (processing the same message twice has no extra effect, for example by recording processed message IDs). Ordering is usually guaranteed only within a partition or queue, and failing messages need retries with back-off and a dead-letter queue.

</details>

### 30. API design and a worked design question

#### What makes a good REST API?

<details>
<summary>Answer</summary>

- **Resources as nouns, methods as verbs**: `GET /orders/42`, `POST /orders`, `PATCH /orders/42`, `DELETE /orders/42`, not `/getOrder?id=42`.
- **Correct status codes**: 201 with a `Location` header on creation, 400 for invalid input, 401 vs 403, 404, 409 for conflicts, 429 for rate limits, 5xx for server faults; a consistent error body.
- **Idempotency**: GET, PUT and DELETE are idempotent; for POST requests that create things (payments), accept an **idempotency key** so client retries don't duplicate.
- **Pagination** for lists, preferably cursor-based (`?after=abc&limit=50`), which stays correct as data changes, unlike offsets.
- **Versioning** (`/v1/` or a header) and backwards-compatible evolution: add fields, don't rename or remove them.
- **Filtering and sorting** via query parameters; **authentication** (OAuth 2, tokens) and **rate limiting**.

Alternatives to know: GraphQL (clients choose fields; one endpoint) and gRPC (binary, typed contracts, streaming, good between internal services).

</details>

#### Design a URL shortener.

<details>
<summary>Answer</summary>

**Requirements**: create a short code for a long URL; redirect a short URL to the long one; optionally custom aliases, expiry and click counts. Reads dominate (say 100:1). Assume 100 million new links a month.

**Estimates**: 100 M / (30 × 86,400) ≈ 40 writes/s and 4,000 redirects/s on average. Over 5 years, 6 billion links × ~500 bytes ≈ 3 TB. Seven characters of base62 give 62⁷ ≈ 3.5 × 10¹² codes, plenty.

**API**: `POST /links {url} → {code}`; `GET /{code} → 301 or 302 redirect` (302 if you want to count every click; 301 lets browsers cache).

**Code generation**: encode a unique numeric ID in base62. IDs come from a distributed ID generator (ranges handed out to each server, or Snowflake-style IDs), which avoids collisions without checking the database. Hashing the URL and truncating needs collision handling.

**Storage**: a key-value lookup by code, so a NoSQL store (DynamoDB, Cassandra) or a sharded SQL table keyed by code, with replicas.

**Reads**: a cache (Redis) in front, since popular links are very hot; a CDN or edge can serve redirects too.

**Extras**: analytics via a queue of click events processed asynchronously; rate limiting to stop abuse; checking URLs against malware lists. Discuss what happens if the cache fails (the database must handle the load) and how to delete expired links (background job).

</details>

#### How would you design a rate limiter?

<details>
<summary>Answer</summary>

Clarify: limit per user, API key or IP? Global across servers? What happens when the limit is hit (reject with 429 and `Retry-After`, or queue)?

Algorithms:

- **Token bucket**: a bucket of capacity B refills at r tokens per second; each request takes a token or is rejected. Allows bursts up to B with an average rate of r. The most common choice.
- **Leaky bucket**: requests queue and leave at a fixed rate; smooths traffic.
- **Fixed window counter**: count per minute; simple, but allows 2× bursts at window edges.
- **Sliding window log or counter**: accurate, more memory or computation.

```python
import time

class TokenBucket:
    def __init__(self, rate, capacity):
        self.rate, self.capacity = rate, capacity
        self.tokens, self.last = capacity, time.monotonic()

    def allow(self):
        now = time.monotonic()
        self.tokens = min(self.capacity, self.tokens + (now - self.last) * self.rate)
        self.last = now
        if self.tokens >= 1:
            self.tokens -= 1
            return True
        return False
```

Across many servers, keep the counters in a shared store such as Redis and update them atomically (a Lua script or atomic increment with expiry), accepting a little inaccuracy for speed, or use local limits plus periodic synchronisation. Put the limiter at the API gateway, and fail open or closed deliberately if Redis is unavailable.

</details>

## References

- Gayle Laakmann McDowell, *Cracking the Coding Interview*, 6th edition (CareerCup, 2015), and *Beyond Cracking the Coding Interview* (2025).
- Alex Xu, *System Design Interview*, volumes 1 and 2 (ByteByteGo, 2020 and 2022).
- Martin Kleppmann and Chris Riccomini, *Designing Data-Intensive Applications*, 2nd edition (O'Reilly, 2026).
- Remzi and Andrea Arpaci-Dusseau, *Operating Systems: Three Easy Pieces*, ostep.org.
- Maurice Herlihy and Nir Shavit, *The Art of Multiprocessor Programming*, 2nd edition (Morgan Kaufmann, 2020).
- Jeff Dean, "Latency numbers every programmer should know" (widely reproduced; figures approximate).
