# Unreal Engine Deep Dive — Model Answers

Answers to each lecture's questions. Each `##` heading names a lecture by its anchor; each `###` heading repeats the question heading in that lecture. The app shows these behind **Show Answers**.

## lecture-01

### Check your understanding

1. UHT generates a parameter struct layout for the function, a `UFunction` description (name, flags, parameter properties, metadata) registered with the class, and an `exec` thunk (`execMyFunction`) that reads the parameters from the Blueprint VM's stack frame, calls your C++ function and writes the return value back. The VM can't call arbitrary C++ functions by itself; it only knows how to call `UFunction`s through these thunks, using the reflected parameter layout.
2. Saving writes only properties that differ from the archetype. The edited property differs, so its value is stored in the level package and loaded back regardless of the new constructor default. An unedited property isn't stored at all, so on load it takes whatever the class default (CDO) now says, which includes your new constructor value.
3. The constructor runs to build the CDO at startup and to build archetypes when Blueprints compile, with no world, no players and no gameplay state. World-dependent calls return null or crash, and side effects (spawning, logging, registering with managers) happen at times you don't expect, including inside the editor. Constructors should only set defaults and create default subobjects.

### Discussion question

Static reflection would let Unreal generate much of what UHT produces with the C++ compiler itself: property lists, offsets and type information at compile time, removing a separate parsing tool, its custom syntax limitations and some build-time cost, and giving better IDE support. But Unreal needs **runtime** data too: `UClass` objects for Blueprint subclasses created at edit time, string lookups by `FName`, metadata like `ClampMin` and `Category`, Blueprint thunks and registration order. Those could be generated from static reflection by templates or consteval code, but compile times for a codebase the size of Unreal, compiler support across every console toolchain, and the need to keep source compatibility with millions of lines of macro-based code make a quick switch unlikely. A realistic path is hybrid: UHT remains for metadata and compatibility while new code paths use compile-time reflection where toolchains allow.

## lecture-02

### Check your understanding

1. Objects added to the root set (`AddToRoot`), references reported by native code through `FGCObject::AddReferencedObjects` or `TStrongObjectPtr`, and the world itself with its levels, which reference their actors (plus engine singletons and objects referenced from those). The GC also keeps objects referenced by any reachable object's reflected properties.
2. The actor is removed from its level and marked as garbage. On the next GC pass, reflected references to it (`UPROPERTY`/`TObjectPtr` members) are cleared to null, so checks like `IsValid` or null tests work. A raw pointer isn't known to the GC, so it isn't cleared: once memory is freed, it dangles and dereferencing it is undefined behaviour.
3. When you want to observe an object without affecting its lifetime: references to actors you don't own (last attacker, current target, the player's pawn), caches, callbacks that may outlive their target, and anything held across async work. Use `TObjectPtr` (as a `UPROPERTY`) when you own the object and it must stay alive while you exist.

### Discussion question

Reference counting frees memory promptly and spreads cost evenly, avoiding GC pauses. But game object graphs are full of cycles (actor ↔ component, pawn ↔ controller, parent ↔ child), which need weak references everywhere and are easy to get wrong, causing leaks. Atomic reference count updates are costly when many threads touch shared objects, and every pointer copy costs a write. Editor features like undo, serialisation and hot reload also benefit from being able to find all references to an object, which a tracing collector does naturally. A tracing GC with explicit destruction for actors gives predictable gameplay semantics ("this enemy is gone now") with automatic cleanup for everything else. The cost is periodic GC work, which Unreal mitigates with incremental and parallel collection, clustering and tuning. Swift's ARC works well for apps with tree-shaped ownership; game engines with dense, cyclic graphs and editor tooling are a weaker fit.

## lecture-03

### Check your understanding

1. `TG_PostPhysics`, because ragdoll bones are moved by the physics simulation, and their final positions for this frame are only available after physics finishes in `TG_EndPhysics`. A camera ticking earlier would follow last frame's ragdoll position and lag or jitter.
2. About 0.25 seconds: the actor ticks once every 15 frames or so (whenever at least 0.25 s has passed), and the `DeltaSeconds` it receives is the time accumulated since its last tick, not the frame's delta.
3. The timer manager processes timers once per world tick. If the frame took 33 ms and the timer's rate is 10 ms, three intervals have elapsed, so a looping timer fires three times in that tick to catch up. Use `FTimerManagerTimerParameters` with `bMaxOncePerFrame = true`, or use a timer rate no faster than your frame rate, or move the work into `Tick` with accumulated time.

### Discussion question

A fixed step (Unity's `FixedUpdate`) makes physics stable and reproducible, simplifies networked prediction and replays, and keeps forces frame-rate independent, but it needs interpolation for smooth visuals and can run zero or several steps per frame, complicating input handling. A variable per-frame step (Unreal's default) keeps everything in lockstep with rendering, with no interpolation layer and simpler gameplay code, but results depend on frame rate and long frames can destabilise physics. For a networked action game, server and clients run at different frame rates, so reproducibility matters: Unreal's movement component handles prediction with its own per-move simulation, and Chaos's async fixed-tick physics exists precisely to give the fixed-step benefits when physics must be predicted. A common choice is variable-step gameplay with fixed-step physics for networked physical objects.

## lecture-04

### Check your understanding

1. To keep packages small, and so that changes to class defaults propagate. If every property were saved, changing a default in the constructor or Blueprint would have no effect on existing instances, because their saved values would override it. Delta serialisation stores only real overrides.
2. The cooker follows **hard references** from the maps and primary assets you include. A path stored as a string (in a config, a `FString`, or a soft reference that isn't registered with the Asset Manager or a cook rule) isn't followed, so the asset is never cooked into the package, and loading it at runtime fails even though it worked in the editor, where every asset is available on disk.
3. When you serialise data that isn't tagged: raw arrays, custom binary formats, bulk data, or when you change the meaning of existing data (units, packing). Tagged properties handle added and removed reflected properties automatically, but anything written manually in `Serialize` has no tags, so the loader needs a version to know which layout the file uses.

### Discussion question

A text format would make Blueprints and levels diffable and mergeable, help code review, and reduce exclusive-lock contention; Godot's `.tscn`/`.tres` show it's workable. Costs: slower loading and saving in the editor (parsing text, larger files), Blueprint graphs serialised as text are still hard for humans to merge meaningfully (node positions, GUIDs, pin links), and Unreal would need tooling to resolve semantic conflicts. Cooked data would stay binary either way. **One File Per Actor** already addresses the biggest pain: level edits by different people now touch different files, so conflicts happen only when two people edit the same actor. For Blueprints, Epic's approach has been better diffing and visual diff tools plus moving logic into C++, which merges. A text format could help most for data assets and levels; for graphs, merge tools matter more than the file format.

## lecture-05

### Check your understanding

1. A cast node to a Blueprint class creates a hard reference to that class in the graph that contains it. Whenever the Blueprint with the cast is loaded, the target class is loaded too, together with everything that class hard-references (meshes, materials, sounds, other Blueprints). Casting to a C++ class or an interface doesn't pull in Blueprint assets.
2. The handle keeps the loaded assets referenced, so the GC won't unload them, and lets you check progress or cancel. When you release it (or it goes out of scope) and nothing else references the assets, they become eligible for garbage collection and can be unloaded.
3. Textures, meshes, render targets and shader resources are large, often hundreds of megabytes, while most UObjects are small. GPU memory is a fixed budget on consoles (shared with the CPU) and limited on many PCs, and running out causes crashes, severe streaming blur or driver paging. UObject counts matter for GC time, but GPU-resident content usually dominates the total.

### Discussion question

Reasonable rules: C++ and data classes reference **classes and interfaces**, not Blueprints; **heavy assets** (meshes, textures, sounds, effects, other Blueprints) referenced from data assets, items and UI are soft, loaded through the Asset Manager with bundles; **core, always-needed** content (the player's base mesh, HUD) may be hard. Enforce with automation: data validators that flag Blueprint cast nodes to other heavy Blueprints, size budgets per asset type checked with the Size Map or asset audit data in CI, a test that loads each primary asset in isolation to catch broken soft paths, and Reference Viewer reviews in code review for core classes. Soft references need tests because they fail late; hard references need budgets because they fail silently.

## lecture-06

### Check your understanding

1. To pipeline work: while the render thread builds frame N's draw commands, the game thread simulates frame N+1. This uses two cores instead of serialising them. The engine syncs at frame end so the game thread can't get more than about one frame ahead, which bounds latency.
2. UObjects aren't designed for concurrent access. The game thread may be changing the object (or its containers) at the same time, producing torn reads or crashes when arrays reallocate. The GC may run and destroy or move internal data. Many engine functions access global state or assert that they're on the game thread. Even "read-only" functions can lazily cache, allocate or call other systems.
3. `ParallelFor` fits a loop over many independent items when the caller needs the results immediately: it splits the range across workers and waits. A launched task fits work that can complete later without blocking the caller (fire-and-forget computation, a pipeline of dependent tasks), returning results asynchronously.

### Discussion question

Unity's safety system catches races at development time at the cost of a restrictive API (native containers, attributes, dependency handles). Unreal's flexibility suits experienced engine programmers but lets mistakes through. For a large team in Unreal: restrict worker code to pure functions on copied data, with a code review checklist; use naming conventions (`_GameThread`, `_AnyThread`) and `check(IsInGameThread())` assertions in game-thread-only APIs; prefer `UE::Tasks` pipes for shared state; run tests with ThreadSanitizer builds where the platform supports them and with `-onethread` to compare behaviour; and centralise threading in a few well-reviewed systems rather than letting every feature spawn tasks.

## lecture-07

### Check your understanding

1. Integration error depends on the time step. A spring, constraint or friction solved with a 33 ms step behaves differently from one solved with 8 ms steps: the same force accumulates differently, stiff systems overshoot, and collisions are detected at different moments. So the same scene at 30 fps and 144 fps diverges.
2. **Substepping** splits each frame's variable delta into several smaller steps, still tied to the frame (the number of steps changes with frame time). **Async physics** runs on a fixed time step independent of the frame on the physics thread, running zero or more steps per frame, with the game thread reading interpolated results. Async gives consistent step sizes; substepping only bounds the step size.
3. The async callback runs on the physics thread during a physics step. The game thread's actor transform is only updated from physics results at sync points, and with async physics it's interpolated between steps. During the callback, the game-thread values belong to an earlier time (and reading game-thread state from the physics thread is also a data race). Use the physics-thread handle for current state.

### Discussion question

**Server-authoritative replication with smoothing** (default for replicated physics actors): simple, robust, but clients see objects slightly behind and interactions feel laggy. **Chaos networked physics prediction** (resimulation): clients predict physics locally on a fixed tick and resimulate from the server's state when corrected; responsive, but needs async fixed-tick physics, input history and CPU budget for resimulation, and still corrects on divergence. **Deterministic lockstep**: send only inputs, every machine simulates identically; minimal bandwidth and perfect agreement, but requires full determinism (hard with floats across platforms), and all players wait for the slowest input, so latency is visible. Vehicle and physics-heavy games usually choose prediction with resimulation; RTS games choose lockstep.

## lecture-08

### Check your understanding

1. The client must be able to **replay** them. If the server corrects the client's position at move N, the client resets to that state and re-simulates moves N+1 onward to reach a corrected present. Moves are only discarded once the server acknowledges them.
2. It sets its position, velocity (and relevant movement state) to the server's values for that move timestamp, discards saved moves up to that timestamp, and replays the remaining saved moves with `PrepMoveFor` restoring their state, ending at a corrected prediction of the current position. Smoothing hides small visual snaps.
3. The client predicted with the old speed while the server applied the new one (or the reverse), so the same move produces different positions, exceeding the tolerance. Fixes: replicate the slow as state that both sides apply for the same moves (e.g. through a replicated value the movement component reads, accepting a short correction at the transition), carry it in the move data, or apply it through GAS with a predicted effect so the client applies it at the same time as the server; with Mover, add it to the synchronised state.

### Discussion question

With prediction, the shooter sees targets where they were some time ago (their round-trip latency plus interpolation delay). Without lag compensation, the server checks hits against current positions, so shots that looked accurate miss: frustrating for the shooter. **Server-side rewind** stores recent hitbox history and checks the shot against where the target was from the shooter's point of view. That favours the shooter: the victim can be hit after reaching cover on their own screen ("shot behind the wall"). Games cap the rewind window (e.g. 200 ms), lower it for high-ping players, and design maps and time-to-kill with this trade-off in mind. Competitive shooters generally favour the shooter, because missing shots you clearly hit feels worse than occasionally dying behind cover.

## lecture-09

### Check your understanding

1. The system doesn't guarantee that every intermediate value arrives; it re-sends the **current** value until the client acknowledges a state that matches it. That's usually what you want for state: a client that missed health 90 and 80 only needs to know it's 70 now. It avoids queues of stale updates and makes late join and re-relevancy work, because the latest state is always what's sent.
2. When it stops being relevant, the server closes its actor channel and the client **destroys** its copy (unless it's a startup actor placed in the level, which is hidden or torn off instead). When it becomes relevant again, a new channel opens, the actor is spawned (or reinitialised) and receives its **current** replicated properties, triggering `OnRep` functions. Past RPCs aren't replayed.
3. The push model saves server CPU: instead of comparing every replicated property of every considered actor each net update, the engine checks only properties you marked dirty. If you forget to mark a property dirty after changing it, the change isn't sent, and clients keep the old value until something else marks it dirty: a silent desync.

### Discussion question

For a 4-player co-op game, the default generic replication is usually enough: few connections and moderate actor counts mean relevancy and comparison costs are small. The Replication Graph adds setup and maintenance cost for little gain at that scale. Iris is becoming the forward path and brings features like better filtering and batched serialisation; adopting it is reasonable if starting a new project on a recent engine version and the team wants to be on the future system, but it changes some APIs and has less community knowledge. The decision depends on server CPU measurements (if replication is a hotspot), actor counts (thousands of replicated actors favour Iris), engine version, and plugins or middleware that assume the legacy system.

## lecture-10

### Check your understanding

1. Because they're the same kind of thing: a cost changes an attribute (Mana −20) and a cooldown applies a tag for a duration. Using effects gives them prediction, replication, stacking, UI queries ("time remaining on the cooldown tag"), and modification by other effects (a buff that reduces cooldowns or costs) with no special-case code.
2. Instant effects modify the attribute's **base** value permanently (damage, healing). Duration and infinite effects add **modifiers** to the attribute's aggregator; the **current** value is recomputed from the base value plus all active modifiers, and when the effect is removed its modifiers are removed and the value returns exactly to what it would be without it.
3. The client can predict its own ability activation, cost and cooldown, effects applied to itself, tags on itself, montages and gameplay cues, all keyed by a prediction key and reconciled when the server responds. Effects on other actors (damage to enemies), effect removal in many cases, and attribute changes from execution calculations on others wait for the server.

### Discussion question

For a small single-player team, build a lightweight system: an `UAbilityComponent` holding ability objects or data assets with an `Activate`/`CanActivate` interface, cooldowns as timestamps, a `UStatsComponent` with base values and a list of modifiers (add/multiply with source and duration) that recomputes on change, and gameplay tags for states, which are usable without GAS. This is a few hundred lines that everyone understands. Switch to GAS when you need networking with prediction, when the number of abilities, buffs and interactions grows to where stacking rules, immunities and execution calculations become a framework anyway, or when you want to use content and knowledge from the community and Lyra. The cost of switching later is real, so if multiplayer is likely, start with GAS.

## lecture-11

### Check your understanding

1. The render thread runs in parallel with the game thread, often a frame behind. If it read components directly, it would see half-updated state and race with gameplay code. Proxies are render-thread-owned copies of exactly the data rendering needs, updated at defined sync points, so both threads can work at the same time safely.
2. Each dynamic material instance is a distinct material resource with its own parameters, so meshes using different MIDs can't share cached mesh draw commands or batch together; each needs its own uniform buffer updates on the render thread, and each parameter change does game-thread work. Custom primitive data stores the varying values on the primitive while all meshes share one material, so draw commands stay shared and cacheable.
3. Pass **ordering and dependencies** (from declared reads and writes), **resource lifetimes and transient memory** (allocating and aliasing render targets and buffers only for as long as needed), and **barriers/state transitions** between passes on the GPU. RDG also culls passes whose outputs nothing uses.

### Discussion question

Caching benefits games with mostly static geometry: open worlds, architecture, environments, strategy maps, where thousands of meshes don't change from frame to frame, so the render thread mostly culls and submits. Games with highly dynamic content suffer: many procedurally changing meshes, per-frame material changes on many objects, heavy destruction, or user-generated content that constantly adds and removes primitives, because cache invalidation and rebuilds cost more than building fresh lists. Those games benefit from instancing, GPU-driven rendering (where the GPU builds draw lists) and designing content around stable materials.

## lecture-12

### Check your understanding

1. Nanite chooses cluster detail so that geometric error is below about a pixel, so the number of triangles actually rasterised depends on how many pixels the object covers, not on how many triangles the source mesh has. Doubling a mesh's source triangles changes little on screen; doubling the resolution increases rasterised clusters and material evaluation roughly with pixel count.
2. Lumen traces against simplified scene representations: mesh distance fields and surface cache cards, not exact triangles. Thin walls may be thinner than the distance field's resolution or lack cards on both sides, so rays pass through or sample the wrong side, letting light leak. Thicker walls, proper card placement and hardware ray tracing reduce it.
3. VSMs cache rendered shadow pages and only re-render pages that change. Animated foliage moves every frame through World Position Offset, invalidating the pages it covers each frame, so large areas of the shadow map are re-rendered constantly, and Nanite must evaluate the WPO material during shadow rasterisation too.

### Discussion question

Treat the high tier (Nanite, Lumen with hardware ray tracing where available, VSMs) as the authoring target, and define explicit scalability tiers with device profiles. For lower tiers: Nanite still works on most modern hardware and reduces LOD authoring, but disable or limit features with big fixed costs: Lumen replaced with screen-space GI or baked lighting for static areas (if the game's lighting is mostly static), VSMs with lower resolution or fewer shadow-casting lights, lower internal resolution with TSR, reduced WPO distances and foliage density. Some teams author **fallback meshes** for non-Nanite paths and keep emissive and lighting design robust without GI. Test each tier on real hardware throughout development, not just at the end, and design levels so gameplay readability doesn't depend on high-end lighting.

## lecture-13

### Check your understanding

1. Fragments of one type are stored contiguously in chunks, so a processor walks arrays sequentially with good cache and prefetch behaviour, with no per-entity virtual calls, tick registration or scattered UObject memory. Processors can also be parallelised safely because their data access is declared. Ticking actors means a function call per actor, pointer chasing through components and poor cache locality.
2. When it needs features only actors provide: close to the player where full animation, physics interaction, abilities, collision with gameplay systems, replication as an actor or detailed AI are needed. Mass LOD switches entities to actor representation near the player and back to instanced meshes or nothing when far away.
3. Players perceive hitches and stutter, which averages hide: a game averaging 60 fps can still freeze for 200 ms every few seconds. The 99th percentile captures the worst 1% of frames, so it reflects how smooth the game feels and catches GC hitches, synchronous loads and spikes that average fps smooths away.

### Discussion question

Represent zombies as **Mass entities** with fragments for transform, velocity, target and health; movement and simple steering as processors; behaviour with StateTree; crowd avoidance with Mass's avoidance. Rendering: far zombies as instanced static meshes with **vertex animation textures** (animation baked into textures, evaluated in the material), mid-range as instanced skeletal meshes or animation-sharing, and only the nearest few dozen as full actors with animation Blueprints, using the animation budget allocator. Networking: don't replicate 2,000 actors; replicate compact state (spawn seeds, positions quantised at low frequency, or region-based simulation that clients run deterministically with occasional corrections), and use relevancy so each client receives only nearby zombies at higher rates. Expected bottlenecks: server CPU for AI and replication, client GPU for skinned meshes and shadows (VSM invalidation from animated crowds), and bandwidth. Measure each early with a vertical slice on target hardware.
