# CS Fundamentals from Zero — An Introduction

A first course in the computer science that coding interviews are built on: complexity, data structures, algorithms, concurrency, memory, operating systems, networking and design. Twenty short lessons, for programmers who can already write code in at least one language.

Examples are in **Python** because it reads like pseudocode; a few lessons show C, Go, SQL or another language where the idea is easier to see there. The ideas themselves are language-neutral, and each lesson notes how Rust, C# and Swift (the other subjects in this app) handle them.

## How to use this guide

Each lesson is meant for one sitting of 15–30 minutes:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Type the examples into a scratch file and run them (`python3 scratch.py`). Change them and predict what happens. |
| **Try it** | Small exercises. Solve them on paper first, then in code. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

Interviewers care less about whether you have memorised an algorithm than about whether you can **explain the trade-off**: what it costs in time and memory, and when you would pick something else. Practise saying that part out loud.

> [!TIP]
> Keep the **Cheat Sheet** track open while you work. It has the complexity tables and templates from every lesson on one page.

## Contents

- [Part I — Measuring cost](#part-i-measuring-cost)
  - [01. What a CS interview tests](#lesson-01)
  - [02. Big-O: time and space complexity](#lesson-02)
  - [03. Arrays and strings](#lesson-03)
  - [04. Recursion](#lesson-04)
- [Part II — Core data structures](#part-ii-core-data-structures)
  - [05. Linked lists](#lesson-05)
  - [06. Stacks and queues](#lesson-06)
  - [07. Hash tables](#lesson-07)
  - [08. Trees and binary search trees](#lesson-08)
  - [09. Heaps and priority queues](#lesson-09)
  - [10. Graphs](#lesson-10)
- [Part III — Core algorithms](#part-iii-core-algorithms)
  - [11. Sorting](#lesson-11)
  - [12. Binary search](#lesson-12)
  - [13. Breadth-first and depth-first search](#lesson-13)
  - [14. Two pointers and sliding windows](#lesson-14)
  - [15. Dynamic programming and greedy algorithms](#lesson-15)
- [Part IV — How computers run your code](#part-iv-how-computers-run-your-code)
  - [16. Memory: stack, heap and garbage collection](#lesson-16)
  - [17. Processes, threads and locks](#lesson-17)
  - [18. Networking: from a URL to a web page](#lesson-18)
- [Part V — Designing software](#part-v-designing-software)
  - [19. Object-oriented design and SOLID](#lesson-19)
  - [20. System design basics](#lesson-20)

## Part I — Measuring cost

<a id="lesson-01"></a>
### Lesson 01 — What a CS interview tests

**Goal:** know which topics come up, how a coding round is scored, and a routine for solving a problem you haven't seen before.

#### The topics

Almost every technical interview draws from the same pool:

| Area | Typical questions |
|---|---|
| Complexity | "What's the Big-O of this?", "Can you do better?" |
| Data structures | arrays, linked lists, stacks, queues, hash maps, trees, heaps, graphs, tries |
| Algorithms | sorting, binary search, BFS/DFS, recursion, dynamic programming, greedy, two pointers |
| Concurrency | threads vs processes, race conditions, mutexes, semaphores, deadlock, atomics, async |
| Memory | stack vs heap, garbage collection vs reference counting vs ownership, leaks |
| OS and networking | scheduling, virtual memory, TCP vs UDP, HTTP, "what happens when you type a URL" |
| Design | OOP and SOLID, design patterns, and (mid-level and up) system design |

Junior rounds lean on data structures and algorithms. Senior rounds add concurrency, system design and "tell me about a trade-off you made".

#### How a coding round is scored

Interviewers usually score four things, and only one of them is "got the right answer":

1. **Problem solving**: did you clarify the problem, find an approach and improve it?
2. **Coding**: is the code correct, readable and idiomatic?
3. **Verification**: did you test it with examples and edge cases without being asked?
4. **Communication**: could they follow your thinking the whole time?

A working brute-force solution, explained clearly and then improved, beats a silent jump to a clever answer.

#### A routine for any problem

1. **Restate and clarify.** Input size? Sorted? Duplicates? Negative numbers? Empty input?
2. **Work an example by hand**, including an edge case.
3. **State a brute-force solution and its cost.** "Check every pair: O(n²) time, O(1) space."
4. **Find the bottleneck and improve it.** Usually with a better data structure (a hash map, a heap) or by using a property of the input (it's sorted).
5. **Code it**, talking as you go.
6. **Test it**: walk your example through the code line by line, then the edge cases.
7. **State the final complexity.**

```python
# Problem: does any pair in nums add up to target?

def has_pair_brute(nums, target):          # O(n^2) time, O(1) space
    for i in range(len(nums)):
        for j in range(i + 1, len(nums)):
            if nums[i] + nums[j] == target:
                return True
    return False

def has_pair(nums, target):                # O(n) time, O(n) space
    seen = set()
    for x in nums:
        if target - x in seen:             # the bottleneck was "find the partner"
            return True
        seen.add(x)
    return False

print(has_pair([3, 8, 1, 5], 9))   # True (8 + 1)
```

The improvement traded memory for time, which is the most common trade-off you'll discuss.

#### Try it

1. Write down the clarifying questions you would ask for "remove duplicates from a list".
2. Solve `has_pair` for a **sorted** list in O(n) time and O(1) space. (Hint: one pointer at each end; [lesson 14](#lesson-14) covers it.)

#### Recap

- The same few topics come up everywhere: complexity, data structures, algorithms, concurrency, memory, OS/networking and design.
- You're scored on problem solving, code, testing and communication, not just the answer.
- Clarify, work an example, state brute force, improve, code, test, state complexity.
- The usual improvement is a better data structure or a property of the input.
- Talk the whole time.

<a id="lesson-02"></a>
### Lesson 02 — Big-O: time and space complexity

**Goal:** describe how an algorithm's running time and memory grow with input size, and read the complexity straight off a piece of code.

#### Why count steps instead of seconds

Seconds depend on the machine, the language and what else is running. Instead we count how the number of basic steps grows as the input size *n* grows, and keep only the fastest-growing term. **Big-O** gives an upper bound on that growth: O(n²) means "at most proportional to n² for large n".

| Big-O | Name | Example | n = 1,000,000 |
|---|---|---|---|
| O(1) | constant | array index, hash lookup (average) | 1 step |
| O(log n) | logarithmic | binary search | ~20 steps |
| O(n) | linear | one loop over the input | 10⁶ |
| O(n log n) | linearithmic | good sorting | ~2 × 10⁷ |
| O(n²) | quadratic | two nested loops | 10¹² (too slow) |
| O(2ⁿ) | exponential | all subsets | impossible |
| O(n!) | factorial | all orderings | impossible |

A rule of thumb: a typical machine does about 10⁸ simple steps a second, so an O(n²) algorithm is fine for n = 1,000 and hopeless for n = 1,000,000.

#### Rules for reading code

- **Drop constants and smaller terms.** 3n² + 5n + 2 is O(n²).
- **Sequential blocks add**: a loop over n then a loop over m is O(n + m).
- **Nested loops multiply**: a loop over n inside a loop over n is O(n²).
- **Halving each step is logarithmic**: `while n > 1: n //= 2` runs log₂ n times.
- **Library calls cost something**: `x in some_list` is O(n), `sorted()` is O(n log n), slicing `s[a:b]` copies b − a items.

```python
def f(nums):
    total = 0
    for x in nums:              # n iterations
        total += x              # O(1)
    nums_sorted = sorted(nums)  # O(n log n)
    for x in nums:
        if x in nums_sorted:    # O(n) each, so O(n^2) in total
            total += 1
    return total                # overall: O(n^2), dominated by the last loop
```

#### Space complexity

Space complexity counts the **extra** memory an algorithm uses as n grows: new lists, sets, dictionaries, and the call stack for recursion. `has_pair` from [lesson 1](#lesson-01) used a set of up to n items, so it's O(n) space.

#### Best, worst, average and amortized

- **Worst case** is what interviewers mean by default.
- **Average case** matters when the worst case is rare: quicksort is O(n log n) on average, O(n²) in the worst case.
- **Amortized** cost is the average over a long sequence of operations. Appending to a Python list (a dynamic array) is occasionally O(n) when it grows, but amortized O(1), because each growth multiplies the capacity by a constant factor and so happens rarely. (CPython grows a list by about an eighth each time; Rust's `Vec` and C#'s `List<T>` double. Any constant factor above 1 gives amortized O(1).)

Big-O is an upper bound; **Big-Θ** (theta) is a tight bound and **Big-Ω** (omega) a lower bound. In interviews, "Big-O" is used loosely to mean the tight bound.

#### Try it

1. What's the complexity of a loop `i = 1; while i < n: i *= 3`?
2. A function loops over a list of n strings, each of length up to k, and reverses each. Give time and space.
3. Why is `for x in a: if x in b:` slow when `b` is a list, and what one-line change fixes it?

#### Recap

- Big-O describes growth with input size, keeping the dominant term.
- Sequential code adds, nested loops multiply, halving gives log n.
- Count the hidden cost of library calls and slicing.
- Space complexity counts extra memory, including the recursion stack.
- Amortized O(1) means cheap on average over many operations, though one may be expensive.

<a id="lesson-03"></a>
### Lesson 03 — Arrays and strings

**Goal:** know what an array costs for each operation, why, and the tricks that make array problems fast.

#### How an array is laid out

An **array** stores its elements next to each other in memory. To find element `i`, the computer computes `start + i × element_size`, so indexing is O(1). That contiguous layout is also why arrays are fast to loop over: the CPU loads memory in chunks (cache lines), so neighbours come for free.

A **dynamic array** (Python `list`, Rust `Vec`, C# `List<T>`, Swift `Array`) keeps spare capacity. When it's full, it allocates a bigger block (a constant factor larger: about 1.125× in CPython, 2× for Rust's `Vec` and C#'s `List<T>`) and copies everything over.

| Operation | Cost | Why |
|---|---|---|
| read or write `a[i]` | O(1) | address arithmetic |
| append at the end | amortized O(1) | occasional copy on growth |
| insert or delete at the front or middle | O(n) | everything after it shifts |
| search for a value (unsorted) | O(n) | look at each element |
| search (sorted) | O(log n) | binary search |

#### Strings

A string is an array of characters (or of bytes in an encoding such as UTF-8). In Python, Java and C#, strings are **immutable**: every "change" makes a new string. Building a string in a loop with `s += piece` can therefore cost O(n²) in total; collect the pieces in a list and `"".join(pieces)` once. (Swift's `String` is different: it's a mutable value type, so `s += piece` on a `var` appends in place, amortized O(1), like Rust's `String::push_str`.)

```python
def reverse_words(sentence):
    words = sentence.split()        # O(n)
    return " ".join(reversed(words))  # O(n)

print(reverse_words("the quick brown fox"))   # fox brown quick the
```

In UTF-8, characters take 1–4 bytes, so "the 5th character" isn't a simple index. Rust and Swift make you choose between bytes, code points and user-visible characters; Python indexes by code point.

#### Prefix sums

When you need many range sums, precompute running totals once:

```python
def prefix_sums(a):
    p = [0]
    for x in a:
        p.append(p[-1] + x)
    return p            # p[i] = sum of a[0:i]

a = [3, 1, 4, 1, 5, 9]
p = prefix_sums(a)
print(p[5] - p[2])      # sum of a[2:5] = 4 + 1 + 5 = 10, in O(1)
```

O(n) to build, then O(1) per query instead of O(n).

#### In-place tricks

Many array questions ask for O(1) extra space. The usual tools: swap elements, write with a second index, or reverse a part.

```python
def move_zeros(a):
    write = 0
    for x in a:                 # keep non-zeros in order at the front
        if x != 0:
            a[write] = x
            write += 1
    for i in range(write, len(a)):
        a[i] = 0
    return a

print(move_zeros([0, 1, 0, 3, 12]))   # [1, 3, 12, 0, 0]
```

#### Try it

1. Rotate an array right by k steps in O(n) time and O(1) space. (Hint: three reversals.)
2. Given a string, check if it's a palindrome ignoring non-letters and case.
3. Why is inserting at the front of a Python list slow, and which structure would you use instead? ([lesson 6](#lesson-06) has the answer.)

#### Recap

- Arrays are contiguous: O(1) indexing, fast iteration, O(n) insert or delete in the middle.
- Dynamic arrays grow by copying into a bigger block; append is amortized O(1).
- Strings are often immutable: join pieces once instead of `+=` in a loop.
- Prefix sums turn repeated range sums into O(1) lookups.
- In-place tricks: a write index, swaps and reversals.

<a id="lesson-04"></a>
### Lesson 04 — Recursion

**Goal:** write recursive functions with a correct base case, know what they cost in time and stack space, and recognise when to memoise.

#### The two parts of a recursive function

A **recursive** function solves a problem by calling itself on a smaller version of it. It needs:

1. A **base case** that answers directly, without recursing.
2. A **recursive case** that shrinks the problem and combines the result.

```python
def factorial(n):
    if n <= 1:                  # base case
        return 1
    return n * factorial(n - 1) # recursive case: smaller n

def sum_list(a):
    if not a:
        return 0
    return a[0] + sum_list(a[1:])   # works, but a[1:] copies: O(n^2) total
```

Trust the recursion: assume the call on the smaller input is correct, and only check that you combine it correctly and that the base case is right.

#### The call stack

Each call gets a **stack frame** holding its parameters and local variables. Frames pile up until a base case is reached, then unwind. Recursion depth n costs O(n) stack space, and too deep a recursion overflows the stack (`RecursionError` in Python, whose default limit is about 1,000 frames; a crash in C, Rust or Swift).

```text
factorial(3)
└─ 3 * factorial(2)
       └─ 2 * factorial(1)
              └─ 1          ← base case, then unwind: 2 * 1 = 2, 3 * 2 = 6
```

#### Overlapping subproblems and memoisation

Naive Fibonacci calls itself twice per level, so it does O(2ⁿ) work, recomputing the same values over and over:

```python
from functools import cache

def fib_slow(n):
    return n if n < 2 else fib_slow(n - 1) + fib_slow(n - 2)   # O(2^n)

@cache                       # remembers each result: memoisation
def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)            # O(n)

print(fib(80))   # 23416728348467685, instantly
```

**Memoisation** stores each answer the first time it's computed. It's the first step to dynamic programming ([lesson 15](#lesson-15)).

#### Recursion or a loop?

Any recursion can be rewritten with a loop and an explicit stack. Recursion is clearer for trees, graphs and divide-and-conquer; loops avoid stack overflow and call overhead. Some languages optimise **tail calls** (where the recursive call is the very last action) into loops, but Python, Java, C# and Rust don't guarantee it, so don't rely on it.

#### Try it

1. Write `power(x, n)` that computes xⁿ in O(log n) multiplications. (Hint: x^n = (x^(n/2))².)
2. Write a recursive function that returns all subsets of a list. How many are there for n items?
3. Rewrite `sum_list` so it doesn't copy the list. What's its time and space now?

#### Recap

- Recursion = a base case plus a recursive case on a smaller input.
- Each call uses a stack frame: depth n means O(n) space, and too deep overflows.
- Branching recursion can be exponential; memoisation fixes overlapping subproblems.
- Any recursion can become a loop with an explicit stack.
- Don't rely on tail-call optimisation in mainstream languages.

## Part II — Core data structures

<a id="lesson-05"></a>
### Lesson 05 — Linked lists

**Goal:** build and manipulate a singly linked list, and know when a linked list beats an array (rarely) and why.

#### Nodes and pointers

A **linked list** is a chain of nodes, each holding a value and a pointer to the next node. The list itself only remembers the head.

```python
class Node:
    def __init__(self, val, next=None):
        self.val = val
        self.next = next

head = Node(1, Node(2, Node(3)))   # 1 -> 2 -> 3 -> None

def to_list(node):
    out = []
    while node:
        out.append(node.val)
        node = node.next
    return out
```

| Operation | Linked list | Dynamic array |
|---|---|---|
| access by index | O(n) | O(1) |
| insert/delete at the front | O(1) | O(n) |
| insert/delete after a node you hold | O(1) | O(n) |
| append | O(1) with a tail pointer | amortized O(1) |
| memory per element | value + pointer(s), scattered | value only, contiguous |

A **doubly linked list** adds a `prev` pointer, so you can delete a node you hold in O(1) and walk backwards. An LRU cache combines one with a hash map ([lesson 7](#lesson-07)).

In practice arrays usually win even where linked lists look better on paper, because scattered nodes miss the CPU cache. Linked lists earn their place when you splice nodes you already hold, or in lock-free and kernel code.

#### Reversing a list

The classic question. Walk the list once, turning each pointer around:

```python
def reverse(head):
    prev = None
    while head:
        nxt = head.next      # remember the rest
        head.next = prev     # turn this pointer around
        prev = head          # step forward
        head = nxt
    return prev              # the old tail is the new head

print(to_list(reverse(Node(1, Node(2, Node(3))))))   # [3, 2, 1]
```

O(n) time, O(1) space. Draw the three pointers on paper before you code it.

#### Fast and slow pointers

Two pointers moving at different speeds solve several list problems in one pass:

```python
def middle(head):
    slow = fast = head
    while fast and fast.next:
        slow = slow.next
        fast = fast.next.next
    return slow              # when fast reaches the end, slow is in the middle

def has_cycle(head):
    slow = fast = head
    while fast and fast.next:
        slow, fast = slow.next, fast.next.next
        if slow is fast:     # fast laps slow only if there's a loop
            return True
    return False
```

This is **Floyd's cycle detection**: O(n) time, O(1) space, instead of a set of visited nodes.

#### A dummy head

When the head itself might change (deleting the first node, merging two lists), start with a dummy node in front. Then every real node has a predecessor and there's no special case.

#### Try it

1. Merge two sorted linked lists into one sorted list using a dummy head.
2. Remove the k-th node from the end in one pass. (Hint: move one pointer k steps ahead first.)
3. Why does a linked list have worse cache behaviour than an array with the same elements?

#### Recap

- A linked list is nodes with next pointers; only the head is stored.
- O(1) insert and delete at a node you hold; O(n) to reach index i.
- Reverse with three pointers: prev, current and next.
- Fast and slow pointers find the middle and detect cycles in O(1) space.
- A dummy head removes the special case for the first node.

<a id="lesson-06"></a>
### Lesson 06 — Stacks and queues

**Goal:** use stacks and queues, know which built-in type gives O(1) operations, and spot the problems they solve.

#### Stack: last in, first out

A **stack** supports `push` (add on top), `pop` (remove from the top) and `peek`. Think of a pile of plates. A Python list is a fine stack because both operations happen at the end.

```python
stack = []
stack.append(1); stack.append(2)
print(stack.pop())    # 2: the last one pushed
```

Stacks appear whenever you need to undo or match the most recent thing: function calls (the call stack), undo history, matching brackets, and depth-first search.

```python
def balanced(s):
    pairs = {")": "(", "]": "[", "}": "{"}
    stack = []
    for ch in s:
        if ch in "([{":
            stack.append(ch)
        elif ch in pairs:
            if not stack or stack.pop() != pairs[ch]:
                return False
    return not stack

print(balanced("{[()]}"), balanced("([)]"))   # True False
```

#### Queue: first in, first out

A **queue** supports `enqueue` at the back and `dequeue` at the front, like a line at a shop. Don't use a Python list for it: `list.pop(0)` shifts every element, O(n). Use `collections.deque`, a double-ended queue with O(1) operations at both ends.

```python
from collections import deque

q = deque()
q.append("a"); q.append("b")
print(q.popleft())    # "a": first in, first out
```

Queues appear in breadth-first search, task scheduling, buffering between a producer and a consumer, and message queues between services ([lesson 20](#lesson-20)).

| Language | Stack | Queue / deque |
|---|---|---|
| Python | `list` | `collections.deque` |
| Rust | `Vec` | `VecDeque` |
| C# | `Stack<T>` | `Queue<T>` |
| Swift | `Array` | no built-in deque; use an index into an array or `swift-collections` `Deque` |

#### The monotonic stack

A stack kept in increasing or decreasing order answers "next greater element" questions in O(n):

```python
def next_greater(nums):
    result = [-1] * len(nums)
    stack = []                       # indices waiting for a greater value
    for i, x in enumerate(nums):
        while stack and nums[stack[-1]] < x:
            result[stack.pop()] = x
        stack.append(i)
    return result

print(next_greater([2, 1, 5, 3, 6]))   # [5, 5, 6, 6, -1]
```

Each index is pushed and popped at most once, so the nested `while` is still O(n) overall.

#### Try it

1. Implement a queue using two stacks with amortized O(1) per operation.
2. Implement a stack that also returns its minimum in O(1).
3. For daily temperatures, find how many days until a warmer one, for each day.

#### Recap

- Stack = LIFO: push, pop, peek. Use it for matching, undo, recursion and DFS.
- Queue = FIFO: enqueue at the back, dequeue at the front. Use it for BFS and scheduling.
- Never use `list.pop(0)` as a queue; use a deque.
- A monotonic stack finds the next greater or smaller element in O(n).
- "Each element is pushed and popped once" is how you prove such loops are linear.

<a id="lesson-07"></a>
### Lesson 07 — Hash tables

**Goal:** understand how a hash table gives average O(1) lookups, what can make it slow, and the many problems it turns from O(n²) into O(n).

#### How it works

A **hash table** (Python `dict` and `set`, Rust `HashMap`, C# `Dictionary`, Swift `Dictionary`) stores key–value pairs in an array of buckets. A **hash function** turns the key into a number, and the number modulo the array size picks the bucket.

```text
"apple" --hash--> 9310283 --mod 8--> bucket 3
"pear"  --hash--> 4401217 --mod 8--> bucket 1
```

Two keys can land in the same bucket: a **collision**. Tables handle it by keeping a small list in each bucket (chaining) or by probing for the next free slot (open addressing). When the table gets too full (its **load factor** passes a threshold, typically about 0.75), it doubles in size and rehashes every key: an occasional O(n) step, so inserts are amortized O(1).

| Operation | Average | Worst case |
|---|---|---|
| insert, lookup, delete | O(1) | O(n) when many keys collide |
| iterate | O(n) | O(n) |

Keys must be **hashable** and must not change while in the table: equal keys must have equal hashes. That's why Python won't let you use a list as a dict key, but will use a tuple.

#### Patterns

Counting:

```python
from collections import Counter

def is_anagram(a, b):
    return Counter(a) == Counter(b)     # O(n), versus O(n log n) by sorting

print(is_anagram("listen", "silent"))   # True
```

Grouping by a computed key:

```python
from collections import defaultdict

def group_anagrams(words):
    groups = defaultdict(list)
    for w in words:
        groups["".join(sorted(w))].append(w)
    return list(groups.values())

print(group_anagrams(["eat", "tea", "tan", "ate", "nat"]))
# [['eat', 'tea', 'ate'], ['tan', 'nat']]
```

Remembering what you've seen (the `has_pair` trick from [lesson 1](#lesson-01)) and caching results (memoisation from [lesson 4](#lesson-04)) are hash tables too.

#### Ordered versus unordered

A hash table has no meaningful order of keys (Python dicts remember insertion order, but not sorted order). If you need keys in sorted order, the smallest key, or a range of keys, use a balanced search tree instead ([lesson 8](#lesson-08)): `BTreeMap` in Rust, `SortedDictionary` in C#.

#### Try it

1. Find the length of the longest run of consecutive integers in an unsorted list in O(n). (Hint: a set, and only start counting at numbers whose predecessor isn't in it.)
2. Count how many subarrays sum to k. (Hint: prefix sums from [lesson 3](#lesson-03) plus a dict of counts.)
3. Why can an attacker make a web server slow by sending keys chosen to collide, and how do languages defend against it?

#### Recap

- A hash function maps a key to a bucket; lookup, insert and delete are O(1) on average.
- Collisions are handled by chaining or probing; resizing keeps the load factor low.
- The worst case is O(n), when keys collide.
- Keys must be immutable and hashable, with equal keys hashing equally.
- Use hash tables for counting, grouping, "seen before" and caching; use a tree when you need order.

<a id="lesson-08"></a>
### Lesson 08 — Trees and binary search trees

**Goal:** traverse binary trees in every order, and use the binary search tree property for O(log n) search.

#### Vocabulary

A **tree** is a set of nodes connected without cycles, with one **root**. Each node has children; nodes without children are **leaves**. The **depth** of a node is its distance from the root; the **height** of a tree is the longest root-to-leaf path. In a **binary tree** every node has at most two children, left and right.

```python
class TreeNode:
    def __init__(self, val, left=None, right=None):
        self.val, self.left, self.right = val, left, right

#        4
#      /   \
#     2     6
#    / \   / \
#   1   3 5   7
root = TreeNode(4, TreeNode(2, TreeNode(1), TreeNode(3)),
                   TreeNode(6, TreeNode(5), TreeNode(7)))
```

#### Traversals

Depth-first traversals differ only in when they visit the node itself:

```python
def preorder(n):   # node, left, right: copying a tree
    return [n.val] + preorder(n.left) + preorder(n.right) if n else []

def inorder(n):    # left, node, right: sorted order in a BST
    return inorder(n.left) + [n.val] + inorder(n.right) if n else []

def postorder(n):  # left, right, node: deleting a tree, computing sizes
    return postorder(n.left) + postorder(n.right) + [n.val] if n else []

print(inorder(root))   # [1, 2, 3, 4, 5, 6, 7]
```

**Level-order** traversal visits the tree row by row with a queue; that's breadth-first search ([lesson 13](#lesson-13)).

Most tree questions are a short recursion that asks each subtree for an answer and combines them:

```python
def height(n):
    return 0 if n is None else 1 + max(height(n.left), height(n.right))
```

#### Binary search trees

A **binary search tree** (BST) keeps every key in a node's left subtree smaller than the node, and every key in the right subtree larger. Searching then discards half the tree at each step, like binary search:

```python
def contains(n, key):
    while n:
        if key == n.val:
            return True
        n = n.left if key < n.val else n.right
    return False
```

Search, insert and delete cost O(h), where h is the height. In a **balanced** tree h is O(log n). If you insert sorted keys into a plain BST, it degenerates into a linked list with h = n. **Self-balancing** trees (red-black trees, AVL trees, B-trees) rotate nodes to keep the height logarithmic; they back `TreeMap` in Java, `SortedDictionary` in C#, `BTreeMap` in Rust and the indexes of databases.

#### Try it

1. Check whether a binary tree is a valid BST. (Careful: comparing each node only with its children isn't enough.)
2. Find the lowest common ancestor of two nodes in a BST.
3. Write level-order traversal that returns a list per level.

#### Recap

- Trees have a root, children and leaves; height decides the cost of most operations.
- Preorder, inorder and postorder are DFS orders; level order is BFS.
- Most tree problems: recurse into both subtrees and combine.
- In a BST, inorder traversal is sorted and search is O(h).
- Balanced trees keep h = O(log n); sorted inserts ruin an unbalanced BST.

<a id="lesson-09"></a>
### Lesson 09 — Heaps and priority queues

**Goal:** use a heap to always get the smallest (or largest) item fast, and solve "top k" problems.

#### The heap property

A **binary heap** is a complete binary tree stored in an array, where every parent is smaller than its children (a min-heap) or larger (a max-heap). The root is always the minimum. Because the tree is complete, there are no pointers: the children of index i are at 2i + 1 and 2i + 2.

```text
array: [1, 3, 2, 7, 4, 5]

          1
        /   \
       3     2
      / \   /
     7   4 5
```

| Operation | Cost |
|---|---|
| peek at the min | O(1) |
| push | O(log n): add at the end, then "sift up" |
| pop the min | O(log n): move the last item to the root, then "sift down" |
| build from n items | O(n) |

A **priority queue** is the abstract idea ("give me the most urgent item"); a heap is the usual way to build one.

```python
import heapq

tasks = []
heapq.heappush(tasks, (2, "write tests"))
heapq.heappush(tasks, (1, "fix prod bug"))
heapq.heappush(tasks, (3, "refactor"))
print(heapq.heappop(tasks))   # (1, 'fix prod bug')
```

Python's `heapq` is a min-heap only; for a max-heap, push negated priorities. Rust's `BinaryHeap` is a max-heap; C# has `PriorityQueue<TElement, TPriority>`.

#### Top k

To find the k largest of n items, keep a **min-heap of size k**: its root is the smallest of the current top k, so any new item larger than the root replaces it.

```python
def top_k(nums, k):
    heap = []
    for x in nums:
        heapq.heappush(heap, x)
        if len(heap) > k:
            heapq.heappop(heap)      # drop the smallest
    return sorted(heap, reverse=True)

print(top_k([5, 1, 9, 3, 7, 2], 3))   # [9, 7, 5]
```

O(n log k) time and O(k) space, better than sorting everything (O(n log n)) when k is small, and it works on a stream you can't hold in memory.

#### Other uses

- Merging k sorted lists: keep the head of each list in a heap.
- Dijkstra's shortest paths ([lesson 13](#lesson-13) and the Deep Dive).
- Running median: a max-heap for the lower half and a min-heap for the upper half.
- Schedulers and timers: always run the job with the earliest deadline next.

#### Try it

1. Return the k most frequent words in a list.
2. Merge k sorted lists. What's the complexity with n total items?
3. Why can a heap be built in O(n) rather than O(n log n)? (Most nodes are near the bottom and sift down only a little.)

#### Recap

- A heap keeps the min (or max) at the root; push and pop are O(log n), peek is O(1).
- It's a complete tree stored in an array: children of i at 2i + 1 and 2i + 2.
- Priority queue is the interface; a heap is the implementation.
- Top k largest: a min-heap of size k, O(n log k).
- Heaps power merging, scheduling, running medians and Dijkstra.

<a id="lesson-10"></a>
### Lesson 10 — Graphs

**Goal:** model a problem as a graph, store it efficiently, and recognise the kinds of graph you'll meet.

#### Vocabulary

A **graph** is a set of vertices (nodes) joined by edges. Edges can be **directed** (one-way, like "follows") or **undirected** (two-way, like "is friends with"), and **weighted** (a distance or cost) or not. A **cycle** is a path that returns to its start. A directed graph without cycles is a **DAG** (directed acyclic graph): build dependencies, course prerequisites and spreadsheets are DAGs.

Many problems are graphs in disguise: a grid (each cell connects to its neighbours), word ladders (words one letter apart), a social network, a road map, a dependency tree.

#### Representations

```python
# Edges: 0-1, 0-2, 1-2, 2-3 (undirected)

# Adjacency list: for each vertex, its neighbours
adj = {0: [1, 2], 1: [0, 2], 2: [0, 1, 3], 3: [2]}

# Adjacency matrix: m[u][v] is 1 if there's an edge
m = [[0, 1, 1, 0],
     [1, 0, 1, 0],
     [1, 1, 0, 1],
     [0, 0, 1, 0]]
```

| | Adjacency list | Adjacency matrix |
|---|---|---|
| space | O(V + E) | O(V²) |
| "is u connected to v?" | O(degree of u) | O(1) |
| iterate neighbours | O(degree) | O(V) |
| good for | sparse graphs (most real ones) | dense graphs, small V |

V is the number of vertices and E the number of edges. Real graphs are usually sparse, so adjacency lists are the default.

Building an adjacency list from an edge list is the first step of most graph problems:

```python
from collections import defaultdict

def build(edges, directed=False):
    adj = defaultdict(list)
    for u, v in edges:
        adj[u].append(v)
        if not directed:
            adj[v].append(u)
    return adj
```

#### What you'll do with graphs

| Question | Algorithm | Lesson |
|---|---|---|
| Is there a path? Which nodes are reachable? | BFS or DFS | [13](#lesson-13) |
| Shortest path, unweighted | BFS | [13](#lesson-13) |
| Shortest path, weighted (no negative edges) | Dijkstra with a heap | Deep Dive |
| Order tasks with dependencies | topological sort | Deep Dive |
| Are these in the same group? | union-find or DFS | Deep Dive |
| Cheapest way to connect everything | minimum spanning tree | Deep Dive |

#### Trees are graphs

A tree is a connected graph with no cycles: V vertices and exactly V − 1 edges. A **trie** (prefix tree) is a tree where each edge is a character, used for autocomplete and prefix search: looking up a word of length k costs O(k), whatever the number of words.

#### Try it

1. Count the islands in a grid of `"1"` (land) and `"0"` (water). What are the vertices and edges?
2. Given course prerequisites as pairs, how would you represent them, and what does a cycle mean?
3. Implement a trie with `insert` and `starts_with`.

#### Recap

- A graph is vertices plus edges: directed or not, weighted or not.
- Adjacency lists (O(V + E) space) are the default; matrices suit dense graphs.
- Grids, dependencies and networks are graphs in disguise.
- A DAG has no cycles and can be ordered topologically.
- Trees are connected acyclic graphs; tries are trees keyed by characters.

## Part III — Core algorithms

<a id="lesson-11"></a>
### Lesson 11 — Sorting

**Goal:** know the main sorting algorithms, their costs and properties, and when sorting first makes a problem easy.

#### The algorithms you should know

| Algorithm | Best | Average | Worst | Extra space | Stable? |
|---|---|---|---|---|---|
| insertion sort | O(n) | O(n²) | O(n²) | O(1) | yes |
| merge sort | O(n log n) | O(n log n) | O(n log n) | O(n) | yes |
| quicksort | O(n log n) | O(n log n) | O(n²) | O(log n) | no |
| heapsort | O(n log n) | O(n log n) | O(n log n) | O(1) | no |
| counting / radix sort | O(n + k) | O(n + k) | O(n + k) | O(n + k) | yes |

A sort is **stable** if equal elements keep their original order. That matters when you sort by one key after another (sort by name, then stably by department, and names stay sorted within each department).

No sort that only compares elements can beat O(n log n) in the worst case. Counting and radix sort escape that limit because they don't compare: they use the values as indexes, which only works for small integer ranges.

#### Merge sort: divide and conquer

Split in half, sort each half recursively, merge the two sorted halves:

```python
def merge_sort(a):
    if len(a) <= 1:
        return a
    mid = len(a) // 2
    left, right = merge_sort(a[:mid]), merge_sort(a[mid:])
    out, i, j = [], 0, 0
    while i < len(left) and j < len(right):
        if left[i] <= right[j]:        # <= keeps it stable
            out.append(left[i]); i += 1
        else:
            out.append(right[j]); j += 1
    return out + left[i:] + right[j:]

print(merge_sort([5, 2, 9, 1, 5, 6]))   # [1, 2, 5, 5, 6, 9]
```

There are log n levels of splitting and each level does O(n) merging work: O(n log n) always.

#### Quicksort: partition around a pivot

Pick a pivot, move smaller elements before it and larger ones after it, then sort both sides. It's usually the fastest in practice (in place, cache friendly), but a bad pivot every time (for example, always the first element of already-sorted input) gives O(n²). Random pivots make that astronomically unlikely.

What do real libraries use? Python and Java (for objects) use **Timsort**, a merge sort that exploits already-sorted runs (CPython has used the refined Powersort merge policy since 3.11). C++, Rust (`sort_unstable`) and C# use introsort-style hybrids: quicksort that falls back to heapsort if recursion gets too deep, and insertion sort for tiny ranges.

#### Sorting as a first step

Sorting costs O(n log n), and often makes the rest of the problem O(n):

```python
def merge_intervals(intervals):
    intervals.sort(key=lambda iv: iv[0])     # sort by start
    merged = []
    for start, end in intervals:
        if merged and start <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], end)
        else:
            merged.append([start, end])
    return merged

print(merge_intervals([[1, 3], [8, 10], [2, 6]]))   # [[1, 6], [8, 10]]
```

Duplicates end up adjacent, closest pairs end up neighbours, and binary search becomes possible.

#### Try it

1. Implement quicksort with a random pivot and Lomuto or Hoare partitioning.
2. Sort a list of 0s, 1s and 2s in one pass and O(1) space (the Dutch national flag problem).
3. You must sort 10 GB of numbers with 1 GB of memory. Outline an approach. (Hint: sort chunks, then a k-way merge with a heap.)

#### Recap

- Comparison sorts can't beat O(n log n); merge sort, heapsort and average quicksort reach it.
- Merge sort is stable and predictable but needs O(n) extra space.
- Quicksort is fast in place but O(n²) with bad pivots; randomise.
- Counting and radix sort are linear for small integer keys.
- Sort first when order makes the rest easy: intervals, duplicates, binary search.

<a id="lesson-12"></a>
### Lesson 12 — Binary search

**Goal:** write a binary search that terminates and is correct at the edges, and apply it to problems that don't look like searching.

#### The idea

On a **sorted** array, compare the target with the middle element and throw away the half that can't contain it. Each step halves the range, so it takes O(log n) steps: about 30 for a billion elements.

```python
def binary_search(a, target):
    lo, hi = 0, len(a) - 1           # search in a[lo..hi], inclusive
    while lo <= hi:
        mid = (lo + hi) // 2
        if a[mid] == target:
            return mid
        if a[mid] < target:
            lo = mid + 1
        else:
            hi = mid - 1
    return -1

print(binary_search([1, 3, 5, 7, 9, 11], 7))   # 3
```

Off-by-one bugs are the classic failure. Decide what your range means (inclusive `[lo, hi]` here) and keep every update consistent with it. In languages with fixed-size integers, compute `mid = lo + (hi - lo) // 2` so that `lo + hi` can't overflow.

#### Finding a boundary

The most useful form finds the **first position where a condition becomes true**, for a condition that is false, false, ..., true, true:

```python
def first_true(lo, hi, cond):
    """Smallest x in [lo, hi] with cond(x) True, or hi + 1 if none."""
    while lo <= hi:
        mid = (lo + hi) // 2
        if cond(mid):
            hi = mid - 1     # mid might be the answer; look left
        else:
            lo = mid + 1
    return lo

a = [1, 2, 4, 4, 4, 7]
print(first_true(0, len(a) - 1, lambda i: a[i] >= 4))   # 2: first 4
```

Python's `bisect.bisect_left(a, x)` does exactly this for sorted lists.

#### Binary search on the answer

When the answer is a number and you can check "is x big enough?" quickly, binary search over the possible answers, even if there's no array at all:

```python
import math

def min_speed(piles, hours):
    """Slowest eating speed that finishes all piles within `hours`."""
    def fast_enough(speed):
        return sum(math.ceil(p / speed) for p in piles) <= hours
    return first_true(1, max(piles), fast_enough)

print(min_speed([3, 6, 7, 11], 8))   # 4
```

The check is O(n) and there are O(log max) checks, so O(n log max) in total. Look for this whenever a problem says "minimum value such that…" or "maximum value such that…".

#### Try it

1. Find the first and last positions of a target in a sorted array with duplicates.
2. Search a sorted array that has been rotated (`[4, 5, 6, 7, 0, 1, 2]`) in O(log n).
3. Compute the integer square root of n without `math.sqrt`.

#### Recap

- Binary search halves a sorted range each step: O(log n).
- Fix the meaning of `lo` and `hi` and keep every update consistent with it.
- The boundary form ("first index where the condition is true") is the most reusable.
- Binary search on the answer works when "is x enough?" is monotonic and cheap to check.
- Use `lo + (hi - lo) // 2` where integers can overflow.

<a id="lesson-13"></a>
### Lesson 13 — Breadth-first and depth-first search

**Goal:** traverse graphs and grids with BFS and DFS, and know which one to pick.

#### Breadth-first search

**BFS** explores in rings: first the start, then everything one edge away, then two edges away. It uses a queue. Because it reaches each vertex by the fewest edges first, BFS finds **shortest paths in unweighted graphs**.

```python
from collections import deque

def shortest_path_length(adj, start, goal):
    dist = {start: 0}
    q = deque([start])
    while q:
        u = q.popleft()
        if u == goal:
            return dist[u]
        for v in adj[u]:
            if v not in dist:          # mark when enqueued, not when dequeued
                dist[v] = dist[u] + 1
                q.append(v)
    return -1

adj = {"A": ["B", "C"], "B": ["D"], "C": ["D"], "D": ["E"], "E": []}
print(shortest_path_length(adj, "A", "E"))   # 3
```

#### Depth-first search

**DFS** follows one path as deep as it can, then backtracks. It uses recursion (the call stack) or an explicit stack. It's the natural fit for "explore everything connected", cycle detection, topological ordering and backtracking.

```python
def count_islands(grid):
    rows, cols = len(grid), len(grid[0])
    def sink(r, c):
        if not (0 <= r < rows and 0 <= c < cols) or grid[r][c] != "1":
            return
        grid[r][c] = "0"                    # mark visited
        for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sink(r + dr, c + dc)
    count = 0
    for r in range(rows):
        for c in range(cols):
            if grid[r][c] == "1":
                count += 1
                sink(r, c)
    return count

grid = [list("11000"), list("11000"), list("00100"), list("00011")]
print(count_islands(grid))   # 3
```

Both run in **O(V + E)** time: each vertex is visited once and each edge looked at once (twice if undirected). For a grid of R × C cells that's O(R·C).

#### The visited set

Without a visited set, a graph with a cycle loops forever. Mark a vertex as visited when you first discover it. In a grid you can often mark cells in place, as `sink` does, if you're allowed to modify the input.

#### Which one?

| Use BFS when | Use DFS when |
|---|---|
| you need the shortest path by edge count | you need to explore all paths or all of a component |
| the answer is probably close to the start | you're detecting cycles or ordering a DAG |
| the graph is very deep (recursion would overflow) | the graph is wide (a BFS queue would be huge) |

For weighted shortest paths, BFS isn't enough: use Dijkstra's algorithm, which replaces the queue with a priority queue ([lesson 9](#lesson-09)).

#### Try it

1. Return the shortest path itself, not only its length. (Hint: store each vertex's parent.)
2. Detect a cycle in a directed graph with DFS using three colours: unvisited, in progress, done.
3. Rotting oranges: every minute, rotten oranges rot their fresh neighbours. How many minutes until all are rotten? (Hint: BFS from all rotten oranges at once.)

#### Recap

- BFS uses a queue and explores by distance; it finds unweighted shortest paths.
- DFS uses recursion or a stack and goes deep first; it suits components, cycles and ordering.
- Both are O(V + E); grids are O(rows × cols).
- Always track visited vertices, marking them when first discovered.
- Weighted shortest paths need Dijkstra and a priority queue.

<a id="lesson-14"></a>
### Lesson 14 — Two pointers and sliding windows

**Goal:** replace nested loops over an array with one pass using two indexes.

#### Two pointers from both ends

On a sorted array, a pointer at each end can find a pair with a given sum in O(n) and O(1) space, because each comparison tells you which pointer to move:

```python
def pair_sum_sorted(a, target):
    i, j = 0, len(a) - 1
    while i < j:
        s = a[i] + a[j]
        if s == target:
            return i, j
        if s < target:
            i += 1          # need a bigger sum
        else:
            j -= 1          # need a smaller sum
    return None

print(pair_sum_sorted([1, 2, 4, 7, 11, 15], 15))   # (2, 4): 4 + 11
```

Other uses: reversing in place, checking palindromes, "container with most water", and three-sum (sort, fix one element, two pointers on the rest: O(n²) instead of O(n³)).

#### Fast and slow pointers in an array

Both pointers move forward, one reading and one writing, like `move_zeros` in [lesson 3](#lesson-03):

```python
def dedupe_sorted(a):
    if not a:
        return 0
    write = 1
    for read in range(1, len(a)):
        if a[read] != a[write - 1]:
            a[write] = a[read]
            write += 1
    return write          # a[:write] holds the unique values

a = [1, 1, 2, 3, 3, 3, 4]
n = dedupe_sorted(a); print(a[:n])   # [1, 2, 3, 4]
```

#### Sliding window

A **sliding window** keeps a contiguous range `[left, right]` and moves it along the array, updating a running summary instead of recomputing it. Grow the right edge each step; shrink the left edge while the window breaks a rule.

```python
def longest_unique_substring(s):
    last_seen = {}
    left = best = 0
    for right, ch in enumerate(s):
        if ch in last_seen and last_seen[ch] >= left:
            left = last_seen[ch] + 1      # jump past the repeated character
        last_seen[ch] = right
        best = max(best, right - left + 1)
    return best

print(longest_unique_substring("abcabcbb"))   # 3 ("abc")
```

Each index enters and leaves the window at most once, so the whole thing is O(n). The window pattern fits questions with the words *contiguous*, *substring* or *subarray* together with *longest*, *shortest*, *at most k* or *contains all*.

A fixed-size window is simpler still: add the new element, subtract the one that falls out.

```python
def max_sum_window(a, k):
    s = best = sum(a[:k])
    for i in range(k, len(a)):
        s += a[i] - a[i - k]
        best = max(best, s)
    return best
```

#### Try it

1. Three-sum: find all unique triples that sum to zero.
2. Find the shortest subarray with sum at least k (all numbers positive).
3. Find the smallest window of `s` that contains every character of `t`.

#### Recap

- Two pointers from both ends work on sorted input or symmetric problems.
- A read pointer and a write pointer filter an array in place.
- A sliding window keeps a running summary of a contiguous range.
- Grow on the right; shrink on the left while the window is invalid.
- Each element enters and leaves once, so it's O(n).

<a id="lesson-15"></a>
### Lesson 15 — Dynamic programming and greedy algorithms

**Goal:** recognise problems with optimal substructure, solve them top-down or bottom-up, and know when a greedy choice is enough.

#### When dynamic programming applies

**Dynamic programming** (DP) works when a problem has:

1. **Optimal substructure**: the best answer is built from best answers to smaller subproblems.
2. **Overlapping subproblems**: the same subproblems come up again and again.

Then you compute each subproblem once and store it. You already did this with memoised Fibonacci in [lesson 4](#lesson-04).

#### A recipe

1. **Define the state**: what does `dp[i]` (or `dp[i][j]`) mean, in words?
2. **Write the transition**: how is `dp[i]` computed from smaller states?
3. **Set the base cases.**
4. **Choose an order**: top-down with memoisation, or bottom-up filling a table.
5. **Read off the answer**, then see if you can keep fewer rows to save space.

```python
def climb_stairs(n):
    """Ways to climb n steps taking 1 or 2 at a time."""
    # state: ways[i] = number of ways to reach step i
    # transition: ways[i] = ways[i-1] + ways[i-2]
    a, b = 1, 1               # ways[0], ways[1]
    for _ in range(n - 1):
        a, b = b, a + b       # keep only the last two states: O(1) space
    return b

def coin_change(coins, amount):
    """Fewest coins that make `amount`, or -1."""
    INF = float("inf")
    dp = [0] + [INF] * amount          # dp[x] = fewest coins for x
    for x in range(1, amount + 1):
        for c in coins:
            if c <= x:
                dp[x] = min(dp[x], dp[x - c] + 1)
    return dp[amount] if dp[amount] != INF else -1

print(climb_stairs(5), coin_change([1, 5, 6, 9], 11))   # 8 2
```

Coin change costs O(amount × number of coins). Two-dimensional DPs, such as longest common subsequence or edit distance between two strings, fill a table indexed by a position in each string: O(m × n).

#### Greedy algorithms

A **greedy** algorithm makes the locally best choice at each step and never reconsiders. When it works, it's simpler and faster than DP; but it often doesn't. With coins `[1, 5, 6, 9]` and amount 11, greedy takes 9 + 1 + 1 (three coins), while DP finds 5 + 6 (two).

Greedy is correct when you can argue that the greedy choice is never worse than any other: an **exchange argument**. A classic example is scheduling the most meetings in one room: always pick the meeting that **ends earliest**.

```python
def max_meetings(meetings):
    count, free_at = 0, float("-inf")
    for start, end in sorted(meetings, key=lambda m: m[1]):
        if start >= free_at:
            count += 1
            free_at = end
    return count

print(max_meetings([(1, 4), (3, 5), (0, 6), (5, 7), (8, 9)]))   # 3
```

#### Telling them apart

| Signal | Likely approach |
|---|---|
| "count the ways", "minimum cost", "is it possible", choices that affect later choices | DP |
| sort by one key, then a single pass of obvious choices | greedy (prove it, or find a counterexample) |
| "all combinations", "all permutations", constraints to satisfy | backtracking (DFS over choices) |

#### Try it

1. House robber: maximise the sum of non-adjacent elements.
2. Longest increasing subsequence in O(n²) with DP. (There's also an O(n log n) method with binary search.)
3. Find a set of coin denominations where greedy fails, and prove that greedy works for `[1, 5, 10, 25]` on a few examples.

#### Recap

- DP needs optimal substructure and overlapping subproblems.
- Define the state in words, then the transition, base cases and order.
- Top-down memoisation and bottom-up tables give the same complexity.
- Often only the last row or two are needed, saving space.
- Greedy is right only when an exchange argument holds; test it against DP on small cases.

## Part IV — How computers run your code

<a id="lesson-16"></a>
### Lesson 16 — Memory: stack, heap and garbage collection

**Goal:** explain where values live, how memory is reclaimed in different languages, and what a memory leak is.

#### The stack

Each thread has a **stack**: a region where every function call pushes a frame with its local variables and return address, and pops it on return. Allocation is just moving a pointer, so it's extremely fast, and freeing is automatic. The catch: a frame's size must be known up front, and data dies when the function returns. Stacks are small (often 1–8 MB), which is why deep recursion overflows.

#### The heap

The **heap** is for data whose size is decided at run time or that must outlive the function that created it: growing lists, objects shared between parts of a program. Allocating means asking an allocator for a free block, which is slower, and something has to give the block back.

```text
stack (per thread)                 heap (shared)
┌───────────────┐                  ┌─────────────────────────┐
│ main: users ──┼────────────────► │ list: [ptr, ptr, ptr]   │
├───────────────┤                  │        │                │
│ load: n = 3   │                  │        ▼                │
│       buf ────┼────────────────► │ "alice" "bob" "carol"   │
└───────────────┘                  └─────────────────────────┘
```

#### Who frees heap memory?

| Strategy | Languages | How it works | Trade-off |
|---|---|---|---|
| manual | C, C++ (raw) | you call `free` / `delete` | fast, but use-after-free, double free and leaks are easy |
| tracing garbage collection | Java, C#, Go, Python (partly), JavaScript | a collector periodically finds objects no longer reachable from the roots and frees them | no lifetime bookkeeping, but pauses and extra memory |
| reference counting | Swift (ARC), Python (mainly), Objective-C | each object counts its owners; it's freed when the count hits zero | predictable, but cycles leak unless one reference is weak |
| ownership | Rust, C++ (RAII, smart pointers) | the compiler knows the single owner and inserts the free when it goes out of scope | no runtime cost, but you must satisfy the compiler's rules |

```python
import sys
a = []
b = a                       # two references to one list
print(sys.getrefcount(a))   # 3 on CPython 3.13: a, b and the call's own argument
```

#### Leaks in garbage-collected languages

A **memory leak** is memory that's no longer needed but never freed. Garbage collection frees *unreachable* objects, so a GC'd program still leaks when something keeps a reference: a global cache that only grows, event listeners that are never removed, or a long-lived object capturing a big one in a closure. With reference counting, a **cycle** (A points to B, B points back to A) keeps both counts above zero; Swift breaks it with `weak` or `unowned` references, and Python adds a cycle detector.

#### Try it

1. Why is returning a pointer to a local variable a bug in C, but returning an object fine in Python?
2. Sketch a reference cycle between a parent and child object, and fix it with a weak reference.
3. List three ways a long-running web server in a GC language could leak memory.

#### Recap

- The stack holds call frames: fast, automatic, fixed size, dies with the function.
- The heap holds dynamic and long-lived data and needs a way to be freed.
- Manual, tracing GC, reference counting and ownership trade safety, speed and pauses.
- Reference counting leaks cycles; weak references break them.
- GC languages still leak through references you forgot to drop.

<a id="lesson-17"></a>
### Lesson 17 — Processes, threads and locks

**Goal:** explain processes versus threads, what a race condition is, and how mutexes, semaphores and careful lock ordering prevent bugs and deadlock.

#### Processes and threads

A **process** is a running program with its own memory space, file handles and at least one thread. Processes are isolated: one crashing doesn't corrupt another, and they communicate through pipes, sockets or shared memory set up on purpose.

A **thread** is a path of execution inside a process. Threads of a process share its memory (the heap and globals) but each has its own stack and registers. That makes sharing data cheap and also dangerous.

| | Process | Thread |
|---|---|---|
| memory | separate | shared within the process |
| cost to create and switch | higher | lower |
| a crash affects | that process | the whole process |
| communication | IPC: pipes, sockets, shared memory | shared variables (with synchronisation) |

**Concurrency** is dealing with several tasks that overlap in time; **parallelism** is actually running them at the same instant on several cores. A single core can be concurrent but not parallel.

#### Race conditions

A **race condition** is a bug whose outcome depends on the timing of threads. The classic case is a read-modify-write that isn't **atomic**:

```python
import threading
import time

count = 0
def work():
    global count
    for _ in range(10_000):
        current = count         # 1. read
        time.sleep(0)           # let another thread run here, as the OS may at any moment
        count = current + 1     # 2. write back, overwriting any increment made meanwhile

threads = [threading.Thread(target=work) for _ in range(4)]
for t in threads: t.start()
for t in threads: t.join()
print(count)   # should be 40000; prints far less (often about 10000): updates were lost
```

Two threads read 41, both write 42, and one increment vanishes. The `time.sleep(0)` just makes the bad timing happen every time instead of once in a while. A plain `count += 1` has the same bug: with standard CPython's global interpreter lock it rarely shows up (a tight loop of 100,000 `count += 1` per thread usually prints the right total), but on a free-threaded build (`python3.14t`) or in C, Rust `unsafe`, C# or Swift, updates are lost routinely. Code that only works because of lucky timing is still wrong.

#### Mutexes

A **mutex** (mutual exclusion lock) lets one thread at a time into a **critical section**:

```python
lock = threading.Lock()
def work_safely():
    global count
    for _ in range(10_000):
        with lock:          # acquire; released automatically at the end
            current = count
            time.sleep(0)
            count = current + 1   # now always 40000 in total
```

Every access to the shared data, reads included, must hold the same lock. Keep critical sections short: while one thread holds the lock, the others wait.

#### Semaphores

A **semaphore** is a counter of permits. `acquire` takes one (waiting if none are left) and `release` gives one back. A semaphore with N permits lets up to N threads in at once, for example to limit concurrent database connections or downloads. A binary semaphore (one permit) behaves like a mutex, with one difference: any thread may release a semaphore, but only the owner should unlock a mutex.

```python
pool = threading.Semaphore(3)      # at most 3 downloads at a time
def download(url):
    with pool:
        ...                        # fetch url
```

#### Deadlock

A **deadlock** happens when threads wait for each other forever: thread 1 holds lock A and waits for B, while thread 2 holds B and waits for A. It needs four conditions at once (the Coffman conditions): mutual exclusion, hold and wait, no preemption, and circular wait. Break any one to prevent it. The practical rule is **always acquire locks in the same global order**, which removes circular wait. Timeouts (`lock.acquire(timeout=1)`) let a thread give up and retry.

#### Higher-level tools

Locks are low level. Most code is better off with thread-safe queues (producer–consumer), thread pools, immutable data, message passing between threads or actors, or `async`/`await` for I/O-bound work, which runs many tasks on few threads by switching at `await` points. Each language in this app has its own model: Rust checks thread safety at compile time (`Send`, `Sync`, `Mutex<T>`), C# has `lock`, `Task` and `async`, Swift has actors and structured concurrency.

#### Try it

1. Write a bank `transfer(a, b, amount)` that locks both accounts without deadlocking when two transfers run in opposite directions.
2. Build a producer–consumer pipeline with `queue.Queue` and two threads.
3. When would you use processes instead of threads in Python? (Hint: CPU-bound work and the GIL.)

#### Recap

- Processes have separate memory; threads share their process's memory.
- A race condition is a timing-dependent bug, usually an unprotected read-modify-write.
- A mutex admits one thread to a critical section; a semaphore admits up to N.
- Deadlock needs four conditions; a global lock order prevents it.
- Prefer queues, immutability, message passing and async over hand-rolled locking.

<a id="lesson-18"></a>
### Lesson 18 — Networking: from a URL to a web page

**Goal:** walk through what happens when you type a URL, and explain TCP versus UDP, HTTP and HTTPS.

#### The layers

Networks are built in layers, each using the one below:

| Layer | Job | Examples |
|---|---|---|
| application | what the program says | HTTP, DNS, SMTP, WebSocket |
| transport | process-to-process delivery | TCP, UDP (and QUIC, built on UDP) |
| network | host-to-host routing across networks | IP (IPv4, IPv6) |
| link | one hop on a physical network | Ethernet, Wi-Fi |

#### TCP versus UDP

| | TCP | UDP |
|---|---|---|
| connection | yes: a three-way handshake (SYN, SYN-ACK, ACK) | no |
| delivery | reliable, in order, no duplicates (retransmits lost packets) | best effort: may lose, reorder or duplicate |
| flow and congestion control | yes | no (the application decides) |
| overhead and latency | higher | lower |
| used for | web, email, file transfer, databases | DNS, video calls, games, streaming; QUIC (HTTP/3) builds its own reliability on UDP |

Pick TCP when every byte must arrive in order; pick UDP when late data is useless anyway (a video frame from half a second ago) or when you want to build your own protocol.

#### What happens when you type a URL

1. **Parse** `https://example.com/page`: scheme, host, path.
2. **DNS lookup**: find the IP address for `example.com`, checking the browser, OS and resolver caches, then asking DNS servers from the root down.
3. **Connect**: open a TCP connection to port 443 (three-way handshake). With HTTP/3, QUIC over UDP instead.
4. **TLS handshake**: agree on encryption keys and check the server's certificate, so the connection is private and you know you're talking to the real `example.com`.
5. **HTTP request**: `GET /page` with headers (host, cookies, accepted formats).
6. The server (often behind a load balancer and a CDN) **responds** with a status code, headers and the HTML.
7. The browser **parses and renders** the HTML, fetching CSS, JavaScript and images, often over the same connection.

#### HTTP essentials

```text
GET /api/users/42 HTTP/1.1
Host: example.com
Accept: application/json

HTTP/1.1 200 OK
Content-Type: application/json
Cache-Control: max-age=60

{"id": 42, "name": "Ada"}
```

- **Methods**: GET (read), POST (create or act), PUT (replace), PATCH (modify), DELETE. GET, PUT and DELETE should be **idempotent**: doing them twice has the same effect as once.
- **Status codes**: 2xx success, 3xx redirect, 4xx client error (400 bad request, 401 unauthorized, which really means not authenticated, 403 forbidden, 404 not found, 429 too many requests), 5xx server error.
- HTTP is **stateless**: each request stands alone; cookies and tokens carry the session.
- **HTTPS** is HTTP over TLS. HTTP/2 multiplexes many requests over one connection; HTTP/3 runs over QUIC.

#### Try it

1. Use `curl -v https://example.com` and identify the DNS, TLS and HTTP steps in the output.
2. Why does DNS normally use UDP, and when does it switch to TCP?
3. Explain the difference between 401 and 403 with an example of each.

#### Recap

- Layers: application (HTTP, DNS), transport (TCP, UDP), network (IP), link.
- TCP is reliable and ordered with a handshake; UDP is fast and best effort.
- A URL visit: DNS, TCP (or QUIC), TLS, HTTP request, response, render.
- HTTP is stateless; methods have meanings and status codes have classes.
- HTTPS = HTTP + TLS: encryption plus server identity.

## Part V — Designing software

<a id="lesson-19"></a>
### Lesson 19 — Object-oriented design and SOLID

**Goal:** explain the pillars of object-oriented programming, the SOLID principles, a few design patterns, and why composition is often preferred to inheritance.

#### The four pillars

- **Encapsulation**: keep data and the code that guards it together; hide internals behind a small interface.
- **Abstraction**: expose what something does, not how.
- **Inheritance**: a subclass reuses and extends a base class.
- **Polymorphism**: code written against an interface works with any type that implements it.

```python
from abc import ABC, abstractmethod

class Shape(ABC):
    @abstractmethod
    def area(self) -> float: ...

class Circle(Shape):
    def __init__(self, r): self.r = r
    def area(self): return 3.14159 * self.r ** 2

class Square(Shape):
    def __init__(self, s): self.s = s
    def area(self): return self.s ** 2

print(sum(s.area() for s in [Circle(1), Square(2)]))   # polymorphism: 7.14159
```

#### SOLID

| Principle | Meaning | Smell when broken |
|---|---|---|
| **S**ingle responsibility | a class has one reason to change | a `UserManager` that validates, saves, emails and logs |
| **O**pen/closed | open for extension, closed for modification | a growing `if type == ...` chain |
| **L**iskov substitution | subtypes can stand in for their base type | a `Square` subclass that breaks `Rectangle.set_width` |
| **I**nterface segregation | many small interfaces beat one big one | classes implementing methods with `raise NotImplementedError` |
| **D**ependency inversion | depend on abstractions; inject dependencies | business logic that creates its own database connection |

Dependency inversion is what makes code testable: pass in a `PaymentGateway` interface and tests can pass a fake.

#### Composition over inheritance

Inheritance couples a subclass to every detail of its parent and forms rigid hierarchies. **Composition** builds behaviour from parts you hold as fields: a `Car` *has an* `Engine` rather than *is a* `Vehicle` subclass for every combination of features. Rust has no class inheritance at all (traits and composition), Swift and C# favour protocols or interfaces plus structs, and Go has only composition.

#### Design patterns worth knowing

| Pattern | Problem it solves |
|---|---|
| Strategy | swap an algorithm at run time (pass a function or object) |
| Observer | notify many listeners when something changes |
| Factory | create objects without the caller naming the concrete class |
| Decorator | add behaviour by wrapping an object with the same interface |
| Adapter | make one interface look like another |
| Singleton | exactly one instance (use sparingly: it's global state and hard to test) |
| Builder | construct complex objects step by step |

#### Try it

1. Refactor a function that branches on `shape_type` strings into the `Shape` hierarchy above. Which SOLID principle does that serve?
2. Explain why `Square(Rectangle)` can violate Liskov substitution.
3. Implement the strategy pattern for sorting with different comparison rules, in Python using plain functions.

#### Recap

- Encapsulation, abstraction, inheritance and polymorphism are the OOP pillars.
- SOLID: single responsibility, open/closed, Liskov, interface segregation, dependency inversion.
- Dependency injection makes code testable.
- Prefer composition: has-a over is-a.
- Patterns are named solutions; know the problem each one solves.

<a id="lesson-20"></a>
### Lesson 20 — System design basics

**Goal:** know the building blocks of a scalable web system and a structure for answering a system design question.

#### A structure for the interview

1. **Requirements**: functional (what it does) and non-functional (scale, latency, availability, consistency). Ask numbers: users, requests per second, data size.
2. **Estimates**: back-of-the-envelope traffic and storage.
3. **API**: the main endpoints or operations.
4. **Data model**: entities and which database fits.
5. **High-level design**: boxes and arrows.
6. **Deep dive**: the hardest part (a hot key, the feed, consistency).
7. **Trade-offs and bottlenecks**: what breaks first at 10× the load?

#### Building blocks

```mermaid
flowchart LR
    C[Clients] --> CDN[CDN]
    C --> LB[Load balancer]
    LB --> A1[App server]
    LB --> A2[App server]
    A1 --> Cache[(Cache)]
    A2 --> Cache
    A1 --> DB[(Primary DB)]
    DB --> R[(Read replica)]
    A2 --> Q[[Message queue]]
    Q --> W[Workers]
```

| Block | What it does |
|---|---|
| load balancer | spreads requests over many stateless servers; removes failed ones |
| cache (Redis, Memcached) | keeps hot data in memory; cuts latency and database load |
| CDN | serves static files from servers near the user |
| relational database (SQL) | tables, joins, transactions (ACID), strong consistency |
| NoSQL (key-value, document, wide-column) | flexible schemas, easy horizontal scaling, often weaker consistency |
| read replicas | copies of the database that serve reads |
| sharding | splits data across databases by key so each holds a part |
| message queue (Kafka, RabbitMQ, SQS) | decouples services and absorbs spikes; workers process jobs asynchronously |

#### Scaling ideas

- **Vertical scaling** (a bigger machine) is simple but has a ceiling; **horizontal scaling** (more machines) needs stateless servers and partitioned data.
- An **index** makes reads by a column O(log n) instead of a full table scan, at the cost of slower writes and more storage.
- The **CAP theorem**: when the network partitions, a distributed store must choose between consistency (every read sees the latest write) and availability (every request gets an answer).
- Caches need an eviction policy (LRU is the usual default) and an invalidation strategy; stale data is the price of speed.

#### Numbers worth knowing

| Operation | Approximate time |
|---|---|
| main memory reference | 100 ns |
| read 1 MB sequentially from memory | ~10 µs |
| SSD random read | ~100 µs |
| round trip within a data centre | ~500 µs |
| round trip across a continent | ~50–150 ms |

A day has about 86,400 seconds, so 1 million requests a day is about 12 requests a second on average; peaks are often several times that.

#### Try it

1. Design a URL shortener: estimate storage for 100 million links, define the API, and choose how to generate short codes.
2. Where would you put a cache in a news feed, and what happens when a post is edited?
3. Your database's CPU is at 90 % from reads. List three fixes in order of effort.

#### Recap

- Clarify requirements and numbers before drawing boxes.
- Stateless servers behind a load balancer scale horizontally.
- Caches, CDNs, replicas, sharding and queues are the standard tools.
- Indexes speed reads at the cost of writes; CAP forces a choice during partitions.
- Know rough latencies and turn daily volumes into requests per second.

## References

- Thomas H. Cormen et al., *Introduction to Algorithms*, 4th edition (MIT Press, 2022): the standard algorithms text.
- Steven S. Skiena, *The Algorithm Design Manual*, 3rd edition (Springer, 2020): practical, with a catalogue of problems.
- Remzi and Andrea Arpaci-Dusseau, *Operating Systems: Three Easy Pieces*, free at ostep.org: processes, memory and concurrency.
- James Kurose and Keith Ross, *Computer Networking: A Top-Down Approach*, 9th edition (Pearson, 2025).
- Martin Kleppmann and Chris Riccomini, *Designing Data-Intensive Applications*, 2nd edition (O'Reilly, 2026): databases, replication and distributed systems.
- Erich Gamma et al., *Design Patterns* (Addison-Wesley, 1994).
- Python documentation: `collections`, `heapq`, `bisect`, `threading` and `functools` modules, at docs.python.org.
