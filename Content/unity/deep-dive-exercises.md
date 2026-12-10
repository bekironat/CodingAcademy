# Unity Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. In "Predict the output" exercises, ` / ` separates lines of output. Answers assume Unity 6 (6000.x).

## lecture-01

### Predict the output

```csharp
var go = new GameObject("Probe");
Object.DestroyImmediate(go);
object asObject = go;
Debug.Log($"{go == null} {asObject == null} {go is null}");
```

- [ ] `True True True`
- [x] `True False False`
- [ ] `False False False`
- [ ] `True True False`

`UnityEngine.Object` overloads `==` to also check whether the native object is gone, so `go == null` is true. Comparing as `object`, or with `is null`, only checks the C# reference, which still points at the managed wrapper.

### Why is reading `transform.position` in a tight loop slower than reading a local `Vector3`?

- [ ] Because `Vector3` is a class.
- [x] Because each access is an interop call into native code that returns a copy of the native Transform's data.
- [ ] Because it allocates garbage every call.
- [ ] Because the getter is only valid in `Update`.

The position lives in the native Transform. Every property access crosses the managed/native boundary. Cache it in a local, or use `TransformAccessArray` in jobs for bulk work.

## lecture-02

### In which order does Unity call these during one frame?

- [ ] `Update`, `FixedUpdate`, `LateUpdate`
- [x] `FixedUpdate` (zero or more times), `Update`, `LateUpdate`
- [ ] `LateUpdate`, `Update`, `FixedUpdate`
- [ ] `Update`, `LateUpdate`, then `FixedUpdate` on a separate thread

The player loop runs the fixed-update phase first, as many times as the time accumulator allows (possibly zero), then `Update`, then `LateUpdate`, then rendering.

### The game stalls for 0.5 s with `fixedDeltaTime = 0.02` and Maximum Allowed Timestep = 0.1. How many `FixedUpdate` calls run in the next frame?

- [ ] 25
- [x] 5
- [ ] 1
- [ ] 0

The maximum allowed timestep caps how much simulated time one frame may consume: 0.1 s ÷ 0.02 s = 5 steps. The rest is dropped, which prevents the "spiral of death" where catching up makes the next frame even slower.

## lecture-03

### You rename a texture in Finder and lose its `.meta` file. What breaks?

- [ ] Nothing: Unity finds assets by file name.
- [x] Every reference to it: a new `.meta` gets a new GUID, so existing PPtrs point to a GUID that no longer exists.
- [ ] Only the import settings revert to defaults.
- [ ] The texture is deleted from the project.

References are stored as `{fileID, guid}`. The GUID lives in the `.meta` file, so moving or renaming inside the Editor (which keeps the `.meta`) is safe, while losing the `.meta` breaks every reference.

### What is stored in the `Library/` folder?

- [ ] Your source assets.
- [ ] The scenes and prefabs you author.
- [x] Import results and caches the Editor can regenerate from `Assets/` and `.meta` files.
- [ ] Your project settings.

Importers convert source files into engine-ready artifacts in `Library/`. It's safe to delete (it will reimport) and should not be committed to version control.

## lecture-04

### Why can code using `MakeGenericMethod` with a new value-type argument fail on IL2CPP but work in the Editor?

- [ ] IL2CPP doesn't support reflection at all.
- [x] IL2CPP compiles ahead of time, so a generic instantiation created only at runtime may have no generated code.
- [ ] The Editor uses a different C# version.
- [ ] Value types can't be generic arguments in IL2CPP.

The Editor runs Mono with a JIT, which can compile any instantiation on demand. IL2CPP must have generated C++ for every instantiation at build time; share-able reference-type instantiations work, but value-type ones discovered only at runtime may not.

### What does disabling Domain Reload in Enter Play Mode Options mean for your code?

- [ ] Scripts are never recompiled.
- [x] Static fields keep their values between play sessions, so you must reset them yourself.
- [ ] The scene isn't reloaded.
- [ ] `Awake` is no longer called.

Entering play mode becomes much faster, but statics and static event subscriptions survive. Reset them in a method marked `[RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]`.

## lecture-05

### Why does Unity's Boehm GC make allocation spikes during gameplay so costly?

- [ ] It runs on the GPU.
- [x] It is non-generational, so each collection marks the whole managed heap, not just young objects.
- [ ] It compacts the heap on every collection.
- [ ] It only runs when the scene changes.

Without generations there's no cheap young-only collection. Each GC scans everything reachable, so frame time spikes grow with heap size. Incremental mode spreads the marking but doesn't reduce the work.

### Which keeps a large texture in memory after you unload its scene?

- [ ] A `[SerializeField]` on a component in the unloaded scene.
- [x] A static field that still references the texture.
- [ ] The texture's `.meta` file.
- [ ] A `using` directive for `UnityEngine`.

A static reference is a GC root. As long as it points at the texture, neither the managed wrapper nor the native texture memory can be released, even by `Resources.UnloadUnusedAssets`.

## lecture-06

### Predict the output

```csharp
IEnumerator Start()
{
    Debug.Log("A");
    yield return null;
    Debug.Log("B");
}

void Update() => Debug.Log("U");
```

(First two frames of the object's life.)

- [ ] `A / B / U / U`
- [ ] `A / U / B / U`
- [ ] `U / A / U / B`
- [x] `A / U / U / B`

`Start` runs before the first `Update` and logs `A`, then frame 1's `Update` logs `U`. `yield return null` resumes the coroutine in the next frame after all `Update` calls, so frame 2 logs `U` and then `B`.

### An `async` method awaits `Awaitable.WaitForSecondsAsync(5)` and the GameObject is destroyed after 1 s. What prevents the method from touching the destroyed object?

- [ ] Nothing is needed: Unity stops all async methods on destroy.
- [x] Passing `destroyCancellationToken`, which is cancelled on destroy and makes the await throw `OperationCanceledException`.
- [ ] Calling `StopAllCoroutines()`.
- [ ] Using `async void` instead of `async Awaitable`.

Unlike coroutines, async methods aren't tied to the MonoBehaviour. The token is the per-object switch that ends them when the object goes away.

## lecture-07

### Why can a fast bullet pass through a thin wall?

- [ ] The wall's collider is too large.
- [x] With discrete collision detection, the bullet is checked only at its positions at each step, and it can be past the wall by the next one.
- [ ] Rigidbody interpolation is turned on.
- [ ] Physics runs on the render thread.

Discrete detection tests overlaps at step positions only. Use continuous collision detection on the fast body, or raycast along the movement, to catch tunnelling.

### What does Rigidbody interpolation change?

- [ ] It makes the simulation more accurate.
- [ ] It runs physics in `Update` instead of `FixedUpdate`.
- [x] Only the rendered Transform: it is placed between the last two physics poses, so motion looks smooth at the cost of one step of latency.
- [ ] It makes physics deterministic across machines.

The simulation is unchanged. Interpolation hides the mismatch between the fixed physics rate and the variable frame rate.

## lecture-08

### What does the safety system report here?

```csharp
var data = new NativeArray<float>(1024, Allocator.TempJob);
var handle = new ScaleJob { Values = data }.Schedule(data.Length, 64);
data[0] = 1f;
handle.Complete();
data.Dispose();
```

- [ ] Nothing: `NativeArray` is thread-safe.
- [x] An exception: the main thread writes `data` while a scheduled job may be using it.
- [ ] A leak, because `TempJob` memory must be freed within one frame.
- [ ] A compile error: jobs can't take `NativeArray`.

The safety system tracks which jobs read or write each container. Touching it from the main thread before `handle.Complete()` is a race, and the Editor throws `InvalidOperationException`.

### Why must a job be a struct holding only blittable data and native containers?

- [ ] Because classes are slower to call.
- [x] So it can be copied to worker threads without managed references the GC or other threads might touch.
- [ ] Because Burst can only compile structs larger than 16 bytes.
- [ ] Because the job system runs on the GPU.

Jobs are copied into the scheduler and run on worker threads. Managed objects would bring GC and data-race problems, so jobs use unmanaged memory with explicit ownership.

## lecture-09

### What does `[NoAlias]` or Burst's aliasing analysis enable?

- [ ] Running the job on the main thread.
- [x] Vectorising loops that read one container and write another, because Burst knows they don't overlap.
- [ ] Removing bounds checks in release builds.
- [ ] Using managed arrays inside Burst jobs.

If the output might overlap the input, the compiler has to process one element at a time in order. Knowing they don't alias lets it load, compute and store several lanes at once.

### Which loop body is most likely to auto-vectorise in Burst?

- [ ] One that calls a virtual method per element.
- [ ] One that breaks out early when it finds a value.
- [x] `output[i] = input[i] * scale + offset;` over a `NativeArray<float>`.
- [ ] One that writes to `Debug.Log` every iteration.

Simple, branch-free arithmetic over contiguous data maps directly to SIMD lanes. Calls, early exits and side effects block vectorisation.

## lecture-10

### Why can 1,000 objects with different materials but the same shader variant still render efficiently with the SRP Batcher?

- [ ] It merges their meshes into one.
- [x] It keeps material and per-object data in persistent GPU buffers, so switching objects only binds an offset instead of re-uploading state.
- [ ] It skips objects that are far away.
- [ ] It draws them all with GPU instancing.

The SRP Batcher reduces the cost of each draw call, not their number: consecutive draws with the same shader variant avoid expensive SetPass state changes.

### Which technique draws thousands of copies of one mesh and material in one call?

- [ ] Static batching
- [ ] The SRP Batcher
- [x] GPU instancing
- [ ] Occlusion culling

Instancing submits the mesh once with a buffer of per-instance data (transforms, colours). Static batching instead combines meshes into larger ones at build time.

## lecture-11

### Why is overdraw especially costly on mobile?

- [ ] Mobile GPUs can't draw transparent objects.
- [x] The fragment shader runs again for each layer, and mobile GPUs have little fill-rate and bandwidth to spare.
- [ ] It increases the number of draw calls.
- [ ] It disables the SRP Batcher.

Every layer of transparent particles or UI shades the same pixels again. Tile-based GPUs keep a tile on chip, but fragment work still scales with layers.

### You add 4 independent `multi_compile` keywords, each with 2 options. How many variants can the shader have?

- [ ] 4
- [ ] 8
- [x] 16
- [ ] 32

Variants multiply: 2 × 2 × 2 × 2 = 16. Use `shader_feature` (which strips unused combinations from builds) where you can.

## lecture-12

### What happens when you add a component to one entity?

- [ ] Only that entity's memory grows in place.
- [x] It's a structural change: the entity moves to the chunk of a different archetype.
- [ ] All entities of the same archetype get the component too.
- [ ] Nothing until the next baking pass.

Chunks store one archetype each. Adding or removing a component changes the archetype, so the entity's data is copied to another chunk. Batch these through an `EntityCommandBuffer`.

### Why does iterating a component over its chunks run fast?

- [ ] Because entities are GameObjects underneath.
- [x] Because each component type is a contiguous array in the chunk, so the CPU streams through memory and caches prefetch well.
- [ ] Because systems run on the GPU.
- [ ] Because chunks are sorted by entity ID.

Structure-of-arrays layout means a system that reads `LocalTransform` touches only those bytes, contiguously, which also suits Burst and SIMD.

## lecture-13

### A game targets 90 Hz on a headset. What is the frame budget?

- [ ] 16.67 ms
- [x] 11.1 ms
- [ ] 8.33 ms
- [ ] 90 ms

1000 ms ÷ 90 ≈ 11.1 ms for CPU and GPU work, and in practice less, to leave headroom for spikes and thermal throttling.

### The Profiler shows the main thread waiting in `Gfx.WaitForPresentOnGfxThread`. What does that suggest?

- [ ] The game is CPU-bound on scripts.
- [x] The game is GPU-bound: the CPU is waiting for the GPU to finish the previous frame.
- [ ] The garbage collector is running.
- [ ] Physics is taking too long.

When the main thread waits on the render thread and GPU, optimising scripts won't help. Reduce GPU work: resolution, overdraw, shader cost, post-processing.
