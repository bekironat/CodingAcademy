# Unity Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### Native object

```text
C# side                         C++ side
Transform (wrapper) ──ptr──▶    Transform { position, rotation, scale,
                                            parent, children… }
```

### Managed wrapper

```csharp
var rb = GetComponent<Rigidbody>();   // a C# object pointing at native state
Destroy(rb);
// next frame: rb is a "fake null" wrapper; rb == null is true, rb.mass throws
```

### Instance ID

```csharp
int id = gameObject.GetInstanceID();   // unique while the object exists
Debug.Log(id);                          // e.g. -12840 (scene objects are negative)
```

### Binding / interop call

```csharp
// In UnityEngine (simplified):
public extern Vector3 position
{
    [FreeFunction("GetTransformPosition", HasExplicitThis = true)] get;
    [FreeFunction("SetTransformPosition", HasExplicitThis = true)] set;
}
```

### Marshalling

```csharp
Vector3[] verts = mesh.vertices;    // copies every vertex into a new managed array
var list = new List<Vector3>();
mesh.GetVertices(list);             // fills an existing list: no new array each call
```

## lecture-02

### Player loop

```text
Initialization → EarlyUpdate → FixedUpdate (0..n) → PreUpdate
→ Update → PreLateUpdate (LateUpdate) → PostLateUpdate (render) 
```

```csharp
var loop = PlayerLoop.GetCurrentPlayerLoop();   // inspect or insert your own systems
```

### Main thread / render thread

```text
frame N   main:    scripts, animation, culling → build commands ─┐
frame N   render:                                 submit frame N-1 ◀┘
          (work for frame N is submitted while main starts frame N+1)
```

### Fixed timestep accumulator

```text
fixedDeltaTime = 0.02
frame dt = 0.035 → accumulator 0.035 → 1 FixedUpdate, 0.015 left
frame dt = 0.010 → accumulator 0.025 → 1 FixedUpdate, 0.005 left
frame dt = 0.010 → accumulator 0.015 → 0 FixedUpdate
```

### Maximum allowed timestep

```csharp
Time.fixedDeltaTime = 0.02f;
Time.maximumDeltaTime = 0.1f;   // at most 5 physics steps per frame, even after a hitch
```

### Frame pacing

```csharp
QualitySettings.vSyncCount = 0;
Application.targetFrameRate = 60;   // aim for even 16.67 ms frames
```

```text
good:  |16.7|16.7|16.7|16.7|
bad:   |8|25|8|25|          same average, visible judder
```

## lecture-03

### GUID

```yaml
# Player.png.meta
fileFormatVersion: 2
guid: 5f2a9c3e8b1d4e7fa0c6b2d9e4f18a37
TextureImporter:
  ...
```

### File ID (local identifier)

```yaml
--- !u!1 &1847263910          # GameObject, fileID 1847263910
GameObject:
  m_Component:
  - component: {fileID: 1847263912}   # its Transform in the same file
```

### PPtr

```yaml
m_Sprite: {fileID: 21300000, guid: 5f2a9c3e8b1d4e7fa0c6b2d9e4f18a37, type: 3}
#          sub-asset       asset (.meta)                            external asset
```

### Importer

```csharp
var importer = (TextureImporter)AssetImporter.GetAtPath("Assets/UI/Icon.png");
importer.textureType = TextureImporterType.Sprite;
importer.SaveAndReimport();   // regenerates the imported data in Library/
```

### Asset Database

```csharp
string guid = AssetDatabase.AssetPathToGUID("Assets/UI/Icon.png");
string path = AssetDatabase.GUIDToAssetPath(guid);
string[] deps = AssetDatabase.GetDependencies("Assets/Scenes/Main.unity");
```

## lecture-04

### Mono

```text
C# → IL (DLL) → Mono JIT at runtime → machine code
used in the Editor and for desktop "Mono" builds
```

### IL2CPP

```text
C# → IL → il2cpp.exe → C++ → Clang/MSVC → native binary
required on iOS, consoles and WebGL
```

### AOT (ahead-of-time)

```text
AOT: compile everything at build time → fast start, no runtime codegen (IL2CPP, iOS)
JIT: compile methods on first call   → can generate code at runtime (Mono, Editor)
```

### Managed code stripping

```xml
<!-- Assets/link.xml: keep types used only through reflection -->
<linker>
  <assembly fullname="MyGame">
    <type fullname="MyGame.SaveData" preserve="all"/>
  </assembly>
</linker>
```

### Domain reload

```csharp
static int s_Score;

[RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]
static void ResetStatics() => s_Score = 0;   // needed when domain reload is off
```

### CoreCLR

```text
Mono (Boehm GC, older JIT)  →  CoreCLR (generational GC, RyuJIT, tiered PGO)
same C#, faster runtime, modern .NET libraries
```

## lecture-05

### Managed heap

```csharp
void Update()
{
    var hits = new List<RaycastHit>();   // allocated on the managed heap every frame
}
```

### Native memory

```csharp
var tex = new Texture2D(4096, 4096);   // tiny managed wrapper, ~64 MB native/GPU memory
Destroy(tex);                          // releases the native side
```

### Graphics memory

```text
4096 × 4096 RGBA32       = 64 MB
4096 × 4096 ASTC 6×6     ≈ 7 MB
+ mipmaps                ≈ +33%
```

### Boehm GC

```text
collection: stop the world → mark everything reachable from roots
            → sweep unmarked blocks; nothing is moved (heap fragments)
```

### Incremental GC

```text
without:  frame 40 |██████ GC 12 ms ██████|
with:     frame 40 |█ 1ms|  frame 41 |█ 1ms|  frame 42 |█ 1ms| ...
```

Enable it in Player Settings → Configuration → Use incremental GC.

### Leak (in a GC'd world)

```csharp
void OnEnable()  => GameEvents.OnScore += HandleScore;
// forgot: void OnDisable() => GameEvents.OnScore -= HandleScore;
// the static event keeps every destroyed listener's wrapper alive
```

## lecture-06

### Coroutine

```csharp
IEnumerator Blink()
{
    while (true)
    {
        sprite.enabled = !sprite.enabled;
        yield return new WaitForSeconds(0.5f);
    }
}
void Start() => StartCoroutine(Blink());
```

### YieldInstruction

```csharp
yield return null;                         // next frame, after Update
yield return new WaitForFixedUpdate();     // after the next physics step
yield return new WaitForEndOfFrame();      // after rendering
yield return new WaitUntil(() => isReady); // a CustomYieldInstruction
```

### Awaitable

```csharp
async Awaitable FadeOut(CanvasGroup group)
{
    while (group.alpha > 0)
    {
        group.alpha -= Time.deltaTime;
        await Awaitable.NextFrameAsync();
    }
}
```

### UnitySynchronizationContext

```csharp
async void Start()
{
    string json = await File.ReadAllTextAsync(path);   // I/O off the main thread
    label.text = json;                                 // continuation back on main thread
}
```

### destroyCancellationToken

```csharp
async Awaitable Patrol()
{
    while (true)
    {
        await Awaitable.WaitForSecondsAsync(2f, destroyCancellationToken);
        MoveToNextPoint();   // never runs after the object is destroyed
    }
}
```

## lecture-07

### Simulation step

```text
FixedUpdate scripts → sync transforms → integrate velocities
→ broadphase → narrowphase → solve contacts/joints → write poses
→ OnCollision*/OnTrigger* callbacks
```

### Broadphase / narrowphase

```text
broadphase:  AABB(A) overlaps AABB(B)? → candidate pair (cheap, many)
narrowphase: exact shapes → contact points, normal, depth (expensive, few)
```

### Solver iterations

```csharp
Physics.defaultSolverIterations = 12;          // stiffer stacks and joints, more CPU
ragdollBody.solverIterations = 20;             // per-body override
```

### Interpolation

```csharp
rb.interpolation = RigidbodyInterpolation.Interpolate;
// physics at 50 Hz, rendering at 120 Hz: the camera sees smooth motion
```

### Determinism

```text
same build + same machine + same inputs + same step order → same result
different CPU / compiler flags / float modes → results can diverge
```

### Transform sync

```csharp
Physics.simulationMode = SimulationMode.Script;
Physics.SyncTransforms();             // push Transform edits into the physics scene
Physics.Simulate(Time.fixedDeltaTime);
```

## lecture-08

### Job

```csharp
struct ScaleJob : IJobParallelFor
{
    public NativeArray<float> Values;
    public float Factor;
    public void Execute(int i) => Values[i] *= Factor;
}
```

### Worker threads

```text
8-core CPU: main thread + render thread + ~6 job worker threads
Profiler → Timeline shows "Worker 0..5" rows running your jobs
```

### JobHandle

```csharp
JobHandle a = new MoveJob { ... }.Schedule(count, 64);
JobHandle b = new BoundsJob { ... }.Schedule(a);   // runs after a
b.Complete();                                     // wait before reading results
```

### Native container

```csharp
var positions = new NativeArray<float3>(1024, Allocator.Persistent);
// ... schedule jobs that use it ...
positions.Dispose();   // explicit: the GC never frees it
```

### Safety system

```text
InvalidOperationException: The previously scheduled job ScaleJob writes to the
NativeArray ScaleJob.Values. You must call JobHandle.Complete() on the job
before you can read from the NativeArray safely.
```

## lecture-09

### Burst

```csharp
[BurstCompile]
struct SumJob : IJob
{
    [ReadOnly] public NativeArray<float> Input;
    public NativeArray<float> Result;
    public void Execute() { float s = 0; for (int i = 0; i < Input.Length; i++) s += Input[i]; Result[0] = s; }
}
```

### SIMD

```text
scalar:  a0+b0   a1+b1   a2+b2   a3+b3     4 instructions
SIMD:    [a0 a1 a2 a3] + [b0 b1 b2 b3]     1 instruction (float4 / Neon / SSE)
```

### Auto-vectorisation

```csharp
for (int i = 0; i < n; i++)
    output[i] = input[i] * 2f + 1f;   // Burst emits vector multiply-add over 4–8 floats
```

Check it in the Burst Inspector: look for packed instructions like `vfmadd...ps` or `fmla v0.4s`.

### Aliasing

```csharp
[BurstCompile]
struct CopyScale : IJob
{
    [ReadOnly] public NativeArray<float> Src;
    [NoAlias] public NativeArray<float> Dst;   // promise: Dst never overlaps Src
    public void Execute() { for (int i = 0; i < Src.Length; i++) Dst[i] = Src[i] * 2; }
}
```

### FloatMode / FloatPrecision

```csharp
[BurstCompile(FloatMode = FloatMode.Fast, FloatPrecision = FloatPrecision.Low)]
struct NoiseJob : IJobParallelFor { /* faster sin/cos/pow, less accurate */ }

[BurstCompile(FloatMode = FloatMode.Deterministic)]   // same results across platforms
struct LockstepJob : IJob { /* ... */ }
```

## lecture-10

### Scriptable Render Pipeline (SRP)

```csharp
public class TinyPipeline : RenderPipeline
{
    protected override void Render(ScriptableRenderContext ctx, List<Camera> cameras)
    {
        foreach (var cam in cameras)
        {
            ctx.SetupCameraProperties(cam);
            // cull → draw opaques → draw skybox → draw transparents
            ctx.Submit();
        }
    }
}
```

### Culling

```csharp
cam.TryGetCullingParameters(out var p);
CullingResults visible = ctx.Cull(ref p);   // only renderers inside the frustum
```

### Draw call

```text
Frame Debugger:
  Draw Mesh Rock (SetPass)      ← new shader pass: expensive state change
  Draw Mesh Rock                ← same pass: cheap draw call
  Draw Mesh Tree (SetPass)
```

### SRP Batcher

```text
Frame Debugger → "SRP Batch" (draw calls: 240)
one SetPass for the shader variant, then 240 draws reading
per-object data from a persistent GPU buffer
```

### GPU instancing

```csharp
Graphics.RenderMeshInstanced(new RenderParams(grassMaterial), grassMesh, 0, matrices);
// 10 000 blades of grass, one draw call
```

### GPU Resident Drawer

```text
URP Asset → GPU Resident Drawer: Instanced Drawing
Project Settings → Graphics → BatchRendererGroup Variants: Keep All
→ static GameObjects are drawn through BatchRendererGroup on the GPU
```

## lecture-11

### Vertex shader

```hlsl
Varyings vert(Attributes v)
{
    Varyings o;
    o.positionCS = TransformObjectToHClip(v.positionOS.xyz);   // to clip space
    o.uv = v.uv;
    return o;
}
```

### Rasterisation

```text
triangle (3 vertices, clip space)
   → screen-space triangle
   → covered pixels become fragments, with uv/normal interpolated across them
```

### Fragment (pixel) shader

```hlsl
half4 frag(Varyings i) : SV_Target
{
    return SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, i.uv) * _BaseColor;
}
```

### Overdraw

```text
Scene view → Overdraw mode:
  black/dark = shaded once
  bright white = shaded 8+ times (stacked smoke particles, full-screen UI)
```

### Shader variant

```hlsl
#pragma multi_compile _ _SHADOWS_SOFT          // 2
#pragma multi_compile _ _ADDITIONAL_LIGHTS     // × 2
#pragma shader_feature_local _ _NORMALMAP      // × 2 (stripped if unused)
// up to 8 variants of this pass
```

### Tile-based GPU

```text
screen split into tiles (e.g. 32×32)
for each tile: draw everything into on-chip memory → write the tile out once
full-screen effects that read the frame back break this and cost bandwidth
```

## lecture-12

### Entity

```csharp
Entity e = entityManager.CreateEntity();
Debug.Log(e);   // Entity(42:1): index 42, version 1
```

### Component

```csharp
public struct Speed : IComponentData { public float Value; }
public struct Waypoint : IBufferElementData { public float3 Position; }
```

### Archetype

```text
Entity A: [LocalTransform, Speed]           ─┐ same archetype
Entity B: [LocalTransform, Speed]           ─┘
Entity C: [LocalTransform, Speed, Target]   ← different archetype
```

### Chunk

```text
Chunk (16 KB) of archetype [LocalTransform, Speed]
  LocalTransform[0..N]   contiguous
  Speed[0..N]            contiguous
```

### System

```csharp
[BurstCompile]
partial struct MoveSystem : ISystem
{
    public void OnUpdate(ref SystemState state)
    {
        float dt = SystemAPI.Time.DeltaTime;
        foreach (var (t, s) in SystemAPI.Query<RefRW<LocalTransform>, RefRO<Speed>>())
            t.ValueRW.Position.z += s.ValueRO.Value * dt;
    }
}
```

### Structural change

```csharp
var ecb = new EntityCommandBuffer(Allocator.Temp);
ecb.AddComponent<Stunned>(enemy);   // recorded, not applied yet
ecb.Playback(state.EntityManager);  // all chunk moves happen here, at once
```

### Baking

```csharp
public class SpeedAuthoring : MonoBehaviour { public float speed = 5; }

class SpeedBaker : Baker<SpeedAuthoring>
{
    public override void Bake(SpeedAuthoring a)
    {
        var e = GetEntity(TransformUsageFlags.Dynamic);
        AddComponent(e, new Speed { Value = a.speed });
    }
}
```

## lecture-13

### Frame budget

```text
60 Hz  → 16.67 ms
90 Hz  → 11.1 ms
120 Hz →  8.33 ms   (aim for ~80% to leave headroom)
```

### Percentile frame time

```text
avg 12 ms (83 fps) but p99 = 34 ms → a visible hitch every ~100 frames
report: avg, p95, p99 (or "1% low" fps)
```

### CPU-bound / GPU-bound

```text
Profiler: main thread 14 ms, GPU 6 ms  → CPU-bound: optimise scripts, physics
Profiler: main thread waits in Gfx.WaitForPresent, GPU 15 ms → GPU-bound
```

### Thermal throttling

```text
minute 0:  60 fps at 12 ms
minute 10: phone hot, clocks down → 40 fps at the same settings
test sustained performance, not just the first minute
```

### Performance budget per system

```text
16.6 ms frame (60 Hz)
  gameplay/AI   3 ms │ physics 2 ms │ animation 2 ms
  rendering CPU 4 ms │ UI 1 ms      │ headroom 4.6 ms
```
