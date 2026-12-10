# Unity Cheat Sheet

Scripting API, editor workflow and tooling on one page, for quick lookup while you build. Targets **Unity 6** (6000.x, 6.3 LTS and later), URP and the Input System.

Legend: `// →` shows a result. **Gotcha:** marks a common mistake.

## Contents

- [Part I — Scripting basics](#part-i-scripting-basics): MonoBehaviour lifecycle, GameObjects and components, serialization, Transform and math, time
- [Part II — Gameplay](#part-ii-gameplay): input, physics, queries, prefabs and pooling, ScriptableObjects, coroutines and Awaitable, events
- [Part III — Presentation](#part-iii-presentation): UI, animation, audio, rendering and materials, cameras
- [Part IV — Project and performance](#part-iv-project-and-performance): scenes and saving, editor scripting, profiling and optimisation, Jobs/Burst/ECS, builds, testing

## Part I — Scripting basics

### 1. MonoBehaviour lifecycle

| Order | Method | Notes |
|---|---|---|
| 1 | `Awake()` | once on load, even if disabled; cache own components |
| 2 | `OnEnable()` | every enable; subscribe to events |
| 3 | `Start()` | once before first Update, if enabled; reference other objects |
| per step | `FixedUpdate()` | fixed rate (`Time.fixedDeltaTime`, default 0.02 s); physics |
| per step | `OnTriggerXxx` / `OnCollisionXxx` | after the physics step |
| per frame | `Update()` | input, logic |
| per frame | `LateUpdate()` | cameras, follow logic |
| per frame | `OnGUI()`, `OnDrawGizmos()` | IMGUI and editor gizmos |
| end | `OnDisable()` | every disable; unsubscribe |
| end | `OnDestroy()` | destroyed or scene unloaded |
| app | `OnApplicationPause(bool)`, `OnApplicationFocus(bool)`, `OnApplicationQuit()` | mobile background, focus, quit |
| editor | `OnValidate()`, `Reset()` | Inspector value changed; component added/reset |

`[DefaultExecutionOrder(-100)]` runs a class's events earlier. `[ExecuteAlways]` runs scripts in edit mode. Event methods can be `async void` (or `async Awaitable` for `Start`).

### 2. GameObjects and components

```csharp
gameObject  transform  name  tag  gameObject.layer
gameObject.SetActive(false);  gameObject.activeSelf  gameObject.activeInHierarchy
enabled = false;                                     // this component only
CompareTag("Player")                                 // not: tag == "Player" (allocates)

var rb = GetComponent<Rigidbody>();
if (TryGetComponent(out Health h)) h.TakeDamage(1);
GetComponentInChildren<Renderer>(includeInactive: true);
GetComponentInParent<Canvas>();
GetComponents<Collider>(list);                       // fills a reused List<T>
gameObject.AddComponent<AudioSource>();

var go = new GameObject("Empty", typeof(BoxCollider));
var clone = Instantiate(prefab, position, rotation, parent);
Destroy(go);  Destroy(go, 2f);  Destroy(this);  DestroyImmediate(go) // editor code only
DontDestroyOnLoad(gameObject);

FindFirstObjectByType<GameManager>();  FindAnyObjectByType<T>();
FindObjectsByType<Enemy>(FindObjectsSortMode.None);   // slow: not per frame
GameObject.FindWithTag("Player");  GameObject.FindGameObjectsWithTag("Enemy");
transform.Find("Child/Grandchild");                   // by path, relative

[RequireComponent(typeof(Rigidbody))]  [DisallowMultipleComponent]  [AddComponentMenu("Game/Health")]
```

**Gotcha:** destroyed objects compare `== null` via Unity's overload, but `?.`, `??` and `is null` don't use it. Use `if (obj)` or `obj != null` for Unity objects.

### 3. Serialization and the Inspector

```csharp
public int speed;                                      // serialized + visible
[SerializeField] private float jumpHeight = 2f;        // preferred
[HideInInspector] public int hidden;                   // serialized, not shown
[System.NonSerialized] public int notSaved;
[field: SerializeField] public int Lives { get; private set; } = 3;   // auto-property backing field

[Header("Combat")] [Space(10)] [Tooltip("Damage per hit")]
[Range(0, 100)] [Min(0)] [TextArea(3, 10)] [Multiline]
[ColorUsage(true, true)] [Delayed] [FormerlySerializedAs("oldName")]
[SerializeReference] public IAbility ability;          // polymorphic field
[ContextMenu("Reset Stats")] void ResetStats() { }     // component's ⋮ menu

[System.Serializable] public class Stats { public int hp; public float speed; }
```

Serializable: primitives, `string`, enums, Unity structs (`Vector3`, `Color`, `Rect`, `AnimationCurve`, `Gradient`, `LayerMask`), `UnityEngine.Object` references, `[Serializable]` classes/structs, arrays and `List<T>` of these. **Not**: dictionaries, properties (without `field:`), interfaces (without `[SerializeReference]`), `static`, multidimensional or nested collections, generic types other than `List<T>` (except closed generic `[Serializable]` types since 2020.1).

**Gotcha:** the scene's saved value overrides the code default; renaming a field loses data unless you add `[FormerlySerializedAs]`.

### 4. Transform and math

```csharp
transform.position  transform.localPosition  transform.rotation  transform.localRotation
transform.eulerAngles  transform.localScale  transform.lossyScale
transform.forward  transform.right  transform.up
transform.SetPositionAndRotation(p, r);
transform.Translate(Vector3.forward * d);            // local space by default
transform.Rotate(0, 90, 0);  transform.RotateAround(pivot, Vector3.up, 20 * dt);
transform.LookAt(target);  transform.LookAt(target, Vector3.up);
transform.TransformPoint(local)  transform.InverseTransformPoint(world)
transform.TransformDirection(dir)  transform.InverseTransformDirection(dir)
transform.SetParent(parent, worldPositionStays: false);
transform.parent  transform.childCount  transform.GetChild(0)  transform.GetSiblingIndex()
foreach (Transform child in transform) { }

Vector3.zero  .one  .up  .forward  .right   v.magnitude  v.sqrMagnitude  v.normalized
Vector3.Distance(a, b)  Vector3.Dot(a, b)  Vector3.Cross(a, b)  Vector3.Angle(a, b)  Vector3.SignedAngle(a, b, axis)
Vector3.Lerp(a, b, t)  Vector3.MoveTowards(a, b, maxDelta)  Vector3.SmoothDamp(a, b, ref vel, time)
Vector3.ProjectOnPlane(v, normal)  Vector3.Reflect(v, normal)  Vector3.Scale(a, b)  Vector3.ClampMagnitude(v, max)
Quaternion.identity  Quaternion.Euler(x, y, z)  Quaternion.LookRotation(forward, up)  Quaternion.AngleAxis(deg, axis)
Quaternion.Slerp(a, b, t)  Quaternion.RotateTowards(a, b, maxDeg)  Quaternion.Inverse(q)  q * v  q1 * q2
Quaternion.FromToRotation(from, to)  Quaternion.Angle(a, b)

Mathf.Clamp(v, min, max)  Mathf.Clamp01(t)  Mathf.Lerp(a, b, t)  Mathf.InverseLerp(a, b, v)
Mathf.SmoothStep  Mathf.SmoothDamp  Mathf.MoveTowards  Mathf.PingPong(t, len)  Mathf.Repeat(t, len)
Mathf.Approximately(a, b)  Mathf.Sign  Mathf.Abs  Mathf.Sqrt  Mathf.Pow  Mathf.Sin  Mathf.Atan2(y, x) * Mathf.Rad2Deg
Mathf.PerlinNoise(x, y)  Mathf.DeltaAngle(a, b)  Mathf.LerpAngle(a, b, t)
Random.Range(0, 10) // → int 0..9   Random.Range(0f, 1f) // → float, inclusive   Random.value
Random.insideUnitSphere  Random.insideUnitCircle  Random.onUnitSphere  Random.rotation  Random.InitState(seed)
```

**Gotcha:** `Random.Range(int, int)` excludes the max; the float overload includes it. Compare distances with `sqrMagnitude` to avoid a square root.

### 5. Time

```csharp
Time.deltaTime            // seconds since last frame (scaled); in FixedUpdate = fixedDeltaTime
Time.unscaledDeltaTime    // ignores timeScale (pause menus, UI)
Time.fixedDeltaTime       // physics step, default 0.02
Time.time  Time.unscaledTime  Time.realtimeSinceStartup  Time.frameCount
Time.timeScale = 0f;      // pause scaled time and FixedUpdate
Application.targetFrameRate = 60;  QualitySettings.vSyncCount = 1;
```

Frame-rate-independent smoothing: `a = Mathf.Lerp(a, b, 1 - Mathf.Exp(-sharpness * Time.deltaTime));`

## Part II — Gameplay

### 6. Input System

```csharp
using UnityEngine.InputSystem;

InputAction move = InputSystem.actions.FindAction("Player/Move");     // project-wide actions
Vector2 v = move.ReadValue<Vector2>();
InputAction jump = InputSystem.actions.FindAction("Player/Jump");
jump.WasPressedThisFrame()  jump.WasReleasedThisFrame()  jump.IsPressed()  jump.WasPerformedThisFrame()
jump.performed += ctx => Jump();  jump.canceled += ctx => { };  jump.started += ...
InputSystem.actions.FindActionMap("UI").Enable();  ...("Player").Disable();

[SerializeField] InputActionReference fireRef;   fireRef.action.ReadValue<float>();
var rebind = action.PerformInteractiveRebinding().OnComplete(op => op.Dispose()).Start();
string json = InputSystem.actions.SaveBindingOverridesAsJson();   // persist rebinds

Keyboard.current.spaceKey.wasPressedThisFrame   Keyboard.current[Key.W].isPressed
Mouse.current.position.ReadValue()   Mouse.current.leftButton.wasPressedThisFrame   Mouse.current.delta.ReadValue()
Gamepad.current?.buttonSouth.wasPressedThisFrame   Gamepad.current.leftStick.ReadValue()
Gamepad.current.SetMotorSpeeds(0.25f, 0.75f);   // rumble
Touchscreen.current.primaryTouch.position.ReadValue()
Cursor.lockState = CursorLockMode.Locked;  Cursor.visible = false;
```

Action types: **Value** (continuous: Move, Look), **Button** (Jump, Fire), **Pass Through** (every change, no disambiguation). Interactions: Hold, Tap, MultiTap, SlowTap, Press. Processors: Deadzone, Normalize, Invert, Scale. `PlayerInput` component: one per player, `SendMessages`/`Invoke Unity Events`/`Invoke C# Events` behaviours; `PlayerInputManager` for local multiplayer joining.

### 7. Physics

```csharp
Rigidbody rb;
rb.AddForce(f, ForceMode.Force | Acceleration | Impulse | VelocityChange);
rb.AddTorque(t);  rb.AddForceAtPosition(f, point);  rb.AddExplosionForce(power, center, radius, upwards);
rb.linearVelocity  rb.angularVelocity  rb.linearDamping  rb.angularDamping   // Unity 6 names
rb.MovePosition(p);  rb.MoveRotation(r);           // kinematic movement, in FixedUpdate
rb.isKinematic  rb.useGravity  rb.mass  rb.interpolation = RigidbodyInterpolation.Interpolate
rb.collisionDetectionMode = CollisionDetectionMode.ContinuousDynamic
rb.constraints = RigidbodyConstraints.FreezeRotationX | RigidbodyConstraints.FreezeRotationZ
rb.Sleep();  rb.WakeUp();  rb.IsSleeping()

void OnCollisionEnter(Collision c) { c.gameObject; c.collider; c.relativeVelocity; c.GetContact(0).point; c.impulse; }
void OnTriggerEnter(Collider other) { other.attachedRigidbody; }
// Stay / Exit variants; 2D: OnCollisionEnter2D(Collision2D), OnTriggerEnter2D(Collider2D)

CharacterController cc;  cc.Move(motion);  cc.isGrounded  cc.velocity  cc.SimpleMove(speed)
Physics.gravity = new Vector3(0, -20, 0);
Physics.IgnoreCollision(colA, colB);  Physics.IgnoreLayerCollision(8, 9);
Physics.simulationMode = SimulationMode.Script;  Physics.Simulate(dt);   // manual stepping
```

Events fire only if at least one object has a Rigidbody (triggers: kinematic is enough). Mesh colliders against mesh colliders need `Convex` on at least one if it's dynamic.

### 8. Physics queries

```csharp
Physics.Raycast(origin, dir, out RaycastHit hit, maxDistance, layerMask, QueryTriggerInteraction.Ignore)
hit.point  hit.normal  hit.distance  hit.collider  hit.transform  hit.rigidbody
Physics.Raycast(Camera.main.ScreenPointToRay(Mouse.current.position.ReadValue()), out hit)
Physics.SphereCast(origin, radius, dir, out hit, dist, mask)   CapsuleCast  BoxCast
Physics.RaycastNonAlloc(ray, hitsBuffer, dist, mask)            // returns count; reuse buffer
Physics.OverlapSphereNonAlloc(center, radius, colliderBuffer, mask)
Physics.OverlapBox(center, halfExtents, rotation, mask)  Physics.CheckSphere(center, radius, mask) // bool only
Physics.Linecast(a, b, out hit, mask)                           // line of sight
Physics2D.Raycast(origin, dir, dist, mask)  Physics2D.OverlapCircle(...)

int mask = LayerMask.GetMask("Ground", "Enemy");  int notPlayer = ~LayerMask.GetMask("Player");
[SerializeField] LayerMask groundMask;   LayerMask.NameToLayer("Water")
(mask & (1 << go.layer)) != 0                                   // is go's layer in mask?
Debug.DrawRay(origin, dir * dist, Color.red, 1f);  Debug.DrawLine(a, b);
```

### 9. Prefabs and pooling

```csharp
[SerializeField] Enemy enemyPrefab;
Enemy e = Instantiate(enemyPrefab, pos, rot);           // typed clone
Instantiate(prefab, parent, worldPositionStays: false);
var results = await InstantiateAsync(prefab, count: 50, pos, rot);   // Unity 6: spread over frames

using UnityEngine.Pool;
var pool = new ObjectPool<Bullet>(
    createFunc: () => Instantiate(bulletPrefab),
    actionOnGet: b => b.gameObject.SetActive(true),
    actionOnRelease: b => b.gameObject.SetActive(false),
    actionOnDestroy: b => Destroy(b.gameObject),
    collectionCheck: true, defaultCapacity: 32, maxSize: 256);
var b = pool.Get();  pool.Release(b);  pool.CountActive  pool.CountInactive
using (ListPool<int>.Get(out var tmp)) { }               // pooled temporary list
```

Prefab workflow: drag to Project to create; Overrides › Apply/Revert; Create › Prefab Variant; open with double-click (prefab mode); `PrefabUtility` in editor code.

### 10. ScriptableObjects

```csharp
[CreateAssetMenu(fileName = "NewEnemy", menuName = "Game/Enemy Data", order = 0)]
public class EnemyData : ScriptableObject
{
    public string id;
    public int maxHealth = 100;
    public float speed = 3f;
    public GameObject prefab;
    void OnValidate() { if (string.IsNullOrEmpty(id)) id = name; }
}

var runtimeCopy = Instantiate(enemyData);             // per-instance mutable copy
var created = ScriptableObject.CreateInstance<EnemyData>();
```

Uses: static data (stats, levels, items), configuration, event channels, runtime sets (a list of active enemies), strategy objects. **Gotcha:** Play-mode changes to SO assets persist in the editor but not in builds.

### 11. Coroutines and Awaitable

```csharp
Coroutine c = StartCoroutine(Routine());  StopCoroutine(c);  StopAllCoroutines();
IEnumerator Routine()
{
    yield return null;                                    // next frame
    yield return new WaitForSeconds(1f);                  // scaled
    yield return new WaitForSecondsRealtime(1f);
    yield return new WaitForFixedUpdate();
    yield return new WaitForEndOfFrame();
    yield return new WaitUntil(() => ready);  yield return new WaitWhile(() => busy);
    yield return StartCoroutine(Other());                 // wait for another
    yield return SceneManager.LoadSceneAsync("Level");    // AsyncOperation
}
static readonly WaitForSeconds Wait1 = new(1f);           // cache to avoid allocations

async Awaitable DoAsync()
{
    await Awaitable.NextFrameAsync(destroyCancellationToken);
    await Awaitable.WaitForSecondsAsync(1f, destroyCancellationToken);
    await Awaitable.FixedUpdateAsync();  await Awaitable.EndOfFrameAsync();
    await Awaitable.BackgroundThreadAsync();   /* no Unity API here */   await Awaitable.MainThreadAsync();
    await SceneManager.LoadSceneAsync("Level");
    var handle = Resources.LoadAsync<Texture2D>("tex"); await handle;
}
async Awaitable<int> ComputeAsync() { await Awaitable.NextFrameAsync(); return 42; }
var source = new AwaitableCompletionSource<bool>();  source.SetResult(true);  await source.Awaitable;
```

**Gotcha:** an `Awaitable` may be awaited only once (it's pooled). Coroutines stop when their GameObject is disabled; async methods don't, so pass `destroyCancellationToken` (or `Application.exitCancellationToken`).

### 12. Events and messaging

```csharp
public event Action<int> HealthChanged;      HealthChanged?.Invoke(hp);
[SerializeField] UnityEvent onOpened;          onOpened.Invoke();  onOpened.AddListener(Foo);  onOpened.RemoveListener(Foo);
[SerializeField] UnityEvent<int> onScore;      // generic UnityEvent<T0..T3>

// ScriptableObject event channel
[CreateAssetMenu] public class VoidEventChannel : ScriptableObject
{ public event Action Raised; public void Raise() => Raised?.Invoke(); }

SendMessage("OnHit", 10, SendMessageOptions.DontRequireReceiver);   // reflection-based; avoid in hot code
BroadcastMessage("Reset");
ExecuteEvents.Execute<IPointerClickHandler>(go, data, ExecuteEvents.pointerClickHandler);   // uGUI event interfaces
```

Pattern: subscribe in `OnEnable`, unsubscribe in `OnDisable`.

## Part III — Presentation

### 13. UI

**uGUI**

```csharp
using UnityEngine.UI;  using TMPro;
[SerializeField] TMP_Text label;   label.text = "Hi";   label.SetText("Score {0}", score);   // no alloc
[SerializeField] Image fill;       fill.fillAmount = 0.5f;   fill.sprite = icon;   fill.color = Color.red;
[SerializeField] Button button;    button.onClick.AddListener(OnClick);   button.interactable = false;
[SerializeField] Slider slider;    slider.onValueChanged.AddListener(v => { });
[SerializeField] Toggle toggle;    [SerializeField] TMP_InputField input;   [SerializeField] TMP_Dropdown dropdown;
CanvasGroup group;  group.alpha = 0;  group.interactable = false;  group.blocksRaycasts = false;
EventSystem.current.SetSelectedGameObject(firstButton.gameObject);       // gamepad focus
EventSystem.current.IsPointerOverGameObject()                           // click over UI?
RectTransform rt;  rt.anchoredPosition  rt.sizeDelta  rt.anchorMin/anchorMax  rt.pivot
RectTransformUtility.ScreenPointToLocalPointInRectangle(rt, screenPos, cam, out Vector2 local);
```

Canvas render modes: Screen Space – Overlay, Screen Space – Camera, World Space. Canvas Scaler: Scale With Screen Size. Layout: `HorizontalLayoutGroup`, `VerticalLayoutGroup`, `GridLayoutGroup`, `ContentSizeFitter`, `LayoutElement`. Pointer interfaces: `IPointerClickHandler`, `IPointerEnterHandler`, `IDragHandler`, `IBeginDragHandler`, `IDropHandler`.

**UI Toolkit**

```csharp
using UnityEngine.UIElements;
var root = GetComponent<UIDocument>().rootVisualElement;
var play = root.Q<Button>("play");   play.clicked += Play;
var label = root.Q<Label>("score");  label.text = "10";
root.Q<VisualElement>(className: "panel").style.display = DisplayStyle.None;
root.Query<Button>().ForEach(b => b.RegisterCallback<ClickEvent>(e => Click()));
element.AddToClassList("highlight");  element.RemoveFromClassList("highlight");  element.EnableInClassList("on", isOn);
var bar = root.Q<ProgressBar>("hp");  bar.value = 75;
element.style.width = Length.Percent(50);  element.style.backgroundColor = Color.black;
element.dataSource = playerStats;    // runtime data binding (Unity 6) with bindings set in UI Builder
```

USS: `.class`, `#name`, `Type`, `:hover`, `:active`, `:focus`, `:checked`; flexbox properties (`flex-direction`, `justify-content`, `align-items`, `flex-grow`); `transition-duration` for animated styles; variables `--main-color: #ff0; color: var(--main-color);`.

### 14. Animation

```csharp
static readonly int SpeedId = Animator.StringToHash("Speed");
animator.SetFloat(SpeedId, v);  animator.SetFloat(SpeedId, v, dampTime: 0.1f, Time.deltaTime);
animator.SetBool(id, b);  animator.SetInteger(id, i);  animator.SetTrigger(id);  animator.ResetTrigger(id);
animator.Play("Attack");  animator.CrossFade("Run", 0.2f);  animator.CrossFadeInFixedTime(hash, 0.1f);
animator.GetCurrentAnimatorStateInfo(0).IsName("Idle")  .normalizedTime  .IsTag("Attack")
animator.SetLayerWeight(1, 0.5f);  animator.speed = 2f;  animator.applyRootMotion = true;
animator.runtimeAnimatorController = overrideController;
void OnAnimatorMove() { transform.position += animator.deltaPosition; }   // custom root motion
void OnAnimatorIK(int layer) { animator.SetIKPosition(AvatarIKGoal.RightHand, target.position); animator.SetIKPositionWeight(AvatarIKGoal.RightHand, 1); }
public void Footstep() { }  // called by an Animation Event with the same name
AnimationCurve curve;  curve.Evaluate(t);   Gradient g;  g.Evaluate(t);
```

Controller pieces: states, transitions (conditions, Has Exit Time, transition duration, interruption source), parameters, layers (with avatar masks), blend trees (1D, 2D Freeform), sub-state machines, `StateMachineBehaviour` scripts on states. Timeline (package) sequences cutscenes; Animation Rigging (package) adds runtime IK constraints.

### 15. Audio

```csharp
AudioSource src;
src.clip = clip; src.Play(); src.Stop(); src.Pause(); src.UnPause();
src.PlayOneShot(clip, volumeScale);  src.PlayScheduled(AudioSettings.dspTime + 0.5);
src.volume  src.pitch  src.loop  src.spatialBlend = 1f /* 3D */  src.isPlaying  src.time
AudioSource.PlayClipAtPoint(clip, position);          // creates a temporary object
mixer.SetFloat("MusicVolume", Mathf.Log10(Mathf.Max(linear, 0.0001f)) * 20f);   // exposed parameter, dB
mixerSnapshot.TransitionTo(0.5f);
AudioListener.pause = true;  AudioListener.volume = 0.5f;
```

Import settings: Load Type (Decompress On Load for short SFX, Compressed In Memory, Streaming for music), Compression Format (Vorbis, ADPCM, PCM), Force To Mono, Preload Audio Data.

### 16. Rendering, materials and lighting

```csharp
Renderer r;  r.material /* instance copy! */  r.sharedMaterial  r.materials  r.enabled  r.bounds
r.shadowCastingMode = ShadowCastingMode.Off;  r.isVisible  void OnBecameVisible() { }
static readonly int BaseColor = Shader.PropertyToID("_BaseColor");
var mpb = new MaterialPropertyBlock();  r.GetPropertyBlock(mpb);  mpb.SetColor(BaseColor, c);  r.SetPropertyBlock(mpb);
material.SetFloat("_Smoothness", 0.5f);  material.EnableKeyword("_EMISSION");  material.SetColor("_EmissionColor", c * 4f);
Shader.SetGlobalFloat("_WindStrength", 1f);
Graphics.RenderMeshInstanced(renderParams, mesh, 0, matrices);   // draw many without GameObjects
Light l;  l.intensity  l.color  l.range  l.type  l.shadows = LightShadows.Soft
QualitySettings.SetQualityLevel(2, applyExpensiveChanges: true);
var urp = (UniversalRenderPipelineAsset)GraphicsSettings.currentRenderPipeline;  urp.renderScale = 0.8f;
var volume = GetComponent<Volume>();  if (volume.profile.TryGet(out Bloom bloom)) bloom.intensity.value = 2f;
```

URP properties: `_BaseColor`, `_BaseMap`, `_Metallic`, `_Smoothness`, `_BumpMap`, `_EmissionColor`. Lighting modes: Realtime, Mixed, Baked; Light Probes / Adaptive Probe Volumes for dynamic objects; Reflection Probes. Batching: SRP Batcher (default), GPU instancing, static batching, GPU Resident Drawer (Unity 6, large scenes).

### 17. Cameras

```csharp
Camera cam = Camera.main;                              // cached by Unity 6; still prefer a reference
cam.ScreenToWorldPoint(new Vector3(x, y, distance));  cam.WorldToScreenPoint(worldPos);
cam.ScreenPointToRay(screenPos);  cam.ViewportToWorldPoint(new Vector3(0.5f, 0.5f, 10));
cam.fieldOfView  cam.orthographic  cam.orthographicSize  cam.cullingMask = LayerMask.GetMask("Default", "UI");
GeometryUtility.TestPlanesAABB(GeometryUtility.CalculateFrustumPlanes(cam), bounds)   // on screen?

using Unity.Cinemachine;                               // Cinemachine 3
CinemachineCamera vcam;  vcam.Follow = player;  vcam.LookAt = player;  vcam.Priority = 20;
vcam.Lens.FieldOfView = 50;  GetComponent<CinemachineImpulseSource>().GenerateImpulse();
```

Cinemachine 3 components: Follow, Orbital Follow, Third Person Follow (Position Control); Rotation Composer, Hard Look At, Pan Tilt (Rotation Control); Deoccluder, Confiner 2D/3D, Input Axis Controller (extensions). Brain blends by priority and enabled state.

## Part IV — Project and performance

### 18. Scenes and saving

```csharp
using UnityEngine.SceneManagement;
SceneManager.LoadScene("Menu");  SceneManager.LoadScene(1);  SceneManager.LoadScene("HUD", LoadSceneMode.Additive);
var op = SceneManager.LoadSceneAsync("Level");  op.allowSceneActivation = false;  op.progress // 0..0.9 while waiting
await SceneManager.UnloadSceneAsync("HUD");
SceneManager.GetActiveScene().name  SceneManager.SetActiveScene(scene)  SceneManager.sceneLoaded += OnLoaded;
SceneManager.MoveGameObjectToScene(go, scene);

string path = Path.Combine(Application.persistentDataPath, "save.json");
string json = JsonUtility.ToJson(data, true);   JsonUtility.FromJson<SaveData>(json);   JsonUtility.FromJsonOverwrite(json, obj);
File.WriteAllText(path, json);  File.ReadAllText(path);
PlayerPrefs.SetInt("vol", 5);  PlayerPrefs.GetInt("vol", 10);  PlayerPrefs.HasKey("vol");  PlayerPrefs.Save();
Application.dataPath  Application.streamingAssetsPath  Application.temporaryCachePath
Resources.Load<Sprite>("Icons/sword");   // from Assets/**/Resources/ (avoid for large projects)
// Addressables: var h = Addressables.LoadAssetAsync<GameObject>("enemy"); await h.Task; Addressables.Release(h);
```

### 19. Editor scripting

```csharp
#if UNITY_EDITOR
using UnityEditor;
#endif

[CustomEditor(typeof(Spawner))]
public class SpawnerEditor : Editor
{
    public override void OnInspectorGUI()
    {
        DrawDefaultInspector();
        if (GUILayout.Button("Spawn Now")) ((Spawner)target).SpawnOne();
    }
}

[CustomPropertyDrawer(typeof(RangeInt))] public class RangeIntDrawer : PropertyDrawer { /* CreatePropertyGUI (UI Toolkit) */ }

public class Tools
{
    [MenuItem("Tools/Select All Enemies %#e")]           // Ctrl/Cmd+Shift+E
    static void SelectEnemies() => Selection.objects = Object.FindObjectsByType<Enemy>(FindObjectsSortMode.None).Select(e => e.gameObject).ToArray();
}

EditorUtility.SetDirty(obj);  Undo.RecordObject(obj, "Change");  AssetDatabase.CreateAsset(so, "Assets/Data/x.asset");
AssetDatabase.FindAssets("t:EnemyData")  AssetDatabase.LoadAssetAtPath<T>(path)  AssetDatabase.SaveAssets()
EditorWindow.GetWindow<MyWindow>("Title");   Handles.DrawWireDisc(pos, Vector3.up, r);   // in OnSceneGUI
```

Editor code lives in an `Editor` folder or an editor-only assembly definition; it's stripped from builds.

### 20. Profiling and optimisation

| Tool | Use |
|---|---|
| Profiler (CPU, GPU, Memory, Rendering, Physics, Audio modules) | per-frame time and GC Alloc; Hierarchy and Timeline views |
| Profile Analyzer (package) | compare captures, find median frame costs |
| Memory Profiler (package) | snapshots; textures, meshes, managed objects, leaks |
| Frame Debugger | every draw call and its state |
| Rendering Debugger (URP) | overdraw, lighting, material properties |
| Development Build + Autoconnect Profiler | profile on the device |

```csharp
static readonly ProfilerMarker s_AI = new("AI.Update");
using (s_AI.Auto()) { }
Profiler.BeginSample("Spawn"); Profiler.EndSample();
UnityEngine.Scripting.GarbageCollector.GCMode = GarbageCollector.Mode.Disabled;   // advanced: manual GC windows
```

Checklist: zero per-frame GC Alloc in gameplay; cache components, `Camera.main`, `WaitForSeconds`, hashed IDs; use `CompareTag`, `NonAlloc` queries, pooled objects; avoid LINQ, `foreach` over interfaces, string building, boxing in `Update`; one manager loop instead of thousands of `Update`s; SRP Batcher-compatible shaders; texture compression and mipmaps; LODs and occlusion culling; incremental GC on (Player Settings).

### 21. Jobs, Burst and ECS

```csharp
using Unity.Burst;  using Unity.Collections;  using Unity.Jobs;  using Unity.Mathematics;

[BurstCompile]
struct MoveJob : IJobParallelFor
{
    public NativeArray<float3> positions;
    [ReadOnly] public NativeArray<float3> velocities;
    public float dt;
    public void Execute(int i) => positions[i] += velocities[i] * dt;
}

var job = new MoveJob { positions = pos, velocities = vel, dt = Time.deltaTime };
JobHandle h = job.Schedule(pos.Length, innerloopBatchCount: 64);
h.Complete();                                         // wait (ideally later in the frame)

var arr = new NativeArray<float3>(n, Allocator.Persistent);  arr.Dispose();   // must dispose
Allocator.Temp (1 frame)  Allocator.TempJob (≤ 4 frames)  Allocator.Persistent
IJob  IJobParallelFor  IJobParallelForTransform (with TransformAccessArray)  IJobFor
```

Burst compiles jobs (and static methods marked `[BurstCompile]`) with LLVM into SIMD native code; use `Unity.Mathematics` types (`float3`, `quaternion`, `math.*`) and no managed objects. The safety system errors on unsafe sharing. **ECS (Entities)**: entities are IDs, components are `struct : IComponentData`, systems (`ISystem` + `SystemAPI.Query<RefRW<LocalTransform>, RefRO<Speed>>()`) process them in chunks; author with GameObjects in **subscenes** that **bake** into entities.

### 22. Builds

| Item | Where / values |
|---|---|
| Build Profiles | File › Build Profiles: platform, scene list, per-profile settings |
| Scripting backend | Mono (JIT, desktop) / IL2CPP (AOT; iOS, consoles, WebGL, faster) |
| API Compatibility | .NET Standard 2.1 (default) / .NET Framework |
| Managed stripping | Minimal → High; preserve with `link.xml` or `[Preserve]` |
| Define symbols | `UNITY_EDITOR`, `UNITY_IOS`, `UNITY_ANDROID`, `DEVELOPMENT_BUILD`, custom in Player Settings |
| Command line | `Unity -batchmode -quit -projectPath . -executeMethod Builder.Build -logFile -` |

```csharp
#if UNITY_ANDROID && !UNITY_EDITOR
Handheld.Vibrate();
#endif
Application.platform  Application.isEditor  Application.version  Application.Quit();
Debug.isDebugBuild  SystemInfo.deviceModel  SystemInfo.systemMemorySize  Screen.SetResolution(1920, 1080, FullScreenMode.FullScreenWindow);
BuildPipeline.BuildPlayer(new BuildPlayerOptions { scenes = ..., locationPathName = "Builds/Game.app", target = BuildTarget.StandaloneOSX });
```

### 23. Testing

```csharp
// Edit Mode (NUnit): Tests/EditMode/*.cs in an assembly referencing your game asmdef
[Test] public void Damage_reduces_health() { var h = new HealthModel(100); h.Damage(30); Assert.AreEqual(70, h.Current); }
[TestCase(0, 100)] [TestCase(150, 0)] public void Clamps(int dmg, int expected) { }
[SetUp] public void SetUp() { }  [TearDown] public void TearDown() { }

// Play Mode: coroutine tests that run frames
[UnityTest] public IEnumerator Falls() { var go = new GameObject(); go.AddComponent<Rigidbody>(); yield return new WaitForSeconds(0.2f); Assert.Less(go.transform.position.y, 0); }
[UnitySetUp] public IEnumerator Load() { yield return SceneManager.LoadSceneAsync("TestScene"); }
LogAssert.Expect(LogType.Error, "Missing target");  LogAssert.ignoreFailingMessages = true;
```

Command line: `Unity -batchmode -projectPath . -runTests -testPlatform EditMode|PlayMode -testResults results.xml`. Performance Testing package: `[Test, Performance] Measure.Method(() => ...).Run();`.

## References

- [Unity Scripting API](https://docs.unity3d.com/ScriptReference/index.html) and [Manual](https://docs.unity3d.com/Manual/index.html)
- [Order of execution for event functions](https://docs.unity3d.com/Manual/execution-order.html)
- [Input System](https://docs.unity3d.com/Packages/com.unity.inputsystem@latest) · [Cinemachine](https://docs.unity3d.com/Packages/com.unity.cinemachine@latest) · [URP](https://docs.unity3d.com/Packages/com.unity.render-pipelines.universal@latest)
- [Entities](https://docs.unity3d.com/Packages/com.unity.entities@latest) · [Burst](https://docs.unity3d.com/Packages/com.unity.burst@latest) · [Collections](https://docs.unity3d.com/Packages/com.unity.collections@latest)
- [Unity performance optimization guides](https://unity.com/resources) (e-books on mobile, console and PC optimisation)
