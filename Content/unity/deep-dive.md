# Unity Deep Dive — How the Engine Really Works

Thirteen lectures on what happens underneath your MonoBehaviours: the native engine and its C# layer, the player loop, serialization, the scripting runtimes and garbage collector, physics stepping, the Job System and Burst, the render pipeline, shaders and ECS. For readers who finished the Introduction (or already ship Unity games) and want to reason about frame time and memory the way engine programmers do.

Targets **Unity 6** (6000.x) with URP, unless stated otherwise. The **C# Deep Dive** track covers the language and .NET runtime in more depth; this track focuses on what is specific to Unity.

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **Unity example** and **Walk through** | Runnable code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Tools and experiments to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** The Unity Manual and Scripting API describe supported behaviour. Engine internals (how the player loop is implemented, GC thresholds, batching heuristics) change between versions, and Unity's C++ source isn't public. Treat what you observe in the Profiler on one device and version as evidence about that setup, and re-measure after upgrades.

## Contents

- [Phase I — Engine architecture](#phase-i-engine-architecture) · Engine architecture
  - [01. Native engine, managed scripts](#lecture-01)
  - [02. The player loop and the anatomy of a frame](#lecture-02)
  - [03. Serialization and the asset pipeline](#lecture-03)
- [Phase II — The scripting runtime](#phase-ii-the-scripting-runtime) · The scripting runtime
  - [04. Mono, IL2CPP and the move to CoreCLR](#lecture-04)
  - [05. Memory: the managed heap, native memory and leaks](#lecture-05)
  - [06. Coroutines and Awaitable, inside](#lecture-06)
- [Phase III — Simulation at scale](#phase-iii-simulation-at-scale) · Simulation at scale
  - [07. Physics stepping, interpolation and determinism](#lecture-07)
  - [08. The Job System and native containers](#lecture-08)
  - [09. Burst and SIMD](#lecture-09)
- [Phase IV — Rendering and data-oriented design](#phase-iv-rendering-and-data-oriented-design) · Rendering and data-oriented design
  - [10. The Scriptable Render Pipeline and batching](#lecture-10)
  - [11. Shaders and the GPU](#lecture-11)
  - [12. Entities: archetypes, chunks and systems](#lecture-12)
  - [13. Frame-time engineering](#lecture-13)

## Phase I — Engine architecture

<a id="lecture-01"></a>
### Lecture 01 — Native engine, managed scripts

#### You will be able to

- Describe how a `UnityEngine.Object` is split between C++ and C#.
- Explain the cost of crossing the managed/native boundary and identify calls that cross it.
- Explain Unity's custom null semantics from the object model.

#### Why this matters

Your C# scripts don't run the engine; they steer a C++ engine through a binding layer. Most Unity-specific surprises (fake null, slow `GetComponent` in loops, properties that allocate, objects you can't `new`) follow from this split. Knowing where the boundary is tells you which calls are cheap and which aren't.

#### Key definitions

- **Native object**: the C++ object that holds a component's real state (a Transform's position, a Rigidbody's PhysX actor).
- **Managed wrapper**: the C# object (`UnityEngine.Object`) holding a pointer (`m_CachedPtr`) to the native object.
- **Instance ID**: an integer identifying a native object, used by serialization and `GetInstanceID()`.
- **Binding / interop call**: a C# method or property implemented in native code (`extern` with `[FreeFunction]`/`[NativeMethod]` bindings), crossing from managed to native.
- **Marshalling**: converting arguments and return values across that boundary, such as copying a `Vector3[]` or creating a string.

#### How it works

```text
   C# (managed heap)                         C++ (native engine)
 ┌─────────────────────────┐             ┌──────────────────────────────┐
 │ Rigidbody (wrapper)     │  m_CachedPtr│ Rigidbody component          │
 │  m_CachedPtr ───────────┼────────────►│  PhysX actor, mass, flags... │
 └─────────────────────────┘             │  owned by GameObject         │
                                         └──────────────────────────────┘
```

- `AddComponent`, `Instantiate` and scene loading create the native object first, then the managed wrapper. Your fields live in the wrapper; engine state lives natively.
- Most properties of engine types (`transform.position`, `rigidbody.linearVelocity`, `renderer.enabled`) are **calls into native code**, not field reads. Each crossing has a fixed overhead (argument checks, thread checks, pointer lookups), small individually but significant in loops over thousands of objects.
- Properties that return arrays or strings **marshal a copy**: `mesh.vertices` allocates a new `Vector3[]` every time; `gameObject.name` and `tag` allocate strings.
- `Destroy` frees the native object at the end of the frame. The managed wrapper can't be freed while you hold a reference to it, so it lives on with `m_CachedPtr` pointing nowhere. Unity overloads `==`, `!=` and the implicit `bool` conversion to check the native side, making a destroyed object **equal to null**. C#'s `?.`, `??` and `is null` check only the managed reference and don't use the overload.
- Messages such as `Update` are found by name when a script type is loaded and called from native code: a native-to-managed transition per call.

#### Unity example

```csharp
using Unity.Profiling;
using UnityEngine;

public class BoundaryCosts : MonoBehaviour
{
    [SerializeField] private Mesh mesh;
    static readonly ProfilerMarker s_Prop = new("Native property x10000");
    static readonly ProfilerMarker s_Cached = new("Cached local x10000");
    static readonly ProfilerMarker s_Verts = new("mesh.vertices[i] loop");
    static readonly ProfilerMarker s_VertsOnce = new("GetVertices once");
    readonly System.Collections.Generic.List<Vector3> _verts = new();

    void Update()
    {
        using (s_Prop.Auto())
            for (int i = 0; i < 10_000; i++) { var p = transform.position; }        // 10 000 native calls

        using (s_Cached.Auto())
        {
            var p = transform.position;                                               // one native call
            for (int i = 0; i < 10_000; i++) { var q = p; }
        }

        using (s_Verts.Auto())
            for (int i = 0; i < 100; i++) { var v = mesh.vertices[i]; }              // copies the whole array 100 times

        using (s_VertsOnce.Auto())
        {
            mesh.GetVertices(_verts);                                                 // fills a reused list
            for (int i = 0; i < 100; i++) { var v = _verts[i]; }
        }

        var temp = new GameObject("temp");
        Destroy(temp);
        // Later the same frame: still alive natively. Next frame:
        // temp == null → true, (object)temp == null → false, temp?.name → MissingReferenceException
    }
}
```

#### Walk through

- `transform.position` inside the loop calls into native code 10 000 times, computing a world position from the hierarchy each time; caching it in a local makes the loop trivial.
- `mesh.vertices[i]` looks like indexing, but `vertices` is a property that marshals **the entire vertex array** into a new managed array on every access. With a 10 000-vertex mesh, the loop allocates about 12 MB. `GetVertices(list)` copies once into a list you reuse.
- `Destroy(temp)` doesn't free anything immediately. From the next frame, `temp == null` is true through Unity's overload, but the C# reference is still non-null, which is why `?.` would proceed and throw.

#### Pitfall

```csharp
[SerializeField] private Transform target;
void Update() => target?.Rotate(0, 90 * Time.deltaTime, 0);
```

If `target` is destroyed, `?.` sees a non-null managed reference and calls `Rotate`, which throws `MissingReferenceException`. If `target` was never assigned in the Inspector, the serialized field may contain a "fake null" wrapper in the editor, and the behaviour differs between editor and build. Use `if (target != null)` or `if (target)` for every `UnityEngine.Object`, and enable the analyser rule UNT0008 (Microsoft.Unity.Analyzers, bundled with the Unity IDE packages) that flags `?.` on Unity objects.

#### Verify it

- Run the example and compare the four markers in the Profiler's Hierarchy view, including the GC Alloc column.
- In your IDE, go to the definition of `Transform.position`: you'll see an `extern` property implemented natively.
- Log `temp == null`, `(object)temp == null` and `ReferenceEquals(temp, null)` one frame after `Destroy`.

#### Check your understanding

1. What lives in the managed wrapper of a component, and what lives in the native object?
2. Why does `mesh.vertices[0]` allocate, and how do you read vertices without allocating?
3. Why does `destroyedObject == null` return true while `destroyedObject is null` returns false?

#### Discussion question

Unity chose to make destroyed objects compare equal to `null` so beginners could write `if (target == null)`. Many engineers consider this a mistake because it conflicts with C#'s null operators. If you were redesigning the API, how would you expose "this engine object no longer exists"?

#### Summary

Every engine object is a C++ object with a thin C# wrapper. Engine properties are native calls, some of which copy arrays or strings, so cache values and use the non-allocating `Get...` APIs in loops. `Destroy` frees only the native side at the end of the frame, and Unity's `==` overload makes the stale wrapper look null, which C#'s `?.` and `??` don't respect.

<a id="lecture-02"></a>
### Lecture 02 — The player loop and the anatomy of a frame

#### You will be able to

- List the phases of Unity's player loop and where your callbacks run within them.
- Explain how the fixed timestep accumulator decides how many `FixedUpdate`s run per frame.
- Insert your own systems into the player loop.

#### Why this matters

"Why did my input get missed?", "why does the camera jitter?", "why are there three physics steps this frame?" are all questions about ordering within a frame. The player loop is the engine's main loop, and Unity exposes it, so you can read it, reason about it and extend it.

#### Key definitions

- **Player loop**: the ordered tree of systems Unity runs every frame (`UnityEngine.PlayerLoop`).
- **Main thread / render thread**: the thread running scripts and engine logic, and the thread submitting rendering commands to the graphics API.
- **Fixed timestep accumulator**: elapsed time not yet simulated by physics; each `FixedUpdate` consumes `fixedDeltaTime` from it.
- **Maximum allowed timestep**: the cap on simulated time per frame, preventing the "spiral of death".
- **Frame pacing**: how evenly frames are presented, controlled by vsync and `targetFrameRate`.

#### How it works

The top-level phases, in order (simplified):

| Phase | What happens | Your code |
|---|---|---|
| `TimeUpdate` | computes `Time.deltaTime` | |
| `Initialization` | player connection, async loading callbacks | |
| `EarlyUpdate` | input (Input System default update), scripts' `Start` for new objects, `AsyncOperation` completion | |
| `FixedUpdate` | repeated 0..n times: script `FixedUpdate`, physics simulation, collision/trigger callbacks, `Awaitable.FixedUpdateAsync` continuations | `FixedUpdate`, `OnCollisionXxx` |
| `PreUpdate` | input processing for legacy input, AI navigation update | |
| `Update` | script `Update`, coroutines' `yield null` resumption, `Awaitable.NextFrameAsync` continuations, Animator (Normal mode) evaluation | `Update` |
| `PreLateUpdate` | script `LateUpdate`, animation finalisation, constraints | `LateUpdate` |
| `PostLateUpdate` | render: culling, batching, command submission; UI canvases; `WaitForEndOfFrame`; presenting | `OnWillRenderObject`, end-of-frame waits |

**Fixed timestep.** Each frame, `deltaTime` is added to an accumulator. While the accumulator holds at least `fixedDeltaTime` (0.02 s by default), Unity runs one `FixedUpdate` phase and subtracts `fixedDeltaTime`. At 144 fps, most frames run **zero** fixed steps; at 30 fps, most run **one or two**. If a frame took very long, the number of steps is limited by **Maximum Allowed Timestep** (default 0.333 s), so the game slows down instead of spending ever longer catching up.

**Main thread and render thread.** The main thread prepares a frame's render commands in `PostLateUpdate`; the render thread (and the GPU) process them while the main thread starts the next frame. That's why the Profiler shows `Gfx.WaitForPresent` or `Gfx.WaitForGPU` when you're GPU-bound: the main thread waits for the previous frame to finish.

#### Unity example

```csharp
using System.Text;
using UnityEngine;
using UnityEngine.LowLevel;
using UnityEngine.PlayerLoop;

public static class CustomTick
{
    public static event System.Action BeforeUpdate;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]
    static void Install()
    {
        var loop = PlayerLoop.GetCurrentPlayerLoop();
        for (int i = 0; i < loop.subSystemList.Length; i++)
        {
            if (loop.subSystemList[i].type != typeof(Update)) continue;
            var update = loop.subSystemList[i];
            var systems = new System.Collections.Generic.List<PlayerLoopSystem>(update.subSystemList);
            systems.Insert(0, new PlayerLoopSystem
            {
                type = typeof(CustomTick),
                updateDelegate = () => BeforeUpdate?.Invoke(),   // runs before every script Update
            });
            update.subSystemList = systems.ToArray();
            loop.subSystemList[i] = update;
        }
        PlayerLoop.SetPlayerLoop(loop);
    }

    public static string Describe()
    {
        var sb = new StringBuilder();
        void Walk(PlayerLoopSystem s, int depth)
        {
            if (s.type != null) sb.Append(' ', depth * 2).AppendLine(s.type.Name);
            if (s.subSystemList != null) foreach (var c in s.subSystemList) Walk(c, depth + 1);
        }
        Walk(PlayerLoop.GetCurrentPlayerLoop(), 0);
        return sb.ToString();
    }
}

public class StepCounter : MonoBehaviour
{
    int _fixedThisFrame;
    void FixedUpdate() => _fixedThisFrame++;
    void Update()
    {
        if (Time.frameCount % 30 == 0)
            Debug.Log($"dt={Time.deltaTime * 1000:F1} ms, fixed steps this frame={_fixedThisFrame}");
        _fixedThisFrame = 0;
    }
    void Start() => Debug.Log(CustomTick.Describe());
}
```

#### Walk through

- `PlayerLoop.GetCurrentPlayerLoop()` returns the tree of systems; each has a `type` marker and optionally an `updateDelegate` or native function.
- `Install` inserts a system at the start of the `Update` phase, so `BeforeUpdate` subscribers run before every MonoBehaviour's `Update` with no MonoBehaviour of their own. Frameworks (and Unity's ECS) hook into the loop this way.
- `RuntimeInitializeLoadType.SubsystemRegistration` runs very early, before the first scene loads, and also works with domain reload disabled.
- `StepCounter` shows the accumulator in action: set `Application.targetFrameRate` to 30 and you'll see mostly 1–2 fixed steps per frame; at 120 mostly 0 or 1.
- `Describe` prints the full player loop, which is the best documentation of the current version's order.

#### Pitfall

A camera follows a Rigidbody player in `LateUpdate`, and the player jitters. The Rigidbody's Transform only changes on frames where a fixed step ran, so at high frame rates the player's rendered position moves in steps while the camera moves smoothly every frame. Enable **Interpolate** on the player's Rigidbody (the Transform is then blended between physics states every frame), or follow in `FixedUpdate`, but don't mix rates without interpolation.

#### Verify it

- Run `StepCounter` with different `targetFrameRate` values and `Time.fixedDeltaTime` settings.
- Use the Profiler's **Timeline** view: expand the main thread to see `PlayerLoop` and its phases, and the render thread working in parallel.
- Log `Time.frameCount` in `FixedUpdate`, `Update` and an `OnCollisionEnter` to see the ordering within one frame.

#### Check your understanding

1. At 200 fps with the default fixed timestep, roughly how many `FixedUpdate` calls happen per frame, and what does that mean for input read in `FixedUpdate`?
2. What does Maximum Allowed Timestep protect against?
3. Why can a frame be limited by the GPU even if your scripts are fast, and how does the Profiler show it?

#### Discussion question

Unity runs physics at a fixed rate and rendering at a variable rate, connected by an accumulator and interpolation. Some engines instead run the whole simulation at a fixed tick and only render at a variable rate. What are the trade-offs for responsiveness, determinism and complexity?

#### Summary

Each frame runs a fixed sequence of phases: time, initialisation, early update (input), zero or more fixed steps (physics), update, late update, and rendering. The accumulator decides how many fixed steps run, capped by Maximum Allowed Timestep. The render thread and GPU overlap with the next frame. The player loop is a public, editable structure you can inspect and extend.

<a id="lecture-03"></a>
### Lecture 03 — Serialization and the asset pipeline

#### You will be able to

- Explain how Unity serializes objects and references (YAML, file IDs, GUIDs).
- Describe the import pipeline, `.meta` files and the Library folder.
- Use serialization callbacks and avoid serialization pitfalls such as broken references and expensive deserialization.

#### Why this matters

Scenes, prefabs, ScriptableObjects and Inspector values all go through Unity's serializer, which has its own rules separate from .NET serialization. Lost references, merge conflicts, slow scene loads and "why isn't my dictionary saved" all come from how it works.

#### Key definitions

- **GUID**: a 128-bit ID stored in an asset's `.meta` file, identifying the asset across the project.
- **File ID (local identifier)**: identifies an object within a file (a component in a prefab, a sub-asset).
- **PPtr**: a serialized reference to a `UnityEngine.Object`: `{fileID, guid, type}`.
- **Importer**: converts a source file (PNG, FBX, WAV) into engine-ready data in `Library/` according to import settings.
- **Asset Database**: the editor's index of assets, GUIDs, dependencies and import results.

#### How it works

A scene or prefab file is YAML listing objects, each starting with `--- !u!<classID> &<fileID>`:

```yaml
--- !u!1 &1453016712                  # GameObject (class 1)
GameObject:
  m_Name: Player
  m_Component:
  - component: {fileID: 1453016714}   # its Transform
  - component: {fileID: 1453016713}   # its MonoBehaviour
--- !u!114 &1453016713                # MonoBehaviour (class 114)
MonoBehaviour:
  m_Script: {fileID: 11500000, guid: 7f3c9a..., type: 3}     # which C# script, by GUID
  speed: 5
  weapon: {fileID: 11400000, guid: a91be2..., type: 2}       # reference to a ScriptableObject asset
  stats:                                                       # [Serializable] class, inline by value
    hp: 100
```

- **References to Unity objects** are PPtrs: a fileID within this file, or a GUID + fileID in another asset. That's why moving an asset in the Explorer/Finder without its `.meta` breaks references: a new `.meta` gets a new GUID.
- **Plain serializable classes** are stored inline, by value: no null (they're recreated with defaults), no shared instances, no cycles, depth limited to 10 levels. `[SerializeReference]` stores managed references with IDs instead.
- **Script fields are matched by name.** Renaming a field orphans its data unless you add `[FormerlySerializedAs("old")]`.
- **Importing**: when a source file changes, its importer runs and writes the result to `Library/`; the Asset Database tracks dependencies so dependents reimport. With the **Accelerator** (cache server), import results are shared between team members and CI.
- At runtime, deserialization creates native objects and fills managed fields through generated (or reflective) serialization code, which is part of scene load time.

Callbacks: implement `ISerializationCallbackReceiver` to convert unsupported types (like a dictionary) to and from serializable ones:

#### Unity example

```csharp
using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Serialization;

[Serializable]
public class SerializableDictionary<TKey, TValue> : ISerializationCallbackReceiver
{
    [SerializeField] private List<TKey> keys = new();
    [SerializeField] private List<TValue> values = new();
    private Dictionary<TKey, TValue> _dict = new();

    public Dictionary<TKey, TValue> Dict => _dict;

    public void OnBeforeSerialize()               // dictionary → lists (called often in the editor!)
    {
        keys.Clear(); values.Clear();
        foreach (var (k, v) in _dict) { keys.Add(k); values.Add(v); }
    }

    public void OnAfterDeserialize()              // lists → dictionary (may run off the main thread)
    {
        _dict = new Dictionary<TKey, TValue>(keys.Count);
        for (int i = 0; i < Math.Min(keys.Count, values.Count); i++) _dict[keys[i]] = values[i];
    }
}

public class Loot : MonoBehaviour
{
    [FormerlySerializedAs("dropChance")]                      // renamed from dropChance; data kept
    [SerializeField] private float dropProbability = 0.1f;

    [SerializeField] private SerializableDictionary<string, int> itemWeights = new();

    [SerializeReference] private List<ILootRule> rules = new() { new MinLevelRule { level = 5 } };
}

public interface ILootRule { bool Allows(int playerLevel); }
[Serializable] public class MinLevelRule : ILootRule { public int level; public bool Allows(int l) => l >= level; }
```

#### Walk through

- `SerializableDictionary` keeps two lists that Unity can serialize and rebuilds the dictionary after deserialization. Unity calls `OnBeforeSerialize` very often in the editor (every Inspector repaint and undo), so keep it cheap.
- `OnAfterDeserialize` may run on a loading thread: don't call Unity APIs there.
- `[FormerlySerializedAs]` maps old YAML field names to the new field, so renaming doesn't reset data. Once every asset has been re-saved, you can remove it.
- `[SerializeReference]` stores each `ILootRule` with its concrete type and an ID, so the list can hold different rule classes. Renaming those classes needs `[MovedFrom]` to keep data.

#### Pitfall

Large serialized data in scenes or prefabs, such as a `List<Vector3>` with 100 000 entries in a MonoBehaviour, or many objects with big arrays, makes the YAML huge, slows scene loading (all deserialized on load), slows the editor (Inspector, undo, `OnBeforeSerialize`) and causes painful merges. Store bulk data in ScriptableObjects or binary assets (a custom importer or `TextAsset`), load it on demand, and keep scene files small.

#### Verify it

- Open a `.unity` or `.prefab` file in a text editor and find a component's fields, a PPtr and its GUID; find that GUID in a `.meta` file.
- Rename a field without `[FormerlySerializedAs]`, return to the editor and see the Inspector value reset; undo and add the attribute.
- Use **Window › Analysis › Import Activity** to see which assets were imported, why, and how long it took.

#### Check your understanding

1. What do the GUID and fileID in a PPtr identify, and what happens if you move an asset outside the editor without its `.meta` file?
2. Why can't a `[Serializable]` class field be null after deserialization, and how does `[SerializeReference]` differ?
3. What are the constraints on code in `OnAfterDeserialize`, and why?

#### Discussion question

Unity's text-based YAML scenes made version control possible but still produce merge conflicts on busy scenes. How would you organise a 30-person team's scenes, prefabs and data to minimise conflicts, and what would you want from the engine to help?

#### Summary

Unity serializes objects into YAML (or binary) with references stored as GUID + fileID pairs, matched to C# fields by name. Plain serializable classes are stored by value, Unity objects by reference, and polymorphic managed graphs need `[SerializeReference]`. Importers turn source assets into `Library` data tracked by GUID. Keep scenes small, version `.meta` files, and use serialization callbacks and `[FormerlySerializedAs]` to evolve data safely.

## Phase II — The scripting runtime

<a id="lecture-04"></a>
### Lecture 04 — Mono, IL2CPP and the move to CoreCLR

#### You will be able to

- Explain how C# code runs under Mono and IL2CPP, and why consoles and iOS need AOT.
- Diagnose problems caused by AOT compilation and code stripping.
- Describe what changes when Unity moves to CoreCLR and modern .NET.

#### Why this matters

The same C# runs on three different runtimes depending on the platform and settings, with different performance, debugging and reflection behaviour. Bugs that only happen in builds, slow iteration times and C# language-version limits all trace back to the scripting backend.

#### Key definitions

- **Mono**: an open-source .NET runtime with a JIT; Unity's original scripting runtime.
- **IL2CPP**: Unity's AOT compiler that converts IL to C++ and compiles it with the platform's C++ toolchain.
- **AOT (ahead-of-time)** vs **JIT (just-in-time)** compilation.
- **Managed code stripping**: the Unity linker's removal of unreachable code.
- **Domain reload**: unloading and reloading all scripts' state when entering play mode or recompiling.
- **CoreCLR**: Microsoft's .NET runtime (the one in the C# track), which Unity is adopting.

#### How it works

```mermaid
flowchart LR
    CS[C# scripts] -->|Roslyn| IL[IL assemblies]
    IL -->|Mono backend| M[Mono runtime<br/>JIT at runtime]
    IL -->|IL2CPP backend| L[Unity linker<br/>stripping] --> C[il2cpp.exe<br/>IL → C++] --> N[Platform C++ compiler<br/>native binary]
    IL -.->|future| CC[CoreCLR runtime<br/>tiered JIT, generational GC]
```

**Editor and Mono builds** load assemblies and JIT methods on first call. Iteration is fast, and it's what the editor always uses.

**IL2CPP** turns each method into a C++ function, with metadata tables for reflection, and links it with the IL2CPP runtime (GC, type system, threading). Benefits: no JIT (required where the OS forbids generating executable memory: iOS, consoles, WebGL), native compiler optimisations, smaller attack surface. Costs: long builds, no `System.Reflection.Emit`, and generic code must be known at compile time: IL2CPP generates **shared code for reference types** and specialised code for value-type instantiations it can see. Since Unity 2022, "full generic sharing" covers instantiations it can't see, at some performance cost.

**Stripping** walks from roots (scenes, scripts, `[Preserve]`, `link.xml`) and removes everything unreachable. Reflection targets aren't visible as references, so they get removed unless preserved.

**Language and library level.** On Mono/IL2CPP, Unity supports **C# 9** and the **.NET Standard 2.1** API surface (plus .NET Framework 4.8 compatibility). Modern C# features that need runtime support (default interface methods work; `static abstract` interface members don't) and modern .NET APIs (`PriorityQueue`, `FrozenDictionary`) aren't available.

**CoreCLR.** Unity is migrating to CoreCLR and modern .NET: an experimental CoreCLR desktop player arrived in the Unity 6.7 cycle, and Unity 7 is planned to move the editor and players over. Expected effects: modern C# versions and .NET libraries, a tiered JIT with PGO on desktop, the generational CoreCLR GC (lecture 05), faster domain reloads (or none, via assembly load contexts), and better debugging and profiling tools. IL2CPP remains for AOT platforms.

#### Unity example

```csharp
using System;
using System.Linq.Expressions;
using System.Reflection;
using UnityEngine;
using UnityEngine.Scripting;

public class BackendProbe : MonoBehaviour
{
    void Start()
    {
#if ENABLE_IL2CPP
        Debug.Log("Scripting backend: IL2CPP");
#elif ENABLE_MONO
        Debug.Log("Scripting backend: Mono");
#endif
        Debug.Log($"Runtime: {System.Runtime.InteropServices.RuntimeInformation.FrameworkDescription}");

        // Reflection-only use: fine in the editor, stripped in a High-stripping IL2CPP build unless preserved.
        Type t = Type.GetType("PluginGreeter");
        var greeter = (IGreeter)Activator.CreateInstance(t);
        Debug.Log(greeter.Greet());

        // Expression compilation: JIT under Mono; IL2CPP falls back to an interpreter (slow) or fails.
        Expression<Func<int, int>> square = x => x * x;
        Debug.Log(square.Compile()(7));
    }
}

public interface IGreeter { string Greet(); }

[Preserve]                                        // tell the linker to keep this type
public class PluginGreeter : IGreeter
{
    [Preserve] public PluginGreeter() { }
    public string Greet() => "Hello from a reflected type";
}
```

`link.xml` at the root of `Assets` can preserve whole assemblies or namespaces:

```xml
<linker>
  <assembly fullname="Assembly-CSharp">
    <type fullname="PluginGreeter" preserve="all" />
  </assembly>
  <assembly fullname="Newtonsoft.Json" preserve="all" />
</linker>
```

#### Walk through

- `ENABLE_IL2CPP` and `ENABLE_MONO` are scripting defines set per backend, useful for diagnostics.
- `Type.GetType("PluginGreeter")` creates the type only through a string; without `[Preserve]` or `link.xml`, the linker sees no reference and strips it at higher stripping levels, so `t` is null in the build.
- `Expression.Compile()` needs runtime code generation. Under IL2CPP there is no JIT, so it runs through an interpreter, much slower. Libraries that compile expressions for speed (some serializers, DI containers) are slower or need AOT-specific configuration.
- The log line with `FrameworkDescription` shows which runtime is executing.

#### Pitfall

Testing only in the editor (always Mono, JIT, no stripping, Development-like settings) and discovering IL2CPP issues days before release. Set up a CI job that builds the actual release configuration (IL2CPP, target stripping level) regularly and runs a smoke test, and keep reflection-heavy libraries configured with `link.xml` from the start.

#### Verify it

- Build the probe with Mono and with IL2CPP (High stripping) and compare logs.
- Look at the generated C++ in the build's IL2CPP output folder (`Library/Bee/artifacts/.../il2cppOutput`) and find your method.
- Read the `UnityLinker` output's `link.xml` diagnostics or the "Editor.log" build report to see what was stripped.

#### Check your understanding

1. Why do iOS, consoles and WebGL require IL2CPP instead of Mono?
2. Why does code reached only through reflection break in stripped builds, and what are two ways to fix it?
3. Name two C# or .NET features unavailable in Unity's Mono/IL2CPP scripting today, and why moving to CoreCLR will help.

#### Discussion question

IL2CPP gave Unity portability and performance by translating IL to C++, but it locked the engine to an older .NET surface and long build times. With CoreCLR (and its own Native AOT) available, what role should IL2CPP play in the future, and what would you weigh if you were making that decision?

#### Summary

Unity compiles C# to IL, which runs under Mono (JIT; the editor and desktop) or IL2CPP (IL → C++ → native; required on AOT-only platforms). IL2CPP is fast at runtime but can't generate code, and stripping removes reflection-only code unless preserved. Unity scripting is limited to C# 9 and .NET Standard 2.1 today; the move to CoreCLR brings modern C#, .NET libraries and a generational GC.

<a id="lecture-05"></a>
### Lecture 05 — Memory: the managed heap, native memory and leaks

#### You will be able to

- Distinguish managed, native and graphics memory in a Unity game.
- Explain how the Boehm collector and incremental GC behave, and why allocations cause spikes.
- Find and fix leaks with the Memory Profiler.

#### Why this matters

Out-of-memory crashes on mobile and consoles and periodic GC hitches are two of the most common reasons games fail certification or get bad reviews. Unity memory is split across several heaps that behave differently, and most of it isn't managed by the GC at all.

#### Key definitions

- **Managed heap**: memory for C# objects, managed by the GC.
- **Native memory**: memory the C++ engine allocates for engine objects, assets, physics, audio and so on.
- **Graphics memory**: textures, meshes and buffers on the GPU (on mobile, shared with system RAM).
- **Boehm GC**: the conservative, non-generational, non-compacting mark-and-sweep collector used by Mono and IL2CPP.
- **Incremental GC**: a mode that splits marking into slices spread across frames.
- **Leak (in a GC'd world)**: memory kept alive by a reference you forgot about, or native memory never released.

#### How it works

**Managed heap.** Allocations come from a heap that grows in blocks. When it can't satisfy an allocation, the GC runs: it **marks** everything reachable from roots (statics, stacks, GC handles, and conservatively any memory that looks like a pointer), then **sweeps** unmarked objects into free lists. It doesn't move objects, so the heap fragments; it doesn't have generations, so every collection examines all live objects. With **incremental GC** (default on), marking runs in time slices (per frame, up to a budget) instead of one long pause, using write barriers to track changes during marking. Heap memory is returned to the OS only rarely, so peak managed usage tends to stick.

**Native memory.** Textures, meshes, audio clips, animation data, physics and render buffers are native. They're released when the owning object is destroyed or the asset is unloaded: `Destroy` for runtime-created objects (including materials and meshes you create!), `Resources.UnloadUnusedAssets`, `Addressables.Release`, or scene unloads. A managed reference to an asset (even a stale wrapper) keeps it loaded across `UnloadUnusedAssets`.

**Native containers** (`NativeArray<T>`, used by jobs) are explicitly allocated native memory that must be disposed; the editor's leak detection warns when they aren't.

```text
 What the OS sees for your game
 ├── Managed heap (C# objects)           → GC, never shrinks much
 ├── Native: engine objects and assets    → Destroy / Unload / Release
 ├── Native: your NativeArrays            → Dispose
 ├── Graphics: textures, meshes, RTs     → unload assets, release RenderTextures
 └── Code, runtime, plugins, audio buffers...
```

#### Unity example

```csharp
using System.Collections.Generic;
using Unity.Collections;
using Unity.Profiling;
using UnityEngine;

public class MemoryLab : MonoBehaviour
{
    ProfilerRecorder _gcAlloc, _managedUsed, _systemUsed;
    readonly List<Material> _leaked = new();
    NativeArray<float> _buffer;

    void OnEnable()
    {
        _gcAlloc = ProfilerRecorder.StartNew(ProfilerCategory.Memory, "GC Allocated In Frame");
        _managedUsed = ProfilerRecorder.StartNew(ProfilerCategory.Memory, "GC Used Memory");
        _systemUsed = ProfilerRecorder.StartNew(ProfilerCategory.Memory, "System Used Memory");
        _buffer = new NativeArray<float>(1_000_000, Allocator.Persistent);   // 4 MB native
    }

    void OnDisable()
    {
        _gcAlloc.Dispose(); _managedUsed.Dispose(); _systemUsed.Dispose();
        if (_buffer.IsCreated) _buffer.Dispose();                             // forgetting this leaks
        foreach (var m in _leaked) Destroy(m);                                // runtime-created assets too
    }

    void Update()
    {
        string s = "Frame " + Time.frameCount;                                // ~30 B garbage per frame
        if (Time.frameCount % 60 == 0)
        {
            var r = GetComponent<Renderer>();
            _leaked.Add(r.material);                                          // each access may clone a material
            Debug.Log($"GC alloc/frame {_gcAlloc.LastValue} B, managed {_managedUsed.LastValue / 1048576f:F1} MB, " +
                      $"system {_systemUsed.LastValue / 1048576f:F1} MB, materials {Resources.FindObjectsOfTypeAll<Material>().Length}");
        }
    }
}
```

#### Walk through

- `ProfilerRecorder` reads the same counters the Profiler shows, at runtime and in builds: garbage per frame, managed heap in use and total process memory.
- `new NativeArray<float>(..., Allocator.Persistent)` allocates 4 MB outside the GC; only `Dispose` frees it.
- `"Frame " + Time.frameCount` creates garbage every frame (boxing on some versions plus the string), which accumulates until a GC.
- `r.material` clones the shared material the first time for that renderer; keeping references in `_leaked` (and creating materials in a loop elsewhere) shows the material count rising. Runtime-created materials, meshes and textures are native assets you must `Destroy`.

#### Pitfall

A level-loading flow that keeps a static list of enemies, an event subscription from a destroyed UI panel, or a dictionary cache of sprites keyed by name. After loading the next scene, `Resources.UnloadUnusedAssets` can't free the previous level's textures because managed references still reach them, and memory grows level by level until the app is killed on mobile. Clear static collections on scene unload, unsubscribe events, and compare Memory Profiler snapshots between "level 1" and "back to level 1" to find what stays.

#### Verify it

- Install the **Memory Profiler** package, take a snapshot in a build, play through a level, return to the menu, take another, and use **Compare** to find objects that should have been freed. Its "References" panel shows the path keeping each one alive.
- Toggle **Use incremental GC** in Player Settings and compare `GC.Collect` spikes in the Profiler's CPU module.
- Enable `NativeLeakDetection.Mode = NativeLeakDetectionMode.EnabledWithStackTrace` to get stack traces for undisposed native containers.

#### Check your understanding

1. Why does a non-generational collector make per-frame allocations more expensive than in CoreCLR?
2. Name three kinds of memory a Unity game uses that the GC doesn't manage, and how each is released.
3. Why might `Resources.UnloadUnusedAssets()` fail to release a texture you no longer use?

#### Discussion question

Unity's zero-allocation culture produced code that avoids LINQ, strings and closures in gameplay, which can be less readable. With a generational GC coming via CoreCLR, which of these practices should teams keep, which can they relax, and how would they decide with data?

#### Summary

A Unity game has a managed heap (collected by the non-generational, non-compacting Boehm GC, incrementally by default) and much larger native and graphics memory (assets, engine objects, native containers) released only by destroying, unloading or disposing. Per-frame allocations cause GC work across the whole heap; stale references keep native assets alive. Measure with `ProfilerRecorder` and compare Memory Profiler snapshots.

<a id="lecture-06"></a>
### Lecture 06 — Coroutines and Awaitable, inside

#### You will be able to

- Explain how the engine schedules coroutines and what each yield instruction costs.
- Explain how `Awaitable` integrates `async`/`await` with the player loop, and why it's pooled.
- Choose correctly between coroutines, `Awaitable`, `Task` and jobs.

#### Why this matters

Timing bugs ("my coroutine stopped", "my async method kept running after the scene changed", "this await allocates") come from how these mechanisms are scheduled. Both are built on C# compiler features (iterators and async state machines, see the C# deep dive), with Unity supplying the scheduler.

#### Key definitions

- **Coroutine**: an `IEnumerator` produced by an iterator method, driven by the engine's coroutine scheduler.
- **YieldInstruction**: objects like `WaitForSeconds` that tell the scheduler when to resume; `CustomYieldInstruction` lets you write your own.
- **Awaitable**: Unity's awaitable type (Unity 2023.1+) whose continuations run at chosen points of the player loop on the main thread.
- **UnitySynchronizationContext**: the context Unity installs on the main thread, which queues `Task` continuations to run during the frame.
- **destroyCancellationToken**: a per-MonoBehaviour `CancellationToken` cancelled when the object is destroyed.

#### How it works

**Coroutines.** `StartCoroutine(Routine())` calls `MoveNext()` immediately (the code before the first `yield` runs synchronously), then inspects `Current`:

- `null` or anything unrecognised: resume after `Update` next frame.
- `WaitForSeconds`: a native timer; resume after `Update` once scaled time has passed.
- `WaitForFixedUpdate`, `WaitForEndOfFrame`: resume at those points.
- A `Coroutine` or `AsyncOperation`: resume when it completes.
- `CustomYieldInstruction` / any `IEnumerator`: nested enumerator, polled each frame.

The scheduler belongs to the MonoBehaviour that started it: deactivating its GameObject or destroying it stops the coroutine (disabling just the component doesn't). Costs: the iterator object, each `new WaitForSeconds` (cache them), and a native/managed transition per resumption.

**Awaitable.** An `async` method compiles to a state machine (C# deep dive, lecture 09) that awaits `Awaitable` objects. `Awaitable.NextFrameAsync()` registers its continuation in a queue processed during the `Update` phase; `FixedUpdateAsync` in the fixed step; `EndOfFrameAsync` after rendering. `Awaitable` instances are **pooled**: after completion and `GetResult`, the object returns to the pool, which is why awaiting one twice is invalid. `Awaitable.BackgroundThreadAsync()` continues on a thread-pool thread, and `MainThreadAsync()` queues the continuation back to the main thread.

**Task in Unity.** `await Task.Delay(100)` works: Unity's `UnitySynchronizationContext` captures the continuation and runs it on the main thread during the frame. But `Task` allocates, doesn't know about frames or the player loop, and isn't cancelled when objects or play mode end (in the editor, tasks keep running after you stop playing unless cancelled).

| Need | Use |
|---|---|
| Simple sequences on one object, legacy code | coroutine |
| Sequences that return values, compose, need try/catch | `async Awaitable` + `destroyCancellationToken` |
| Pure C# I/O or CPU work off the main thread | `Awaitable.BackgroundThreadAsync` or `Task.Run`, then back |
| Parallel work on large data | Jobs + Burst (lectures 08–09) |

#### Unity example

```csharp
using System.Collections;
using System.Threading;
using UnityEngine;

public class TimingLab : MonoBehaviour
{
    static readonly WaitForSeconds HalfSecond = new(0.5f);   // cached yield instruction

    void Start()
    {
        StartCoroutine(Countdown());
        _ = PulseAsync(destroyCancellationToken);
        _ = LoadAndProcessAsync(destroyCancellationToken);
    }

    IEnumerator Countdown()
    {
        Debug.Log($"coroutine first part runs synchronously, frame {Time.frameCount}");
        for (int i = 3; i > 0; i--)
        {
            Debug.Log(i);
            yield return HalfSecond;
        }
        yield return new WaitUntil(() => Time.time > 3f);
        Debug.Log("coroutine done");
    }

    async Awaitable PulseAsync(CancellationToken ct)
    {
        try
        {
            while (true)
            {
                transform.localScale = Vector3.one * (1f + 0.1f * Mathf.Sin(Time.time * 6f));
                await Awaitable.NextFrameAsync(ct);                   // continuation in the Update phase
            }
        }
        catch (System.OperationCanceledException) { Debug.Log("pulse cancelled with the object"); }
    }

    async Awaitable LoadAndProcessAsync(CancellationToken ct)
    {
        await Awaitable.BackgroundThreadAsync();                      // now on a worker thread
        long sum = 0;
        for (int i = 0; i < 50_000_000; i++) sum += i % 7;            // pure C#, no Unity API
        await Awaitable.MainThreadAsync();                            // back to the main thread
        ct.ThrowIfCancellationRequested();
        Debug.Log($"computed {sum} without blocking frames; frame {Time.frameCount}");
    }
}

public class WaitForKeyRelease : CustomYieldInstruction            // a custom yield instruction
{
    public override bool keepWaiting => UnityEngine.InputSystem.Keyboard.current.spaceKey.isPressed;
}
```

#### Walk through

- The coroutine logs its first line in the same frame `StartCoroutine` is called: everything before the first `yield` runs synchronously.
- `HalfSecond` is allocated once; `yield return new WaitForSeconds(0.5f)` inside the loop would allocate per iteration.
- `PulseAsync` runs every frame like an `Update`, and stops when the object is destroyed because `NextFrameAsync(ct)` throws `OperationCanceledException` once `destroyCancellationToken` is cancelled.
- `LoadAndProcessAsync` moves heavy pure-C# work to a background thread, keeping frames smooth, then returns to the main thread before logging and checking cancellation.
- `WaitForKeyRelease` shows how to build a yield instruction: the scheduler polls `keepWaiting` each frame.

#### Pitfall

```csharp
async void OnTriggerEnter(Collider other)
{
    await Awaitable.WaitForSecondsAsync(2f);
    Destroy(other.gameObject);          // `other` (or this object) may be gone by now
}
```

Without a cancellation token, the method resumes after two seconds even if this object was destroyed, the scene unloaded, or play mode stopped (in the editor), and then touches destroyed objects. Pass `destroyCancellationToken`, check `other != null` after awaits, and prefer `async Awaitable` methods called from a thin `async void` handler that catches exceptions.

#### Verify it

- Deactivate the GameObject while `Countdown` runs and see it stop; disable only the component and see it continue.
- Use the Profiler with **Deep Profile** or allocation call stacks to compare allocations of `new WaitForSeconds` vs a cached instance, and of `await Task.Yield()` vs `await Awaitable.NextFrameAsync()`.
- Log `System.Threading.Thread.CurrentThread.ManagedThreadId` before and after `BackgroundThreadAsync` and `MainThreadAsync`.

#### Check your understanding

1. Which part of a coroutine runs synchronously inside `StartCoroutine`, and what stops a running coroutine?
2. Why is an `Awaitable` invalid to await twice, while a `Task` can be awaited many times?
3. Where does the continuation of `await Task.Delay(100)` run in Unity, and why is `Awaitable` usually a better choice?

#### Discussion question

Unity now has three ways to express "do this later": coroutines, `Awaitable` async methods and jobs, plus `Task`. Should a team standardise on one? Propose guidelines for a new project and explain what you'd do with an existing codebase full of coroutines.

#### Summary

Coroutines are iterators driven by a per-MonoBehaviour scheduler that interprets yield instructions; they stop with their GameObject. `Awaitable` plugs C# async state machines into the player loop, resuming on the main thread at chosen phases, pooled to avoid allocations and cancellable with `destroyCancellationToken`. Use background-thread awaits only for pure C# work, and jobs for parallel data processing.

## Phase III — Simulation at scale

<a id="lecture-07"></a>
### Lecture 07 — Physics stepping, interpolation and determinism

#### You will be able to

- Explain how the PhysX simulation step integrates with Unity's fixed update.
- Choose between interpolation, extrapolation and none, and explain the visual result.
- Explain why Unity physics isn't deterministic across machines and what to do in networked games.

#### Why this matters

Physics bugs, such as jitter, tunnelling, objects exploding apart and desyncs between players, mostly come from the timestep, from mixing transform and physics updates, or from assuming determinism that the engine doesn't provide.

#### Key definitions

- **Simulation step**: advancing the physics world by `Time.fixedDeltaTime`: integrate velocities, detect collisions, solve contacts and joints.
- **Broadphase / narrowphase**: finding candidate pairs by bounding volumes, then computing exact contacts.
- **Solver iterations**: how many times the constraint solver refines contacts and joints per step.
- **Interpolation**: rendering a Rigidbody between its last two simulated poses, one step behind.
- **Determinism**: identical inputs produce bit-identical results.
- **Transform sync**: copying Transform changes into the physics scene before simulating.

#### How it works

In each fixed step, Unity:

1. Runs scripts' `FixedUpdate` (your forces, velocity changes, `MovePosition`).
2. **Syncs transforms** changed by scripts into PhysX (`Physics.SyncTransforms`; automatic sync before queries is off by default for performance, so a raycast right after moving a Transform may see the old position).
3. Calls `Simulate(fixedDeltaTime)`: broadphase, narrowphase, solver (default 6 position and 1 velocity iterations), integration.
4. Writes poses back to Transforms (or stores them for interpolation).
5. Dispatches `OnCollision`/`OnTrigger` callbacks.

**Interpolation.** With **Interpolate**, the rendered Transform each frame is a blend between the previous and current physics poses according to how far the accumulator is into the next step: smooth, but about one fixed step (20 ms) behind. **Extrapolate** predicts forward from velocity: no lag, but overshoots on collisions. **None**: the Transform jumps at each step, which looks like jitter whenever the frame rate differs from the physics rate.

**Determinism.** PhysX in Unity is deterministic only in a narrow sense: same binary, same platform, same scene setup and same order of operations can reproduce results, but it isn't guaranteed across machines, CPU architectures, Unity versions or after scene changes (object creation order affects solver order), and floating-point results can differ with compiler optimisations. Networked games therefore use **server authority** with state replication, not lockstep physics. Unity Physics (the DOTS package, stateless and written in Burst) is deterministic on the same architecture, which Netcode for Entities uses for prediction.

#### Unity example

```csharp
using UnityEngine;

[RequireComponent(typeof(Rigidbody))]
public class StepInspector : MonoBehaviour
{
    [SerializeField] private RigidbodyInterpolation mode = RigidbodyInterpolation.Interpolate;
    Rigidbody _rb;
    Vector3 _lastRendered;

    void Awake()
    {
        _rb = GetComponent<Rigidbody>();
        _rb.interpolation = mode;
        _rb.linearVelocity = new Vector3(5, 0, 0);
        _rb.useGravity = false;
    }

    void FixedUpdate()
    {
        // _rb.position is the simulated pose; transform.position may be an interpolated one
        Debug.Log($"[fixed {Time.fixedTime:F2}] rb.position.x={_rb.position.x:F3}");
    }

    void Update()
    {
        float moved = transform.position.x - _lastRendered.x;
        _lastRendered = transform.position;
        Debug.Log($"[frame {Time.frameCount}] rendered x={transform.position.x:F3} moved {moved:F3} (dt {Time.deltaTime * 1000:F1} ms)");
    }
}

public static class ManualPhysics
{
    // Deterministic-ish replay or a custom tick: take control of stepping.
    public static void Run(float dt, int steps)
    {
        Physics.simulationMode = SimulationMode.Script;
        for (int i = 0; i < steps; i++) Physics.Simulate(dt);
        Physics.simulationMode = SimulationMode.FixedUpdate;
    }
}
```

#### Walk through

- With `RigidbodyInterpolation.None` and a 120 Hz frame rate, `Update` logs show `moved` alternating between 0 (no physics step that frame) and about 0.1 (a step): visible jitter. With `Interpolate`, movement per frame is even.
- `_rb.position` reads the physics pose; `transform.position` reads the (possibly interpolated) render pose. Gameplay logic in `FixedUpdate` should use `_rb.position`.
- `SimulationMode.Script` stops automatic stepping so you can call `Physics.Simulate` yourself: for replays, a custom fixed tick, fast-forwarding, or trajectory prediction in a separate physics scene (`PhysicsScene.Simulate` on a scene created with `LocalPhysicsMode.Physics3D`).

#### Pitfall

Setting `Time.fixedDeltaTime` very small (0.005) "for accuracy" makes physics run four times as often, multiplying CPU cost, and if frames get slow, the accumulator needs even more steps per frame, which makes frames slower still. Increase solver iterations on specific bodies (`solverIterations`), use continuous collision detection for fast objects, and keep the timestep at 50–60 Hz unless profiling and gameplay demand otherwise.

#### Verify it

- Toggle `mode` between None, Interpolate and Extrapolate at 30, 60 and 144 fps and watch the object.
- Use the **Physics Debugger** (Window › Analysis) to view contacts and the Profiler's Physics module for body and contact counts.
- Run the same scene twice in `SimulationMode.Script` with identical inputs and compare final positions; then change object creation order and compare again.

#### Check your understanding

1. In what order do `FixedUpdate`, the physics simulation and collision callbacks happen within a fixed step?
2. What exactly does Interpolate render, and what's its cost?
3. Why can't you rely on PhysX producing identical results on two players' machines?

#### Discussion question

A competitive multiplayer game needs physics-driven gameplay (a ball, cars) that feels responsive for every player. Compare server-authoritative physics with client prediction, deterministic lockstep with a deterministic physics engine, and client-authoritative physics with validation. Which would you choose and why?

#### Summary

Each fixed step runs scripts' `FixedUpdate`, syncs transforms, simulates PhysX, writes poses and dispatches callbacks. Interpolation renders smoothly one step behind; without it, objects jitter when frame and physics rates differ. Keep the timestep moderate and tune per-body settings instead. PhysX isn't deterministic across machines, so networked games replicate state from an authority.

<a id="lecture-08"></a>
### Lecture 08 — The Job System and native containers

#### You will be able to

- Write, schedule and chain jobs with dependencies.
- Use native containers and explain the safety system's rules.
- Move Transform updates and physics queries into jobs.

#### Why this matters

Most Unity game code runs on the main thread while other cores sit idle. The Job System is Unity's safe way to use them, and it's the foundation for Burst, ECS and many engine systems. It's the most effective tool when the Profiler shows the main thread busy with data-parallel work.

#### Key definitions

- **Job**: a struct implementing `IJob`, `IJobFor`, `IJobParallelFor` or similar, containing data and an `Execute` method.
- **Worker threads**: one per core (minus the main and render threads), managed by Unity's job scheduler.
- **JobHandle**: a token for a scheduled job, used for dependencies and completion.
- **Native container**: `NativeArray<T>` and friends: unmanaged memory accessible from jobs, with explicit allocation and disposal.
- **Safety system**: editor-time checks (via `AtomicSafetyHandle`) that detect conflicting access between jobs and the main thread.

#### How it works

Jobs copy their struct to the worker; native containers inside them are pointers to shared unmanaged memory. Because jobs can't contain managed references, the GC never touches their data and Burst can compile them.

**Scheduling.** `Schedule()` queues a job and returns a `JobHandle`; passing a handle as a dependency makes one job wait for another. `JobHandle.ScheduleBatchedJobs()` kicks queued jobs to workers. `Complete()` blocks the calling thread until the job is done (and the main thread may help execute jobs while waiting). Schedule early in the frame and complete as late as possible to overlap work.

**Parallel jobs.** `IJobParallelFor`/`ScheduleParallel` split an index range into batches processed by different workers. Each `Execute(i)` may write only index `i` of a container unless the container is marked otherwise.

**Safety rules** (editor checks, removed in builds):

- Two scheduled jobs can't write the same container unless one depends on the other.
- The main thread can't read or write a container while a job that uses it is running; call `Complete()` first.
- `[ReadOnly]` containers can be read by many jobs at once.
- Disposing a container in use, or forgetting to dispose, is reported.

**Allocators.** `Allocator.Temp` (fast, valid within the frame or job), `Allocator.TempJob` (for jobs, must be disposed within four frames), `Allocator.Persistent` (long-lived, slowest to allocate). `NativeArray.Dispose(jobHandle)` disposes after a job completes.

#### Unity example

```csharp
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Jobs;

public class Swarm : MonoBehaviour
{
    [SerializeField] private Transform prefab;
    [SerializeField] private int count = 5000;
    [SerializeField] private Transform target;

    TransformAccessArray _transforms;
    NativeArray<float3> _velocities;
    JobHandle _handle;

    void Start()
    {
        var list = new Transform[count];
        for (int i = 0; i < count; i++)
            list[i] = Instantiate(prefab, UnityEngine.Random.insideUnitSphere * 50f, Quaternion.identity);
        _transforms = new TransformAccessArray(list);
        _velocities = new NativeArray<float3>(count, Allocator.Persistent);
    }

    void Update()
    {
        var steer = new SteerJob
        {
            target = target.position,
            dt = Time.deltaTime,
            velocities = _velocities,
        };
        _handle = steer.Schedule(_transforms);          // parallel over transforms, on workers
    }

    void LateUpdate() => _handle.Complete();            // finish before rendering reads transforms

    void OnDestroy()
    {
        _handle.Complete();
        _transforms.Dispose();
        _velocities.Dispose();
    }

    [BurstCompile]
    struct SteerJob : IJobParallelForTransform
    {
        public float3 target;
        public float dt;
        public NativeArray<float3> velocities;          // each index written only by its own Execute

        public void Execute(int index, TransformAccess transform)
        {
            float3 pos = transform.position;
            float3 desired = math.normalizesafe(target - pos) * 10f;
            float3 v = math.lerp(velocities[index], desired, 1f - math.exp(-3f * dt));
            velocities[index] = v;
            transform.position = pos + v * dt;
            if (math.lengthsq(v) > 0.01f) transform.rotation = quaternion.LookRotationSafe(v, math.up());
        }
    }
}
```

#### Walk through

- `TransformAccessArray` lets jobs read and write Transforms in parallel (grouped by hierarchy root; objects with different roots parallelise best).
- `Update` schedules the job and returns immediately; the main thread continues with other scripts while workers move 5 000 objects. `LateUpdate` completes it before rendering.
- `velocities[index]` is written only at the job's own index, which satisfies the parallel-write rule. Writing `velocities[index + 1]` would trigger a safety error in the editor.
- `[BurstCompile]` (next lecture) makes `Execute` native SIMD code; `Unity.Mathematics` types (`float3`, `math.*`) are what Burst optimises best.
- `OnDestroy` completes outstanding work before disposing; disposing a container a running job uses is an error.

#### Pitfall

```csharp
void Update()
{
    var handle = job.Schedule(count, 64);
    handle.Complete();                       // immediately waits
}
```

Scheduling and completing immediately keeps the main thread idle while workers run, gaining little, and paying scheduling overhead. Schedule early (or in `Update`) and complete late (`LateUpdate`, or next frame for results that can lag one frame). Also avoid tiny jobs: per-job overhead is a few microseconds, so batch work into large enough chunks.

#### Verify it

- In the Profiler's Timeline, find `SteerJob` on the worker threads and check how long the main thread waits in `Complete`.
- Remove `[BurstCompile]` and compare job duration.
- Introduce a deliberate conflict (two jobs writing `_velocities` without a dependency) and read the safety system's error.

#### Check your understanding

1. Why can't jobs contain managed references such as `List<T>` or a `GameObject`?
2. What are two rules the safety system enforces, and why are the checks only in the editor?
3. Why should you schedule jobs early and complete them late, and what happens if you call `Complete()` right after `Schedule()`?

#### Discussion question

The Job System trades convenience (no managed objects, explicit disposal, struct-only data) for safety and performance. For which parts of a typical action game would you use jobs, and which would you deliberately keep on the main thread in plain MonoBehaviours?

#### Summary

Jobs are structs with unmanaged data scheduled on worker threads, chained with `JobHandle` dependencies. Native containers hold shared data with explicit allocation and disposal, and the editor's safety system catches races and leaks. `IJobParallelFor` and `IJobParallelForTransform` spread work across cores. Schedule early, complete late, and batch work into meaningful chunks.

<a id="lecture-09"></a>
### Lecture 09 — Burst and SIMD

#### You will be able to

- Explain what the Burst compiler does differently from Mono and IL2CPP.
- Write Burst-friendly code with `Unity.Mathematics` and recognise what prevents vectorisation.
- Use the Burst Inspector to check generated code.

#### Why this matters

Burst routinely makes job code an order of magnitude faster than the same C# under Mono, often matching hand-written C++. But small changes (a branch, a managed call, the wrong data layout) can silently disable its best optimisations. Knowing what Burst needs keeps the speed.

#### Key definitions

- **Burst**: an LLVM-based compiler for a subset of C# ("High Performance C#"), used for jobs and static methods marked `[BurstCompile]`.
- **SIMD**: single instruction, multiple data: one instruction processing 4–16 values (SSE/AVX on x64, Neon on Arm).
- **Auto-vectorisation**: the compiler turning a scalar loop into SIMD instructions.
- **Aliasing**: two pointers or containers that may refer to the same memory, which blocks many optimisations.
- **FloatMode / FloatPrecision**: Burst options trading accuracy and determinism for speed.

#### How it works

Burst compiles the IL of a job (and everything it calls) with LLVM, in the editor (asynchronously, on demand) and ahead of time for builds. Because the subset excludes managed objects, exceptions (outside of editor checks), virtual calls and the GC, Burst can assume much more than a general C# compiler:

- **No aliasing by default** between native containers in a job: two `NativeArray`s are assumed not to overlap (`[NoAlias]` semantics), so loads and stores can be reordered and vectorised.
- **Unity.Mathematics** types (`float4`, `float3x3`, `math.dot`) map directly to SIMD registers and intrinsics.
- **Loop vectorisation**: simple loops over arrays without data-dependent branches or cross-iteration dependencies become SIMD; `Unity.Burst.CompilerServices.Loop.ExpectVectorized()` turns a failed vectorisation into a compile error.
- **Intrinsics**: `Unity.Burst.Intrinsics` exposes x86 and Arm instructions directly when you need them.
- **Floating point**: by default Burst keeps strict IEEE semantics per platform; `FloatMode.Fast` allows reassociation (faster, slightly different results); `FloatMode.Deterministic` aims for identical results across platforms.

Data layout matters as much as code: **structure of arrays** (separate `NativeArray<float>` for x, y, z, or ECS chunks) vectorises better than an array of large structs where each loop touches one field.

#### Unity example

```csharp
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;

public class BurstBench : MonoBehaviour
{
    const int N = 1_000_000;

    void Start()
    {
        var a = new NativeArray<float>(N, Allocator.TempJob);
        var b = new NativeArray<float>(N, Allocator.TempJob);
        var result = new NativeArray<float>(N, Allocator.TempJob);
        for (int i = 0; i < N; i++) { a[i] = i * 0.001f; b[i] = 1f - i * 0.0005f; }

        var sw = System.Diagnostics.Stopwatch.StartNew();
        new ScalarJob { a = a, b = b, result = result }.Run();          // Run(): on this thread, no Burst attribute
        Debug.Log($"Without Burst: {sw.Elapsed.TotalMilliseconds:F2} ms");

        sw.Restart();
        new BurstJob { a = a, b = b, result = result }.Run();
        Debug.Log($"With Burst:    {sw.Elapsed.TotalMilliseconds:F2} ms (first run includes compile in the editor unless synchronous compilation is on)");

        sw.Restart();
        float dist = BurstMath.SumOfDistances(ref a, ref b);
        Debug.Log($"Burst static method: {sw.Elapsed.TotalMilliseconds:F2} ms, result {dist}");

        a.Dispose(); b.Dispose(); result.Dispose();
    }

    struct ScalarJob : IJob
    {
        [ReadOnly] public NativeArray<float> a, b;
        public NativeArray<float> result;
        public void Execute()
        {
            for (int i = 0; i < a.Length; i++) result[i] = math.sqrt(a[i] * a[i] + b[i] * b[i]);
        }
    }

    [BurstCompile(FloatMode = FloatMode.Fast)]
    struct BurstJob : IJob
    {
        [ReadOnly] public NativeArray<float> a, b;
        public NativeArray<float> result;
        public void Execute()
        {
            for (int i = 0; i < a.Length; i++) result[i] = math.sqrt(a[i] * a[i] + b[i] * b[i]);   // vectorised
        }
    }
}

[BurstCompile]
public static class BurstMath
{
    [BurstCompile]
    public static float SumOfDistances(ref NativeArray<float> a, ref NativeArray<float> b)
    {
        float sum = 0;
        for (int i = 0; i < a.Length; i++) sum += math.abs(a[i] - b[i]);   // reduction: vectorised with FloatMode.Fast only
        return sum;
    }
}
```

#### Walk through

- `ScalarJob` has the same loop but no `[BurstCompile]`, so it runs as ordinary Mono/IL2CPP code with bounds checks on every access.
- `BurstJob`'s loop has independent iterations, no branches and non-aliasing inputs: Burst emits SIMD code computing 4 (SSE/Neon) or 8 (AVX2) results per instruction. Typical speedups are 5–20× over Mono.
- `BurstMath.SumOfDistances` shows a Burst-compiled static method callable from normal code. Its loop is a **reduction** (each iteration adds to `sum`); vectorising it changes the order of additions, which strict floating-point mode forbids. With `FloatMode.Fast` on the class or method, Burst can vectorise it.
- In the editor, Burst compiles asynchronously by default, so the first run may execute the non-Burst version; enable **Jobs › Burst › Synchronous Compilation** (or `CompileSynchronously = true`) for benchmarks.

#### Pitfall

Calling a managed or non-Burst-compatible API inside a Burst job (a `Debug.Log` with string concatenation, a static mutable field, a `class` method) produces a Burst compile error, or, with `BurstCompile` on a method that's sometimes called from managed code, silently falls back. More subtly, a data-dependent `if` inside the loop or writing to an array through an index that might overlap another array prevents vectorisation without any error. Use `math.select` for branchless code, keep loops simple, and check the Burst Inspector.

#### Verify it

- Open **Jobs › Burst › Open Inspector**, select `BurstJob`, and look for packed SIMD instructions (`vsqrtps`, `vmulps` on x64; `fsqrt v0.4s` on Arm) in the loop.
- Add `Loop.ExpectVectorized()` inside the loop, then add an `if` on the data and read the compile error.
- Compare `FloatMode.Default` and `FloatMode.Fast` on the reduction, in speed and in the last digits of the result.

#### Check your understanding

1. What assumptions can Burst make that a general C# compiler can't, and how do they help vectorisation?
2. Why does a floating-point sum often fail to vectorise in strict mode?
3. Why does structure-of-arrays layout often run faster than an array of structs in Burst code?

#### Discussion question

Burst effectively created a second, restricted C# dialect inside Unity. What are the benefits and costs of this approach compared with letting performance-critical code be written in C++ (as Unreal does), or relying on a general-purpose JIT to get faster over time?

#### Summary

Burst compiles a restricted, unmanaged subset of C# with LLVM, assuming no aliasing and no managed objects, which enables aggressive SIMD vectorisation. `Unity.Mathematics` types map to SIMD registers, simple loops over structure-of-arrays data vectorise best, and floating-point modes trade exactness for speed. Verify with the Burst Inspector and `Loop.ExpectVectorized`.

## Phase IV — Rendering and data-oriented design

<a id="lecture-10"></a>
### Lecture 10 — The Scriptable Render Pipeline and batching

#### You will be able to

- Describe how URP renders a frame: culling, render passes and draw submission.
- Explain the SRP Batcher, GPU instancing, static batching and the GPU Resident Drawer.
- Diagnose a CPU-bound rendering frame with the Frame Debugger.

#### Why this matters

On many games, especially on mobile and in large scenes, the CPU cost of **preparing** draws is the bottleneck, not the GPU drawing them. Understanding how URP builds and batches draws is what lets you scale scenes from hundreds to tens of thousands of objects.

#### Key definitions

- **Scriptable Render Pipeline (SRP)**: the C# framework URP and HDRP are built on; the pipeline decides what to render and in which passes.
- **Culling**: removing objects outside the camera frustum (and occluded ones, with occlusion culling).
- **Draw call**: a command to draw a mesh with a material; **SetPass call**: a change of shader pass/render state.
- **SRP Batcher**: batches draws that share a shader variant, keeping per-material and per-object data in persistent GPU buffers.
- **GPU instancing**: drawing many copies of one mesh/material in one call with per-instance data.
- **GPU Resident Drawer**: Unity 6's GPU-driven path that renders GameObjects with `BatchRendererGroup`, moving most per-object work off the CPU.

#### How it works

A URP frame (simplified):

```mermaid
flowchart LR
    A[Cull per camera<br/>frustum, occlusion, LOD] --> B[Shadow passes<br/>per light cascade]
    B --> C[Depth / normals prepass<br/>if needed]
    C --> D[Opaque pass<br/>sorted front to back]
    D --> E[Skybox]
    E --> F[Transparent pass<br/>sorted back to front]
    F --> G[Post-processing<br/>bloom, tonemapping]
    G --> H[UI overlay, present]
```

For each pass, the pipeline gathers visible renderers, sorts them, and submits draws. The CPU cost per draw comes mainly from **state changes**: binding a shader, uploading material properties and per-object constants (transform matrices).

- **SRP Batcher** (on by default): material properties live in persistent GPU constant buffers (`UnityPerMaterial`), per-object data in a large buffer, so consecutive draws using the **same shader variant** only need a small offset change, even with different materials. Requires shaders to declare properties in the `UnityPerMaterial` CBUFFER (all URP shaders and Shader Graph do). `MaterialPropertyBlock`s break SRP Batcher compatibility for that renderer.
- **GPU instancing**: identical mesh + material drawn with one call and per-instance data; useful for vegetation and crowds, and via `Graphics.RenderMeshInstanced`.
- **Static batching**: combines static meshes sharing a material into big meshes at build time; fewer draws, more memory.
- **GPU Resident Drawer** (Unity 6, Forward+ path): uploads renderer data once to the GPU and issues instanced, GPU-culled draws through the `BatchRendererGroup` API, cutting CPU cost dramatically for scenes with many static or similar objects. Combined with **GPU occlusion culling**.

#### Unity example

```csharp
using UnityEngine;
using UnityEngine.Rendering;

// Draw 10 000 instances without GameObjects: one mesh, one material, per-instance matrices.
public class InstancedField : MonoBehaviour
{
    [SerializeField] private Mesh mesh;
    [SerializeField] private Material material;        // enable "GPU Instancing" on the material
    [SerializeField] private int count = 10_000;

    Matrix4x4[] _matrices;
    RenderParams _params;

    void Start()
    {
        _matrices = new Matrix4x4[count];
        for (int i = 0; i < count; i++)
        {
            var pos = new Vector3(i % 100, 0, i / 100) * 1.5f;
            _matrices[i] = Matrix4x4.TRS(pos, Quaternion.Euler(0, i * 37 % 360, 0), Vector3.one * Random.Range(0.5f, 1.2f));
        }
        _params = new RenderParams(material)
        {
            shadowCastingMode = ShadowCastingMode.On,
            receiveShadows = true,
            worldBounds = new Bounds(new Vector3(75, 0, 75), new Vector3(160, 20, 160)),
        };
    }

    void Update()
    {
        // Up to 1023 instances per call on some platforms; the API splits larger counts internally.
        Graphics.RenderMeshInstanced(_params, mesh, 0, _matrices);
    }
}
```

#### Walk through

- `Graphics.RenderMeshInstanced` submits all instances in as few draw calls as the platform allows, with no GameObjects, Transforms or per-object culling: a few hundred microseconds of CPU for 10 000 objects instead of milliseconds.
- `worldBounds` is used for culling the whole batch; per-instance culling would need a compute shader or BatchRendererGroup.
- The material must have **Enable GPU Instancing** ticked and a shader that supports instancing (URP Lit does).
- For thousands of regular GameObjects instead, the **GPU Resident Drawer** (URP Asset › GPU Resident Drawer: Instanced Drawing, with Forward+) gives similar gains without custom code.

#### Pitfall

Giving every object a unique material instance (via `renderer.material` or by duplicating materials for colour variations) multiplies SetPass calls and memory and defeats instancing. With the SRP Batcher, many materials sharing **one shader variant** are fine, but many **shader variants** (different keywords enabled per material) aren't. Vary colours with per-instance data, vertex colours, texture atlases or a shared material with a property driven per object in a Batcher-compatible way (such as the GPU Resident Drawer's per-instance overrides or ECS material properties).

#### Verify it

- Open the **Frame Debugger**, step through the opaque pass and read why consecutive draws weren't batched ("Objects have different materials", "SRP: Node use different shader keywords").
- Check the **Rendering Statistics** (Game view › Stats) and the Profiler's Rendering module for draw calls, SetPass calls and batches.
- Toggle the SRP Batcher and the GPU Resident Drawer in the URP Asset and compare CPU frame time in a scene with many objects.

#### Check your understanding

1. What does the SRP Batcher keep on the GPU that makes switching materials cheap, and what breaks compatibility?
2. When would you use `Graphics.RenderMeshInstanced` instead of GameObjects?
3. Why are the opaque and transparent passes sorted in opposite orders?

#### Discussion question

GPU-driven rendering (GPU culling, indirect draws, resident scene data) moves work from the CPU to the GPU. For a mobile game versus a high-end PC game, how would you decide which batching and culling strategies to rely on?

#### Summary

URP culls per camera, renders shadow, opaque, skybox, transparent and post-processing passes, and submits draws whose CPU cost is dominated by state changes. The SRP Batcher makes material changes cheap within a shader variant, instancing draws many copies in one call, static batching merges static meshes, and the GPU Resident Drawer moves per-object work to the GPU. The Frame Debugger tells you why draws didn't batch.

<a id="lecture-11"></a>
### Lecture 11 — Shaders and the GPU

#### You will be able to

- Describe the GPU pipeline from vertices to pixels and where shaders run.
- Read and write a simple URP shader in HLSL, and relate it to Shader Graph.
- Explain shader variants, overdraw and why mobile GPUs differ.

#### Why this matters

When the Profiler shows the CPU waiting on the GPU, the problem is in shaders, resolution, overdraw or post-processing. Many visual effects (dissolves, outlines, water, stylised lighting) are also easiest as shaders. Understanding the GPU model lets you reason about both.

#### Key definitions

- **Vertex shader**: runs per vertex; transforms positions to clip space and passes data to the next stage.
- **Rasterisation**: turns triangles into fragments (candidate pixels), interpolating vertex outputs.
- **Fragment (pixel) shader**: runs per fragment; computes the colour.
- **Overdraw**: shading the same pixel several times (layered transparent effects, unsorted opaque objects).
- **Shader variant**: a compiled version of a shader for one combination of keywords; variants multiply quickly.
- **Tile-based GPU**: most mobile GPUs, which render the screen in tiles in on-chip memory to save bandwidth.

#### How it works

```text
 vertex buffer ──► vertex shader ──► primitive assembly ──► rasteriser ──► fragment shader ──► depth/stencil test ──► blending ──► render target
                    (per vertex)                                          (per pixel)
```

- GPUs run thousands of shader invocations in parallel in groups (warps/wavefronts) executing in lockstep. **Divergent branches** within a group run both sides, so heavy branching in fragment shaders is costly.
- Cost scales with **vertices × vertex cost** and **pixels shaded × fragment cost**. At 1080p, a full-screen pass shades about two million pixels; overdraw multiplies that.
- **Early depth testing** skips fragment shaders for hidden opaque pixels, which is why opaque objects render front to back and why `discard`/alpha clipping (which disables early-Z on some hardware) has a cost.
- **Shader variants**: `#pragma multi_compile` and `shader_feature` keywords (shadows, fog, lightmaps, your own) generate one variant per combination. Too many variants inflate build time, memory and loading hitches when variants compile on first use (prewarm or use PSO tracing in Unity 6).
- **Mobile**: tile-based GPUs make bandwidth expensive: full-screen post-processing passes, high render resolution, MSAA resolves and reading back render targets cost far more than on desktop. Use render scale, fewer passes, and half-precision (`half`) where precision allows.

#### Unity example

A minimal URP unlit shader with a dissolve effect, written by hand (Shader Graph generates equivalent code):

```hlsl
Shader "Academy/Dissolve"
{
    Properties
    {
        _BaseMap ("Base Map", 2D) = "white" {}
        _BaseColor ("Base Color", Color) = (1,1,1,1)
        _NoiseMap ("Noise", 2D) = "gray" {}
        _Cutoff ("Dissolve", Range(0, 1)) = 0
        [HDR] _EdgeColor ("Edge Color", Color) = (4, 1.5, 0, 1)
    }
    SubShader
    {
        Tags { "RenderType" = "TransparentCutout" "Queue" = "AlphaTest" "RenderPipeline" = "UniversalPipeline" }
        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            TEXTURE2D(_BaseMap);  SAMPLER(sampler_BaseMap);
            TEXTURE2D(_NoiseMap); SAMPLER(sampler_NoiseMap);

            CBUFFER_START(UnityPerMaterial)          // required for SRP Batcher compatibility
                float4 _BaseMap_ST;
                half4 _BaseColor;
                half _Cutoff;
                half4 _EdgeColor;
            CBUFFER_END

            struct Attributes { float4 positionOS : POSITION; float2 uv : TEXCOORD0; };
            struct Varyings   { float4 positionCS : SV_POSITION; float2 uv : TEXCOORD0; };

            Varyings vert(Attributes v)
            {
                Varyings o;
                o.positionCS = TransformObjectToHClip(v.positionOS.xyz);   // object → clip space
                o.uv = TRANSFORM_TEX(v.uv, _BaseMap);
                return o;
            }

            half4 frag(Varyings i) : SV_Target
            {
                half noise = SAMPLE_TEXTURE2D(_NoiseMap, sampler_NoiseMap, i.uv).r;
                clip(noise - _Cutoff);                                      // discard dissolved pixels
                half4 color = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv) * _BaseColor;
                half edge = step(noise, _Cutoff + 0.05h);                   // thin glowing band at the edge
                return lerp(color, _EdgeColor, edge);
            }
            ENDHLSL
        }
    }
}
```

```csharp
// Drive it from gameplay:
static readonly int CutoffId = Shader.PropertyToID("_Cutoff");
async Awaitable DissolveAsync(Renderer r, float seconds)
{
    var mat = r.material;                                   // a per-object instance is fine for a dying enemy
    for (float t = 0; t < seconds; t += Time.deltaTime)
    {
        mat.SetFloat(CutoffId, t / seconds);
        await Awaitable.NextFrameAsync(destroyCancellationToken);
    }
    Destroy(r.gameObject);
    Destroy(mat);                                           // free the material instance
}
```

#### Walk through

- `Properties` declares what the material Inspector shows; the `CBUFFER_START(UnityPerMaterial)` block mirrors them so the SRP Batcher can keep them in a persistent GPU buffer.
- The vertex shader transforms object-space positions to clip space with URP's `TransformObjectToHClip` and passes UVs to the rasteriser, which interpolates them per pixel.
- The fragment shader samples a noise texture and `clip`s pixels below the cutoff, so the object dissolves following the noise pattern. A thin band above the cutoff gets an HDR colour that bloom makes glow.
- `half` precision is enough for colours and halves register pressure on mobile GPUs.
- The C# side animates `_Cutoff` per object; because the enemy is about to be destroyed, a material instance is acceptable, and it's destroyed afterwards.

#### Pitfall

Large, stacked transparent particles and full-screen effects on mobile: each layer shades every covered pixel again, and tile-based GPUs pay bandwidth for every blend. A single explosion of twenty overlapping 50%-screen sprites can cost more than the whole opaque scene. Use smaller and fewer particles, alpha-tested or opaque approximations, lower-resolution transparent passes, and check overdraw with the Rendering Debugger.

#### Verify it

- Use the **Rendering Debugger** (Window › Analysis) overdraw mode to visualise transparent overdraw.
- Use a GPU profiler (Xcode GPU frame capture, RenderDoc, Android GPU Inspector, PIX) to see per-pass and per-draw GPU timing.
- Check the shader's compiled variant count in the Inspector (**Compile and show code** dropdown) and the build log's "Compiled shader" report.

#### Check your understanding

1. Which shader stage runs per vertex and which per pixel, and what happens in between?
2. Why do too many shader keywords cause problems even if each variant is cheap?
3. Why is overdraw more expensive on tile-based mobile GPUs?

#### Discussion question

Shader Graph lets artists build shaders visually, while hand-written HLSL gives programmers full control. How would you split shader work between artists and programmers on a team, and how would you keep performance and variant counts under control?

#### Summary

GPUs transform vertices, rasterise triangles and shade fragments in massively parallel groups; cost scales with vertices, shaded pixels and overdraw. URP shaders declare properties in `UnityPerMaterial` for the SRP Batcher and use URP's HLSL library. Keywords create variants that cost build time and memory. Mobile tile-based GPUs make bandwidth, full-screen passes and overdraw especially expensive.

<a id="lecture-12"></a>
### Lecture 12 — Entities: archetypes, chunks and systems

#### You will be able to

- Explain how ECS stores data in archetypes and chunks and why that's cache-friendly.
- Write components, a baker and a system with `SystemAPI` queries and jobs.
- Decide when structural changes and entity command buffers are needed.

#### Why this matters

ECS is Unity's architecture for very large simulations: tens of thousands of units, projectiles or physics bodies, and the base of Netcode for Entities. It applies everything from this phase (jobs, Burst, structure-of-arrays) systematically, and understanding its memory model explains both its speed and its constraints.

#### Key definitions

- **Entity**: an ID (index + version) with no behaviour or data of its own.
- **Component**: a struct implementing `IComponentData` (or a buffer, shared, or enableable component).
- **Archetype**: a unique combination of component types; every entity belongs to exactly one.
- **Chunk**: a 16 KB block storing entities of one archetype, one array per component type.
- **System**: code that queries entities with certain components and transforms their data (`ISystem`, Burst-compatible).
- **Structural change**: adding or removing components, or creating or destroying entities, which moves entities between chunks.
- **Baking**: converting authoring GameObjects in subscenes into entity data at edit time.

#### How it works

```text
 Archetype: [LocalTransform, Velocity, Health]
 ┌────────────────────────── chunk (16 KB) ──────────────────────────┐
 │ Entity[]        e7   e12  e13  e20  ...                           │
 │ LocalTransform  t7   t12  t13  t20  ...   ← contiguous            │
 │ Velocity        v7   v12  v13  v20  ...   ← contiguous            │
 │ Health          h7   h12  h13  h20  ...                           │
 └────────────────────────────────────────────────────────────────────┘
```

- A system that moves things reads `Velocity` and writes `LocalTransform` arrays linearly through each chunk: perfect cache use and SIMD-friendly, with no pointer chasing.
- **Queries** match archetypes containing the requested components; results are cached and iterated chunk by chunk, in parallel with jobs.
- **Structural changes** move entity data between chunks and must happen on the main thread at sync points. Inside jobs, record them in an **EntityCommandBuffer** and play it back later. For frequently toggled states, **enableable components** (`IEnableableComponent`) flip a bit instead of changing archetype.
- **Change filtering** and chunk version numbers let systems skip chunks whose data hasn't changed.
- **Baking**: authoring MonoBehaviours in a subscene have `Baker<T>` classes that add components to the baked entity; at runtime, subscenes load as ready-made chunk data, very fast.

#### Unity example

```csharp
using Unity.Burst;
using Unity.Entities;
using Unity.Mathematics;
using Unity.Transforms;
using UnityEngine;

// Components: plain data
public struct Velocity : IComponentData { public float3 Value; }
public struct Lifetime : IComponentData { public float Seconds; }

// Authoring + baking: a GameObject in a subscene becomes an entity with these components
public class ProjectileAuthoring : MonoBehaviour
{
    public float speed = 20f;
    public float lifetime = 3f;

    class Baker : Baker<ProjectileAuthoring>
    {
        public override void Bake(ProjectileAuthoring a)
        {
            var e = GetEntity(TransformUsageFlags.Dynamic);
            AddComponent(e, new Velocity { Value = new float3(0, 0, a.speed) });
            AddComponent(e, new Lifetime { Seconds = a.lifetime });
        }
    }
}

// System: moves projectiles and destroys expired ones
[BurstCompile]
public partial struct ProjectileSystem : ISystem
{
    [BurstCompile]
    public void OnUpdate(ref SystemState state)
    {
        float dt = SystemAPI.Time.DeltaTime;
        var ecb = SystemAPI.GetSingleton<EndSimulationEntityCommandBufferSystem.Singleton>()
                           .CreateCommandBuffer(state.WorldUnmanaged);

        new MoveJob { DeltaTime = dt, Ecb = ecb.AsParallelWriter() }.ScheduleParallel();
    }

    [BurstCompile]
    partial struct MoveJob : IJobEntity
    {
        public float DeltaTime;
        public EntityCommandBuffer.ParallelWriter Ecb;

        void Execute(Entity entity, [ChunkIndexInQuery] int chunkIndex,
                     ref LocalTransform transform, in Velocity velocity, ref Lifetime life)
        {
            transform.Position += math.mul(transform.Rotation, velocity.Value) * DeltaTime;
            life.Seconds -= DeltaTime;
            if (life.Seconds <= 0) Ecb.DestroyEntity(chunkIndex, entity);   // structural change, deferred
        }
    }
}
```

#### Walk through

- `Velocity` and `Lifetime` are plain structs: no methods needed, no references.
- The baker runs in the editor when the subscene is saved or changed; `TransformUsageFlags.Dynamic` tells baking the entity moves, so it gets a `LocalTransform`.
- `ProjectileSystem` is a Burst-compiled unmanaged system. `IJobEntity` generates the query (entities with `LocalTransform`, `Velocity` and `Lifetime`) from the `Execute` signature: `ref` for read-write, `in` for read-only, which also feeds the dependency and change-version tracking.
- `ScheduleParallel` spreads chunks across worker threads.
- Destroying an entity is a structural change, so it's recorded in a command buffer with the chunk index (for deterministic playback order) and executed at the end of the simulation group.

#### Pitfall

Using structural changes as state flags: adding a `Stunned` component to an entity for half a second and removing it moves the entity's whole data between chunks twice, and can create many sparsely filled chunks. For frequent toggles, use an enableable component or a field; reserve structural changes for genuine changes of kind. Similarly, avoid putting managed references (`class` components) in hot systems: they can't be Burst-compiled and are stored outside chunks.

#### Verify it

- Open **Window › Entities › Hierarchy**, **Archetypes** and **Systems** to see entities, chunk utilisation and per-system timing.
- Spawn 100 000 projectiles and compare frame time with an equivalent MonoBehaviour version.
- Remove `[BurstCompile]` from the system and job and compare in the Profiler's Timeline.

#### Check your understanding

1. What is an archetype, and why does adding a component to an entity move its data?
2. Why are structural changes recorded in an EntityCommandBuffer inside jobs?
3. How does iterating chunks give better cache behaviour than iterating MonoBehaviours?

#### Discussion question

ECS asks programmers to separate data from behaviour and think in batches, which many find unnatural compared with objects that "do things". For a team adopting ECS for part of a game, how would you structure the boundary between GameObject code and ECS code, and how would you train the team?

#### Summary

ECS stores components of entities with the same archetype contiguously in 16 KB chunks and processes them with Burst-compiled, parallel systems, which makes large simulations cache- and SIMD-friendly. Structural changes move data between chunks and are deferred with command buffers; enableable components avoid them for frequent toggles. Authoring stays in GameObjects that bake into entity data.

<a id="lecture-13"></a>
### Lecture 13 — Frame-time engineering

#### You will be able to

- Set frame-time budgets per system and per platform, and monitor them.
- Use the Profiler, Profile Analyzer and on-device tools to find CPU, GPU and memory bottlenecks.
- Plan an optimisation pass that uses the techniques of this course in order of payoff.

#### Why this matters

Players feel frame-time spikes far more than average fps, and platforms (consoles, VR, mobile thermal limits) enforce hard requirements. Performance work done late and without measurements is expensive and risky; a frame-time discipline from early production is how studios ship smooth games.

#### Key definitions

- **Frame budget**: the time available per frame (16.67 ms at 60 Hz, 11.1 ms at 90 Hz, 8.33 ms at 120 Hz).
- **Percentile frame time**: the 95th/99th percentile frame time, or "1% low" fps; a better measure of smoothness than the average.
- **CPU-bound / GPU-bound**: which processor limits the frame.
- **Thermal throttling**: mobile devices reducing clock speeds when hot, so sustained performance is lower than peak.
- **Performance budget per system**: an agreed slice of the frame for AI, physics, animation, rendering, UI.

#### How it works

The method:

1. **Set budgets** per platform and per system (for example at 60 fps on mid-range mobile: rendering 6 ms, scripts 3 ms, physics 2 ms, animation 1.5 ms, UI 1 ms, headroom for spikes and throttling).
2. **Measure on target hardware** in development builds: the Profiler (CPU, GPU, Memory, Rendering modules), the **Profile Analyzer** to compare many frames and find median and worst-case costs, and platform tools (Xcode Instruments, Android GPU Inspector, PIX, Razor) for GPU and thermal behaviour.
3. **Classify the bottleneck**: main thread (scripts, physics, animation), render thread (draw submission), GPU (shaders, resolution, overdraw), or memory (GC spikes, loading hitches).
4. **Apply the right lever**, in roughly this order of payoff:

| Bottleneck | Levers (lecture) |
|---|---|
| GC spikes | remove per-frame allocations, pool, incremental GC (05) |
| Many scripts / Updates | managers, fewer updates, Jobs + Burst, ECS (02, 08, 09, 12) |
| Physics | fewer and simpler colliders, layer matrix, timestep, scripted stepping (07) |
| Render thread / draw calls | SRP Batcher, instancing, GPU Resident Drawer, fewer materials and variants (10) |
| GPU | render scale, overdraw, shader cost, shadows, post-processing (11) |
| Loading hitches | async loading, Addressables, shader prewarming, `InstantiateAsync` (03, 06) |

5. **Automate**: performance tests in CI (the Performance Testing package), frame-time telemetry in playtests, and budgets checked per milestone.

#### Unity example

```csharp
using System.Collections.Generic;
using Unity.Profiling;
using UnityEngine;

// A lightweight in-game frame-time monitor that works in release builds.
public class FrameBudgetMonitor : MonoBehaviour
{
    [SerializeField] private float budgetMs = 16.67f;
    ProfilerRecorder _mainThread, _gcAlloc, _drawCalls;
    readonly List<float> _frames = new(600);

    void OnEnable()
    {
        _mainThread = ProfilerRecorder.StartNew(ProfilerCategory.Internal, "Main Thread", 15);
        _gcAlloc = ProfilerRecorder.StartNew(ProfilerCategory.Memory, "GC Allocated In Frame");
        _drawCalls = ProfilerRecorder.StartNew(ProfilerCategory.Render, "Draw Calls Count");
    }

    void OnDisable() { _mainThread.Dispose(); _gcAlloc.Dispose(); _drawCalls.Dispose(); }

    void Update()
    {
        _frames.Add(Time.unscaledDeltaTime * 1000f);
        if (_frames.Count < 600) return;                       // ~10 s at 60 fps

        _frames.Sort();
        float p50 = _frames[_frames.Count / 2];
        float p99 = _frames[(int)(_frames.Count * 0.99f)];
        int over = _frames.FindAll(f => f > budgetMs).Count;   // fine: runs once per 10 s
        Debug.Log($"frame p50 {p50:F1} ms, p99 {p99:F1} ms, {over} frames over budget; " +
                  $"main thread {_mainThread.LastValue * 1e-6f:F2} ms, GC {_gcAlloc.LastValue} B/frame, draws {_drawCalls.LastValue}");
        _frames.Clear();
    }
}
```

#### Walk through

- `ProfilerRecorder` reads engine counters in any build: main-thread time (in nanoseconds), garbage allocated this frame and draw calls.
- Collecting 600 frame times and sorting them gives the median and the 99th percentile; a game with a 10 ms median and a 45 ms p99 *feels* worse than a steady 16 ms.
- Counting frames over budget turns smoothness into a number you can track across builds and devices.
- The LINQ-free hot path (`Add` once per frame) keeps the monitor from causing the problems it measures; the expensive part runs once every ten seconds.
- Send these numbers to telemetry in playtests to find spikes that never happen on developers' machines.

#### Pitfall

Optimising in the editor. The editor adds overhead (Inspector repaints, editor loops, safety checks, no IL2CPP, different GC settings) and runs on a powerful machine; a scene that's 5 ms in the editor might be 25 ms on a mid-range phone after five minutes of thermal throttling, or 8 ms on a console with a different bottleneck. Always confirm problems and improvements on target hardware, in a development build close to release settings, over sustained play.

#### Verify it

- Capture 300 frames on device, load them into the **Profile Analyzer**, and compare markers between two builds before and after an optimisation.
- Run a 15-minute soak test on a phone with the monitor running and watch p99 as the device heats up.
- Add a Performance Testing package test that fails if a scene's median frame time exceeds the budget.

#### Check your understanding

1. Why are percentile frame times a better target than average fps?
2. How do you tell from the Profiler whether a frame is CPU-bound or GPU-bound?
3. Why must performance be measured on target hardware over sustained play, not in the editor?

#### Discussion question

Performance is often treated as a final-phase task. Propose how a 20-person team should handle performance from pre-production to launch: who owns budgets, what is measured automatically, and how trade-offs between visual quality and frame rate are decided.

#### Summary

Set frame budgets per platform and per system, measure on target hardware with the Profiler, Profile Analyzer and platform tools, and classify the bottleneck before acting. Apply the matching lever from this course (allocations, scripts and jobs, physics, batching, GPU cost, loading), track percentile frame times rather than averages, and automate measurements so regressions are caught early.

## References

- [Unity Manual: Optimization](https://docs.unity3d.com/Manual/analysis.html) and [Profiler](https://docs.unity3d.com/Manual/Profiler.html)
- [Unity performance optimisation e-books](https://unity.com/resources) for mobile, XR, consoles and PC
- [Order of execution and the PlayerLoop API](https://docs.unity3d.com/ScriptReference/LowLevel.PlayerLoop.html)
- [Job System](https://docs.unity3d.com/Manual/job-system.html), [Burst](https://docs.unity3d.com/Packages/com.unity.burst@latest), [Entities](https://docs.unity3d.com/Packages/com.unity.entities@latest)
- [Universal Render Pipeline](https://docs.unity3d.com/Packages/com.unity.render-pipelines.universal@latest) and [writing custom shaders for URP](https://docs.unity3d.com/Packages/com.unity.render-pipelines.universal@latest/index.html?subfolder=/manual/writing-custom-shaders-urp.html)
- *Data-Oriented Design* by Richard Fabian; *Game Engine Architecture* by Jason Gregory
