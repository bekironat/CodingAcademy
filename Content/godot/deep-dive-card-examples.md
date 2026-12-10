# Godot Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### `Object`

```gdscript
var o := Object.new()
o.set_meta("note", "hi")
print(o.get_class())   # "Object"
o.free()               # plain Objects aren't reference-counted: free them yourself
```

### `GDCLASS` macro

```cpp
class Turret : public Node3D {
    GDCLASS(Turret, Node3D);   // name, parent, casting, ClassDB hooks
protected:
    static void _bind_methods();
};
```

### ClassDB

```gdscript
print(ClassDB.get_parent_class("CharacterBody3D"))     # PhysicsBody3D
print(ClassDB.class_has_method("Node", "get_node"))    # true
print(ClassDB.class_get_signal_list("Button").size())
```

### `_bind_methods`

```cpp
void Turret::_bind_methods() {
    ClassDB::bind_method(D_METHOD("fire", "target"), &Turret::fire);
    ClassDB::bind_method(D_METHOD("set_rate", "rate"), &Turret::set_rate);
    ClassDB::bind_method(D_METHOD("get_rate"), &Turret::get_rate);
    ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "rate"), "set_rate", "get_rate");
    ADD_SIGNAL(MethodInfo("fired"));
}
```

### Variant

```gdscript
var v = 42            # Variant holding INT
v = "forty-two"       # now STRING
v = Vector3.UP        # now VECTOR3
print(typeof(v) == TYPE_VECTOR3)   # true
```

### ScriptInstance

```text
Node (C++ object)
  └── script_instance ──▶ GDScriptInstance
        members: health = 100, speed = 4.5
        call("take_damage") → script function, else falls back to the C++ class
```

## lecture-02

### Server

```gdscript
var ci := RenderingServer.canvas_item_create()
RenderingServer.canvas_item_set_parent(ci, get_canvas_item())
RenderingServer.canvas_item_add_circle(ci, Vector2(100, 100), 20, Color.RED)
```

### RID (Resource ID)

```gdscript
var body: RID = PhysicsServer3D.body_create()
print(body)                       # RID(1234567890)
PhysicsServer3D.free_rid(body)    # you own server objects you create
```

### Scene tree

```text
root (Window)
 └── Main (Node3D)
      ├── Player (CharacterBody3D) → creates a physics body RID + mesh instance RID
      └── HUD (CanvasLayer)
           └── Score (Label)       → creates a canvas item RID
```

### Canvas item / instance

```gdscript
var mesh_instance := RenderingServer.instance_create2(mesh.get_rid(), get_world_3d().scenario)
RenderingServer.instance_set_transform(mesh_instance, Transform3D(Basis(), Vector3(0, 1, 0)))
```

## lecture-03

### `Main::iteration`

```text
Main::iteration()
  for each due physics tick (≤ max_physics_steps_per_frame):
      _physics_process(), physics servers step
  _process(delta)
  flush message queue (deferred calls)
  RenderingServer draw → present
```

### Physics tick

```gdscript
func _physics_process(delta: float) -> void:
	# delta is 1.0 / Engine.physics_ticks_per_second (0.01667 by default)
	velocity.y -= gravity * delta
	move_and_slide()
```

### Idle (process) frame

```gdscript
func _process(delta: float) -> void:
	# once per rendered frame; delta varies with frame time
	$FPS.text = str(Engine.get_frames_per_second())
```

### `max_physics_steps_per_frame`

```gdscript
Engine.physics_ticks_per_second = 60
Engine.max_physics_steps_per_frame = 8   # after a 0.5 s hitch: 8 ticks, not 30
```

### Physics interpolation

```text
Project Settings → Physics → Common → Physics Interpolation: On
tick 10 pose ●─────────● tick 11 pose
                ▲ frame drawn at 40% between them
```

### Physics jitter fix

```gdscript
Engine.physics_jitter_fix = 0.5   # default; 0 disables it (do so with interpolation on)
```

## lecture-04

### Tokenizer

```text
var speed := 4.5
→ [VAR] [IDENTIFIER speed] [COLON_EQUAL] [LITERAL 4.5] [NEWLINE]
```

### Parser

```text
var speed := 4.5
→ VariableNode(name: speed, infer_type: true,
               initializer: LiteralNode(4.5))
```

### Analyzer

```gdscript
var speed := 4.5        # inferred as float
speed = "fast"          # error: cannot assign String to float
var n = 7 / 2           # warning: INTEGER_DIVISION
```

### Compiler / code generator

```text
func add(a: int, b: int) -> int: return a + b
→ OPCODE_OPERATOR_VALIDATED  (int + int)
  OPCODE_RETURN_TYPED_BUILTIN
```

### VM

```text
GDScriptFunction::call()
  loop: fetch opcode → dispatch → operate on Variant stack slots
        → until OPCODE_RETURN / OPCODE_END
```

### Validated / typed instructions

```gdscript
func sum_untyped(a, b): return a + b                 # generic operator: checks types each call
func sum_typed(a: int, b: int) -> int: return a + b   # validated int + int opcode
```

## lecture-05

### `RefCounted`

```gdscript
var data := RefCounted.new()   # count = 1
var other = data               # count = 2
data = null                    # count = 1
other = null                   # count = 0 → freed immediately
```

### `Ref<T>`

```cpp
Ref<Texture2D> tex = ResourceLoader::load("res://icon.svg");
// tex goes out of scope → unref() → freed when the last Ref is gone
```

### `WeakRef`

```gdscript
var w := weakref(target)
# later:
var t = w.get_ref()
if t:
	t.take_damage(1)   # target still alive
```

### Resource cache

```gdscript
var a := load("res://player_stats.tres")
var b := load("res://player_stats.tres")
print(a == b)                  # true: same cached instance
var c := a.duplicate()         # an independent copy
```

### `ResourceLoader`

```gdscript
ResourceLoader.load_threaded_request("res://levels/forest.tscn")
# each frame:
if ResourceLoader.load_threaded_get_status("res://levels/forest.tscn") == ResourceLoader.THREAD_LOAD_LOADED:
	var scene: PackedScene = ResourceLoader.load_threaded_get("res://levels/forest.tscn")
```

### Orphan node

```gdscript
var enemy := Enemy.instantiate()
# never add_child(enemy) and never enemy.queue_free() → leaks
Node.print_orphan_nodes()   # lists it (debug builds)
```

## lecture-06

### Signal

```gdscript
signal health_changed(old_value: int, new_value: int)

func take_damage(amount: int) -> void:
	var old := health
	health -= amount
	health_changed.emit(old, health)
```

### Connection

```gdscript
player.health_changed.connect(_on_health_changed, CONNECT_ONE_SHOT)
print(player.health_changed.is_connected(_on_health_changed))   # true until it fires
```

### Callable

```gdscript
var c := Callable(self, "heal").bind(10)
c.call()                          # heal(10)
button.pressed.connect(heal.bind(25))
```

### Message queue (`CallQueue`)

```gdscript
func _on_body_entered(body):
	queue_free.call_deferred()         # queued, runs after physics callbacks finish
	set_deferred("monitoring", false)  # property set, also queued
```

### Lambda capture

```gdscript
var label := "first"
var show := func(): print(label)
label = "second"
show.call()       # prints "first": captured by value at creation
```

## lecture-07

### Space

```gdscript
var space: RID = get_world_3d().space
var state := PhysicsServer3D.space_get_direct_state(space)
var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
```

### Body / area / shape (RIDs)

```text
RigidBody3D (node) ──▶ body RID
  └── CollisionShape3D ──▶ shape RID (SphereShape3D) attached to the body
Area3D (node) ──▶ area RID (overlap events, gravity override)
```

### Broadphase / narrowphase

```text
broadphase:  AABB(Player) ∩ AABB(Crate)? → candidate pair
narrowphase: capsule vs box → contact point, normal, depth
```

### Direct body state

```gdscript
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if state.linear_velocity.length() > max_speed:
		state.linear_velocity = state.linear_velocity.limit_length(max_speed)
```

### Safe margin

```gdscript
@onready var body := $Player as CharacterBody3D

func _ready() -> void:
	body.safe_margin = 0.001   # default; raise slightly if the character sticks on edges
```

### Jolt Physics

```text
Project Settings → Physics → 3D → Physics Engine: Jolt Physics
(the default for new 3D projects since Godot 4.6)
```

## lecture-08

### Navigation map

```gdscript
var map: RID = get_world_3d().navigation_map
var path := NavigationServer3D.map_get_path(map, start, goal, true)
```

### Region

```gdscript
var region := NavigationRegion3D.new()
region.navigation_mesh = preload("res://nav/level1.tres")
add_child(region)   # merged into the world's default map at the next sync
```

### Navigation link

```gdscript
var link := NavigationLink3D.new()
link.start_position = Vector3(0, 0, 0)
link.end_position = Vector3(0, 3, 4)    # a ledge reachable by jumping
link.bidirectional = false
add_child(link)
```

### Agent

```gdscript
@onready var agent := $NavigationAgent3D as NavigationAgent3D

func _physics_process(_delta):
	var next := agent.get_next_path_position()
	agent.velocity = global_position.direction_to(next) * speed   # avoidance input
```

### Map synchronisation

```gdscript
func add_bridge() -> void:
	add_child(bridge_region)
	await get_tree().physics_frame       # wait for the map to sync
	agent.target_position = far_side     # now paths can use the bridge
```

### RVO avoidance

```gdscript
func _ready():
	agent.avoidance_enabled = true
	agent.velocity_computed.connect(func(safe: Vector3):
		velocity = safe
		move_and_slide())
```

## lecture-09

### `MultiplayerPeer`

```gdscript
var peer := ENetMultiplayerPeer.new()
peer.create_server(7000, 8)         # or peer.create_client("127.0.0.1", 7000)
multiplayer.multiplayer_peer = peer
```

### `SceneMultiplayer`

```gdscript
var api := multiplayer as SceneMultiplayer
api.auth_callback = func(id: int, data: PackedByteArray): api.complete_auth(id)
```

### Peer ID

```gdscript
print(multiplayer.get_unique_id())   # 1 on the server, e.g. 1843920193 on a client
print(multiplayer.is_server())
```

### Multiplayer authority

```gdscript
func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())   # player node named after its peer ID

func _physics_process(_d):
	if not is_multiplayer_authority(): return   # only the owner reads input
```

### RPC mode

```gdscript
@rpc("any_peer", "call_remote", "reliable")
func request_jump() -> void:
	var sender := multiplayer.get_remote_sender_id()   # validate on the server

@rpc("authority", "call_local", "unreliable_ordered", 1)
func sync_aim(direction: Vector3) -> void:
	pass
```

### `MultiplayerSpawner` / `MultiplayerSynchronizer`

```text
World
 ├── MultiplayerSpawner  (spawn_path: Players, auto spawn list: player.tscn)
 └── Players
      └── 1843920193 (player.tscn)
           └── MultiplayerSynchronizer  (replicates position, rotation, health)
```

## lecture-10

### Main thread

```gdscript
func _ready() -> void:
	print(OS.get_thread_caller_id() == OS.get_main_thread_id())   # true
```

### Render thread

```text
Project Settings → Rendering → Driver → Thread Model
  Safe:  rendering commands run on a separate render thread
  Unsafe/Single-safe: the main thread renders (older settings)
```

### Physics thread

```text
Project Settings → Physics → 3D → Run on Separate Thread: On
the physics step overlaps the next frame's scripts; use call_deferred to touch nodes
```

### `WorkerThreadPool`

```gdscript
var id := WorkerThreadPool.add_group_task(func(i): results[i] = heavy(i), 1000)
WorkerThreadPool.wait_for_group_task_completion(id)
```

### `Mutex` / `Semaphore`

```gdscript
var mutex := Mutex.new()
var queue: Array = []

func push(job) -> void:
	mutex.lock()
	queue.append(job)
	mutex.unlock()
	semaphore.post()   # wake one waiting worker
```

### Thread-safe server API

```gdscript
# from a worker thread, when the server runs multi-threaded:
PhysicsServer3D.body_set_state(body_rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
# but node APIs (add_child, node.position) still belong on the main thread
```

## lecture-11

### RenderingServer

```gdscript
var light := RenderingServer.directional_light_create()
var inst := RenderingServer.instance_create()
RenderingServer.instance_set_base(inst, light)
RenderingServer.instance_set_scenario(inst, get_world_3d().scenario)
```

### RenderingDevice (RD)

```gdscript
var rd := RenderingServer.create_local_rendering_device()
var shader_file := load("res://compute/blur.glsl")
var shader := rd.shader_create_from_spirv(shader_file.get_spirv())
var pipeline := rd.compute_pipeline_create(shader)
```

### Compatibility renderer

```text
Project Settings → Rendering → Renderer → Rendering Method: gl_compatibility
→ OpenGL 3.3 / ES 3.0 / WebGL 2: required for web exports, best for old devices
```

### Clustered forward rendering

```text
screen split into clusters (tiles × depth slices)
cluster (12, 7, 3): lights [2, 9]       → pixel loops over 2 lights
cluster (40, 2, 1): lights [2, 5, 9, 14]
```

### Viewport

```gdscript
var sub := SubViewport.new()
sub.size = Vector2i(256, 256)
add_child(sub)
$Minimap.texture = sub.get_texture()   # renders the sub-viewport's camera into a texture
```

## lecture-12

### Godot shading language

```glsl
shader_type spatial;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	ALBEDO = tint.rgb * texture(TEXTURE_ALBEDO, UV).rgb;
}
```

### Shader variant

```text
one material, different contexts:
  opaque pass + shadows + skinning
  opaque pass + shadows, no skinning
  depth-only pass for shadow maps
each combination is compiled separately
```

### Pipeline (PSO)

```text
pipeline = compiled shaders
         + blend state + depth test + cull mode + vertex format + render pass
created on first use → can take several ms → a hitch
```

### Ubershader

```text
first draw: ubershader pipeline (ready, a bit slower)
background: compile the specialised pipeline
next frames: specialised pipeline replaces it — no stutter
```

### Shader cache

```text
user://shader_cache/   (per-machine compiled shaders, reused on later runs)
Project Settings → Rendering → Shader Compiler → Shader Cache: Enabled
```

## lecture-13

### GDExtension

```ini
; res://bin/turrets.gdextension
[configuration]
entry_symbol = "turrets_library_init"
compatibility_minimum = "4.5"

[libraries]
macos.debug = "res://bin/libturrets.macos.template_debug.framework"
windows.debug.x86_64 = "res://bin/turrets.windows.template_debug.x86_64.dll"
```

### godot-cpp

```cpp
#include <godot_cpp/classes/node3d.hpp>
using namespace godot;

class Turret : public Node3D {
    GDCLASS(Turret, Node3D)
protected:
    static void _bind_methods() {}
};
```

### Extension API JSON

```bash
godot --headless --dump-extension-api      # writes extension_api.json
# godot-cpp / gdext generate their bindings from this file
```

### ptrcall

```text
GDScript:  node.set_position(v) → Variant(v) → MethodBind::call → unpack
ptrcall:   MethodBind::ptrcall(node, &v_ptr) → native Vector3 passed directly
```

### Frame budget

```text
60 fps → 16.67 ms
  scripts 4 │ physics 3 │ navigation 1 │ rendering CPU 4 │ headroom 4.67
  GPU has its own 16.67 ms
```

### Percentile frame time

```text
frames: 10, 10, 11, 10, 42, 10, 11 ...
average ≈ 11 ms (looks fine), p99 ≈ 42 ms → visible hitches
Debugger → Monitors / Profiler: watch the spikes, not the mean
```
