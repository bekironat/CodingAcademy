# Godot from Zero — An Introduction

A first course in making games with the Godot Engine, for programmers who know at least one language (Python, C#, Swift or JavaScript experience all transfer). Twenty short lessons take you from installing the editor to an exported, tested game, using **GDScript**, Godot's built-in language, with notes on C# where it differs.

Targets **Godot 4.7** (stable). Everything here works in Godot 4.4 and later unless a lesson says otherwise; Godot 3 projects use different APIs and aren't covered.

## How to use this guide

Each lesson is meant for one sitting of 20–40 minutes, with the editor open:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Build the example in a scratch project. Type the code; don't paste. |
| **Try it** | Small exercises. Do them before you move on. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

When something goes wrong, read the **Debugger** panel's **Errors** tab and the **Output** panel. Godot reports the script, line and node path; double-click an error to jump to it.

> [!TIP]
> Keep the **Cheat Sheet** track open beside the editor. It has the GDScript syntax, node types and APIs from every lesson on one page.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Installing Godot and your first project](#lesson-01)
  - [02. The editor, nodes and scenes](#lesson-02)
  - [03. GDScript basics](#lesson-03)
  - [04. Your first script: moving a sprite](#lesson-04)
- [Part II — Core concepts](#part-ii-core-concepts)
  - [05. The scene tree and instancing](#lesson-05)
  - [06. Signals](#lesson-06)
  - [07. Input and the input map](#lesson-07)
  - [08. Physics bodies, collision and areas](#lesson-08)
- [Part III — Building a game](#part-iii-building-a-game)
  - [09. A platformer character](#lesson-09)
  - [10. Spawning, groups and object lifetime](#lesson-10)
  - [11. Resources and custom data](#lesson-11)
  - [12. User interface with Control nodes](#lesson-12)
- [Part IV — Game systems](#part-iv-game-systems)
  - [13. Animation: AnimationPlayer, AnimationTree and tweens](#lesson-13)
  - [14. Going 3D](#lesson-14)
  - [15. Navigation and simple AI](#lesson-15)
  - [16. Audio, particles and game feel](#lesson-16)
- [Part V — Shipping](#part-v-shipping)
  - [17. Autoloads, scene changes and saving](#lesson-17)
  - [18. Debugging and profiling](#lesson-18)
  - [19. Editor tools and automated tests](#lesson-19)
  - [20. Exporting and your final project](#lesson-20)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Installing Godot and your first project

**Goal:** install Godot, create a project and run it.

#### Installing

Godot is a single download from [godotengine.org](https://godotengine.org/download) (also on Steam and itch.io). There's no installer: unzip and run. Two builds exist:

| Build | Use it for |
|---|---|
| **Standard** | GDScript projects. Smallest download. |
| **.NET** | C# projects. Needs the .NET SDK (8 or later) installed. |

Godot is free and open source under the **MIT licence**: no royalties, no fees, and you own everything you make.

#### Your first project

1. Run Godot. The **Project Manager** opens. Click **Create**.
2. Name the project and choose an empty folder.
3. Pick a **renderer**:

| Renderer | Use for |
|---|---|
| **Forward+** | Desktop 3D with modern lighting (Vulkan, Direct3D 12, Metal). |
| **Mobile** | Mobile and simpler desktop 3D; fewer features, faster on weak GPUs. |
| **Compatibility** | Web exports, old hardware and most 2D games (OpenGL-based). |

You can switch later in Project Settings. Click **Create & Edit**.

A Godot project is a folder with a `project.godot` file. Paths inside the project start with `res://` (`res://player/player.tscn`). Files the game writes at runtime go to `user://`, a per-user data folder.

#### Files are text

Scenes (`.tscn`) and resources (`.tres`) are **text files**, so they diff and merge in Git. Add a `.gitignore` that excludes the `.godot/` folder: it's an import cache Godot rebuilds.

```text
# .gitignore
.godot/
```

Commit `export_presets.cfg` (lesson 20) so the whole team shares export settings; signing passwords are stored separately inside `.godot/`.

#### Try it

1. Create a project with the Compatibility renderer and look at the folder on disk.
2. Open `project.godot` in a text editor and find the project name.
3. Initialise a Git repository and commit with the `.gitignore` above.

#### Recap

- Godot is a small, free, MIT-licensed download; use the .NET build only for C#.
- A project is a folder with `project.godot`; `res://` is the project, `user://` is save data.
- Choose a renderer per project: Forward+, Mobile or Compatibility.
- Scenes and resources are text files that work well with Git.
- Ignore the `.godot/` cache folder.

<a id="lesson-02"></a>
### Lesson 02 — The editor, nodes and scenes

**Goal:** understand nodes and scenes, the two ideas everything in Godot builds on.

#### The main panels

| Panel | What it shows |
|---|---|
| **Scene dock** | The tree of nodes in the open scene. |
| **FileSystem dock** | Files under `res://`. |
| **Inspector** | Properties of the selected node or resource. |
| **Node dock** | The selected node's signals and groups. |
| **Viewport** | 2D, 3D, Script and AssetLib workspaces (tabs at the top). |
| **Bottom panel** | Output, Debugger, Audio, Animation and more. |

Press **F5** to run the project, **F6** to run the current scene, **F8** to stop.

#### Nodes

A **node** is the smallest building block: something with a name, a type and properties. Godot ships hundreds of node types: `Sprite2D` draws a texture, `Camera2D` follows something, `AudioStreamPlayer` plays sound, `Timer` counts down, `CollisionShape2D` gives a shape to a physics body. Each type extends another: `Sprite2D` extends `Node2D` (which has a 2D position, rotation and scale), which extends `CanvasItem`, which extends `Node`.

#### Scenes

A **scene** is a tree of nodes saved as a file. A scene has exactly one **root node**. A player might be:

```text
Player (CharacterBody2D)        ← root
├── Sprite2D                    the picture
├── CollisionShape2D            the physics shape
├── Camera2D                    follows the player
└── AudioStreamPlayer2D         footsteps
```

Scenes are the unit of reuse: a level scene contains **instances** of the player scene, enemy scenes and coin scenes. There's no separate "prefab" concept: every scene can be instanced inside another (lesson 05).

#### Coordinates

In 2D, units are **pixels**, the origin is the top-left, **X goes right and Y goes down**. In 3D, units are metres, Y is up, and the camera looks down **−Z** ("forward" is `-basis.z`).

#### Try it

1. Create a new 2D scene with a `Node2D` root named `Main` and save it as `main.tscn`.
2. Add a `Sprite2D` and drag `icon.svg` from the FileSystem dock into its **Texture** property.
3. Set `main.tscn` as the main scene (Project › Project Settings › Application › Run) and press F5.

#### Recap

- Nodes are typed building blocks; scenes are trees of nodes saved as files.
- Every scene has one root, and any scene can be instanced in another.
- The Inspector edits properties; the Node dock shows signals and groups.
- 2D uses pixels with Y down; 3D uses metres with Y up and −Z forward.
- F5 runs the project, F6 the current scene.

<a id="lesson-03"></a>
### Lesson 03 — GDScript basics

**Goal:** read and write GDScript.

#### The language

GDScript is a Python-like language built for Godot: indentation defines blocks, it's tightly integrated with the editor, and it has optional static typing. A script **extends** a node type and adds behaviour to the node it's attached to.

```gdscript
extends Node2D

# Variables: dynamic or typed. ":=" infers the type.
var lives = 3
var speed: float = 200.0
var player_name := "Ada"          # inferred as String
const MAX_LIVES := 5

enum State { IDLE, RUN, JUMP }
var state := State.IDLE

func _ready() -> void:            # called when the node enters the scene tree
    print("Hello, ", player_name)
    print(add(2, 3))

func add(a: int, b: int) -> int:
    return a + b
```

#### Types and collections

```gdscript
var n: int = 42
var f: float = 3.5
var ok: bool = true
var s: String = "text %d" % n         # format with %
var v := Vector2(10, 20)              # 2D vector; Vector3 for 3D
var c := Color(1, 0, 0)               # red

var items: Array[String] = ["sword", "shield"]   # typed array
items.append("potion")
for item in items:
    print(item)

var stats: Dictionary = {"hp": 10, "mp": 4}
stats["hp"] -= 1
for key in stats:
    print(key, " = ", stats[key])

var typed: Dictionary[String, int] = {"gold": 5}  # typed dictionaries (Godot 4.4+)
```

#### Control flow

```gdscript
if lives <= 0:
    print("Game over")
elif lives == 1:
    print("Last life!")
else:
    pass                                  # do nothing

for i in range(3):                        # 0, 1, 2
    print(i)

while lives > 0:
    lives -= 1

match state:
    State.IDLE:
        print("idle")
    State.RUN, State.JUMP:
        print("moving")
    _:
        print("unknown")
```

#### Static typing

Typed code is checked as you type, gives better autocompletion and runs faster. Turn on **Project Settings › Debug › GDScript › Untyped Declaration** as a warning to nudge yourself to type everything. This course uses types throughout.

> [!NOTE]
> **C# in Godot.** With the .NET build, the same script is a `partial class` deriving from the node type: `public partial class Player : CharacterBody2D`, with `_Ready()` and `_Process(double delta)` overrides, `[Export]` instead of `@export` and `GetNode<Sprite2D>("Sprite2D")` instead of `$Sprite2D`. The engine APIs are the same, in PascalCase. C# projects can't export to the web in Godot 4.

#### Try it

1. Attach a script to `Main`, write a function that returns the largest value in an `Array[int]`, and print the result in `_ready`.
2. Use `match` to print a different message for each value of a `State` enum.
3. Turn on the untyped-declaration warning and fix every warning in your script.

#### Recap

- GDScript is indentation-based and Python-like, with optional static types.
- `var`, `const`, `enum`, `func`; `:=` infers types.
- `Array[T]`, `Dictionary`, vectors and colours are built in.
- `match` replaces switch; `pass` is an empty block.
- C# is available with the .NET build, using the same APIs.

<a id="lesson-04"></a>
### Lesson 04 — Your first script: moving a sprite

**Goal:** use the frame callbacks, exported properties and node references.

#### Frame callbacks

```gdscript
extends Sprite2D

@export var speed := 300.0                # editable in the Inspector
@export var spin_degrees_per_second := 90.0

func _ready() -> void:
    position = get_viewport_rect().size / 2    # start in the centre

func _process(delta: float) -> void:            # every frame
    var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    position += direction * speed * delta
    rotation_degrees += spin_degrees_per_second * delta
```

| Callback | When it runs |
|---|---|
| `_init()` | the object is created (constructor) |
| `_enter_tree()` | the node is added to the scene tree |
| `_ready()` | once, after the node **and all its children** entered the tree |
| `_process(delta)` | every rendered frame; `delta` is seconds since the last frame |
| `_physics_process(delta)` | every physics tick (60 per second by default) |
| `_exit_tree()` | the node is removed from the tree |

Multiplying by `delta` makes movement frame-rate independent: 300 pixels **per second**, whether the game runs at 30 or 144 fps.

#### Exported properties

`@export` shows a variable in the Inspector so you can tune it per instance without editing code. Variants exist for ranges and choices:

```gdscript
@export_range(0, 1000, 10) var max_speed := 400.0
@export var texture: Texture2D
@export_enum("Easy", "Normal", "Hard") var difficulty := 1
@export_group("Combat")
@export var damage := 10
```

#### Getting other nodes

```gdscript
@onready var label: Label = $HUD/ScoreLabel      # path relative to this node
@onready var timer: Timer = %RespawnTimer        # a "unique name" node in this scene
```

`$Path` is shorthand for `get_node("Path")`. `@onready` delays the assignment until `_ready`, when children exist. Mark a node with **Access as Unique Name** (right-click in the Scene dock) to use `%Name`, which keeps working when you move the node within the scene.

#### Try it

1. Attach the script above to a `Sprite2D` and move it with the arrow keys.
2. Clamp the position to the screen with `position = position.clamp(Vector2.ZERO, get_viewport_rect().size)`.
3. Add a `Label` child, reference it with `@onready`, and show the sprite's position in it each frame.

#### Recap

- `_ready` runs once when the node and its children are in the tree; `_process` runs every frame.
- Multiply by `delta` for frame-rate-independent motion.
- `@export` exposes properties to the Inspector; `@export_range`, `@export_enum` and groups refine it.
- `$Path` and `%UniqueName` get nodes; `@onready` assigns them when the scene is ready.
- Use `_physics_process` for physics, `_process` for everything else.

## Part II — Core concepts

<a id="lesson-05"></a>
### Lesson 05 — The scene tree and instancing

**Goal:** compose games from scenes and understand the scene tree at runtime.

#### Instancing

Build each thing as its own scene (`coin.tscn`, `enemy.tscn`, `player.tscn`) and **instance** it into levels: drag the `.tscn` from the FileSystem dock into the viewport, or click the chain-link button in the Scene dock. Each instance can override exported properties; changes to the original scene update every instance.

**Inherited scenes** (Scene › New Inherited Scene) extend a base scene: `goblin.tscn` inherits `enemy.tscn` and changes its sprite and stats.

#### The scene tree at runtime

When the game runs, the **SceneTree** holds a root `Window` (the viewport), your main scene under it, and any autoloads (lesson 17):

```text
root (Window)
├── GameState (autoload)
└── Main
    ├── Level
    │   ├── Player
    │   ├── Coin
    │   └── Coin2
    └── HUD
```

Processing order: `_process` runs on nodes in **tree order** (parents before children, top to bottom), and `_ready` runs **children first**, so when a parent's `_ready` runs, its children are already ready. Change ordering with `process_priority` when you must.

```gdscript
func _ready() -> void:
    print(get_tree().current_scene.name)   # the main scene's root
    print(get_parent().name)
    for child in get_children():
        print(child.name)
    print(get_path())                      # e.g. /root/Main/Level/Player
```

#### Composition with child nodes

Prefer adding behaviour as child nodes over deep inheritance: a `Health` node, a `Hitbox` area and a `Hurtbox` area can be dropped into any character scene. A small script on each child keeps each job separate.

#### Try it

1. Make `coin.tscn` (an `Area2D` root with a `Sprite2D` and `CollisionShape2D`) and instance five coins in `main.tscn`.
2. Create an inherited scene `big_coin.tscn` with a larger sprite.
3. Print the full tree once with `get_tree().root.print_tree_pretty()`.

#### Recap

- Make every reusable thing a scene, then instance it.
- Inherited scenes extend a base scene.
- At runtime, all nodes live in the SceneTree under the root viewport.
- `_ready` runs children first; `_process` runs in tree order.
- Compose behaviour from small child nodes.

<a id="lesson-06"></a>
### Lesson 06 — Signals

**Goal:** let nodes communicate without depending on each other.

#### What signals are

A **signal** is an event a node emits; other nodes **connect** functions to it. The emitter doesn't know who's listening. Built-in nodes have many signals: `Button.pressed`, `Timer.timeout`, `Area2D.body_entered`, `AnimationPlayer.animation_finished`.

#### Connecting in the editor

Select a node, open the **Node dock › Signals**, double-click a signal and pick the receiving node. Godot creates a method like `_on_button_pressed` and shows a green connection icon beside it in the script.

#### Connecting and emitting in code

```gdscript
# health.gd
class_name Health
extends Node

signal health_changed(current: int, maximum: int)
signal died

@export var max_health := 100
@onready var current := max_health    # @onready: read after the Inspector value is applied

func take_damage(amount: int) -> void:
    if current <= 0:
        return
    current = maxi(current - amount, 0)
    health_changed.emit(current, max_health)
    if current == 0:
        died.emit()
```

```gdscript
# hud.gd
extends Control

@onready var bar: ProgressBar = %HealthBar

func watch(health: Health) -> void:
    health.health_changed.connect(_on_health_changed)
    health.died.connect(func(): bar.modulate = Color.RED)   # a lambda

func _on_health_changed(current: int, maximum: int) -> void:
    bar.max_value = maximum
    bar.value = current
```

`class_name Health` registers a global type, so other scripts can write `health: Health` and the node appears in the **Add Node** dialog.

#### Awaiting signals

`await` pauses a function until a signal fires:

```gdscript
func flash() -> void:
    visible = false
    await get_tree().create_timer(0.2).timeout
    visible = true
```

#### The rule of thumb

**Call down, signal up**: parents call methods on their children directly; children emit signals that parents (or anyone) listen to. A child shouldn't reach up the tree with `get_parent().get_parent()`.

#### Try it

1. Add a `Health` node to a scene and connect `died` to a function that calls `queue_free()` on the owner.
2. Make a `Button` that calls `take_damage(10)` and a `ProgressBar` that follows `health_changed`.
3. Write a function that awaits a `Timer`'s `timeout` three times and prints a countdown.

#### Recap

- Signals are events: declare with `signal`, fire with `.emit()`, listen with `.connect()`.
- Connect in the Node dock or in code; lambdas work as handlers.
- `class_name` makes a script a global, typed class.
- `await signal` pauses a function until the signal fires.
- Call down, signal up.

<a id="lesson-07"></a>
### Lesson 07 — Input and the input map

**Goal:** read keyboard, mouse and gamepad input through named actions.

#### The input map

**Project Settings › Input Map** defines **actions** (`move_left`, `jump`, `fire`) and binds keys, mouse buttons and gamepad buttons or axes to them. Code asks about actions, not keys, so players can rebind and gamepads just work.

#### Polling

```gdscript
func _physics_process(delta: float) -> void:
    var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")  # Vector2, length ≤ 1
    var horizontal := Input.get_axis("move_left", "move_right")                          # −1..1

    if Input.is_action_just_pressed("jump"):    # this frame only
        jump()
    if Input.is_action_pressed("fire"):         # held
        fire()
```

`get_vector` applies a dead zone and normalises diagonals so you don't move faster diagonally.

#### Input events

For one-off actions, menus and mouse handling, react to **events**:

```gdscript
func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("pause"):
        get_tree().paused = not get_tree().paused
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        print("Clicked at ", event.position)
    elif event is InputEventMouseMotion:
        look(event.relative)
```

Events travel: `_input` first, then the GUI (Control nodes), then `_shortcut_input`, `_unhandled_key_input` and `_unhandled_input`. Use `_unhandled_input` for gameplay so clicks on UI buttons don't also shoot.

#### Try it

1. Add `move_left/right/up/down`, `jump` and `pause` actions, bound to both keyboard and gamepad.
2. Move a sprite with `Input.get_vector` and test with a gamepad.
3. Toggle pause with `_unhandled_input`, and set a pause menu's **Process Mode** to **When Paused** so it still works.

#### Recap

- Define actions in the Input Map; bind several devices to each.
- Poll with `get_vector`, `get_axis`, `is_action_pressed` and `is_action_just_pressed`.
- Handle discrete events in `_unhandled_input`.
- UI consumes input before `_unhandled_input` sees it.
- `get_tree().paused` pauses nodes according to their process mode.

<a id="lesson-08"></a>
### Lesson 08 — Physics bodies, collision and areas

**Goal:** choose the right physics node and detect collisions.

#### The physics nodes

| Node | Moved by | Use for |
|---|---|---|
| `StaticBody2D` | nothing (or code, rarely) | walls, floors |
| `RigidBody2D` | the physics engine (forces, gravity) | crates, balls, debris |
| `CharacterBody2D` | your code (`move_and_slide`) | players, enemies |
| `AnimatableBody2D` | code or animation, pushes others | moving platforms |
| `Area2D` | — (detects overlaps, no collision response) | pickups, triggers, hitboxes |

Each needs at least one `CollisionShape2D` or `CollisionPolygon2D` child. The 3D versions end in `3D`. 3D physics uses **Jolt Physics** by default in projects created with Godot 4.6 and later; 2D uses Godot's own physics engine.

#### Layers and masks

Every body has a **collision layer** (what it *is*) and a **collision mask** (what it *detects*). Name layers in **Project Settings › Layer Names › 2D Physics**: 1 World, 2 Player, 3 Enemies, 4 Pickups. A coin on layer 4 with mask 2 detects only the player.

#### Areas

```gdscript
# coin.gd
extends Area2D

signal collected

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player"):
        collected.emit()
        queue_free()
```

#### Rigid bodies

```gdscript
extends RigidBody2D

func kick(direction: Vector2) -> void:
    apply_central_impulse(direction * 400.0)   # instant push; apply_central_force for continuous
```

Don't set a `RigidBody2D`'s `position` every frame: the physics engine owns it. Use impulses and forces, or `_integrate_forces` for direct control.

#### Raycasts

```gdscript
func _physics_process(_delta: float) -> void:
    var space := get_world_2d().direct_space_state
    var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 100))
    query.exclude = [get_rid()]
    var hit := space.intersect_ray(query)
    if hit:
        print("Ground at ", hit.position, " on ", hit.collider.name)
```

A `RayCast2D` node does the same declaratively: check `is_colliding()` and `get_collider()`.

#### Try it

1. Build a room from `StaticBody2D` walls and drop ten `RigidBody2D` balls into it.
2. Make a coin `Area2D` that only detects the player layer.
3. Add a `RayCast2D` pointing down from a character and print when it's over ground.

#### Recap

- Static for walls, Rigid for simulated objects, Character for code-driven movers, Area for detection.
- Every body needs collision shape children.
- Layers say what a body is; masks say what it detects.
- Move rigid bodies with forces and impulses, not by setting position.
- Raycast with `intersect_ray` or a `RayCast2D` node.

## Part III — Building a game

<a id="lesson-09"></a>
### Lesson 09 — A platformer character

**Goal:** build a responsive 2D platformer character with `CharacterBody2D`.

#### The scene

```text
Player (CharacterBody2D)     group "player", script player.gd
├── AnimatedSprite2D         idle / run / jump animations
├── CollisionShape2D         CapsuleShape2D
└── Camera2D                 position smoothing on
```

#### The script

```gdscript
# player.gd
extends CharacterBody2D

@export var speed := 220.0
@export var acceleration := 1800.0
@export var friction := 2200.0
@export var jump_velocity := -420.0       # negative: up in 2D
@export var coyote_time := 0.1
@export var jump_buffer := 0.12

var _coyote := 0.0
var _buffer := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(delta: float) -> void:
    # Gravity from Project Settings (or an Area2D gravity override).
    if not is_on_floor():
        velocity += get_gravity() * delta

    # Coyote time: allow jumping shortly after leaving a ledge.
    _coyote = coyote_time if is_on_floor() else _coyote - delta
    # Jump buffering: remember a jump press shortly before landing.
    _buffer = jump_buffer if Input.is_action_just_pressed("jump") else _buffer - delta

    if _buffer > 0.0 and _coyote > 0.0:
        velocity.y = jump_velocity
        _buffer = 0.0
        _coyote = 0.0
    if Input.is_action_just_released("jump") and velocity.y < 0.0:
        velocity.y *= 0.5                   # variable jump height

    var input := Input.get_axis("move_left", "move_right")
    if input != 0.0:
        velocity.x = move_toward(velocity.x, input * speed, acceleration * delta)
        sprite.flip_h = input < 0.0
    else:
        velocity.x = move_toward(velocity.x, 0.0, friction * delta)

    move_and_slide()
    _animate()

func _animate() -> void:
    if not is_on_floor():
        sprite.play("jump")
    elif absf(velocity.x) > 10.0:
        sprite.play("run")
    else:
        sprite.play("idle")
```

#### How `move_and_slide` works

`move_and_slide()` moves the body by `velocity * delta` (you don't multiply by `delta` yourself), slides along surfaces it hits, updates `velocity` after collisions, and sets `is_on_floor()`, `is_on_wall()` and `is_on_ceiling()`. The `up_direction` property (default `Vector2.UP`) and `floor_max_angle` decide what counts as floor. `get_slide_collision(i)` lists what it hit.

#### Try it

1. Build a tile-based level with a `TileMapLayer` (add a physics layer to its TileSet so tiles collide) and run the character through it.
2. Tune `coyote_time` and `jump_buffer` to zero and back: feel the difference.
3. Add a one-way platform: a `StaticBody2D` whose `CollisionShape2D` has **One Way Collision** enabled.

#### Recap

- `CharacterBody2D` + `move_and_slide()` is the standard controller; you own `velocity`.
- Apply `get_gravity()` when not on the floor.
- Use `move_toward` for acceleration and friction.
- Coyote time, jump buffering and variable jump height make platforming feel fair.
- `TileMapLayer` builds levels from tiles with collision.

<a id="lesson-10"></a>
### Lesson 10 — Spawning, groups and object lifetime

**Goal:** create and destroy nodes at runtime and find them efficiently.

#### Spawning scenes

```gdscript
const BULLET := preload("res://bullet/bullet.tscn")   # loaded when the script loads

func fire() -> void:
    var bullet: Area2D = BULLET.instantiate()
    bullet.global_position = %Muzzle.global_position
    bullet.rotation = rotation
    get_tree().current_scene.add_child(bullet)          # not a child of the gun: it shouldn't move with it
```

`preload` loads at compile time (path must be a constant); `load("res://...")` loads at runtime; `ResourceLoader.load_threaded_request` loads in the background.

#### Freeing nodes

```gdscript
queue_free()          # delete at the end of the frame: always safe
remove_child(node)    # detach but keep in memory (you must free or re-add it)
is_instance_valid(node)   # false after the node was freed
```

Nodes are freed **explicitly**, not garbage collected: a node removed from the tree and never freed is a memory leak ("orphan node"). Freeing a node frees all its children.

#### A self-destroying bullet

```gdscript
# bullet.gd
extends Area2D

@export var speed := 900.0
@export var lifetime := 2.0

func _ready() -> void:
    body_entered.connect(_on_hit)
    get_tree().create_timer(lifetime).timeout.connect(queue_free)

func _physics_process(delta: float) -> void:
    position += transform.x * speed * delta              # transform.x is "forward" in 2D

func _on_hit(body: Node2D) -> void:
    if body.has_method("take_damage"):
        body.take_damage(1)
    queue_free()
```

`VisibleOnScreenNotifier2D` with its `screen_exited` signal is another way to free bullets that leave the screen.

#### Groups

**Groups** tag nodes (Node dock › Groups, or in code):

```gdscript
add_to_group("enemies")
for enemy in get_tree().get_nodes_in_group("enemies"):
    enemy.alert()
get_tree().call_group("enemies", "alert")
if body.is_in_group("player"): pass
```

#### Try it

1. Make the player fire bullets with a cooldown using a `Timer` node with **One Shot** on.
2. Put enemies in an `enemies` group and add a "smart bomb" key that damages every enemy.
3. Open **Debugger › Monitors**, watch **Object › Orphan Nodes**, and confirm bullets don't leak.

#### Recap

- `preload` + `instantiate()` + `add_child()` spawns a scene.
- `queue_free()` deletes safely at the end of the frame; check `is_instance_valid` before reusing a reference.
- Nodes aren't garbage collected; removed-but-unfreed nodes leak.
- Spawn projectiles into the level, not under the shooter.
- Groups tag nodes so you can find or call them all at once.

<a id="lesson-11"></a>
### Lesson 11 — Resources and custom data

**Goal:** store game data in reusable resource files.

#### What a resource is

A **Resource** is a data object that can be saved as a file (`.tres` text or `.res` binary): textures, audio, materials, fonts and scenes are all resources. Resources are **reference counted** and **shared**: two sprites using `icon.svg` share one texture in memory.

#### Custom resources

```gdscript
# item_data.gd
class_name ItemData
extends Resource

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var max_stack := 1
@export var value := 0
```

Right-click in the FileSystem dock › **Create New › Resource**, choose `ItemData` and fill in the Inspector: `sword.tres`, `potion.tres`. Designers create items without touching code.

```gdscript
# chest.gd
extends Area2D

@export var contents: Array[ItemData] = []

func open() -> void:
    for item in contents:
        print("Found ", item.display_name, " worth ", item.value)
```

#### Shared by default

Because resources are shared, changing one at runtime changes it **everywhere**:

```gdscript
@export var stats: EnemyStats

func _ready() -> void:
    stats = stats.duplicate()     # own copy before modifying (or tick "Local to Scene" in the Inspector)
    stats.health -= 1
```

#### Try it

1. Create an `ItemData` resource type and three items.
2. Give a chest an `Array[ItemData]` and print its contents when opened.
3. Create `EnemyStats`, share it between two enemies, damage one, and watch both change; then fix it with `duplicate()`.

#### Recap

- Resources are saveable, shared, reference-counted data objects.
- `class_name X extends Resource` plus `@export` fields makes a designer-friendly data type.
- Create instances as `.tres` files in the FileSystem dock.
- Duplicate a resource (or mark it Local to Scene) before changing it per instance.
- Prefer resources over hard-coded dictionaries for game data.

<a id="lesson-12"></a>
### Lesson 12 — User interface with Control nodes

**Goal:** build menus and a HUD that scale to any screen.

#### Control nodes

UI is built from `Control` nodes: `Label`, `Button`, `TextureRect`, `ProgressBar`, `LineEdit`, `Panel` and more. **Containers** arrange their children automatically:

| Container | Arranges children |
|---|---|
| `VBoxContainer` / `HBoxContainer` | in a column / row |
| `GridContainer` | in a grid of N columns |
| `MarginContainer` | with padding |
| `CenterContainer` | centred |
| `PanelContainer` | on a styled background |
| `ScrollContainer` | scrollable |

Outside containers, position controls with **anchors** (Layout menu › presets such as *Full Rect* or *Top Right*).

#### A HUD

```text
HUD (CanvasLayer)              ← draws above the game, ignores the camera
└── MarginContainer (Full Rect)
    └── HBoxContainer
        ├── TextureRect (heart icon)
        ├── ProgressBar %HealthBar
        └── Label %ScoreLabel
```

```gdscript
# hud.gd
extends CanvasLayer

func set_score(score: int) -> void:
    %ScoreLabel.text = "Score: %d" % score
```

#### A main menu

```gdscript
# main_menu.gd
extends Control

func _ready() -> void:
    %PlayButton.pressed.connect(func(): get_tree().change_scene_to_file("res://levels/level_1.tscn"))
    %QuitButton.pressed.connect(get_tree().quit)
    %PlayButton.grab_focus()              # keyboard and gamepad navigation start here
```

#### Themes and scaling

A **Theme** resource styles every control below the node it's assigned to (fonts, colours, styleboxes). For resolution independence, set **Project Settings › Display › Window › Stretch › Mode** to `canvas_items` and **Aspect** to `expand`, and design at a base size such as 1920×1080.

#### Try it

1. Build the HUD above and update it from the player's signals.
2. Build a main menu with Play, Options and Quit, fully usable with a gamepad.
3. Create a Theme with a custom font and button style and apply it to the menu's root.

#### Recap

- Controls are UI nodes; containers lay them out.
- Put HUDs in a `CanvasLayer` so they don't move with the camera.
- Connect button signals; `grab_focus()` enables keyboard and gamepad navigation.
- Themes style whole UI trees.
- Use the `canvas_items` stretch mode for resolution independence.

## Part IV — Game systems

<a id="lesson-13"></a>
### Lesson 13 — Animation: AnimationPlayer, AnimationTree and tweens

**Goal:** animate anything, blend animations, and add procedural motion.

#### AnimationPlayer

`AnimationPlayer` can animate **any property** of any node: position, colour, a shader parameter, even call methods. Create an animation in the **Animation** panel, then press the key icon beside properties in the Inspector to add keyframes.

```gdscript
@onready var anim: AnimationPlayer = $AnimationPlayer

func open_door() -> void:
    anim.play("open")
    await anim.animation_finished
    print("Door open")
```

**Call Method** tracks call functions at a given time (spawn a hitbox on the swing frame), and **Audio** tracks play sounds.

#### AnimationTree

For characters, an `AnimationTree` blends the animations of an `AnimationPlayer` with a state machine or blend spaces:

```gdscript
@onready var tree: AnimationTree = $AnimationTree
@onready var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")

func _physics_process(_delta: float) -> void:
    tree.set("parameters/Locomotion/blend_position", velocity.length() / max_speed)
    if Input.is_action_just_pressed("attack"):
        playback.travel("Attack")
```

#### Tweens

A **Tween** animates properties from code, ideal for UI and quick effects:

```gdscript
func pop() -> void:
    var tween := create_tween()
    tween.tween_property(self, "scale", Vector2(1.3, 1.3), 0.08).set_trans(Tween.TRANS_BACK)
    tween.tween_property(self, "scale", Vector2.ONE, 0.12)
    tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.12)
    tween.tween_callback(queue_free).set_delay(0.5)
```

Tweens created with `create_tween()` are bound to the node and stop when it's freed. Steps run in sequence unless you call `parallel()`.

#### Try it

1. Animate a door with an `AnimationPlayer` and open it from code.
2. Build an `AnimationTree` state machine with Idle, Run and Jump and drive it from the platformer.
3. Make collected coins pop and fade out with a tween.

#### Recap

- `AnimationPlayer` keyframes any property and can call methods or play audio.
- `AnimationTree` blends animations with state machines and blend spaces.
- `travel()` moves through a state machine along its transitions.
- Tweens animate properties from code; they run in sequence unless parallel.
- `await anim.animation_finished` waits for an animation to end.

<a id="lesson-14"></a>
### Lesson 14 — Going 3D

**Goal:** build a third-person 3D character and understand 3D nodes.

#### 3D basics

| 2D | 3D | Notes |
|---|---|---|
| `Node2D` | `Node3D` | has a `transform` (`basis` + `origin`) |
| `Sprite2D` | `MeshInstance3D` | draws a mesh with materials |
| `Camera2D` | `Camera3D` | one current camera per viewport |
| — | `DirectionalLight3D`, `OmniLight3D`, `SpotLight3D` | lights |
| — | `WorldEnvironment` | sky, ambient light, fog, glow, tonemapping |

Import models as **glTF** (`.glb`/`.gltf`), Godot's preferred format; `.blend` files import directly if Blender is installed. Double-click an imported model to set import options (scale, collision generation, animations).

#### A third-person controller

```gdscript
# player_3d.gd
extends CharacterBody3D

@export var speed := 6.0
@export var jump_velocity := 5.0
@export var mouse_sensitivity := 0.003

@onready var pivot: Node3D = $CameraPivot          # child with a SpringArm3D and Camera3D

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion:
        rotate_y(-event.relative.x * mouse_sensitivity)
        pivot.rotate_x(-event.relative.y * mouse_sensitivity)
        pivot.rotation.x = clampf(pivot.rotation.x, -1.2, 0.6)

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity += get_gravity() * delta
    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = jump_velocity

    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
    velocity.x = direction.x * speed
    velocity.z = direction.z * speed
    move_and_slide()
```

A `SpringArm3D` between the pivot and camera pulls the camera in when walls get in the way.

#### Lighting and environment

Add a `WorldEnvironment` with a sky, a `DirectionalLight3D` with shadows, and try **SDFGI** or **VoxelGI** for global illumination on Forward+ (**LightmapGI** bakes lighting for static scenes and works on all renderers). Use `ReflectionProbe` for local reflections.

#### Try it

1. Import a glTF character, add it under the `CharacterBody3D` and drive it with the controller above.
2. Build a test level with `CSGBox3D` nodes (Constructive Solid Geometry, for prototyping) and enable **Use Collision** on them.
3. Compare the scene with SDFGI on and off.

#### Recap

- 3D mirrors 2D: `Node3D`, `MeshInstance3D`, `Camera3D`, `CharacterBody3D`.
- Use glTF for models; configure import options per file.
- Transform input by `transform.basis` to move relative to the character.
- `SpringArm3D` keeps a third-person camera out of walls.
- `WorldEnvironment` and GI options (SDFGI, VoxelGI, LightmapGI) control lighting.

<a id="lesson-15"></a>
### Lesson 15 — Navigation and simple AI

**Goal:** make enemies find paths and choose behaviours.

#### Navigation meshes

1. Add a `NavigationRegion2D` (or `3D`) to the level and give it a **NavigationPolygon** (or **NavigationMesh**).
2. Bake it from the level's collision (the **Bake** button in the toolbar).
3. Give each agent a `NavigationAgent2D`/`3D` child.

```gdscript
# chaser.gd
extends CharacterBody2D

@export var speed := 140.0
@export var target: Node2D

@onready var agent: NavigationAgent2D = $NavigationAgent2D

func _ready() -> void:
    agent.velocity_computed.connect(_on_velocity_computed)   # for avoidance
    _repath()

func _repath() -> void:
    while is_inside_tree():
        if target:
            agent.target_position = target.global_position
        await get_tree().create_timer(0.25).timeout          # re-path 4 times a second, not every frame

func _physics_process(_delta: float) -> void:
    if agent.is_navigation_finished():
        return
    var next := agent.get_next_path_position()
    var desired := global_position.direction_to(next) * speed
    if agent.avoidance_enabled:
        agent.velocity = desired           # avoidance answers through velocity_computed
    else:
        _on_velocity_computed(desired)

func _on_velocity_computed(safe_velocity: Vector2) -> void:
    velocity = safe_velocity
    move_and_slide()
```

#### A small state machine

```gdscript
enum State { PATROL, CHASE, ATTACK }
var state := State.PATROL

func _update_state() -> void:
    var distance := global_position.distance_to(target.global_position)
    match state:
        State.PATROL:
            if distance < 300.0: state = State.CHASE
        State.CHASE:
            if distance < 40.0: state = State.ATTACK
            elif distance > 450.0: state = State.PATROL
        State.ATTACK:
            if distance > 60.0: state = State.CHASE
```

The gap between 300 (start chasing) and 450 (give up) is **hysteresis**: it stops the enemy flickering between states at the boundary.

#### Try it

1. Bake a navigation polygon for your level and make an enemy chase the player around walls.
2. Add patrol points (`Marker2D` nodes) and a patrol state that cycles through them.
3. Enable avoidance on five chasers and watch them stop bunching up.

#### Recap

- Bake a navigation polygon or mesh in a `NavigationRegion`.
- `NavigationAgent` gives the next path position; you move the body.
- Re-path on a timer, not every frame.
- Avoidance answers through `velocity_computed`.
- Simple enum state machines with hysteresis cover most enemy AI.

<a id="lesson-16"></a>
### Lesson 16 — Audio, particles and game feel

**Goal:** add sound, effects and the small touches that make a game feel good.

#### Audio

| Node | Plays |
|---|---|
| `AudioStreamPlayer` | non-positional (music, UI) |
| `AudioStreamPlayer2D` / `3D` | positional, with distance attenuation and panning |

```gdscript
@onready var sfx: AudioStreamPlayer2D = $JumpSound

func jump() -> void:
    sfx.pitch_scale = randf_range(0.9, 1.1)    # variation stops repetition sounding robotic
    sfx.play()
```

The **Audio** bottom panel defines **buses** (Master, Music, SFX) with effects such as reverb and compression. Set a player's **Bus** property, and control volume from an options menu:

```gdscript
func set_music_volume(linear: float) -> void:
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(linear))
```

`AudioStreamRandomizer` picks random variations of a sound; `AudioStreamInteractive` and `AudioStreamPlaylist` handle adaptive music.

#### Particles

`GPUParticles2D`/`3D` simulate on the GPU with a `ParticleProcessMaterial`; `CPUParticles2D`/`3D` work on every renderer. For a one-shot burst, set **One Shot** and **Explosiveness** to 1, then set `emitting = true`.

#### Game feel

```gdscript
# camera_shake.gd, on a Camera2D
extends Camera2D

var trauma := 0.0

func add_trauma(amount: float) -> void:
    trauma = minf(trauma + amount, 1.0)

func _process(delta: float) -> void:
    trauma = maxf(trauma - delta * 1.5, 0.0)
    var shake := trauma * trauma                      # squared: small hits barely shake
    offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 12.0 * shake

func hit_stop(duration := 0.06) -> void:
    Engine.time_scale = 0.05
    await get_tree().create_timer(duration, true, false, true).timeout   # ignore time scale
    Engine.time_scale = 1.0
```

Other cheap wins: squash and stretch on jump and land, a white flash on hit (a shader or `modulate`), dust particles on landing, and screen-space juice like brief zooms.

#### Try it

1. Add jump, land and coin sounds with pitch variation, routed through an SFX bus.
2. Spawn a one-shot dust particle burst when the player lands.
3. Add trauma-based camera shake and a short hit-stop when the player takes damage.

#### Recap

- Use positional audio players for world sounds; route everything through buses.
- Convert slider values with `linear_to_db`.
- GPU particles for effects; one-shot bursts for impacts.
- Camera shake, hit-stop and squash-and-stretch add feel cheaply.
- Timers created with `ignore_time_scale` keep running during slow motion.

## Part V — Shipping

<a id="lesson-17"></a>
### Lesson 17 — Autoloads, scene changes and saving

**Goal:** keep state between scenes and save progress to disk.

#### Autoloads

An **autoload** is a scene or script that Godot adds under the root when the game starts and keeps across scene changes: a global singleton. Add one in **Project Settings › Globals › Autoload** with a name, e.g. `GameState`:

```gdscript
# game_state.gd (autoload "GameState")
extends Node

signal coins_changed(total: int)

var coins := 0:
    set(value):
        coins = value
        coins_changed.emit(coins)

var unlocked_levels: Array[String] = ["level_1"]
```

Anywhere in the game: `GameState.coins += 1`. Keep autoloads few and focused (game state, audio manager, save system); a dozen global managers make code hard to follow and test.

#### Changing scenes

```gdscript
get_tree().change_scene_to_file("res://levels/level_2.tscn")
get_tree().change_scene_to_packed(preload("res://ui/game_over.tscn"))
get_tree().reload_current_scene()
```

The old scene is freed and the new one becomes `current_scene` at the end of the frame. For loading screens, use `ResourceLoader.load_threaded_request(path)` and poll `load_threaded_get_status` until it's loaded.

#### Saving with JSON

```gdscript
const SAVE_PATH := "user://save.json"

func save_game() -> void:
    var data := {
        "coins": GameState.coins,
        "unlocked": GameState.unlocked_levels,
        "version": 1,
    }
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(data, "\t"))

func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    var data = JSON.parse_string(file.get_as_text())
    if data is Dictionary:
        GameState.coins = int(data.get("coins", 0))
        GameState.unlocked_levels.assign(data.get("unlocked", ["level_1"]))
```

JSON numbers load as `float`, so convert with `int()`. Include a **version** number so future builds can upgrade old saves. For settings, `ConfigFile` reads and writes INI-style files.

> [!WARNING]
> Don't load `.tres`/`.res` save files that players can share or download: resources can contain scripts, which run when loaded. Use JSON, `ConfigFile` or `FileAccess.store_var` (without objects) for save data.

#### Try it

1. Create a `GameState` autoload with coins and a `coins_changed` signal, and show coins in the HUD across two levels.
2. Save and load coins and unlocked levels as JSON; open `user://` with **Project › Open User Data Folder**.
3. Write user settings (volume, fullscreen) with `ConfigFile`.

#### Recap

- Autoloads are global nodes that survive scene changes; keep them few.
- `change_scene_to_file` swaps the current scene at the end of the frame.
- Save to `user://` with `FileAccess` and JSON; version your save format.
- `ConfigFile` suits settings.
- Never load resource files from untrusted sources.

<a id="lesson-18"></a>
### Lesson 18 — Debugging and profiling

**Goal:** find bugs and performance problems with Godot's built-in tools.

#### Debugging

| Tool | Use |
|---|---|
| `print()`, `print_debug()`, `prints()` | log values (`print_debug` adds the script and line) |
| `push_warning()`, `push_error()` | show in the Debugger's Errors tab with a stack trace |
| `assert(condition, "message")` | stop in debug builds when an assumption fails |
| Breakpoints (click the gutter) or `breakpoint` | pause and inspect variables and the call stack |
| **Remote** scene tree | the running game's live nodes and properties (Scene dock, *Remote* tab) |
| **Debug** menu | Visible Collision Shapes, Visible Navigation, Visible Paths |

#### Profiling

The **Debugger › Profiler** records time spent per function per frame (start it, play, stop it, then inspect). **Monitors** graph FPS, process and physics time, memory, object and node counts, draw calls and physics objects. **Visual Profiler** shows CPU and GPU time per rendering step.

```gdscript
func _process(_delta: float) -> void:
    var start := Time.get_ticks_usec()
    expensive_thing()
    var elapsed := Time.get_ticks_usec() - start
    if elapsed > 2000:
        push_warning("expensive_thing took %d µs" % elapsed)
```

Common wins: don't call `get_node`/`$` in `_process` (cache with `@onready`); use static types; avoid running logic on hundreds of nodes every frame (timers, `set_process(false)`, or a manager looping over data); use `MultiMeshInstance` for many identical meshes; and lower physics tick work.

#### Try it

1. Turn on **Visible Collision Shapes** and find a shape that doesn't match its sprite.
2. Spawn 2,000 bullets, profile, and find the top function in the Profiler.
3. Use the Remote tree to change an enemy's speed while the game runs.

#### Recap

- `print_debug`, `push_error`, `assert` and breakpoints cover most debugging.
- The Remote scene tree shows and edits the live game.
- The Profiler shows per-function time; Monitors show frame, memory and object counts.
- Cache node references and use static types for speed.
- Measure before optimising.

<a id="lesson-19"></a>
### Lesson 19 — Editor tools and automated tests

**Goal:** make scripts that run in the editor, and test your game logic automatically.

#### Tool scripts

`@tool` makes a script run inside the editor, so changes show immediately:

```gdscript
@tool
extends Node2D

@export var radius := 64.0:
    set(value):
        radius = value
        queue_redraw()

@export_tool_button("Randomise colour") var randomise := _randomise   # Godot 4.4+
var colour := Color.WHITE

func _draw() -> void:
    draw_circle(Vector2.ZERO, radius, colour)

func _randomise() -> void:
    colour = Color(randf(), randf(), randf())
    queue_redraw()
```

Use `Engine.is_editor_hint()` to skip gameplay code in the editor. **EditorPlugin** scripts (Project › Project Settings › Plugins) add docks, inspector plugins and custom importers.

#### Automated tests

Godot has no built-in test runner for games; the two common add-ons, both installable from the Asset Library, are **GUT** (Godot Unit Test) and **GdUnit4**. A GUT test:

```gdscript
# test/test_health.gd
extends GutTest

func test_damage_clamps_at_zero() -> void:
    var health := Health.new()
    add_child_autofree(health)          # enters the tree, so _ready and @onready run
    health.take_damage(500)
    assert_eq(health.current, 0)

func test_died_emitted_once() -> void:
    var health := Health.new()
    add_child_autofree(health)
    watch_signals(health)
    health.take_damage(500)
    health.take_damage(10)
    assert_signal_emit_count(health, "died", 1)
```

Run tests from the GUT panel, or headless in CI: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit`. Keep rules in small classes that don't need a whole level, so they're easy to test.

#### Try it

1. Make a `@tool` script that draws a patrol path between `Marker2D` children in the editor.
2. Install GUT and write three tests for your `Health` node.
3. Run the tests headless from a terminal.

#### Recap

- `@tool` runs a script in the editor; guard gameplay with `Engine.is_editor_hint()`.
- `@export_tool_button` adds Inspector buttons.
- EditorPlugins extend the editor itself.
- GUT and GdUnit4 are the standard test frameworks.
- Tests run headless with `--headless` for CI.

<a id="lesson-20"></a>
### Lesson 20 — Exporting and your final project

**Goal:** export your game for players and finish a complete small game.

#### Export templates and presets

1. **Editor › Manage Export Templates › Download and Install** (once per Godot version).
2. **Project › Export… › Add…** a preset: Windows Desktop, macOS, Linux, Web, Android or iOS.
3. Set options (icon, version, architecture, code signing for macOS/iOS/Android) and click **Export Project**.

Presets are stored in `export_presets.cfg`. Export from the command line for CI:

```text
godot --headless --export-release "Windows Desktop" build/windows/game.exe
godot --headless --export-debug "Web" build/web/index.html
```

| Platform | Notes |
|---|---|
| Windows, Linux, macOS | macOS needs signing and notarisation to avoid Gatekeeper warnings |
| Web | needs the Compatibility renderer for widest support; GDScript only (no C#) |
| Android | Android SDK and a keystore; configure in Editor Settings |
| iOS | exports an Xcode project to build on a Mac |
| Consoles | through third-party porting partners (Godot itself can't ship console templates for licensing reasons) |

Exclude test and editor-only folders from exports with **Resources › Filters to exclude**.

#### Final project: *Lantern Dive*

Build a small, complete 2D platformer:

1. A title menu (lesson 12) with Play, Options (volume, fullscreen) and Quit.
2. Three short levels built with `TileMapLayer`, with coins and a door to the next level.
3. The platformer character (lesson 9) with animations (lesson 13), sounds and landing dust (lesson 16).
4. Two enemy types: a patroller and a chaser using navigation (lesson 15), with a `Health` node and signals (lesson 6).
5. A `GameState` autoload and JSON save of coins and unlocked levels (lesson 17).
6. Tests for health and save/load (lesson 19).
7. A Windows or Linux export and a Web export you can share on itch.io.

Keep scope small: a finished three-level game teaches more than an unfinished open world.

#### Try it

1. Install export templates and export your game for your desktop platform.
2. Export a Web build and run it locally (**Remote Debug › Run in Browser** or the one-click Web deploy button).
3. Finish *Lantern Dive* and ask a friend to play it without your help; note where they get stuck.

#### Recap

- Install export templates, add a preset per platform and export.
- Export headless from the command line for CI.
- Web exports work best with the Compatibility renderer and GDScript.
- Consoles go through porting partners.
- Finish a small game end to end.

## References

- [Godot Engine documentation](https://docs.godotengine.org/en/stable/) and its [Getting Started](https://docs.godotengine.org/en/stable/getting_started/introduction/index.html) section
- [GDScript reference](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html) and [static typing](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html)
- [Using CharacterBody2D/3D](https://docs.godotengine.org/en/stable/tutorials/physics/using_character_body_2d.html) and [Using Jolt Physics](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)
- [Godot release notes](https://godotengine.org/releases/) for what changed in each 4.x version
- [GUT](https://github.com/bitwes/Gut) and [GdUnit4](https://github.com/MikeSchulze/gdUnit4) test frameworks
- [GDQuest](https://www.gdquest.com/) and [KidsCanCode](https://kidscancode.org/godot_recipes/4.x/) tutorials and recipes
