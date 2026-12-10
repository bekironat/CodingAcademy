# Unreal Engine Deep Dive — How the Engine Really Works

Thirteen lectures on what happens underneath your actors and Blueprints: the UObject system and its reflection, garbage collection, the engine loop, packages and cooking, memory and streaming, the threading model, Chaos physics, networked movement, replication, the Gameplay Ability System, the renderer, Nanite and Lumen, and Mass. For readers who finished the Introduction (or already ship Unreal projects) and want to reason about frame time, memory and network traffic the way engine programmers do.

Targets **Unreal Engine 5.8**. Unreal's source is available to licensees on GitHub, so unlike most engines you can read the code behind every claim here: each lecture names the classes to open.

## How to use this guide

Every lecture follows the same template:

| Section | What it gives you |
|---|---|
| **You will be able to** | Three or four testable objectives. |
| **Why this matters** | The problem the topic solves. |
| **Key definitions** | Terms the lecture relies on, defined before use. |
| **How it works** | The mechanism, often with a diagram. |
| **Unreal example** and **Walk through** | Code and a line-by-line explanation. |
| **Pitfall** | The most common mistake. |
| **Verify it** | Tools, source files and experiments to check the claims yourself. |
| **Check your understanding** | Questions to answer before moving on. In the app, model answers sit behind **Show Answers**. |
| **Discussion question** | An open question to think through; a model answer is available too. |
| **Summary** | The lecture in a few lines. |

**The evidence rule.** Documentation describes supported behaviour; the engine source describes what one version actually does, and internals (GC phases, tick ordering details, replication heuristics, renderer passes) change between releases. Treat an Insights trace from one build on one device as evidence about that setup, and re-read the source and re-measure after upgrades.

## Contents

- [Phase I — The object model and the frame](#phase-i-the-object-model-and-the-frame) · The object model and the frame
  - [01. UObjects, reflection and the Unreal Header Tool](#lecture-01)
  - [02. Garbage collection and object lifetime](#lecture-02)
  - [03. The engine loop, the world and ticking](#lecture-03)
- [Phase II — Assets, memory and threads](#phase-ii-assets-memory-and-threads) · Assets, memory and threads
  - [04. Packages, serialization and cooking](#lecture-04)
  - [05. Memory, references and streaming](#lecture-05)
  - [06. The threading model and the Tasks system](#lecture-06)
- [Phase III — Simulation and networking](#phase-iii-simulation-and-networking) · Simulation and networking
  - [07. Chaos physics: stepping, substepping and async physics](#lecture-07)
  - [08. Networked character movement: prediction and correction](#lecture-08)
  - [09. Replication internals: drivers, channels and Iris](#lecture-09)
  - [10. The Gameplay Ability System, inside](#lecture-10)
- [Phase IV — Rendering and scale](#phase-iv-rendering-and-scale) · Rendering and scale
  - [11. The renderer: proxies, draw commands and the Render Dependency Graph](#lecture-11)
  - [12. Nanite, Lumen and Virtual Shadow Maps](#lecture-12)
  - [13. Mass and frame-time engineering](#lecture-13)

## Phase I — The object model and the frame

<a id="lecture-01"></a>
### Lecture 01 — UObjects, reflection and the Unreal Header Tool

#### You will be able to

- Explain what the Unreal Header Tool generates and why C++ alone isn't enough.
- Describe how `UClass`, `FProperty` and the Class Default Object fit together.
- Use reflection at runtime to inspect and change properties by name.
- Predict which code changes need a full rebuild rather than Live Coding.

#### Why this matters

Almost every engine feature you rely on (the Details panel, Blueprints, saving, garbage collection, replication, undo) works by reading a description of your types at runtime. C++ has no such description, so Unreal generates one. When you understand the generated layer, errors like "Unrecognized type", missing Blueprint nodes, properties that won't save and the constructor running at editor startup stop being mysterious.

#### Key definitions

- **UHT (Unreal Header Tool)**: a build step, run by UnrealBuildTool before the C++ compiler, that parses headers for reflection macros and writes `.generated.h` and `.gen.cpp` files. Since UE 5.2 it's written in C#.
- **`UClass` / `UScriptStruct` / `UEnum` / `UFunction`**: runtime objects describing a reflected class, struct, enum or function.
- **`FProperty`**: a description of one reflected member (its type, offset in the object, flags such as `CPF_Edit` or `CPF_Net`, and metadata).
- **CDO (Class Default Object)**: the single instance of each class, built by running its constructor, that holds default values.
- **Archetype**: the object a new instance copies its defaults from (the CDO, or a Blueprint's or placed actor's template).

#### How it works

```text
 MyActor.h ──► UHT ──► MyActor.generated.h   (GENERATED_BODY expands to declarations)
                    └► MyActor.gen.cpp       (Z_Construct_UClass_AMyActor: property list,
                                              function thunks, metadata, registration)
 Engine start ──► registration functions run ──► UClass objects built
                                              └► CDO constructed for each class
```

- `GENERATED_BODY()` expands to declarations that UHT filled in: `StaticClass()`, `Super` and `ThisClass` typedefs, constructors used by the object system, and helpers.
- The `.gen.cpp` contains static tables describing each `UPROPERTY` (name, type, **byte offset** inside the object, flags) and each `UFUNCTION` (a parameter struct layout plus an `exec` thunk that unpacks parameters from a Blueprint VM frame and calls your C++ function).
- At startup, registration builds the `UClass` objects from those tables, links them into the hierarchy and constructs each **CDO** by running your constructor. `CreateDefaultSubobject` records default subobjects (components) on the CDO.
- `NewObject` and `SpawnActor` allocate memory for the class, then **copy property values from the archetype**, rather than re-running all constructor logic for state; that is why per-instance edits and Blueprint defaults override constructor values.
- Every system that needs to "see" an object walks its `FProperty` list: the GC follows object-pointer properties; serialisation writes properties that differ from the archetype (delta serialisation); the Details panel shows properties with edit flags; replication uses properties marked `Replicated`.

#### Unreal example

```cpp
// Print every editable float property of any object, and set one by name.
#include "UObject/UnrealType.h"

void DumpAndTweak(UObject* Obj, FName PropName, float NewValue)
{
    for (TFieldIterator<FProperty> It(Obj->GetClass()); It; ++It)
    {
        FProperty* Prop = *It;
        if (!Prop->HasAnyPropertyFlags(CPF_Edit)) continue;
        if (const FFloatProperty* F = CastField<FFloatProperty>(Prop))
        {
            const float Value = F->GetPropertyValue_InContainer(Obj);
            UE_LOG(LogTemp, Log, TEXT("%s.%s = %f (offset %d)"),
                *Obj->GetClass()->GetName(), *Prop->GetName(), Value, Prop->GetOffset_ForInternal());
        }
    }

    if (FFloatProperty* Target = FindFProperty<FFloatProperty>(Obj->GetClass(), PropName))
    {
        Obj->Modify();                                   // record for undo in the editor
        Target->SetPropertyValue_InContainer(Obj, NewValue);
        FPropertyChangedEvent Event(Target);
        Obj->PostEditChangeProperty(Event);              // editor-only notification (WITH_EDITOR)
    }

    const UObject* Defaults = Obj->GetClass()->GetDefaultObject();
    UE_LOG(LogTemp, Log, TEXT("CDO is %s"), *Defaults->GetName());   // Default__MyActor_C etc.
}
```

#### Walk through

- `TFieldIterator<FProperty>` walks the reflected properties of the class and its parents: this is the same list the Details panel and the serialiser use.
- `GetPropertyValue_InContainer(Obj)` reads the value at the property's **offset** inside the object: reflection is just "type + offset" plus metadata.
- `FindFProperty` looks a property up by `FName`, which is how Blueprint variable access, config files and console `set` commands reach your members.
- `Modify()` and `PostEditChangeProperty` are what the editor calls around a Details-panel edit; calling them yourself makes a tool behave like a user edit (undo, change notifications). Guard that part with `#if WITH_EDITOR` in real code.
- The CDO's name starts with `Default__`. You can read class defaults from it without spawning anything.

#### Pitfall

```cpp
AMyActor::AMyActor()
{
    Target = UGameplayStatics::GetPlayerCharacter(this, 0);   // no world for the CDO
    UE_LOG(LogTemp, Log, TEXT("Spawned!"));                    // runs at editor startup too
}
```

The constructor builds the **CDO** at startup (and Blueprint compiles rebuild archetypes), so there's no world, no player and no gameplay context; this crashes or returns null, and the log line fires in places you didn't expect. Constructors should only set defaults and create default subobjects. Put world-dependent logic in `BeginPlay`, `PostInitializeComponents`, or `OnConstruction` for editor previews.

#### Verify it

- Open the `Intermediate/Build/.../UHT/MyActor.gen.cpp` file for one of your classes and find the property parameter tables and the `execMyFunction` thunk.
- In the editor console run `obj list class=MyActor`, and note the `Default__` object appears even with none placed.
- Change only a function body and use Live Coding; then add a `UPROPERTY` and see why a full rebuild (editor closed) is required: the class layout and generated tables changed.

#### Check your understanding

1. What does UHT generate for a `UFUNCTION(BlueprintCallable)`, and why does the Blueprint VM need it?
2. Why does a property edited on a placed actor survive a change to the constructor's default value, while an unedited one picks up the new default?
3. Why must constructors avoid world-dependent code?

#### Discussion question

C++26 adds static reflection to the language. Could Unreal replace UHT with it, and what would it gain or lose given that Unreal also relies on runtime metadata, Blueprint thunks and string-based lookups?

#### Summary

UHT reads your reflection macros and generates runtime descriptions of classes, properties and functions. Those descriptions power garbage collection, serialisation, the editor, Blueprints and replication. Each class has a CDO built by its constructor, and instances copy from archetypes, so constructors set defaults only, and anything that needs a world belongs in later lifecycle functions.

<a id="lecture-02"></a>
### Lecture 02 — Garbage collection and object lifetime

#### You will be able to

- Describe Unreal's mark-and-sweep GC and what counts as a root.
- Choose between `TObjectPtr`, `TWeakObjectPtr`, `TStrongObjectPtr` and soft pointers.
- Explain why actors are destroyed explicitly but still collected later.
- Diagnose GC hitches and leaks.

#### Why this matters

Use-after-free crashes and memory that never goes down are the two classic UObject bugs. Both come from mismatches between how you hold a pointer and what the collector can see. GC passes also cost frame time; on large projects they're a common source of periodic hitches.

#### Key definitions

- **Root set**: objects marked as always reachable (`AddToRoot`), plus references reported by native code.
- **Reachability analysis (mark)**: traversal from roots through reflected references, marking every object reached.
- **Purge (sweep)**: destroying unmarked objects: `BeginDestroy`, then `FinishDestroy` once `IsReadyForFinishDestroy` returns true (render resources released), then freeing memory.
- **Incremental GC**: spreading reachability or purge over several frames to cap the per-frame cost.
- **Garbage flag**: `MarkAsGarbage()` (formerly "pending kill") marks an object dead immediately; `IsValid()` checks for null and this flag.

#### How it works

```text
 Roots: root set, UWorld → ULevel → Actors[] → components
        FGCObject::AddReferencedObjects (native holders)
             │ follow UPROPERTY / TObjectPtr references (token stream / schema per class)
             ▼
   reachable ──► kept          unreachable ──► BeginDestroy → FinishDestroy → freed
```

- Each `UClass` has a precomputed **reference schema** listing the offsets of its object references, so the collector can scan objects without per-property virtual calls. Reachability can run in parallel across worker threads.
- **Actors** are referenced by their level's actor array, so they're always reachable while in the world. `Destroy()` removes the actor from the level, calls `EndPlay`, and marks it as garbage; references to it in `UPROPERTY` fields are then **cleared to null** by the GC on the next pass, but raw C++ pointers aren't.
- Objects you create with `NewObject` are only alive while something reachable references them. A local variable doesn't count, so an object created and only stored in a raw pointer or a non-reflected container will be collected at the next GC.
- Native classes that are not UObjects (a Slate widget, a subsystem helper) report their references by inheriting `FGCObject` and overriding `AddReferencedObjects`, or by holding a `TStrongObjectPtr`.
- GC runs periodically (every `gc.TimeBetweenPurgingPendingKillObjects` seconds, about a minute by default), on level transitions, and when you call `CollectGarbage` or `ForceGarbageCollection`.
- `TWeakObjectPtr` stores an object index and serial number; it becomes invalid when the object is destroyed, without keeping it alive. Soft pointers store an asset path and don't need the object loaded at all.

#### Unreal example

```cpp
UCLASS()
class UQuestLog : public UObject { GENERATED_BODY() public: TArray<FString> Entries; };

class FQuestService : public FGCObject           // plain C++ owner
{
public:
    FQuestService() { Log = NewObject<UQuestLog>(); }
    virtual void AddReferencedObjects(FReferenceCollector& Collector) override
    {
        Collector.AddReferencedObject(Log);       // keeps Log alive
    }
    virtual FString GetReferencerName() const override { return TEXT("FQuestService"); }
    TObjectPtr<UQuestLog> Log;
};

UCLASS()
class AQuestBoard : public AActor
{
    GENERATED_BODY()
    UPROPERTY() TObjectPtr<UQuestLog> Owned;      // strong, visible to GC
    UQuestLog* Hidden = nullptr;                   // invisible to GC: BUG
    TWeakObjectPtr<AActor> LastVisitor;            // observe only

public:
    void Setup()
    {
        Owned = NewObject<UQuestLog>(this);
        Hidden = NewObject<UQuestLog>(this);       // collected at the next GC; Hidden dangles
    }
    void Visit(AActor* Visitor)
    {
        LastVisitor = Visitor;
        if (AActor* V = LastVisitor.Get()) { /* still alive */ }
    }
};
```

#### Walk through

- `FQuestService` isn't a UObject, so it reports its reference to the GC through `AddReferencedObjects`; without that, `Log` would be collected.
- `Owned` is a `UPROPERTY`, so the board keeps it alive and the collector knows about it.
- `Hidden` points to an object nothing reflected references. After the next GC, the memory is freed (or reused) and `Hidden` is a dangling pointer: the crash appears seconds or minutes later, which is why these bugs are hard to trace.
- `LastVisitor.Get()` returns null once the visitor actor has been destroyed, so you can safely observe actors you don't own.

#### Pitfall

Storing UObjects in a `TArray<UMyObject*>` member **without** `UPROPERTY()`, or in a `TMap` inside a plain struct that's not a `USTRUCT`. It compiles, works in short tests, and crashes after the next GC. Every container of UObject pointers in a UObject must be a reflected property (or reported by `AddReferencedObjects`).

#### Verify it

- Run `obj gc` (or `gc.CollectGarbage` style console commands) and `obj refs name=<ObjectName>` to see who references an object and why it's alive.
- Launch a Development build with `-stompmalloc` to make use-after-free crash immediately at the bad access instead of minutes later.
- Capture an Insights trace and find the `CollectGarbage` scope; note its duration and frequency, then tune `gc.TimeBetweenPurgingPendingKillObjects` or enable incremental options and compare.

#### Check your understanding

1. Name three things that count as roots or reachability sources for the GC.
2. After `Destroy()` on an actor, what happens to a `UPROPERTY` pointer to it and to a raw pointer to it?
3. When would you use `TWeakObjectPtr` instead of `TObjectPtr`?

#### Discussion question

Unreal combines a tracing GC for UObjects with manual `new`/`delete` and reference-counted smart pointers for everything else. Would a fully reference-counted object model (like Swift's ARC) be better for a game engine? Consider cycles, hitches, multithreading and editor features.

#### Summary

The GC marks everything reachable from roots through reflected references and destroys the rest in two phases. Actors live until `Destroy`, after which reflected references are nulled and raw pointers dangle. Hold owned UObjects in `UPROPERTY`/`TObjectPtr`, observe with weak pointers, report native owners with `FGCObject`, and watch GC cost in Insights.

<a id="lecture-03"></a>
### Lecture 03 — The engine loop, the world and ticking

#### You will be able to

- Trace one frame from `FEngineLoop::Tick` to `UWorld::Tick` and rendering.
- Explain tick groups, prerequisites and tick intervals.
- Decide where camera, physics-dependent and late logic belong in the frame.
- Explain how timers and latent actions are processed.

#### Why this matters

Many bugs are ordering bugs: a camera that jitters because it reads a position before movement, a weapon a frame behind its owner, a physics query reading last frame's state. Understanding the frame lets you place code at the right moment instead of adding delays until it works.

#### Key definitions

- **`FEngineLoop::Tick`**: the top-level frame function in the launcher module.
- **`UGameEngine::Tick` / `UEditorEngine::Tick`**: the engine tick; ticks each world context.
- **`UWorld::Tick`**: advances one world: tick groups, physics, timers, latent actions.
- **Tick group**: a phase of the world tick (`TG_PrePhysics`, `TG_StartPhysics`, `TG_DuringPhysics`, `TG_EndPhysics`, `TG_PostPhysics`, `TG_PostUpdateWork`, `TG_LastDemotable`).
- **Tick function**: an `FTickFunction` registered with the tick task manager; actors (`PrimaryActorTick`) and components (`PrimaryComponentTick`) each have one.

#### How it works

```text
FEngineLoop::Tick
 ├─ platform messages, input polling, Slate input
 ├─ GEngine->Tick
 │    └─ UWorld::Tick(DeltaSeconds)
 │         ├─ TG_PrePhysics       (default: most actors, player input, character movement)
 │         ├─ TG_StartPhysics     (physics simulation begins)
 │         ├─ TG_DuringPhysics    (runs in parallel with the physics sim)
 │         ├─ TG_EndPhysics       (physics results available)
 │         ├─ TG_PostPhysics      (ragdoll follow, anything needing final physics)
 │         ├─ timers (FTimerManager), latent actions
 │         └─ TG_PostUpdateWork / LastDemotable
 ├─ camera update (PlayerCameraManager), streaming, audio
 └─ render: enqueue scene updates → render thread renders this frame
```

- Each tick function belongs to a group and may have **prerequisites**; the tick task manager builds a graph each frame and runs functions in parallel-safe order (most gameplay ticks still run on the game thread).
- **Tick intervals** (`PrimaryActorTick.TickInterval`) skip frames; the `DeltaSeconds` passed in is the accumulated time since the last tick.
- An actor's components tick separately from the actor; component ticks are not automatically ordered relative to their owner unless you add prerequisites (`AddTickPrerequisiteActor`, `AddTickPrerequisiteComponent`). The character movement component, for instance, is set to tick after the controller.
- **Timers** advance once per world tick, after the tick groups; a 0.01 s looping timer at 30 fps fires multiple times in one frame (catch-up) unless `bMaxOncePerFrame` is set in `FTimerManagerTimerParameters`.
- **Time dilation** (`SetGlobalTimeDilation`, `CustomTimeDilation` per actor) scales `DeltaSeconds`; `GetWorld()->GetTimeSeconds()` is dilated game time, `GetRealTimeSeconds()` isn't, and `GetAudioTimeSeconds()` ignores pause.

#### Unreal example

```cpp
UCLASS()
class AFollowCamera : public AActor
{
    GENERATED_BODY()
public:
    AFollowCamera()
    {
        PrimaryActorTick.bCanEverTick = true;
        PrimaryActorTick.TickGroup = TG_PostPhysics;          // after movement and physics
    }

    UPROPERTY(EditAnywhere) TObjectPtr<AActor> Target;

    virtual void BeginPlay() override
    {
        Super::BeginPlay();
        if (Target) AddTickPrerequisiteActor(Target);         // and after the target itself
        GetWorldTimerManager().SetTimer(Scan, this, &AFollowCamera::ScanForTargets, 0.5f, true);
    }

    virtual void Tick(float Dt) override
    {
        Super::Tick(Dt);
        if (!Target) return;
        const FVector Goal = Target->GetActorLocation() + FVector(-400, 0, 200);
        SetActorLocation(FMath::VInterpTo(GetActorLocation(), Goal, Dt, 8.f));
    }

private:
    FTimerHandle Scan;
    void ScanForTargets() { /* twice a second, not every frame */ }
};
```

#### Walk through

- `TickGroup = TG_PostPhysics` places the camera after movement and the physics step, so it reads the target's final position this frame.
- `AddTickPrerequisiteActor(Target)` makes the ordering explicit even if the target ticks in the same group.
- `VInterpTo` with `Dt` makes the smoothing frame-rate independent.
- The expensive scan runs on a **timer** twice per second instead of in `Tick`, so it costs nothing on most frames.

#### Pitfall

Reading another actor's state in `Tick` and getting values one frame old, then "fixing" it with a `Delay` node or `SetTimerForNextTick`. That hides the problem and adds a frame of latency. Fix it with tick groups and prerequisites, or by having the producer broadcast an event when its state changes.

#### Verify it

- Run `dumpticks` in the console to list registered tick functions with their groups and enabled state.
- In an Insights trace, expand the game thread's `UWorld_Tick` scope and look for each tick group and your actor's tick inside it.
- Add `UE_LOG` lines with `GFrameCounter` to two actors' ticks with and without prerequisites and compare the order.

#### Check your understanding

1. Which tick group should a camera that follows a ragdoll use, and why?
2. What `DeltaSeconds` does an actor with `TickInterval = 0.25` receive at 60 fps?
3. Why can a 0.01 s looping timer fire several times in one frame, and how do you stop that?

#### Discussion question

Unity runs physics on a fixed step and gameplay on a variable step; Unreal by default ticks physics once per frame with a variable step (substepping is optional). What are the trade-offs of each for a networked action game?

#### Summary

Each frame, the engine ticks each world through ordered tick groups around the physics step, then timers and latent actions, then hands the scene to the render thread. Place code with tick groups and prerequisites rather than delays, use tick intervals and timers to avoid per-frame work, and know which clock (dilated, real, audio) you're reading.

## Phase II — Assets, memory and threads

<a id="lecture-04"></a>
### Lecture 04 — Packages, serialization and cooking

#### You will be able to

- Describe what a `.uasset`/`.umap` package contains and how objects inside it are referenced.
- Explain tagged property serialisation and delta serialisation against archetypes.
- Describe what the cooker does and how cooked data reaches the runtime through IoStore.
- Handle asset renames and data format changes safely.

#### Why this matters

Content is most of a game's size and most of its loading time, and the editor format is not what ships. Broken references after renames, missing assets in packaged builds, versioning crashes when a struct changes and slow cooks all come from the package and cook pipeline.

#### Key definitions

- **Package (`UPackage`)**: a file (`.uasset`, `.umap`) containing one main asset and its inner objects, with tables of imports and exports.
- **Export / import**: an object stored in this package / a reference to an object in another package (by path).
- **Tagged property serialisation**: properties written with name and type tags, so loading tolerates added, removed or reordered properties.
- **Cooking**: converting editor packages into platform-specific runtime data, stripping editor-only data.
- **IoStore (`.utoc`/`.ucas`)**: the container format for cooked packages, loaded by the Zen loader with precomputed dependency information.
- **Redirector (`UObjectRedirector`)**: a small object left behind on rename/move that points to the new path.

#### How it works

```text
 Editor:  /Game/Weapons/BP_Rifle.uasset
          ├─ Summary (versions, flags)
          ├─ Name table (FNames used)
          ├─ Import table: /Script/Engine.StaticMesh, /Game/Meshes/SM_Rifle ...
          ├─ Export table: BP_Rifle (Blueprint), BP_Rifle_C (class), Default__BP_Rifle_C ...
          └─ Export data: tagged properties for each export
 Cook:    for each map/primary asset → load → collect dependencies → serialise for platform
          (texture formats, compiled shaders, stripped editor data) → package into IoStore chunks
 Runtime: async loader reads .utoc table of contents → schedules dependent packages → creates objects
```

- Saving calls `Serialize(FArchive&)` on each object. Reflected properties are written with tags, and only properties that **differ from the archetype** are written (delta serialisation), which keeps packages small and lets class default changes propagate.
- Custom data (raw arrays, bulk data like texture mips or mesh buffers) is written in `Serialize` overrides and versioned with **custom version GUIDs** (`FCustomVersion`), so old data can be upgraded on load.
- Cooking resolves the full dependency graph from the maps and primary assets you include. Anything only referenced by **string** (a path in a config file, a `TSoftObjectPtr` not registered with the Asset Manager) is not followed unless you add it to cook rules; that's the classic "works in editor, missing in package" bug.
- Cooked packages are placed into **IoStore** containers with a table of contents and precomputed dependency graphs, so the runtime **Zen loader** can issue large, parallel reads and create objects without parsing editor-style headers.
- **Zen Server / DDC**: derived data (compiled shaders, compressed textures) is cached by key so cooks and editor loads don't recompute it.

#### Unreal example

```cpp
// A struct whose on-disk format changes between versions.
struct FMyGameVersion
{
    enum Type { Initial = 0, AddedRarity, LatestPlusOne, Latest = LatestPlusOne - 1 };
    static const FGuid GUID;
};
const FGuid FMyGameVersion::GUID(0x8F2A1C3B, 0x4D7E9A10, 0xB2C3D4E5, 0x6F708192);
FCustomVersionRegistration GRegisterMyGameVersion(FMyGameVersion::GUID, FMyGameVersion::Latest, TEXT("MyGameVer"));

UCLASS()
class ULootTable : public UDataAsset
{
    GENERATED_BODY()
public:
    UPROPERTY(EditAnywhere) TArray<FName> Items;       // tagged: safe to add/remove properties
    TArray<uint8> Weights;                             // not reflected: custom serialised
    uint8 Rarity = 0;

    virtual void Serialize(FArchive& Ar) override
    {
        Super::Serialize(Ar);                          // tagged properties
        Ar.UsingCustomVersion(FMyGameVersion::GUID);
        Ar << Weights;
        if (Ar.CustomVer(FMyGameVersion::GUID) >= FMyGameVersion::AddedRarity)
        {
            Ar << Rarity;                              // only present in newer files
        }
    }
};
```

#### Walk through

- `Super::Serialize` writes the reflected `Items` array with tags; you can add more `UPROPERTY`s later without breaking old files.
- `Weights` and `Rarity` aren't reflected, so they're written raw. Raw data has no tags, so the custom version tells the loader whether `Rarity` exists in this file.
- `FCustomVersionRegistration` registers the GUID and latest version globally; packages record which custom versions they were saved with.
- When you add a field later, bump the enum and guard the read; old assets still load and are upgraded when re-saved.

#### Pitfall

Renaming or moving assets outside the editor (in Explorer or with `git mv`) breaks every reference to them, because references are stored by path. Rename inside the editor (which leaves **redirectors**), then run **Fix Up Redirectors** on the folder and commit the referencing packages too. Leftover redirectors also slow loading and confuse the cooker.

#### Verify it

- Open a `.uasset` with the editor's **Asset Audit** or `-run=` commandlets, or use the "Size Map" and "Reference Viewer" to see its imports.
- Cook a single map (`UnrealEditor-Cmd Project.uproject -run=cook -targetplatform=Windows -map=/Game/Maps/Test`) and read the cook log for assets pulled in.
- Load an asset by string path that isn't referenced anywhere in a packaged build and watch it fail; then add it to the Asset Manager or "Additional Asset Directories to Cook".

#### Check your understanding

1. Why does Unreal write only properties that differ from the archetype?
2. Why can an asset referenced only by a string path go missing from a packaged build?
3. When do you need a custom version instead of relying on tagged properties?

#### Discussion question

Unreal stores assets as binary packages, which can't be merged in source control. Some engines (Godot) default to text formats. What would Unreal gain and lose by moving to a text format for Blueprints and levels, and how does One File Per Actor already address part of the problem?

#### Summary

Packages store exports with tagged, delta-serialised properties plus custom-versioned raw data, and reference other packages by path. The cooker follows hard references from your maps and primary assets, converts data for the platform and writes IoStore containers for fast runtime loading. Rename assets in the editor, fix up redirectors, and register string-referenced content for cooking.

<a id="lecture-05"></a>
### Lecture 05 — Memory, references and streaming

#### You will be able to

- Describe Unreal's memory allocators and where different kinds of memory go.
- Explain how hard references form load trees and how to break them.
- Use the Streamable Manager and Asset Manager to load asynchronously.
- Explain texture and mesh streaming budgets.

#### Why this matters

Memory limits on consoles and mobile are hard: exceeding them is a crash, not a slowdown. Long initial loads and hitches during play usually trace back to references and synchronous loads made months earlier by someone who didn't see the consequences.

#### Key definitions

- **`FMalloc`**: the engine's global allocator interface; typical implementations are **Binned** allocators (size-class pools) with platform-specific backends.
- **LLM (Low-Level Memory tracker)**: tags allocations by category (Textures, Meshes, Animation, UObject) for reporting.
- **Hard reference**: a reflected pointer that forces the target to load with the referencer.
- **Soft reference**: a path (`FSoftObjectPath`) that can be resolved later.
- **Streaming pool**: the memory budget the texture streamer manages, loading and evicting mip levels.
- **`FStreamableHandle`**: a handle to an async load request that keeps loaded assets alive while held.

#### How it works

```text
 BP_PlayerCharacter (hard refs) ──► BP_Rifle ──► SM_Rifle, M_Rifle ──► T_Rifle_4K
                                 └► BP_RocketLauncher ──► NS_Explosion, Sound_Boom ...
                                 └► WBP_Inventory ──► every item icon
 Loading the player loads all of the above, recursively, before BeginPlay.
```

- Allocations go through `FMalloc`; small allocations use size-binned pools for speed. GPU resources (textures, buffers) are separate RHI allocations, and they're often the largest category.
- When a package loads, every **hard reference** in its exports must be resolved, which loads those packages too. Blueprint **cast nodes** and variables typed as a Blueprint class create hard references to that class and its defaults.
- Breaking chains: reference **C++ base classes or interfaces** instead of Blueprint classes, hold heavy assets in **soft pointers**, and load them when needed.
- The **Streamable Manager** (`UAssetManager::GetStreamableManager()`) loads soft paths asynchronously and returns a handle; the **Asset Manager** adds Primary Asset IDs, **bundles** (load only the "Game" or "UI" parts of an item) and cook/chunk rules.
- **Texture streaming** keeps only needed mips resident, computed from screen size and distance, within the pool; **Nanite** streams geometry pages on demand; **virtual texturing** streams texture tiles; **World Partition** streams actors by cell.

#### Unreal example

```cpp
UCLASS(BlueprintType)
class UWeaponDefinition : public UPrimaryDataAsset
{
    GENERATED_BODY()
public:
    UPROPERTY(EditDefaultsOnly, Category = "UI", meta = (AssetBundles = "UI"))
    TSoftObjectPtr<UTexture2D> Icon;

    UPROPERTY(EditDefaultsOnly, Category = "Game", meta = (AssetBundles = "Game"))
    TSoftClassPtr<AActor> WeaponActor;

    virtual FPrimaryAssetId GetPrimaryAssetId() const override
    {
        return FPrimaryAssetId(TEXT("Weapon"), GetFName());
    }
};

void UArmoury::EquipAsync(UWeaponDefinition* Def)
{
    FStreamableManager& Streamable = UAssetManager::GetStreamableManager();
    Handle = Streamable.RequestAsyncLoad(Def->WeaponActor.ToSoftObjectPath(),
        FStreamableDelegate::CreateWeakLambda(this, [this, Def]()
        {
            if (UClass* Cls = Def->WeaponActor.Get())
            {
                GetWorld()->SpawnActor<AActor>(Cls, GetOwnerTransform());
            }
        }));
}
```

#### Walk through

- `UWeaponDefinition` holds only **soft** references, so loading the list of weapons for a menu loads small data assets, not meshes and effects.
- The `AssetBundles` metadata lets the Asset Manager load just the "UI" bundle (icons) for the menu, and the "Game" bundle when the weapon is equipped.
- `RequestAsyncLoad` schedules the load on the async loading thread and calls back on the game thread when done. Keeping `Handle` keeps the loaded class alive; releasing it lets the GC unload it.
- `CreateWeakLambda(this, ...)` skips the callback if the armoury was destroyed before the load finished.

#### Pitfall

Calling `Def->WeaponActor.LoadSynchronous()` in gameplay code because it's simpler. If the asset isn't already loaded, the game thread blocks while the package and all its dependencies are read and created: a hitch of tens or hundreds of milliseconds, worse on consoles with slower storage. Synchronous loads are fine in loading screens and editor tools only.

#### Verify it

- Right-click your player Blueprint → **Size Map** to see total memory and disk size of everything it hard-references.
- Run `memreport -full` before and after opening a menu, and diff the texture and object sections.
- Capture an Insights trace with the `loadtime` and `memory` channels and look for `LoadPackage` / `FlushAsyncLoading` scopes on the game thread during gameplay.

#### Check your understanding

1. Why does a Blueprint cast node increase memory use?
2. What does keeping an `FStreamableHandle` do, and what happens when you release it?
3. Why is GPU memory often a bigger problem than UObject memory?

#### Discussion question

Hard references are convenient and catch broken links at cook time; soft references save memory but fail at runtime if paths break. How would you set team rules (and automated checks) for which to use where?

#### Summary

Hard references form load trees that pull assets into memory together; break them with C++ bases, interfaces and soft pointers. Load heavy content asynchronously through the Streamable and Asset Managers, keep handles for as long as you need assets, and rely on texture, Nanite and World Partition streaming within explicit budgets. Measure with Size Map, `memreport` and Memory Insights.

<a id="lecture-06"></a>
### Lecture 06 — The threading model and the Tasks system

#### You will be able to

- Name Unreal's main threads and what each owns.
- Run work in parallel with `UE::Tasks`, `ParallelFor` and async functions.
- Move data safely between the game thread and workers.
- Recognise thread-safety rules for UObjects and render resources.

#### Why this matters

Modern CPUs have many cores, but gameplay code mostly runs on one: the game thread. Using workers well can halve frame time; using them carelessly causes crashes that appear once in a thousand runs.

#### Key definitions

- **Game thread**: runs world ticking, gameplay, Blueprints and most UObject operations.
- **Render thread** and **RHI thread**: turn scene state into GPU commands (see lecture 11).
- **Task graph / `UE::Tasks`**: the engine's job system: a pool of worker threads that run small tasks with dependencies.
- **`ParallelFor`**: splits a loop across workers and waits for completion.
- **Pipe (`UE::Tasks::FPipe`)**: runs tasks one at a time in order, without a dedicated thread, to protect shared state.

#### How it works

```text
 Game thread:   [tick world] ──► [send scene updates] ──► next frame ...
 Render thread:        [render frame N-1] ──────────────► ...
 RHI thread:                 [submit N-1 to GPU] ───────► ...
 Workers (N):   physics, animation, Niagara, tasks you launch, async loading, audio
```

- The game thread and render thread pipeline frames: the render thread is usually one frame behind, and the engine syncs them so the game thread can't run too far ahead (`FFrameEndSync`).
- **UObjects are not thread-safe**: creating them, changing reflected properties others read, and most engine APIs must run on the game thread. Some systems explicitly support worker access (thread-safe animation updates, Mass processors, physics async callbacks).
- `UE::Tasks::Launch(Debug name, Lambda, Prerequisites)` returns a task handle you can wait on or use as a prerequisite for other tasks; tasks can have nested tasks and run on the worker pool.
- `ParallelFor(Num, [](int32 Index){...})` is the easiest way to parallelise data-parallel loops; it blocks the calling thread until done (the caller helps execute).
- Return results to the game thread with `AsyncTask(ENamedThreads::GameThread, ...)` or by storing them and picking them up in the next tick.

#### Unreal example

```cpp
// Compute visibility scores for many points off the game thread, then apply results.
void AScoutManager::RescoreAsync()
{
    TArray<FVector> Points = CandidatePoints;                 // copy: workers don't touch this actor
    const FVector Eye = GetPlayerEye();
    TWeakObjectPtr<AScoutManager> WeakThis(this);

    UE::Tasks::Launch(UE_SOURCE_LOCATION, [Points = MoveTemp(Points), Eye, WeakThis]()
    {
        TArray<float> Scores;
        Scores.SetNumUninitialized(Points.Num());
        ParallelFor(Points.Num(), [&](int32 I)
        {
            const float D = FVector::Dist(Points[I], Eye);
            Scores[I] = 1.f / (1.f + D * 0.001f);             // pure math: thread-safe
        });

        AsyncTask(ENamedThreads::GameThread, [WeakThis, Scores = MoveTemp(Scores)]()
        {
            if (AScoutManager* Self = WeakThis.Get())
            {
                Self->ApplyScores(Scores);                     // UObject work on the game thread
            }
        });
    });
}
```

#### Walk through

- The points are **copied** into the task, so workers never read the actor's members while the game thread might change them.
- The outer task runs on a worker; `ParallelFor` splits the loop further across workers. Each iteration writes only its own `Scores[I]`, so no locking is needed.
- Results return to the game thread with `AsyncTask`, and a **weak pointer** guards against the manager having been destroyed in the meantime.
- Only pure computation runs on workers; anything touching UObjects, the world or physics queries (unless using thread-safe query APIs) stays on the game thread.

#### Pitfall

Capturing `this` in a worker lambda and calling `GetWorld()->LineTraceSingleByChannel` or modifying a `UPROPERTY` array from a worker. It may work for a while, then crash or corrupt data when the GC runs or the game thread touches the same array. Copy inputs, compute, and apply results on the game thread, or use APIs documented as thread-safe (e.g. async traces with `AsyncLineTraceByChannel`).

#### Verify it

- In Unreal Insights, view the **Timing** panel's thread tracks and find your task by its `UE_SOURCE_LOCATION` name on worker threads.
- Run with `-onethread` to force single-threaded execution and compare timings (and to check whether a bug is threading-related).
- Enable the `task` trace channel and open Insights' **Tasks** view to see task launches, dependencies and waits.

#### Check your understanding

1. Why does the render thread run a frame behind the game thread?
2. What's wrong with calling a UObject function from a worker thread, even if it only reads?
3. When would you use `ParallelFor` instead of launching a task?

#### Discussion question

Unity's Job System enforces safety with a checker that tracks native container access; Unreal's Tasks system trusts the programmer. Which approach would you prefer for a large team, and what conventions or tools would you add in Unreal?

#### Summary

Gameplay and UObjects live on the game thread; the render and RHI threads trail it, and a worker pool runs physics, animation, loading and your tasks. Use `UE::Tasks` and `ParallelFor` for pure computation on copied data, return results to the game thread, guard with weak pointers, and verify with Insights.

## Phase III — Simulation and networking

<a id="lecture-07"></a>
### Lecture 07 — Chaos physics: stepping, substepping and async physics

#### You will be able to

- Describe how Chaos integrates with the frame by default.
- Explain substepping and async (fixed-tick) physics and when to enable them.
- Apply forces correctly in each mode.
- Explain why physics differs between machines and what affects determinism.

#### Why this matters

Vehicles that behave differently at 30 and 120 fps, ragdolls that explode on a hitch, and forces that feel twice as strong on fast machines are all frame-rate coupling problems. Chaos gives you options to decouple physics from the frame; you need to know which you're using.

#### Key definitions

- **Chaos**: Unreal's physics engine (rigid bodies, collision, destruction, cloth, vehicles).
- **Physics scene / solver**: the simulation of one world's bodies.
- **Game thread representation vs physics thread representation**: Chaos keeps separate particle data for the game thread and the solver, synchronised each step (the "proxy" model).
- **Substepping**: dividing one frame's variable `DeltaTime` into several smaller physics steps.
- **Async physics**: running physics on a **fixed timestep** decoupled from the frame, with results interpolated for rendering.

#### How it works

```text
 Default (per frame, variable dt):     frame dt ──► one solver step (dt clamped by MaxPhysicsDeltaTime)
 Substepping:                          frame dt ──► N steps of dt/N (N ≤ MaxSubsteps)
 Async physics (fixed dt, e.g. 1/60):  frames ─┬─ accumulate time ─► 0..k fixed steps on physics thread
                                               └─ game thread reads interpolated results
```

- By default, the world kicks off a physics step in `TG_StartPhysics` with the frame's delta time and waits for results in `TG_EndPhysics`. Variable steps make simulation results depend on frame rate.
- `Project Settings → Physics → Substepping` splits long frames into smaller steps for stability (stiff constraints, fast vehicles). Forces applied once per frame are applied across substeps; for per-substep logic, use physics callbacks.
- **Async physics** (`Tick Physics Async`, with an async fixed time step) runs the solver on its own fixed tick, potentially several steps per frame or none. Gameplay reads interpolated positions; to apply forces every physics step, use **physics thread callbacks** such as `UAsyncPhysicsTickComponent::AsyncPhysicsTickComponent` or a sim callback object.
- Chaos is not cross-platform deterministic by default: floating-point differences, thread scheduling, and variable time steps all change results. Async fixed-step physics plus fixed input ordering gets you much closer on one platform, which networked physics prediction relies on.
- Collision queries (traces) run against the game thread's view of the scene and are valid any time on the game thread.

#### Unreal example

```cpp
// A hover pad that applies a spring force every physics step, independent of frame rate.
UCLASS(meta = (BlueprintSpawnableComponent))
class UHoverComponent : public UAsyncPhysicsTickComponent
{
    GENERATED_BODY()
public:
    UPROPERTY(EditAnywhere) float RestHeight = 120.f;
    UPROPERTY(EditAnywhere) float Stiffness = 900.f;
    UPROPERTY(EditAnywhere) float Damping = 60.f;

    virtual void AsyncPhysicsTickComponent(float DeltaTime, float SimTime) override
    {
        Super::AsyncPhysicsTickComponent(DeltaTime, SimTime);
        UPrimitiveComponent* Body = Cast<UPrimitiveComponent>(GetOwner()->GetRootComponent());
        if (!Body) return;
        // Read and write the physics-thread state (game-thread getters would be stale here).
        FBodyInstanceAsyncPhysicsTickHandle Handle = Body->GetBodyInstanceAsyncPhysicsTickHandle();
        if (Handle.IsValid())
        {
            const FVector Pos = Handle->X();
            const FVector Vel = Handle->V();
            const float Height = Pos.Z - GroundZ;
            const float Force = Stiffness * (RestHeight - Height) - Damping * Vel.Z;
            Handle->AddForce(FVector(0, 0, Force * Handle->M()));
        }
    }
    float GroundZ = 0.f;
};
```

#### Walk through

- The component ticks with the **physics step**, not the frame, so the spring is evaluated at a fixed rate: the hover behaves the same at 30 and 144 fps.
- Inside the async tick, you work with the **physics-thread** handle (position `X`, velocity `V`, mass `M`). Reading `GetActorLocation()` here would give the game thread's interpolated or last-synced value.
- `GetBodyInstanceAsyncPhysicsTickHandle` returns a wrapper around the body's physics-thread rigid body handle; `->` reaches the internal handle. Internal physics APIs move between engine versions, so check the signature in your version's `PrimitiveComponent.h`.
- The spring uses damping on vertical velocity, the standard critically-damped-ish hover controller; with variable frame steps the same constants could oscillate.

#### Pitfall

Calling `AddForce` once in a normal `Tick` with substepping or async physics enabled and assuming it acts for the whole frame. Depending on the mode, a force applied on the game thread is applied for one step or accumulated in ways that change with frame rate. Apply continuous forces from a physics-step callback, and use impulses (`AddImpulse`) for one-off events.

#### Verify it

- Toggle Project Settings → Physics → substepping and async physics, record a falling stack at `t.MaxFPS 30` and `t.MaxFPS 144`, and compare.
- Use the **Chaos Visual Debugger** to record and replay solver frames, inspecting particles, contacts and constraints step by step.
- In Insights, find the physics task scopes on worker threads and the `TG_EndPhysics` wait on the game thread.

#### Check your understanding

1. Why does a variable physics step make results depend on frame rate?
2. What's the difference between substepping and async physics?
3. Why can't you read `GetActorLocation()` inside an async physics callback and expect current values?

#### Discussion question

Networked physics games (vehicles, physics puzzles) need consistent results between client and server. What are the options in Unreal (server-authoritative replication with smoothing, Chaos's networked physics prediction, deterministic lockstep), and what does each cost?

#### Summary

Chaos steps once per frame by default, so results depend on frame rate. Substepping subdivides frames for stability; async physics runs a fixed-rate solver on its own thread with interpolation. Apply continuous forces from physics-step callbacks, use the Chaos Visual Debugger to inspect simulations, and don't assume determinism across machines.

<a id="lecture-08"></a>
### Lecture 08 — Networked character movement: prediction and correction

#### You will be able to

- Describe how `UCharacterMovementComponent` predicts, sends and reconciles moves.
- Explain the roles of `FSavedMove_Character`, compressed flags and `ClientAdjustPosition`.
- Extend movement with a new ability (sprint) without corrections.
- Describe the Mover plugin's model and how it differs.

#### Why this matters

Movement is the most latency-sensitive part of a multiplayer game. Players feel 50 ms of input lag immediately, and every custom movement feature added the "obvious" way causes rubber-banding. Character movement is also the clearest worked example of client-side prediction, a pattern used throughout networked games.

#### Key definitions

- **Autonomous proxy**: the client's own pawn, which predicts its movement locally.
- **Saved move**: a record of one client move (input acceleration, delta time, flags, resulting position) kept until the server acknowledges it.
- **Server move RPC**: the client's packed moves sent to the server (`ServerMovePacked`).
- **Correction**: the server telling the client its authoritative position for a move timestamp (`ClientAdjustPosition`).
- **Replay**: after a correction, the client resets to the corrected state and re-simulates unacknowledged saved moves.
- **Simulated proxy smoothing**: interpolation of other players' characters between replicated updates.

#### How it works

```text
 Client (autonomous)                              Server
 t=10 input → PerformMovement → save move#10 ──►  receives move#10 → PerformMovement
 t=11 input → PerformMovement → save move#11      compare to client location
 t=12 ...                                     ◄── ok: ack #10 (client deletes saved moves ≤ 10)
                                              ◄── or ClientAdjustPosition(#11, pos, vel)
 on correction: set pos/vel to server's at #11 → replay saved moves #12, #13 ... → continue
```

- The client runs `PerformMovement` immediately for responsive input. Moves are combined where possible (`CanCombineWith`) and sent in batches to save bandwidth.
- The server runs the same `PerformMovement` with the client's input and delta time, then checks the client-reported location against its own. Small differences within tolerance are accepted; larger ones trigger a correction.
- Anything that affects movement must be identical on both sides **for the same move**. Data that only exists on the client (a sprint key) has to travel inside the saved move. Data that only exists on the server (a slowing debuff) must be replicated in a way that both sides apply at the same time, or the client will be corrected.
- Custom data: legacy approach uses four **custom compressed flags** (`FLAG_Custom_0`–`3`) in the saved move. UE 5 also supports custom move data structs through `FCharacterNetworkMoveData` for more state.
- **Mover** (plugin, experimental in early 5.x and maturing since) restructures this into explicit input commands, sync state and movement modes, built on the Network Prediction framework, so custom moves are data rather than overrides of a huge component.

#### Unreal example

```cpp
// Sprint carried inside saved moves via a compressed flag.
class FSavedMove_My : public FSavedMove_Character
{
public:
    uint8 bWantsToSprint : 1;
    virtual void Clear() override { Super::Clear(); bWantsToSprint = 0; }
    virtual uint8 GetCompressedFlags() const override
    {
        uint8 Flags = Super::GetCompressedFlags();
        if (bWantsToSprint) Flags |= FLAG_Custom_0;
        return Flags;
    }
    virtual bool CanCombineWith(const FSavedMovePtr& New, ACharacter* C, float MaxDelta) const override
    {
        return bWantsToSprint == static_cast<FSavedMove_My*>(New.Get())->bWantsToSprint
            && Super::CanCombineWith(New, C, MaxDelta);
    }
    virtual void SetMoveFor(ACharacter* C, float Dt, const FVector& Accel, FNetworkPredictionData_Client_Character& Data) override
    {
        Super::SetMoveFor(C, Dt, Accel, Data);
        bWantsToSprint = Cast<UMyMovement>(C->GetCharacterMovement())->bWantsToSprint;
    }
    virtual void PrepMoveFor(ACharacter* C) override
    {
        Super::PrepMoveFor(C);                                   // used when replaying
        Cast<UMyMovement>(C->GetCharacterMovement())->bWantsToSprint = bWantsToSprint;
    }
};

void UMyMovement::UpdateFromCompressedFlags(uint8 Flags)
{
    Super::UpdateFromCompressedFlags(Flags);                     // server side
    bWantsToSprint = (Flags & FSavedMove_Character::FLAG_Custom_0) != 0;
}

float UMyMovement::GetMaxSpeed() const
{
    const float Base = Super::GetMaxSpeed();
    return (bWantsToSprint && MovementMode == MOVE_Walking) ? Base * 1.6f : Base;
}
// Also: a FNetworkPredictionData_Client_Character subclass whose AllocateNewMove returns FSavedMove_My,
// returned from UMyMovement::GetPredictionData_Client.
```

#### Walk through

- `SetMoveFor` captures the sprint state when the move is created; `GetCompressedFlags` packs it into the move sent to the server.
- On the server, `UpdateFromCompressedFlags` restores `bWantsToSprint` **before** that move is simulated, so `GetMaxSpeed` returns the same value on both sides.
- `PrepMoveFor` restores the flag during **replay** after a correction; without it, replayed moves would use the current flag and diverge.
- `CanCombineWith` prevents merging a sprinting and a walking move into one, which would lose the change.

#### Pitfall

Implementing sprint by calling a Server RPC that sets `MaxWalkSpeed` on the server and setting it locally on the client. The RPC and moves arrive at different times, so for a few moves the server simulates walk speed while the client predicted sprint speed: corrections and rubber-banding, worse with latency and packet loss.

#### Verify it

- Use `p.NetShowCorrections 1` to draw corrections, and the network emulation settings (Editor Preferences → Level Editor → Play → Network Emulation) to add latency and loss.
- Compare the RPC-based sprint and the saved-move sprint at 150 ms latency.
- Read `UCharacterMovementComponent::ReplicateMoveToServer` and `ServerMove_PerformMovement` in the engine source.

#### Check your understanding

1. Why must the client keep saved moves after sending them?
2. What happens on the client when it receives `ClientAdjustPosition`?
3. Why does a server-only speed change cause corrections, and what are two ways to fix it?

#### Discussion question

Prediction makes the local player responsive but means the server sees the client's past. How does this affect hit registration for shooters, and what does server-side rewind (lag compensation) trade away in fairness for the victim?

#### Summary

The character movement component predicts locally, saves moves, sends them to the server, and on correction resets and replays unacknowledged moves. Anything that changes movement must be part of the move data so both sides simulate identically, and replay must restore it. Mover restructures this model around explicit inputs and state.

<a id="lecture-09"></a>
### Lecture 09 — Replication internals: drivers, channels and Iris

#### You will be able to

- Describe the net driver, connections, channels and how actors are replicated.
- Explain how property replication detects and sends changes.
- Explain relevancy, priority, dormancy and update frequency.
- Describe what Iris changes and when to consider it.

#### Why this matters

Replication bugs ("the door is open on the server but not on clients", "the score updates only sometimes") and server CPU limits both come from how the replication system decides what to send. Server CPU spent on replication often caps player counts before bandwidth does.

#### Key definitions

- **`UNetDriver`**: manages network connections for a world (the game net driver, beacons, demo recording).
- **`UNetConnection`**: one client connection (on the server) or the server connection (on a client).
- **Channel**: a stream within a connection; the **control channel**, **voice**, and one **actor channel** per replicated actor relevant to that connection.
- **Shadow state / changelists**: the copy of last-sent property values used to detect changes.
- **Dormancy**: a state where an actor isn't considered for replication until it's flushed or woken.
- **Iris**: the newer replication system (opt-in), with a data-oriented design, filtering and prioritisation frameworks.

#### How it works

```text
 Each server net tick (NetServerMaxTickRate):
  gather replicated actors → for each connection:
     relevancy (cull distance, owner-only, always-relevant)
     priority (NetPriority × time since last update, view)
     bandwidth budget per connection
  for chosen actors: compare properties with shadow state → serialise changed ones (and conditions)
                    → send RPCs queued for that actor → bunches in packets
 Client: actor channel opens → spawn actor → apply properties → OnRep functions → process RPCs
```

- **Generic replication**: for each replicated actor and connection, the engine compares current property memory to the last-sent state (shared across connections using changelists in the replication graph/push model). **Push model** (`MARK_PROPERTY_DIRTY_FROM_NAME`) lets you tell the engine which properties changed so it doesn't compare all of them.
- **Reliability**: properties are not individually reliable; the system re-sends the latest value until acknowledged, so clients eventually see the newest state but may skip intermediate values. **Reliable RPCs** are retransmitted in order; unreliable RPCs and multicasts can be dropped.
- **Relevancy** decides whether the actor exists for that client at all. When it becomes irrelevant, its channel closes and the client destroys it; when relevant again, it's re-spawned with current state, which is why state must live in properties, not in past multicasts.
- **Dormancy** (`DORM_Initial`, `DORM_DormantAll`) removes rarely changing actors from consideration; call `FlushNetDormancy()` before changing them.
- **Replication Graph** groups actors into nodes (spatial grid, always relevant, per-connection lists) to avoid per-actor, per-connection checks. **Iris** goes further: replication state descriptors built from reflection, quantised and serialised in batches, with filtering (spatial, owner, groups) and prioritisers as plug-in pieces, designed for large-scale servers.

#### Unreal example

```cpp
UCLASS()
class ACapturePoint : public AActor
{
    GENERATED_BODY()
public:
    ACapturePoint()
    {
        bReplicates = true;
        SetNetUpdateFrequency(2.f);                          // rarely changes
        NetDormancy = DORM_Initial;                          // sleep until something happens
        bAlwaysRelevant = true;                              // shown on everyone's map
    }

    UPROPERTY(ReplicatedUsing = OnRep_Owner) uint8 OwningTeam = 0;
    UPROPERTY(Replicated) float Progress = 0.f;

    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override
    {
        Super::GetLifetimeReplicatedProps(Out);
        FDoRepLifetimeParams Params;
        Params.bIsPushBased = true;
        DOREPLIFETIME_WITH_PARAMS_FAST(ACapturePoint, OwningTeam, Params);
        DOREPLIFETIME_WITH_PARAMS_FAST(ACapturePoint, Progress, Params);
    }

    void ServerSetProgress(float NewProgress, uint8 Team)     // called with authority
    {
        FlushNetDormancy();                                  // wake before changing
        Progress = NewProgress;
        MARK_PROPERTY_DIRTY_FROM_NAME(ACapturePoint, Progress, this);
        if (Team != OwningTeam)
        {
            OwningTeam = Team;
            MARK_PROPERTY_DIRTY_FROM_NAME(ACapturePoint, OwningTeam, this);
            OnRep_Owner();                                   // OnRep doesn't run on the server
        }
    }

    UFUNCTION() void OnRep_Owner() { /* recolour flag, play sound */ }
};
```

#### Walk through

- Low `NetUpdateFrequency`, initial dormancy and push-based properties mean the server spends almost nothing on this actor until it changes.
- `FlushNetDormancy()` makes the replication system consider the actor again; changing properties on a dormant actor without it means clients may never see the change.
- `MARK_PROPERTY_DIRTY_FROM_NAME` is required for push-based properties; forgetting it means the change isn't sent (push model must be enabled with `net.IsPushModelEnabled`).
- `OnRep_` functions run only on clients when a new value arrives, so the server calls it manually to share the cosmetic logic.

#### Pitfall

Sending state as a **Multicast RPC** ("OnCaptured") instead of a property. Players who join later, or who were out of relevancy range when it fired, never receive it, and the capture point shows the wrong team for them. Use properties for state and multicasts only for transient effects.

#### Verify it

- Record a session with Network Insights (`-NetTrace=1 -trace=net`) and inspect per-actor bytes and property counts.
- Use `net.RepGraph...` or `stat net` counters to see actors considered vs replicated per tick.
- Test late-join: start a listen server, change state, then connect a second client and check that state is correct.

#### Check your understanding

1. Why are properties "eventually consistent" rather than reliable, and why is that usually what you want?
2. What happens to an actor on a client when it stops being relevant, and then becomes relevant again?
3. What does push model replication save, and what's the cost of forgetting to mark a property dirty?

#### Discussion question

Iris was designed for large servers (Fortnite-scale), with batching and data-oriented processing. For a 4-player co-op game, would you adopt Iris, the Replication Graph, or neither? What would drive your decision?

#### Summary

The net driver sends, per connection, the changed properties and queued RPCs of relevant actors, prioritised within a bandwidth budget. Properties carry state eventually and survive relevancy changes; RPCs carry events. Dormancy, push model, update frequency and relevancy settings cut server cost, and the Replication Graph and Iris scale the decision process.

<a id="lecture-10"></a>
### Lecture 10 — The Gameplay Ability System, inside

#### You will be able to

- Describe the roles of the Ability System Component, attributes, abilities, effects, tags and cues.
- Explain how an ability activates, commits and predicts on the client.
- Explain how Gameplay Effects aggregate modifiers onto attributes.
- Decide when GAS fits a project.

#### Why this matters

GAS is used in Fortnite and Lyra and appears in many Unreal job descriptions. It's also complex: teams that adopt it without understanding prediction keys, effect stacking and attribute aggregation end up fighting it. Knowing its internals turns it from magic into a set of well-defined pieces.

#### Key definitions

- **ASC (`UAbilitySystemComponent`)**: the component that owns abilities, active effects, attributes and tags for an actor.
- **Attribute Set**: a UObject with `FGameplayAttributeData` members (Health, MaxHealth), each with a base and a current value.
- **Gameplay Ability (`UGameplayAbility`)**: logic that runs when activated: checks costs and cooldowns, commits them, runs ability tasks.
- **Gameplay Effect (`UGameplayEffect`)**: a data-only class describing changes to attributes and tags: instant, duration or infinite; with modifiers, stacking rules and periods.
- **Gameplay Cue**: cosmetic response triggered by tag, replicated cheaply and run locally (sounds, particles).
- **Prediction key**: an ID that ties client-predicted actions to server confirmation so they can be confirmed or rolled back.

#### How it works

```text
 Input ──► ASC::TryActivateAbility
           ├─ CanActivate: tags (blocked/required), cooldown effect active?, cost affordable?
           ├─ client: predict activation with a new prediction key ──► server RPC
           ├─ ability runs: CommitAbility (apply cost + cooldown effects), ability tasks (montage, wait event)
           └─ server confirms or rejects → client rolls back predicted effects/tags on reject
 Gameplay Effect applied ──► Active effect list ──► aggregator per attribute:
      Base value → (Add) → (Multiply) → (Divide) → (Override) → Current value → OnAttributeChange
```

- An ability is a class with an instancing policy (per actor, per execution, or not instanced). Activation goes through the ASC; abilities use **ability tasks** (`PlayMontageAndWait`, `WaitTargetData`, `WaitGameplayEvent`) for latent behaviour.
- **Cost** and **cooldown** are themselves Gameplay Effects: a cost is an instant effect reducing Mana; a cooldown is a duration effect granting a cooldown tag. Checking "is it on cooldown?" means checking that tag.
- **Instant** effects change the base value (damage). **Duration/infinite** effects add modifiers to an **aggregator**; the current value is recomputed from base plus all active modifiers, so removing a buff restores the value exactly.
- Execution calculations (`UGameplayEffectExecutionCalculation`) handle complex formulas (damage with armour and resistances) by capturing attributes from source and target.
- **Prediction**: the client can predict activation, cost, cooldown, effects on itself and cues, tagged with a prediction key. When the server's result replicates back with that key, predicted versions are reconciled. Predicting effects on **other** actors (damage to enemies) is generally not supported; that waits for the server.

#### Unreal example

```cpp
UCLASS()
class UMyAttributeSet : public UAttributeSet
{
    GENERATED_BODY()
public:
    UPROPERTY(BlueprintReadOnly, ReplicatedUsing = OnRep_Health) FGameplayAttributeData Health;
    ATTRIBUTE_ACCESSORS_BASIC(UMyAttributeSet, Health)      // helper macro pattern; Lyra defines its own
    UPROPERTY(BlueprintReadOnly, Replicated) FGameplayAttributeData MaxHealth;
    ATTRIBUTE_ACCESSORS_BASIC(UMyAttributeSet, MaxHealth)

    virtual void PreAttributeChange(const FGameplayAttribute& Attr, float& NewValue) override
    {
        if (Attr == GetHealthAttribute()) NewValue = FMath::Clamp(NewValue, 0.f, GetMaxHealth());
    }
    virtual void PostGameplayEffectExecute(const FGameplayEffectModCallbackData& Data) override
    {
        if (Data.EvaluatedData.Attribute == GetHealthAttribute())
        {
            SetHealth(FMath::Clamp(GetHealth(), 0.f, GetMaxHealth()));
            if (GetHealth() <= 0.f) { /* send a Death gameplay event to the owner's ASC */ }
        }
    }
    UFUNCTION() void OnRep_Health(const FGameplayAttributeData& Old)
    {
        GAMEPLAYATTRIBUTE_REPNOTIFY(UMyAttributeSet, Health, Old);
    }
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
};

UCLASS()
class UGA_Dash : public UGameplayAbility
{
    GENERATED_BODY()
    virtual void ActivateAbility(const FGameplayAbilitySpecHandle Handle, const FGameplayAbilityActorInfo* Info,
        const FGameplayAbilityActivationInfo ActivationInfo, const FGameplayEventData* Trigger) override
    {
        if (!CommitAbility(Handle, Info, ActivationInfo))     // applies cost + cooldown effects
        {
            EndAbility(Handle, Info, ActivationInfo, true, true);
            return;
        }
        ACharacter* Char = CastChecked<ACharacter>(Info->AvatarActor.Get());
        Char->LaunchCharacter(Char->GetActorForwardVector() * 1500.f, true, false);
        EndAbility(Handle, Info, ActivationInfo, true, false);
    }
};
```

#### Walk through

- `PreAttributeChange` clamps the **current** value whenever modifiers change it; `PostGameplayEffectExecute` runs after an instant effect changes the **base** value (damage), where you clamp and react to death.
- `GAMEPLAYATTRIBUTE_REPNOTIFY` lets the ASC handle replicated attribute changes, including reconciling predicted values.
- `CommitAbility` checks and applies cost and cooldown effects atomically; if it fails (not enough stamina), the ability ends without doing anything.
- Dash's movement uses `LaunchCharacter` for brevity; a production dash would use a root-motion source or the movement component's prediction so it doesn't cause corrections (lecture 08).
- `ATTRIBUTE_ACCESSORS_BASIC` stands for the getter/setter/initter macro set many projects define (the engine provides the building blocks; samples define the combined macro).

#### Pitfall

Changing attributes directly (`SetHealth(GetHealth() - 10)`) from gameplay code instead of applying a Gameplay Effect. It bypasses the aggregator, so buffs and debuffs, prediction, effect history and execution calculations all go out of sync, and the next modifier recalculation may overwrite your change.

#### Verify it

- Use `showdebug abilitysystem` in PIE to see attributes, active effects, tags and abilities on the viewed actor.
- Apply a +50% speed buff and a −20% slow, remove the buff, and check that the current value returns exactly.
- Read `FActiveGameplayEffectsContainer` and `FAggregator` in the GameplayAbilities plugin source.

#### Check your understanding

1. Why are cost and cooldown implemented as Gameplay Effects?
2. What's the difference between how instant effects and duration effects change an attribute?
3. What can the client predict in GAS, and what must wait for the server?

#### Discussion question

GAS solves abilities, stats and status effects with one general framework at the cost of complexity. For a team of three making a single-player action game with eight abilities, what would you build instead, and at what point would you switch to GAS?

#### Summary

GAS centres on the Ability System Component: abilities check and commit costs and cooldowns (both Gameplay Effects), effects modify attributes either instantly (base value) or through aggregated modifiers (current value), tags express state, and cues handle cosmetics. Prediction keys let clients predict their own activation and effects. Always change attributes through effects.

## Phase IV — Rendering and scale

<a id="lecture-11"></a>
### Lecture 11 — The renderer: proxies, draw commands and the Render Dependency Graph

#### You will be able to

- Explain how game-thread components are mirrored on the render thread through scene proxies.
- Describe the path from visible primitives to mesh draw commands and GPU passes.
- Explain what the Render Dependency Graph (RDG) does.
- Send data safely from game code to the render thread.

#### Why this matters

Rendering cost appears in three places: the game thread (updating render state), the render thread (visibility and draw command generation) and the GPU. Knowing the pipeline tells you which `stat unit` number your change affects and why "just setting a material parameter every frame on 5,000 meshes" is expensive.

#### Key definitions

- **`FScene`**: the render thread's representation of a world; the game thread's `UWorld` owns it.
- **Scene proxy (`FPrimitiveSceneProxy`)**: the render-thread copy of a primitive component's render state, created by `CreateSceneProxy`.
- **Render state dirty**: a component flag that causes its proxy to be updated or recreated at the end of the frame.
- **Mesh draw command (MDC)**: a cached, sortable description of a draw (shaders, bindings, vertex/index buffers) for a mesh in a pass.
- **RDG (Render Dependency Graph)**: a framework where render code declares passes and their resources; RDG then orders, culls unused passes, manages transient memory and inserts barriers.
- **RHI**: the Render Hardware Interface that abstracts D3D12, Vulkan and Metal.

#### How it works

```text
 Game thread:  UStaticMeshComponent ── MarkRenderStateDirty ──► end of frame: SendRenderTransform / recreate proxy
 Render thread: FScene: proxies + lights
   1. Visibility: frustum, distance, occlusion (HZB), Nanite culling on GPU
   2. Gather: visible proxies → mesh batches → cached mesh draw commands per pass
   3. RDG: AddPass(Depth prepass) → AddPass(Base pass/GBuffer) → Lighting/Lumen → Translucency → Post
           compile graph → barriers, transient allocation → execute
 RHI thread: translate RHI commands → D3D12/Vulkan/Metal command lists → GPU
```

- Components don't render themselves; their **proxies** do. Changing a component's transform or material marks render state dirty, and the change is sent to the render thread at a sync point. Recreating a proxy (changing the mesh, some material changes) is much more expensive than updating a transform.
- For static scenes, **mesh draw commands are cached** when proxies are added, so the per-frame cost is mostly visibility and submitting cached commands. Dynamic changes (per-frame material parameter changes through dynamic material instances on many meshes) can invalidate caching.
- **Custom Primitive Data** and per-instance custom data let you vary materials per primitive or instance without separate material instances, keeping batching.
- Render code doesn't touch game objects. Game code sends work with `ENQUEUE_RENDER_COMMAND`, copying the data it needs into the lambda.
- RDG passes declare what they read and write (`FRDGTextureRef`, `FRDGBufferRef`); RDG decides order, culls passes whose outputs aren't used and aliases transient memory between passes.

#### Unreal example

```cpp
// Varying colour on many meshes without breaking batching: custom primitive data.
void ASwarm::Recolour(float Time)
{
    for (int32 I = 0; I < Meshes.Num(); ++I)
    {
        const float Hue = FMath::Fmod(Time * 0.1f + I * 0.01f, 1.f);
        const FLinearColor C = FLinearColor::MakeFromHSV8(uint8(Hue * 255), 200, 255);
        // Material reads Custom Primitive Data index 0..2 (a "PerInstanceCustomData"/"CustomPrimitiveData" node).
        Meshes[I]->SetCustomPrimitiveDataVector3(0, FVector(C.R, C.G, C.B));
    }
}

// Sending data to the render thread explicitly.
void UMyDebugComponent::PushStats(const TArray<float>& Values)
{
    TArray<float> Copy = Values;                            // copy: game-thread array may change
    ENQUEUE_RENDER_COMMAND(UpdateMyStats)(
        [Proxy = MyProxy, Copy = MoveTemp(Copy)](FRHICommandListImmediate& RHICmdList)
        {
            if (Proxy) Proxy->SetStats_RenderThread(Copy);   // only touched on the render thread
        });
}
```

#### Walk through

- `SetCustomPrimitiveDataVector3` stores a few floats on the primitive that the material reads. Unlike creating a dynamic material instance per mesh, all meshes keep sharing one material, so draw commands stay cacheable and batched (and with instanced meshes, per-instance custom data does the same per instance).
- `ENQUEUE_RENDER_COMMAND` queues a lambda to run on the render thread, later. The data is **copied** in; capturing `this` or referencing game-thread arrays would race.
- Functions with a `_RenderThread` suffix signal by convention that they may only be called on the render thread; `_GameThread` likewise.

#### Pitfall

Creating a `UMaterialInstanceDynamic` per actor and changing a parameter every frame on thousands of actors. Each MID is a distinct material resource with its own uniform buffer, preventing draw command sharing and adding game-thread and render-thread work per change. Use custom primitive data, per-instance custom data, material parameter collections (for global values) or vertex animation instead.

#### Verify it

- `stat scenerendering` shows mesh draw call counts and visible primitive counts; `stat initviews` shows visibility cost.
- `r.RDG.Debug` settings and the **RenderDoc** plugin (or PIX) let you capture a frame and inspect RDG pass names and GPU work.
- `ProfileGPU` (Ctrl+Shift+Comma) shows per-pass GPU time; compare MIDs vs custom primitive data on 2,000 meshes.

#### Check your understanding

1. Why does the render thread use proxies instead of reading components directly?
2. Why can 2,000 dynamic material instances cost much more than 2,000 meshes using custom primitive data?
3. What three things does RDG manage that hand-written render code would otherwise get wrong?

#### Discussion question

Unreal caches mesh draw commands for static content and pays more for dynamic content, while some engines rebuild draw lists each frame from scratch. What kinds of games benefit from caching, and what kinds suffer?

#### Summary

Components are mirrored on the render thread by scene proxies; changes flow at sync points. The render thread culls, gathers cached mesh draw commands and builds an RDG graph of passes, which the RHI turns into API commands. Keep materials shared (custom primitive data, instancing), copy data into render commands, and profile game, render and GPU time separately.

<a id="lecture-12"></a>
### Lecture 12 — Nanite, Lumen and Virtual Shadow Maps

#### You will be able to

- Explain how Nanite represents and renders geometry with clusters and a visibility buffer.
- Explain what Lumen computes and its main data structures.
- Describe Virtual Shadow Maps and why they pair with Nanite.
- Identify content that is expensive under each system.

#### Why this matters

UE 5's flagship features changed how content is built and optimised. They're not free: they shift costs to new places (overdraw of masked materials, Lumen GPU time, shadow page invalidation). Tuning a UE 5 project means knowing where these systems spend time.

#### Key definitions

- **Cluster**: a group of about 128 triangles, the unit Nanite culls and streams.
- **Cluster DAG / hierarchy**: a precomputed hierarchy of simplified cluster groups that lets Nanite choose detail per region of a mesh without cracks.
- **Visibility buffer**: a screen buffer storing which triangle covers each pixel; materials are evaluated afterwards per pixel.
- **Software rasteriser**: Nanite's compute-shader rasteriser for tiny triangles, where hardware rasterisation is inefficient.
- **Lumen scene / surface cache**: a simplified representation of the scene (mesh cards capturing material properties) used to compute indirect lighting.
- **Virtual Shadow Map (VSM)**: a very large (16k × 16k) virtual shadow map per light, of which only pages needed for visible pixels are rendered and cached.

#### How it works

```text
 Nanite:  build: mesh → clusters → hierarchical simplified groups (DAG) → streamed pages on disk
          frame: GPU culls instances → picks cluster LOD so error < ~1 pixel → culls clusters (frustum, HZB)
                 → rasterise: small triangles in software (compute), large ones in hardware
                 → visibility buffer (depth + cluster/triangle ID) → material passes per material bin
 Lumen:   scene: surface cache (cards) + distance fields (software tracing) or BVH (hardware ray tracing)
          frame: screen traces first → fall back to scene traces → radiance cache / final gather → GI + reflections
 VSM:     only shadow pages touched by visible pixels are allocated/rendered; static pages are cached
          and reused until something moving invalidates them
```

- Nanite's cost scales roughly with **screen resolution and number of instances/clusters visible**, not source triangle count. Masked and pixel-depth-offset materials, and materials evaluated per pixel through many material bins, add cost; very many unique Nanite meshes increase memory and streaming.
- Nanite has supported more content over time (masked materials, foliage via Nanite foliage and assemblies, skeletal meshes in recent versions), but check your version's docs before assuming a feature works.
- **Lumen** traces against simplified representations, not the full-detail scene. Thin geometry, missing mesh cards or large emissive surfaces cause artefacts (light leaking, noise). Hardware ray tracing improves quality and handles more cases but costs more on many GPUs.
- **VSMs** give consistent shadow resolution near and far, caching static pages. Moving objects and animated foliage (World Position Offset) invalidate pages each frame, which can make shadows the most expensive pass.
- These systems lean on **TSR** (Temporal Super Resolution): render at lower internal resolution and upscale, making GPU cost scale with `r.ScreenPercentage`.

#### Unreal example

```text
; DefaultScalability.ini / device profile: a "Performance" tier for lower-end PCs
[GlobalIlluminationQuality@1]
r.Lumen.DiffuseIndirect.Allow=0        ; no Lumen GI on this tier (use screen space GI / baked)
r.DynamicGlobalIlluminationMethod=2    ; screen space GI fallback
[ReflectionQuality@1]
r.Lumen.Reflections.Allow=0
r.ReflectionMethod=2                   ; screen space reflections
[ShadowQuality@1]
r.Shadow.Virtual.Enable=1
r.Shadow.Virtual.ResolutionLodBiasDirectional=1.5   ; lower-resolution directional VSM pages
```

#### Walk through

- Scalability groups (`sg.GlobalIlluminationQuality` etc.) select these sections by level; device profiles choose defaults per platform, so the same project scales from high-end PC to lower tiers.
- Disabling Lumen on a tier needs a fallback method; values `2` here select screen-space methods (check the cvar's help text in your version, since enum values are version-specific).
- A positive VSM resolution LOD bias lowers shadow page resolution, cutting rendering and memory at some sharpness cost.
- Lowering internal resolution (`sg.ResolutionQuality`, or `r.ScreenPercentage` in a device profile) to around 67% reduces Nanite rasterisation, Lumen and post-processing cost almost proportionally to pixel count, with TSR reconstructing detail.

#### Pitfall

Turning on World Position Offset wind for all foliage in a Nanite + VSM scene. Every animated instance invalidates its shadow pages each frame and forces Nanite to evaluate the material's vertex logic, so shadows and the base pass become far more expensive. Limit WPO by distance (`World Position Offset Disable Distance`), use simpler motion far away, and check the VSM invalidation visualisation.

#### Verify it

- Use the **Nanite visualisation** view modes (Overview, Clusters, Overdraw, Evaluate WPO) and **Lumen** visualisations (Surface Cache, Card Placement).
- The Virtual Shadow Map visualisation modes (Show → Visualize → Virtual Shadow Map) show cached vs invalidated pages; `ProfileGPU` shows the shadow depth cost.
- `ProfileGPU` before and after changing screen percentage, Lumen settings and WPO on foliage.

#### Check your understanding

1. Why does Nanite's cost depend more on screen resolution than on triangle count?
2. Why can thin walls leak light under Lumen?
3. Why does animated foliage make Virtual Shadow Maps expensive?

#### Discussion question

Nanite and Lumen let small teams build very detailed worlds without baking lightmaps or authoring LODs, but they raise the minimum hardware. For a game targeting both current consoles and older PCs or handhelds, how would you structure content and settings so one project serves both?

#### Summary

Nanite renders streamed clusters at pixel-level detail into a visibility buffer, with cost tied to screen pixels and instances. Lumen computes GI and reflections by tracing simplified scene representations. Virtual Shadow Maps render and cache only needed shadow pages, but moving geometry invalidates them. All three lean on TSR, and scalability tiers and device profiles adapt them per platform.

<a id="lecture-13"></a>
### Lecture 13 — Mass and frame-time engineering

#### You will be able to

- Describe Mass's entities, fragments, archetypes and processors.
- Decide when Mass beats actors and how to mix the two.
- Build a frame budget and a measurement routine for a project.
- Apply significance and LOD techniques across systems.

#### Why this matters

Everything in this course ends up in one number: frame time. Senior Unreal engineers are expected to own performance across systems: set budgets, measure on target hardware, pick the right tool (from disabling a tick to moving a system into Mass), and stop regressions. Mass is the tool for the scale problems no amount of actor tuning solves.

#### Key definitions

- **Entity**: an ID with no behaviour, referencing a row of fragments.
- **Fragment**: a plain struct of data (`FMassVelocityFragment`); **tags** are empty fragments used as markers.
- **Archetype / chunk**: entities with the same fragment set stored together in fixed-size memory chunks.
- **Processor (`UMassProcessor`)**: code that queries entities by fragments and processes them in batches, possibly in parallel.
- **Mass LOD and representation**: switching an entity between full actor, simplified actor, instanced static mesh and nothing, by distance and budget.
- **Frame budget**: allocation of milliseconds per system (gameplay, animation, physics, rendering) for a target frame rate on a platform.

#### How it works

```text
 Archetype {Transform, Velocity, Agent}: chunk ─ [T T T T ...][V V V V ...][A A A A ...]
 Processor "Move":  query(Transform RW, Velocity RO) ─► ForEachEntityChunk ─► tight loop over arrays
 Representation:    near → spawn actor (full skeletal mesh, abilities); mid → ISM instance; far → none
```

- Fragments of the same type are **contiguous** per chunk, so processors stream through memory with good cache use and can be split across workers.
- Processors declare which fragments they read and write, and their execution order (groups such as Movement, then Representation), so Mass can schedule them.
- Mass is used for crowds and traffic in large worlds (City Sample), with **StateTree** for agent behaviour and **ZoneGraph** for lanes. Up close, entities can be represented by real actors so gameplay works normally.
- **Frame-time engineering** uses everything else in the course: budgets per system, Insights traces in packaged Test builds on target hardware, the significance manager to scale work by importance, animation budgets (`AnimationBudgetAllocator` plugin), tick and replication frequency reductions, Nanite/Lumen scalability and memory budgets. Automated performance captures (Gauntlet, CSV profiler) catch regressions.
- Use **percentiles** (95th/99th frame time), not average fps: players notice hitches.

#### Unreal example

```cpp
USTRUCT() struct FBoidVelocityFragment : public FMassFragment { GENERATED_BODY() FVector Value = FVector::ZeroVector; };

UCLASS()
class UBoidMoveProcessor : public UMassProcessor
{
    GENERATED_BODY()
public:
    UBoidMoveProcessor() : Query(*this)
    {
        ExecutionOrder.ExecuteInGroup = UE::Mass::ProcessorGroupNames::Movement;
        ProcessingPhase = EMassProcessingPhase::PrePhysics;
    }
protected:
    virtual void ConfigureQueries(const TSharedRef<FMassEntityManager>&) override
    {
        Query.AddRequirement<FTransformFragment>(EMassFragmentAccess::ReadWrite);
        Query.AddRequirement<FBoidVelocityFragment>(EMassFragmentAccess::ReadOnly);
    }
    virtual void Execute(FMassEntityManager& Manager, FMassExecutionContext& Context) override
    {
        const float Dt = Context.GetDeltaTimeSeconds();
        Query.ForEachEntityChunk(Context, [Dt](FMassExecutionContext& Ctx)
        {
            const TArrayView<FTransformFragment> Transforms = Ctx.GetMutableFragmentView<FTransformFragment>();
            const TConstArrayView<FBoidVelocityFragment> Velocities = Ctx.GetFragmentView<FBoidVelocityFragment>();
            for (int32 I = 0; I < Ctx.GetNumEntities(); ++I)
            {
                FTransform& T = Transforms[I].GetMutableTransform();
                T.AddToTranslation(Velocities[I].Value * Dt);
            }
        });
    }
private:
    FMassEntityQuery Query;
};
```

#### Walk through

- The fragment is plain data; there's no per-entity object, vtable or tick function.
- The constructor registers the query with the processor and places it in the Movement group in the pre-physics phase, so Mass schedules it relative to other processors.
- `ConfigureQueries` declares access: write to transforms, read velocities. Mass uses this to order processors and run non-conflicting ones in parallel.
- `ForEachEntityChunk` hands you array views over each chunk; the inner loop is a straight walk through contiguous memory. Mass APIs shift between engine versions (query registration and `ConfigureQueries` signatures have changed), so match your version's samples.

#### Pitfall

Optimising by intuition: converting enemies to Mass, rewriting Blueprints in C++, or lowering shadow quality before measuring. Without a trace on target hardware, you may spend weeks on something that wasn't the bottleneck, while the real cost (a synchronous load, GC hitch, or GPU-bound post-process) remains. Measure, classify (game, render, GPU, loading, memory), fix the largest, re-measure.

#### Verify it

- Run the City Sample crowd content and open the **Mass Debugger** to inspect archetypes, fragments and processor timings.
- Write a budget table for your target platform (e.g. 16.6 ms at 60 fps: game 6, render 5, GPU 14 with overlap) and compare an Insights capture against it.
- Use `csvprofile start`/`stop` in a packaged Test build on a fixed camera path and compare percentiles before and after a change.

#### Check your understanding

1. Why is iterating fragments in a Mass processor faster than ticking the same number of actors?
2. When should an entity be represented by a full actor?
3. Why are 99th-percentile frame times more useful than average fps?

#### Discussion question

A designer wants 2,000 zombies on screen in an open-world multiplayer game. Sketch an architecture across Mass, actors, animation, rendering and networking, and say where you'd expect the bottlenecks to be.

#### Summary

Mass stores entity data as fragments in archetype chunks and processes it with scheduled, parallel processors, switching representations by distance so gameplay still uses actors up close. Frame-time engineering ties the course together: budgets per system, traces on target hardware, significance-based scaling and automated regression tracking, judged by percentiles rather than averages.

## References

- [Unreal Engine documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine) and the engine source on GitHub (via an Epic Games account linked to GitHub)
- [Unreal Object Handling](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-object-handling-in-unreal-engine) and [Reflection System](https://dev.epicgames.com/documentation/en-us/unreal-engine/reflection-system-in-unreal-engine)
- [Networking and multiplayer](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-and-multiplayer-in-unreal-engine), [Iris](https://dev.epicgames.com/documentation/en-us/unreal-engine/iris-replication-system-in-unreal-engine) and [Character Movement networking](https://dev.epicgames.com/documentation/en-us/unreal-engine/understanding-networked-movement-in-the-character-movement-component-for-unreal-engine)
- [Nanite](https://dev.epicgames.com/documentation/en-us/unreal-engine/nanite-virtualized-geometry-in-unreal-engine), [Lumen technical details](https://dev.epicgames.com/documentation/en-us/unreal-engine/lumen-technical-details-in-unreal-engine) and [Virtual Shadow Maps](https://dev.epicgames.com/documentation/en-us/unreal-engine/virtual-shadow-maps-in-unreal-engine)
- Brian Karis, "Nanite: A Deep Dive" (SIGGRAPH 2021 Advances in Real-Time Rendering)
- *Game Engine Architecture* by Jason Gregory; *Multiplayer Game Programming* by Joshua Glazer and Sanjay Madhav
