# Godot Cheat Sheet

GDScript, nodes, editor workflow and tooling on one page, for quick lookup while you build. Targets **Godot 4.7** (most of it applies to 4.4 and later). C# equivalents are noted where they differ.

Legend: `# →` shows a result. **Gotcha:** marks a common mistake.

## Contents

- [Part I — GDScript](#part-i-gdscript): syntax, types and collections, functions and lambdas, classes and properties, annotations, math
- [Part II — Nodes and gameplay](#part-ii-nodes-and-gameplay): node lifecycle, the scene tree, signals, input, physics bodies, queries, timers and await, resources
- [Part III — Presentation](#part-iii-presentation): UI, animation and tweens, audio, rendering and shaders, cameras
- [Part IV — Project and performance](#part-iv-project-and-performance): autoloads and scenes, saving, threads, editor tools, profiling, export, testing, C#

## Part I — GDScript

### 1. Syntax basics

```gdscript
extends CharacterBody2D          # base class (first line)
class_name Player                # optional global type name

const SPEED := 200.0
var hp := 10                     # inferred int
var target: Node2D = null        # typed, nullable for objects
enum State { IDLE, RUN }

func _ready() -> void:
    if hp > 0 and target != null:
        pass
    elif not is_on_floor() or hp == 0:
        pass
    var s := "hp=%d pos=%v" % [hp, position]   # %s %d %f %v (vector)
    var t := "Hello {name}".format({"name": "Ada"})
    var x := 3 if hp > 5 else 1               # ternary
```

`#` comments, `##` doc comments (shown in the editor help). Indentation is significant (tabs by default). Lines continue inside brackets or with `\`.

### 2. Types and collections

| Type | Example |
|---|---|
| `bool`, `int` (64-bit), `float` (64-bit) | `true`, `42`, `3.5` |
| `String`, `StringName`, `NodePath` | `"text"`, `&"jump"`, `^"Path/To/Node"` |
| `Vector2`, `Vector2i`, `Vector3`, `Vector4`, `Rect2`, `Transform2D`, `Transform3D`, `Basis`, `Quaternion` | `Vector2(1, 2)` |
| `Color` | `Color.RED`, `Color("#ff8800")`, `Color(1, 0.5, 0, 0.8)` |
| `Array`, `Array[T]`, `PackedFloat32Array`, `PackedVector2Array`… | `[1, 2]`, typed and packed variants |
| `Dictionary`, `Dictionary[K, V]` (4.4+) | `{"a": 1}` |
| `Callable`, `Signal` | `foo`, `button.pressed` |

```gdscript
var a: Array[int] = [3, 1, 2]
a.append(4); a.push_front(0); a.erase(3); a.remove_at(0); a.sort(); a.reverse()
a.size()  a.is_empty()  a.has(2)  a.find(2)  a.pick_random()  a.duplicate()
a.filter(func(x): return x > 1)  a.map(func(x): return x * 2)  a.reduce(func(acc, x): return acc + x, 0)
a.any(func(x): return x > 3)  a.all(func(x): return x > 0)  a.slice(1, 3)

var d := {"gold": 10}
d["gems"] = 2;  d.get("ruby", 0);  d.has("gold");  d.erase("gold");  d.keys();  d.values();  d.merge(other)
for key in d: print(key, d[key])
```

**Gotcha:** arrays and dictionaries are **reference types**: `var b = a` shares the same array; use `a.duplicate()` (or `duplicate(true)` for deep) to copy.

### 3. Functions, lambdas and static functions

```gdscript
func damage(amount: int, crit := false) -> int:      # default argument
    return amount * (2 if crit else 1)

static func lerp_angle_deg(a: float, b: float, t: float) -> float:
    return rad_to_deg(lerp_angle(deg_to_rad(a), deg_to_rad(b), t))

var square := func(x: int) -> int: return x * x      # lambda (Callable)
square.call(4)                                       # → 16
var bound := damage.bind(10)                          # bound.call() → damage(10)
func variadic(...args: Array) -> void: pass          # variadic functions (Godot 4.5+)
```

`await` works in any function (it becomes a coroutine). Static variables: `static var count := 0`.

### 4. Classes, properties and inner classes

```gdscript
class_name Inventory
extends RefCounted                     # auto-freed when unreferenced

var items: Array[ItemData] = []
var gold := 0:
    set(value):
        gold = maxi(value, 0)
        changed.emit()
    get:
        return gold

signal changed

func _init(start_gold := 0) -> void:   # constructor: Inventory.new(50)
    gold = start_gold

class Slot:                            # inner class: Inventory.Slot.new()
    var item: ItemData
    var count := 0

func _to_string() -> String: return "Inventory(%d)" % gold
```

| Base | Memory |
|---|---|
| `Object` | manual: `free()` |
| `RefCounted` (and `Resource`) | freed when the last reference goes |
| `Node` | freed with `queue_free()` / `free()`; children freed with parents |

`is` checks types (`if body is Player:`); `as` casts and returns `null` on failure. `super()` / `super.method()` calls the parent. `@abstract` marks abstract classes and methods (Godot 4.5+).

### 5. Annotations

| Annotation | Effect |
|---|---|
| `@export var x: T` | Inspector property |
| `@export_range(0, 10, 0.5, "or_greater")` | numeric range |
| `@export_enum("A", "B")`, `@export_flags("Fire", "Ice")` | choices, bit flags |
| `@export_file("*.json")`, `@export_dir`, `@export_multiline`, `@export_color_no_alpha` | editor widgets |
| `@export_node_path("Node2D")`, `@export var target: Node2D` | node references |
| `@export_group("Name")`, `@export_subgroup`, `@export_category` | Inspector grouping |
| `@export_tool_button("Label")` | Inspector button (with `@tool`, 4.4+) |
| `@onready var n := $Child` | assigned just before `_ready` |
| `@tool` | script runs in the editor |
| `@icon("res://icon.svg")` | class icon |
| `@warning_ignore("unused_parameter")` | silence a warning |
| `@rpc("any_peer", "call_local", "reliable")` | multiplayer RPC |
| `@static_unload` | allow static variables to be freed |

### 6. Math

```gdscript
Vector2(3, 4).length()           # → 5
v.normalized()  v.dot(w)  v.cross(w)  v.angle()  v.angle_to(w)  v.rotated(PI / 2)
a.distance_to(b)  a.direction_to(b)  a.lerp(b, 0.1)  a.move_toward(b, step)  v.limit_length(100)
Vector2.UP  # (0, -1) in 2D     Vector3.FORWARD  # (0, 0, -1)
clamp(x, 0, 1)  clampf  clampi  lerp(a, b, t)  lerpf  inverse_lerp  remap(v, 0, 1, 10, 20)
move_toward(cur, target, delta)  snappedf(x, 0.5)  wrapf(x, 0, TAU)  sign(x)  absf  pow  sqrt
deg_to_rad(90)  rad_to_deg(PI)  PI  TAU  INF
randf()  randi_range(1, 6)  randf_range(-1, 1)  randomize()  # RandomNumberGenerator for seeded streams
look_at(target_position)         # Node2D/Node3D
global_position  to_local(p)  to_global(p)  transform.x  # 2D "right"/forward    -global_basis.z # 3D forward
```

Smooth, frame-rate-independent follow: `position = position.lerp(target, 1.0 - exp(-10.0 * delta))`.

## Part II — Nodes and gameplay

### 7. Node lifecycle and processing

| Callback | When |
|---|---|
| `_init()` | object constructed |
| `_enter_tree()` | added to the tree (parents before children) |
| `_ready()` | once, after children are ready (children first) |
| `_process(delta)` | every frame |
| `_physics_process(delta)` | every physics tick (`physics/common/physics_ticks_per_second`, default 60) |
| `_input`, `_unhandled_input`, `_shortcut_input`, `_unhandled_key_input` | input events |
| `_exit_tree()` | removed from the tree |
| `_notification(what)` | low-level notifications (`NOTIFICATION_PREDELETE`, `NOTIFICATION_WM_CLOSE_REQUEST`) |

```gdscript
set_process(false)  set_physics_process(false)  set_process_unhandled_input(false)
process_mode = Node.PROCESS_MODE_ALWAYS   # INHERIT, PAUSABLE, WHEN_PAUSED, ALWAYS, DISABLED
process_priority = -10                    # lower runs earlier
request_ready()                           # run _ready again next time it enters the tree
```

### 8. Scene tree and nodes

```gdscript
$Sprite2D  $"UI/Score Label"  %UniqueName  get_node("Path")  get_node_or_null("Path")
get_parent()  get_children()  get_child(0)  get_child_count()  find_child("Gun*", true, false)
owner                      # root of the scene this node was saved in
add_child(node)  add_sibling(node)  remove_child(node)  node.reparent(new_parent)
queue_free()  is_instance_valid(node)  is_inside_tree()  is_queued_for_deletion()
var e := preload("res://enemy.tscn").instantiate()   # PackedScene → Node
get_tree().current_scene  get_tree().root  get_tree().paused = true  get_tree().quit()
add_to_group("enemies")  is_in_group("enemies")
get_tree().get_nodes_in_group("enemies")  get_tree().call_group("enemies", "alert")
get_tree().get_first_node_in_group("player")
```

**Gotcha:** `add_child` during physics callbacks (like `body_entered`) can error for physics nodes; use `add_child.call_deferred(node)` or `set_deferred("monitoring", false)`.

### 9. Signals

```gdscript
signal health_changed(new_value: int)
health_changed.emit(hp)
health_changed.connect(_on_health_changed)
health_changed.connect(func(v): print(v), CONNECT_ONE_SHOT)   # also CONNECT_DEFERRED
health_changed.disconnect(_on_health_changed)
health_changed.is_connected(_on_health_changed)
button.pressed.connect(_on_pressed.bind(button_index))        # extra arguments
await health_changed                                          # wait for the next emission
```

Connections to a freed object are removed automatically. Editor connections show a green icon in the script gutter.

### 10. Input

```gdscript
Input.is_action_pressed("fire")  Input.is_action_just_pressed("jump")  Input.is_action_just_released("jump")
Input.get_axis("left", "right")  Input.get_vector("left", "right", "up", "down")   # dead zone, normalised
Input.get_action_strength("throttle")  Input.get_last_mouse_velocity()
Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # VISIBLE, HIDDEN, CONFINED
Input.start_joy_vibration(0, 0.5, 0.8, 0.2)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause"): toggle_pause()
    if event is InputEventMouseMotion: look(event.relative)
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom_in()
    get_viewport().set_input_as_handled()

InputMap.action_erase_events("jump"); InputMap.action_add_event("jump", new_event)   # rebinding
```

Order: `_input` → GUI → `_shortcut_input` → `_unhandled_key_input` → `_unhandled_input`.

### 11. Physics bodies and collision

| Node | Moved by |
|---|---|
| `StaticBody2D/3D` | nothing |
| `RigidBody2D/3D` | physics (`apply_impulse`, `apply_force`, `apply_torque`, `linear_velocity`) |
| `CharacterBody2D/3D` | code: set `velocity`, call `move_and_slide()` |
| `AnimatableBody2D/3D` | code/animation, pushes others |
| `Area2D/3D` | detection, gravity/damping overrides |

```gdscript
# CharacterBody
velocity += get_gravity() * delta
move_and_slide()                       # uses velocity; don't multiply by delta
is_on_floor()  is_on_wall()  is_on_ceiling()  get_floor_normal()  get_wall_normal()
for i in get_slide_collision_count(): var c := get_slide_collision(i); c.get_collider()
var col := move_and_collide(velocity * delta)   # stops at first hit; returns KinematicCollision

# Area signals
body_entered(body)  body_exited(body)  area_entered(area)  area_exited(area)
get_overlapping_bodies()  has_overlapping_bodies()   # updated on physics ticks

collision_layer = 1 << 1          # layer 2
set_collision_mask_value(3, true) # detect layer 3
```

3D physics uses **Jolt** by default in projects created with Godot 4.6+ (Project Settings › Physics › 3D › Physics Engine).

### 12. Physics queries

```gdscript
var space := get_world_2d().direct_space_state              # get_world_3d() in 3D
var q := PhysicsRayQueryParameters2D.create(from, to, collision_mask, [get_rid()])
var hit := space.intersect_ray(q)                            # {} if none
if hit: hit.position; hit.normal; hit.collider; hit.rid

var shape_q := PhysicsShapeQueryParameters2D.new()
shape_q.shape = CircleShape2D.new(); shape_q.shape.radius = 64
shape_q.transform = Transform2D(0, global_position)
var results := space.intersect_shape(shape_q, 16)           # max results

$RayCast2D.is_colliding()  $RayCast2D.get_collider()  $RayCast2D.force_raycast_update()
$ShapeCast2D.get_collision_count()
```

Query the space state only in `_physics_process` (it's locked otherwise in some cases).

### 13. Timers and await

```gdscript
await get_tree().create_timer(1.5).timeout                         # one-off delay
await get_tree().create_timer(0.1, true, false, true).timeout      # process_always, in_physics, ignore_time_scale
await get_tree().process_frame                                      # next frame
await get_tree().physics_frame

$Timer.start(2.0)  $Timer.stop()  $Timer.time_left  $Timer.one_shot = true  $Timer.timeout.connect(spawn)
Time.get_ticks_msec()  Time.get_unix_time_from_system()  Engine.time_scale = 0.5
```

**Gotcha:** after `await`, the node may have been freed; check `is_instance_valid(self)` or `is_inside_tree()` in long coroutines.

### 14. Resources

```gdscript
class_name EnemyStats extends Resource
@export var max_hp := 10
@export var speed := 100.0

var tex: Texture2D = load("res://art/hero.png")   # cached: same instance every load
var copy := stats.duplicate()                     # per-instance copy; duplicate(true) deep
ResourceSaver.save(res, "user://thing.tres")  ResourceLoader.exists(path)
ResourceLoader.load_threaded_request(path); ResourceLoader.load_threaded_get_status(path); ResourceLoader.load_threaded_get(path)
resource.changed.connect(_refresh)   # emit_changed() in setters
```

Tick **Local to Scene** on a resource to give each scene instance its own copy. **Gotcha:** never load `.tres`/`.res` from untrusted sources (they can contain scripts).

## Part III — Presentation

### 15. UI (Control)

```gdscript
$Label.text = "Score: %d" % score
$ProgressBar.value = hp;  $ProgressBar.max_value = max_hp
$Button.pressed.connect(_on_play);  $Button.disabled = true;  $Button.grab_focus()
$LineEdit.text_submitted.connect(_on_name)
$TextureRect.texture = icon
$RichTextLabel.text = "[b]Bold[/b] [color=red]red[/color]"   # bbcode_enabled = true
anchors_preset = Control.PRESET_FULL_RECT;  size_flags_horizontal = Control.SIZE_EXPAND_FILL
mouse_filter = Control.MOUSE_FILTER_IGNORE                    # let clicks pass through
```

Containers: `VBox`, `HBox`, `Grid`, `Margin`, `Center`, `Panel`, `Scroll`, `Flow`, `AspectRatio`, `TabContainer`. Put HUDs in a `CanvasLayer`. Stretch: Display › Window › Stretch Mode `canvas_items`, Aspect `expand`. Themes: assign a `Theme` to a root Control; type variations for alternate styles. Translations: `tr("KEY")` with CSV or PO files.

### 16. Animation and tweens

```gdscript
$AnimationPlayer.play("attack");  $AnimationPlayer.play_backwards("open");  $AnimationPlayer.queue("idle")
await $AnimationPlayer.animation_finished
$AnimatedSprite2D.play("run");  $AnimatedSprite2D.flip_h = true

var playback: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/playback")
playback.travel("Jump")
$AnimationTree.set("parameters/Move/blend_position", speed_ratio)

var t := create_tween()                         # bound to this node
t.tween_property(self, "position", target, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
t.parallel().tween_property(self, "modulate:a", 0.0, 0.3)   # sub-property with ":"
t.tween_interval(0.2);  t.tween_callback(queue_free);  t.set_loops(3);  t.kill()
await t.finished
```

### 17. Audio

```gdscript
$Sfx.stream = preload("res://sfx/hit.ogg");  $Sfx.pitch_scale = randf_range(0.9, 1.1);  $Sfx.play()
$Music.play(12.5)   # from 12.5 s
AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(0.5))
AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), true)
```

`AudioStreamPlayer` (non-positional), `AudioStreamPlayer2D/3D` (positional). Formats: Ogg Vorbis for music, WAV for short SFX. `AudioStreamRandomizer` for variations, `AudioStreamInteractive` for adaptive music. **Max Polyphony** on a player lets one node overlap plays.

### 18. Rendering, materials and shaders

| Feature | Notes |
|---|---|
| Renderers | Forward+ (desktop), Mobile, Compatibility (web/old hardware) |
| GI | SDFGI, VoxelGI, LightmapGI (baked), ReflectionProbe |
| `WorldEnvironment` | sky, ambient, fog, volumetric fog, glow, SSAO, SSR, tonemapping |
| Materials | `StandardMaterial3D`, `ShaderMaterial`, `CanvasItemMaterial`; visual shaders |
| Many objects | `MultiMeshInstance2D/3D`; occlusion culling (OccluderInstance3D); LOD and visibility ranges |

```glsl
shader_type canvas_item;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    COLOR = vec4(mix(tex.rgb, flash_color.rgb, flash), tex.a);
}
```

```gdscript
($Sprite2D.material as ShaderMaterial).set_shader_parameter("flash", 1.0)
```

Shader types: `canvas_item` (2D), `spatial` (3D), `particles`, `sky`, `fog`. **Gotcha:** materials are shared resources: set `resource_local_to_scene` or duplicate before changing parameters per instance, or use **instance uniforms** in 3D.

### 19. Cameras

```gdscript
$Camera2D.make_current()  $Camera2D.zoom = Vector2(2, 2)  $Camera2D.position_smoothing_enabled = true
$Camera2D.limit_left = 0;  $Camera2D.offset = shake_offset
$Camera3D.fov = 75;  $Camera3D.project_ray_origin(mouse_pos);  $Camera3D.project_ray_normal(mouse_pos)
$Camera3D.unproject_position(world_pos)   # world → screen
get_viewport().get_mouse_position()  get_global_mouse_position()   # 2D, in world space
```

`SpringArm3D` for third-person collision; `RemoteTransform2D/3D` to follow without parenting. Split-screen uses `SubViewport`s, each with its own camera.

## Part IV — Project and performance

### 20. Autoloads and scene changes

```gdscript
# Project Settings › Globals › Autoload: "GameState" → res://game_state.gd
GameState.coins += 1
get_tree().change_scene_to_file("res://levels/level_2.tscn")
get_tree().change_scene_to_packed(packed)
get_tree().reload_current_scene()
get_tree().scene_changed.connect(_on_scene_changed)    # Godot 4.5+
```

Autoloads are added under `/root` before the main scene, in the listed order, and persist across scene changes.

### 21. Files and saving

```gdscript
var f := FileAccess.open("user://save.json", FileAccess.WRITE)
f.store_string(JSON.stringify(data, "\t"))
f = FileAccess.open("user://save.json", FileAccess.READ)
var data = JSON.parse_string(f.get_as_text())   # null on error; numbers become float
FileAccess.file_exists(path)  DirAccess.make_dir_recursive_absolute("user://saves")  DirAccess.remove_absolute(path)

var cfg := ConfigFile.new()
cfg.set_value("audio", "music", 0.8);  cfg.save("user://settings.cfg")
cfg.load("user://settings.cfg");  cfg.get_value("audio", "music", 1.0)

f.store_var(data)  f.get_var()      # binary Variant; leave allow_objects false for untrusted data
```

`user://` is `%APPDATA%\Godot\app_userdata\<project>` on Windows, `~/Library/Application Support/Godot/app_userdata/<project>` on macOS, `~/.local/share/godot/app_userdata/<project>` on Linux (or a custom folder when `use_custom_user_dir` is set).

### 22. Threads and multiplayer

```gdscript
var tid := WorkerThreadPool.add_task(func(): heavy_compute(data))
WorkerThreadPool.wait_for_task_completion(tid)
var thread := Thread.new();  thread.start(_worker);  thread.wait_to_finish()
var mutex := Mutex.new();  mutex.lock();  mutex.unlock()
call_deferred("apply_result", result)    # back to the main thread at idle time
```

Scene tree access isn't thread-safe: change nodes on the main thread (or use `call_deferred`). High-level multiplayer: `ENetMultiplayerPeer` (`create_server(port)`, `create_client(ip, port)`), `multiplayer.multiplayer_peer = peer`, `@rpc` functions called with `foo.rpc()` / `foo.rpc_id(1)`, `MultiplayerSpawner` and `MultiplayerSynchronizer` nodes, `is_multiplayer_authority()`.

### 23. Editor tools and debugging

```gdscript
@tool
extends Node2D
func _process(_d): if Engine.is_editor_hint(): queue_redraw()
func _get_configuration_warnings() -> PackedStringArray:
    return ["Needs a CollisionShape2D child"] if get_child_count() == 0 else []

print_debug(x)  prints(a, b)  printerr("bad")  push_warning("hmm")  push_error("bad")
assert(hp >= 0, "negative hp")  breakpoint
print_stack()  get_stack()
```

Debug menu: Visible Collision Shapes, Visible Navigation, Visible Paths. Remote scene tree edits the running game. `EditorPlugin` adds docks, importers, inspector plugins and gizmos.

### 24. Profiling and performance

| Tool | Shows |
|---|---|
| Debugger › Profiler | time per function per frame |
| Debugger › Visual Profiler | CPU/GPU time per render step |
| Debugger › Monitors | FPS, process/physics time, memory, objects, orphan nodes, draw calls |
| Debugger › Network Profiler | RPC and sync bandwidth |
| `Performance.get_monitor(Performance.TIME_FPS)` | read monitors in code |

Wins: static typing; cache `$` lookups; `set_process(false)` when idle; `MultiMeshInstance` for crowds; `VisibleOnScreenEnabler2D/3D` to pause off-screen nodes; pool frequently spawned nodes; move hot loops to C# or GDExtension (C++, Rust); use `PackedFloat32Array` etc. for large numeric arrays.

### 25. Export, testing and C#

```text
godot --headless --export-release "Linux" build/game.x86_64
godot --headless --export-debug "Web" build/web/index.html
godot --headless --import                      # import assets in CI before exporting
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit    # GUT tests
```

Install export templates first (Editor › Manage Export Templates). Presets live in `export_presets.cfg`. Exclude test folders with export filters. Feature tags: `OS.has_feature("web")`, `OS.has_feature("debug")`.

| GDScript | C# (.NET build) |
|---|---|
| `extends Node2D` | `public partial class Foo : Node2D` |
| `func _ready():` / `_process(delta)` | `public override void _Ready()` / `_Process(double delta)` |
| `@export var speed := 5.0` | `[Export] public float Speed { get; set; } = 5f;` |
| `$Sprite2D` | `GetNode<Sprite2D>("Sprite2D")` |
| `signal hit(dmg: int)` / `hit.emit(3)` | `[Signal] public delegate void HitEventHandler(int dmg);` / `EmitSignal(SignalName.Hit, 3)` |
| `button.pressed.connect(f)` | `button.Pressed += F;` |
| `await get_tree().create_timer(1).timeout` | `await ToSignal(GetTree().CreateTimer(1), SceneTreeTimer.SignalName.Timeout);` |

C# projects can't currently export to the Web; GDExtension adds native code in C++ (godot-cpp), Rust (godot-rust) and other languages.

## References

- [Godot documentation](https://docs.godotengine.org/en/stable/) and [Class reference](https://docs.godotengine.org/en/stable/classes/index.html)
- [GDScript reference](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html) · [GDScript exports](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_exports.html) · [C# basics](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/c_sharp_basics.html)
- [Shading language](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shading_language.html) · [Performance](https://docs.godotengine.org/en/stable/tutorials/performance/index.html)
- [Exporting projects](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) and [command line tutorial](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)
- [Godot release notes](https://godotengine.org/releases/) for per-version changes
