# Godot Deep Dive: Exercises

Two exercises per lecture, checked by the app. Each `##` heading is a lecture's anchor and each `###` heading starts an exercise. The checked option (`- [x]`) is the answer; the text after the options explains it. In "Predict the output" exercises, ` / ` separates lines of output. Answers assume Godot 4.7 with GDScript.

## lecture-01

### Predict the output

```gdscript
func _ready():
	var values = [1, 1.0, "1", Vector2(1, 0)]
	for v in values:
		print(type_string(typeof(v)))
```

- [ ] `int / int / String / Vector2`
- [x] `int / float / String / Vector2`
- [ ] `Variant / Variant / Variant / Variant`
- [ ] `int / float / StringName / Vector2i`

Every value in a GDScript array is a Variant, and `typeof` reads the Variant's type tag: `1` is an int, `1.0` a float, `"1"` a String, and `Vector2(1, 0)` a Vector2 (not `Vector2i`).

### How can GDScript call `get_node()` on a `Node` with no generated binding code for GDScript?

- [ ] GDScript parses the C++ headers at startup.
- [x] `Node` registers `get_node` in ClassDB from `_bind_methods`, and GDScript calls it through the `MethodBind` it looks up by name.
- [ ] Every engine method is a GDScript built-in.
- [ ] Through C# reflection.

ClassDB is the single registry of engine classes, methods, properties and signals. GDScript, C#, GDExtension and the editor's inspector all go through it.

## lecture-02

### Why can a `MultiMeshInstance3D` draw 10,000 trees much faster than 10,000 `MeshInstance3D` nodes?

- [ ] Because MultiMesh uses a different renderer.
- [x] Because it's one node and one rendering-server instance drawn as an instanced batch, instead of 10,000 nodes each with their own instance and processing.
- [ ] Because MultiMesh disables lighting.
- [ ] Because nodes are freed after drawing.

Nodes are convenience objects that create server objects. Fewer nodes means less scene-tree work, fewer RIDs to update, and an instanced draw.

### What is an RID?

- [ ] A reference-counted pointer to a node.
- [x] An opaque handle that identifies an object inside a server, such as a canvas item or a physics body.
- [ ] A resource file path.
- [ ] The node's unique name in the scene tree.

Servers own their data and expose it through RIDs. A node holds the RIDs it created and frees them when it leaves the tree or is freed.

## lecture-03

### With `physics_ticks_per_second = 60` and the game running at 144 fps, how often does `_physics_process` run?

- [ ] 144 times a second
- [x] 60 times a second, so some frames run no physics tick
- [ ] 60 times per frame
- [ ] Once per frame

Physics ticks at a fixed rate. Most frames run zero or one tick; without physics interpolation, objects visibly jitter between ticks on high-refresh displays.

### A frame takes 0.5 s. With 60 ticks per second and `max_physics_steps_per_frame = 8`, how many physics ticks run?

- [ ] 30
- [x] 8
- [ ] 1
- [ ] 60

30 ticks would be due, but the cap limits a frame to 8 to avoid a spiral of slower and slower frames. The game simply slows down instead.

## lecture-04

### Predict the output

```gdscript
func _ready():
	var a := 5
	var b := 2
	print(a / b, " ", float(a) / b)
```

- [ ] `2.5 2.5`
- [x] `2 2.5`
- [ ] `2 2`
- [ ] It doesn't compile: `:=` can't infer `int`.

Both operands are `int`, so `/` is integer division (the editor warns about it). Converting one side to `float` gives float division.

### Why does adding static types (`var speed: float`) make GDScript faster?

- [ ] It compiles the script to native code.
- [x] The analyzer knows the operand types, so the compiler emits validated, typed instructions that skip runtime type dispatch.
- [ ] It stores values outside Variants.
- [ ] It turns off the debugger.

Untyped operations dispatch on the Variant types at runtime. Typed code uses specialised opcodes, and typed arrays avoid per-element checks.

## lecture-05

### Predict the output

```gdscript
func _ready():
	var r := RefCounted.new()
	var w := weakref(r)
	print(w.get_ref() != null)
	r = null
	print(w.get_ref() == null)
```

- [ ] `true / false`
- [x] `true / true`
- [ ] `false / true`
- [ ] It doesn't compile.

While `r` holds the only strong reference, the weak reference can still get the object. Setting `r = null` drops the count to zero, the object is freed immediately, and `get_ref()` returns `null`.

### You remove a node with `remove_child(enemy)` and never add it back or free it. What happens?

- [ ] It's freed automatically when unreferenced, like a Resource.
- [x] It becomes an orphan node and leaks until you call `free()` or `queue_free()`.
- [ ] It's freed when the scene changes.
- [ ] It's added back to its parent at the next frame.

Nodes aren't reference-counted. Only freeing the node (or its parent while it's still a child) releases it. Check the Monitors' Orphan Nodes count or `Node.print_orphan_nodes()`.

## lecture-06

### Predict the output

```gdscript
signal hit

func _ready():
	hit.connect(func(): print("handler"), CONNECT_DEFERRED)
	hit.emit()
	print("after emit")
```

- [ ] `handler / after emit`
- [x] `after emit / handler`
- [ ] `after emit`
- [ ] `handler`

A deferred connection doesn't call the handler during `emit`; it pushes the call into the message queue, which the main loop flushes at the end of the frame, after `_ready` returns.

### Predict the output

```gdscript
func _ready():
	var count := 0
	var add := func(): count += 1
	add.call()
	add.call()
	print(count)
```

- [x] `0`
- [ ] `2`
- [ ] `1`
- [ ] It doesn't compile.

GDScript lambdas capture locals by value when they are created. The lambda increments its own copy, so the outer `count` stays 0. Use an Array, Dictionary or object to share mutable state.

## lecture-07

### Why does a `CharacterBody3D` keep a small `safe_margin` from walls?

- [ ] To make collisions visible in the editor.
- [x] To avoid starting the next move already touching or penetrating a surface, which can make it stick or jitter.
- [ ] To slow the character down near walls.
- [ ] To let other bodies push it.

`move_and_slide` sweeps the shape along the motion. Keeping a tiny gap makes the next sweep start from a clean position, so sliding along walls and floors is stable.

### Where may you safely modify a `RigidBody3D`'s velocity every physics step?

- [ ] In `_process`, by setting `position` directly.
- [x] In `_integrate_forces(state)`, through the `PhysicsDirectBodyState3D`.
- [ ] In `_ready`, once.
- [ ] Anywhere, by setting `global_transform` each frame.

The direct body state gives consistent access to the body during the physics step. Moving a rigid body's transform directly fights the simulation.

## lecture-08

### You add a new `NavigationRegion3D` and immediately ask for a path through it in the same frame. Why might the path ignore it?

- [ ] Navigation regions only work in 2D.
- [x] Changes are applied at the next map synchronisation, once per physics frame, so the map hasn't been rebuilt yet.
- [ ] Paths are cached for one second.
- [ ] Regions must be baked at export time.

Wait for the next physics frame (for example `await get_tree().physics_frame`) or for the map's `map_changed` signal before querying.

### What does RVO avoidance compute?

- [ ] A new navigation path around other agents.
- [x] A safe velocity close to the desired one that avoids colliding with nearby agents and obstacles.
- [ ] The navigation mesh.
- [ ] Physics collisions between agents.

Avoidance adjusts velocity locally; it doesn't replan the path. With `NavigationAgent`, you pass the desired velocity and move with the one returned through `velocity_computed`.

## lecture-09

### Which annotation lets any client call this function on the server, and runs it locally too?

```gdscript
@rpc(???)
func request_jump():
	pass
```

- [ ] `"authority", "call_remote", "reliable"`
- [x] `"any_peer", "call_local", "reliable"`
- [ ] `"any_peer", "call_remote", "unreliable"`
- [ ] No annotation: every function is callable remotely.

`authority` mode would only accept calls from the node's multiplayer authority. `any_peer` allows clients, and the server should validate `multiplayer.get_remote_sender_id()`. `call_local` also runs it on the caller.

### What is the peer ID of the server?

- [x] 1
- [ ] 0
- [ ] -1
- [ ] A random number chosen at start-up.

The server is always peer 1, which is also every node's default multiplayer authority. Clients get unique IDs when they connect.

## lecture-10

### A worker thread wants to update a `Label`'s text. What's the safe way?

- [ ] Set `label.text` directly from the thread.
- [x] `label.set_text.call_deferred(result)` (or `call_deferred("set_text", result)`), so it runs on the main thread.
- [ ] Lock a `Mutex` and set `label.text`.
- [ ] Use `await` inside the thread.

The scene tree isn't thread-safe. Deferred calls go through the message queue, which the main thread flushes. A mutex doesn't make node APIs safe to call from other threads.

### What does `WorkerThreadPool.add_group_task(process_chunk, 64)` do?

- [ ] Runs `process_chunk` 64 times on the main thread.
- [x] Calls `process_chunk(i)` for i in 0..63, spread across the pool's worker threads.
- [ ] Creates 64 new threads.
- [ ] Waits 64 frames before running.

Group tasks are parallel loops over a shared pool. Call `wait_for_group_task_completion(id)` before using the results.

## lecture-11

### Which renderer must you choose to export to web browsers?

- [ ] Forward+
- [ ] Mobile
- [x] Compatibility
- [ ] Any: all renderers support WebGL.

Forward+ and Mobile are built on RenderingDevice (Vulkan, Direct3D 12, Metal). The Compatibility renderer targets OpenGL 3.3, OpenGL ES 3.0 and WebGL 2.

### How does Forward+ avoid shading every light for every pixel?

- [ ] It only supports one light.
- [x] It assigns lights to screen-space clusters, so each pixel only loops over the lights in its cluster.
- [ ] It bakes all lights to textures at startup.
- [ ] It renders each light in a separate pass.

Clustered forward rendering scales to many lights because most lights only affect a small part of the screen.

## lecture-12

### Why might the game hitch the first time an explosion effect appears?

- [ ] The particle texture is loaded from disk every time.
- [x] A new pipeline (shader variant and state) has to be compiled when it is first drawn.
- [ ] Particles are simulated on the CPU.
- [ ] The explosion uses too many draw calls.

Pipeline creation can take milliseconds. Godot's ubershaders let it draw immediately while the specialised pipeline compiles in the background, and the shader cache avoids repeating the work on later runs.

### What is an ubershader used for in Godot 4.4+?

- [ ] Replacing all materials with a single one.
- [x] Drawing with a general shader that handles state dynamically while the specialised pipeline compiles, to avoid stutter.
- [ ] Running shaders on the CPU.
- [ ] Compiling GDScript to shader code.

It trades a little GPU speed for responsiveness: the object appears at once, and the faster specialised pipeline replaces it when ready.

## lecture-13

### Why is calling an engine method from godot-cpp often faster than from GDScript?

- [ ] Because C++ code runs on the GPU.
- [x] Because extensions can use ptrcall, passing native-typed arguments without converting them to and from Variants.
- [ ] Because GDExtension bypasses ClassDB.
- [ ] Because extension calls are deferred.

GDScript works on Variants. Native code with known types calls through pointers, skipping conversion and dispatch.

### Your average frame time is 10 ms but players report stutter. Which metric should you check?

- [ ] Average fps over a minute
- [x] The 99th percentile frame time (or 1% lows)
- [ ] Draw calls per frame
- [ ] Memory usage

Averages hide hitches. A p99 of 40 ms means a visible stall every hundred frames, even when the mean is well within a 16.67 ms budget.
