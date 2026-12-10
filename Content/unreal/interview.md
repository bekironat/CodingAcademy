# Unreal Engine Interview Guide

Questions you are likely to be asked in Unreal Engine developer interviews, from junior gameplay roles to senior engine-side and technical lead rounds, with model answers. Targets **Unreal Engine 5.8**; most answers hold for any UE 5 version.

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, implement the answer in a scratch C++ project and test it in Play In Editor before reading the solution.

A good spoken answer has three parts: what the thing is, *why* Unreal works that way, and an example from a project you've built. Studios hiring for Unreal care a lot about whether you know where the C++/Blueprint line should sit, so have an opinion ready.

## Contents

- [Part I — Engine fundamentals](#part-i-engine-fundamentals) (§1–7)
- [Part II — Gameplay programming](#part-ii-gameplay-programming) (§8–14)
- [Part III — Performance](#part-iii-performance) (§15–20)
- [Part IV — Multiplayer, tools and pipeline](#part-iv-multiplayer-tools-and-pipeline) (§21–25)
- [Part V — Design and coding rounds](#part-v-design-and-coding-rounds) (§26–30)

## Part I — Engine fundamentals

### 1. UObjects and the reflection system

#### What does `UCLASS()` plus `GENERATED_BODY()` actually give you?

<details>
<summary>Answer</summary>

They register the class with Unreal's **reflection system**. Before the C++ compiler runs, the **Unreal Header Tool (UHT)** parses headers for `UCLASS`, `UPROPERTY`, `UFUNCTION`, `USTRUCT` and `UENUM` and writes `.generated.h`/`.gen.cpp` files that describe the type at runtime: its properties, functions, metadata and class hierarchy. Everything else builds on that description: **garbage collection** (finding references through `UPROPERTY` pointers), **serialisation** (saving assets and levels), the **Details panel** (editing properties), **Blueprint** exposure, **replication**, and editor features like undo and copy/paste. C++ has no runtime reflection of its own, so Unreal generates it.

</details>

#### What is the Class Default Object (CDO)?

<details>
<summary>Answer</summary>

Every `UClass` has one instance created at startup by running the constructor: the **CDO**. It holds the default property values. New instances, Blueprint subclasses and placed actors are initialised by copying from it, and serialisation saves only the **differences** from the archetype. That's why constructors must not touch the world or gameplay (the CDO has no world), why `CreateDefaultSubobject` only works in constructors, and why constructor logic runs in surprising places such as editor startup. Use `BeginPlay`, `PostInitializeComponents` or `OnConstruction` for logic that needs a live world.

</details>

#### `UObject` vs plain C++ class: when do you use which?

<details>
<summary>Answer</summary>

Use a **UObject** (or `USTRUCT`) when you need any engine service: GC-managed lifetime, editing in the Details panel, Blueprint access, serialisation into assets or save games, replication. Use **plain C++** (`F`-prefixed classes, `TSharedPtr`, `TUniquePtr`) for internal data structures, algorithms, threaded work and hot-path code where UObject overhead (allocation, GC tracking, reflection) isn't wanted. A good rule: UObjects at the boundaries the engine and designers see, plain C++ inside systems.

</details>

### 2. Garbage collection and object lifetime

#### How does Unreal's garbage collector decide what to free?

<details>
<summary>Answer</summary>

It's a **mark-and-sweep** collector over UObjects. Starting from **roots** (objects added to the root set, the world and its levels, and objects referenced from native code through `FGCObject` or `TStrongObjectPtr`), it follows every reflected reference: `UPROPERTY` pointers, `TObjectPtr` members and containers of them. Anything unreachable is destroyed (incremental purging spreads the cost over frames). Actors are special: they're referenced by their level, so they stay alive until `Destroy()` removes them, and then any pointer to them is invalidated.

</details>

#### A pointer member works for a while, then crashes. What's the likely cause?

<details>
<summary>Answer</summary>

A raw `UObject*` member **without `UPROPERTY()`**. The GC can't see it, so it doesn't keep the object alive, and nobody updates or nulls it when the object is collected. It works until the next GC pass, then dangles. Fixes: add `UPROPERTY()` (strong reference, and it's nulled automatically if the target is explicitly destroyed); use `TWeakObjectPtr` if you shouldn't own it; for non-UObject owners implement `FGCObject::AddReferencedObjects` or use `TStrongObjectPtr`. Always check `IsValid()` on actors that might have been destroyed.

</details>

#### Hard vs soft references: why do they matter?

<details>
<summary>Answer</summary>

A **hard reference** (`TObjectPtr`, a Blueprint variable of a class type, a cast node to a BP class) makes the referenced asset load whenever the referencing asset loads, recursively. One careless reference from the player Blueprint can pull every enemy, sound and texture into memory at startup. A **soft reference** (`TSoftObjectPtr`, `TSoftClassPtr`) stores only the path; you load it when needed with `LoadSynchronous()` or, better, the **Streamable Manager**/Asset Manager asynchronously. Check with the **Reference Viewer** and **Size Map**. Managing references is one of the biggest memory and load-time levers in Unreal.

</details>

### 3. Actors, components and the gameplay framework

#### Explain GameMode, GameState, PlayerController, PlayerState and Pawn.

<details>
<summary>Answer</summary>

**GameMode** holds the rules and exists **only on the server**: which pawn and controller classes to use, spawning, scoring, when the match ends. **GameState** is the replicated public view of the match (time left, team scores, list of PlayerStates). **PlayerController** represents a human player's will: input, camera, UI; it exists on the server and the owning client only, and survives pawn death. **PlayerState** is replicated per-player data everyone can see (name, score, team). **Pawn** (and its subclass **Character**) is the body that gets possessed; it can die and be replaced. Knowing where data belongs in this split is the core of multiplayer-ready design.

</details>

#### Actor vs ActorComponent vs SceneComponent?

<details>
<summary>Answer</summary>

An **Actor** is something that can exist in a level: it has a lifecycle, can replicate, and owns components. An **ActorComponent** is reusable behaviour with no transform (a health component, an inventory). A **SceneComponent** adds a transform and attachment, forming the actor's hierarchy; **PrimitiveComponents** add rendering and collision. Prefer composition with components for reusable features (health, interaction), and reserve actor subclasses for distinct kinds of thing.

</details>

### 4. Blueprints and C++

#### Where should the line between C++ and Blueprints be?

<details>
<summary>Answer</summary>

A common, defensible split: **C++ for systems, Blueprints for content.** Core architecture, base classes, performance-critical loops, networking, data structures and anything many assets depend on go in C++. Blueprints subclass those classes to set assets and tuning values, wire up specific level or ability logic, and prototype. Expose to BP deliberately with `BlueprintCallable`, `BlueprintImplementableEvent` and `BlueprintNativeEvent`. This gives designers fast iteration without letting spaghetti graphs become load-bearing architecture, and keeps diffs and merges sane (Blueprints are binary assets).

</details>

#### Are Blueprints slow?

<details>
<summary>Answer</summary>

Blueprint graphs run on a **bytecode VM**, so each node has overhead; tight loops over thousands of elements, per-frame math on many actors or heavy array work can be many times slower than C++. But most gameplay logic (event handling, calling engine functions that are themselves C++) costs very little, and the real performance problems in BP projects are usually **Tick abuse**, hard references causing memory bloat, and expensive work in construction scripts. The answer is to profile (Unreal Insights shows BP time), move the hot parts to C++, and keep Tick off by default.

</details>

#### What's the difference between `BlueprintImplementableEvent` and `BlueprintNativeEvent`?

<details>
<summary>Answer</summary>

An **ImplementableEvent** has no C++ body: C++ calls it and Blueprint may implement it (if not, nothing happens). A **NativeEvent** has a C++ default in `Foo_Implementation()`; a Blueprint override replaces it and can call the parent to run the C++ version. Use ImplementableEvent for pure hooks (play a cosmetic effect), NativeEvent when there's sensible default behaviour designers may extend.

</details>

### 5. The tick system and the game loop

#### How does ticking work, and how do you control order?

<details>
<summary>Answer</summary>

Actors and components register **tick functions** with the world's tick task manager. Each frame, ticks run in **tick groups**: `TG_PrePhysics` (default), `TG_DuringPhysics`, `TG_PostPhysics`, `TG_PostUpdateWork`. Within a group, you can add **prerequisites** (`AddTickPrerequisiteActor/Component`) so one ticks after another, e.g. a weapon after its owner's movement. You can set a `TickInterval` to tick less often, and disable ticks entirely when not needed. Prefer timers and events to polling in Tick.

</details>

#### Why is "everything ticks" a performance problem, and what do you do?

<details>
<summary>Answer</summary>

Every ticking actor costs a function call, cache misses and often redundant work, on the **game thread**, which is usually the bottleneck. Hundreds of actors checking "is the player near?" each frame add up. Fixes: `PrimaryActorTick.bCanEverTick = false` by default; enable ticking only while needed; use **timers**, overlap events and delegates instead of polling; lower `TickInterval` for distant or unimportant actors (significance manager); batch similar work into one manager or a **Mass**/ECS processor.

</details>

#### What is a frame in Unreal, from input to present?

<details>
<summary>Answer</summary>

Roughly: the engine loop polls platform input and messages; the world ticks (`UWorld::Tick`): pre-physics ticks (input processing in the PlayerController, movement, most gameplay), physics simulation, post-physics ticks (things that need final physics state, cameras), timers and latent actions; then the camera is updated, the game thread sends the scene to the render thread, and the render thread, RHI thread and GPU produce the image one or two frames behind. Knowing this explains why a camera that reads a physics body's position should tick post-physics.

</details>

### 6. Memory and asset loading

#### How would you load an asset without hitching?

<details>
<summary>Answer</summary>

Reference it softly (`TSoftObjectPtr`), then request an **async load** through `UAssetManager::GetStreamableManager().RequestAsyncLoad(Path, Callback)`, or use `UAssetManager` with **Primary Asset IDs** and bundles to load groups (e.g. "UI" or "Game" bundles of a weapon). Keep the returned `FStreamableHandle` while you need the asset. In Blueprints, the **Async Load Asset** node does the same. Synchronous `LoadSynchronous()` blocks the game thread and causes hitches if the asset isn't already in memory.

</details>

#### What is the Asset Manager for?

<details>
<summary>Answer</summary>

It's a global singleton that knows about **Primary Assets** (maps, items, characters you register by type in Project Settings), can enumerate them without loading them, loads them and their **bundles** on demand, and controls **cooking and chunking** (which assets go in which pak/IoStore chunk, for DLC or streaming installs). It is the engine's answer to "how do I build a store, an item list, or downloadable content without hard-referencing everything".

</details>

#### What does a hitch on first use of an ability usually mean?

<details>
<summary>Answer</summary>

Something loaded or compiled **synchronously** at that moment: the ability's montage, Niagara system or sound was soft-referenced and resolved with `LoadSynchronous`, or a **PSO (pipeline state object)** for a material/shader combination was compiled the first time it was drawn. Fixes: async-preload the assets when the ability is granted (Asset Manager bundles), and gather and precache PSOs (**PSO precaching** and bundled PSO caches) so shaders compile before gameplay. Insights' loading and PSO tracks confirm which it was.

</details>

### 7. Coordinate systems, math and units

#### What are Unreal's units and axes, and why do they cause bugs?

<details>
<summary>Answer</summary>

**1 unit = 1 centimetre**, the world is **left-handed, Z-up, X forward, Y right**. Bugs come from importing assets authored in metres (scale off by 100), mixing up `FRotator` order (Pitch, Yaw, Roll in the constructor, while rotation is applied as yaw, pitch, roll) and treating degrees (`FRotator`) and radians (`FMath` trig) interchangeably. UE 5 uses **double-precision** `FVector` for Large World Coordinates, so engine code is fine far from the origin but custom code that stores floats or sends positions to shaders needs care.

</details>

#### How do you check whether a target is in front of an AI within a 90° field of view?

<details>
<summary>Answer</summary>

Take the normalised direction to the target and dot it with the forward vector. The dot equals the cosine of the angle, so a 90° cone (45° each side) means `dot >= cos(45°)`.

```cpp
bool AEnemy::CanSee(const AActor* Target) const
{
    const FVector ToTarget = (Target->GetActorLocation() - GetActorLocation()).GetSafeNormal();
    const float CosHalfFov = FMath::Cos(FMath::DegreesToRadians(45.f));
    return FVector::DotProduct(GetActorForwardVector(), ToTarget) >= CosHalfFov;
}
```

Then add a distance check and a line trace for occlusion, or use **AI Perception**'s sight sense, which does all three with configurable angles and ages out stimuli.

</details>

## Part II — Gameplay programming

### 8. Characters and movement

#### How does `UCharacterMovementComponent` handle networked movement?

<details>
<summary>Answer</summary>

The owning client **predicts**: it applies input locally, saves each move (`FSavedMove_Character`) and sends compressed moves to the server. The server simulates the same moves and, if the result differs beyond tolerance, sends a **correction**; the client rewinds to the corrected state and **replays** its unacknowledged moves. Other clients see a **simulated proxy** smoothed between replicated positions. Custom movement (sprint, dash, wall-run) must be built into this system, by extending saved moves with compressed flags or using the newer **Mover** plugin, otherwise it causes rubber-banding.

</details>

#### A player sprints by changing `MaxWalkSpeed` in a Server RPC. What goes wrong?

<details>
<summary>Answer</summary>

The client predicts with the old speed until the RPC arrives and the server state comes back, so the server sees the client further or shorter than expected and issues **corrections**: jitter and rubber-banding, worse with latency. The proper approach is to put "wants to sprint" in the **saved move** (a custom compressed flag) so both client and server apply it in the same simulated frame, and derive `GetMaxSpeed()` from that state. The Mover plugin models this as input/state sync data.

</details>

### 9. Input

#### Why Enhanced Input instead of legacy axis and action mappings?

<details>
<summary>Answer</summary>

Enhanced Input separates **what** the player wants (Input Actions with a value type: bool, 1D, 2D, 3D) from **how** it's triggered (Mapping Contexts binding keys to actions, with **modifiers** like dead zones and negate, and **triggers** like hold, tap, chorded). Contexts can be added and removed at runtime with priorities (on foot vs in vehicle vs menu), player key remapping is built in, and gameplay code just binds to actions. Legacy input is deprecated in UE 5.

</details>

#### How do you handle rebinding and multiple devices?

<details>
<summary>Answer</summary>

Enhanced Input's **player-mappable key settings** let players remap keys per mapping, saved in user settings; UI lists mappable actions and writes new keys through `UEnhancedInputUserSettings`. For devices, keep separate mappings (keyboard/mouse and gamepad) in the same context, detect the last-used device (`ECommonInputType` in the Common UI plugin) to swap on-screen glyphs, and handle aim differently (mouse delta vs stick rate with acceleration and aim assist). Local multiplayer uses one `ULocalPlayer` per controller, each with its own subsystem and contexts.

</details>

### 10. Collision, traces and damage

#### Overlap events aren't firing. What do you check?

<details>
<summary>Answer</summary>

1. **Generate Overlap Events** is on for **both** components.
2. Collision is enabled for queries (`QueryOnly` or `QueryAndPhysics`).
3. Each side's **response** to the other's object channel is Overlap (or Block on one side and Overlap on the other: the "weaker" response wins).
4. The handler is a `UFUNCTION()` and was bound with `AddDynamic` in `BeginPlay` (not the constructor, where it can be lost on BP recompile).
5. The move actually sweeps or the component was spawned overlapping (teleports without sweep may not generate events as expected).

`show collision` and the collision presets are the fastest diagnostic.

</details>

#### How would you implement a hitscan weapon?

<details>
<summary>Answer</summary>

On fire, compute the start (camera location) and end (start + aim direction × range), do `LineTraceSingleByChannel` on a custom **Weapon** trace channel, ignoring the shooter. On hit, apply damage (`ApplyPointDamage` or a Gameplay Effect), spawn impact effects at `ImpactPoint` oriented by `ImpactNormal`, and choose effects by **physical material** (`Hit.PhysMaterial`). For third-person, do a second trace from the muzzle to the camera hit point so you can't shoot around corners. In multiplayer the client traces for responsive effects, sends the result or aim to the server, and the server validates (with rewind for lag compensation in competitive games).

</details>

### 11. Communication between systems

#### Compare casting, interfaces, delegates and direct references.

<details>
<summary>Answer</summary>

| Approach | Coupling | Use when |
|---|---|---|
| Direct reference / cast | high | you truly depend on that class (owner to its component) |
| Interface | low | many unrelated classes respond to the same call (Interact, TakeDamage) |
| Delegate / event dispatcher | lowest at call site | one-to-many notifications (health changed → UI, audio) |
| Subsystem | global but scoped | services with one instance per game instance/world/player |
| Gameplay Message Subsystem (Lyra) / gameplay tags | very low | broadcast by tag, listeners unknown |

In Blueprints, casting to a BP class also **loads that class's assets**, so interfaces and C++ base classes matter for memory as well as design.

</details>

#### What's wrong with storing references to the player in every actor via `GetPlayerCharacter(0)`?

<details>
<summary>Answer</summary>

It hard-codes single-player assumptions (index 0 is wrong for split-screen and meaningless on a dedicated server), creates hidden dependencies, and breaks when the pawn dies and is respawned (stale pointer). Better: get the instigator from the event (the overlapping actor, the damage causer), find players through the GameState's `PlayerArray`, or subscribe to events; when you must cache, use `TWeakObjectPtr` and handle the pawn changing (`OnPossessedPawnChanged` on the controller).

</details>

### 12. Gameplay Ability System

#### What is GAS, and when is it worth it?

<details>
<summary>Answer</summary>

The **Gameplay Ability System** is Epic's framework (used in Fortnite and Lyra) for abilities and stats. Its parts: an **Ability System Component** on the actor; **Attribute Sets** (Health, Mana as replicated float attributes); **Gameplay Abilities** (activation, cost, cooldown, the ability's logic, with latent ability tasks); **Gameplay Effects** (data assets that modify attributes, instantly, over time or as buffs); **Gameplay Tags** for state and requirements; **Gameplay Cues** for cosmetic feedback. It gives you client prediction, replication and a designer-friendly data model. It's worth it for games with many abilities, buffs and stats, especially networked RPGs or shooters. For a small single-player game with three actions, it's heavy machinery.

</details>

#### How do Gameplay Tags help design?

<details>
<summary>Answer</summary>

Tags are hierarchical `FName`s registered centrally (`State.Stunned`, `Ability.Weapon.Fire`, `Damage.Fire`). They replace scattered booleans and enums: an ability can say "blocked by `State.Stunned`", an effect grants `State.Stunned` for 2 seconds, UI listens for tag changes, and queries match parents (`State` matches `State.Stunned`). Because they're data, designers add new states without code changes, and they replicate cheaply.

</details>

### 13. AI

#### Behaviour Trees vs State Trees vs a hand-written FSM?

<details>
<summary>Answer</summary>

**Behaviour Trees** (with a Blackboard) evaluate priorities top-down with event-driven aborts: great for reactive combat AI with clear priorities ("if see enemy, attack; else investigate noise; else patrol"). **State Trees** are hierarchical state machines with selectors and transitions, usable for AI, smart objects and general gameplay logic, and they integrate with Mass for many agents. A **hand-written FSM** in C++ is fine for simple, stable behaviours (a door, a turret) and is easy to unit test. Pick by how reactive and how designer-editable the behaviour needs to be.

</details>

#### How does navigation work in Unreal?

<details>
<summary>Answer</summary>

A **Nav Mesh Bounds Volume** marks where Recast builds a navigation mesh from level collision (static, or dynamic with runtime regeneration of tiles). `AAIController::MoveTo` queries a path (A* over navmesh polygons) and the path-following component steers the pawn. **Nav modifiers** and **areas** change costs or block regions, **nav links** connect gaps (jumps, ladders), agent radius and height settings define what fits. For crowds, **Detour Crowd** or RVO avoidance prevent agents piling up.

</details>

### 14. Animation and UI

#### How do you keep gameplay and animation in sync for a melee attack?

<details>
<summary>Answer</summary>

Play an **Anim Montage** from gameplay code, and drive gameplay from the animation with **Anim Notifies** or **Notify States**: a notify state enables the weapon's hit detection during the swing frames, a notify opens the combo window, another ends the attack. The ability waits on the montage (GAS's `PlayMontageAndWait` task) and handles interruptions (`OnMontageBlendingOut`, `OnInterrupted`). Gameplay state stays authoritative in code; the animation supplies timing. In multiplayer the server runs the logic with the same montage timing.

</details>

#### What makes UMG slow, and how do you avoid it?

<details>
<summary>Answer</summary>

**Property bindings** (functions bound to text or percent) run every frame for every widget; deep widget hierarchies and invalidating the whole layout cost layout and paint time. Avoid them by updating widgets **on events** (health changed → set percent), using **Invalidation Boxes** and **Retainer Boxes** for static parts, collapsing hidden widgets (`Collapsed`, not just `Hidden`), virtualised **List Views** for long lists, and keeping widget trees shallow. Profile with `stat slate` and Insights' Slate channel.

</details>

## Part III — Performance

### 15. Finding the bottleneck

#### The game runs at 40 fps. How do you start?

<details>
<summary>Answer</summary>

Measure before changing anything, in a **packaged Development or Test build** on target hardware (PIE adds editor overhead). `stat unit` shows Frame, **Game** (game thread), **Draw** (render thread), **RHIT** and **GPU** times: the largest one bounds the frame. Then drill in: for game thread, an **Unreal Insights** trace shows which ticks, Blueprint functions, physics or animation are expensive; for render thread, draw call and primitive counts (`stat scenerendering`, `stat initviews`); for GPU, `stat gpu` or `ProfileGPU` breaks down passes (shadows, Lumen, translucency, post-processing). Fix the biggest item, re-measure, repeat.

</details>

#### What are the game thread, render thread and RHI thread?

<details>
<summary>Answer</summary>

The **game thread** runs gameplay: ticks, Blueprints, physics coordination, animation logic. It produces a frame's world state and hands it to the **render thread**, which runs a frame behind, performing visibility culling and building mesh draw commands from render proxies. The **RHI thread** translates those into graphics-API calls for D3D12, Vulkan or Metal. The **GPU** then executes them. They pipeline, so the slowest stage sets the frame rate, and game code must never touch render resources directly: changes go through proxies or `ENQUEUE_RENDER_COMMAND`.

</details>

### 16. Game-thread optimisation

#### Name concrete ways to cut game-thread time.

<details>
<summary>Answer</summary>

1. Disable unneeded **Tick**s; use timers, events and `TickInterval`.
2. Move hot Blueprint logic to C++.
3. Use a **significance manager** to reduce update rate, animation quality and effects for far or off-screen actors.
4. Animation: **URO** (update rate optimisation), visibility-based anim tick (`OnlyTickPoseWhenRendered`), thread-safe animation updates.
5. Reduce physics cost: simpler collision, fewer physics bodies, sleep thresholds.
6. Avoid per-frame allocations and `GetAllActorsOfClass` searches; cache or register.
7. For huge counts of simple agents, use **Mass** instead of thousands of actors.
8. Pool frequently spawned actors (projectiles) instead of spawn/destroy.

</details>

#### Why can spawning actors be expensive, and what do you do?

<details>
<summary>Answer</summary>

`SpawnActor` allocates the actor and its components, runs constructors-from-archetype, registers components with the scene and physics, runs construction scripts and `BeginPlay`, and may load assets synchronously. Doing it dozens of times per frame causes spikes, and destroying them feeds the GC. Solutions: **object pooling** (hide, disable collision and tick, reuse), deferred spawning (`SpawnActorDeferred` + `FinishSpawning`) to set data before BeginPlay, preloading classes, and for projectiles often no actor at all (a manager doing traces and Niagara for visuals).

</details>

### 17. Rendering performance

#### What do Nanite and Lumen change about content optimisation?

<details>
<summary>Answer</summary>

**Nanite** streams and renders clusters of triangles at pixel-scale detail, so high-poly static meshes no longer need hand-made LODs and draw calls matter less. It has costs and limits: overdraw from masked/translucent materials, certain material features, and memory for very many unique meshes. **Lumen** gives dynamic GI and reflections, removing lightmap baking but costing GPU time every frame, scaled by quality settings, screen percentage and scene complexity. Optimisation shifts from polycounts and lightmaps to **material complexity, overdraw, shadow cost (Virtual Shadow Maps), Lumen settings and resolution with TSR**.

</details>

#### How do you reduce GPU cost on a lower-end target?

<details>
<summary>Answer</summary>

Use **scalability settings** (`sg.*` groups) with per-platform device profiles; lower internal resolution with **TSR** upscaling; swap Lumen for cheaper GI (screen-space or baked lighting) on low tiers; reduce shadow-casting lights and shadow distance; simplify materials (shader complexity view mode), limit translucency overdraw (particles!), and cull aggressively with **HLODs** for distant content and cull distance volumes. Measure each change with `ProfileGPU`.

</details>

#### What drives draw-call and render-thread cost, and how do you reduce it?

<details>
<summary>Answer</summary>

Each visible primitive with a distinct mesh/material section produces mesh draw commands; many small unique actors means many commands and visibility work. Reduce with **instancing** (Instanced and Hierarchical Instanced Static Mesh components, which foliage uses), merging actors, fewer material slots per mesh, **HLODs** for distant clusters, cull distances and occlusion. Nanite meshes bypass much of the traditional per-draw cost, so converting static geometry to Nanite also cuts render-thread time. Check with `stat scenerendering` (mesh draw calls) and `stat initviews`.

</details>

### 18. Memory

#### How do you find out why memory is high?

<details>
<summary>Answer</summary>

Use `memreport -full` for a snapshot of object counts, texture memory and pools; **Unreal Insights** with the `memory` channel (Memory Insights) for allocation timelines and callstacks; the **Size Map** and **Reference Viewer** in the editor to see what a Blueprint or map pulls in through hard references. The usual culprits: hard references chaining whole asset trees, oversized textures without proper LOD groups and streaming, uncompressed audio, and leaked objects kept alive by stray `UPROPERTY` references.

</details>

#### How does texture streaming work, and what goes wrong with it?

<details>
<summary>Answer</summary>

Textures with mips are streamed: the engine keeps only the mip levels needed for the current view, within the **streaming pool** budget (`r.Streaming.PoolSize`). Problems: the pool is over budget (blurry textures everywhere, warning on screen) because textures are too large or not in proper **LOD groups**; textures without mips or with `Never Stream` stay fully resident; UI textures are often non-streamed and large. Virtual textures (streaming virtual texturing) help for very large textures. Audit with `ListTextures` and `stat streaming`.

</details>

### 19. Multithreading

#### How do you run work off the game thread in Unreal?

<details>
<summary>Answer</summary>

Options, from simple to specialised: **`Async(EAsyncExecution::ThreadPool, Lambda)`** or `UE::Tasks::Launch` for one-off jobs (Tasks system, with dependencies); **`ParallelFor`** for data-parallel loops; `FRunnable` threads for long-lived workers; `AsyncTask(ENamedThreads::GameThread, ...)` to hop back. Rules: **don't touch UObjects** from worker threads (GC and most engine APIs are not thread safe) unless the API says so; copy the data you need, compute, then apply results on the game thread. Use `FCriticalSection`/`FScopeLock` or lock-free queues (`TQueue`) for shared state.

</details>

#### What runs on worker threads already, so you don't have to?

<details>
<summary>Answer</summary>

Rendering (render and RHI threads), physics simulation (Chaos runs its solver on task threads), parts of animation evaluation (**parallel anim evaluation** and thread-safe anim updates), audio mixing (audio render thread), asset loading and decompression (async loading thread, IoStore), navmesh tile generation, Niagara simulation, and many engine systems through the Tasks graph. Knowing this helps you avoid accidentally serialising them, for example by reading back anim data on the game thread mid-frame or forcing synchronous loads.

</details>

### 20. Mass and data-oriented design

#### What is Mass, and when would you use it?

<details>
<summary>Answer</summary>

**MassEntity** is Unreal's data-oriented ECS: entities are IDs, data lives in **fragments** stored in archetype chunks, and **processors** iterate over fragments in tight, cache-friendly loops, optionally in parallel. Mass powers crowds and traffic (as in the City Sample) with LOD that switches representation (full actor up close, instanced mesh far away). Use it for **thousands of similar agents** where per-actor overhead dominates; keep regular actors for unique, complex gameplay objects. It's more complex to author, so don't reach for it for 50 enemies.

</details>

#### What does "data-oriented" mean in practice, even without Mass?

<details>
<summary>Answer</summary>

Organise code around how **data is accessed**, not around object identity: keep hot data contiguous (arrays of structs or structs of arrays), process many items in one loop instead of many virtual calls on many objects, avoid pointer chasing and per-item allocation, and separate rarely used (cold) data. In Unreal that can be as simple as a manager component that updates 500 projectiles in one `TArray` with traces and one instanced mesh, instead of 500 projectile actors each ticking. Measure the gain: it's usually CPU cache behaviour that wins.

</details>

## Part IV — Multiplayer, tools and pipeline

### 21. Replication

#### Explain authority and the network roles.

<details>
<summary>Answer</summary>

Unreal is **server-authoritative**. `GetLocalRole()` on the server is `ROLE_Authority`. On clients, the locally controlled pawn is `ROLE_AutonomousProxy` (it predicts its own movement), and everyone else's actors are `ROLE_SimulatedProxy` (they follow replicated state). `HasAuthority()` asks "am I the server for this actor?" (or a standalone game). `IsLocallyControlled()` asks "is this the pawn the local player controls?". Gameplay decisions (damage, pickups, scoring) happen with authority; clients predict and play cosmetics.

</details>

#### Replicated properties vs RPCs: when do you use which?

<details>
<summary>Answer</summary>

**Replicated properties** carry **state**: Health, ammo, door open. They're reliable eventually (the latest value arrives), work for late joiners and players who come into relevance later, and `OnRep_` functions react to changes. **RPCs** carry **events**: a Server RPC for "I want to fire", a Multicast for a one-off explosion effect. Multicasts are not seen by clients who join or become relevant later, so anything that must persist belongs in a property. Mark RPCs Reliable only when losing them breaks gameplay, since reliable RPC buffers can overflow and disconnect.

</details>

#### Why can't a client call a Server RPC on a door in the level?

<details>
<summary>Answer</summary>

Server RPCs only work on actors the client **owns** (its PlayerController, its possessed Pawn, its PlayerState, or actors whose owner chain leads to its connection). The door has no owning connection, so the RPC is dropped (with a warning). Route it through something you own: the player character calls a Server RPC "Interact(Door)", and the server validates distance and calls the door's function with authority, which then replicates the open state.

</details>

### 22. Relevancy, bandwidth and scaling

#### How does Unreal decide what to send to each client?

<details>
<summary>Answer</summary>

Each net update, the server considers replicated actors per connection: **relevancy** (by `NetCullDistanceSquared`, `bAlwaysRelevant`, `bOnlyRelevantToOwner`, or custom `IsNetRelevantFor`), **priority** (`NetPriority`, boosted for actors not sent for a while), and **`NetUpdateFrequency`**, then serialises changed properties within the bandwidth budget. **Dormancy** stops checking actors that rarely change. The **Replication Graph** and the newer **Iris** replication system replace per-actor brute force with spatial and grouped filtering to scale to large player counts. Tools: Network Insights and `stat net`.

</details>

#### How do you reduce bandwidth for a property that changes every frame?

<details>
<summary>Answer</summary>

Ask whether it must replicate at all: can clients derive it (from movement, from a start time and rate)? If it must, **quantise** it (`FVector_NetQuantize`, byte-packed angles, custom `NetSerialize`), lower the actor's `NetUpdateFrequency` or use adaptive frequency, replicate to the owner only when only they need it (`COND_OwnerOnly`, `COND_SkipOwner`), and replicate a compact event (start time + seed) instead of a stream of values. Fast Array Serializer for arrays so only changed entries are sent. Measure with Network Insights.

</details>

### 23. Editor tooling

#### How would you build a tool to help designers place spawn points?

<details>
<summary>Answer</summary>

Depending on scope: an actor with `CallInEditor` functions and `OnConstruction` for previews (cheap); an **Editor Utility Widget** (UMG-based panel with Blueprints or Python calling editor subsystems) for batch operations; a custom **Details panel customisation** (`IDetailCustomization`) or a **component visualiser** for viewport handles; a full **Editor Mode** for heavy interactive tooling. Use Editor-only modules (`Type: Editor` in the `.uplugin`) so tool code doesn't ship, and `UEditorActorSubsystem`/`UEditorAssetSubsystem` for scripted edits with undo (`FScopedTransaction`).

</details>

#### What is Python used for in Unreal?

<details>
<summary>Answer</summary>

The **Python Editor Script Plugin** exposes reflected editor APIs to Python for **pipeline automation**: batch-importing assets, renaming and validating content, setting up materials, generating levels, running checks in CI. It's editor-only; it doesn't run in packaged games. It often pairs with **Editor Utility Widgets** for buttons and with data validation rules (`UEditorValidatorBase`) to enforce naming and budgets on submit.

</details>

#### How do you make an editor tool safe for a team?

<details>
<summary>Answer</summary>

Wrap changes in `FScopedTransaction` and call `Modify()` on objects before changing them, so **undo** works; mark packages dirty properly so changes save (and check out from source control through the editor's revision control API); validate input and show progress for batch operations (`FScopedSlowTask`); keep it editor-only so it never ships; and add **data validators** so content made with the tool is checked on save or submit. A tool that silently corrupts content is worse than none.

</details>

### 24. Builds, cooking and source control

#### What does "cooking" mean?

<details>
<summary>Answer</summary>

**Cooking** converts editor-format assets into platform-specific runtime formats: compressing textures for the target GPU format, compiling shaders for the platform's shader models, stripping editor-only data, and including only what's referenced from the maps and primary assets you list. Output goes into **pak/IoStore** containers, optionally split into chunks. Packaging = build code + cook content + stage + archive, all driven by **BuildCookRun** in UAT. Cooking is where missing references, oversized content and shader permutation explosions show up.

</details>

#### How do teams avoid conflicts on binary assets?

<details>
<summary>Answer</summary>

Blueprints, maps and most assets are binary, so they can't be merged. Teams use **Perforce** (or Unreal Revision Control/Git LFS with locking) with **exclusive checkout** so only one person edits an asset at a time, **One File Per Actor** with World Partition so level edits touch separate files, small focused Blueprints, and logic in C++ (which merges). Clear ownership of assets and frequent small submits help, and the editor's **Diff** tool shows Blueprint changes visually.

</details>

#### How would you set up CI for an Unreal project?

<details>
<summary>Answer</summary>

A build machine (or Horde, Epic's build system, or Jenkins/TeamCity/GitHub Actions with self-hosted runners) that syncs on each change, compiles the editor and game targets, runs **automation tests** headless, runs data validation, and periodically does a full **BuildCookRun** to produce packaged builds for QA. Use a **shared DDC** (Derived Data Cache) and build caching to keep times reasonable, archive symbols per build, and gate submits with preflight builds so broken C++ or content doesn't land.

</details>

### 25. Testing and debugging

#### How do you test gameplay code in Unreal?

<details>
<summary>Answer</summary>

Keep rules in plain C++ or UObjects that don't need a world, and cover them with **Automation Specs** or the low-level test framework. Use **Functional Tests** (actors in a dedicated test map) for scenarios that need physics, AI or levels, run from Session Frontend or headless in CI with `-nullrhi`. **Gauntlet** launches packaged builds on devices for smoke and performance tests. Add **data validation** to catch broken content early. Most bugs in Unreal games come from content and timing, so automated playthroughs and replay-based checks pay off.

</details>

#### A crash happens only in the packaged Shipping build. How do you investigate?

<details>
<summary>Answer</summary>

Get **symbols** (keep the `.pdb`s for each build) and the crash report or minidump, then open it in Visual Studio with matching symbols. Reproduce in **Test** config (closer to Shipping but with logging) or Shipping with logging enabled. Common causes: uninitialised members (Development often hides them), assets missing from the cook (loaded by string path, never referenced), editor-only code paths (`WITH_EDITOR`), timing differences from faster code, and `check()`s compiled out so a later crash appears elsewhere. Address sanitizer builds and `-stompmalloc` help with memory corruption.

</details>

## Part V — Design and coding rounds

### 26. Designing an inventory

#### Design an inventory system for a multiplayer survival game.

<details>
<summary>Answer</summary>

- **Data**: item definitions as `UPrimaryDataAsset`s (name, icon, max stack, soft mesh reference), found through the Asset Manager. Instances as a small struct `FItemStack { ItemDef, Count, DurabilityOrGuid }`.
- **Storage**: a `UInventoryComponent` on the player and on containers, holding a `TArray<FItemStack>` via a **Fast Array Serializer** (`FFastArraySerializer`), so only changed entries replicate and clients get per-item add/change/remove callbacks.
- **Authority**: all mutations on the server (Server RPCs from the owning player with validation: distance to container, item exists, space available).
- **UI**: widgets bind to the component's `OnInventoryChanged` delegate; never write to inventory from UI.
- **Persistence**: serialise stacks (item primary asset ID + counts) into a SaveGame or backend.
- **Extensibility**: item behaviour through fragments or gameplay tags rather than a deep `UItem` subclass tree.

</details>

#### How would you prevent item duplication exploits?

<details>
<summary>Answer</summary>

Keep every mutation **server-side** and **atomic**: a move between containers removes from one and adds to the other in one server function, validated (the item exists in the source, quantities are positive, the player can reach both containers). Never trust client-sent counts or item IDs without checking ownership. Give unique items a GUID and check for duplicates. Persist with transactions so a crash mid-trade can't save one side. Log trades for auditing and rate-limit RPCs.

</details>

### 27. Designing a weapon system

#### How would you structure weapons so designers can add new ones without code?

<details>
<summary>Answer</summary>

A C++ `AWeapon` (or a weapon component plus GAS abilities) implements the generic mechanics: fire modes, ammo, spread, recoil, trace or projectile spawning, with hooks (`BlueprintNativeEvent`s) for cosmetics. Each weapon is a **Data Asset** or a Blueprint subclass that only sets data: damage, fire rate, magazine size, projectile class, montages, sounds, Niagara systems, a recoil curve. Firing goes through a Gameplay Ability with a Gameplay Effect for damage, so buffs and resistances just work. Designers create new weapons by duplicating data assets; programmers add new *behaviours* (charge-up, beam) as new fire-mode classes.

</details>

#### Projectile actors or traces for bullets?

<details>
<summary>Answer</summary>

**Hitscan traces** for fast bullets (rifles, pistols): instant, cheap, easy to validate on the server and to lag-compensate. **Projectiles** for slow, visible or ballistic shots (rockets, arrows, grenades) where travel time matters. For many fast-but-not-instant bullets (bullet drop at long range), a manager that steps simulated bullets with sweeps each frame and draws them with Niagara avoids thousands of actors. In multiplayer, projectiles are often spawned on the client for immediate feedback and reconciled with the server's authoritative one.

</details>

### 28. Coding round: object pool

#### Implement a simple actor pool.

<details>
<summary>Answer</summary>

```cpp
USTRUCT()
struct FActorPoolList
{
    GENERATED_BODY()
    UPROPERTY() TArray<TObjectPtr<AActor>> Actors;
};

UCLASS()
class UActorPool : public UWorldSubsystem
{
    GENERATED_BODY()
public:
    template <typename T>
    T* Acquire(TSubclassOf<T> Class, const FTransform& Where)
    {
        TArray<TObjectPtr<AActor>>& Free = Pools.FindOrAdd(Class).Actors;
        AActor* Actor = nullptr;
        while (!Actor && Free.Num() > 0)
        {
            Actor = Free.Pop();
            if (!IsValid(Actor)) Actor = nullptr;      // destroyed while pooled
        }
        if (!Actor)
        {
            Actor = GetWorld()->SpawnActor<T>(Class, Where);
        }
        else
        {
            Actor->SetActorTransform(Where, false, nullptr, ETeleportType::TeleportPhysics);
            Actor->SetActorHiddenInGame(false);
            Actor->SetActorEnableCollision(true);
            Actor->SetActorTickEnabled(true);
        }
        return Cast<T>(Actor);
    }

    void Release(AActor* Actor)
    {
        Actor->SetActorHiddenInGame(true);
        Actor->SetActorEnableCollision(false);
        Actor->SetActorTickEnabled(false);
        Pools.FindOrAdd(Actor->GetClass()).Actors.Push(Actor);
    }

private:
    UPROPERTY() TMap<TObjectPtr<UClass>, FActorPoolList> Pools;
};
```

Talking points: the pool is a **world subsystem** so its lifetime matches the world; `UPROPERTY` containers keep pooled actors visible to the GC; nested containers aren't allowed in a UPROPERTY, so the inner array is wrapped in a USTRUCT; pooled actors need a reset hook (an interface with `OnAcquired`/`OnReleased`) for their own state, and projectile movement must be reset too.

</details>

#### How would you test the pool?

<details>
<summary>Answer</summary>

Pure logic tests are hard because it needs a world, so use an **Automation Spec** or functional test that creates a test world (`FAutomationEditorCommonUtils::CreateNewMap` in editor context, or a functional test map). Check that `Acquire` reuses a released actor (same pointer), that released actors are hidden with collision and tick off, that acquiring from an empty pool spawns a new one, and that an actor destroyed while pooled is skipped. Also run a soak test that acquires and releases thousands of times and watch memory in Insights.

</details>

### 29. Coding round: health component

#### Write a reusable, Blueprint-friendly health component.

<details>
<summary>Answer</summary>

```cpp
DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FOnHealthChanged, float, NewHealth, float, Delta);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnDied, AActor*, Killer);

UCLASS(ClassGroup = (Game), meta = (BlueprintSpawnableComponent))
class UHealthComponent : public UActorComponent
{
    GENERATED_BODY()
public:
    UHealthComponent() { SetIsReplicatedByDefault(true); }

    UPROPERTY(BlueprintAssignable) FOnHealthChanged OnHealthChanged;
    UPROPERTY(BlueprintAssignable) FOnDied OnDied;

    UFUNCTION(BlueprintCallable) void ApplyDamage(float Amount, AActor* Causer)
    {
        if (!GetOwner()->HasAuthority() || Amount <= 0.f || IsDead()) return;
        const float Old = Health;
        Health = FMath::Clamp(Health - Amount, 0.f, MaxHealth);
        OnHealthChanged.Broadcast(Health, Health - Old);
        if (IsDead()) OnDied.Broadcast(Causer);
    }
    UFUNCTION(BlueprintPure) bool IsDead() const { return Health <= 0.f; }

protected:
    virtual void BeginPlay() override
    {
        Super::BeginPlay();
        if (GetOwner()->HasAuthority()) Health = MaxHealth;
    }
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override
    {
        Super::GetLifetimeReplicatedProps(Out);
        DOREPLIFETIME(UHealthComponent, Health);
    }
    UFUNCTION() void OnRep_Health(float Old) { OnHealthChanged.Broadcast(Health, Health - Old); }

    UPROPERTY(EditDefaultsOnly, meta = (ClampMin = 1)) float MaxHealth = 100.f;
    UPROPERTY(ReplicatedUsing = OnRep_Health, VisibleInstanceOnly) float Health = 100.f;
};
```

Talking points: changes only on the server; clients get the same event through `OnRep_` (which can take the previous value as a parameter); death is idempotent; UI and audio subscribe to delegates instead of polling; the owner reacts to `OnDied` (ragdoll, respawn) so the component stays reusable. In a GAS project, Health would be an attribute instead.

</details>

### 30. Behavioural and portfolio questions

#### Tell me about a performance problem you solved.

<details>
<summary>Answer</summary>

Use a **situation, measurement, action, result** structure, with numbers: "Our open-world level dropped to 45 fps on PS5 in the market area. `stat unit` showed the game thread at 24 ms. An Insights trace showed 300 NPC Blueprints ticking a distance check and skeletal mesh animation updating off-screen. I moved the check to a timer-driven manager in C++, enabled URO and visibility-based anim ticking, and used the significance manager to drop distant NPCs to 10 Hz. Game thread went to 11 ms and we held 60 fps." Interviewers want evidence you **measured first** and understood *why* the fix worked.

</details>

#### What would you put in a portfolio for an Unreal gameplay programmer role?

<details>
<summary>Answer</summary>

Two or three **small, finished, polished** projects with playable builds and short videos, each focused on what the role needs: a responsive character with custom movement, an ability or combat system (ideally networked, tested with two clients), AI with Behaviour Trees or State Trees, or editor tooling. Show **C++**, not only Blueprints, with clean source on GitHub and a README explaining architecture, the C++/BP split and what you'd improve. Mods, game jam entries and any shipped work with your specific contributions are strong signals. Be ready to walk through the code.

</details>

## References

- [Unreal Engine documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine) and [Epic C++ coding standard](https://dev.epicgames.com/documentation/en-us/unreal-engine/epic-cplusplus-coding-standard-for-unreal-engine)
- [Gameplay Framework](https://dev.epicgames.com/documentation/en-us/unreal-engine/gameplay-framework-in-unreal-engine) and [Networking overview](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-overview-for-unreal-engine)
- [Gameplay Ability System](https://dev.epicgames.com/documentation/en-us/unreal-engine/gameplay-ability-system-for-unreal-engine) and the community [GASDocumentation](https://github.com/tranek/GASDocumentation)
- [Unreal Insights](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-insights-in-unreal-engine) and Epic's performance and profiling guides
- The **Lyra Starter Game** sample: a reference architecture for modular gameplay, GAS and UI
- *Game Programming Patterns* by Robert Nystrom
