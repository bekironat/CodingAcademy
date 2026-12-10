# Unity from Zero — An Introduction

A first course in making games with Unity, for programmers who know some C# (the **C#** track's first eight lessons are enough). Twenty short lessons take you from installing the editor to a finished, tested, built game.

Targets **Unity 6** (6000.x, the 6.3 LTS line and later) with the **Universal Render Pipeline** and the **Input System** package. Unity scripts use C# 9 on the Mono runtime; where newer C# features or the coming CoreCLR runtime matter, the lesson says so.

## How to use this guide

Each lesson is meant for one sitting of 20–40 minutes, with the editor open:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Build the example in a scratch project. Type the scripts; don't paste. |
| **Try it** | Small exercises in the editor. Do them before you move on. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

When something doesn't work, check the **Console** window first (Window › General › Console). Unity reports script errors there, and a single compile error stops every script in the project from updating.

> [!TIP]
> Keep the **Cheat Sheet** track open beside the editor. It has every API from these lessons on one page.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Installing Unity and your first project](#lesson-01)
  - [02. The editor, scenes and GameObjects](#lesson-02)
  - [03. Components and your first script](#lesson-03)
  - [04. The MonoBehaviour lifecycle](#lesson-04)
- [Part II — Gameplay basics](#part-ii-gameplay-basics)
  - [05. Transforms, vectors and movement](#lesson-05)
  - [06. Input with the Input System](#lesson-06)
  - [07. Physics: rigidbodies and colliders](#lesson-07)
  - [08. Collisions, triggers and raycasts](#lesson-08)
- [Part III — Building a game](#part-iii-building-a-game)
  - [09. Prefabs and spawning](#lesson-09)
  - [10. ScriptableObjects and game data](#lesson-10)
  - [11. User interface](#lesson-11)
  - [12. Animation and the Animator](#lesson-12)
- [Part IV — Game systems](#part-iv-game-systems)
  - [13. Coroutines and async with Awaitable](#lesson-13)
  - [14. Events and communication between objects](#lesson-14)
  - [15. Audio, particles and game feel](#lesson-15)
  - [16. Scenes, saving and loading](#lesson-16)
- [Part V — Shipping](#part-v-shipping)
  - [17. Cameras, lighting and URP basics](#lesson-17)
  - [18. Debugging, profiling and performance](#lesson-18)
  - [19. Testing with the Unity Test Framework](#lesson-19)
  - [20. Building and a final project](#lesson-20)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Installing Unity and your first project

**Goal:** install Unity through the Hub, create a project, and understand the folders in it.

#### Installing

Unity is installed and managed with the **Unity Hub**, which keeps several editor versions side by side:

1. Download Unity Hub from [unity.com/download](https://unity.com/download) and sign in with a Unity account (the Personal licence is free below a revenue threshold).
2. In **Installs**, add the latest **Unity 6 LTS** editor. Add the modules for the platforms you'll build for (Mac, Windows, iOS, Android, WebGL) and, on Windows, Visual Studio if you don't have an IDE.
3. Configure your editor: **Edit › Preferences › External Tools › External Script Editor** (Visual Studio, JetBrains Rider or VS Code with the Unity extension). The IDE then understands Unity's APIs and can attach its debugger.

> [!NOTE]
> **LTS** (Long-Term Support) releases get two years of fixes and are what studios ship with. **Supported/Update** releases have newer features. Projects are upgraded between versions, not downgraded, so keep projects under version control before upgrading.

#### Your first project

In the Hub choose **New project**, pick the **Universal 3D** template (URP), name it `FirstSteps`, and create it. The editor opens with a sample scene. On disk:

```text
FirstSteps/
├── Assets/            # everything you make or import: scenes, scripts, models, textures. Version this.
├── Packages/          # manifest.json lists the packages the project uses. Version this.
├── ProjectSettings/   # input, physics, quality, tags and layers... Version this.
├── Library/           # Unity's cache of imported assets. Never commit; it's rebuilt.
├── Logs/  Temp/  UserSettings/   # local only
└── *.csproj, *.sln    # generated for your IDE; don't commit or edit
```

Every asset in `Assets` gets a `.meta` file next to it holding its **GUID** and import settings. References between assets use GUIDs, so always move and rename assets **inside the editor** (or move the `.meta` file with them), and always commit `.meta` files.

#### Version control

```bash
git init
curl -o .gitignore https://raw.githubusercontent.com/github/gitignore/main/Unity.gitignore
git lfs install && git lfs track "*.psd" "*.fbx" "*.wav" "*.png"
```

Set **Edit › Project Settings › Editor › Asset Serialization** to **Force Text** (the default) so scenes and prefabs are YAML that diffs and merges.

#### The packages

**Window › Package Manager** lists packages: the Input System, Cinemachine, TextMeshPro (now part of uGUI), the Test Framework, and many more. New Unity 6 templates already include the Input System and URP. Packages are listed in `Packages/manifest.json` and downloaded on demand.

#### Try it

1. Install the Hub and a Unity 6 LTS editor, and create the `FirstSteps` project with the Universal 3D template.
2. Set up Git with the Unity `.gitignore`, make the first commit, and check that `Library/` isn't in it.
3. Open **Package Manager** and find the installed version of the Input System.

#### Recap

- Unity Hub installs editor versions and creates projects; prefer an LTS release.
- `Assets`, `Packages` and `ProjectSettings` are the project; `Library` is a cache.
- Every asset has a `.meta` file with its GUID: move assets in the editor and commit `.meta` files.
- Packages add features and are listed in `Packages/manifest.json`.

<a id="lesson-02"></a>
### Lesson 02 — The editor, scenes and GameObjects

**Goal:** find your way around the editor and build a scene out of GameObjects.

#### The main windows

| Window | What it shows |
|---|---|
| **Scene** | The 3D (or 2D) world you're editing. Navigate with right-drag + WASD, Alt-drag to orbit, F to frame the selection. |
| **Game** | What the camera renders; this is what players see when you press Play. |
| **Hierarchy** | Every GameObject in the open scene(s), as a parent/child tree. |
| **Inspector** | The components of the selected object and their properties. |
| **Project** | The files in `Assets` and `Packages`. |
| **Console** | Log messages, warnings and errors. |

Tool shortcuts in the Scene view: **W** move, **E** rotate, **R** scale, **T** rect (2D/UI), **Q** pan. Hold **Ctrl/Cmd** while moving to snap.

#### Scenes and GameObjects

A **scene** is a file (`.unity`) holding a set of GameObjects: a level, a menu, a loading screen. A **GameObject** is an empty container with a name, a tag, a layer, an active flag and a **Transform** (position, rotation, scale). Everything it does comes from the **components** attached to it:

```text
Player (GameObject)
├── Transform          position (0, 1, 0), rotation, scale
├── MeshFilter         which mesh: Capsule
├── MeshRenderer       which material, shadows
├── CapsuleCollider    shape for physics
├── Rigidbody          mass, gravity, velocity
└── PlayerController   your script
```

Create objects with **GameObject › 3D Object › Cube** (or right-click in the Hierarchy). Drag one object onto another in the Hierarchy to make it a **child**: children move, rotate and scale with their parent, and their Transform values are relative to it.

#### Play mode

Press **Play** (Ctrl/Cmd+P) to run the scene in the editor. You can change values in the Inspector while playing to tune them live, **but changes made in Play mode are lost when you stop**. Set **Preferences › Colors › Playmode tint** to a strong colour so you always notice.

#### Tags and layers

- **Tags** label objects for code: `Player`, `Enemy`, `Respawn`. `CompareTag("Player")` checks one.
- **Layers** group objects for the engine: which objects collide (the physics collision matrix), which a camera renders, which a raycast hits.

#### Try it

1. Build a small room: a Plane for the floor, four scaled Cubes for walls, and a Sphere in the middle.
2. Make a "Table" from five cubes (a top and four legs) as children of an empty GameObject, then move and rotate the parent.
3. Enter Play mode, move the sphere, stop, and watch the change disappear.

#### Recap

- Scenes contain GameObjects; GameObjects are containers for components.
- Every GameObject has a Transform; children are positioned relative to their parent.
- Hierarchy shows the scene tree, Inspector shows components, Project shows files.
- Play mode changes are temporary. Tags label objects; layers control physics and rendering.

<a id="lesson-03"></a>
### Lesson 03 — Components and your first script

**Goal:** write a C# script that becomes a component, expose fields to the Inspector, and reference other components.

#### Creating a script

In the Project window choose **Create › MonoBehaviour Script**, name it `Spinner` (the class name must match the file name), and drag it onto a Cube:

```csharp
using UnityEngine;

public class Spinner : MonoBehaviour
{
    [SerializeField] private float degreesPerSecond = 90f;   // shown and editable in the Inspector
    public Vector3 axis = Vector3.up;                         // public fields are shown too

    void Update()
    {
        transform.Rotate(axis, degreesPerSecond * Time.deltaTime);
    }
}
```

Press Play: the cube spins. Select it and change **Degrees Per Second** in the Inspector while playing.

- A class that derives from `MonoBehaviour` is a **component**; you attach it to GameObjects instead of calling `new`.
- `transform` is a shortcut to this GameObject's Transform; `gameObject` is the object itself.
- `Time.deltaTime` is the seconds since the last frame. Multiplying by it makes movement frame-rate independent.

#### Serialized fields

Unity **serializes** (saves into the scene or prefab) fields that are `public` or marked `[SerializeField]`, if their type is serializable: numbers, `bool`, `string`, enums, `Vector3`, `Color`, Unity object references, arrays and `List<T>` of these, and your own classes marked `[System.Serializable]`. Properties, `static` fields, dictionaries and interfaces aren't serialized.

Prefer `[SerializeField] private` to `public`: the Inspector can set it, other scripts can't.

```csharp
[Header("Movement")]
[SerializeField, Range(0, 20)] private float speed = 5f;
[SerializeField, Tooltip("Units per second squared")] private float acceleration = 30f;
[Space]
[SerializeField] private Transform target;        // drag another object here
[SerializeField] private Renderer bodyRenderer;   // or one of its components
```

The value written in code is only the **default**: once the component is in a scene, the Inspector's value is saved and wins. Changing `= 5f` later doesn't change existing objects.

#### Getting other components

```csharp
public class Flasher : MonoBehaviour
{
    private Renderer _renderer;

    void Awake()
    {
        _renderer = GetComponent<Renderer>();          // a component on this GameObject
    }

    void Update()
    {
        _renderer.material.color = Color.Lerp(Color.white, Color.red, Mathf.PingPong(Time.time, 1f));
    }
}
```

| Method | Finds |
|---|---|
| `GetComponent<T>()` / `TryGetComponent(out T c)` | on this GameObject |
| `GetComponentInChildren<T>()` / `GetComponentInParent<T>()` | in children or parents (including self) |
| `GetComponents<T>()` | all of that type on this GameObject |
| `FindFirstObjectByType<T>()` / `FindObjectsByType<T>(FindObjectsSortMode.None)` | anywhere in loaded scenes (slow; avoid in `Update`) |

Cache the result in `Awake` rather than calling `GetComponent` every frame. Better still, assign references in the Inspector with `[SerializeField]`, which makes dependencies visible. `[RequireComponent(typeof(Rigidbody))]` on a class makes Unity add the dependency automatically.

#### Logging

```csharp
Debug.Log($"Health is {health}", this);           // the second argument highlights the object when clicked
Debug.LogWarning("Low on ammo");
Debug.LogError("Missing target!");
```

#### Try it

1. Write a `Bobber` script that moves an object up and down with `Mathf.Sin(Time.time * frequency) * amplitude`, with both values editable in the Inspector.
2. Attach `Spinner` to several objects with different speeds and axes.
3. Write a `LookAtTarget` script with a `[SerializeField] Transform target` that calls `transform.LookAt(target)` every frame.

#### Recap

- Scripts derive from `MonoBehaviour` and are attached as components; the class name must match the file.
- `[SerializeField] private` fields appear in the Inspector and are saved with the scene.
- The Inspector value overrides the code default once saved.
- `GetComponent<T>()` finds sibling components; cache it, or assign references in the Inspector.
- Multiply per-frame changes by `Time.deltaTime`.

<a id="lesson-04"></a>
### Lesson 04 — The MonoBehaviour lifecycle

**Goal:** know when Unity calls each event method, and put initialisation and per-frame code in the right place.

#### The order of events

Unity calls specially named methods on your components ("messages"). They can be `private`; Unity finds them by name.

```mermaid
flowchart TD
    A[Awake] --> B[OnEnable]
    B --> C[Start]
    C --> D[FixedUpdate<br/>0..n times per frame, fixed timestep]
    D --> E[Update<br/>once per frame]
    E --> F[LateUpdate<br/>once per frame, after all Updates]
    F --> G[Rendering]
    G --> D
    E -.-> H[OnDisable]
    H -.-> I[OnDestroy]
```

| Method | Called | Use it for |
|---|---|---|
| `Awake` | once, when the object is created or loaded (even if the component is disabled) | caching components, initialising this object's own state |
| `OnEnable` / `OnDisable` | each time the component or object is enabled / disabled | subscribing to and unsubscribing from events |
| `Start` | once, before the first `Update`, only if enabled | setup that needs **other** objects to be initialised |
| `FixedUpdate` | at a fixed rate (default 50 Hz), possibly several times or zero times per frame | physics: forces, rigidbody movement |
| `Update` | once per rendered frame | input, timers, non-physics movement |
| `LateUpdate` | once per frame after every `Update` | cameras following targets, final adjustments |
| `OnDestroy` | when the object is destroyed or the scene unloads | cleanup |

All `Awake`s in a scene run before any `Start`, so a rule of thumb: **initialise yourself in `Awake`, talk to others in `Start`**. The order between different objects' `Awake` (or `Update`) isn't defined; if it matters, use **Project Settings › Script Execution Order** or `[DefaultExecutionOrder(-100)]`.

#### Time

```csharp
void Update()
{
    float dt = Time.deltaTime;            // seconds since last frame, scaled by timeScale
    float unscaled = Time.unscaledDeltaTime;
    _cooldown -= dt;
    if (_cooldown <= 0 && _fire.IsPressed()) { Fire(); _cooldown = 0.25f; }   // _fire: an input action (lesson 06)
}

void FixedUpdate()
{
    // Time.deltaTime here returns Time.fixedDeltaTime (0.02 by default)
}
```

`Time.timeScale = 0` pauses everything driven by scaled time (and `FixedUpdate`), which is the usual way to implement a pause menu; UI animations then use unscaled time.

#### Enabling, disabling and destroying

```csharp
enabled = false;                      // this component stops getting Update; OnDisable runs
gameObject.SetActive(false);          // the whole object and its children are deactivated
Destroy(gameObject, 2f);              // destroyed after 2 seconds (at the end of a frame)
Destroy(this);                        // remove just this component
```

`Destroy` doesn't happen immediately: the object is removed at the end of the current frame. A destroyed Unity object compares equal to `null` with `==` (Unity overloads it), even though the C# reference isn't really null. Because of this, **don't use `?.` or `??` on Unity objects**: they bypass the overload. Write `if (target != null)` or `if (target)`.

#### Try it

1. Write a script that logs a message in each of `Awake`, `OnEnable`, `Start`, `Update` (once), `OnDisable` and `OnDestroy`. Toggle the component and the GameObject in Play mode and watch the order.
2. Make a `Timer` component that counts down from 10 in `Update` and destroys its GameObject at zero.
3. Build a pause key that toggles `Time.timeScale` between 0 and 1, and observe that a `Spinner` stops.

#### Recap

- `Awake` → `OnEnable` → `Start` → (`FixedUpdate`* → `Update` → `LateUpdate`) per frame → `OnDisable` → `OnDestroy`.
- Initialise yourself in `Awake`, reference others in `Start`; subscribe in `OnEnable`, unsubscribe in `OnDisable`.
- Physics in `FixedUpdate`, input and logic in `Update`, cameras in `LateUpdate`.
- `Destroy` takes effect at the end of the frame; destroyed objects equal `null`, so avoid `?.` and `??` with them.

## Part II — Gameplay basics

<a id="lesson-05"></a>
### Lesson 05 — Transforms, vectors and movement

**Goal:** move and rotate objects with vectors and quaternions, in world and local space.

#### Vectors

```csharp
Vector3 a = new Vector3(1, 0, 0);
Vector3 b = Vector3.up;                       // (0, 1, 0); also forward, right, zero, one
Vector3 sum = a + b;                          // (1, 1, 0)
float length = sum.magnitude;                 // 1.414...
Vector3 dir = sum.normalized;                 // length 1
float dist = Vector3.Distance(a, b);
float dot = Vector3.Dot(a, b);                // 0: perpendicular
Vector3 cross = Vector3.Cross(a, b);          // (0, 0, 1)
Vector3 mid = Vector3.Lerp(a, b, 0.5f);
Vector3 step = Vector3.MoveTowards(current, target, speed * Time.deltaTime);
```

Unity's coordinate system is **left-handed** with **Y up**: +X right, +Y up, +Z forward. One unit is conventionally one metre, and physics assumes it.

The **dot product** tells you how aligned two directions are (1 same, 0 perpendicular, −1 opposite), which answers "is the enemy in front of me?". The **cross product** gives a perpendicular vector, useful for "is the target to my left or right?".

#### Moving with the Transform

```csharp
public class Mover : MonoBehaviour
{
    [SerializeField] private float speed = 3f;
    [SerializeField] private Transform target;

    void Update()
    {
        transform.position += Vector3.forward * speed * Time.deltaTime;        // world space
        transform.Translate(Vector3.forward * speed * Time.deltaTime);         // local space (default)
        transform.Translate(Vector3.forward * speed * Time.deltaTime, Space.World);

        transform.position = Vector3.MoveTowards(transform.position, target.position, speed * Time.deltaTime);
    }
}
```

- `position` / `rotation` are in **world** space; `localPosition` / `localRotation` are relative to the parent.
- `transform.forward`, `right` and `up` are the object's own axes in world space: move "where you're facing" with `transform.position += transform.forward * speed * Time.deltaTime`.
- `TransformPoint` / `InverseTransformPoint` convert between local and world coordinates.

#### Rotations and quaternions

Unity stores rotations as **quaternions**, which avoid gimbal lock and interpolate smoothly. You rarely touch their components; you create them with helpers:

```csharp
transform.rotation = Quaternion.Euler(0, 90, 0);                    // from angles in degrees
transform.Rotate(0, 45 * Time.deltaTime, 0);                        // rotate by angles
transform.rotation = Quaternion.LookRotation(target.position - transform.position);   // face a point
transform.rotation = Quaternion.RotateTowards(transform.rotation, desired, 180 * Time.deltaTime);
transform.rotation = Quaternion.Slerp(transform.rotation, desired, 10 * Time.deltaTime);
Vector3 rotated = Quaternion.Euler(0, 30, 0) * Vector3.forward;     // rotate a vector
Quaternion combined = parentRot * childRot;                         // apply childRot, then parentRot
```

The Inspector shows Euler angles for convenience. Avoid reading `eulerAngles`, changing one component and writing it back every frame: the same rotation has several Euler representations, and values can jump (for example from 359 to 0, or flip at 90 degrees of pitch).

#### Smooth motion

```csharp
private Vector3 _velocity;
void LateUpdate()
{
    transform.position = Vector3.SmoothDamp(transform.position, target.position + offset, ref _velocity, 0.3f);
}
```

`SmoothDamp` gives critically damped, frame-rate independent smoothing, the standard choice for a follow camera. `Lerp(a, b, k * Time.deltaTime)` is common too but not truly frame-rate independent; `Lerp(a, b, 1 - Mathf.Exp(-k * Time.deltaTime))` is.

#### Try it

1. Make an object patrol between two waypoints with `MoveTowards`, turning to face each one with `RotateTowards`.
2. Write a "turret" that rotates only around Y to face the player (zero the Y of the direction before `LookRotation`).
3. Using the dot product, log "in front" or "behind" for a target relative to an object.

#### Recap

- `Vector3` arithmetic, `normalized`, `Dot` and `Cross` answer most spatial questions.
- Y is up, Z is forward, one unit is one metre.
- `position` is world space, `localPosition` is relative to the parent; `transform.forward` is the facing direction.
- Rotations are quaternions: build them with `Euler`, `LookRotation`, and blend with `RotateTowards` or `Slerp`.
- `SmoothDamp` smooths motion independently of frame rate.

<a id="lesson-06"></a>
### Lesson 06 — Input with the Input System

**Goal:** read keyboard, mouse and gamepad input through actions, so the same code works on every device.

#### Actions, not keys

The **Input System** package (the default in Unity 6; the old `Input.GetKey` API is "Input Manager (Old)") separates **what the player wants to do** (an action such as Move, Jump, Fire) from **which control does it** (bindings: WASD, left stick, a touch button). New projects include an `InputSystem_Actions` asset with Player and UI action maps.

Open it (double-click) to see:

- **Action maps**: groups of actions active together, such as `Player` and `UI`.
- **Actions**: `Move` (Value, Vector2), `Look` (Value, Vector2), `Jump` (Button), `Attack` (Button)...
- **Bindings**: `Move` ← WASD composite, arrow keys, left stick; `Jump` ← Space, gamepad South button.

#### Reading actions in a script

The simplest way is to reference actions from the project-wide asset:

```csharp
using UnityEngine;
using UnityEngine.InputSystem;

public class PlayerMovement : MonoBehaviour
{
    [SerializeField] private float speed = 5f;
    private InputAction _move;
    private InputAction _jump;

    void Awake()
    {
        _move = InputSystem.actions.FindAction("Player/Move");   // the project-wide actions asset
        _jump = InputSystem.actions.FindAction("Player/Jump");
    }

    void Update()
    {
        Vector2 input = _move.ReadValue<Vector2>();               // (-1..1, -1..1), already deadzoned
        var direction = new Vector3(input.x, 0, input.y);
        transform.Translate(direction * speed * Time.deltaTime, Space.World);

        if (_jump.WasPressedThisFrame())
            Debug.Log("Jump!");
    }
}
```

`InputSystem.actions` is the asset assigned in **Project Settings › Input System Package**. Its actions are enabled automatically.

| Query | True when |
|---|---|
| `action.WasPressedThisFrame()` | the button went down this frame |
| `action.WasReleasedThisFrame()` | it went up this frame |
| `action.IsPressed()` | it is held |
| `action.ReadValue<T>()` | the current value (`float`, `Vector2`...) |

#### Callbacks instead of polling

```csharp
void OnEnable()  => _jump.performed += OnJump;
void OnDisable() => _jump.performed -= OnJump;
void OnJump(InputAction.CallbackContext ctx) => Jump();
```

Events suit discrete actions; polling in `Update` suits continuous ones like movement. For local multiplayer, the **PlayerInput** component creates a copy of the actions per player and pairs devices automatically.

#### Direct device access

For prototypes and debug keys, you can read devices directly:

```csharp
if (Keyboard.current.f1Key.wasPressedThisFrame) ToggleDebugPanel();
Vector2 mouse = Mouse.current.position.ReadValue();
Vector2 stick = Gamepad.current?.leftStick.ReadValue() ?? Vector2.zero;   // Gamepad isn't a UnityEngine.Object, so ?. is fine
```

Don't build gameplay on this: it bypasses rebinding and other devices.

#### Camera-relative movement

Players expect "up" on the stick to move away from the camera:

```csharp
Vector3 forward = Vector3.ProjectOnPlane(cameraTransform.forward, Vector3.up).normalized;
Vector3 right = Vector3.ProjectOnPlane(cameraTransform.right, Vector3.up).normalized;
Vector3 move = forward * input.y + right * input.x;
```

#### Try it

1. Move a capsule with WASD and the left stick using the `Move` action, and make it face its movement direction.
2. Add a `Sprint` action bound to Left Shift and the gamepad's left stick press that doubles the speed while held.
3. Make movement camera-relative and test it with the camera rotated 45 degrees.

#### Recap

- The Input System maps devices to named actions through bindings, grouped in action maps.
- `InputSystem.actions.FindAction("Map/Action")` gets an action from the project-wide asset.
- Poll continuous values with `ReadValue<T>()`; use `WasPressedThisFrame()` or `performed` callbacks for buttons.
- Direct device access (`Keyboard.current`) is for debugging; actions support rebinding and every device.

<a id="lesson-07"></a>
### Lesson 07 — Physics: rigidbodies and colliders

**Goal:** make objects fall, collide and be pushed by the physics engine, and move physics objects correctly.

#### Colliders and rigidbodies

Unity's 3D physics uses **PhysX** (2D physics uses Box2D, with parallel `Rigidbody2D`/`Collider2D` components).

- A **Collider** (`BoxCollider`, `SphereCollider`, `CapsuleCollider`, `MeshCollider`) gives an object a physical shape. Alone, it's **static**: other things collide with it, but it never moves (floors, walls).
- A **Rigidbody** makes the object **dynamic**: it has mass, is affected by gravity and forces, and its Transform is driven by the simulation.
- A Rigidbody with **Is Kinematic** ticked is moved by your code, not by forces, but still pushes dynamic bodies (moving platforms, doors).

Add a Rigidbody to a cube above a plane and press Play: it falls and lands.

#### Moving rigidbodies

Once an object has a Rigidbody, **don't set its Transform directly** for movement: that teleports it, skipping collisions. Use the Rigidbody API in `FixedUpdate`:

```csharp
[RequireComponent(typeof(Rigidbody))]
public class Ball : MonoBehaviour
{
    [SerializeField] private float force = 10f;
    [SerializeField] private float maxSpeed = 8f;
    private Rigidbody _rb;
    private Vector2 _input;

    void Awake() => _rb = GetComponent<Rigidbody>();

    void Update()
    {
        _input = InputSystem.actions.FindAction("Player/Move").ReadValue<Vector2>();   // read input every frame
    }

    void FixedUpdate()                                                                 // apply physics at fixed rate
    {
        _rb.AddForce(new Vector3(_input.x, 0, _input.y) * force);                     // continuous force
        if (_rb.linearVelocity.magnitude > maxSpeed)
            _rb.linearVelocity = _rb.linearVelocity.normalized * maxSpeed;
    }

    public void Jump() => _rb.AddForce(Vector3.up * 5f, ForceMode.Impulse);           // instant kick
}
```

| Method | Effect |
|---|---|
| `AddForce(f)` | `ForceMode.Force` (default, continuous, mass-dependent), `Acceleration` (ignores mass), `Impulse` (instant, mass-dependent), `VelocityChange` (instant, ignores mass) |
| `linearVelocity` / `angularVelocity` | read or set velocity directly (Unity 6 renamed `velocity` to `linearVelocity`) |
| `MovePosition` / `MoveRotation` | move a kinematic body with interpolation and correct collisions |
| `AddTorque` | spin |

Read input in `Update` (it's sampled per frame) and apply it in `FixedUpdate` (it runs at the physics rate). Set **Interpolate** on the player's Rigidbody so its motion looks smooth between physics steps.

#### Physics settings that matter

- **Mass**: relative masses matter in collisions; keep them within about 100× of each other.
- **Linear damping** (drag) and **angular damping** slow objects down.
- **Constraints**: freeze rotation on X and Z for characters that shouldn't tip over.
- **Collision Detection**: `Continuous` or `Continuous Dynamic` for fast, small objects (bullets) that would otherwise pass through thin walls.
- **Physics Materials**: friction and bounciness on colliders.
- **Layer collision matrix** (Project Settings › Physics): which layers can collide at all.

#### Character controllers

Rigidbody characters feel floaty or slippery without tuning. The built-in **CharacterController** component is a kinematic capsule with `Move(Vector3)` that slides along walls and climbs steps, but doesn't react to forces:

```csharp
var controller = GetComponent<CharacterController>();
_verticalVelocity += Physics.gravity.y * Time.deltaTime;
if (controller.isGrounded && _verticalVelocity < 0) _verticalVelocity = -2f;
controller.Move((move * speed + Vector3.up * _verticalVelocity) * Time.deltaTime);
```

#### Try it

1. Build a ramp from a rotated cube and roll a sphere with a Rigidbody down it. Add a bouncy Physics Material.
2. Make a ball the player controls with `AddForce`, with a jump that only works when touching the ground (check with a short downward raycast; see lesson 08).
3. Make a kinematic moving platform with `MovePosition` and stand a dynamic box on it.

#### Recap

- Colliders give shape; a Rigidbody makes an object simulated. Kinematic bodies are moved by code.
- Move rigidbodies with forces, velocity or `MovePosition`, in `FixedUpdate`, never by setting the Transform.
- Read input in `Update`, apply physics in `FixedUpdate`; enable interpolation for smooth visuals.
- Use continuous collision detection for fast objects; tune mass, damping and constraints.
- `CharacterController` is a simple, non-physical alternative for player movement.

<a id="lesson-08"></a>
### Lesson 08 — Collisions, triggers and raycasts

**Goal:** react to collisions and trigger volumes, and query the physics world with raycasts and overlaps.

#### Collision events

When two colliders touch and at least one has a non-kinematic Rigidbody, Unity calls these methods on scripts of both objects:

```csharp
void OnCollisionEnter(Collision collision)
{
    Debug.Log($"Hit {collision.gameObject.name} at {collision.relativeVelocity.magnitude:F1} m/s");
    if (collision.gameObject.TryGetComponent(out Health health))
        health.TakeDamage(10);
    ContactPoint contact = collision.GetContact(0);
    SpawnSparks(contact.point, contact.normal);
}
void OnCollisionStay(Collision collision) { }   // every physics step while touching
void OnCollisionExit(Collision collision) { }
```

#### Triggers

Tick **Is Trigger** on a collider to make it a volume that detects overlaps without blocking: pickups, checkpoints, damage zones, doors that open when you approach.

```csharp
public class Coin : MonoBehaviour
{
    [SerializeField] private int value = 1;

    void OnTriggerEnter(Collider other)
    {
        if (!other.CompareTag("Player")) return;
        ScoreKeeper.Instance.Add(value);
        Destroy(gameObject);
    }
}
```

At least one of the two objects needs a Rigidbody (it may be kinematic) for trigger and collision events to fire. A common surprise: two static colliders, or a trigger and a CharacterController-free static object, never report anything.

| Events fire? | Static collider | Kinematic Rigidbody | Dynamic Rigidbody |
|---|---|---|---|
| **Static collider** | no | triggers only | yes |
| **Kinematic Rigidbody** | triggers only | triggers only | yes |
| **Dynamic Rigidbody** | yes | yes | yes |

#### Raycasts

A **raycast** shoots an invisible ray and reports the first collider it hits: line of sight, shooting, ground checks, mouse picking.

```csharp
[SerializeField] private LayerMask groundMask;

bool IsGrounded() =>
    Physics.Raycast(transform.position + Vector3.up * 0.1f, Vector3.down, 0.2f, groundMask);

void Shoot()
{
    var ray = new Ray(muzzle.position, muzzle.forward);
    if (Physics.Raycast(ray, out RaycastHit hit, 100f, hittableMask, QueryTriggerInteraction.Ignore))
    {
        Debug.DrawLine(ray.origin, hit.point, Color.red, 1f);      // visible in the Scene view
        if (hit.collider.TryGetComponent(out Health h)) h.TakeDamage(25);
    }
}

void ClickToSelect()
{
    Ray ray = Camera.main.ScreenPointToRay(Mouse.current.position.ReadValue());
    if (Physics.Raycast(ray, out var hit)) Select(hit.transform);
}
```

Other queries: `SphereCast` and `CapsuleCast` (a ray with thickness), `OverlapSphere` (every collider within a radius: explosions, "enemies nearby"), and the `NonAlloc` variants (`OverlapSphereNonAlloc`, `RaycastNonAlloc`) that fill an array you reuse to avoid garbage.

#### Layer masks

A `LayerMask` field shows a dropdown of layers in the Inspector. Always pass one to physics queries, both for correctness (don't hit yourself or triggers) and speed.

```csharp
int mask = LayerMask.GetMask("Ground", "Default");
int everythingButPlayer = ~LayerMask.GetMask("Player");
```

#### Try it

1. Make collectible coins with trigger colliders that add to a score and disappear.
2. Give the player a ground check with `Physics.Raycast` and a `LayerMask`, and only allow jumping when grounded. Visualise it with `Debug.DrawRay`.
3. Make an explosion: on a key press, find all rigidbodies within 5 m with `OverlapSphere` and call `AddExplosionForce` on each.

#### Recap

- `OnCollisionEnter/Stay/Exit` report contacts between solid colliders; `OnTriggerEnter/Stay/Exit` report overlaps with trigger volumes.
- At least one object needs a Rigidbody for events to fire.
- Raycasts and shape casts query the world; `OverlapSphere` finds everything nearby.
- Always use layer masks; reuse arrays with the `NonAlloc` queries in hot code.

## Part III — Building a game

<a id="lesson-09"></a>
### Lesson 09 — Prefabs and spawning

**Goal:** turn configured GameObjects into reusable prefabs and create and destroy them at runtime efficiently.

#### Prefabs

A **prefab** is a GameObject saved as an asset, with all its components, children and settings. Drag an object from the Hierarchy into the Project window to create one. Instances in scenes stay linked: change the prefab (double-click to open it in prefab mode) and every instance updates.

- **Overrides**: an instance can change values; overridden properties appear bold in the Inspector. **Overrides › Apply** pushes them to the prefab, **Revert** discards them.
- **Nested prefabs**: prefabs inside prefabs (a car prefab containing wheel prefabs).
- **Prefab variants**: a prefab based on another, inheriting changes and overriding some values (a "FastEnemy" variant of "Enemy").

#### Instantiating

```csharp
public class Spawner : MonoBehaviour
{
    [SerializeField] private Enemy enemyPrefab;          // reference the prefab by a component type
    [SerializeField] private Transform[] spawnPoints;
    [SerializeField] private float interval = 2f;
    private float _timer;

    void Update()
    {
        _timer -= Time.deltaTime;
        if (_timer > 0) return;
        _timer = interval;

        var point = spawnPoints[Random.Range(0, spawnPoints.Length)];
        Enemy enemy = Instantiate(enemyPrefab, point.position, point.rotation);   // returns the component
        enemy.Init(speed: Random.Range(2f, 4f));
    }
}
```

Referencing the prefab by its main component type (`Enemy`) instead of `GameObject` means `Instantiate` returns that component directly, and the Inspector only accepts prefabs that have it. `Instantiate(prefab, parent)` creates it as a child. `InstantiateAsync` (Unity 6) spreads the work of creating many objects over frames.

#### Object pooling

Instantiating and destroying objects every second (bullets, particles, enemies) creates garbage and CPU spikes. A **pool** keeps inactive instances and reuses them. Unity provides `ObjectPool<T>`:

```csharp
using UnityEngine.Pool;

public class BulletGun : MonoBehaviour
{
    [SerializeField] private Bullet bulletPrefab;
    private ObjectPool<Bullet> _pool;

    void Awake()
    {
        _pool = new ObjectPool<Bullet>(
            createFunc: () => { var b = Instantiate(bulletPrefab); b.Pool = _pool; return b; },
            actionOnGet: b => b.gameObject.SetActive(true),
            actionOnRelease: b => b.gameObject.SetActive(false),
            actionOnDestroy: b => Destroy(b.gameObject),
            defaultCapacity: 20, maxSize: 100);
    }

    public void Fire()
    {
        Bullet b = _pool.Get();
        b.transform.SetPositionAndRotation(transform.position, transform.rotation);
        b.Launch();
    }
}

public class Bullet : MonoBehaviour
{
    public IObjectPool<Bullet> Pool { get; set; }
    private float _life;

    public void Launch() => _life = 2f;
    void Update()
    {
        transform.position += transform.forward * 30f * Time.deltaTime;
        if ((_life -= Time.deltaTime) <= 0) Pool.Release(this);        // instead of Destroy
    }
}
```

Pooled objects must **reset their state** when reused (`Launch` resets `_life`), because `Awake` and `Start` don't run again.

#### Try it

1. Make an `Enemy` prefab, then a red `FastEnemy` variant with a higher speed. Change the base prefab's scale and watch both update.
2. Write a spawner that spawns enemies at random points every two seconds, up to a maximum alive at once.
3. Pool the bullets of a gun and compare the Profiler's GC Alloc column with and without the pool (see lesson 18).

#### Recap

- Prefabs are reusable GameObject templates; instances stay linked and can override values.
- Variants inherit from a base prefab; nested prefabs compose.
- `Instantiate` clones a prefab; reference prefabs by component type to get that component back.
- Pool frequently spawned objects with `ObjectPool<T>` and reset their state on reuse.

<a id="lesson-10"></a>
### Lesson 10 — ScriptableObjects and game data

**Goal:** store game data and configuration in ScriptableObject assets, separate from scenes and behaviour.

#### What a ScriptableObject is

A `ScriptableObject` is a class whose instances are **assets** in the project rather than components in a scene. It's the standard way to hold data shared by many objects: weapon stats, enemy types, level definitions, dialogue, item databases, settings.

```csharp
using UnityEngine;

[CreateAssetMenu(fileName = "Weapon", menuName = "Game/Weapon")]
public class WeaponData : ScriptableObject
{
    public string displayName = "Pistol";
    [Min(0)] public int damage = 10;
    [Min(0.01f)] public float fireInterval = 0.25f;
    public Bullet projectilePrefab;
    public AudioClip fireSound;
    [TextArea] public string description;
}
```

In the Project window: **Create › Game › Weapon**, then fill in values in the Inspector. Make one asset per weapon. Components reference them:

```csharp
public class Gun : MonoBehaviour
{
    [SerializeField] private WeaponData weapon;
    private float _cooldown;

    public void TryFire()
    {
        if (_cooldown > 0) return;
        _cooldown = weapon.fireInterval;
        // spawn weapon.projectilePrefab, play weapon.fireSound, apply weapon.damage...
    }
}
```

#### Why use them

- **Designers edit data without touching code or scenes**, and changes don't create merge conflicts in scene files.
- **Shared, not duplicated**: a hundred enemies reference one `EnemyData` asset instead of each storing its own copy of every value.
- **Swappable**: changing the `weapon` field switches the whole weapon definition.
- They can hold methods, so they can also act as **strategies** (an `AttackPattern` asset with a virtual `Execute` method) or **event channels** (lesson 14).

#### Runtime changes

> [!WARNING]
> In the editor, changes a script makes to a ScriptableObject asset during Play mode **persist after you stop**, because you modified the asset itself. In a build they're lost on quit. Treat ScriptableObject assets as read-only data at runtime. For per-instance state (current ammo), copy values into the component, or create a runtime copy with `Instantiate(weaponData)`.

#### Serializable classes and lists

For nested data inside a ScriptableObject or component, use `[System.Serializable]` classes or structs:

```csharp
[System.Serializable]
public struct Wave
{
    public EnemyData enemy;
    public int count;
    public float delay;
}

[CreateAssetMenu(menuName = "Game/Level")]
public class LevelData : ScriptableObject
{
    public string levelName;
    public List<Wave> waves = new();
}
```

`[SerializeReference]` serializes a field polymorphically (an interface or base-class field holding different subclasses), which normal serialization can't do.

#### Try it

1. Create `EnemyData` with health, speed and a colour. Make three enemy types as assets and an `Enemy` component that reads them.
2. Make a `LevelData` asset with a list of waves and a spawner that plays through them.
3. Modify a ScriptableObject from a script in Play mode and confirm the change survives stopping. Then fix it with a runtime copy.

#### Recap

- ScriptableObjects are data assets created with `[CreateAssetMenu]` and referenced from components.
- They separate data from behaviour and scenes, avoid duplication and reduce merge conflicts.
- Play-mode changes to them persist in the editor; treat them as read-only at runtime.
- Nest data with `[System.Serializable]` types; use `[SerializeReference]` for polymorphic fields.

<a id="lesson-11"></a>
### Lesson 11 — User interface

**Goal:** build a HUD and a menu, knowing when to use uGUI and when to use UI Toolkit.

#### Two UI systems

| | **uGUI** (Unity UI) | **UI Toolkit** |
|---|---|---|
| Model | GameObjects with `RectTransform`s on a `Canvas` | A tree of visual elements, styled with USS (CSS-like) and laid out with flexbox |
| Authoring | Scene view, Inspector | UI Builder, UXML files |
| Best for | world-space UI, heavily animated UI, existing projects | menus, HUDs, editor tools, data-heavy screens |
| Text | TextMeshPro (`TMP_Text`) | built-in text with TextCore |

Both are supported in Unity 6. UI Toolkit is Unity's recommended system for new runtime UI and the only one for editor extensions; uGUI remains the better fit for UI in the 3D world (health bars above enemies) and when you need Animator-driven UI. This lesson shows each briefly.

#### A HUD with uGUI

1. **GameObject › UI › Canvas** (an EventSystem is added too). Set the Canvas Scaler to **Scale With Screen Size** (reference 1920×1080) so it adapts to resolutions.
2. Add **UI › Text - TextMeshPro** for the score and **UI › Slider** for health. Use **anchors** (the anchor presets in the RectTransform) to pin the score to the top-left corner.

```csharp
using TMPro;
using UnityEngine;
using UnityEngine.UI;

public class Hud : MonoBehaviour
{
    [SerializeField] private TMP_Text scoreText;
    [SerializeField] private Slider healthBar;
    [SerializeField] private Button pauseButton;

    void OnEnable() => pauseButton.onClick.AddListener(Pause);
    void OnDisable() => pauseButton.onClick.RemoveListener(Pause);

    public void SetScore(int score) => scoreText.SetText("Score: {0}", score);   // no string allocation
    public void SetHealth(float fraction) => healthBar.value = fraction;
    private void Pause() => Time.timeScale = 0;
}
```

Update UI **when values change** (through events, lesson 14), not every frame: every change to a Canvas element marks the canvas for a rebuild. Split frequently changing elements onto their own Canvas.

#### A menu with UI Toolkit

Create a **UI Document** (GameObject › UI Toolkit › UI Document), then build `MainMenu.uxml` in the UI Builder:

```xml
<ui:UXML xmlns:ui="UnityEngine.UIElements">
    <ui:VisualElement class="menu">
        <ui:Label text="My Game" class="title" />
        <ui:Button name="play" text="Play" />
        <ui:Button name="quit" text="Quit" />
    </ui:VisualElement>
</ui:UXML>
```

```css
/* MainMenu.uss */
.menu { flex-grow: 1; align-items: center; justify-content: center; }
.title { font-size: 64px; color: rgb(255, 200, 0); margin-bottom: 40px; }
Button { width: 300px; height: 60px; font-size: 28px; }
Button:hover { background-color: rgb(80, 80, 80); }
```

```csharp
using UnityEngine;
using UnityEngine.UIElements;

public class MainMenu : MonoBehaviour
{
    void OnEnable()
    {
        var root = GetComponent<UIDocument>().rootVisualElement;
        root.Q<Button>("play").clicked += () => UnityEngine.SceneManagement.SceneManager.LoadScene("Level1");
        root.Q<Button>("quit").clicked += Application.Quit;
    }
}
```

`root.Q<T>("name")` queries an element by name (and `Q(className: "x")` by class). UI Toolkit also supports **data binding** to C# objects in Unity 6, so labels update automatically from your data.

#### Input for UI

The EventSystem (uGUI) and Panel Settings (UI Toolkit) use the Input System's `UI` action map for navigation with keyboard and gamepad. Set a first selected button so gamepad players can navigate menus.

#### Try it

1. Build a uGUI HUD with a score and a health bar, updated from a `ScoreKeeper` and `Health` component.
2. Build a main menu in UI Toolkit with Play and Quit buttons and a USS hover style.
3. Add a pause menu that sets `Time.timeScale = 0` and can be navigated with a gamepad.

#### Recap

- uGUI builds UI from GameObjects on a Canvas; UI Toolkit uses UXML, USS and flexbox.
- Use UI Toolkit for menus and screens, uGUI for world-space and Animator-driven UI.
- Anchor and scale uGUI for different resolutions; use TextMeshPro for text.
- Update UI when data changes, not every frame.

<a id="lesson-12"></a>
### Lesson 12 — Animation and the Animator

**Goal:** play and blend animations with an Animator Controller driven by parameters from code.

#### Clips, controllers and the Animator

- An **Animation Clip** records how properties change over time: bone rotations of a character, or any component property (a door's rotation, a light's intensity). Create one with **Window › Animation › Animation**, select an object and press record.
- An **Animator Controller** is a state machine of clips: states (Idle, Run, Jump), transitions between them, and **parameters** (floats, ints, bools, triggers) that drive the transitions.
- The **Animator** component on the GameObject plays a controller on that object (and its **Avatar** maps a humanoid rig, so animations can be shared between characters).

#### Driving it from code

```csharp
public class PlayerAnimation : MonoBehaviour
{
    private static readonly int SpeedId = Animator.StringToHash("Speed");     // hash once
    private static readonly int GroundedId = Animator.StringToHash("Grounded");
    private static readonly int JumpId = Animator.StringToHash("Jump");

    [SerializeField] private Animator animator;
    [SerializeField] private CharacterController controller;

    void Update()
    {
        var horizontal = new Vector3(controller.velocity.x, 0, controller.velocity.z);
        animator.SetFloat(SpeedId, horizontal.magnitude, 0.1f, Time.deltaTime);   // with damping
        animator.SetBool(GroundedId, controller.isGrounded);
    }

    public void PlayJump() => animator.SetTrigger(JumpId);
}
```

In the controller, a **Blend Tree** on the `Speed` parameter blends Idle, Walk and Run clips smoothly, and transitions use conditions like `Grounded == false`. Untick **Has Exit Time** on transitions that should happen immediately when their condition becomes true (a jump), and keep it for transitions that should wait for the clip to finish (an attack recovering to idle).

#### Root motion and animation events

- **Root motion**: the animation moves the character (the clip's root bone motion is applied to the Transform), giving feet that don't slide. Without it, code moves the character and animation only plays in place.
- **Animation events**: call a method on the GameObject at a specific frame of a clip (a footstep sound, the frame where a sword hit lands).

#### Simple animation in code

For UI and simple motion, you don't always need the Animator: tween in code or with a coroutine (lesson 13), or use an `AnimationCurve` field to shape motion:

```csharp
[SerializeField] private AnimationCurve bounce = AnimationCurve.EaseInOut(0, 0, 1, 1);
transform.localScale = Vector3.one * bounce.Evaluate(t);   // edit the curve in the Inspector
```

#### Try it

1. Animate a door opening with a recorded clip and trigger it from a trigger volume with `SetTrigger`.
2. Import a character with Idle, Walk and Run animations (the Starter Assets or Mixamo) and drive a blend tree from movement speed.
3. Add an animation event on a footstep frame that logs a message.

#### Recap

- Clips record property changes; an Animator Controller is a state machine of clips driven by parameters.
- Set parameters from code with hashed IDs (`Animator.StringToHash`).
- Blend trees mix clips by a parameter; "Has Exit Time" decides whether transitions wait.
- Root motion lets animation move the character; animation events call code at chosen frames.

## Part IV — Game systems

<a id="lesson-13"></a>
### Lesson 13 — Coroutines and async with Awaitable

**Goal:** write logic that spans several frames with coroutines and `async` methods.

#### Coroutines

A **coroutine** is a method that can pause and continue on a later frame. It returns `IEnumerator` and uses `yield` (lesson 12 of the C# track explains iterators):

```csharp
public class Blinker : MonoBehaviour
{
    [SerializeField] private Renderer body;

    public void StartBlink() => StartCoroutine(Blink(5, 0.1f));

    private IEnumerator Blink(int times, float interval)
    {
        for (int i = 0; i < times; i++)
        {
            body.enabled = false;
            yield return new WaitForSeconds(interval);    // pause; continue after `interval`
            body.enabled = true;
            yield return new WaitForSeconds(interval);
        }
    }
}
```

| `yield return` | Resumes |
|---|---|
| `null` | next frame, after `Update` |
| `new WaitForSeconds(t)` | after `t` scaled seconds |
| `new WaitForSecondsRealtime(t)` | after `t` real seconds (ignores `timeScale`) |
| `new WaitForFixedUpdate()` | after the next physics step |
| `new WaitForEndOfFrame()` | after rendering the frame |
| `new WaitUntil(() => cond)` | when the condition becomes true |
| `StartCoroutine(Other())` | when the other coroutine finishes |

`StopCoroutine(handle)` and `StopAllCoroutines()` stop them; coroutines also stop when their GameObject is deactivated or destroyed. Cache `WaitForSeconds` objects you yield often to avoid garbage.

#### async/await with Awaitable

Unity 6's `Awaitable` type lets you write the same logic with `async` methods, which can return values and use try/catch:

```csharp
public class Door : MonoBehaviour
{
    [SerializeField] private float openTime = 1f;

    public async Awaitable OpenAsync()
    {
        Quaternion start = transform.rotation;
        Quaternion end = start * Quaternion.Euler(0, 90, 0);
        for (float t = 0; t < openTime; t += Time.deltaTime)
        {
            transform.rotation = Quaternion.Slerp(start, end, t / openTime);
            await Awaitable.NextFrameAsync(destroyCancellationToken);   // stops if the door is destroyed
        }
        transform.rotation = end;
    }

    async void Start()                    // Unity event methods may be async
    {
        try
        {
            await Awaitable.WaitForSecondsAsync(2f, destroyCancellationToken);
            await OpenAsync();
        }
        catch (OperationCanceledException) { /* destroyed while waiting */ }
    }
}
```

| `await` | Resumes |
|---|---|
| `Awaitable.NextFrameAsync()` | next frame |
| `Awaitable.WaitForSecondsAsync(t)` | after `t` seconds |
| `Awaitable.FixedUpdateAsync()` | at the next physics step |
| `Awaitable.EndOfFrameAsync()` | after rendering |
| `Awaitable.BackgroundThreadAsync()` | continue on a thread-pool thread (no Unity API there!) |
| `Awaitable.MainThreadAsync()` | back on the main thread |
| `SceneManager.LoadSceneAsync(...)` | when the operation completes (AsyncOperations are awaitable) |

Unlike `Task`, `Awaitable` resumes on Unity's main thread and is pooled to avoid allocations. Pass `destroyCancellationToken` (a property of every MonoBehaviour) so the method stops when the object is destroyed; otherwise it keeps running and touches a destroyed object. An `Awaitable` instance can be awaited **only once**.

Unity APIs (Transforms, components, `Instantiate`) may only be used on the **main thread**. Use `BackgroundThreadAsync` for pure C# work like path computation or file parsing, then `MainThreadAsync` before touching the scene.

#### Coroutine or async?

Coroutines are simple, tied to their GameObject automatically, and everywhere in existing code and tutorials. `async` methods return values, compose, handle errors with try/catch, and can switch threads. New code can use either; be consistent within a project.

#### Try it

1. Write a coroutine that fades a light's intensity from 0 to 1 over two seconds, then back.
2. Rewrite it as an `async Awaitable` method using `destroyCancellationToken`, and destroy the object halfway to check it stops cleanly.
3. Compute something expensive (sum of a million random numbers) after `BackgroundThreadAsync`, then return to the main thread to display it.

#### Recap

- Coroutines (`IEnumerator` + `yield return`) pause logic across frames; start them with `StartCoroutine`.
- `async Awaitable` methods do the same with `await Awaitable.NextFrameAsync()` and friends, returning values and supporting try/catch.
- Pass `destroyCancellationToken` so async work stops with its object.
- Unity APIs are main-thread only; switch threads explicitly with `BackgroundThreadAsync` and `MainThreadAsync`.

<a id="lesson-14"></a>
### Lesson 14 — Events and communication between objects

**Goal:** let game objects talk to each other without tight coupling, using C# events, UnityEvents and ScriptableObject channels.

#### The problem

The player takes damage; the health bar, the camera shake, the sound system and the achievements tracker all need to know. If `Health` calls each of them directly, it must reference them all, and every new listener means editing `Health`. Events invert that: `Health` announces, listeners subscribe.

#### C# events

```csharp
public class Health : MonoBehaviour
{
    [SerializeField] private int max = 100;
    public int Current { get; private set; }

    public event Action<int, int> Changed;   // (current, max)
    public event Action Died;

    void Awake() => Current = max;

    public void TakeDamage(int amount)
    {
        if (Current <= 0) return;
        Current = Mathf.Max(0, Current - amount);
        Changed?.Invoke(Current, max);        // Action isn't a UnityEngine.Object, so ?. is fine
        if (Current == 0) Died?.Invoke();
    }
}

public class HealthBar : MonoBehaviour
{
    [SerializeField] private Health health;
    [SerializeField] private UnityEngine.UI.Slider slider;

    void OnEnable()  => health.Changed += UpdateBar;
    void OnDisable() => health.Changed -= UpdateBar;
    private void UpdateBar(int current, int max) => slider.value = (float)current / max;
}
```

Always unsubscribe in `OnDisable` (or `OnDestroy`): a destroyed listener left subscribed causes `MissingReferenceException`s and leaks.

#### UnityEvents

A `UnityEvent` is serializable, so listeners can be wired in the Inspector without code, which designers like:

```csharp
using UnityEngine.Events;

public class PressurePlate : MonoBehaviour
{
    [SerializeField] private UnityEvent onPressed;     // shows a list of target + method in the Inspector
    [SerializeField] private UnityEvent<float> onWeightChanged;

    void OnTriggerEnter(Collider other) => onPressed.Invoke();
}
```

Drag a door into the event's slot and pick `Door.Open`. UnityEvents are slower than C# events and hide connections from code search, so use them for scene wiring and C# events for code-to-code communication.

#### ScriptableObject event channels

For global events that cross scenes (game over, score changed), an event **channel** asset decouples publisher and listener completely: both reference the asset, neither references the other.

```csharp
[CreateAssetMenu(menuName = "Events/Int Event Channel")]
public class IntEventChannel : ScriptableObject
{
    public event Action<int> Raised;
    public void Raise(int value) => Raised?.Invoke(value);
}

public class ScoreKeeper : MonoBehaviour
{
    [SerializeField] private IntEventChannel scoreChanged;
    private int _score;
    public void Add(int points) { _score += points; scoreChanged.Raise(_score); }
}

public class ScoreLabel : MonoBehaviour
{
    [SerializeField] private IntEventChannel scoreChanged;
    [SerializeField] private TMPro.TMP_Text label;
    void OnEnable()  => scoreChanged.Raised += Show;
    void OnDisable() => scoreChanged.Raised -= Show;
    private void Show(int score) => label.SetText("{0}", score);
}
```

#### Singletons, carefully

A **singleton** (`GameManager.Instance`) is the quick way to reach global services:

```csharp
public class GameManager : MonoBehaviour
{
    public static GameManager Instance { get; private set; }
    void Awake()
    {
        if (Instance != null && Instance != this) { Destroy(gameObject); return; }
        Instance = this;
        DontDestroyOnLoad(gameObject);
    }
}
```

It's fine for a few true services (audio, save system), but every `Instance` call is a hidden dependency that makes testing and reuse harder. Prefer serialized references and events for gameplay objects.

#### Try it

1. Wire a `Health` component to a health bar, a damage sound and a "Game Over" screen using C# events only.
2. Make a pressure plate that opens a door through a `UnityEvent` configured in the Inspector.
3. Replace a `ScoreKeeper.Instance` singleton with an `IntEventChannel` asset.

#### Recap

- Events let an object announce changes without knowing its listeners.
- C# events for code; UnityEvents for wiring in the Inspector.
- ScriptableObject event channels decouple systems across scenes.
- Subscribe in `OnEnable`, unsubscribe in `OnDisable`.
- Use singletons sparingly, for true global services.

<a id="lesson-15"></a>
### Lesson 15 — Audio, particles and game feel

**Goal:** add sound, particle effects and the small touches ("juice") that make a game feel responsive.

#### Audio

- An **AudioClip** is a sound file (WAV, OGG, MP3).
- An **AudioSource** component plays clips at its position (3D) or globally (2D, Spatial Blend = 0).
- One **AudioListener** (usually on the camera) hears them.
- An **Audio Mixer** asset groups sources (Music, SFX, UI) with volumes and effects, and exposes parameters for a settings menu.

```csharp
public class Gun : MonoBehaviour
{
    [SerializeField] private AudioSource source;
    [SerializeField] private AudioClip[] shots;

    public void Fire()
    {
        source.pitch = Random.Range(0.95f, 1.05f);                // variation avoids repetition fatigue
        source.PlayOneShot(shots[Random.Range(0, shots.Length)]); // overlapping one-shots
    }
}

// Music volume from a settings slider (decibels are logarithmic):
mixer.SetFloat("MusicVolume", Mathf.Log10(Mathf.Max(sliderValue, 0.0001f)) * 20f);
```

Set long music files to **Streaming** load type and short effects to **Decompress On Load** in the import settings.

#### Particle systems

**GameObject › Effects › Particle System** creates an emitter. Its modules (Emission, Shape, Color over Lifetime, Size over Lifetime, Noise, Collision, Sub Emitters) build sparks, smoke, dust, magic and explosions without code. For many GPU-driven particles, **Visual Effect Graph** (a URP/HDRP package) handles millions.

```csharp
[SerializeField] private ParticleSystem hitEffect;

void OnCollisionEnter(Collision c)
{
    var contact = c.GetContact(0);
    hitEffect.transform.SetPositionAndRotation(contact.point, Quaternion.LookRotation(contact.normal));
    hitEffect.Emit(20);      // burst without restarting the system
}
```

#### Game feel

Small effects make actions feel powerful. A few classics:

| Technique | How |
|---|---|
| **Screen shake** | Offset the camera briefly; Cinemachine has an Impulse system for this |
| **Hit stop** | Freeze for 50–100 ms on a heavy hit: `Time.timeScale = 0` then restore with unscaled time |
| **Squash and stretch** | Scale the character briefly on landing and jumping |
| **Coyote time** | Allow jumping for ~0.1 s after leaving a ledge |
| **Jump buffering** | Remember a jump press ~0.1 s before landing |
| **Feedback on every action** | Sound + particles + animation for hits, pickups, UI clicks |

```csharp
private float _lastGroundedTime, _lastJumpPressedTime;
const float Coyote = 0.1f, Buffer = 0.1f;

void Update()
{
    if (IsGrounded()) _lastGroundedTime = Time.time;
    if (_jump.WasPressedThisFrame()) _lastJumpPressedTime = Time.time;

    if (Time.time - _lastJumpPressedTime <= Buffer && Time.time - _lastGroundedTime <= Coyote)
    {
        DoJump();
        _lastJumpPressedTime = _lastGroundedTime = -1f;   // consume both
    }
}

async Awaitable HitStop(float seconds)
{
    Time.timeScale = 0f;
    await Awaitable.WaitForSecondsAsync(seconds);   // scaled time would never pass; see the note
    Time.timeScale = 1f;
}
```

> [!NOTE]
> `WaitForSecondsAsync` uses scaled time, so with `timeScale = 0` it would never finish. For hit stop, use a very small time scale (0.01) or a loop over `NextFrameAsync` that counts `Time.unscaledDeltaTime`.

#### Try it

1. Give the player footstep sounds with random pitch, played from an animation event.
2. Add a hit effect (particles + sound + 0.08 s hit stop) when a bullet hits an enemy.
3. Add coyote time and jump buffering to your platformer and compare how it feels.

#### Recap

- AudioSources play clips, the AudioListener hears them, Audio Mixers group and control volume.
- Particle systems build effects from modules; VFX Graph handles very large GPU effects.
- Game feel comes from feedback: shake, hit stop, squash and stretch, sound on every action.
- Coyote time and jump buffering make controls feel fair.

<a id="lesson-16"></a>
### Lesson 16 — Scenes, saving and loading

**Goal:** move between scenes, keep objects alive across them, and save progress to disk.

#### Loading scenes

Add scenes to **File › Build Profiles** (the scene list) so they can be loaded by name or index:

```csharp
using UnityEngine.SceneManagement;

SceneManager.LoadScene("Level2");                                   // replaces the current scenes
SceneManager.LoadScene("UI", LoadSceneMode.Additive);              // adds on top
await SceneManager.LoadSceneAsync("Level3");                        // without freezing (awaitable)
await SceneManager.UnloadSceneAsync("UI");

var op = SceneManager.LoadSceneAsync("BigLevel");
op.allowSceneActivation = false;                                    // load, but wait before switching
while (op.progress < 0.9f) { loadingBar.value = op.progress / 0.9f; await Awaitable.NextFrameAsync(); }
op.allowSceneActivation = true;
```

Common structures: a **bootstrap** scene that loads managers once, then loads levels additively; or a persistent manager object marked with `DontDestroyOnLoad(gameObject)`. With additive scenes, `SceneManager.SetActiveScene` decides where new objects and lighting settings belong.

#### Saving with JSON

For anything beyond a couple of settings, serialise a plain data class to a file in `Application.persistentDataPath`:

```csharp
[System.Serializable]
public class SaveData
{
    public int level;
    public int coins;
    public Vector3 playerPosition;
    public List<string> unlockedItems = new();
}

public static class SaveSystem
{
    private static string PathFor(int slot) => System.IO.Path.Combine(Application.persistentDataPath, $"save{slot}.json");

    public static void Save(SaveData data, int slot = 0)
    {
        string json = JsonUtility.ToJson(data, prettyPrint: true);
        string path = PathFor(slot), temp = path + ".tmp";
        System.IO.File.WriteAllText(temp, json);          // write to a temp file first...
        System.IO.File.Copy(temp, path, overwrite: true); // ...then replace, so a crash can't corrupt the save
        System.IO.File.Delete(temp);
    }

    public static SaveData Load(int slot = 0)
    {
        string path = PathFor(slot);
        return System.IO.File.Exists(path)
            ? JsonUtility.FromJson<SaveData>(System.IO.File.ReadAllText(path))
            : new SaveData();
    }
}
```

`JsonUtility` is fast and handles Unity types like `Vector3`, but only serializes what the Inspector would (public or `[SerializeField]` fields, no dictionaries, no properties, no polymorphism). For richer needs, use **Newtonsoft Json** (the `com.unity.nuget.newtonsoft-json` package). Add a `version` field so future versions of the game can migrate old saves.

#### PlayerPrefs

`PlayerPrefs.SetInt("MusicVolume", 7); PlayerPrefs.Save();` stores small settings in the platform's preferences store. Don't use it for save games: it's not meant for large data and is easy to edit.

#### What to save

Save **state**, not objects: IDs and values (which enemies are dead, the player's position and inventory as item IDs), then rebuild the world from them on load. References to Unity objects can't be serialized to JSON; map them to stable IDs (a string ID on each `ItemData` asset).

#### Try it

1. Make a main menu scene and two level scenes; load the next level when the player reaches a goal trigger, with a loading screen.
2. Keep an `AudioManager` alive across scenes with `DontDestroyOnLoad`, and make sure only one exists.
3. Save coins, level and position to JSON on a key press and load them on start.

#### Recap

- Scenes must be in the build list; load them with `SceneManager`, additively or not, preferably async.
- `DontDestroyOnLoad` or a bootstrap scene keeps managers alive across scenes.
- Save plain data classes as JSON in `Application.persistentDataPath`, writing to a temp file first.
- `PlayerPrefs` is for small settings only. Save IDs and values, not object references.

## Part V — Shipping

<a id="lesson-17"></a>
### Lesson 17 — Cameras, lighting and URP basics

**Goal:** set up cameras with Cinemachine, light a scene, and understand the Universal Render Pipeline's main settings.

#### Cinemachine

The **Cinemachine** package builds camera behaviour from components instead of hand-written camera scripts. The real Camera gets a **CinemachineBrain**; you place **CinemachineCamera** objects that describe shots, and the brain blends between them.

1. **GameObject › Cinemachine › Targeted Cameras › Follow Camera** (third person) or **FreeLook Camera** (orbit with the mouse or right stick).
2. Set **Tracking Target** to the player. Add a **Rotation Composer** to keep the target framed and **Cinemachine Deoccluder** to avoid walls blocking the view.
3. Raise a different CinemachineCamera's **Priority** (or enable it) to cut or blend to it: cutscenes, aiming, boss intros.

Cinemachine 3 (the version for Unity 6) renamed several components from Cinemachine 2 tutorials (`CinemachineVirtualCamera` → `CinemachineCamera`, `Body`/`Aim` → Position Control/Rotation Control).

#### The render pipeline

Unity 6 has two scriptable render pipelines:

- **URP** (Universal): scalable from mobile to high-end PC and consoles; the default for most projects.
- **HDRP** (High Definition): high-end PC and console visuals, more expensive.

The **URP Asset** (in Project Settings › Graphics and Quality) controls rendering quality: render scale, MSAA, shadow distance and cascades, HDR, the rendering path (Forward, Forward+, Deferred). **Forward+** handles many real-time lights efficiently. Different Quality levels can use different URP Assets, which is how you offer Low/Medium/High settings.

#### Lighting

| Light | Use |
|---|---|
| **Directional** | the sun: parallel rays, one per scene usually |
| **Point** | a bulb: radiates in all directions within a range |
| **Spot** | a torch or stage light: a cone |
| **Area** | soft light from a rectangle (baked only in URP) |

Lights can be **Realtime** (computed every frame; moving objects and lights), **Baked** (precomputed into lightmaps; free at runtime but static), or **Mixed**. Bake with **Window › Rendering › Lighting** and mark static geometry as **Contribute GI**. Light Probes give baked lighting to moving objects; Reflection Probes give reflections. Unity 6 adds **Adaptive Probe Volumes**, which place probes automatically.

#### Materials and shaders

A **Material** is a shader plus its settings. URP's **Lit** shader is physically based: Base Map (colour), Metallic/Smoothness, Normal Map, Emission. **Shader Graph** builds custom shaders visually: dissolves, water, outlines.

```csharp
// Change a material property at runtime without creating a new material per object:
private static readonly int ColorId = Shader.PropertyToID("_BaseColor");
var block = new MaterialPropertyBlock();
renderer.GetPropertyBlock(block);
block.SetColor(ColorId, Color.red);
renderer.SetPropertyBlock(block);
```

Accessing `renderer.material` creates a **copy** of the material for that renderer (and breaks batching); use `sharedMaterial` to change the asset for everyone, or property blocks for per-object values.

#### Post-processing

Add a **Volume** (GameObject › Volume › Global Volume) with a profile containing Bloom, Color Adjustments, Tonemapping, Vignette, Depth of Field. Enable **Post Processing** on the camera.

#### Try it

1. Replace your camera script with a Cinemachine Follow Camera and add a second camera that blends in when the player enters a trigger.
2. Light a room with a baked directional light and a few mixed point lights; bake the lighting and compare frame rates.
3. Add a global volume with bloom and tonemapping, and an emissive material that glows.

#### Recap

- Cinemachine cameras describe shots; the brain on the real camera blends between them by priority.
- URP is the default scalable pipeline; the URP Asset holds quality settings.
- Lights are realtime, baked or mixed; probes light moving objects.
- Use property blocks or `sharedMaterial` to avoid accidental material copies.
- Volumes add post-processing such as bloom and tonemapping.

<a id="lesson-18"></a>
### Lesson 18 — Debugging, profiling and performance

**Goal:** debug scripts with breakpoints, find performance problems with the Profiler, and fix the common ones.

#### Debugging

- **Attach the IDE debugger**: in Visual Studio or Rider, "Attach to Unity", then press Play. Set breakpoints and inspect variables. The editor must be in **Debug mode** (the bug icon at the bottom-right of the editor), which slows scripts somewhat.
- **Debug.Log with context**: `Debug.Log("msg", this)` highlights the object when you click the message.
- **Gizmos** draw debug shapes in the Scene view:

```csharp
void OnDrawGizmosSelected()
{
    Gizmos.color = Color.yellow;
    Gizmos.DrawWireSphere(transform.position, detectionRadius);
}
```

- **Frame Debugger** (Window › Analysis) steps through every draw call of a frame.
- **Physics Debugger** visualises colliders and contacts.

#### The Profiler

**Window › Analysis › Profiler** records every frame: CPU time per system and per method, rendering, memory, physics, audio. Press Play, reproduce the slow moment, then click a spike.

- **CPU Usage** → **Hierarchy** view, sorted by **Total ms**: which methods cost the most. **GC Alloc** column: managed memory allocated per frame (aim for 0 in gameplay).
- **Timeline** view shows work on each thread (main, render, jobs).
- Profile **builds**, not just the editor: the editor itself adds overhead. Build with **Development Build** and **Autoconnect Profiler**, and profile on the target device (phones are far slower than your PC).
- **Memory Profiler** (package) takes snapshots to find leaks and large textures.

Frame budgets: 16.7 ms for 60 fps, 33.3 ms for 30 fps, 11.1 ms for 90 fps (VR).

#### Common problems and fixes

| Symptom | Likely cause | Fix |
|---|---|---|
| Spikes every few seconds, "GC.Collect" in the profiler | per-frame allocations (LINQ, string concatenation, `new` lists, closures, `GetComponents`) | cache, pool, reuse lists, `NonAlloc` APIs, incremental GC |
| Heavy `Update` on many objects | thousands of `MonoBehaviour.Update` calls | one manager updating a list; Jobs/Burst (deep dive) |
| `Find`, `GetComponent` in the hot path | repeated searches | cache references in `Awake` |
| Many draw calls / "SetPass calls" | many materials and objects | SRP Batcher (on by default in URP), GPU instancing, fewer materials, atlases, GPU Resident Drawer |
| Physics time high | too many colliders or mesh colliders, small fixed timestep | primitive colliders, layer matrix, larger timestep |
| UI time high | canvases rebuilt every frame | update on change, split canvases |

```csharp
// Before: allocates every frame
void Update()
{
    var enemies = FindObjectsByType<Enemy>(FindObjectsSortMode.None).Where(e => e.IsAlive).ToList();
    label.text = "Enemies: " + enemies.Count;
}

// After: no allocations; the registry is maintained by Enemy.OnEnable/OnDisable
void Update()
{
    int alive = 0;
    foreach (var e in EnemyRegistry.All) if (e.IsAlive) alive++;
    if (alive != _shown) { _shown = alive; label.SetText("Enemies: {0}", alive); }
}
```

#### Custom profiler markers

```csharp
using Unity.Profiling;
static readonly ProfilerMarker s_Pathfinding = new("AI.Pathfinding");

void Update()
{
    using (s_Pathfinding.Auto()) { ComputePaths(); }   // appears by name in the Profiler
}
```

#### Try it

1. Spawn 2 000 objects with a script that does `FindObjectsByType` and LINQ in `Update`. Profile it, note the ms and GC Alloc, then fix it and profile again.
2. Make a development build, connect the Profiler to it, and compare its numbers with the editor's.
3. Add a `ProfilerMarker` around your spawner logic and find it in the Hierarchy view.

#### Recap

- Attach your IDE's debugger for breakpoints; use Gizmos and the Frame Debugger to visualise.
- The Profiler shows where each frame's milliseconds go; watch the GC Alloc column.
- Profile development builds on target hardware, against a frame budget.
- Most problems are allocations, repeated searches, too many `Update`s, draw calls, or UI rebuilds.

<a id="lesson-19"></a>
### Lesson 19 — Testing with the Unity Test Framework

**Goal:** write Edit Mode and Play Mode tests with the Unity Test Framework, and design code that's easy to test.

#### Setup

The **Test Framework** package (installed by default) runs NUnit tests from **Window › General › Test Runner**. Tests live in their own **assembly**, defined by an Assembly Definition file:

1. Create a folder `Assets/Scripts` with an Assembly Definition `Game.asmdef` for your game code.
2. In the Test Runner, **Create EditMode Test Assembly Folder** (creates `Tests/EditMode` with a test `.asmdef`), and reference `Game` from it.

Assembly definitions also speed up compilation, because Unity only recompiles assemblies whose code changed.

#### Edit Mode tests

Run in the editor without entering Play mode: fast, for plain logic.

```csharp
// Game code: keep rules in plain C# classes, not MonoBehaviours
public class Inventory
{
    private readonly Dictionary<string, int> _items = new();
    public int Capacity { get; }
    public Inventory(int capacity) => Capacity = capacity;

    public bool TryAdd(string id, int count = 1)
    {
        if (_items.Values.Sum() + count > Capacity) return false;
        _items[id] = _items.GetValueOrDefault(id) + count;
        return true;
    }
    public int Count(string id) => _items.GetValueOrDefault(id);
}

// Tests/EditMode/InventoryTests.cs
using NUnit.Framework;

public class InventoryTests
{
    [Test]
    public void AddingItemsIncreasesCount()
    {
        var inv = new Inventory(capacity: 10);
        Assert.IsTrue(inv.TryAdd("potion", 3));
        Assert.AreEqual(3, inv.Count("potion"));
    }

    [TestCase(10, 11, false)]
    [TestCase(10, 10, true)]
    public void RespectsCapacity(int capacity, int adding, bool expected) =>
        Assert.AreEqual(expected, new Inventory(capacity).TryAdd("rock", adding));
}
```

#### Play Mode tests

Run the game loop, for behaviour that needs frames, physics or scenes. They're coroutines (`[UnityTest]` returning `IEnumerator`):

```csharp
using System.Collections;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.TestTools;

public class FallingTests
{
    [UnityTest]
    public IEnumerator RigidbodyFallsUnderGravity()
    {
        var go = GameObject.CreatePrimitive(PrimitiveType.Cube);
        go.AddComponent<Rigidbody>();
        float startY = go.transform.position.y;

        yield return new WaitForSeconds(0.5f);

        Assert.Less(go.transform.position.y, startY);
        Object.Destroy(go);
    }

    [UnityTest]
    public IEnumerator HealthReportsDeath()
    {
        var health = new GameObject().AddComponent<Health>();
        bool died = false;
        health.Died += () => died = true;
        yield return null;                    // let Awake/Start run
        health.TakeDamage(1000);
        Assert.IsTrue(died);
    }
}
```

`LogAssert.Expect(LogType.Error, "...")` asserts a log message; an unexpected `Debug.LogError` fails a test.

#### Testable design

- Keep game **rules** (damage formulas, inventory, scoring, state machines) in plain C# classes; MonoBehaviours become thin adapters that pass input in and apply results to the scene.
- Pass dependencies in (`Init(IRandom random)`, serialized references) instead of calling singletons.
- Run tests in CI from the command line: `Unity -batchmode -projectPath . -runTests -testPlatform EditMode -testResults results.xml`.

#### Try it

1. Move your inventory or score logic into a plain C# class and write Edit Mode tests for it.
2. Write a Play Mode test that spawns a coin and a player and checks the score increases when they overlap.
3. Run the Edit Mode tests from the command line.

#### Recap

- The Test Framework runs NUnit tests in the Test Runner; tests live in their own assembly definitions.
- Edit Mode tests are fast and test plain logic; Play Mode tests (`[UnityTest]`) run frames, physics and scenes.
- Keep rules in plain C# classes and MonoBehaviours thin.
- Tests can run headless in CI with `-batchmode -runTests`.

<a id="lesson-20"></a>
### Lesson 20 — Building and a final project

**Goal:** build your game for a platform, and combine the course into a small complete game.

#### Build Profiles

**File › Build Profiles** (Unity 6) lists platforms and lets you create profiles with their own scene lists and settings (a "Demo" profile, a "Steam" profile).

1. Add your scenes to the scene list in order (index 0 loads first).
2. Select the platform and **Switch Platform** (re-imports assets for it).
3. **Player Settings**: company and product name, icon, resolution, bundle identifier (mobile), scripting backend.
4. **Build** or **Build And Run**.

| Setting | Options |
|---|---|
| Scripting backend | **Mono** (JIT, fast iteration, desktop only) or **IL2CPP** (C# → C++ → native; required on iOS, consoles and WebGL, faster at runtime) |
| Managed stripping level | removes unused code; with IL2CPP, reflection on stripped types breaks (`link.xml` preserves them) |
| Development Build | enables the Profiler, debugging and on-screen errors |

#### The final project: Coin Rush

A small 3D game that uses every part of the course:

| Feature | Lessons |
|---|---|
| A ball the player rolls with the Input System and physics, camera-relative | 05–07 |
| Coins (trigger colliders) to collect, moving hazards (kinematic platforms) | 08, 09 |
| Level definitions (`LevelData` with time limit and coin count) as ScriptableObjects | 10 |
| HUD with score and timer; UI Toolkit main menu and pause menu | 11 |
| A countdown and "level complete" sequence with `async Awaitable` | 13 |
| Events: coin collected → score, sound, particles, HUD | 14, 15 |
| Three scenes loaded additively over a bootstrap scene; best times saved to JSON | 16 |
| Cinemachine follow camera, baked lighting, bloom | 17 |
| Pooled particle effects, zero GC Alloc during play | 18 |
| Edit Mode tests for scoring and timer rules | 19 |

The core of the level logic:

```csharp
public class LevelController : MonoBehaviour
{
    [SerializeField] private LevelData level;
    [SerializeField] private IntEventChannel coinCollected;
    [SerializeField] private Hud hud;

    private readonly LevelRules _rules = new();      // plain C#, unit tested

    async void Start()
    {
        _rules.Begin(level.coinCount, level.timeLimit);
        for (int i = 3; i > 0; i--)
        {
            hud.ShowCountdown(i);
            await Awaitable.WaitForSecondsAsync(1f, destroyCancellationToken);
        }
        hud.ShowCountdown(0);
        _rules.Start();
    }

    void OnEnable() => coinCollected.Raised += OnCoin;
    void OnDisable() => coinCollected.Raised -= OnCoin;

    void Update()
    {
        if (!_rules.Running) return;
        _rules.Tick(Time.deltaTime);
        hud.SetTime(_rules.TimeLeft);
        if (_rules.State == LevelState.Lost) _ = EndAsync(won: false);
    }

    private void OnCoin(int _)
    {
        _rules.CollectCoin();
        hud.SetCoins(_rules.Collected, level.coinCount);
        if (_rules.State == LevelState.Won) _ = EndAsync(won: true);
    }

    private async Awaitable EndAsync(bool won)
    {
        hud.ShowResult(won, _rules.Elapsed);
        if (won) SaveSystem.RecordBestTime(level.name, _rules.Elapsed);
        await Awaitable.WaitForSecondsAsync(2f, destroyCancellationToken);
        await SceneManager.LoadSceneAsync(won ? level.nextScene : gameObject.scene.name);
    }
}
```

`LevelRules` holds the timer, coin count and win/lose state with no Unity dependencies, so Edit Mode tests can check every rule ("collecting the last coin wins", "running out of time loses", "collecting after losing does nothing") in milliseconds.

#### Where to go next

- **Unity Learn** pathways (Junior Programmer, Creative Core) for more guided projects.
- **2D**: Tilemaps, the 2D Animation and Sprite Shape packages, and 2D lights in URP.
- **Multiplayer**: Netcode for GameObjects and Multiplayer Services.
- **Large worlds and many objects**: the **Deep Dive** track covers the Job System, Burst and ECS.
- **Interviews**: the **Interview** track collects the questions studios ask.

#### Try it

1. Build Coin Rush (or your own small game) with at least three levels, a menu and saved best times.
2. Make a development build for your computer, profile it, and fix anything above budget.
3. Switch the scripting backend to IL2CPP, build again and compare build time, size and performance.

#### Recap

- Build Profiles hold platforms, scene lists and settings; Player Settings name and configure the app.
- Mono builds fast; IL2CPP compiles to native code and is required on many platforms.
- Strip unused code carefully when you use reflection.
- A small finished game teaches more than a large unfinished one: scope down, then polish.

## References

- [Unity Manual](https://docs.unity3d.com/Manual/index.html) and [Scripting API](https://docs.unity3d.com/ScriptReference/index.html)
- [Unity Learn](https://learn.unity.com/): free courses and project tutorials.
- [Input System documentation](https://docs.unity3d.com/Packages/com.unity.inputsystem@latest)
- [Cinemachine documentation](https://docs.unity3d.com/Packages/com.unity.cinemachine@latest)
- [Universal Render Pipeline documentation](https://docs.unity3d.com/Packages/com.unity.render-pipelines.universal@latest)
- [Unity Test Framework](https://docs.unity3d.com/Packages/com.unity.test-framework@latest)
- *Game Programming Patterns* by Robert Nystrom ([free online](https://gameprogrammingpatterns.com/)).
