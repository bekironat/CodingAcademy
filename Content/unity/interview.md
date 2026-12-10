# Unity Interview Guide

Questions you are likely to be asked in Unity developer interviews, from junior gameplay roles to senior engine-side and technical lead rounds, with model answers. Targets **Unity 6** (6000.x).

## How to use this guide

Each section is one study block of 10–20 minutes, and comes back for spaced review after 1, 4, 10, 25 and 60 days.

1. Read the question and **answer it out loud** before opening the model answer. Interviews test explanation as much as knowledge.
2. Open **Answer** and compare. Note what you missed, not just whether you were "right".
3. For coding questions, implement the answer in a scratch Unity project and test it in Play mode before reading the solution.

A good spoken answer has three parts: what the thing is, *why* Unity works that way, and an example from a game you've built (studios value shipped experience).

## Contents

- [Part I — Engine fundamentals](#part-i-engine-fundamentals) (§1–7)
- [Part II — Gameplay programming](#part-ii-gameplay-programming) (§8–14)
- [Part III — Performance](#part-iii-performance) (§15–20)
- [Part IV — Platforms, tools and pipeline](#part-iv-platforms-tools-and-pipeline) (§21–25)
- [Part V — Design and coding rounds](#part-v-design-and-coding-rounds) (§26–30)

## Part I — Engine fundamentals

### 1. GameObjects, components and composition

#### Explain Unity's GameObject–component model.

<details>
<summary>Answer</summary>

A **GameObject** is an empty container with a Transform, a name, tag, layer and active state. Behaviour and data come from **components** attached to it: renderers, colliders, rigidbodies, audio sources and your `MonoBehaviour` scripts. You build entities by **composition**: a player is a GameObject with a mesh, a collider, a Rigidbody, a `PlayerMovement`, a `Health` and a `Weapon` component, each doing one job. This avoids deep inheritance trees (a "FlyingShootingEnemy" class) and lets designers assemble variations in the editor. Components find each other with `GetComponent` or serialized references.

</details>

#### Why can't you create a MonoBehaviour with `new`?

<details>
<summary>Answer</summary>

A `MonoBehaviour` is the managed half of a native C++ component that must be attached to a native GameObject; the engine creates both together via `AddComponent<T>()` or `Instantiate`, registers it for lifecycle callbacks, and serializes it. `new MyBehaviour()` creates only a managed shell with no native counterpart, and Unity logs a warning: its `transform`, `gameObject` and callbacks won't work. Plain C# classes (not deriving from `UnityEngine.Object`) are created with `new` normally, and keeping logic in them is good design. `ScriptableObject`s are created with `ScriptableObject.CreateInstance<T>()` for the same reason.

</details>

#### Inheritance or composition for enemy types?

<details>
<summary>Answer</summary>

Mostly composition. Shared capabilities (health, movement, targeting, attacks) become separate components or plain C# strategies configured with ScriptableObject data, so a new enemy type is a new prefab or prefab variant, often without code. Inheritance is fine for a shallow hierarchy when types truly share implementation (an abstract `Weapon` with `Fire()` overridden by `Hitscan` and `Projectile`), but deep hierarchies make it hard to mix abilities and force changes in base classes. Mention interfaces (`IDamageable`) so systems interact with "anything that can take damage" regardless of type.

</details>

### 2. The lifecycle and execution order

#### What's the difference between `Awake`, `OnEnable` and `Start`?

<details>
<summary>Answer</summary>

`Awake` runs once when the object is loaded or instantiated, **even if the component is disabled** (as long as the GameObject is active), before any `Start`. `OnEnable` runs every time the component becomes enabled, including right after `Awake`. `Start` runs once, just before the component's first `Update`, and only if it's enabled. Convention: initialise your own state and cache components in `Awake`, subscribe to events in `OnEnable` (unsubscribe in `OnDisable`), and do setup that depends on other objects being initialised in `Start`, because every `Awake` in the scene has run by then.

</details>

#### `Update` vs `FixedUpdate` vs `LateUpdate`?

<details>
<summary>Answer</summary>

`Update` runs once per rendered frame with a variable `Time.deltaTime`: input, timers, gameplay logic. `FixedUpdate` runs at a fixed timestep (default 50 Hz), zero or several times per frame to keep the physics simulation in step with real time: apply forces and move rigidbodies there. `LateUpdate` runs after all `Update`s in the frame: cameras that follow a target, so they see its final position for the frame. A classic bug is reading `WasPressedThisFrame` in `FixedUpdate`, which can miss presses (no fixed step that frame) or double-count them (two steps); read input in `Update`, store it, apply it in `FixedUpdate`.

</details>

#### How do you control the order in which scripts run?

<details>
<summary>Answer</summary>

By default the order between different objects' `Awake`/`Update` calls is undefined. Options: **Script Execution Order** settings or `[DefaultExecutionOrder(n)]` on a class; architect so order doesn't matter (initialise self in `Awake`, use others in `Start`); or a manager that explicitly calls `Tick()` on its objects in a defined order, which also reduces per-object `Update` overhead. For explicit initialisation dependencies, a bootstrap scene or an `Init(dependencies)` method called by a spawner beats relying on lifecycle order.

</details>

### 3. Serialization and the Inspector

#### What does Unity serialize, and what doesn't it?

<details>
<summary>Answer</summary>

Unity serializes fields that are `public` or `[SerializeField]`, non-static, non-readonly, of a serializable type: primitives, strings, enums, Unity structs (`Vector3`, `Color`, `AnimationCurve`), references to `UnityEngine.Object`s, `[Serializable]` classes and structs, and arrays/`List<T>` of those. It doesn't serialize properties (except via `[field: SerializeField]`), dictionaries, interfaces or polymorphic fields (unless `[SerializeReference]`), multidimensional arrays, or nested lists. `[Serializable]` classes are serialized **by value** inline (no null, no shared references, no cycles), while `UnityEngine.Object` fields are serialized as references (GUID + file ID).

</details>

#### A designer says changing a default value in code didn't change anything. Why?

<details>
<summary>Answer</summary>

The field initialiser is only the default used when the component is first added (or reset). After that, the value is serialized into the scene or prefab, and deserialization overwrites the initialiser at load. Changing `= 5f` to `= 8f` in code affects only newly added components. Fixes: change values in the Inspector (or prefab), use **Reset** on the component, write an editor script to migrate values, or move tunables into a ScriptableObject so there's one place to change them.

</details>

#### What is `[SerializeReference]` for?

<details>
<summary>Answer</summary>

It serializes a field by managed reference rather than by value, so the field can hold **polymorphic** instances of plain C# classes (an `IAbility` field holding a `Dash` or a `Shield`), can be null, and can share one instance between several fields or form graphs. Costs: more serialization data, renaming or moving the class breaks references unless you use `[MovedFrom]`, and the default Inspector needs a custom drawer to pick the concrete type. It's how you build data-driven systems (ability lists, behaviour trees) without a ScriptableObject per node.

</details>

### 4. Unity's null and object lifetime

#### Why might `obj?.DoSomething()` throw `MissingReferenceException` when `if (obj != null)` doesn't?

<details>
<summary>Answer</summary>

`UnityEngine.Object` overloads `==` and `!=`: after `Destroy`, the native object is gone, and `obj == null` returns **true** even though the C# reference still points to the managed wrapper. The `?.`, `??`, `??=` and `is null` operators don't call the overload; they check the raw reference, which isn't null, so the call proceeds and touches the destroyed native object. For Unity objects use `if (obj != null)`, `if (obj)` (the implicit bool conversion), or `TryGetComponent`. This only applies to `UnityEngine.Object` types; `?.` on plain C# objects and events is fine.

</details>

#### When does `Destroy` actually destroy an object?

<details>
<summary>Answer</summary>

`Destroy` marks the object and destroys it at the end of the current frame's update loop (before rendering), calling `OnDisable` and `OnDestroy`. Until then, the object still exists, so code later in the same frame can still see it (in `FindObjectsByType`, physics queries, or child counts). `DestroyImmediate` destroys at once but is meant for editor code; in play mode it can break iteration and asset references. If logic needs the object to be gone immediately, deactivate it first (`SetActive(false)`) and then `Destroy` it.

</details>

### 5. Prefabs and ScriptableObjects

#### What's the difference between a prefab and a ScriptableObject?

<details>
<summary>Answer</summary>

A **prefab** is a saved GameObject hierarchy with components, a template you instantiate into scenes; instances exist in scenes and have Transforms and lifecycle callbacks. A **ScriptableObject** is a data asset: a single object living in the project, not in a scene, with no Transform and no `Update`. Use prefabs for things that exist in the world (enemies, pickups, UI panels) and ScriptableObjects for shared data and configuration (enemy stats, item definitions, level lists), event channels and runtime sets. Prefabs typically reference ScriptableObjects for their data.

</details>

#### What are prefab variants and nested prefabs, and why do they matter on a team?

<details>
<summary>Answer</summary>

**Nested prefabs** let a prefab contain instances of other prefabs that keep their link (a turret prefab inside a tank prefab; editing the turret updates every tank). **Variants** inherit from a base prefab and store only their overrides (an ice-enemy variant overriding material and speed). On a team they reduce duplication and merge conflicts: a change to the base propagates to all variants, and people can edit different prefabs instead of one huge scene. Pitfalls: deep variant chains become hard to reason about, and overrides can silently mask base changes, so review overrides regularly.

</details>

#### What's the danger of modifying ScriptableObjects at runtime?

<details>
<summary>Answer</summary>

In the editor, the asset itself is modified, so changes persist after leaving play mode (and may get committed), while in a build changes are lost when the asset is unloaded or the game restarts. Behaviour differs between editor and build, and data written by one test run leaks into the next. Treat SO assets as read-only at runtime, and keep runtime state in components or in instantiated copies (`Instantiate(so)`), or explicitly reset state in `OnEnable`/when entering play mode (with Enter Play Mode Options configured, domain reload may also be disabled, so statics and SO state survive between play sessions).

</details>

### 6. Transforms, vectors and quaternions

#### Why does Unity use quaternions for rotation?

<details>
<summary>Answer</summary>

Euler angles (three successive rotations) suffer from **gimbal lock** (losing a degree of freedom when two axes align), have multiple representations for the same orientation, and interpolate badly (the path between two Euler triples can swing wildly). Quaternions represent orientation as a 4-component unit vector, compose by multiplication, interpolate smoothly along the shortest arc with `Slerp`, and are cheap to normalise. You rarely edit components directly: use `Quaternion.Euler`, `LookRotation`, `AngleAxis`, `RotateTowards` and `q * vector`.

</details>

#### How do you check whether a target is in front of an enemy and within a 90° field of view?

<details>
<summary>Answer</summary>

```csharp
bool CanSee(Transform target, float maxDistance)
{
    Vector3 toTarget = target.position - transform.position;
    if (toTarget.sqrMagnitude > maxDistance * maxDistance) return false;
    float cosHalfFov = Mathf.Cos(45f * Mathf.Deg2Rad);
    if (Vector3.Dot(transform.forward, toTarget.normalized) < cosHalfFov) return false;
    return !Physics.Linecast(eye.position, target.position, obstacleMask);   // line of sight
}
```

The dot product of two unit vectors is the cosine of the angle between them; comparing with the cosine of half the field of view avoids `acos`. Use `sqrMagnitude` for the distance check, and a linecast or raycast for occlusion.

</details>

### 7. Time and the game loop

#### Why multiply by `Time.deltaTime`, and when is that still wrong?

<details>
<summary>Answer</summary>

`Update` runs at a variable frame rate; moving `speed` units per frame would make the game twice as fast at 120 fps as at 60. Multiplying by `deltaTime` converts per-second rates into per-frame amounts. It's still wrong for: values applied once (an instant impulse, a jump velocity), physics forces in `FixedUpdate` with `ForceMode.Force` (already scaled by the step), and exponential smoothing written as `Lerp(a, b, k * deltaTime)`, which isn't truly frame-rate independent; use `Lerp(a, b, 1 - Mathf.Exp(-k * deltaTime))` or `SmoothDamp`. Also, `deltaTime` can spike after a hitch, so clamp it (`Time.maximumDeltaTime`) or handle large steps for gameplay that must not tunnel.

</details>

#### How would you implement pause?

<details>
<summary>Answer</summary>

Set `Time.timeScale = 0`: scaled `deltaTime` becomes 0, `FixedUpdate` stops, `WaitForSeconds` and animations using scaled time freeze. The pause menu itself uses unscaled time (`Time.unscaledDeltaTime`, Animator **Update Mode: Unscaled Time**, `WaitForSecondsRealtime`). Also switch input action maps (Player off, UI on), pause audio (`AudioListener.pause` or a mixer snapshot) and make sure systems that use real time (network, `async` timers) respect the pause. A more explicit alternative is a game-state service that systems check, which gives finer control (pausing gameplay but not ambient animations).

</details>

## Part II — Gameplay programming

### 8. Physics

#### Why shouldn't you move a Rigidbody by setting `transform.position`?

<details>
<summary>Answer</summary>

Setting the Transform teleports the body: the physics engine doesn't sweep the movement, so it can pass through colliders or end up overlapping them and get violently pushed out, collision callbacks may be missed, and interpolation is broken. It also forces a sync of the transform to the physics scene. Move dynamic bodies with forces or by setting `linearVelocity`, and kinematic bodies with `MovePosition`/`MoveRotation`, in `FixedUpdate`. Transform changes are fine for teleports that are meant to be teleports (respawn).

</details>

#### A fast bullet passes through a thin wall. How do you fix it?

<details>
<summary>Answer</summary>

That's tunnelling: with discrete collision detection, the bullet is in front of the wall in one physics step and behind it in the next. Fixes: set the Rigidbody's **Collision Detection** to Continuous or Continuous Dynamic (or Continuous Speculative); make walls thicker; reduce the fixed timestep; or, usually best for bullets, don't simulate them as rigidbodies at all: raycast (hitscan) each frame from the previous position to the new one (`Physics.Raycast(prevPos, dir, distanceThisFrame)`), which is cheap and never tunnels.

</details>

#### When do collision and trigger callbacks fire?

<details>
<summary>Answer</summary>

Collision callbacks (`OnCollisionEnter`) fire when two non-trigger colliders touch and at least one has a **non-kinematic** Rigidbody. Trigger callbacks fire when at least one collider is a trigger and at least one of the two objects has a Rigidbody (kinematic is fine). Static-vs-static never reports. Both objects' scripts receive the callback, and they're called after the physics step, before `Update`. Layer collision settings can disable pairs entirely. Disabled scripts still receive collision callbacks (so you can enable from a collision), which surprises people.

</details>

### 9. Input

#### Why use the Input System's actions instead of reading keys directly?

<details>
<summary>Answer</summary>

Actions decouple gameplay from devices: code reads "Jump" or "Move", and bindings map keyboard, gamepad, touch and XR controls to them, including composites (WASD to a Vector2) and processors (deadzones, inversion). That gives rebinding support, multiple control schemes, local multiplayer (`PlayerInput` per player with device pairing), and switching action maps by context (gameplay vs UI vs vehicle). Reading `Keyboard.current.spaceKey` hard-codes one device and duplicates logic per device.

</details>

#### Polling vs callbacks for input: which do you use?

<details>
<summary>Answer</summary>

Poll continuous values (`Move`, `Look`) every frame with `ReadValue<T>()` in `Update`; that's simple and naturally frame-synchronised. For discrete actions, either poll with `WasPressedThisFrame()` or subscribe to `performed` callbacks; callbacks are convenient for UI-like events and rare actions, but they can fire outside your `Update` (depending on the update mode), so they should usually just record intent ("jump requested") that gameplay code consumes at the right time. Unsubscribe in `OnDisable`.

</details>

### 10. Coroutines and async

#### How do coroutines work under the hood?

<details>
<summary>Answer</summary>

A coroutine method returning `IEnumerator` is compiled by C# into an iterator state machine. `StartCoroutine` hands the enumerator to the engine, which calls `MoveNext()`; each `yield return` value tells the scheduler when to resume (`null`: next frame; `WaitForSeconds`: after the time; another coroutine: when it ends). The engine stores it per MonoBehaviour and resumes it at the appropriate point of the player loop. Consequences: coroutines run on the main thread (not in parallel), stop when the GameObject is deactivated or destroyed, allocate the iterator and any `new WaitForSeconds` objects, and can't return values or use try/catch around yields.

</details>

#### Coroutines vs `async`/`await` in Unity?

<details>
<summary>Answer</summary>

Unity 6's `Awaitable` provides frame-aware awaits (`NextFrameAsync`, `WaitForSecondsAsync`, `FixedUpdateAsync`), resumes on the main thread, is pooled to avoid allocations, and supports thread switching (`BackgroundThreadAsync`/`MainThreadAsync`). Async methods can return values, compose, and use try/catch. But they **aren't tied to a GameObject's lifetime**: pass `destroyCancellationToken` or they keep running after the object is destroyed. `async void` exceptions are logged rather than crashing, but are easy to miss. Using `Task` in Unity works but allocates and resumes via the synchronization context. Coroutines remain simpler for straightforward sequences and are everywhere in legacy code.

</details>

#### Can you call Unity APIs from another thread?

<details>
<summary>Answer</summary>

No, most of the Unity API (anything touching GameObjects, components, Transforms, physics queries, assets, rendering) must be called from the main thread; doing otherwise throws or crashes. Background threads (Tasks, `Awaitable.BackgroundThreadAsync`) can do pure C# work: pathfinding on your own data, parsing, compression, procedural generation into arrays. For parallel work on engine data, use the **Job System** with Burst, which provides safe access to native containers and some engine data (`TransformAccessArray`, batched raycasts with `RaycastCommand`).

</details>

### 11. Communication and architecture

#### How should game systems communicate? Compare the options.

<details>
<summary>Answer</summary>

- **Direct serialized references**: explicit and fast; good within a prefab or for tightly related objects.
- **C# events / `Action`**: publisher doesn't know subscribers; type-safe; must unsubscribe.
- **UnityEvents**: wired in the Inspector by designers; slower, and connections are invisible in code.
- **ScriptableObject event channels**: publisher and listener share an asset, not each other; works across scenes and prefabs.
- **Singletons / service locator**: easy global access to true services (audio, save); hidden dependencies, hard to test.
- **`SendMessage`**: string-based reflection; slow and fragile, avoid.

A good answer picks by scope: references inside a feature, events between features, channels or a small set of services for global concerns, and explains the testability and coupling trade-offs.

</details>

#### What's wrong with singletons in Unity, and what would you use instead?

<details>
<summary>Answer</summary>

They create hidden global dependencies (any code can call `GameManager.Instance`), make order of initialisation fragile (an `Instance` used in another `Awake` may not be set yet), complicate scene loading and testing (you can't easily substitute a fake), and with domain reload disabled, static state leaks between play sessions. Alternatives: explicit serialized references; ScriptableObject-based services or event channels; a bootstrapper that constructs services and passes them in (`Init(IAudioService audio)`); or a DI framework such as VContainer or Zenject/Extenject. Singletons are acceptable for a few cross-cutting services if they're initialised deterministically.

</details>

### 12. State machines and AI

#### How would you implement character states (idle, run, jump, attack)?

<details>
<summary>Answer</summary>

A **finite state machine**: each state is a class (or ScriptableObject) with `Enter`, `Tick`, `Exit` and transition checks; the character holds the current state and switches cleanly, so jump logic doesn't leak into attack logic.

```csharp
public interface IState { void Enter(); void Tick(float dt); void Exit(); }

public class StateMachine
{
    public IState Current { get; private set; }
    public void Change(IState next) { Current?.Exit(); Current = next; Current.Enter(); }
    public void Tick(float dt) => Current?.Tick(dt);
}
```

Mention hierarchical state machines (a Grounded superstate containing Idle/Run), that the Animator's state machine should mirror visual states but not own gameplay logic, and alternatives for AI: behaviour trees (composable, designer-friendly), utility AI (score actions), and GOAP (planning).

</details>

#### How does NavMesh pathfinding work in Unity?

<details>
<summary>Answer</summary>

The **AI Navigation** package bakes a **NavMesh** (with a `NavMeshSurface` component) from scene geometry: a set of convex polygons representing walkable areas for an agent of a given radius, height and step size. A `NavMeshAgent` calls `SetDestination`, which runs **A\*** over the polygon graph, then steers along the corridor (string pulling) with local obstacle avoidance (RVO-style) between agents. `NavMeshObstacle` with carving cuts dynamic holes. Off-mesh links handle jumps and ladders, and areas carry traversal costs (mud costs more). You can bake at runtime for procedural levels, and query paths without moving (`NavMesh.CalculatePath`).

</details>

### 13. Animation

#### How do you keep gameplay and animation in sync?

<details>
<summary>Answer</summary>

Gameplay owns the state, animation reflects it: code sets Animator parameters (speed, grounded, triggers) from gameplay state, rather than gameplay reading animation states. For timing-critical moments (when the sword actually hits, footstep sounds), use **animation events** or curves exported from clips, so tweaking an animation moves the event with it. For root motion games, the animation drives movement and code reads `OnAnimatorMove`. Watch out for trigger parameters that stay set if a transition doesn't consume them (reset them), and hash parameter names with `Animator.StringToHash`.

</details>

#### What is root motion, and when would you use it?

<details>
<summary>Answer</summary>

Root motion takes the movement of the animation's root bone and applies it to the GameObject's Transform (or Rigidbody), so the character moves exactly as animated: no foot sliding, accurate attacks and dodges with authored movement. It suits realistic, animation-driven characters (third-person action games). In-place animation with code-driven movement gives more responsive, precisely controllable movement, which suits platformers and competitive games. Many games mix them: code-driven locomotion and root-motion attacks and dodges, with `OnAnimatorMove` to filter or scale the motion.

</details>

### 14. UI

#### uGUI vs UI Toolkit: how do you choose?

<details>
<summary>Answer</summary>

**UI Toolkit** (UXML/USS, flexbox, retained mode) is Unity's recommended system for new runtime UI and the only modern choice for editor tools; it scales well for complex, data-heavy screens (inventories, settings, menus), supports styles like CSS and data binding in Unity 6. **uGUI** (GameObjects on Canvases) remains better for world-space UI (health bars over enemies, diegetic screens), UI that uses Animator, particle effects or custom shaders heavily, and large existing projects. Many games use both: UI Toolkit for menus and HUD, uGUI for world-space elements.

</details>

#### Why can uGUI be slow, and how do you optimise it?

<details>
<summary>Answer</summary>

When any element on a Canvas changes (text, colour, position, enable state), the Canvas marks itself dirty and **rebuilds** its batches: the layout and mesh generation for the whole canvas. Layout groups recalculate recursively. Fixes: split dynamic elements (timers, health bars) onto their own sub-Canvases so static ones don't rebuild; update text only when values change; avoid Layout Groups on frequently changing content (or disable them after layout); disable **Raycast Target** on non-interactive graphics; hide with a `CanvasGroup` alpha or disable the Canvas component instead of `SetActive` on many children; pool list items in scroll views.

</details>

## Part III — Performance

### 15. Garbage collection in Unity

#### Why do Unity developers obsess over garbage allocation?

<details>
<summary>Answer</summary>

Unity's Mono and IL2CPP runtimes use the **Boehm–Demers–Weiser** collector: non-generational and non-compacting. Every collection scans the whole managed heap, so cost grows with the total heap, not just with garbage, and a collection during a frame causes a visible hitch. Incremental GC (on by default) spreads the marking over frames, but allocation still drives how often collections happen. Hence the rule: zero allocations per frame in gameplay code. Unity is moving to the **CoreCLR** runtime (experimental desktop player in Unity 6.7, planned for Unity 7) with .NET's generational GC, which makes short-lived garbage much cheaper, but frame-time discipline will still matter.

</details>

#### Name common hidden allocations in Unity code.

<details>
<summary>Answer</summary>

String concatenation and formatting (`"Score: " + score`; use `TMP_Text.SetText` with format arguments), LINQ and lambdas capturing variables, `foreach` over interfaces, boxing (value types to `object`, `enum` keys in some dictionaries, `params object[]`), `new` lists and arrays per frame, `GetComponents` without a list argument, `Physics.RaycastAll`/`OverlapSphere` (use `NonAlloc` versions), `new WaitForSeconds` in coroutines, `gameObject.tag` and `name` (allocate strings; use `CompareTag`), `Mesh.vertices` (returns a copy), `Input.touches`, Instantiate/Destroy churn. The Profiler's **GC Alloc** column with deep profiling or allocation callstacks finds them.

</details>

### 16. CPU optimisation

#### Your game runs at 40 fps on target hardware. How do you approach it?

<details>
<summary>Answer</summary>

1. Define the budget (60 fps = 16.7 ms) and **profile a development build on the target device**, not the editor.
2. Determine whether it's **CPU-bound** (main thread or render thread) or **GPU-bound** (the CPU waits on `Gfx.WaitForPresent`/`WaitForGPU`).
3. On the CPU, sort the Profiler Hierarchy by total time and look at the top items: scripts, physics, animation, UI, rendering submission.
4. Fix the biggest item, re-profile, repeat.

Typical fixes: cache lookups, remove per-frame allocations, replace thousands of `Update`s with a manager, reduce physics cost (primitive colliders, layer matrix, fewer rigidbodies), animator culling, UI canvas splitting, and moving heavy work to Jobs/Burst. For GPU: resolution scale, overdraw, shader complexity, shadows, post-processing.

</details>

#### Why is having thousands of `Update` methods slow?

<details>
<summary>Answer</summary>

Each `Update` is a call from native code into managed code through a marshalling layer, with checks per object; with thousands of objects, the per-call overhead can exceed the work itself. It also scatters execution across memory (poor cache use). A manager that holds a list of objects and calls a plain C# `Tick()` method on each in a loop removes the native-to-managed transitions, lets you control order and frequency (update distant AI every few frames), and makes it easy to move to Jobs later. ECS takes this to its conclusion.

</details>

### 17. Rendering and draw calls

#### What are draw calls and SetPass calls, and how do you reduce them?

<details>
<summary>Answer</summary>

A **draw call** is a CPU command telling the GPU to draw a mesh; a **SetPass call** changes render state (shader, material properties). The CPU cost is mostly in state changes and command preparation. Reduce them with the **SRP Batcher** (URP/HDRP default: batches objects using the same shader variant even with different materials, as long as shaders are compatible), **GPU instancing** (many copies of one mesh/material), **static batching** (combine static meshes), the **GPU Resident Drawer** in Unity 6 (GPU-driven rendering for large scenes), fewer unique materials (texture atlases), LODs, and culling (frustum, occlusion culling, layer culling distances). The Frame Debugger shows why batches break.

</details>

#### Why does `renderer.material` cause problems?

<details>
<summary>Answer</summary>

Reading `renderer.material` creates a **new material instance** for that renderer the first time (a copy of the shared material) and assigns it. That leaks memory if not destroyed, breaks batching with other objects that shared the material, and makes later changes to the shared material not affect this object. Use `sharedMaterial` to change the asset for every user, or a `MaterialPropertyBlock` (with care: it breaks SRP Batcher compatibility for that renderer) or per-instance material properties to vary values per object. If you do create instances, destroy them in `OnDestroy`.

</details>

### 18. Memory and assets

#### Resources vs Addressables vs AssetBundles?

<details>
<summary>Answer</summary>

**Resources** folders are always included in the build and indexed at startup; loading by path is simple but increases startup time and memory, and you can't update content without a new build. **AssetBundles** are archives of assets you build and load at runtime, enabling downloadable content and memory control, but managing dependencies and versions by hand is hard. **Addressables** is the system built on AssetBundles that handles dependencies, reference counting, local vs remote hosting and content updates through addresses or labels: `Addressables.LoadAssetAsync<T>("key")` and `Release(handle)`. For any project beyond a prototype, Addressables is the recommended choice.

</details>

#### How do you find and reduce memory usage on mobile?

<details>
<summary>Answer</summary>

Use the **Memory Profiler** to take snapshots on the device and see the biggest consumers: usually textures, then meshes, audio, and managed heap. Fixes: compress textures with platform formats (ASTC on mobile), correct max sizes, disable Read/Write and unneeded mipmaps; compress audio and stream music; use mesh compression and remove unused vertex channels; unload unused assets (Addressables release, `Resources.UnloadUnusedAssets` after scene changes); pool instead of growing; avoid holding references that keep assets alive. Compare snapshots before and after a level to find leaks.

</details>

### 19. Jobs and Burst

#### What do the Job System and Burst provide?

<details>
<summary>Answer</summary>

The **Job System** runs small units of work (`IJob`, `IJobParallelFor`, `IJobFor`) on worker threads, with dependencies expressed through `JobHandle`s. Jobs use **native containers** (`NativeArray<T>`, `NativeList<T>`, `NativeHashMap`) of blittable structs, and a **safety system** detects race conditions (two jobs writing the same array) in the editor. **Burst** compiles jobs and static methods to highly optimised native code with LLVM, auto-vectorising with SIMD; it requires a subset of C# (no managed objects, no exceptions in release). Together they often give 10–100× speedups for data-parallel work like simulation, procedural generation, culling and particle-like systems.

</details>

#### What can't you do inside a Burst job?

<details>
<summary>Answer</summary>

Use managed objects or reference types (classes, strings, normal arrays, `List<T>`), call most Unity APIs (GameObjects, components, physics queries except via batch commands like `RaycastCommand`), use `try/catch`, allocate managed memory, or access static mutable state (statics must be readonly or `SharedStatic<T>`). Data comes in through native containers and blittable fields, and results go out the same way. Debug.Log of constant strings and basic formatting is supported.

</details>

### 20. ECS and data-oriented design

#### What is data-oriented design, and how does Unity's ECS implement it?

<details>
<summary>Answer</summary>

Data-oriented design organises code around how data is accessed: store data of the same kind contiguously and process it in tight loops, so the CPU cache and SIMD are used well. Unity's **Entities** package implements it: an **entity** is an ID; **components** are plain structs (`IComponentData`); entities with the same set of components (an **archetype**) are stored together in 16 KB **chunks**, one array per component type. **Systems** (`ISystem`) query for component combinations and process chunks, usually in Burst-compiled parallel jobs. This scales to hundreds of thousands of objects where GameObjects would struggle. Authoring stays in GameObjects inside **subscenes**, which are **baked** into entity data.

</details>

#### When would you choose ECS over GameObjects?

<details>
<summary>Answer</summary>

When you have very large numbers of similar simulated objects (crowds, RTS units, bullets, physics debris, large worlds with streaming), when CPU performance is the bottleneck, or when you need deterministic, batch-processed simulation (networked games with Netcode for Entities). GameObjects remain more productive for small numbers of complex, unique objects, UI, and teams that rely on the wider asset store ecosystem. A hybrid approach is common: GameObjects for the player, UI and bespoke gameplay; ECS or Jobs for the mass simulation.

</details>

## Part IV — Platforms, tools and pipeline

### 21. Scripting backends and builds

#### Mono vs IL2CPP?

<details>
<summary>Answer</summary>

**Mono** JIT-compiles IL at runtime: faster builds, good for iteration, supported on desktop platforms. **IL2CPP** converts IL to C++ and compiles it with the platform's native compiler (ahead of time): required on iOS, consoles and WebGL (no JIT allowed or available), generally faster at runtime, harder to decompile, but slower to build. Because it's AOT, IL2CPP can't generate code at runtime (`Reflection.Emit`), may need help with generic virtual methods on value types, and with **managed code stripping** removes unused code, so reflection-based code (serializers, DI) needs `link.xml` or `[Preserve]`.

</details>

#### What is managed code stripping and how can it break your game?

<details>
<summary>Answer</summary>

The Unity linker analyses which types and methods are reachable from your code and scenes and removes the rest to reduce build size, more aggressively at higher stripping levels. Code reached only via reflection (a JSON library creating types by name, `Activator.CreateInstance`, DI containers, `SendMessage` targets) looks unused and gets stripped, causing `MissingMethodException` or silent failures **only in builds**. Fix with `link.xml` entries, the `[Preserve]` attribute, or by using source-generated/explicit code instead of reflection. Test release builds regularly, not just the editor.

</details>

### 22. Assemblies, packages and project structure

#### What are Assembly Definitions and why use them?

<details>
<summary>Answer</summary>

By default all scripts compile into `Assembly-CSharp.dll`, so any change recompiles everything. An **Assembly Definition** (`.asmdef`) makes a folder its own assembly with explicit references. Benefits: faster iteration (only changed assemblies and their dependents recompile), enforced architecture (the Core assembly can't reference UI), platform-specific or editor-only code, test assemblies, and reuse as packages. Costs: managing references, and circular dependencies aren't allowed, which forces you to design layers (Core ← Gameplay ← UI).

</details>

#### How would you structure a mid-sized Unity project?

<details>
<summary>Answer</summary>

Group by **feature** rather than by type where possible (`Features/Combat/{Scripts,Prefabs,Data}`), with shared code in `Core`, third-party assets isolated in their own folder (or as packages), art assets organised by owner, assembly definitions per layer or feature, an `Editor` assembly for tools, and test assemblies alongside. Scenes: a bootstrap scene plus additive feature or level scenes, so people don't edit the same scene file. Use prefabs and ScriptableObjects to reduce scene conflicts, Git LFS for binaries, Force Text serialization, and smart merge (UnityYAMLMerge) for scene and prefab conflicts.

</details>

### 23. Editor tooling

#### Give examples of editor tools you'd write to help designers.

<details>
<summary>Answer</summary>

Custom Inspectors that validate data (warn when an enemy has no attack), property drawers for domain types (a min/max slider), `[ContextMenu]` and `MenuItem` commands for repetitive tasks (bulk-renaming, generating prefabs from data), scene gizmos and `Handles` for placing spawn points or editing paths, `EditorWindow`s for databases (items, dialogue), asset post-processors that enforce import settings (texture size and compression per folder), and validation passes that run before builds. Good answers mention Undo support (`Undo.RecordObject`), marking objects dirty, and UI Toolkit for new editor UI.

</details>

#### What does `OnValidate` do, and what shouldn't you do in it?

<details>
<summary>Answer</summary>

`OnValidate` is called in the editor when a script is loaded or a value changes in the Inspector; use it to clamp values, keep derived data in sync, or validate references. Don't create or destroy objects, change other assets heavily, or call `SendMessage`/`AddComponent` there: it runs during serialization and import, and such operations can be disallowed, cause warnings, or loop. Defer such work with `EditorApplication.delayCall`. It isn't called in builds, so runtime code mustn't depend on it.

</details>

### 24. Testing and debugging

#### How do you make Unity gameplay code testable?

<details>
<summary>Answer</summary>

Keep rules and state in plain C# classes (damage calculation, inventory, scoring, state machines) that don't depend on `MonoBehaviour`, and make MonoBehaviours thin adapters (the "humble object" pattern). Inject dependencies (time, random, services) through constructors or `Init` methods. Test the plain classes with fast **Edit Mode** tests in the Unity Test Framework, and cover integration (physics, scenes, prefabs) with fewer **Play Mode** tests (`[UnityTest]` coroutines). Run them in CI with `-batchmode -runTests`. Add performance tests for critical systems and smoke tests that load every scene.

</details>

#### A bug only happens in the build, not the editor. What could cause it?

<details>
<summary>Answer</summary>

Common causes: code stripping removing reflection-only types; IL2CPP AOT limitations; script execution order differences (undefined order can change between editor and build); `#if UNITY_EDITOR` code or editor-only APIs (`AssetDatabase`) used at runtime; ScriptableObject state modified in the editor and persisting; assets loaded from paths that only exist in the project (not in `Resources`/Addressables/StreamingAssets); timing and frame rate differences (vsync, faster or slower device); platform differences (file paths, case-sensitive file systems, permissions). Debug with a Development Build, the Player log, `Debug.Log`, attaching the IDE debugger to the player ("Script Debugging" option), and the Profiler.

</details>

### 25. Multiplayer and networking

#### Explain client-server authority and how it affects gameplay code.

<details>
<summary>Answer</summary>

In an **authoritative server** model, the server (or host) owns the true game state; clients send inputs, the server simulates and replicates results. This prevents most cheating and resolves conflicts, but adds latency between input and outcome. To hide latency, clients **predict** their own movement locally and **reconcile** when the server's state differs, and remote players are **interpolated** between snapshots. **Client authority** (clients own their objects) is simpler and responsive but trust-based. In Unity, **Netcode for GameObjects** uses `NetworkObject`, `NetworkBehaviour`, `NetworkVariable<T>` and RPCs (`[Rpc(SendTo.Server)]`), and ownership determines who can write; **Netcode for Entities** provides server-authoritative prediction for ECS games.

</details>

#### What is lag compensation?

<details>
<summary>Answer</summary>

When a client shoots, it sees other players where they were roughly one round-trip ago (interpolated past positions). Lag compensation lets the server **rewind** other players' hitboxes to where the shooter saw them at the time of the shot (using a history buffer of positions), perform the hit test, then restore. It makes hitscan shooting feel fair for the shooter at the cost of the victim sometimes being hit "behind a wall" from their perspective. Servers cap the rewind window to limit abuse by high-latency clients.

</details>

## Part V — Design and coding rounds

### 26. Game architecture and patterns

#### Which design patterns do you use most in Unity, and why?

<details>
<summary>Answer</summary>

- **Component** (built in): composition of behaviours.
- **Observer** (events, event channels): decoupled communication.
- **State** (FSMs): character and AI states, game flow.
- **Object pool**: bullets, effects, enemies without GC churn.
- **Command**: input actions as objects for replays, undo in editors, AI and networking.
- **Flyweight**: ScriptableObject data shared by many instances.
- **Strategy**: swappable behaviours (movement, targeting) as classes or SO assets.
- **Service locator / DI**: access to shared services.

Back each with a concrete example from your projects and a trade-off (pools need resetting; events need unsubscribing).

</details>

#### How do you structure game flow: menus, loading, gameplay, pause, game over?

<details>
<summary>Answer</summary>

A top-level **game state machine** (Boot, MainMenu, Loading, Playing, Paused, GameOver) owned by a persistent bootstrap object or scene, where each state's `Enter`/`Exit` loads or unloads scenes additively, switches input maps, shows the relevant UI and sets time scale. Gameplay systems don't know about menus; they raise events (player died, level complete) that the flow controller reacts to. This keeps scene transitions in one place, makes it easy to add states (cutscene, shop), and avoids `DontDestroyOnLoad` objects scattered around.

</details>

### 27. Math for games

#### How do you make an object move in a circle, and orbit a moving target?

<details>
<summary>Answer</summary>

```csharp
float angle;
void Update()
{
    angle += angularSpeed * Time.deltaTime;                       // radians per second
    var offset = new Vector3(Mathf.Cos(angle), 0, Mathf.Sin(angle)) * radius;
    transform.position = target.position + offset;               // follows the target
}
```

Alternatively, `transform.RotateAround(target.position, Vector3.up, degreesPerSecond * Time.deltaTime)`, which accumulates floating-point error and doesn't follow the target's movement unless you also move with it. Parametric form is exact and easy to extend (ellipses, varying radius).

</details>

#### Explain linear interpolation and why `Lerp(current, target, 0.1f)` each frame is a problem.

<details>
<summary>Answer</summary>

`Lerp(a, b, t) = a + (b - a) * t` returns the point a fraction `t` of the way from `a` to `b`. Calling it every frame with the **current** value and a constant `t` gives exponential smoothing that never quite arrives and, more importantly, depends on frame rate: at 120 fps it converges twice as many times per second as at 60. Use `t = 1 - Mathf.Exp(-k * Time.deltaTime)` for frame-rate-independent exponential decay, `SmoothDamp` for critically damped motion, or a proper tween with fixed start, end and elapsed time (`Lerp(start, end, elapsed / duration)`) when you want a fixed duration.

</details>

### 28. Coding round: gameplay tasks

#### Implement a health component with damage, healing, invulnerability frames and events.

<details>
<summary>Answer</summary>

```csharp
public class Health : MonoBehaviour, IDamageable
{
    [SerializeField, Min(1)] private int max = 100;
    [SerializeField, Min(0)] private float invulnerableSeconds = 0.5f;

    public int Current { get; private set; }
    public bool IsDead => Current <= 0;
    public event Action<int, int> Changed;       // current, max
    public event Action Died;

    private float _invulnerableUntil;

    void Awake() => Current = max;

    public void TakeDamage(int amount)
    {
        if (amount <= 0 || IsDead || Time.time < _invulnerableUntil) return;
        Current = Mathf.Max(0, Current - amount);
        _invulnerableUntil = Time.time + invulnerableSeconds;
        Changed?.Invoke(Current, max);
        if (IsDead) Died?.Invoke();
    }

    public void Heal(int amount)
    {
        if (amount <= 0 || IsDead) return;
        Current = Mathf.Min(max, Current + amount);
        Changed?.Invoke(Current, max);
    }
}

public interface IDamageable { void TakeDamage(int amount); }
```

Points to mention: guard clauses for invalid input and death, events for UI/audio decoupling, an interface so weapons work with anything damageable, and that the rules could live in a plain C# class for testing.

</details>

#### Write a simple object pool without using `UnityEngine.Pool`.

<details>
<summary>Answer</summary>

```csharp
public class SimplePool<T> where T : Component
{
    private readonly T _prefab;
    private readonly Transform _parent;
    private readonly Stack<T> _inactive = new();

    public SimplePool(T prefab, int prewarm, Transform parent = null)
    {
        _prefab = prefab;
        _parent = parent;
        for (int i = 0; i < prewarm; i++) Release(Create());
    }

    public T Get(Vector3 position, Quaternion rotation)
    {
        T item = _inactive.Count > 0 ? _inactive.Pop() : Create();
        item.transform.SetPositionAndRotation(position, rotation);
        item.gameObject.SetActive(true);
        return item;
    }

    public void Release(T item)
    {
        item.gameObject.SetActive(false);
        _inactive.Push(item);
    }

    private T Create() => Object.Instantiate(_prefab, _parent);
}
```

Discuss: a stack reuses the most recently released (cache-warm) object, prewarming avoids spikes during play, pooled objects must reset state in `OnEnable` or a `Reset` method, guarding against double release (a `HashSet` in debug builds), and capping pool size.

</details>

### 29. Coding round: algorithms in games

#### Implement A* on a grid.

<details>
<summary>Answer</summary>

```csharp
public static List<Vector2Int> FindPath(bool[,] walkable, Vector2Int start, Vector2Int goal)
{
    var open = new PriorityQueue<Vector2Int, int>();      // .NET 6+; in Unity, a simple binary heap
    var cameFrom = new Dictionary<Vector2Int, Vector2Int>();
    var g = new Dictionary<Vector2Int, int> { [start] = 0 };
    open.Enqueue(start, Heuristic(start, goal));
    Vector2Int[] dirs = { Vector2Int.up, Vector2Int.down, Vector2Int.left, Vector2Int.right };

    while (open.TryDequeue(out var current, out _))
    {
        if (current == goal) return Reconstruct(cameFrom, current);
        foreach (var d in dirs)
        {
            var next = current + d;
            if (next.x < 0 || next.y < 0 || next.x >= walkable.GetLength(0) || next.y >= walkable.GetLength(1)) continue;
            if (!walkable[next.x, next.y]) continue;
            int cost = g[current] + 1;
            if (g.TryGetValue(next, out int old) && cost >= old) continue;
            g[next] = cost;
            cameFrom[next] = current;
            open.Enqueue(next, cost + Heuristic(next, goal));
        }
    }
    return null;   // no path

    static int Heuristic(Vector2Int a, Vector2Int b) => Mathf.Abs(a.x - b.x) + Mathf.Abs(a.y - b.y);   // Manhattan
}

static List<Vector2Int> Reconstruct(Dictionary<Vector2Int, Vector2Int> cameFrom, Vector2Int current)
{
    var path = new List<Vector2Int> { current };
    while (cameFrom.TryGetValue(current, out current)) path.Add(current);
    path.Reverse();
    return path;
}
```

Explain: f = g + h; an admissible heuristic (never overestimates) guarantees the shortest path; Manhattan for 4-way movement, octile for 8-way; stale queue entries are skipped by the `g` check. Note that Unity's Mono profile may lack `PriorityQueue` (it targets .NET Standard 2.1), so you'd write a small binary heap, and for production use NavMesh or a Burst-compiled grid search.

</details>

#### How would you find all enemies within range of the player efficiently, with 10 000 enemies?

<details>
<summary>Answer</summary>

Checking every enemy every frame is O(n) per query and fine for hundreds, but slow at 10 000 with many queries. Options: **physics overlap queries** (`OverlapSphereNonAlloc` with an enemy layer) let PhysX's broadphase do the spatial partitioning; a **spatial hash grid** (cell size ≈ query radius; each enemy registers in a cell when it moves; a query checks the 3×3 cells around the player), which is simple and O(k) per query; a quadtree/octree or k-d tree for non-uniform distributions; and for mass simulation, store positions in a `NativeArray` and use a Burst job to compute distances in parallel, comparing `distancesq` against `radius²`.

</details>

### 30. Behavioural and portfolio questions

#### Tell me about a performance problem you solved.

<details>
<summary>Answer</summary>

Use **STAR** (Situation, Task, Action, Result) with numbers. Example structure: "On our mobile racing game, frame time spiked to 45 ms every few seconds on mid-range Android devices (situation). I owned fixing it before the soft launch (task). I profiled a development build on the device, found GC.Collect spikes from 30 KB/frame of allocations, traced them with allocation call stacks to UI string formatting and a LINQ query in the AI, replaced them with `SetText` and a cached list, and pooled the tyre-smoke effects (action). Allocations dropped to zero during races, the spikes disappeared, and the 1% low frame rate went from 22 to 55 fps (result)." Interviewers look for a measurement-driven process, ownership, and what you learned.

</details>

#### What would you put in a portfolio for a Unity gameplay programmer role?

<details>
<summary>Answer</summary>

Two or three **small, finished, polished** projects rather than many prototypes: playable builds (WebGL or downloadable) plus short videos, each with a clear focus that matches the role (character controller with great feel, AI systems, tools). Link clean, readable source on GitHub with a README explaining architecture decisions, trade-offs and what you'd improve. Show breadth (gameplay, UI, tools, optimisation) and depth in one area, game jam entries for teamwork and shipping under pressure, and any shipped commercial work with your specific contributions. Be ready to walk through the code in the interview.

</details>

## References

- [Unity Manual](https://docs.unity3d.com/Manual/index.html) and [Scripting API](https://docs.unity3d.com/ScriptReference/index.html)
- [Unity best practices e-books](https://unity.com/resources) (performance optimisation, architecture, project organisation)
- [Order of execution for event functions](https://docs.unity3d.com/Manual/execution-order.html)
- *Game Programming Patterns* by Robert Nystrom
- [Entities documentation](https://docs.unity3d.com/Packages/com.unity.entities@latest) and [Netcode for GameObjects](https://docs.unity3d.com/Packages/com.unity.netcode.gameobjects@latest)
- [Red Blob Games](https://www.redblobgames.com/): pathfinding, grids and game math, beautifully explained
