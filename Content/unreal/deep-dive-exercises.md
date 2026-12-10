# Unreal Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. Answers assume Unreal Engine 5.8.

## lecture-01

### Why does this property never appear in the Details panel or get saved?

```cpp
UCLASS()
class AMyTurret : public AActor
{
    GENERATED_BODY()
    float FireRate = 2.0f;
};
```

- [ ] `float` can't be reflected.
- [x] It has no `UPROPERTY()` macro, so the Unreal Header Tool generates no `FProperty` for it.
- [ ] Actors can't have default values.
- [ ] It needs to be `public`.

Reflection only knows members UHT sees through macros. Add `UPROPERTY(EditAnywhere)` to make it editable, serialized and visible to Blueprints and the GC.

### Where do default values set in a `UCLASS` constructor live at runtime?

- [ ] In every instance, but not anywhere else.
- [x] In the Class Default Object, which new instances copy their defaults from.
- [ ] In the `.generated.h` file.
- [ ] In the project's `DefaultGame.ini`.

The constructor runs once to build the CDO. Spawned objects start as copies of their archetype (the CDO or a template), and serialization stores only values that differ from it.

## lecture-02

### Why is this pointer dangerous?

```cpp
UCLASS()
class UInventory : public UObject
{
    GENERATED_BODY()
    UItem* Equipped;   // no UPROPERTY
};
```

- [ ] Raw pointers can't point at UObjects.
- [x] The GC can't see the reference, so the item may be collected and `Equipped` left dangling.
- [ ] It will leak: the item is never collected.
- [ ] It doesn't compile without `TObjectPtr`.

The collector traces only reflected references (or ones reported through `AddReferencedObjects`). Mark it `UPROPERTY()` and prefer `TObjectPtr<UItem>`.

### An actor was destroyed this frame. What does `IsValid(Actor)` return?

- [ ] `true` until the next garbage collection.
- [x] `false`: destruction marks it as garbage immediately, even before memory is freed.
- [ ] It crashes because the pointer is dangling.
- [ ] `true`, because the pointer isn't null.

`IsValid` checks for null and for the garbage flag. The memory is reclaimed later by GC, which also nulls reflected references to it.

## lecture-03

### You want a component's tick to run after physics has finished for the frame. Which tick group?

- [ ] `TG_PrePhysics`
- [ ] `TG_DuringPhysics`
- [x] `TG_PostPhysics`
- [ ] `TG_StartPhysics`

`TG_PostPhysics` runs after the physics simulation completes, so rigid bodies have their final positions for the frame (useful for cameras following physics objects or reading results).

### How do you make actor B tick after actor A every frame?

- [ ] Spawn B after A.
- [x] `B->AddTickPrerequisiteActor(A)`.
- [ ] Give B a higher `TickInterval`.
- [ ] Put both in the same level.

Spawn order doesn't define tick order. Tick prerequisites (or different tick groups) express real dependencies to the tick task manager.

## lecture-04

### You move an asset in the Content Browser. What is left at the old path?

- [ ] Nothing: all referencers are rewritten instantly.
- [x] A redirector that points to the new path, until you fix up redirectors.
- [ ] A copy of the asset.
- [ ] A broken reference error.

Referencing packages store paths. A `UObjectRedirector` at the old path keeps unloaded referencers working; "Update Redirector References" resaves them and deletes it.

### What does cooking remove from packages?

- [ ] All Blueprints.
- [ ] Textures above 2K.
- [x] Editor-only data, and it converts assets into platform-specific formats.
- [ ] Nothing: cooked and editor packages are identical.

Cooking strips `WITH_EDITORONLY_DATA` content, compiles shaders for the target platform, compresses textures to platform formats and writes IoStore containers.

## lecture-05

### `UPROPERTY() UTexture2D* Icon;` on a Blueprint class that's always loaded. What's the consequence?

- [ ] The texture loads only when you first read `Icon`.
- [x] The texture is a hard reference: it loads whenever the class does, and stays loaded.
- [ ] The texture is never cooked.
- [ ] The reference is cleared on level change.

Hard references pull their targets into memory with the referencer. Use `TSoftObjectPtr<UTexture2D>` and load it asynchronously when needed.

### What keeps an asset loaded through `FStreamableManager::RequestAsyncLoad` alive?

- [ ] Nothing: it's collected at the next GC.
- [x] The returned `FStreamableHandle`, while you hold it (or a hard reference you store).
- [ ] The soft object path.
- [ ] The asset registry.

The handle roots the loaded objects. Release it, or let it go out of scope, and they become eligible for GC unless something else references them.

## lecture-06

### Which code can safely run inside `ParallelFor`?

- [ ] Spawning an actor per index.
- [ ] Calling a Blueprint event per index.
- [x] Writing results into element `i` of a pre-sized `TArray<float>`.
- [ ] Adding elements to a shared `TArray` without a lock.

Most UObject operations must stay on the game thread. Independent writes to distinct, pre-allocated elements need no synchronisation; growing a shared array does.

### What does a `UE::Tasks::FPipe` give you?

- [ ] A dedicated thread for each task.
- [x] Tasks launched into it run one at a time, in order, on worker threads, so they can share state without locks.
- [ ] A way to run tasks on the GPU.
- [ ] Parallel execution of all tasks in it.

A pipe serialises its tasks without reserving a thread, which is cheaper than a dedicated thread and simpler than locking the shared data.

## lecture-07

### Why does async physics with a fixed timestep make network prediction easier?

- [ ] It runs physics on the server only.
- [x] Every machine advances physics in the same fixed steps, regardless of frame rate, so states can be compared and replayed by step number.
- [ ] It disables collisions between players.
- [ ] It makes physics deterministic across all CPUs automatically.

With variable steps, two machines simulate different deltas and diverge. Fixed steps decoupled from rendering make results reproducible and comparable per frame number.

### With substepping on, max substep delta 1/60 s and a 1/20 s frame, how many physics steps run?

- [ ] 1
- [x] 3
- [ ] 20
- [ ] 60

The frame's 0.05 s is split into steps no longer than 1/60 s: 3 substeps, subject to the max substeps setting.

## lecture-08

### After the server corrects a client's position, what does the client do?

- [ ] Ignores the correction until the next input.
- [ ] Teleports to the server position and drops its unacknowledged moves.
- [x] Resets to the corrected state and replays its unacknowledged saved moves on top of it.
- [ ] Sends its position to the server again.

Replaying keeps the inputs the player already made while adopting the server's authoritative state, so the correction is as small as possible.

### Why do other players' characters (simulated proxies) look smooth even though updates arrive at 10–30 Hz?

- [ ] They are simulated with full physics on each client.
- [x] The client interpolates their mesh between replicated updates (simulated proxy smoothing).
- [ ] The server sends their input every frame.
- [ ] They run at a lower frame rate.

Simulated proxies don't predict input; they receive positions periodically and smooth the visual mesh between them.

## lecture-09

### What does setting an actor to dormant do?

- [ ] Destroys it on clients.
- [x] Stops the server from comparing its properties for replication until it's flushed or woken.
- [ ] Hides it from rendering.
- [ ] Makes it replicate every frame.

Property comparison is a major server cost. Dormant actors skip it; call `FlushNetDormancy()` after changing them so clients receive the update.

### How does the server know which replicated properties changed?

- [ ] Every property is sent every update.
- [x] It compares current values with shadow state (the last values sent to each connection).
- [ ] Setters automatically send the change.
- [ ] The client asks for the values it needs.

Shadow state records what each connection last received, so only differences are serialised. Push-model replication (`MARK_PROPERTY_DIRTY`) avoids comparing unchanged properties.

## lecture-10

### Which Gameplay Effect duration type applies a permanent change to an attribute's base value?

- [x] Instant
- [ ] Has Duration
- [ ] Infinite
- [ ] Periodic Infinite

Instant effects modify the base value once (damage, healing). Duration and infinite effects add temporary modifiers to the current value, which are removed when the effect ends.

### Why does a client-predicted ability carry a prediction key?

- [ ] To encrypt the RPC.
- [x] So the server can confirm or reject what the client predicted, and the client can roll back effects tied to that key.
- [ ] To choose which ability to activate.
- [ ] To replicate the ability's cooldown to other clients.

The key ties predicted side effects (costs, effects, tags, cues) to one activation, so they can be reconciled with the server's decision.

## lecture-11

### You change a static mesh component's material at runtime. When does the renderer see it?

- [ ] Immediately, from the game thread.
- [x] When the component's render state is marked dirty and its scene proxy is updated at the end of the frame.
- [ ] Only after reloading the level.
- [ ] Only in cooked builds.

The render thread never reads game-thread components directly. Changes mark render state dirty; the engine then recreates or updates the proxy and its cached mesh draw commands.

### What does the Render Dependency Graph do with a pass whose output nothing reads?

- [ ] Executes it anyway.
- [x] Culls it, so it never runs on the GPU.
- [ ] Runs it on the CPU instead.
- [ ] Throws an error.

Because passes declare their inputs and outputs, RDG can drop passes that don't contribute, allocate transient textures and insert barriers automatically.

## lecture-12

### Why does Nanite render many tiny triangles in software?

- [ ] Because GPUs can't draw triangles smaller than a pixel.
- [x] Because hardware rasterisers work on 2×2 quads and waste most of the work on pixel-sized triangles; a compute rasteriser is faster there.
- [ ] Because it needs to run on CPUs without GPUs.
- [ ] Because software rasterisation supports translucency.

Nanite picks hardware rasterisation for larger triangles and its compute-shader rasteriser for tiny ones, writing both into the visibility buffer.

### Why are Virtual Shadow Maps cheap enough to be 16k × 16k?

- [ ] They are compressed to 1 bit per texel.
- [x] Only the pages needed for visible pixels are rendered, and unchanged pages are cached between frames.
- [ ] They are rendered at a quarter of the resolution.
- [ ] They only cover the area near the camera.

The map is virtual: most pages are never allocated. Moving objects invalidate only the pages they touch, so static scenery isn't re-rendered every frame.

## lecture-13

### Why can Mass simulate thousands of crowd agents that would be too costly as Actors?

- [ ] It skips collision for every agent.
- [x] Agents are entities with plain fragments stored in chunks, processed in batches by processors, without per-actor tick and UObject overhead.
- [ ] It runs all agents on the GPU.
- [ ] Agents are only simulated on the server.

Data-oriented storage keeps fragments contiguous, processors run in parallel over chunks, and Mass LOD switches distant agents to cheap representations.

### At 60 fps, animation and physics already use 9 ms of the game thread. How much is left for gameplay code?

- [ ] 16.67 ms
- [x] About 7.7 ms
- [ ] 9 ms
- [ ] 0 ms: 9 ms already exceeds the budget.

16.67 − 9 ≈ 7.7 ms, before leaving headroom for spikes. Budgets per system make these trade-offs explicit.
