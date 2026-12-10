# Godot Deep Dive — How the Engine Really Works

Thirteen lectures on what happens underneath your nodes and scripts: the object system and Variant, the servers behind the scene tree, the main loop, the GDScript compiler and VM, memory and resources, signals and deferred calls, physics, navigation, multiplayer, threading, the rendering architecture, shaders and GDExtension. For readers who finished the Introduction (or already ship Godot games) and want to reason about performance and engine behaviour the way contributors do.

Targets **Godot 4.7**. Godot is open source, so every claim here can be checked in the engine's C++ source on GitHub; each lecture names the files to read.

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **Godot example** and **Walk through** | Code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Tools, source files and experiments to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** The documentation describes supported behaviour; the source describes what one version does, and internals change between minor releases. Treat a profile from one export on one device as evidence about that setup, and re-read the source and re-measure after upgrading.

## Contents

- [Phase I — Engine architecture](#phase-i-engine-architecture) · Engine architecture
  - [01. Object, ClassDB and Variant](#lecture-01)
  - [02. Servers, RIDs and the scene tree](#lecture-02)
  - [03. The main loop: frames, physics ticks and interpolation](#lecture-03)
- [Phase II — Scripting and memory](#phase-ii-scripting-and-memory) · Scripting and memory
  - [04. Inside GDScript: from source to bytecode](#lecture-04)
  - [05. Memory, reference counting and the resource system](#lecture-05)
  - [06. Signals, Callables and deferred calls](#lecture-06)
- [Phase III — Simulation and networking](#phase-iii-simulation-and-networking) · Simulation and networking
  - [07. Physics servers, Jolt and `move_and_slide`](#lecture-07)
  - [08. The navigation server](#lecture-08)
  - [09. High-level multiplayer, inside](#lecture-09)
  - [10. Threads and thread safety](#lecture-10)
- [Phase IV — Rendering and extension](#phase-iv-rendering-and-extension) · Rendering and extension
  - [11. The rendering architecture](#lecture-11)
  - [12. Shaders, pipelines and compilation stutter](#lecture-12)
  - [13. GDExtension and frame-time engineering](#lecture-13)

## Phase I — Engine architecture

<a id="lecture-01"></a>
### Lecture 01 — Object, ClassDB and Variant

#### You will be able to

- Explain how engine classes are registered and exposed through ClassDB.
- Describe what a `Variant` is and what it costs.
- Explain how scripts attach to objects and how calls are dispatched.
- Use the reflection APIs (`get_property_list`, `call`, `get`, `set`) deliberately.

#### Why this matters

Every call from GDScript or C# into the engine, every Inspector property, every signal and every serialised value passes through two mechanisms: **ClassDB**, the registry of classes and their methods, and **Variant**, the universal value type. Understanding them explains why typed GDScript is faster, why some calls are slower than others, and how GDExtension and C# plug into the same system.

#### Key definitions

- **`Object`**: the base C++ class of everything with methods, properties and signals; nodes and resources derive from it.
- **`GDCLASS` macro**: declares a class to the type system (name, parent, casting support).
- **ClassDB**: a global registry mapping class names to their parents, methods (`MethodBind`s), properties, signals, constants and enums.
- **`_bind_methods`**: a static function each class implements to register its methods and properties with ClassDB.
- **Variant**: a tagged union that can hold any engine value: nil, bool, int, float, String, vectors, transforms, Object pointers, arrays, dictionaries, Callables and more.
- **ScriptInstance**: the per-object state of an attached script, which intercepts calls, property access and notifications.

#### How it works

```text
 C++ class Sprite2D : Node2D { GDCLASS(Sprite2D, Node2D); static void _bind_methods(); }
     _bind_methods: ClassDB::bind_method(D_METHOD("set_texture", "texture"), &Sprite2D::set_texture)
                    ADD_PROPERTY(PropertyInfo(Variant::OBJECT, "texture", ...), "set_texture", "get_texture")
 ClassDB: "Sprite2D" → { parent "Node2D", methods {...MethodBind*}, properties, signals }

 obj.call("set_texture", tex):
   Object::callp → script instance has method? → run script function
                 → else ClassDB::get_method(class, name) → MethodBind::call(obj, Variant args) → C++ function
```

- Registration happens at startup: each module registers its classes, and `_bind_methods` creates a **MethodBind** per method, a small object that knows how to convert `Variant` arguments to C++ types and call the function.
- **Properties** are pairs of setter and getter methods plus a `PropertyInfo` (type, hint, usage flags). The Inspector, serialisation (`.tscn` files) and `get`/`set` all use this list.
- **Variant** stores small values inline (int, float, Vector2, Vector3, Color, Rect2…) and larger ones (Transform3D, Projection, AABB, Basis) through a pointer to pooled memory. Strings, arrays, dictionaries and packed arrays are reference-counted with **copy-on-write** for strings and packed arrays.
- An object can have one **script**. Calls first go to the script instance (so scripts can override virtual methods like `_ready`), then to ClassDB. `ObjectDB` tracks live objects by **ObjectID**, which is how `is_instance_valid` and weak references detect freed objects.
- **Validated calls**: when the caller knows the argument types at compile time (typed GDScript, GDExtension, C# bindings), it can use a *validated* or *ptrcall* path that skips per-argument Variant type checks and conversions. That's a big part of why static typing speeds GDScript up.

#### Godot example

```gdscript
extends Node

func _ready() -> void:
    var sprite := Sprite2D.new()

    # Reflection: the same data the Inspector uses.
    for prop in sprite.get_property_list():
        if prop.usage & PROPERTY_USAGE_EDITOR and prop.type == TYPE_VECTOR2:
            print(prop.name, " : Vector2")

    print(ClassDB.get_parent_class("Sprite2D"))          # Node2D
    print(ClassDB.class_has_method("Sprite2D", "set_texture"))   # true
    print(sprite.has_signal("texture_changed"))           # true

    # Dynamic access by name goes through Variant and ClassDB lookups.
    sprite.set("offset", Vector2(4, 4))
    sprite.call("set_flip_h", true)
    print(sprite.get("offset"), " ", sprite.flip_h)

    # Variant types at runtime.
    var values: Array = [1, 2.5, "x", Vector3.ONE, sprite, [1], {}]
    for v in values:
        print(type_string(typeof(v)))
    sprite.free()                                        # Node, not in tree: free manually
```

#### Walk through

- `get_property_list()` returns the registered properties (including script-defined ones) with their types, hints and usage flags: exactly what the Inspector draws and what `.tscn` files save.
- `ClassDB` functions query the registry directly, without an instance.
- `set("offset", ...)` and `call("set_flip_h", ...)` look up the property or method **by name** at runtime and pass `Variant` arguments: flexible (used by animation tracks, tweens and serialisation) but slower than a direct typed call like `sprite.flip_h = true` in typed code.
- `typeof` returns the Variant type tag; every GDScript value is a Variant underneath.
- The sprite was never added to the tree, so nothing frees it automatically: `free()` avoids a leak.

#### Pitfall

Building hot loops on string-based dynamic calls (`call(method_name)`, `get(property_name)`, `Dictionary` lookups for every field) because it's convenient. Each call does name lookups and Variant conversions. Use typed variables and direct method calls in hot code; keep dynamic access for tools, data-driven setup and serialisation.

#### Verify it

- Read `core/object/object.h`, `core/object/class_db.cpp` and `core/variant/variant.h` in the Godot source.
- Benchmark 1,000,000 iterations of `sprite.flip_h = true` (typed) vs `sprite.set("flip_h", true)` with `Time.get_ticks_usec()`.
- Open **Help › Search Help** for any class: the documentation is generated from the same ClassDB data plus XML docs.

#### Check your understanding

1. What does `_bind_methods` do, and what would happen to a C++ method that isn't bound?
2. Why do typed GDScript calls into the engine run faster than untyped ones?
3. Which Variant types are stored inline and which through an allocation, and why does it matter?

#### Discussion question

Godot routes all scripting through one dynamic Variant/ClassDB layer, which makes it easy to add languages (GDScript, C#, GDExtension bindings) but adds overhead compared with engines whose scripting is compiled directly against C++ headers. Was that the right trade-off for Godot's goals?

#### Summary

Engine classes register their methods, properties and signals in ClassDB through `_bind_methods`; scripts and the editor use that registry by name. Values cross the boundary as Variants, small ones inline and large ones pooled or reference-counted. Typed code and GDExtension can use validated call paths that skip conversions, so typing matters for speed.

<a id="lecture-02"></a>
### Lecture 02 — Servers, RIDs and the scene tree

#### You will be able to

- Describe Godot's server architecture and the role of nodes on top of it.
- Explain what an RID is and how nodes own server resources.
- Use servers directly to bypass node overhead.
- Explain why the scene tree is single-threaded but servers can run on other threads.

#### Why this matters

Nodes are convenient but not free: each one is an Object with a name, children list, notifications and often server resources. For thousands of simple objects, talking to the servers directly is far cheaper. And knowing that nodes are clients of servers explains behaviour such as rendering lagging a frame, or physics state only updating on ticks.

#### Key definitions

- **Server**: a singleton subsystem with a flat, handle-based API: `RenderingServer`, `PhysicsServer2D/3D`, `NavigationServer2D/3D`, `AudioServer`, `DisplayServer`, `TextServer`.
- **RID (Resource ID)**: an opaque 64-bit handle identifying an object inside a server (a canvas item, a mesh instance, a physics body).
- **Scene tree**: the node hierarchy, processed on the main thread, which creates and updates server objects.
- **Canvas item / instance**: the rendering server's objects for a 2D drawable and a 3D mesh instance.

#### How it works

```text
 Sprite2D (node)                    RenderingServer
  _init: canvas_item = RS.canvas_item_create()  ──►  CanvasItem #RID
  set_texture: RS.canvas_item_add_texture_rect(canvas_item, ...)   (draw commands)
  transform changed: RS.canvas_item_set_transform(canvas_item, xform)

 RigidBody2D (node)                 PhysicsServer2D
  body = PS.body_create(); PS.body_set_space(body, space)
  each tick: server simulates → body state callback → node's transform updated
```

- Nodes **wrap** server objects: creating a `MeshInstance3D` creates an instance RID; setting its transform calls the server. The server doesn't know about nodes, names or the tree.
- Servers expose **flat, data-oriented APIs** designed to be called from anywhere and, depending on settings, processed on their own threads: rendering commands can be queued to a render thread (thread model setting), and physics can run on a separate thread.
- Because server state is separate, a node property change becomes visible to the server when the call is made, but the result (a rendered frame, a physics step) happens later.
- Using servers directly avoids per-node costs (notifications, tree traversal, Object overhead). The engine itself does this for particles, `MultiMesh` and tilemaps.
- RIDs must be **freed explicitly** with the server's `free_rid` when you create them yourself; nodes do this in their destructors.

#### Godot example

```gdscript
# Draw 5,000 moving sprites with no nodes: one canvas item each, created on the server.
extends Node2D

const COUNT := 5000
@export var texture: Texture2D
var _items: Array[RID] = []
var _positions := PackedVector2Array()
var _velocities := PackedVector2Array()

func _ready() -> void:
    var rs := RenderingServer
    for i in COUNT:
        var ci := rs.canvas_item_create()
        rs.canvas_item_set_parent(ci, get_canvas_item())      # draw under this node
        rs.canvas_item_add_texture_rect(ci, Rect2(-texture.get_size() / 2, texture.get_size()), texture.get_rid())
        _items.append(ci)
        _positions.append(Vector2(randf() * 1920, randf() * 1080))
        _velocities.append(Vector2.from_angle(randf() * TAU) * 100.0)

func _process(delta: float) -> void:
    for i in COUNT:
        var p := _positions[i] + _velocities[i] * delta
        p.x = wrapf(p.x, 0, 1920)
        p.y = wrapf(p.y, 0, 1080)
        _positions[i] = p
        RenderingServer.canvas_item_set_transform(_items[i], Transform2D(0, p))

func _exit_tree() -> void:
    for ci in _items:
        RenderingServer.free_rid(ci)                         # we created them, we free them
```

#### Walk through

- Each sprite is a **canvas item RID** on the rendering server, parented to this node's canvas item so it draws in the right place and order.
- `canvas_item_add_texture_rect` records a draw command once; per frame we only update the transform.
- Positions live in **packed arrays**, contiguous memory rather than 5,000 node objects.
- `_exit_tree` frees every RID; without it, the server objects leak for the rest of the session.
- Compared with 5,000 `Sprite2D` nodes, there's no per-node notification or tree processing. A `MultiMeshInstance2D` would be faster still (one draw call, one buffer update).

#### Pitfall

Mixing server-level and node-level control of the same object, for example changing a node's RID state directly with `RenderingServer` calls and then setting the node's own properties. The node doesn't know about your change and may overwrite it, or your change disappears when the node updates. Either own an RID yourself or let the node own it.

#### Verify it

- Read `scene/2d/sprite_2d.cpp` and see its `RenderingServer` calls, and `servers/rendering_server.h` for the API.
- Compare the Monitors (node count, process time, draw calls) for 5,000 `Sprite2D` nodes, the server version and a `MultiMeshInstance2D`.
- Toggle **Project Settings › Rendering › Driver › Threads › Thread Model** and **Physics › 2D › Run on Separate Thread** and observe profiler differences.

#### Check your understanding

1. What does a node do when you set its transform, and what does the server do with it?
2. Why must you free RIDs you create yourself?
3. Why is the server API "flat" (handles and functions) rather than object-oriented?

#### Discussion question

Godot's servers make it possible to replace subsystems (Jolt replacing Godot Physics for 3D is an example) and to bypass nodes for performance. What costs does this layering add, and where would a more tightly integrated design (like an ECS) do better?

#### Summary

Nodes are convenient front-ends that create and update objects in servers identified by RIDs. Servers have flat APIs, own their data and may process it on other threads. For large numbers of simple objects, drive servers directly (and free your RIDs), or use built-in batched nodes like MultiMesh.

<a id="lecture-03"></a>
### Lecture 03 — The main loop: frames, physics ticks and interpolation

#### You will be able to

- Trace one iteration of Godot's main loop.
- Explain how many physics ticks run per frame and why.
- Explain physics interpolation and when you need it.
- Place code in the right callback for correctness and smoothness.

#### Why this matters

Stutter on high-refresh displays, input missed at low frame rates, cameras that jitter when following physics objects and "spiral of death" freezes all come from how frames and physics ticks interleave. The fix is usually a matter of putting code in the right callback, not adding smoothing hacks.

#### Key definitions

- **`Main::iteration`**: the function that runs one iteration of the main loop.
- **Physics tick**: one fixed step of `physics_ticks_per_second` (default 60), running `_physics_process` and the physics servers.
- **Idle (process) frame**: one rendered frame, running `_process`.
- **`max_physics_steps_per_frame`**: the cap on how many physics ticks can run in one frame (default 8).
- **Physics interpolation**: rendering objects at a position interpolated between their two most recent physics states.
- **Physics jitter fix**: a small timing adjustment that keeps physics ticks aligned with frames when rates are close.

#### How it works

```text
 Main::iteration()
  ├─ compute elapsed time → how many physics steps (accumulator, capped)
  ├─ for each physics step:
  │     _physics_process on nodes (tree order) → physics servers step → body states synced → signals
  │     navigation server sync
  ├─ _process on nodes (tree order), deferred calls flushed, tweens, timers
  ├─ RenderingServer draw: interpolate transforms (if enabled) → render → present (vsync)
  └─ audio is mixed on its own thread throughout
```

- Elapsed time goes into an **accumulator**; each full tick's worth runs one physics step. At 144 fps with 60 ticks, most frames run 0 or 1 tick; at 30 fps, each frame runs 2. If the game falls far behind, at most `max_physics_steps_per_frame` ticks run, and the game slows down instead of freezing.
- Physics delta is constant. `_process` delta varies with frame time, scaled by `Engine.time_scale` like physics delta.
- Without interpolation, a body moved only in physics ticks shows its last tick position: at 144 Hz, the same position repeats for 2–3 frames, then jumps, which reads as stutter. With **physics interpolation** enabled (2D and 3D), the renderer draws each object between its previous and current tick transform using the fraction of the tick elapsed (`Engine.get_physics_interpolation_fraction()`), at the cost of up to one tick of display latency.
- Input events are gathered at the start of the iteration and dispatched before processing. Godot records the process frame **and** physics tick on which an action was pressed, so `is_action_just_pressed` works in both callbacks, but heavy work triggered from input events runs in whichever callback handles them.

#### Godot example

```gdscript
# A camera that follows a physics-driven player smoothly with physics interpolation enabled.
extends Camera2D

@export var target: CharacterBody2D
@export var follow_speed := 10.0

func _ready() -> void:
    # With physics interpolation on, the camera should move in _process and read the
    # *interpolated* transform of the target, not its raw physics position.
    process_callback = Camera2D.CAMERA2D_PROCESS_IDLE

func _process(delta: float) -> void:
    if not target:
        return
    var goal := target.get_global_transform_interpolated().origin
    global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))

func teleport_player(to: Vector2) -> void:
    target.global_position = to
    target.reset_physics_interpolation()     # don't slide visually from the old position
    global_position = to
    reset_physics_interpolation()
```

#### Walk through

- The camera updates per **rendered frame** for smoothness, while the player moves per **physics tick**.
- `get_global_transform_interpolated()` returns where the player is drawn this frame (between ticks), so the camera follows the visual position rather than the stepped physics one.
- The exponential lerp (`1 - exp(-k·dt)`) gives frame-rate-independent smoothing.
- After a teleport, `reset_physics_interpolation()` stops the renderer from interpolating across the jump, which would otherwise show the player sliding across the map for one tick.

#### Pitfall

Turning on physics interpolation and then moving a physics body by setting its position in `_process`, or making a camera follow `target.global_position` inside `_physics_process`. The first fights the interpolation (the body is drawn between tick states that `_process` keeps overwriting); the second updates the camera only on ticks, so the camera itself stutters. Move physics objects only on ticks, move cameras and visuals per frame, and read interpolated transforms.

#### Verify it

- Read `main/main.cpp` (`Main::iteration`) and `scene/main/scene_tree.cpp` (`physics_process`, `process`).
- Set `physics_ticks_per_second` to 10 and move a body: compare with interpolation on and off.
- Log `Engine.get_physics_frames()` and `Engine.get_process_frames()` each frame to see ticks per frame at different `Engine.max_fps` values.

#### Check your understanding

1. At 30 fps with 60 physics ticks per second, how many physics ticks run per frame, and what changes at 144 fps?
2. What does `max_physics_steps_per_frame` protect against?
3. Why does a body moved in `_physics_process` stutter on a 144 Hz display without interpolation?

#### Discussion question

Physics interpolation adds up to one tick of visual latency. For a competitive game, would you rather raise the tick rate to 120 or 144 (more CPU, less latency) or keep 60 with interpolation? What else would influence the decision?

#### Summary

Each main-loop iteration runs zero or more fixed physics ticks from an accumulator (capped per frame), then one variable process frame, then rendering. Physics interpolation smooths physics-driven motion at high refresh rates at the cost of slight latency. Move physics objects in `_physics_process`, visuals and cameras in `_process`, buffer discrete input, and reset interpolation after teleports.

## Phase II — Scripting and memory

<a id="lecture-04"></a>
### Lecture 04 — Inside GDScript: from source to bytecode

#### You will be able to

- Name the stages of the GDScript pipeline and what each produces.
- Explain how static types change the generated bytecode.
- Describe how coroutines (`await`) are implemented.
- Write GDScript that the VM executes efficiently.

#### Why this matters

GDScript is fast enough for most gameplay, but the gap between careless and careful GDScript is large, often several times in hot loops. Knowing what the compiler can and can't optimise lets you write code that stays in the fast paths without giving up readability.

#### Key definitions

- **Tokenizer**: turns source text into tokens (also a binary token format used in exports).
- **Parser**: builds an abstract syntax tree (AST) of classes, functions, statements and expressions.
- **Analyzer**: resolves names and types, infers types for `:=`, reports type errors and warnings, and marks which operations are statically typed.
- **Compiler / code generator**: turns the analysed AST into **bytecode** for a `GDScriptFunction`.
- **VM**: the interpreter loop that executes bytecode instructions on a stack of Variants.
- **Validated / typed instructions**: specialised opcodes used when operand types are known, skipping runtime type dispatch.

#### How it works

```text
 source.gd → Tokenizer → Parser (AST) → Analyzer (types, inference, warnings)
          → Compiler (GDScriptByteCodeGenerator) → GDScriptFunction { bytecode, constants, stack size }
 call → VM loop:  fetch opcode → execute on Variant stack slots → next
   untyped  a + b        → OPCODE_OPERATOR            (look up operator for runtime types each time)
   typed    a + b (int)  → OPCODE_OPERATOR_VALIDATED  (pre-resolved function pointer for int + int)
   typed    node.method() on engine class → OPCODE_CALL_METHOD_BIND_VALIDATED (ptrcall, no Variant arg checks)
```

- The **analyzer** is where typing pays off: if both operands are known to be `int`, the compiler emits a validated operator instruction with the exact evaluator already chosen. Untyped code must look up the operator for the runtime types on every execution.
- Calls to engine methods on typed receivers can use **validated method binds** that skip argument conversion checks. Typed property access on built-in types (like `Vector2.x`) uses direct member access opcodes.
- **Typed arrays** (`Array[int]`) check element types on insertion, and the compiler can use typed iteration. **Packed arrays** store raw values contiguously.
- **Coroutines**: when a function hits `await`, the VM saves its state (stack, instruction pointer) into a `GDScriptFunctionState` object connected to the awaited signal and returns to the caller. When the signal fires, the state resumes the function. Awaiting a function that never awaits completes immediately.
- Exports store scripts as **binary tokens** by default (faster loading, not bytecode); compilation happens on load.

#### Godot example

```gdscript
extends Node

func _ready() -> void:
    const N := 2_000_000
    var t := Time.get_ticks_usec()
    var a = 0                                    # untyped: Variant arithmetic, runtime dispatch
    for i in N:
        a += i % 7
    print("untyped: ", Time.get_ticks_usec() - t, " µs")

    t = Time.get_ticks_usec()
    var b := 0                                   # typed int: validated operators
    for i: int in N:
        b += i % 7
    print("typed:   ", Time.get_ticks_usec() - t, " µs")

    var positions := PackedVector2Array()
    positions.resize(100_000)
    t = Time.get_ticks_usec()
    var sum := Vector2.ZERO
    for p: Vector2 in positions:                 # typed iteration over packed data
        sum += p
    print("packed sum: ", Time.get_ticks_usec() - t, " µs")

    var result: int = await slow_add(2, 3)       # coroutine: suspends until slow_add returns
    print(result)

func slow_add(x: int, y: int) -> int:
    await get_tree().process_frame               # suspends; state saved and resumed next frame
    return x + y
```

#### Walk through

- The two loops do the same work; the typed one compiles to validated integer operators and usually runs noticeably faster. Measure on your machine: the exact ratio varies by version and CPU.
- `for i: int in N` types the loop variable (Godot 4.2+ syntax), so the body stays on typed paths.
- Iterating a `PackedVector2Array` with a typed loop variable reads contiguous memory without boxing each element.
- `await slow_add(2, 3)` suspends `_ready`; `slow_add` itself suspends at `process_frame`, and both resume next frame with the result.

#### Pitfall

Assuming `:=` everywhere means "fully typed". Inference fails silently to Variant when the right-hand side's type is unknown, such as values from untyped dictionaries, `get_node()` without a cast, or untyped function returns, and everything downstream falls back to slow, unchecked paths. Enable the **Untyped Declaration** and **Inferred Declaration** warnings, cast (`as Sprite2D`) or annotate where inference can't see the type, and use typed dictionaries and arrays.

#### Verify it

- Read `modules/gdscript/gdscript_analyzer.cpp` and `gdscript_byte_codegen.cpp`, and look at the `OPCODE_*_VALIDATED` opcodes in `gdscript_vm.cpp`.
- Turn on **Editor Settings › Text Editor › Appearance › Gutters › Highlight Type Safe Lines**: type-safe lines get a different line-number colour, so you can spot lines that fell back to Variant.
- Run the benchmark above in a debug and a release export and compare.

#### Check your understanding

1. Which stage of the pipeline decides whether an operation can use a validated instruction?
2. What happens at runtime when a function reaches `await`?
3. Why can `:=` produce an untyped variable?

#### Discussion question

GDScript could add a JIT or ahead-of-time compilation to native code, as was explored in the past. What would that gain for games, and what would it cost the project in complexity, platform support (consoles, iOS, web) and maintenance?

#### Summary

GDScript is tokenized, parsed, analysed for types, and compiled to bytecode run by a Variant-based VM. Static types let the compiler emit validated instructions and direct engine calls, which is why typed code is faster. `await` suspends a function into a saved state resumed by a signal. Watch for inference silently falling back to Variant.

<a id="lecture-05"></a>
### Lecture 05 — Memory, reference counting and the resource system

#### You will be able to

- Explain Godot's three memory regimes: manual Objects, reference-counted objects and nodes.
- Describe the resource cache, loading, and `Local to Scene` duplication.
- Diagnose leaks from orphan nodes and reference cycles.
- Load resources in the background.

#### Why this matters

Godot has no tracing garbage collector, so memory problems look different from Unity or Unreal: there are no GC pauses, but there are leaks that a GC would have cleaned up, and shared resources that change everywhere at once. Both are easy to avoid once you know the rules.

#### Key definitions

- **`RefCounted`**: base class with an atomic reference count; freed when it reaches zero. `Resource` extends it.
- **`Ref<T>`**: the C++ smart pointer for RefCounted objects; in GDScript, variables holding RefCounted objects behave as references.
- **`WeakRef`**: a reference that doesn't keep a RefCounted object alive (`weakref(obj).get_ref()`).
- **Resource cache**: a map from resource path to loaded instance; loading the same path returns the cached instance while it's alive.
- **`ResourceLoader`**: loads resources by path through format loaders (`.tscn`, `.tres`, imported textures in `.godot/imported/`).
- **Orphan node**: a node not in the scene tree and not freed.

#### How it works

```text
 Object (manual)           Object.new() ... free()
 RefCounted / Resource     refcount++ on assignment, -- on release → 0 → freed (cycles leak)
 Node (Object)             freed with queue_free()/free(); freeing a node frees its children

 load("res://enemy.tres") ─► cache hit? return same instance
                          └► miss: ResourceFormatLoader parses file → sub-resources → dependencies
                                    (external resources loaded recursively, also via cache)
 PackedScene.instantiate() ─► builds nodes; shared resources referenced, "local to scene" ones duplicated
```

- Resources are **shared by default**: every node that references `goblin_stats.tres` points to one instance. This saves memory and lets you edit data in one place, but runtime changes affect all users.
- **Local to Scene** makes `instantiate()` duplicate that resource per scene instance, so each enemy gets its own copy of its stats or material.
- The cache holds resources only while something references them. Load a resource, drop all references, and the next `load` reads it from disk again. Keep a reference (a preloaded constant, an autoload's dictionary) for things you'll reuse often.
- **Imported assets** (textures, audio, models) are converted on import into `.godot/imported/` files; the `.import` file next to each asset records settings and the path of the converted file.
- **Threaded loading**: `ResourceLoader.load_threaded_request(path)` loads in worker threads, including sub-resources, with progress reported by `load_threaded_get_status`. `load_threaded_get` returns the result (blocking if not finished).

#### Godot example

```gdscript
# A tiny cache that keeps frequently used scenes alive and loads others in the background.
extends Node   # autoload "Scenes"

var _keep: Dictionary[String, PackedScene] = {}
var _pending: Dictionary[String, Callable] = {}

func preload_now(path: String) -> void:
    _keep[path] = load(path)                    # strong reference: stays in the cache

func request(path: String, on_loaded: Callable) -> void:
    if _keep.has(path):
        on_loaded.call(_keep[path])
        return
    if ResourceLoader.load_threaded_request(path) == OK:
        _pending[path] = on_loaded

func _process(_delta: float) -> void:
    for path in _pending.keys():
        var status := ResourceLoader.load_threaded_get_status(path)
        if status == ResourceLoader.THREAD_LOAD_LOADED:
            var scene := ResourceLoader.load_threaded_get(path) as PackedScene
            _pending[path].call(scene)
            _pending.erase(path)
        elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
            push_error("Failed to load " + path)
            _pending.erase(path)
```

#### Walk through

- `_keep` holds strong references, so those scenes stay in memory and in the resource cache for instant reuse.
- `load_threaded_request` starts loading on worker threads; the main thread keeps rendering frames.
- Each frame, the cache polls status; when loaded, it fetches the `PackedScene` and calls the callback.
- Iterating `_pending.keys()` (a copy) lets the loop erase entries safely.
- Callbacks receive a `PackedScene`; instancing it is still main-thread work.

#### Pitfall

Two `RefCounted` objects referencing each other (a `Quest` holding its `QuestLog`, and the log holding the quest) are never freed: each keeps the other's count above zero. Godot doesn't collect cycles. Break them with `WeakRef` for back-references, or clear references explicitly when done. Watch the **Object** count in the Monitors to catch it.

#### Verify it

- Read `core/object/ref_counted.h`, `core/io/resource_loader.cpp` and `core/io/resource.cpp` (`duplicate`, local-to-scene setup).
- In a debug build, call `print_orphan_nodes()` after a level change to list leaked nodes.
- Load the same `.tres` twice and compare with `is_same(a, b)`; then mark it Local to Scene inside a scene, instance the scene twice and compare again.

#### Check your understanding

1. What frees a `Resource`, and what frees a `Node`?
2. Why does changing a material's colour on one enemy change it on all enemies, and what are two fixes?
3. Why can two `RefCounted` objects leak, and how does `WeakRef` fix it?

#### Discussion question

Godot chose reference counting plus explicit node freeing instead of a tracing GC, avoiding GC pauses but allowing cycle leaks. C# scripts in Godot do run on .NET's garbage collector. What problems appear at the boundary between the two models, and how should C# code hold engine objects?

#### Summary

Objects are freed manually, RefCounted objects (including resources) when their count hits zero, and nodes with `queue_free()`. Resources are cached by path and shared unless duplicated or marked Local to Scene. Cycles leak without a GC, so use weak back-references. Load large resources on worker threads and keep references to what you'll reuse.

<a id="lecture-06"></a>
### Lecture 06 — Signals, Callables and deferred calls

#### You will be able to

- Describe how signals and connections are stored and emitted.
- Explain Callables, bound arguments and lambdas, including captures.
- Explain deferred calls and when the message queue is flushed.
- Choose between direct calls, signals, groups and deferred calls.

#### Why this matters

Signals are Godot's main decoupling tool, and `call_deferred` is the standard fix for "can't change this state now" errors. Both have costs and ordering rules: knowing them avoids reentrancy bugs, surprise ordering and leaks through lambdas.

#### Key definitions

- **Signal**: a named event registered on an object (in ClassDB for engine classes, in the script for user signals).
- **Connection**: a record on the emitter linking a signal to a `Callable`, with flags (`CONNECT_DEFERRED`, `CONNECT_ONE_SHOT`, `CONNECT_REFERENCE_COUNTED`, `CONNECT_PERSIST`).
- **Callable**: a value representing "this method on this object" (or a lambda, or a custom callable), optionally with bound arguments.
- **Message queue (`CallQueue`)**: a buffer of deferred calls and property sets, flushed by the main loop.
- **Lambda capture**: GDScript lambdas capture local variables **by value** at creation time (objects by reference, as their reference is the value).

#### How it works

```text
 emit_signal("died", killer)
   ├─ copy the connection list (safe against connect/disconnect during emission)
   ├─ for each connection:
   │     target freed? → skip (connections to freed objects are removed)
   │     CONNECT_DEFERRED → push call into MessageQueue
   │     else → callable.callp(args) immediately (synchronous, nested in the emitter's code)
   │     CONNECT_ONE_SHOT → disconnect
 MessageQueue flush: during the main loop (after physics ticks and process frames), FIFO order
```

- Emission is **synchronous**: every handler runs inside `emit()` before it returns, in connection order. A handler that emits other signals runs those handlers too (nested). That's fast and predictable but allows reentrancy, e.g. a handler freeing the emitter or changing state mid-emission.
- Connections are stored on the **emitter**. When either object is freed, its connections are cleaned up, so handlers on freed objects don't run.
- **Deferred** calls and connections go into the message queue and run later in the same frame, when the main loop flushes the queue. Use them to escape physics callbacks or to run after the current processing step.
- A **lambda** connected to a signal keeps its captured objects referenced (RefCounted ones stay alive) as long as the connection exists, and a lambda's connection isn't removed automatically when an object it *uses* is freed, only when the emitter or the lambda's owning script instance is gone.
- **Bound arguments** (`callable.bind(x)`) are appended after the emitted arguments; `unbind(n)` drops trailing emitted arguments.

#### Godot example

```gdscript
extends Node

signal hit(amount: int)

var events: Array[String] = []   # not "log": that would shadow the built-in log()

func _ready() -> void:
    hit.connect(_first)
    hit.connect(_second.bind("bound"))
    hit.connect(_later, CONNECT_DEFERRED)
    hit.connect(func(a: int): events.append("lambda %d" % a), CONNECT_ONE_SHOT)

    events.append("before emit")
    hit.emit(5)
    events.append("after emit")
    await get_tree().process_frame
    print(events)
    # → ["before emit", "first 5", "second 5 bound", "lambda 5", "after emit", "later 5"]

    var counter := 0
    var increment := func(): counter += 1      # captures a copy of counter
    increment.call()
    print(counter)                              # → 0: the lambda changed its own copy

func _first(a: int) -> void: events.append("first %d" % a)
func _second(a: int, tag: String) -> void: events.append("second %d %s" % [a, tag])
func _later(a: int) -> void: events.append("later %d" % a)
```

#### Walk through

- Immediate handlers run inside `emit` in connection order, before `"after emit"` is logged.
- The bound argument `"bound"` arrives after the emitted `5`.
- The one-shot lambda runs once and is disconnected.
- The deferred handler runs when the message queue is flushed, after the current function continues; awaiting a frame guarantees it ran before printing.
- `counter` stays 0 because lambdas capture locals **by value**. To share state, capture an object or array (reference types) or use a member variable.

#### Pitfall

Freeing the emitting node, or reparenting nodes, inside a handler of that node's own signal (for example `queue_free()` is fine, but `free()` or `remove_child()` from within `body_entered` is not). The emitter is still in the middle of `emit()` and physics flushing; immediate structural changes cause errors or crashes. Use `queue_free()`, `call_deferred` or deferred connections for structural changes triggered by signals.

#### Verify it

- Read `core/object/object.cpp` (`emit_signalp`, `connect`) and `core/object/message_queue.cpp`.
- Connect the same handler twice and observe the error; then use `CONNECT_REFERENCE_COUNTED` to allow counted duplicate connections.
- Count connections on a node with `get_signal_connection_list("hit")` before and after freeing a listener.

#### Check your understanding

1. In what order do immediate and deferred handlers run relative to the code after `emit()`?
2. Why does a lambda that increments a captured local `int` not change the original?
3. Why should structural changes from physics signal handlers be deferred?

#### Discussion question

Synchronous signals make control flow easy to follow but allow deep, reentrant chains of handlers; fully asynchronous event queues avoid reentrancy but make ordering and debugging harder. Which would you choose as the default for a game engine, and why did Godot offer both?

#### Summary

Signals run their immediate handlers synchronously inside `emit()`, in connection order, with connections stored on the emitter and cleaned up when objects are freed. Callables represent methods or lambdas with bound arguments; lambdas capture locals by value. Deferred calls go into a message queue flushed by the main loop, the safe place for structural changes.

## Phase III — Simulation and networking

<a id="lecture-07"></a>
### Lecture 07 — Physics servers, Jolt and `move_and_slide`

#### You will be able to

- Describe how physics nodes map onto physics server bodies, spaces and shapes.
- Explain what `move_and_slide` does internally.
- Compare Godot Physics and Jolt for 3D.
- Use direct body state and server queries correctly.

#### Why this matters

Character controllers that stick to walls, jitter on slopes or fall through floors, and physics scenes that slow down with a few hundred bodies are common Godot complaints. Most have explanations in how the servers and `move_and_slide` work, and some are solved simply by choosing the right engine or settings.

#### Key definitions

- **Space**: a physics world in the server; each `World2D`/`World3D` owns one.
- **Body / area / shape (RIDs)**: server objects behind `PhysicsBody` and `Area` nodes and their `CollisionShape` children.
- **Broadphase / narrowphase**: the fast pass that finds potentially overlapping pairs, then the exact test between shapes.
- **Direct body state**: an object (`PhysicsDirectBodyState2D/3D`) giving safe access to a rigid body's state during `_integrate_forces`.
- **Safe margin**: a small distance (`safe_margin`) a character body keeps from surfaces to avoid getting stuck.
- **Jolt Physics**: an open-source physics engine integrated as Godot's 3D physics server (built in since 4.4, default for new 3D projects since 4.6).

#### How it works

```text
 CharacterBody3D (node) ── body RID (kinematic) ─┐
 CollisionShape3D ───────── shape RID ───────────┤  PhysicsServer3D (Godot Physics or Jolt)
 RigidBody3D ────────────── body RID (dynamic) ──┤    space: broadphase → contacts → solver
 Area3D ─────────────────── area RID ────────────┘    → body states → nodes synced after step

 move_and_slide():
   motion = velocity * delta
   repeat up to max_slides (default 4/6):
       body_test_motion(from, motion, margin) → collision?
       no  → move full motion, done
       yes → move to contact, record collision, classify floor/wall/ceiling via up_direction & floor_max_angle
             project remaining motion onto the surface (slide), adjust velocity
   apply floor snapping (floor_snap_length), platform velocity, constant speed on slopes options
```

- Physics nodes create server objects and forward properties (mass, layers, shapes). During a physics step, the server integrates rigid bodies, resolves contacts and then writes back transforms to the nodes.
- `move_and_slide` isn't simulated by the solver: it's **kinematic**, implemented with repeated `body_test_motion` queries (shape sweeps) against the space, then sliding along the collision normal. Options like `floor_stop_on_slope`, `floor_constant_speed`, `floor_snap_length` and `max_slides` change how slopes, stairs and ledges behave.
- Rigid bodies should be controlled through forces, impulses, velocities or `_integrate_forces` (which gives a `PhysicsDirectBodyState` to read and write state consistently within the step). Setting `position` directly teleports and fights the solver.
- **Jolt** brings a faster, more stable solver for many bodies and stacking, and better behaviour for many 3D games, with some documented differences from Godot Physics (e.g. how certain joint and area options behave). The *Using Jolt Physics* page lists them; check it when porting older projects.
- 2D physics still uses Godot's own 2D engine.

#### Godot example

```gdscript
# A conveyor-style force field and a manual "would this move hit something?" check.
extends RigidBody3D

@export var push := Vector3(4, 0, 0)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
    # Called during the physics step with consistent body state.
    for i in state.get_contact_count():
        var other := state.get_contact_collider_object(i)
        if other and other.is_in_group("conveyor"):
            state.apply_central_force(push * mass)
    # Clamp speed without fighting the solver.
    if state.linear_velocity.length() > 12.0:
        state.linear_velocity = state.linear_velocity.limit_length(12.0)

func can_move(motion: Vector3) -> bool:
    var params := PhysicsTestMotionParameters3D.new()
    params.from = global_transform
    params.motion = motion
    var result := PhysicsTestMotionResult3D.new()
    var hit := PhysicsServer3D.body_test_motion(get_rid(), params, result)
    return not hit
```

#### Walk through

- `_integrate_forces` runs inside the physics step for this body; reading contacts and applying forces through `state` keeps everything consistent. **Contact Monitor** must be enabled with **Max Contacts Reported** above zero for contacts to be reported.
- Velocity is clamped through the state, not by setting `linear_velocity` from `_process`, which could be overwritten by the solver.
- `body_test_motion` is the same server query `move_and_slide` uses: it sweeps the body's shapes along `motion` and reports the first collision without moving anything.

#### Pitfall

Scaling collision shapes (or physics bodies) non-uniformly in the editor. Physics engines expect shapes defined by their own parameters (radius, size); non-uniform scale on bodies or shapes gives wrong collisions or warnings, and Jolt in particular handles scaled shapes differently. Keep body and shape scale at `(1, 1, 1)` and change the shape's size properties instead.

#### Verify it

- Read `scene/3d/physics/character_body_3d.cpp` (`move_and_slide`, `_move_and_slide_grounded`) and the Jolt module in `modules/jolt_physics/`.
- Switch **Project Settings › Physics › 3D › Physics Engine** between GodotPhysics3D and Jolt Physics with a stack of 500 boxes, and compare physics time in the Monitors.
- Enable **Debug › Visible Collision Shapes** and print `get_slide_collision_count()` while walking into corners and up slopes.

#### Check your understanding

1. Why is `move_and_slide` described as kinematic rather than simulated?
2. When should you use `_integrate_forces` instead of applying forces from `_physics_process`?
3. Why should collision shapes keep a uniform scale of 1?

#### Discussion question

Godot replaced its own 3D physics with Jolt as the default for new projects but kept its own 2D engine. What made that the right call for 3D, and what would argue for or against doing the same in 2D?

#### Summary

Physics nodes front server bodies, areas and shapes in a space; the server steps rigid bodies and syncs transforms back. `move_and_slide` is a kinematic algorithm built on repeated motion tests and sliding, with many options for floors and slopes. Control rigid bodies through forces and `_integrate_forces`. Jolt is the default 3D engine for new projects; 2D uses Godot's own.

<a id="lecture-08"></a>
### Lecture 08 — The navigation server

#### You will be able to

- Describe navigation maps, regions, links and agents in the NavigationServer.
- Explain baking navigation meshes and when navigation updates take effect.
- Explain path queries, path post-processing and avoidance.
- Scale navigation to many agents.

#### Why this matters

Navigation looks simple until agents wobble at corners, ignore a newly opened door, crowd into each other or cost milliseconds per frame. Most issues come from when the navigation map synchronises, how paths are post-processed, and how avoidance is computed.

#### Key definitions

- **Navigation map**: a server object combining regions and links for one world; each `World2D`/`World3D` has a default map.
- **Region**: a navigation polygon or mesh placed in the map (`NavigationRegion2D/3D`); TileMap layers can provide regions too.
- **Navigation link**: a connection between two points that aren't connected by the mesh (jumps, ladders, teleporters).
- **Agent**: an avoidance participant with radius, max speed and neighbours (`NavigationAgent2D/3D` wraps both path following and avoidance).
- **Map synchronisation**: the step, once per physics frame, where pending changes to regions, links and agents are applied and the map is rebuilt.
- **RVO avoidance**: Reciprocal Velocity Obstacles, computing velocities that avoid other agents and obstacles.

#### How it works

```text
 Bake (editor or runtime):  source geometry (collision shapes / meshes / tiles) → voxelise/rasterise
                            → walkable polygons → NavigationPolygon / NavigationMesh resource
 NavigationServer each physics frame:
   apply queued changes (regions moved, enabled, new links) → rebuild map connections (edge merging)
   path query: map_get_path(from, to) → A* over polygons → string pulling / corridor funnel → path points
   avoidance: agents and obstacles → RVO → safe velocities → velocity_computed callbacks
```

- Changes (adding a region, toggling a door's region, moving an obstacle) are **queued** and applied at the next map synchronisation. A query in the same frame still sees the old map, which explains "the agent ignored the door I just opened".
- Regions connect through overlapping or nearby edges (edge connection margin). Gaps or tiny misalignments split the map into islands, making targets unreachable.
- Path queries run A* across polygons and then post-process the corridor into straight segments (funnel algorithm), optionally simplified. `NavigationAgent` requests a path when `target_position` changes and walks it point by point, re-pathing if the agent drifts too far (`path_max_distance`).
- **Avoidance** is separate from pathfinding: the agent proposes a velocity toward its next point, the server computes a safe velocity considering neighbours, and sends it back asynchronously through `velocity_computed`.
- Runtime baking (`NavigationServer3D.bake_from_source_geometry_data_async`) lets procedurally generated levels build navigation without blocking.

#### Godot example

```gdscript
# Query a path directly from the server, without a NavigationAgent, for planning.
extends Node3D

func path_length(from: Vector3, to: Vector3) -> float:
    var map := get_world_3d().navigation_map
    var points := NavigationServer3D.map_get_path(map, from, to, true)   # optimize = true
    if points.is_empty():
        return INF
    var total := 0.0
    for i in range(1, points.size()):
        total += points[i - 1].distance_to(points[i])
    return total

func pick_closest_reachable(from: Vector3, targets: Array[Node3D]) -> Node3D:
    var best: Node3D = null
    var best_len := INF
    for t in targets:
        var length := path_length(from, t.global_position)
        if length < best_len:
            best_len = length
            best = t
    return best

func open_door(door_region: NavigationRegion3D) -> void:
    door_region.enabled = true
    await get_tree().physics_frame        # wait for map sync before re-querying paths
    await get_tree().physics_frame
```

#### Walk through

- `map_get_path` queries the world's navigation map directly; it's useful for decisions (which target is closest by path, not straight line) without moving an agent.
- An empty path means unreachable (or the map isn't synchronised yet: the very first frames of a scene can return empty paths).
- Enabling a region queues the change; waiting for physics frames lets the server synchronise before the next query uses the new connectivity.
- For many queries, prefer `NavigationPathQueryParameters3D` with `NavigationServer3D.query_path`, which exposes more options and metadata.

#### Pitfall

Setting `target_position` on hundreds of agents every frame. Each change requests a new path query, so the cost scales with agents × frame rate. Re-path on timers (staggered across agents), only when the target moved significantly, and let distant agents use coarser behaviour.

#### Verify it

- Turn on **Debug › Visible Navigation** to see regions, edge connections and agent paths; look for disconnected islands.
- Read the navigation server source (`modules/navigation_3d/` in recent versions, `modules/navigation/` in older ones) for map synchronisation, path queries and RVO.
- Profile 200 agents re-pathing every frame vs every 0.5 s with staggered timers using the Monitors' navigation counters.

#### Check your understanding

1. Why might an agent ignore a navigation region you enabled in the same frame?
2. What's the difference between pathfinding and avoidance in Godot's navigation?
3. Why can a target be unreachable even though the mesh looks continuous?

#### Discussion question

Navigation meshes work well for walking agents on mostly static levels. For a game with destructible terrain and thousands of units (an RTS), would you use the navigation server, flow fields, or a grid-based A*? What would push you toward each?

#### Summary

The navigation server combines regions and links into maps, synchronised once per physics frame, answers path queries with A* plus corridor smoothing, and computes avoidance velocities separately. Changes take effect after synchronisation, disconnected edges create islands, and path requests should be throttled for many agents.

<a id="lecture-09"></a>
### Lecture 09 — High-level multiplayer, inside

#### You will be able to

- Describe the layers: multiplayer peer, `SceneMultiplayer`, RPCs, spawner and synchronizer.
- Explain how RPCs are addressed and validated.
- Explain how `MultiplayerSynchronizer` decides what to send.
- Design authority and validation for a networked game.

#### Why this matters

Godot's high-level multiplayer makes a networked prototype quick, which also makes it easy to ship designs that trust the client, waste bandwidth or break when players join late. Knowing what each node does on the wire lets you keep its convenience without those problems.

#### Key definitions

- **`MultiplayerPeer`**: the transport: `ENetMultiplayerPeer` (UDP), `WebSocketMultiplayerPeer`, `WebRTCMultiplayerPeer`, or extension peers (e.g. Steam).
- **`SceneMultiplayer`**: the default `MultiplayerAPI` implementation that handles RPCs, replication and authentication for a scene tree.
- **Peer ID**: 1 for the server, a unique integer for each client.
- **Multiplayer authority**: the peer allowed to control a node (default 1); set with `set_multiplayer_authority(id)`.
- **RPC mode**: `authority` (only the authority may call) or `any_peer`; with `call_local`/`call_remote`, and transfer modes `reliable`, `unreliable`, `unreliable_ordered`, on a channel.
- **`MultiplayerSpawner` / `MultiplayerSynchronizer`**: nodes that replicate spawning of scenes and properties of nodes.

#### How it works

```text
 player.rpc("fire", aim) on peer 3
   SceneMultiplayer: resolve node path → cached path ID (path sent once per peer, then an ID)
                   → method index + args (Variant-encoded) → packet via MultiplayerPeer (channel, mode)
 server receives: find node by path ID → check RPC config (mode: authority/any_peer)
                → sender allowed? → call method; get_remote_sender_id() == 3 inside it

 MultiplayerSpawner (on authority): child added under spawn_path from spawnable scenes
                → sends spawn (scene id + optional custom data) to peers → peers instantiate same scene, same name
 MultiplayerSynchronizer (on authority): replication config lists properties
                → spawn sync (initial values) / sync (every replication_interval) / watch (on change, delta_interval)
                → visibility filters per peer
```

- RPCs are addressed by **node path**. Nodes must exist with the **same path** on every peer, which is why spawners give replicated nodes the same names, and why spawning names with random suffixes breaks RPCs.
- RPC permission is checked on the receiving side. `any_peer` means any client can call it, so the function must validate the sender (`multiplayer.get_remote_sender_id()`) and the request.
- The synchronizer sends **property values**, not deltas of game logic; "watch" properties are checked for changes and sent reliably, "sync" properties are sent periodically and unreliably. There's no built-in prediction, rollback or interpolation.
- Late joiners receive spawns and current synchronized state from spawners and synchronizers. Pure RPCs aren't replayed, so state must live in synchronized properties.

#### Godot example

```gdscript
# player.gd: input from the owning client, simulation on the server, state synchronized to all.
extends CharacterBody2D

@export var speed := 250.0
var _input := Vector2.ZERO                 # server copy of the owner's input

func _enter_tree() -> void:
    # The node's name is the owning peer's ID (set by the server when spawning).
    $InputSync.set_multiplayer_authority(name.to_int())

func _physics_process(_delta: float) -> void:
    if $InputSync.is_multiplayer_authority():        # owning client: send input
        send_input.rpc_id(1, Input.get_vector("left", "right", "up", "down"))
    if multiplayer.is_server():                      # server: simulate
        velocity = _input.limit_length(1.0) * speed
        move_and_slide()                             # position replicated by a MultiplayerSynchronizer

@rpc("any_peer", "call_local", "unreliable_ordered")
func send_input(direction: Vector2) -> void:
    if not multiplayer.is_server():
        return
    if multiplayer.get_remote_sender_id() != name.to_int():
        return                                       # someone else's input: reject
    _input = direction
```

#### Walk through

- Each player node is named after its peer ID, so every peer agrees on paths and on who owns the node.
- Only the child `InputSync` node's authority is set to the owning client; the player body itself stays server-authoritative, so its `MultiplayerSynchronizer` replicates position from the server.
- Input is sent unreliably but ordered every tick (old input is useless; newest wins). `call_local` makes it also work when the host is the player.
- The server checks that the sender owns this player, then simulates. Clients see positions arrive via the synchronizer; for responsiveness you would add client prediction and interpolation yourself.

#### Pitfall

Making the player node's authority the client and replicating its position from the client to everyone. It's the simplest setup and feels responsive, but the server just accepts whatever positions a client reports: teleport and speed hacks become trivial. If the game needs fairness, keep simulation on the server and send inputs, or at least validate movement on the server.

#### Verify it

- Run two instances (**Debug › Customize Run Instances**) and watch the **Network Profiler** for RPC counts and synchronizer bandwidth.
- Rename a spawned node on one peer and observe the resulting RPC path errors.
- Read `modules/multiplayer/scene_multiplayer.cpp`, `scene_rpc_interface.cpp` and `scene_replication_interface.cpp`.

#### Check your understanding

1. Why must replicated nodes have identical paths on every peer?
2. What does `any_peer` allow, and what must the function then check?
3. Why don't RPCs alone keep late-joining players in sync?

#### Discussion question

Godot's high-level API deliberately leaves out prediction, interpolation and lag compensation. Should the engine provide them, or are they too game-specific? Consider platformers, shooters and turn-based games.

#### Summary

The multiplayer peer carries packets; `SceneMultiplayer` encodes RPCs by cached node path and checks permissions on receipt; spawners replicate node creation and synchronizers replicate listed properties with intervals and visibility. Keep paths identical, validate `any_peer` RPCs, keep state in synchronized properties, and add prediction yourself where needed.

<a id="lecture-10"></a>
### Lecture 10 — Threads and thread safety

#### You will be able to

- Name the threads a Godot game uses and what runs on each.
- Use `WorkerThreadPool`, `Thread`, `Mutex` and `Semaphore` correctly.
- Explain which engine APIs are thread-safe and how to hand results back.
- Build a background generation pipeline without stalls.

#### Why this matters

Procedural generation, pathfinding over large grids and asset loading can cause frame spikes when run on the main thread. Threads remove the spikes, but the scene tree isn't thread-safe, and mistakes cause rare, unreproducible crashes. A few clear rules keep you safe.

#### Key definitions

- **Main thread**: runs the scene tree, scripts' callbacks and most engine APIs.
- **Render thread**: optional, depending on the rendering thread model; executes rendering server commands.
- **Physics thread**: optional ("Run on Separate Thread"), runs physics server steps.
- **`WorkerThreadPool`**: a shared pool for tasks and group tasks (parallel loops), also used by the engine.
- **`Mutex` / `Semaphore`**: lock for exclusive access / counter for signalling between threads.
- **Thread-safe server API**: some server functions are safe to call from threads when the server is in multi-threaded mode; check the docs per API.

#### How it works

```text
 Main thread:   input → physics ticks → _process → message queue → sync with servers → draw
 Workers:       WorkerThreadPool tasks (yours + engine: resource loading, shader compilation, navigation baking)
 Optional:      render thread (rendering commands queued from main), physics thread
 Rule:          active scene tree only on main thread; build off-tree data/nodes on workers;
                hand results back with call_deferred or by polling a result the main thread owns
```

- Nodes **in the active scene tree** must only be modified from the main thread. You may create nodes and build a subtree on a worker as long as it isn't in the tree yet, then add it on the main thread with `add_child.call_deferred(...)`.
- Resource loading is thread-aware through `ResourceLoader`'s threaded API. Many resources (meshes, images) can be created and filled on worker threads.
- `WorkerThreadPool.add_group_task(callable, elements)` splits a loop across workers; the callable receives the element index. `wait_for_group_task_completion` blocks until done; you can also poll `is_group_task_completed` each frame to avoid blocking.
- GDScript data structures (Array, Dictionary) are not thread-safe for concurrent writes; protect shared data with a `Mutex` or give each task its own output slot.

#### Godot example

```gdscript
# Generate a large heightmap in parallel without blocking frames, then build the mesh on the main thread.
extends Node3D

const SIZE := 256
var _heights := PackedFloat32Array()
var _task_id := -1
var _noise := FastNoiseLite.new()

func _ready() -> void:
    _heights.resize(SIZE * SIZE)
    _noise.seed = 1234
    _task_id = WorkerThreadPool.add_group_task(_compute_row, SIZE, -1, true, "heightmap")

func _compute_row(row: int) -> void:
    # Each task writes only its own row: no locking needed.
    # FastNoiseLite is a Resource: only read it from workers, never modify it concurrently.
    for x in SIZE:
        _heights[row * SIZE + x] = _noise.get_noise_2d(x, row) * 20.0

func _process(_delta: float) -> void:
    if _task_id != -1 and WorkerThreadPool.is_group_task_completed(_task_id):
        WorkerThreadPool.wait_for_group_task_completion(_task_id)   # returns immediately; required to release
        _task_id = -1
        _build_mesh()

func _build_mesh() -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for z in SIZE - 1:
        for x in SIZE - 1:
            var a := Vector3(x, _heights[z * SIZE + x], z)
            var b := Vector3(x + 1, _heights[z * SIZE + x + 1], z)
            var c := Vector3(x, _heights[(z + 1) * SIZE + x], z + 1)
            var d := Vector3(x + 1, _heights[(z + 1) * SIZE + x + 1], z + 1)
            st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
            st.add_vertex(b); st.add_vertex(d); st.add_vertex(c)
    st.generate_normals()
    var mi := MeshInstance3D.new()
    mi.mesh = st.commit()
    add_child(mi)
```

#### Walk through

- `add_group_task` runs `_compute_row` once per row across the pool; `high_priority = true` asks the pool to schedule it ahead of low-priority work.
- Rows don't overlap, so writing to the shared packed array is safe without locks. Note that packed arrays are copy-on-write: writing to a member array from workers works because each write goes to the same underlying buffer, which must not be resized meanwhile.
- The main thread polls completion each frame instead of blocking, then calls `wait_for_group_task_completion` to release the task (it returns immediately when finished).
- Mesh construction and `add_child` happen on the main thread. (Building the mesh could also move to a worker, since it doesn't touch the tree; only `add_child` must stay on the main thread.)

#### Pitfall

Calling `get_node`, changing a node's properties, emitting signals that update UI, or calling `add_child` on the active tree from a worker thread. It may work for hours, then crash or corrupt state when it races with the main thread. Communicate results through data the main thread reads, `call_deferred`, or `Callable.call_deferred`.

#### Verify it

- Call a node method on the active tree from a worker in a debug build: Godot 4 reports a wrong-thread error for many node APIs instead of silently racing. Read the error text and the *Thread-safe APIs* page together.
- Read `core/object/worker_thread_pool.cpp` to see how group tasks are split across threads.
- Compare frame times generating a 1024×1024 heightmap on the main thread vs with a group task.

#### Check your understanding

1. Which operations must stay on the main thread, and which can run on workers?
2. Why does the example not need a `Mutex`?
3. Why poll `is_group_task_completed` instead of calling `wait_for_group_task_completion` immediately?

#### Discussion question

Godot keeps the scene tree single-threaded and pushes parallelism into servers and worker tasks, while some engines (Unity DOTS, Bevy) build the whole gameplay model around parallel systems. What would Godot gain and lose by making the scene tree multi-threaded?

#### Summary

The main thread owns the active scene tree; servers may run on their own threads and a shared worker pool runs tasks. Do pure computation and off-tree construction on workers, give each task its own output, protect shared data with mutexes, and hand results back with deferred calls or polling. Debug builds report many wrong-thread calls.

## Phase IV — Rendering and extension

<a id="lecture-11"></a>
### Lecture 11 — The rendering architecture

#### You will be able to

- Describe the layers from nodes to RenderingServer to RenderingDevice and drivers.
- Compare the Forward+, Mobile and Compatibility renderers.
- Explain how 2D canvas items are batched and how 3D instances are culled and drawn.
- Pick rendering settings with a known cost.

#### Why this matters

Rendering is usually the largest part of frame time on GPUs and a big part on the CPU in 3D scenes. Choosing a renderer, lighting approach and content style without understanding the pipeline leads to surprises late in development, especially on mobile and web.

#### Key definitions

- **RenderingServer**: the high-level rendering API used by nodes (canvas items, instances, lights, environments, viewports).
- **RenderingDevice (RD)**: a low-level, explicit graphics abstraction (similar to Vulkan) used by the Forward+ and Mobile renderers, with Vulkan, Direct3D 12 and Metal drivers.
- **Compatibility renderer**: an OpenGL 3.3 / OpenGL ES 3.0 / WebGL 2 renderer with a smaller feature set, not built on RD.
- **Clustered forward rendering**: Forward+'s approach of assigning lights to screen-space clusters so each pixel shades only relevant lights.
- **Viewport**: a render target with its own world view, camera and canvas; `SubViewport`s render into textures.

#### How it works

```text
 Nodes (Sprite2D, MeshInstance3D, lights) ─► RenderingServer (RIDs, scene data)
   2D: canvas items sorted by layer/z/tree order → batched by texture+material → draw
   3D: instances → frustum + occlusion culling (+ visibility ranges, LOD selection) → render lists
       Forward+: depth prepass → clustered light assignment → opaque → sky → transparent → post (glow, tonemap, AA)
       Mobile:   single-pass forward, fewer features, tuned for tile-based mobile GPUs
       Compatibility: OpenGL forward renderer, per-object light limits, fewer effects
 ─► RenderingDevice (Forward+/Mobile) → Vulkan / Direct3D 12 / Metal drivers
 ─► OpenGL driver (Compatibility)
```

- Nodes never draw directly; they create and update **RenderingServer** objects. With a threaded rendering model, those calls are queued and executed on the render thread.
- **2D** draws canvas items in order. Consecutive items with the same texture, material and state are **batched** into one draw call; changes of texture or material, lights and custom shaders split batches.
- **3D** culls instances against the camera frustum (and occluders if occlusion culling is enabled), chooses mesh **LOD** and visibility ranges, builds render lists sorted by material and depth, and draws them.
- **Forward+** supports many lights through clustering and all advanced effects (SDFGI, VoxelGI, volumetric fog, SSIL…). **Mobile** keeps one forward pass with limits suited to mobile GPUs. **Compatibility** targets the widest hardware and web, with fewer features.
- Global illumination choices: **LightmapGI** (baked, cheapest at runtime), **VoxelGI** (baked voxels, dynamic objects lit), **SDFGI** (real-time, large open scenes, Forward+ only), plus screen-space effects.

#### Godot example

```gdscript
# A quality preset that scales the most expensive rendering features at runtime.
extends Node

func apply_quality(level: int) -> void:
    var vp := get_viewport()
    var env: Environment = get_tree().current_scene.get_node("WorldEnvironment").environment
    match level:
        0:  # low
            vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
            vp.scaling_3d_scale = 0.6
            vp.msaa_3d = Viewport.MSAA_DISABLED
            env.sdfgi_enabled = false
            env.ssao_enabled = false
            env.volumetric_fog_enabled = false
            RenderingServer.directional_shadow_atlas_set_size(2048, true)
        1:  # medium
            vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
            vp.scaling_3d_scale = 0.77
            env.sdfgi_enabled = false
            env.ssao_enabled = true
            RenderingServer.directional_shadow_atlas_set_size(4096, true)
        2:  # high
            vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
            vp.scaling_3d_scale = 1.0
            env.sdfgi_enabled = true
            env.ssao_enabled = true
            RenderingServer.directional_shadow_atlas_set_size(8192, true)
```

#### Walk through

- **Resolution scaling** has the biggest effect on GPU cost for pixel-bound scenes; FSR 2 reconstructs detail from a lower internal resolution using temporal data.
- SDFGI, SSAO and volumetric fog are per-frame screen or volume costs; disabling them on low settings saves GPU time without changing content.
- The directional shadow atlas size controls shadow map resolution and memory; halving each dimension quarters the pixels rendered.
- These are runtime switches. Renderer choice (Forward+, Mobile, Compatibility) is a project setting and can't be switched at runtime, though it can be overridden per platform.

#### Pitfall

Starting a project on Forward+ and planning to "switch to Compatibility for web later". Many features used along the way (SDFGI, volumetric fog, certain shader features, many lights per object, some post effects) don't exist or look different in Compatibility, so the late switch means relighting and re-authoring content. Pick the renderer for your lowest target early, or test both throughout.

#### Verify it

- Use **Debugger › Visual Profiler** to see per-pass CPU and GPU time; toggle SDFGI, SSAO and shadow sizes and compare.
- Use the viewport's **Debug Draw** modes (Overdraw, Wireframe, Lighting, SDFGI probes) in the 3D editor.
- Read `servers/rendering/renderer_rd/forward_clustered/` and `drivers/gles3/` in the source to see the two pipelines.

#### Check your understanding

1. Why can't a node draw itself directly, and what does it do instead?
2. What breaks 2D batching?
3. Why is choosing Compatibility late in development risky?

#### Discussion question

Godot maintains three renderers to cover high-end desktop, mobile and web/old hardware. What are the costs of maintaining several renderers for the engine and for game teams, and would one scalable renderer be better?

#### Summary

Nodes feed the RenderingServer, which drives either the RenderingDevice-based Forward+ and Mobile renderers (Vulkan, Direct3D 12, Metal) or the OpenGL-based Compatibility renderer. 2D batches canvas items by state; 3D culls, selects LOD and renders sorted lists. Resolution scaling, GI and screen-space effects are the main GPU levers; choose the renderer for your lowest target early.

<a id="lecture-12"></a>
### Lecture 12 — Shaders, pipelines and compilation stutter

#### You will be able to

- Describe how Godot shading language is translated for each renderer.
- Explain shader variants, pipelines and why first use can stutter.
- Explain ubershaders and pipeline precompilation in Godot 4.4+.
- Write shaders and materials that keep variant counts and costs down.

#### Why this matters

A one-time 100 ms freeze the first time an effect appears is one of the most visible quality problems in shipped games. In Godot 4 it comes from compiling GPU pipelines on demand. Recent versions largely address it, but content choices still matter.

#### Key definitions

- **Godot shading language**: a GLSL-like language with shader types (`spatial`, `canvas_item`, `particles`, `sky`, `fog`) and built-ins (`ALBEDO`, `NORMAL`, `COLOR`, `UV`).
- **Shader variant**: a compiled version of a shader for a specific combination of features (shadows, skinning, fog, lighting modes, render passes).
- **Pipeline (PSO)**: a GPU object combining compiled shaders with fixed state (blend, depth, vertex format); creating one can take milliseconds.
- **Ubershader**: a general version of a shader that handles many states dynamically, usable immediately while the specialised pipeline compiles in the background.
- **Shader cache**: compiled shaders saved to disk (`user://` shader cache, and project/export caches) to avoid recompilation on later runs.

#### How it works

```text
 material.gdshader ─► ShaderCompiler: parse, check, translate to GLSL (RD: then to SPIR-V; drivers convert for D3D12/Metal)
                   ─► per-variant compilation (cached on disk)
 first draw with a new (shader, variant, vertex format, render pass state):
   before 4.4:  create pipeline synchronously → hitch
   4.4+:        draw with the ubershader version immediately; compile specialised pipeline on worker threads;
                switch when ready. Pipelines needed by meshes/materials can also be precompiled at load time.
```

- Godot's shading language is compiled to GLSL. For RenderingDevice renderers, GLSL is compiled to SPIR-V and then handed to the driver (Vulkan directly; Direct3D 12 and Metal through translation layers inside Godot's drivers). Compatibility uses GLSL with OpenGL directly.
- Each material's shader may need many **variants** (depth-only pass, shadow pass, lit pass with different light counts, with or without skinning, fog). The more unique shaders and material feature combinations in a scene, the more variants and pipelines.
- Godot 4.4 introduced **ubershaders** and **pipeline precompilation**: specialisation constants are applied dynamically by an ubershader while optimised pipelines compile in the background, and pipelines are precompiled when meshes and materials are loaded rather than when first drawn. This removes most first-use stutter, at some cost in loading time and with a short period of slightly slower rendering.
- `StandardMaterial3D` settings are converted into generated shader code; two materials with different feature toggles (e.g. one with emission, one without) are different shaders.

#### Godot example

```glsl
// dissolve.gdshader: one shader with uniforms instead of many separate materials.
shader_type spatial;
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D noise_tex;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform float edge_width : hint_range(0.0, 0.2) = 0.05;
instance uniform float hit_flash = 0.0;          // per-instance, no material duplicate needed

void fragment() {
    float n = texture(noise_tex, UV).r;
    if (n < dissolve) {
        discard;
    }
    vec3 base = texture(albedo_tex, UV).rgb;
    float edge = smoothstep(dissolve + edge_width, dissolve, n);
    ALBEDO = mix(base, vec3(1.0), hit_flash);
    EMISSION = edge_color.rgb * edge * 4.0;
}
```

```gdscript
# Per-instance parameter: shared material, unique value per enemy.
$Mesh.set_instance_shader_parameter("hit_flash", 1.0)
```

#### Walk through

- `dissolve` and `edge_width` are **uniforms**: changing them doesn't compile anything, so one shader serves every dissolving object.
- `instance uniform` stores the value per instance, so a hit flash on one enemy doesn't require duplicating the material (which would create a separate material and break batching).
- `discard` makes the material alpha-tested, which disables some depth optimisations; use it only where needed, and prefer separate pass toggles to many slightly different shaders.
- On first use, Godot 4.4+ renders with the ubershader while the specialised pipeline compiles, so the effect appears without a freeze.

#### Pitfall

Creating many near-identical `StandardMaterial3D`s with different feature checkboxes (emission on here, rim there, a different transparency mode elsewhere). Each combination is a distinct generated shader with its own variants and pipelines, increasing compile time, memory and draw-call splits. Standardise a few master materials or shaders with uniforms, and vary textures and parameters instead.

#### Verify it

- Watch the **Monitors** for the pipeline compilation counters (added in 4.4) while entering new areas, and note which content triggers spikes.
- Convert a `StandardMaterial3D` to a `ShaderMaterial` in the Inspector to see the generated code.
- Read `servers/rendering/shader_compiler.cpp` and the pipeline cache code in `servers/rendering/renderer_rd/`.

#### Check your understanding

1. Why does the first appearance of a new material or effect sometimes hitch?
2. How do ubershaders hide pipeline compilation?
3. Why do two `StandardMaterial3D`s with different toggles count as different shaders?

#### Discussion question

Ubershaders trade loading time and some runtime performance for smoothness. When would you rather precompile everything during a loading screen, and when would you accept background compilation during play?

#### Summary

Godot shading language is translated to GLSL and, for RD renderers, SPIR-V, compiled per variant and combined into pipelines. Creating pipelines on first use used to cause hitches; Godot 4.4+ uses ubershaders and precompilation to avoid them. Keep shader and material variety low, drive differences through uniforms and instance uniforms, and watch pipeline compilation in the Monitors.

<a id="lecture-13"></a>
### Lecture 13 — GDExtension and frame-time engineering

#### You will be able to

- Describe how GDExtension libraries register classes with the engine.
- Decide when to move code into native extensions.
- Build a frame budget and measurement routine for a Godot project.
- Apply the right optimisation from this course to each kind of bottleneck.

#### Why this matters

Most Godot games are fast enough with GDScript and sensible content, but some systems (simulation of thousands of agents, procedural generation, custom physics) need native speed. GDExtension provides it without forking the engine. And every lecture here ends in the same place: hitting a frame budget on target hardware, consistently.

#### Key definitions

- **GDExtension**: a shared library loaded at startup through a `.gdextension` file, using a C ABI to register classes, methods, properties and signals.
- **godot-cpp**: the official C++ bindings; **godot-rust** (gdext) is the main Rust binding.
- **Extension API JSON**: a description of every engine class and method (`--dump-extension-api`) used to generate bindings.
- **ptrcall**: calling engine methods with raw pointers to native-typed arguments, without Variant conversion.
- **Frame budget**: time per frame per system (scripts, physics, rendering CPU, GPU) for a target frame rate on a platform.
- **Percentile frame time**: e.g. the 99th percentile; captures hitches that averages hide.

#### How it works

```text
 my_ext.gdextension → [libraries] per platform → load library → entry symbol
   → register classes: ClassDB::register_class<Boids>() (godot-cpp), bind methods/properties/signals
 Engine sees "Boids" like a built-in class: usable in the editor, GDScript, C#, scenes
 Calls GDScript → extension method: Variant or validated/ptrcall path → native code → returns

 Frame-time loop: target (e.g. 16.6 ms) → budget per system → measure (Profiler, Visual Profiler, Monitors,
 platform tools) in exported builds → classify (script / physics / navigation / render CPU / GPU / loading / memory)
 → apply the matching lever → re-measure percentiles → automate
```

- An extension's classes become part of ClassDB, so they appear in **Add Node**, have Inspector properties and documentation, and are called from scripts like engine classes. Calls from typed GDScript can use fast paths.
- Extensions must be compiled for each target platform and architecture (Windows, Linux, macOS universal, Android ABIs, iOS, web with matching settings) and for compatible engine versions (extensions built for an older 4.x usually load in newer 4.x, not the reverse).
- Move code native when the **Profiler** shows script time dominating in a tight loop that can't be removed by better algorithms or engine built-ins. Keep gameplay glue in GDScript.
- **Levers by bottleneck**: script time → typing, fewer per-node callbacks, built-ins, native code (lectures 4, 13); physics → simpler shapes, layers, Jolt, fewer bodies (7); navigation → throttled queries (8); render CPU → fewer nodes and draw calls, MultiMesh, batching (2, 11); GPU → resolution scaling, GI and effects settings, overdraw, shader variety (11, 12); hitches → threaded loading, ubershaders, avoid allocations in bursts (5, 10, 12).

#### Godot example

```cpp
// boids.h (godot-cpp): a native node that simulates many agents and draws them with a MultiMesh.
#pragma once
#include <godot_cpp/classes/multi_mesh_instance2d.hpp>
#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>

namespace godot {
class Boids : public MultiMeshInstance2D {
    GDCLASS(Boids, MultiMeshInstance2D)
    PackedVector2Array positions, velocities;
    double max_speed = 120.0;
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("set_max_speed", "speed"), &Boids::set_max_speed);
        ClassDB::bind_method(D_METHOD("get_max_speed"), &Boids::get_max_speed);
        ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "max_speed"), "set_max_speed", "get_max_speed");
    }
public:
    void set_max_speed(double s) { max_speed = s; }
    double get_max_speed() const { return max_speed; }
    void _process(double delta) override {
        Ref<MultiMesh> mm = get_multimesh();
        if (mm.is_null()) return;
        const int64_t n = MIN(positions.size(), (int64_t)mm->get_instance_count());
        for (int64_t i = 0; i < n; i++) {
            Vector2 v = velocities[i].limit_length(max_speed);
            positions.set(i, positions[i] + v * delta);
            mm->set_instance_transform_2d(i, Transform2D(v.angle(), positions[i]));
        }
    }
};
}
```

```text
; boids.gdextension
[configuration]
entry_symbol = "boids_library_init"
compatibility_minimum = "4.4"

[libraries]
windows.x86_64 = "res://bin/boids.windows.x86_64.dll"
linux.x86_64   = "res://bin/libboids.linux.x86_64.so"
macos          = "res://bin/libboids.macos.framework"
```

#### Walk through

- `GDCLASS` and `_bind_methods` are the same mechanism engine classes use (lecture 1), so `Boids` appears in the editor with an Inspector property `max_speed`.
- The node extends `MultiMeshInstance2D`, so thousands of agents render in one draw call (lecture 11), and the simulation loop runs as native code without per-element Variant work.
- A real implementation would add steering (separation, alignment, cohesion) with a spatial grid; the structure stays the same.
- The `.gdextension` file maps platforms to library files and declares the minimum engine version; the library's init function (`boids_library_init`) registers `Boids` with ClassDB.

#### Pitfall

Rewriting gameplay in C++ or Rust to "make it faster" before profiling. Extensions add build complexity per platform, slower iteration and harder debugging. Often the real cost was rendering, physics or an O(n²) algorithm that would be slow in any language. Profile, fix the algorithm and content first, and move only proven hot loops native.

#### Verify it

- Generate the API description with `godot --dump-extension-api` and look up a class you use.
- Build the godot-cpp template project for your platform and load it in the editor; check that the class appears in Add Node.
- Record frame-time percentiles with a fixed camera path in an exported build (log `Performance.get_monitor(Performance.TIME_PROCESS)` and frame times to a CSV), before and after each optimisation.

#### Check your understanding

1. How does a GDExtension class become usable from GDScript and the editor?
2. What has to happen for an extension to work on every platform you ship to?
3. Name the right first lever for a GPU-bound scene and for a script-bound one.

#### Discussion question

Godot's extension system lets the community add whole engines (physics, networking, scripting languages) without changing core. What are the risks for a studio that depends on several community extensions, and how would you manage them across engine upgrades?

#### Summary

GDExtension libraries register native classes with ClassDB through a C ABI, so they behave like built-in nodes, and must be built per platform. Use them for proven hot loops after profiling. Frame-time engineering ties the course together: set budgets, measure percentiles on target hardware, classify the bottleneck and apply the matching lever from the earlier lectures.

## References

- [Godot documentation](https://docs.godotengine.org/en/stable/) and the [engine source on GitHub](https://github.com/godotengine/godot)
- [Internal rendering architecture](https://docs.godotengine.org/en/stable/contributing/development/core_and_modules/internal_rendering_architecture.html) and [Optimization using Servers](https://docs.godotengine.org/en/stable/tutorials/performance/using_servers.html)
- [Thread-safe APIs](https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html) and [Physics interpolation](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/index.html)
- [Using Jolt Physics](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html) and the [Godot 4.4](https://godotengine.org/releases/4.4/) and [4.6](https://godotengine.org/releases/4.6/) release notes
- [GDExtension documentation](https://docs.godotengine.org/en/stable/tutorials/scripting/gdextension/index.html), [godot-cpp](https://github.com/godotengine/godot-cpp) and [godot-rust](https://godot-rust.github.io/)
- *Game Engine Architecture* by Jason Gregory
