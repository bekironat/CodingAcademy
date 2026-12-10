# Unity Deep Dive — Model Answers

Answers to each lecture's questions. Each `##` heading names a lecture by its anchor; each `###` heading repeats the question heading in that lecture. The app shows these behind **Show Answers**.

## lecture-01

### Check your understanding

1. The managed wrapper holds a pointer to the native object (and its instance ID), plus your script's own C# fields for MonoBehaviours. The native object holds the engine state: a Transform's position, rotation and hierarchy links; a Rigidbody's PhysX actor; a Renderer's materials and bounds. Engine properties on the wrapper are calls into native code that read or write that state.
2. `vertices` is a property implemented natively that copies the mesh's entire vertex buffer into a newly allocated managed `Vector3[]` on each access; indexing `[0]` happens after the full copy. Read vertices with `mesh.GetVertices(list)` into a reused `List<Vector3>`, read `vertices` once into a local array, or use the `Mesh.MeshData` API (`Mesh.AcquireReadOnlyMeshData`) to access vertex data directly, also from jobs.
3. `==` on `UnityEngine.Object` is an overloaded operator that checks whether the native object still exists, so it reports a destroyed object as null. `is null` (and `?.`, `??`) are compiled to a raw reference check that can't be overloaded; the managed wrapper object still exists and your variable still references it, so the reference isn't null.

### Discussion question

A cleaner design would keep C# null semantics intact and expose liveness explicitly: an `IsAlive`/`IsValid` property (or `exists`), APIs returning `bool` for lookups (`TryGetComponent` already does), and analyser support that warns when a possibly-destroyed object is used. Destroyed objects could throw a clear `ObjectDestroyedException` on any access. Alternatively, engine objects could be referenced through handle structs (as in ECS's `Entity` or many C++ engines' weak handles) that are checked against a generation counter, making staleness explicit in the type. The trade-off is beginner friendliness: `if (target == null)` "just works" today. Unity has discussed changing this; the CoreCLR migration is a natural moment, but compatibility with millions of existing scripts makes a hard switch costly, so an opt-in mode with analysers is the realistic path.

## lecture-02

### Check your understanding

1. At 200 fps a frame lasts 5 ms, and a fixed step is 20 ms, so on average 0.25 fixed steps run per frame: most frames run none, and one frame in four runs one. Input read in `FixedUpdate` with `WasPressedThisFrame` is missed in about three of four frames where it happened (no fixed step ran that frame), and can be seen twice in slow frames with two steps. Read input in `Update`, store it, and consume it in `FixedUpdate`.
2. The "spiral of death": if a frame takes longer than real time to simulate, the accumulator grows, the next frame needs more fixed steps, which makes it slower still, and the game locks up. Capping the simulated time per frame lets the game run in slow motion during heavy moments and recover, instead of collapsing.
3. The CPU only prepares commands; the GPU executes them, possibly a frame later. If the GPU's work per frame (shading, resolution, overdraw, post-processing) takes longer than the frame budget, the CPU must wait before it can submit more, regardless of how fast scripts are. The Profiler shows main-thread or render-thread time in markers such as `Gfx.WaitForPresentOnGfxThread`, `Gfx.WaitForGPU` or `WaitForTargetFPS`, and the GPU module or a platform GPU profiler shows the GPU time exceeding the budget.

### Discussion question

A fixed tick for the whole simulation (game logic and physics at, say, 60 Hz, with rendering interpolated) gives determinism and reproducibility (replays, lockstep networking, rollback), simpler reasoning (every system sees the same dt), and avoids mismatches between variable-rate gameplay and fixed-rate physics. Costs: input latency can increase by up to a tick unless sampled cleverly, all visuals need interpolation (extra state and a frame of lag), and slow machines must drop ticks or slow down. Unity's split gives responsive per-frame input and animation with physics stability, but creates the jitter and input-sampling pitfalls in this lecture. Fighting games and RTS games usually choose a fixed tick; single-player action games often accept the hybrid.

## lecture-03

### Check your understanding

1. The GUID identifies the asset file across the project (stored in its `.meta` file); the fileID identifies the specific object inside that file (a component in a prefab, a sub-asset such as a mesh inside an FBX). Moving an asset outside the editor without its `.meta` makes Unity treat it as a new asset and generate a new `.meta` with a new GUID, so every reference to the old GUID becomes missing.
2. Plain `[Serializable]` classes are serialized by value, inline in their owner: the serializer always writes their fields and, on load, constructs an instance and fills it, so there's no representation for "null". `[SerializeReference]` serializes the field as a reference to a managed object stored in a separate list with an ID and its concrete type, which allows null, polymorphism, shared references and cycles.
3. `OnAfterDeserialize` can run on a background loading thread and during serialization operations, so it must not call Unity APIs (creating objects, accessing other objects' properties, `Debug.Log` is safe in practice but engine calls in general aren't) and should only rebuild plain C# state from serialized fields. It should also be fast, since it runs often in the editor.

### Discussion question

Organise work so that people rarely edit the same file: split each level into several additive scenes (layout, lighting, gameplay, audio) owned by different disciplines; put most content in prefabs so scene files contain mostly prefab instances with few overrides; keep data in ScriptableObjects and separate files per item rather than one big database; use a bootstrap scene for managers. Process: Force Text serialization, UnityYAMLMerge configured as the merge tool, file locking for binary and contentious assets (Git LFS locks or Perforce/Unity Version Control exclusive checkout), and clear ownership of shared scenes. From the engine, you'd want reliable semantic merging of scenes and prefabs, stable fileIDs, per-object files for large scenes, and better tooling to visualise and resolve conflicts.

## lecture-04

### Check your understanding

1. Those platforms either forbid generating and executing new machine code at runtime (iOS and consoles, for security: memory pages can't be both writable and executable) or have no native JIT available (WebGL runs WebAssembly in the browser). Mono's JIT can't work there, so code must be compiled ahead of time, which IL2CPP does by converting IL to C++ and compiling it with the platform's toolchain.
2. The linker keeps only code reachable through static references from roots; a type created via `Type.GetType("Name")`, `Activator.CreateInstance` or a serializer that discovers members by reflection has no static reference, so it looks unused and is removed. Fixes: mark the type or members with `[Preserve]`, list them in a `link.xml` file, lower the stripping level, or replace reflection with explicit code or source generation.
3. Examples: modern C# features beyond C# 9 (records with primary constructors in classes, `required` members, generic math with `static abstract` interface members, collection expressions) and modern .NET APIs (`PriorityQueue<T,P>`, `FrozenDictionary`, `System.Text.Json` source generation, many `Span`-based APIs, `Random.Shared`). Unity's Mono/IL2CPP runtime supports only C# 9 and the .NET Standard 2.1 API surface; moving to CoreCLR brings the modern runtime and class libraries, so newer C# versions and APIs become available, along with the modern JIT and GC.

### Discussion question

IL2CPP remains necessary for platforms that forbid JIT, and it's battle-tested on every console and mobile platform, with platform toolchains doing the final optimisation. CoreCLR's own Native AOT could eventually serve those platforms, with the benefit of one runtime implementation and full modern .NET compatibility, but Unity would need ports to every console, WebAssembly support, integration with its engine bindings and build pipeline, and parity in startup, size and performance. Weighing factors: maintenance cost of two runtimes, platform holder requirements, debugging and profiling tooling, build times (a big IL2CPP pain point), risk to shipped games, and how quickly .NET's AOT matures on those targets. A plausible path: CoreCLR on desktop and editor first, IL2CPP for AOT platforms during the transition, and re-evaluate once Native AOT covers them.

## lecture-05

### Check your understanding

1. A non-generational collector examines all live managed objects on every collection, so the cost of each GC is proportional to the whole heap, not just to the recent garbage. Per-frame allocations trigger collections regularly, and each one pays the full-heap cost, producing hitches. CoreCLR's generational GC collects young objects separately and cheaply, so short-lived per-frame garbage costs much less.
2. Examples: native engine objects and assets (textures, meshes, audio clips, materials), released by destroying runtime-created ones, unloading scenes, `Resources.UnloadUnusedAssets` or `Addressables.Release`; native containers (`NativeArray`, `NativeList`), released with `Dispose()`; GPU resources such as `RenderTexture`s and graphics buffers, released with `Release()`/`Dispose()` or `Destroy`; also native plugin memory, freed by the plugin's API.
3. Because something still references it: a field, a static collection, a closure or event subscription holding an object that references the texture (or a material using it), or a stale managed wrapper kept in a list. `UnloadUnusedAssets` only frees assets that no loaded object or managed reference can reach. Addressables-loaded assets also stay until their handles are released.

### Discussion question

Keep: object pooling for frequently spawned objects (also saves `Instantiate` cost), avoiding allocations in tight inner loops and per-entity hot paths, caching components and yield instructions, non-allocating physics queries, and avoiding large temporary buffers (which would land in the large object heap). Relax: occasional small allocations in non-hot code (UI events, occasional LINQ in setup code), strict bans on string formatting in infrequent paths, and contortions that hurt readability for a few bytes. Decide with data: track "GC Allocated In Frame" and GC pause time with `ProfilerRecorder` in playtests on target hardware, set budgets (bytes per frame, max GC pause), and relax rules only where measurements show the new runtime handles it, keeping zero-allocation discipline on platforms that stay on IL2CPP/Boehm during the transition.

## lecture-06

### Check your understanding

1. Everything up to the first `yield return` runs synchronously inside `StartCoroutine`, before it returns. A running coroutine stops when you call `StopCoroutine`/`StopAllCoroutines`, when the MonoBehaviour that started it is destroyed, or when its GameObject is deactivated; disabling only the component doesn't stop it. It also ends normally when the iterator finishes or hits `yield break`.
2. `Awaitable` objects are pooled: when an await completes and `GetResult` is called, the instance is returned to the pool and may be reused for a different operation, so awaiting it again would observe someone else's operation or an invalid state. A `Task` is an immutable record of one operation's outcome that stays valid forever, so any number of awaiters can observe it (at the cost of an allocation per task).
3. Unity installs a `UnitySynchronizationContext` on the main thread; the `await` captures it, and when the delay completes on a thread-pool timer, the continuation is posted back and executed on the main thread during the frame. `Awaitable` is usually better because it doesn't allocate per await (pooled), integrates with player-loop phases (next frame, fixed update, end of frame), supports explicit thread switching, and has cancellation designed around object lifetime (`destroyCancellationToken`); `Task` keeps running after play mode stops in the editor unless cancelled.

### Discussion question

Guidelines for a new project: use `async Awaitable` for multi-step gameplay sequences and anything that returns a value or needs error handling, always with `destroyCancellationToken`; avoid `async void` except in Unity event methods that immediately call an `Awaitable` method inside try/catch; use `Task` only at boundaries with .NET libraries (HTTP, file I/O) and convert at the edge; use jobs for data-parallel work; keep coroutines only for simple fire-and-forget visual sequences or where an existing system expects them. For an existing coroutine codebase, don't rewrite for its own sake: adopt async for new features, convert coroutines when you touch them for other reasons (especially those that need results or error handling), and wrap legacy coroutines with small adapters so new async code can await them.

## lecture-07

### Check your understanding

1. Within one fixed step: scripts' `FixedUpdate` runs first (and `Awaitable.FixedUpdateAsync` continuations), then transforms are synced, the physics simulation advances by `fixedDeltaTime`, poses are written back, and then the collision and trigger callbacks (`OnCollisionEnter`, `OnTriggerStay`, ...) are dispatched. Coroutines waiting on `WaitForFixedUpdate` resume after that.
2. Interpolate renders the Rigidbody's Transform at a blend between its previous and current simulated poses, weighted by how far the accumulator is into the next fixed step. It costs one step of visual latency (about 20 ms at the default rate) and a small amount of CPU per interpolated body, and the Transform no longer equals the physics pose (`rb.position`) at render time.
3. PhysX results depend on floating-point arithmetic, which can differ between CPU architectures, compilers, instruction sets (SSE vs AVX vs Neon) and optimisation settings, and on the order in which bodies and contacts are processed, which depends on creation order and internal data structures. Unity doesn't guarantee cross-machine bit-identical results, and tiny differences grow chaotically over time, so two players' simulations diverge.

### Discussion question

**Server-authoritative physics with client prediction**: the server simulates, clients predict their own inputs (and possibly nearby objects) and reconcile; robust against cheating and doesn't need determinism, but correcting mispredicted physics objects (the ball) can cause visible snapping, and predicting interactions between players is hard. Rocket League is the famous example of making it work with a custom deterministic-enough setup and careful rollback. **Deterministic lockstep**: all clients run the same deterministic simulation from shared inputs; minimal bandwidth and perfect consistency, but requires a deterministic engine (Unity Physics/DOTS on one architecture, or a fixed-point engine), waits on the slowest player unless combined with rollback, and is vulnerable to desyncs from any nondeterminism. **Client authority with validation**: responsive and simple, but trust-based and inconsistent under latency. For a competitive game with a physics ball and cars, server authority with prediction and rollback for the local player and ball, or rollback with a deterministic physics engine, are the defensible choices; client authority isn't.

## lecture-08

### Check your understanding

1. Jobs run on worker threads in parallel with the main thread, and managed references would let them reach objects the GC moves or collects, the main thread mutates, or Unity's main-thread-only APIs control. Unmanaged data in native containers can be tracked by the safety system for races, isn't touched by the GC, and is what Burst can compile. So jobs are restricted to blittable fields and native containers.
2. It forbids two jobs from writing the same container (or one writing while another reads) unless one depends on the other, forbids the main thread from accessing a container while a scheduled job uses it, and restricts parallel jobs to writing only their own index. It also detects undisposed containers and use after dispose. The checks rely on per-container safety handles and add overhead to every access, so they're compiled only in the editor (and optionally development builds), leaving release code fast.
3. Scheduling early and completing late gives worker threads time to run while the main thread does other work, so the work happens in parallel and the main thread rarely waits. Calling `Complete()` immediately after `Schedule()` makes the main thread block until the job finishes: you pay scheduling overhead and get parallelism only within the job itself (and sometimes the main thread helps execute it), but no overlap with other main-thread work.

### Discussion question

Use jobs for data-parallel, numerically heavy work over many similar items: crowd and flocking movement, projectile updates, visibility and distance checks, procedural generation, mesh deformation, pathfinding batches (with batch raycasts via `RaycastCommand`), particle-like gameplay systems and animation post-processing. Keep on the main thread: player control and camera logic (single objects, latency-sensitive, lots of engine API), UI, game flow and state machines, one-off events (pickups, dialogue), and code that heavily uses managed objects or third-party libraries. The rule: jobs where there are many items, simple data and measurable cost; MonoBehaviours where there are few complex objects and lots of engine interaction.

## lecture-09

### Check your understanding

1. Burst code can't contain managed objects, virtual calls through managed interfaces, exceptions (in release) or GC allocations, and native containers in a job are assumed not to alias each other. With no aliasing, the compiler can reorder loads and stores and process several elements at once; with no managed objects or exceptions, it can inline aggressively and keep data in SIMD registers; `Unity.Mathematics` types map directly to vector registers. A general C# compiler must assume any reference might overlap or throw, which prevents most of these transformations.
2. Vectorising a sum means keeping several partial sums in vector lanes and adding them together at the end, which changes the order of the additions. Floating-point addition isn't associative (each operation rounds), so the result could differ slightly from the sequential sum. In strict (default) float mode, Burst preserves the exact sequential semantics and therefore can't reorder; `FloatMode.Fast` permits reassociation and vectorisation.
3. With structure-of-arrays, the values a loop needs (all x positions, all velocities) are contiguous, so one SIMD load fetches several useful values and cache lines carry only needed data. With an array of large structs, the fields a loop uses are interleaved with fields it doesn't use, so loads fetch unneeded bytes, SIMD needs gather/shuffle operations, and cache and memory bandwidth are wasted.

### Discussion question

Benefits of Burst's approach: performance-critical code stays in C#, in the same project, debuggable in the same IDE, with editor safety checks, no separate build system, and portability to every Unity platform; Burst can make stronger assumptions than a general JIT because the subset is restricted, and LLVM produces excellent SIMD code. Costs: a second dialect with different rules (no managed types, explicit memory management), a learning curve, error messages when you step outside the subset, and fragmentation of the ecosystem (many C# libraries can't be used in Burst code). Unreal's C++ gives full control and mature tooling but splits teams across languages and makes iteration slower and less safe. Relying on a general JIT (CoreCLR with PGO and vectorised libraries) keeps one language and is improving fast, but a JIT must remain correct for all C#, so it can't assume no aliasing or skip bounds checks as freely. For hot simulation loops, a restricted compiler like Burst is still likely to win; for general code, the improving JIT reduces how often you need it.

## lecture-10

### Check your understanding

1. The SRP Batcher keeps each material's properties in a persistent GPU constant buffer (`UnityPerMaterial`) and per-object data (matrices and similar) in a large per-object buffer, updating them only when they change. Switching materials between draws then just binds different offsets instead of re-uploading properties, so only shader-variant changes are expensive. Compatibility breaks when a shader doesn't declare all material properties in the `UnityPerMaterial` CBUFFER, when a renderer uses a `MaterialPropertyBlock`, or with some legacy features; different shader variants (keywords) still break batches.
2. When you need many copies of the same mesh and material (grass, debris, crowds, projectiles) and don't need GameObject features for each one: no per-object scripts, colliders, Transforms in the hierarchy or individual culling. You supply matrices (often from jobs or ECS-like data) and submit them in a few calls, which saves both the per-GameObject CPU overhead and per-draw state changes.
3. Opaque objects are drawn front to back so the depth buffer fills with the nearest surfaces first, and early depth testing then skips shading for hidden pixels behind them, reducing overdraw. Transparent objects must be blended over what's behind them, so they're drawn back to front to composite correctly (blending isn't order-independent), and they don't write depth in the usual setup.

### Discussion question

On mobile, the CPU is weak and thermally limited and the GPU is tile-based and bandwidth-bound: rely on the SRP Batcher with few shader variants, static batching for static geometry, GPU instancing for repeated objects, aggressive CPU-side culling (LODs, culling distances, occlusion culling baked where geometry allows), and keep render passes and full-screen effects minimal. The GPU Resident Drawer and GPU occlusion can help on modern devices but need testing for support and cost. On high-end PC, the GPU has headroom and compute support: lean on GPU-driven rendering (GPU Resident Drawer, GPU occlusion culling, BatchRendererGroup), which removes CPU bottlenecks in dense scenes, with Forward+ handling many lights. In both cases, decide by measuring CPU render-thread time versus GPU time on representative devices and scenes.

## lecture-11

### Check your understanding

1. The vertex shader runs once per vertex, transforming positions to clip space and outputting values (UVs, normals) for later stages. The fragment shader runs once per covered pixel sample. In between, primitive assembly builds triangles, clipping and the perspective divide happen, and the rasteriser determines which pixels each triangle covers and interpolates the vertex outputs across the triangle for each fragment; early depth testing may discard fragments before the fragment shader.
2. Each keyword combination is a separately compiled variant, so the count grows exponentially with keywords (ten independent on/off keywords give 1 024 variants per pass). That inflates build times and build size, increases runtime memory for loaded variants, and causes hitches when a variant is first needed and must be loaded or compiled (creating pipeline state objects) during gameplay. Strip unused variants, prefer `shader_feature` over `multi_compile` where possible, and prewarm the variants a level needs.
3. Tile-based GPUs keep the current tile's colour and depth in fast on-chip memory and write it to main memory once per tile. Every extra layer of transparent overdraw adds fragment shading work and blending; effects that force the tile to be flushed and reloaded (reading back the frame for post-processing, switching render targets mid-frame) add main-memory bandwidth, which on mobile is slow and power-hungry. So overdraw and full-screen passes cost much more relative to desktop GPUs with large bandwidth budgets.

### Discussion question

A common split: artists own look development in Shader Graph within a library of approved, programmer-built subgraphs and templates (lighting models, wind, dissolve), while technical artists bridge the two, and graphics programmers write performance-critical or pipeline-level shaders in HLSL (custom lighting, post-processing, compute). Control performance with budgets per shader (instruction and texture-sample counts for each platform tier), review of new shaders by a technical artist, keyword policies (only `shader_feature` for material options, a list of allowed global keywords), automated variant-count reports in CI with build failures past thresholds, and GPU captures on target devices for key scenes. Giving artists fast feedback (a performance overlay or variant count in the editor) prevents more problems than reviews after the fact.

## lecture-12

### Check your understanding

1. An archetype is the unique set of component types an entity has; all entities with exactly that set are stored together in chunks for that archetype, with one array per component type. Adding a component changes the set, so the entity now belongs to a different archetype; its data must be copied from its old chunk into a chunk of the new archetype (and the hole in the old chunk filled by moving the last entity), which is why it's a structural change.
2. Structural changes reorganise chunk memory, which would invalidate the arrays other jobs are reading and writing at the same time, so they can't happen in parallel with job execution. A command buffer records the intended changes (destroy, create, add/remove component) in a thread-safe way during the job and plays them back at a defined sync point on the main thread when no jobs touch the data; the chunk index ordering makes playback deterministic.
3. A chunk stores each component type in a contiguous array, so a system processing positions and velocities reads them sequentially: the hardware prefetcher streams them, every byte of each cache line is useful, and SIMD can process several entities at once. MonoBehaviours are separate heap objects scattered through memory, each `Update` is a separate native-to-managed call, and the data each needs (its Transform, its fields) is reached through pointers, causing cache misses and preventing vectorisation.

### Discussion question

A practical boundary: ECS owns the large-scale simulation (units, projectiles, crowds, physics debris) and exposes a small API to the rest of the game through singleton components, events written to buffers, or managed "bridge" systems; GameObjects own the player character, camera, UI, audio, cutscenes and one-off gameplay, reading ECS data through queries in a few well-defined systems or `EntityManager` calls rather than everywhere. Data crosses the boundary in batches each frame (for example, a system copies the positions of nearby enemies to a buffer the UI reads). Training: start with a small, isolated feature in ECS, pair experienced and new developers, teach data-oriented thinking (design the data and transformations first), provide code templates for components, bakers and systems, establish conventions for structural changes and command buffers, and review profiling results together so the team sees why the model is worth it.

## lecture-13

### Check your understanding

1. Averages hide spikes: a game alternating between 8 ms and 40 ms frames can average 60 fps while visibly stuttering, and players perceive the long frames, not the mean. Percentiles (p95, p99, "1% low") measure how bad the worst regularly occurring frames are, which matches perceived smoothness, and platform requirements (VR, consoles) are about consistently meeting the frame deadline, not averages.
2. In the CPU Usage module's Timeline, if the main thread (or render thread) is busy with work for the whole frame, the frame is CPU-bound. If they spend significant time in wait markers such as `Gfx.WaitForPresentOnGfxThread`, `Gfx.WaitForGPU` or `Gfx.PresentFrame` while the GPU module (or a platform GPU profiler) shows GPU frame time at or above the budget, the frame is GPU-bound. A quick experiment helps: lowering render resolution improves a GPU-bound frame but not a CPU-bound one.
3. The editor adds overhead (editor loops, Inspector, safety checks, Mono instead of IL2CPP, different settings) and runs on a powerful development machine with different CPU, GPU and memory characteristics, so its numbers don't predict device performance and can point at the wrong bottleneck. Sustained play matters because mobile devices throttle as they heat up, memory fragments, caches and pools grow, and streaming or GC behaviour changes over time; a scene that's fine for 30 seconds can miss budget after ten minutes.

### Discussion question

Pre-production: a technical director or performance lead defines target devices and frame budgets per platform and per system, and builds a representative "vertical slice" scene to validate them. Production: every system has an owner responsible for its budget; CI runs automated performance tests on reference scenes and devices (frame-time percentiles, memory, load times, GC allocations) and flags regressions per commit or daily; playtest builds send frame-time telemetry; weekly performance reviews look at trends. Trade-offs between visual quality and frame rate are decided by the art director and technical director together against the budgets, using quality tiers (scalable settings per device class) rather than one compromise. Launch: a final optimisation pass with soak tests on all target devices, certification checks, and a plan for post-launch monitoring. The key is that performance is measured continuously from the start, so it never becomes a crisis.
