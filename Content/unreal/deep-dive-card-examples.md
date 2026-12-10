# Unreal Deep Dive: Flashcard examples

Examples shown on the back of each flashcard, under the definition. `## lecture-NN` opens a lecture, `### Term` names a term from that lecture's Key definitions (matched by its wording), and the blocks that follow are the example: a code block, a `text` diagram, and at most a short caption.

## lecture-01

### UHT (Unreal Header Tool)

```text
MyTurret.h ──UHT──▶ MyTurret.generated.h   (GENERATED_BODY contents)
                  ▶ MyTurret.gen.cpp       (UClass registration, FProperty tables)
           ──clang/MSVC──▶ object files
```

### `UClass` / `UScriptStruct` / `UEnum` / `UFunction`

```cpp
UClass* Cls = AMyTurret::StaticClass();
for (TFieldIterator<UFunction> It(Cls); It; ++It)
{
    UE_LOG(LogTemp, Log, TEXT("%s"), *It->GetName());   // every reflected function
}
```

### `FProperty`

```cpp
FProperty* Prop = AMyTurret::StaticClass()->FindPropertyByName(TEXT("FireRate"));
float* Value = Prop->ContainerPtrToValuePtr<float>(Turret);   // offset into the object
bool bEditable = Prop->HasAnyPropertyFlags(CPF_Edit);
```

### CDO (Class Default Object)

```cpp
const AMyTurret* Defaults = GetDefault<AMyTurret>();
float DefaultRate = Defaults->FireRate;   // value set in the constructor
```

### Archetype

```text
AMyTurret CDO  (FireRate = 2.0)
   └── BP_Turret CDO  (FireRate = 3.0)          ← Blueprint override
         └── placed BP_Turret in level  (FireRate = 5.0)
saved data stores only differences from the archetype
```

## lecture-02

### Root set

```cpp
UMyCache* Cache = NewObject<UMyCache>();
Cache->AddToRoot();         // never collected until…
Cache->RemoveFromRoot();    // …you remove it
```

### Reachability analysis (mark)

```text
roots ──▶ GameInstance ──▶ World ──▶ Level ──▶ Actors ──▶ Components
                                         (only UPROPERTY / TObjectPtr edges are followed)
unreached objects → purge
```

### Purge (sweep)

```text
BeginDestroy()           → start releasing resources (render proxies, async work)
IsReadyForFinishDestroy() → wait until the render thread is done
FinishDestroy()          → final cleanup
free memory
```

### Incremental GC

```ini
; DefaultEngine.ini
[/Script/Engine.GarbageCollectionSettings]
gc.AllowIncrementalReachability=1
gc.IncrementalReachabilityTimeLimit=0.002   ; at most 2 ms of marking per frame
```

### Garbage flag

```cpp
Enemy->Destroy();            // marks it as garbage now
if (IsValid(Enemy)) { }      // false: null or garbage
// the memory is freed at the next GC, which also nulls UPROPERTY references
```

## lecture-03

### `FEngineLoop::Tick`

```text
GuardedMain → while (!IsEngineExitRequested()) { EngineTick(); }
EngineTick  → GEngineLoop.Tick()
              → input, GEngine->Tick(DeltaTime), rendering, Slate
```

### `UGameEngine::Tick` / `UEditorEngine::Tick`

```text
UGameEngine::Tick(DeltaSeconds)
  for each FWorldContext:
      Context.World()->Tick(LEVELTICK_All, DeltaSeconds)
```

### `UWorld::Tick`

```text
UWorld::Tick
  RunTickGroup(TG_PrePhysics)
  RunTickGroup(TG_StartPhysics) … physics …
  RunTickGroup(TG_PostPhysics)
  TimerManager.Tick, latent actions
  RunTickGroup(TG_PostUpdateWork)
```

### Tick group

```cpp
AFollowCamera::AFollowCamera()
{
    PrimaryActorTick.bCanEverTick = true;
    PrimaryActorTick.TickGroup = TG_PostPhysics;   // after rigid bodies settle
}
```

### Tick function

```cpp
UMyComponent::UMyComponent()
{
    PrimaryComponentTick.bCanEverTick = true;
    PrimaryComponentTick.TickInterval = 0.2f;   // 5 times a second
}
```

## lecture-04

### Package (`UPackage`)

```text
/Game/Weapons/BP_Rifle.uasset
  exports: BP_Rifle (UBlueprint), BP_Rifle_C (class), Default__BP_Rifle_C (CDO)
  imports: /Game/Meshes/SM_Rifle, /Script/Engine.Actor
```

### Export / import

```text
BP_Rifle.uasset
  export[0]  BP_Rifle_C                     ← stored in this file
  import[3]  /Game/Meshes/SM_Rifle.SM_Rifle ← loaded from another package
```

### Tagged property serialisation

```text
FireRate  (FloatProperty, 4 bytes)  = 3.0
Ammo      (IntProperty,   4 bytes)  = 30
None                                ← end of tagged list
a renamed or removed property is skipped on load instead of corrupting the rest
```

### Cooking

```bash
UnrealEditor-Cmd.exe MyGame.uproject -run=cook -targetplatform=Windows
# strips editor-only data, compiles shaders, compresses textures for the platform
```

### IoStore (`.utoc`/`.ucas`)

```text
Paks/
  pakchunk0-Windows.pak    (small: loose files)
  pakchunk0-Windows.utoc   (table of contents: chunk IDs → offsets)
  pakchunk0-Windows.ucas   (package data, read by the Zen loader)
```

### Redirector (`UObjectRedirector`)

```text
move /Game/Old/SM_Rock → /Game/Env/SM_Rock
/Game/Old/SM_Rock.uasset now holds a redirector → /Game/Env/SM_Rock
Content Browser: right-click folder → Update Redirector References
```

## lecture-05

### `FMalloc`

```cpp
void* Raw = FMemory::Malloc(256, 16);   // routed to GMalloc (e.g. FMallocBinned3)
FMemory::Free(Raw);
```

### LLM (Low-Level Memory tracker)

```bash
MyGame.exe -LLM -LLMCSV
# console: stat LLM  → Textures 812 MB, Meshes 340 MB, UObject 95 MB, ...
```

### Hard reference

```cpp
UPROPERTY(EditDefaultsOnly)
TObjectPtr<UTexture2D> Icon;   // loads with this class, stays loaded
```

### Soft reference

```cpp
UPROPERTY(EditDefaultsOnly)
TSoftObjectPtr<UTexture2D> Icon;   // just a path until you load it

UTexture2D* Loaded = Icon.LoadSynchronous();   // or load it asynchronously
```

### Streaming pool

```bash
r.Streaming.PoolSize 2000      # MB for streamed texture mips
stat streaming                 # "Over budget" means mips are being dropped
```

### `FStreamableHandle`

```cpp
TSharedPtr<FStreamableHandle> Handle = UAssetManager::GetStreamableManager()
    .RequestAsyncLoad(Icon.ToSoftObjectPath(), [this] { ShowIcon(Icon.Get()); });
// keep Handle in a member: releasing it lets the texture be collected
```

## lecture-06

### Game thread

```cpp
check(IsInGameThread());   // spawning, Blueprints, most UObject work go here
GetWorld()->SpawnActor<AEnemy>(EnemyClass, Transform);
```

### Render thread

```cpp
ENQUEUE_RENDER_COMMAND(UpdateBuffer)(
    [Proxy, Data](FRHICommandListImmediate& RHICmdList)
    {
        Proxy->Update_RenderThread(RHICmdList, Data);   // runs on the render thread
    });
```

### Task graph / `UE::Tasks`

```cpp
UE::Tasks::FTask Load = UE::Tasks::Launch(UE_SOURCE_LOCATION, [] { ParseFile(); });
UE::Tasks::FTask Build = UE::Tasks::Launch(UE_SOURCE_LOCATION, [] { BuildIndex(); }, Load);
Build.Wait();
```

### `ParallelFor`

```cpp
TArray<float> Out;
Out.SetNumUninitialized(Positions.Num());
ParallelFor(Positions.Num(), [&](int32 i)
{
    Out[i] = Positions[i].Size();   // independent writes: no lock needed
});
```

### Pipe (`UE::Tasks::FPipe`)

```cpp
UE::Tasks::FPipe SavePipe{ UE_SOURCE_LOCATION };
SavePipe.Launch(UE_SOURCE_LOCATION, [] { AppendToLog("a"); });
SavePipe.Launch(UE_SOURCE_LOCATION, [] { AppendToLog("b"); });   // runs after "a"
```

## lecture-07

### Chaos

```cpp
UPrimitiveComponent* Body = GetStaticMeshComponent();
Body->SetSimulatePhysics(true);
Body->AddImpulse(FVector(0, 0, 50000));   // simulated by Chaos
```

### Physics scene / solver

```text
UWorld ──owns──▶ FPhysScene_Chaos ──▶ Chaos solver (particles, constraints)
each world (editor, PIE, game) has its own physics scene
```

### Game thread representation vs physics thread representation

```text
game thread                      physics thread
UPrimitiveComponent ──proxy──▶   FSingleParticlePhysicsProxy ──▶ particle
   SetWorldLocation  → queued    applied at the next step
   GetComponentLocation ◀────── results pulled back after the step
```

### Substepping

```ini
; Project Settings → Physics
bSubstepping=True
MaxSubstepDeltaTime=0.016667
MaxSubsteps=6
; a 33 ms frame → 2 substeps of ~16.7 ms
```

### Async physics

```ini
; Project Settings → Physics
bTickPhysicsAsync=True
AsyncFixedTimeStepSize=0.016667   ; physics at 60 Hz regardless of frame rate
```

## lecture-08

### Autonomous proxy

```cpp
if (GetLocalRole() == ROLE_AutonomousProxy)
{
    // this client's own character: predicts movement from local input
}
```

### Saved move

```text
FSavedMove_Character
  TimeStamp 12.416  DeltaTime 0.016
  Acceleration (600, 0, 0)  bPressedJump false
  SavedLocation (1200, 340, 90)
kept until the server acknowledges TimeStamp 12.416
```

### Server move RPC

```text
client frame → ServerMovePacked(packed moves: timestamp, accel, flags, view)
server       → runs the same CharacterMovement code with those inputs
```

### Correction

```text
server: move @12.416 ended at (1190, 340, 90), client said (1200, 340, 90)
      → ClientAdjustPosition(12.416, (1190, 340, 90), velocity, base…)
```

### Replay

```text
client: set position to (1190, 340, 90) at 12.416
        replay saved moves 12.432, 12.448, 12.464 on top
        → new predicted position, usually a tiny visible correction
```

### Simulated proxy smoothing

```cpp
GetCharacterMovement()->NetworkSmoothingMode = ENetworkSmoothingMode::Exponential;
// mesh eases toward each replicated position instead of snapping
```

## lecture-09

### `UNetDriver`

```cpp
UNetDriver* Driver = GetWorld()->GetNetDriver();
int32 Clients = Driver->ClientConnections.Num();   // on the server
```

### `UNetConnection`

```cpp
APlayerController* PC = ...;
UNetConnection* Conn = PC->GetNetConnection();   // this player's connection
float PingMs = PC->PlayerState->GetPingInMilliseconds();
```

### Channel

```text
UNetConnection (one player)
  ├── control channel     (login, join, level changes)
  ├── voice channel
  ├── actor channel: BP_Player_C_0
  └── actor channel: BP_Door_C_12   (only actors relevant to this player)
```

### Shadow state / changelists

```text
shadow (last sent)   Health=100 Ammo=30
current              Health= 80 Ammo=30
changelist           [Health]  → only Health is serialised
```

### Dormancy

```cpp
Door->SetNetDormancy(DORM_DormantAll);   // skip comparisons while closed
Door->bOpen = true;
Door->FlushNetDormancy();                // send the change, then go dormant again
```

### Iris

```ini
; DefaultEngine.ini
[SystemSettings]
net.Iris.UseIrisReplication=1
; plus bUseIris = true in the target's .Build.cs
```

## lecture-10

### ASC (`UAbilitySystemComponent`)

```cpp
UPROPERTY(VisibleAnywhere)
TObjectPtr<UAbilitySystemComponent> AbilitySystem;

AbilitySystem->GiveAbility(FGameplayAbilitySpec(UGA_Dash::StaticClass(), 1));
```

### Attribute Set

```cpp
UCLASS()
class UHealthSet : public UAttributeSet
{
    GENERATED_BODY()
public:
    UPROPERTY(ReplicatedUsing = OnRep_Health)
    FGameplayAttributeData Health;   // BaseValue + CurrentValue
};
```

### Gameplay Ability (`UGameplayAbility`)

```cpp
void UGA_Dash::ActivateAbility(...)
{
    if (!CommitAbility(Handle, ActorInfo, ActivationInfo)) { EndAbility(...); return; }
    // launch the character, play a montage via an ability task…
}
```

### Gameplay Effect (`UGameplayEffect`)

```text
GE_Burn (Has Duration: 5 s, Period: 1 s)
  Modifier: Health  Add  -4
  Granted tag: Status.Burning
  Stacking: Aggregate by Target, limit 3
```

### Gameplay Cue

```text
GE_Burn grants cue tag GameplayCue.Status.Burning
  → GC_Burning (actor cue) spawns fire particles and a looping sound locally
```

### Prediction key

```text
client: activate Dash with key 37 → predict cost, cooldown, cue
server: accepts key 37 → client keeps its prediction
server: rejects key 37 → client rolls back everything tagged 37
```

## lecture-11

### `FScene`

```cpp
FSceneInterface* Scene = GetWorld()->Scene;   // the render-thread scene for this world
```

### Scene proxy (`FPrimitiveSceneProxy`)

```cpp
FPrimitiveSceneProxy* UMyMeshComponent::CreateSceneProxy()
{
    return new FMyMeshSceneProxy(this);   // copies render data for the render thread
}
```

### Render state dirty

```cpp
MeshComponent->SetMaterial(0, NewMaterial);   // calls MarkRenderStateDirty()
// end of frame: proxy recreated, cached draw commands rebuilt
```

### Mesh draw command (MDC)

```text
MDC for SM_Rock in BasePass:
  shaders  (VS, PS for M_Rock)
  bindings (uniform buffers, textures)
  vertex/index buffers, first index, count
cached, sorted by state, merged where possible
```

### RDG (Render Dependency Graph)

```cpp
FRDGBuilder GraphBuilder(RHICmdList);
FRDGTextureRef Blur = GraphBuilder.CreateTexture(Desc, TEXT("Blur"));
AddBlurPass(GraphBuilder, SceneColor, Blur);    // declares: reads SceneColor, writes Blur
AddCompositePass(GraphBuilder, Blur, Output);
GraphBuilder.Execute();   // orders, culls, allocates transients, inserts barriers
```

### RHI

```text
renderer ──▶ RHI (RHICreateTexture, RHIDrawIndexedPrimitive…)
               ├── D3D12RHI
               ├── VulkanRHI
               └── MetalRHI
```

## lecture-12

### Cluster

```text
mesh with 1,000,000 triangles → ~7,800 clusters of ≤128 triangles
each cluster: bounds, triangles, and an error metric for LOD selection
```

### Cluster DAG / hierarchy

```text
LOD 0 clusters ── grouped & simplified ──▶ LOD 1 clusters ──▶ … ──▶ root
at runtime: pick, per region, the coarsest clusters whose error < 1 pixel
shared group boundaries keep neighbours crack-free
```

### Visibility buffer

```text
per pixel: [cluster ID | triangle ID | depth]
material pass: look up the triangle → reconstruct attributes → shade once
```

### Software rasteriser

```text
triangle area > ~32 px  → hardware rasteriser
triangle area tiny      → compute-shader rasteriser (64-bit atomics on depth+ID)
```

### Lumen scene / surface cache

```text
mesh → a few "cards" (oriented captures of albedo, normal, emissive)
lighting is computed on the cards, then traced from screen pixels
r.Lumen.Visualize.CardPlacement 1   # shows the cards in the viewport
```

### Virtual Shadow Map (VSM)

```text
sun VSM: 16384 × 16384 virtual, split into 128 × 128 pages
visible pixels request pages → only those render
static pages cached; moving objects invalidate only their pages
```

## lecture-13

### Entity

```cpp
FMassEntityHandle Agent = EntityManager.CreateEntity(Archetype);
// Agent is just Index + SerialNumber: data lives in fragments
```

### Fragment

```cpp
USTRUCT()
struct FMassVelocityFragment : public FMassFragment
{
    GENERATED_BODY()
    FVector Value = FVector::ZeroVector;
};

USTRUCT()
struct FFleeingTag : public FMassTag { GENERATED_BODY() };   // empty marker
```

### Archetype / chunk

```text
archetype [Transform, Velocity, FleeingTag]
  chunk 0: Transform[0..N] | Velocity[0..N]
  chunk 1: Transform[0..N] | Velocity[0..N]
```

### Processor (`UMassProcessor`)

```cpp
void UMoveProcessor::Execute(FMassEntityManager& Manager, FMassExecutionContext& Context)
{
    EntityQuery.ForEachEntityChunk(Context, [](FMassExecutionContext& Ctx)
    {
        auto Transforms = Ctx.GetMutableFragmentView<FTransformFragment>();
        auto Velocities = Ctx.GetFragmentView<FMassVelocityFragment>();
        for (int32 i = 0; i < Ctx.GetNumEntities(); ++i)
            Transforms[i].GetMutableTransform().AddToTranslation(Velocities[i].Value * Ctx.GetDeltaTimeSeconds());
    });
}
```

### Mass LOD and representation

```text
distance   0–20 m   → full Actor (skeletal mesh, animation)
          20–80 m   → low-detail Actor
          80–300 m  → instanced static mesh
          > 300 m   → no visual, simulation only
```

### Frame budget

```text
console, 60 fps → 16.67 ms
  game thread: gameplay 4 │ animation 3 │ physics 2 │ Mass 2 │ headroom 5.67
  render thread and GPU have their own 16.67 ms budgets
```
