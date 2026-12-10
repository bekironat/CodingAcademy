# Unreal Engine from Zero — An Introduction

A first course in making games with Unreal Engine, for programmers who know at least one language with classes (C++ experience helps but isn't required; the C++ in this course is explained as it appears). Twenty short lessons take you from installing the engine to a packaged, tested game, using both **Blueprints** and **C++**.

Targets **Unreal Engine 5.8**. APIs shown have been stable across the 5.x series unless a lesson says otherwise.

## How to use this guide

Each lesson is meant for one sitting of 20–40 minutes, with the editor and your IDE open:

| Part of a lesson | What to do with it |
|---|---|
| **Goal** | Read it first, so you know what you're looking for. |
| The explanation and its examples | Build the example in a scratch project. Type the code; don't paste. |
| **Try it** | Small exercises. Do them before you move on. |
| **Recap** | The lesson in five lines. Re-read it the next day. |

When something goes wrong, open the **Output Log** (Window › Output Log) and filter by `Error` and `Warning`. For C# or Swift programmers, C++ compile errors can be long: read the **first** error, which is usually the real one.

> [!TIP]
> Keep the **Cheat Sheet** track open beside the editor. It has the macros, types and APIs from every lesson on one page.

## Contents

- [Part I — Getting started](#part-i-getting-started)
  - [01. Installing Unreal and your first project](#lesson-01)
  - [02. The editor, levels and actors](#lesson-02)
  - [03. Blueprints: visual scripting](#lesson-03)
  - [04. Your first C++ class](#lesson-04)
- [Part II — The gameplay framework](#part-ii-the-gameplay-framework)
  - [05. UObjects, actors and components](#lesson-05)
  - [06. GameMode, pawns and controllers](#lesson-06)
  - [07. Enhanced Input and a playable character](#lesson-07)
  - [08. Collision, physics and traces](#lesson-08)
- [Part III — Building a game](#part-iii-building-a-game)
  - [09. Spawning, timers and object lifetime](#lesson-09)
  - [10. Delegates, interfaces and communication](#lesson-10)
  - [11. Data assets, data tables and structs](#lesson-11)
  - [12. User interface with UMG](#lesson-12)
- [Part IV — Game systems](#part-iv-game-systems)
  - [13. Animation Blueprints](#lesson-13)
  - [14. AI: navigation and behaviour trees](#lesson-14)
  - [15. Audio, Niagara and game feel](#lesson-15)
  - [16. Levels, travel and saving](#lesson-16)
- [Part V — Shipping](#part-v-shipping)
  - [17. Lighting and rendering: Lumen and Nanite](#lesson-17)
  - [18. Debugging and profiling](#lesson-18)
  - [19. Automated testing](#lesson-19)
  - [20. Packaging and a final project](#lesson-20)

## Part I — Getting started

<a id="lesson-01"></a>
### Lesson 01 — Installing Unreal and your first project

**Goal:** install Unreal Engine and a C++ toolchain, create a project, and understand its folders.

#### Installing

1. Install the **Epic Games Launcher**, sign in, open **Unreal Engine › Library** and install **5.8**. Under Options, include the **Editor symbols for debugging** (large, but needed to debug into engine code) and any target platforms.
2. Install a C++ toolchain:
   - **Windows**: Visual Studio 2022 with the "Game development with C++" workload (or JetBrains Rider).
   - **macOS**: Xcode (or Rider). Unreal on Mac supports Apple Silicon natively.
   - **Linux**: download the Linux build from Epic and use the bundled clang toolchain.
3. Optional: build the engine from source (GitHub access via your Epic account) when you need engine changes or dedicated servers.

Unreal's licence is free to use; royalties apply only to games earning above a revenue threshold (see Epic's current EULA).

#### Your first project

In the launcher, **Launch** 5.8 and choose **Games › Third Person**, with **C++** selected (not Blueprint), Starter Content on, and a name like `FirstSteps`. Unreal generates code, compiles it and opens the editor.

```text
FirstSteps/
├── FirstSteps.uproject     # project descriptor: engine version, modules, plugins (JSON)
├── Config/                 # DefaultEngine.ini, DefaultGame.ini, DefaultInput.ini...
├── Content/                # assets (.uasset, .umap): levels, Blueprints, meshes. Binary; use Git LFS or Perforce.
├── Source/
│   ├── FirstSteps.Target.cs          # build target (game)
│   ├── FirstStepsEditor.Target.cs    # build target (editor)
│   └── FirstSteps/
│       ├── FirstSteps.Build.cs       # module rules: dependencies on engine modules
│       ├── FirstSteps.h / .cpp       # module definition
│       └── FirstStepsCharacter.h / .cpp
├── Binaries/  Intermediate/  Saved/  DerivedDataCache/   # generated; never commit
└── FirstSteps.sln / .xcworkspace     # generated IDE project ("Generate Project Files")
```

#### How C++ builds in Unreal

Unreal doesn't use CMake. **UnrealBuildTool** (UBT) reads the C# `.Build.cs` and `.Target.cs` files, runs **UnrealHeaderTool** (UHT) to generate reflection code from your headers, and invokes the compiler. Your IDE solution is generated: right-click the `.uproject` › **Generate Visual Studio/Xcode project files** after adding source files outside the editor.

- **Live Coding** (Ctrl+Alt+F11 in the editor) recompiles changed C++ while the editor runs. Good for function bodies; after changing headers (new properties, new classes), close the editor and build from the IDE.
- Build configuration **Development Editor** is what you use daily.

#### Version control

Unreal assets are binary and can't be merged. Studios use **Perforce** or **Unreal Revision Control**, or Git with **Git LFS** and file locking. Ignore `Binaries`, `Intermediate`, `Saved`, `DerivedDataCache` and IDE files.

#### Try it

1. Install 5.8 and your IDE, and create the C++ Third Person project.
2. Open the solution, build the **Development Editor** configuration, and launch the editor from the IDE (F5 in Visual Studio) so you can debug.
3. Find `DefaultEngine.ini` and the `.Build.cs` file and read what they contain.

#### Recap

- The Epic Games Launcher installs engine versions; a C++ toolchain is required for C++ projects.
- `.uproject` describes the project; `Content` holds binary assets; `Source` holds modules.
- UnrealBuildTool and UnrealHeaderTool build C++ and generate reflection code.
- Use Live Coding for body changes, a full rebuild for header changes.
- Use Perforce or Git LFS with locking; never commit generated folders.

<a id="lesson-02"></a>
### Lesson 02 — The editor, levels and actors

**Goal:** navigate the editor and build a level from actors.

#### The main panels

| Panel | What it shows |
|---|---|
| **Viewport** | The level. Right-drag + WASD to fly, Alt-drag to orbit, F to focus the selection. |
| **Outliner** | Every actor in the level, in folders. |
| **Details** | The selected actor's components and properties. |
| **Content Browser** | The `Content` folder: assets you can drag into the level. |
| **Toolbar** | Play (Alt+P), Simulate, platform and build options. |

Transform tools: **W** move, **E** rotate, **R** scale, with grid snapping in the viewport toolbar. **End** drops the selection to the floor.

#### Levels and actors

A **level** (`.umap`) is a collection of **actors**: anything placed in the world. An actor has a transform and is built from **components**:

```text
BP_Door (Actor)
├── DefaultSceneRoot / StaticMeshComponent (Frame)   transform, root of the hierarchy
│   └── StaticMeshComponent (Door)                    relative transform to its parent
├── BoxComponent (Trigger)                            overlap volume
└── AudioComponent                                    sound
```

Unreal units are **centimetres**: a 1 m cube is 100 units. **Z is up**, X is forward, Y is right (a left-handed system).

Add actors from **Quickly add to project** (the cube-with-plus button) or by dragging assets (static meshes, Blueprints, lights) from the Content Browser.

#### World Partition

Open-world levels use **World Partition**, which divides the level into a grid of cells streamed in and out around the player, and stores **one file per actor** (One File Per Actor), so several people can edit the same level without conflicts. New open-world templates enable it; the Third Person template uses a smaller level.

#### Play in Editor

**Play** runs the game inside the editor (PIE). Press **F8** to eject from the player and inspect the live world, and **Shift+F1** to release the mouse. Like other engines, changes made while playing are lost on stop, except through **Keep Simulation Changes** (right-click an actor during Simulate).

#### Try it

1. Create a new **Basic** level and build a small arena from cubes, a floor and a directional light.
2. Drag the Third Person character Blueprint into the level, set it to **Auto Possess Player: Player 0** and play.
3. Measure a doorway: make it 100 units wide and 220 tall, and check the character fits.

#### Recap

- Levels contain actors; actors are made of components arranged in a hierarchy.
- Units are centimetres; Z is up.
- The Outliner lists actors, Details shows properties, the Content Browser shows assets.
- World Partition streams large worlds and stores one file per actor.
- Play in Editor runs the game; F8 ejects to inspect it.

<a id="lesson-03"></a>
### Lesson 03 — Blueprints: visual scripting

**Goal:** script an actor with Blueprint events, variables and functions, and know when to use Blueprints versus C++.

#### A Blueprint class

In the Content Browser, **Add › Blueprint Class › Actor**, name it `BP_Spinner`, and open it. The **Components** panel builds its parts; the **Event Graph** holds its logic.

- Add a **Static Mesh** component (a cube).
- Add a variable `DegreesPerSecond` (Float, default 90). Tick the **eye** icon (Instance Editable) so it shows in the level's Details panel.
- In the Event Graph, from **Event Tick**: `AddActorLocalRotation(Yaw = DegreesPerSecond × Delta Seconds)`.

Drag a few `BP_Spinner`s into the level with different speeds and play.

#### The basic nodes

| Node | Purpose |
|---|---|
| **Event BeginPlay** | runs once when the actor starts playing (like Start) |
| **Event Tick** | every frame, with Delta Seconds |
| **Event ActorBeginOverlap** / **OnComponentHit** | collision events |
| **Branch** | if/else on a boolean |
| **Sequence** | run several execution chains in order |
| **For Each Loop** | iterate an array |
| **Delay** / **Set Timer by Event** | wait, or run later and repeatedly |
| **Cast To X** | check an object's type and get it as X |
| **Print String** | debug message on screen and in the log |

White wires are **execution** flow; coloured wires carry **data** (red: bool, green: float, yellow: vector, blue: object references).

#### Functions, macros and events

- **Functions** have inputs and outputs, can be pure (no execution pins, like getters) and can be called from C++ if declared there.
- **Custom events** can be called from elsewhere, bound to delegates, and can contain latent nodes like **Delay** (functions can't).
- **Macros** inline a node graph; useful for repeated patterns, but can't be called from outside.

#### Blueprints or C++?

| Blueprints | C++ |
|---|---|
| fast iteration, no compile step, accessible to designers | performance-critical code, complex algorithms, systems |
| gameplay glue, level scripting, tuning, prototyping | engine extensions, networking details, large codebases |
| binary assets: hard to diff and merge | text: reviewable and mergeable |

Most studios combine them: **C++ base classes** define systems, properties and functions exposed with `UPROPERTY`/`UFUNCTION`, and **Blueprint subclasses** configure them, wire up assets and add small bits of logic. You'll learn that pattern in the next lesson.

#### Try it

1. Build `BP_Spinner` with an instance-editable speed and a boolean that reverses the direction.
2. Make `BP_Door`: a door mesh and a Box Collision; on overlap with the player, rotate the door open over one second with a **Timeline** node.
3. Use **Set Timer by Event** to make a light blink every 0.5 seconds.

#### Recap

- Blueprint classes have components, variables, functions and event graphs.
- Execution wires sequence nodes; data wires carry values.
- BeginPlay and Tick are the basic lifecycle events; overlap and hit events come from collision.
- Use Blueprints for gameplay glue and tuning, C++ for systems and performance; combine them through C++ base classes.

<a id="lesson-04"></a>
### Lesson 04 — Your first C++ class

**Goal:** create an actor class in C++, expose properties and functions to the editor and Blueprints, and understand the reflection macros.

#### Creating the class

**Tools › New C++ Class › Actor**, name it `Spinner`. Unreal creates `Spinner.h` and `Spinner.cpp` in your module:

```cpp
// Spinner.h
#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Spinner.generated.h"          // must be the last include

UCLASS()
class FIRSTSTEPS_API ASpinner : public AActor
{
    GENERATED_BODY()

public:
    ASpinner();

    virtual void Tick(float DeltaSeconds) override;

    UFUNCTION(BlueprintCallable, Category = "Spinner")
    void Reverse();

protected:
    virtual void BeginPlay() override;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Components")
    TObjectPtr<UStaticMeshComponent> Mesh;

    UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Spinner", meta = (ClampMin = "0"))
    float DegreesPerSecond = 90.f;
};
```

```cpp
// Spinner.cpp
#include "Spinner.h"
#include "Components/StaticMeshComponent.h"

ASpinner::ASpinner()
{
    PrimaryActorTick.bCanEverTick = true;

    Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
    RootComponent = Mesh;
}

void ASpinner::BeginPlay()
{
    Super::BeginPlay();                                   // always call the parent
    UE_LOG(LogTemp, Log, TEXT("%s started spinning at %.1f deg/s"), *GetName(), DegreesPerSecond);
}

void ASpinner::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    AddActorLocalRotation(FRotator(0.f, DegreesPerSecond * DeltaSeconds, 0.f));
}

void ASpinner::Reverse()
{
    DegreesPerSecond = -DegreesPerSecond;
}
```

Compile (Live Coding or the IDE). Then create a **Blueprint subclass** of `ASpinner` (right-click the C++ class in the Content Browser › Create Blueprint class), assign a mesh in its Mesh component, and place it.

#### The reflection macros

Unreal adds reflection to C++ with macros that UnrealHeaderTool reads to generate code (into `Spinner.generated.h`):

| Macro | Meaning |
|---|---|
| `UCLASS()` | a reflected class: can be created by the engine, garbage collected, subclassed in Blueprints |
| `GENERATED_BODY()` | inserts the generated code into the class |
| `UPROPERTY(...)` | a reflected field: visible to the editor, Blueprints, serialization, replication **and the garbage collector** |
| `UFUNCTION(...)` | a reflected function: callable from Blueprints, as an RPC, from console commands, bindable to delegates |
| `USTRUCT()` / `UENUM()` | reflected structs and enums |

Common specifiers:

| Specifier | Effect |
|---|---|
| `EditAnywhere` / `EditDefaultsOnly` / `EditInstanceOnly` | editable in the Details panel on defaults and/or placed instances |
| `VisibleAnywhere` | shown but read-only (typical for component pointers) |
| `BlueprintReadOnly` / `BlueprintReadWrite` | accessible from Blueprint graphs |
| `BlueprintCallable` / `BlueprintPure` | function callable from Blueprints (pure: no exec pins) |
| `BlueprintImplementableEvent` | declared in C++, implemented in Blueprint |
| `BlueprintNativeEvent` | C++ default implementation (`Name_Implementation`) that Blueprints can override |
| `Category = "X"` | grouping in the editor |

#### Naming conventions

Unreal prefixes class names by kind, and UHT enforces it: `A` for actors (`ASpinner`), `U` for other UObjects and components (`UStaticMeshComponent`), `F` for plain structs (`FVector`, `FHitResult`), `E` for enums, `I` for interfaces, `T` for templates (`TArray`). `b` prefixes booleans (`bIsDead`). Use `TEXT("...")` for string literals so they're the engine's wide character type.

#### Try it

1. Create `ASpinner`, add a `UPROPERTY` `FVector Axis` and rotate around it with `FQuat(Axis.GetSafeNormal(), Angle)`.
2. Make a Blueprint subclass, call `Reverse` from its Event Graph every 2 seconds with a timer.
3. Add a `BlueprintImplementableEvent` `OnFullTurn()` and call it from C++ every time the actor completes 360 degrees; implement it in the Blueprint to print a message.

#### Recap

- C++ gameplay classes use `UCLASS`, `GENERATED_BODY`, `UPROPERTY` and `UFUNCTION` so the engine can reflect them.
- Components are created in the constructor with `CreateDefaultSubobject`.
- Always call `Super::` in overridden lifecycle functions.
- Expose properties and functions to Blueprints and the editor with specifiers; subclass in Blueprints to configure.
- Class prefixes (`A`, `U`, `F`, `E`, `I`, `T`) are required conventions.

## Part II — The gameplay framework

<a id="lesson-05"></a>
### Lesson 05 — UObjects, actors and components

**Goal:** understand the UObject system, the actor lifecycle and how to build actors from components.

#### UObject

Almost everything in Unreal derives from **UObject**, which provides reflection, serialization, garbage collection, the editor's property system and Blueprint support. UObjects are created by the engine, never with plain `new`:

```cpp
UMyData* Data = NewObject<UMyData>(this);                 // a UObject owned (outer) by this
AActor* Spawned = GetWorld()->SpawnActor<AMyActor>(Class, Location, Rotation);   // actors: spawn
UStaticMeshComponent* Comp = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));   // in constructors only
```

**Garbage collection.** UObjects are freed by Unreal's GC when nothing references them **through `UPROPERTY` (or other GC-visible) pointers**. A raw pointer member that isn't a `UPROPERTY` doesn't keep an object alive and becomes dangling after GC. Rule: every UObject pointer member is a `UPROPERTY` (`TObjectPtr<T>`), or a `TWeakObjectPtr<T>` if it shouldn't keep the object alive.

```cpp
UPROPERTY() TObjectPtr<UInventory> Inventory;      // strong: keeps it alive
TWeakObjectPtr<AActor> LastTarget;                  // weak: becomes invalid when destroyed
if (LastTarget.IsValid()) { LastTarget->GetActorLocation(); }
if (IsValid(SomeActor)) { /* not null and not pending kill */ }
```

#### The actor lifecycle

| Event | When |
|---|---|
| Constructor | when the class default object (CDO) is created and for every instance; only set defaults and create components here |
| `PostInitializeComponents` | after components are initialised |
| `BeginPlay` | when gameplay starts for this actor (spawn or level start) |
| `Tick(DeltaSeconds)` | every frame if ticking is enabled |
| `EndPlay(EEndPlayReason)` | when destroyed, level unloaded, or game ends |
| `Destroyed` | when `Destroy()` is called |

The **Class Default Object (CDO)** is a template instance of every class, created at startup by running the constructor. That's why constructors must not access the world or other actors: there may be no world yet.

#### Components

| Component | Purpose |
|---|---|
| `USceneComponent` | has a transform, can have children; the root of most actors |
| `UStaticMeshComponent` / `USkeletalMeshComponent` | render a mesh (skeletal: animated) |
| `UBoxComponent`, `USphereComponent`, `UCapsuleComponent` | collision shapes |
| `UCameraComponent`, `USpringArmComponent` | cameras and camera booms |
| `UActorComponent` | logic without a transform (health, inventory) |

Your own reusable behaviour often belongs in a **UActorComponent** that any actor can use:

```cpp
UCLASS(ClassGroup = (Custom), meta = (BlueprintSpawnableComponent))
class FIRSTSTEPS_API UHealthComponent : public UActorComponent
{
    GENERATED_BODY()
public:
    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Health")
    float MaxHealth = 100.f;

    UFUNCTION(BlueprintCallable, Category = "Health")
    void ApplyDamage(float Amount);

    UFUNCTION(BlueprintPure, Category = "Health")
    float GetHealth() const { return Health; }

protected:
    virtual void BeginPlay() override { Super::BeginPlay(); Health = MaxHealth; }

private:
    UPROPERTY(VisibleInstanceOnly, Category = "Health")
    float Health = 0.f;
};

void UHealthComponent::ApplyDamage(float Amount)
{
    Health = FMath::Clamp(Health - Amount, 0.f, MaxHealth);
    if (Health <= 0.f) { GetOwner()->Destroy(); }
}
```

Find components on an actor with `FindComponentByClass<UHealthComponent>()` or `GetComponentByClass`.

#### Ticking costs

Every ticking actor and component costs time every frame. Disable ticking where it isn't needed (`PrimaryActorTick.bCanEverTick = false`), use timers and events instead, and set tick intervals (`SetActorTickInterval(0.2f)`) for things that don't need every frame.

#### Try it

1. Write `UHealthComponent` and add it to the character and to a target dummy; damage the dummy from a Blueprint.
2. Store a raw `AActor*` (no `UPROPERTY`) to an actor that gets destroyed, then use `TWeakObjectPtr` and `IsValid` correctly instead.
3. Log every lifecycle event of an actor and watch the order when you place it, play, and destroy it.

#### Recap

- UObjects get reflection, serialization and GC; create them with `NewObject`, `SpawnActor` or `CreateDefaultSubobject`.
- Only `UPROPERTY` pointers keep UObjects alive; use `TWeakObjectPtr` for non-owning references and `IsValid` to check.
- Constructors set defaults and create components; gameplay starts in `BeginPlay`.
- Put reusable behaviour in `UActorComponent`s; avoid unnecessary ticking.

<a id="lesson-06"></a>
### Lesson 06 — GameMode, pawns and controllers

**Goal:** understand the gameplay framework classes and which one owns which responsibility.

#### The framework

```mermaid
flowchart TD
    GI[GameInstance<br/>lives for the whole app] --> W[World / Level]
    W --> GM[GameMode<br/>rules: server only]
    W --> GS[GameState<br/>shared match state, replicated]
    GM -.spawns.-> PC[PlayerController<br/>a player's will: input, UI, camera]
    PC -->|possesses| P[Pawn / Character<br/>the body in the world]
    PC --> PS[PlayerState<br/>per-player data, replicated: score, name]
    PC --> HUD[HUD / widgets]
    AI[AIController] -->|possesses| E[Enemy Pawn]
```

| Class | Responsibility | Exists on |
|---|---|---|
| `UGameInstance` | data and systems that survive level changes | each machine |
| `AGameModeBase` / `AGameMode` | game rules: spawning players, scoring rules, win conditions | server only |
| `AGameStateBase` | state everyone needs: match time, team scores | server + all clients |
| `APlayerController` | a player's input, camera, UI; the player's "mind" | server + owning client |
| `APlayerState` | per-player public data: score, name, team | server + all clients |
| `APawn` / `ACharacter` | the controllable body; `ACharacter` adds a capsule, skeletal mesh and `UCharacterMovementComponent` | server + all clients |
| `AHUD` | legacy HUD drawing; usually just creates UMG widgets | owning client |

**Possession**: a controller possesses a pawn. When the player's character dies, you can destroy the pawn and spawn a new one, while the PlayerController (and its score in PlayerState) stays.

#### Setting the classes

In **Project Settings › Maps & Modes**, or per level in **World Settings › GameMode Override**, choose the GameMode; the GameMode lists the default pawn, controller, HUD, GameState and PlayerState classes.

```cpp
AFirstStepsGameMode::AFirstStepsGameMode()
{
    static ConstructorHelpers::FClassFinder<APawn> PawnBP(TEXT("/Game/Characters/BP_Hero"));
    if (PawnBP.Class) { DefaultPawnClass = PawnBP.Class; }
    PlayerControllerClass = AHeroController::StaticClass();
}
```

Hard-coded asset paths are fragile; it's usually better to make a Blueprint subclass of your GameMode and set classes there.

#### Where does this code go?

| Feature | Class |
|---|---|
| "When all enemies are dead, the level is won" | GameMode |
| Remaining time shown to every player | GameState |
| Open the pause menu on Escape | PlayerController |
| Jump, move, take damage | Character (or its components) |
| Kills and deaths per player | PlayerState |
| Audio settings, save-game handling | GameInstance or a subsystem |

#### Subsystems

**Subsystems** are engine-managed singletons with a defined lifetime, a cleaner alternative to stuffing everything into the GameInstance:

```cpp
UCLASS()
class UQuestSubsystem : public UGameInstanceSubsystem      // also UWorldSubsystem, ULocalPlayerSubsystem, UEngineSubsystem
{
    GENERATED_BODY()
public:
    virtual void Initialize(FSubsystemCollectionBase& Collection) override;
    void CompleteQuest(FName QuestId);
};

// Anywhere with a world context:
GetGameInstance()->GetSubsystem<UQuestSubsystem>()->CompleteQuest(TEXT("FindTheKey"));
```

#### Try it

1. Create C++ GameMode, PlayerController and PlayerState classes, Blueprint subclasses of each, and set them in Maps & Modes.
2. Add a `Score` to your PlayerState and increase it when the player collects something.
3. When the pawn dies, have the GameMode destroy it and call `RestartPlayer(Controller)` after 3 seconds.

#### Recap

- GameMode holds rules (server only); GameState and PlayerState hold replicated shared state.
- PlayerController is the player's will; it possesses a Pawn or Character, its body.
- GameInstance survives level changes; subsystems provide scoped singletons.
- Put each feature in the class whose lifetime and visibility match it.

<a id="lesson-07"></a>
### Lesson 07 — Enhanced Input and a playable character

**Goal:** bind input with the Enhanced Input system and drive a character with the Character Movement Component.

#### Enhanced Input

Enhanced Input (the default system in UE5) maps devices to **Input Actions** through **Input Mapping Contexts**:

- **Input Action** asset (`IA_Move`, value type Axis2D; `IA_Jump`, Digital/bool).
- **Input Mapping Context** asset (`IMC_Default`): `IA_Move` ← W/A/S/D (with Swizzle and Negate modifiers) and the gamepad left stick; `IA_Jump` ← Space and gamepad face button bottom.
- **Modifiers** transform values (dead zone, negate, swizzle axes, scale); **Triggers** decide when an action fires (pressed, released, hold, tap, chorded).

Contexts are added to the local player with a priority, so you can layer them (a vehicle context over the on-foot one).

#### A character in C++

```cpp
// HeroCharacter.h
UCLASS()
class AHeroCharacter : public ACharacter
{
    GENERATED_BODY()
public:
    AHeroCharacter();
protected:
    virtual void BeginPlay() override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

    UPROPERTY(EditDefaultsOnly, Category = "Input") TObjectPtr<UInputMappingContext> DefaultContext;
    UPROPERTY(EditDefaultsOnly, Category = "Input") TObjectPtr<UInputAction> MoveAction;
    UPROPERTY(EditDefaultsOnly, Category = "Input") TObjectPtr<UInputAction> LookAction;
    UPROPERTY(EditDefaultsOnly, Category = "Input") TObjectPtr<UInputAction> JumpAction;

    UPROPERTY(VisibleAnywhere) TObjectPtr<USpringArmComponent> CameraBoom;
    UPROPERTY(VisibleAnywhere) TObjectPtr<UCameraComponent> FollowCamera;

private:
    void Move(const FInputActionValue& Value);
    void Look(const FInputActionValue& Value);
};
```

```cpp
// HeroCharacter.cpp
#include "HeroCharacter.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "Camera/CameraComponent.h"

AHeroCharacter::AHeroCharacter()
{
    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->TargetArmLength = 400.f;
    CameraBoom->bUsePawnControlRotation = true;          // the boom follows the controller's rotation

    FollowCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));
    FollowCamera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);

    bUseControllerRotationYaw = false;
    GetCharacterMovement()->bOrientRotationToMovement = true;   // face where we move
    GetCharacterMovement()->MaxWalkSpeed = 500.f;
    GetCharacterMovement()->JumpZVelocity = 600.f;
}

void AHeroCharacter::BeginPlay()
{
    Super::BeginPlay();
    if (const APlayerController* PC = Cast<APlayerController>(GetController()))
        if (auto* Subsystem = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
            Subsystem->AddMappingContext(DefaultContext, 0);
}

void AHeroCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    auto* Input = CastChecked<UEnhancedInputComponent>(PlayerInputComponent);
    Input->BindAction(MoveAction, ETriggerEvent::Triggered, this, &AHeroCharacter::Move);
    Input->BindAction(LookAction, ETriggerEvent::Triggered, this, &AHeroCharacter::Look);
    Input->BindAction(JumpAction, ETriggerEvent::Started, this, &ACharacter::Jump);
    Input->BindAction(JumpAction, ETriggerEvent::Completed, this, &ACharacter::StopJumping);
}

void AHeroCharacter::Move(const FInputActionValue& Value)
{
    const FVector2D Axis = Value.Get<FVector2D>();
    const FRotator YawOnly(0.f, GetControlRotation().Yaw, 0.f);
    AddMovementInput(FRotationMatrix(YawOnly).GetUnitAxis(EAxis::X), Axis.Y);   // camera-relative forward
    AddMovementInput(FRotationMatrix(YawOnly).GetUnitAxis(EAxis::Y), Axis.X);   // camera-relative right
}

void AHeroCharacter::Look(const FInputActionValue& Value)
{
    const FVector2D Axis = Value.Get<FVector2D>();
    AddControllerYawInput(Axis.X);
    AddControllerPitchInput(Axis.Y);
}
```

Add `"EnhancedInput"` to `PublicDependencyModuleNames` in your `.Build.cs`. Assign the input assets in a Blueprint subclass of `AHeroCharacter`.

#### The Character Movement Component

`UCharacterMovementComponent` implements walking, falling, swimming, flying and crouching, with step-up, slopes, ground friction, air control and network prediction built in. You tune it rather than rewrite it: `MaxWalkSpeed`, `GroundFriction`, `BrakingDecelerationWalking`, `AirControl`, `JumpZVelocity`, `GravityScale`, `MaxStepHeight`, `WalkableFloorAngle`. Its client-side prediction is the reason most multiplayer Unreal games use it. (Unreal 5 also offers the experimental **Mover** plugin as a more modular successor.)

#### Try it

1. Recreate the Third Person character's movement in your own C++ class with Enhanced Input.
2. Add a Sprint action (hold Left Shift) that raises `MaxWalkSpeed` while held, using `Started` and `Completed` events.
3. Add a second mapping context for a "menu" mode and swap contexts when a menu opens.

#### Recap

- Enhanced Input maps devices to Input Actions through Mapping Contexts, with modifiers and triggers.
- Add the mapping context through the local player's subsystem; bind actions in `SetupPlayerInputComponent`.
- `AddMovementInput` and controller yaw/pitch drive a Character; camera-relative directions come from the control rotation.
- Tune `UCharacterMovementComponent` instead of writing movement from scratch.

<a id="lesson-08"></a>
### Lesson 08 — Collision, physics and traces

**Goal:** configure collision responses, react to hits and overlaps, simulate physics and query the world with traces.

#### Collision channels and responses

Every primitive component has a **collision profile**: whether collision is enabled (query, physics or both), its **object type** (WorldStatic, WorldDynamic, Pawn, PhysicsBody, Vehicle, custom), and a **response** to every channel: **Block**, **Overlap** or **Ignore**. Two components block each other only if both respond Block to the other's type; they overlap if at least one says Overlap and neither Ignores.

Define custom object types and trace channels (such as `Projectile` or `Interactable`) in **Project Settings › Collision**.

#### Hit and overlap events

```cpp
// In the constructor of a pickup actor:
Trigger = CreateDefaultSubobject<USphereComponent>(TEXT("Trigger"));
Trigger->SetSphereRadius(60.f);
Trigger->SetCollisionProfileName(TEXT("OverlapAllDynamic"));
RootComponent = Trigger;

// In BeginPlay (dynamic delegates bind UFUNCTIONs):
Trigger->OnComponentBeginOverlap.AddDynamic(this, &APickup::OnOverlap);

UFUNCTION()
void OnOverlap(UPrimitiveComponent* OverlappedComp, AActor* OtherActor, UPrimitiveComponent* OtherComp,
               int32 OtherBodyIndex, bool bFromSweep, const FHitResult& SweepResult)
{
    if (AHeroCharacter* Hero = Cast<AHeroCharacter>(OtherActor))
    {
        Hero->AddCoins(Value);
        Destroy();
    }
}
```

Overlap events need **Generate Overlap Events** enabled on both components. Hit events (`OnComponentHit`) need **Simulation Generates Hit Events** for physics bodies, or come from sweeps when moving with `SetActorLocation(..., bSweep = true)`.

#### Physics

Unreal uses **Chaos** physics. Enable **Simulate Physics** on a primitive component to make it a rigid body:

```cpp
Mesh->SetSimulatePhysics(true);
Mesh->AddImpulse(FVector(0, 0, 50000.f));                 // instant (mass-dependent unless bVelChange)
Mesh->AddForce(FVector(1000.f, 0, 0));                    // continuous, call every tick
Mesh->AddRadialImpulse(Center, 500.f, 2000.f, RIF_Linear, true);
Mesh->SetPhysicsLinearVelocity(FVector::ZeroVector);
```

Physics materials set friction and restitution; constraints (Physics Constraint component) build hinges and ropes; Chaos Destruction fractures geometry collections.

#### Line and shape traces

A **trace** (raycast) finds what's along a line or sweep: weapons, interaction, ground checks.

```cpp
FHitResult Hit;
const FVector Start = Camera->GetComponentLocation();
const FVector End = Start + Camera->GetForwardVector() * 5000.f;
FCollisionQueryParams Params(SCENE_QUERY_STAT(WeaponTrace), /*bTraceComplex*/ false, this);   // ignore self

if (GetWorld()->LineTraceSingleByChannel(Hit, Start, End, ECC_Visibility, Params))
{
    DrawDebugLine(GetWorld(), Start, Hit.ImpactPoint, FColor::Red, false, 1.f);
    UGameplayStatics::ApplyDamage(Hit.GetActor(), 25.f, GetController(), this, nullptr);
}

TArray<FOverlapResult> Overlaps;
GetWorld()->OverlapMultiByObjectType(Overlaps, GetActorLocation(), FQuat::Identity,
    FCollisionObjectQueryParams(ECC_Pawn), FCollisionShape::MakeSphere(500.f));
```

`ApplyDamage` calls the target's `TakeDamage`, which actors override (or handle through `OnTakeAnyDamage`). Larger projects use the **Gameplay Ability System** for damage and effects (deep dive).

#### Try it

1. Make a coin pickup with an overlap sphere that adds to the player's score and destroys itself.
2. Add a hitscan weapon: on Fire, line trace from the camera and apply damage to what's hit; draw debug lines.
3. Make a crate that simulates physics and is knocked over by `AddImpulse` when shot.

#### Recap

- Collision profiles set object type and Block/Overlap/Ignore responses per channel.
- Bind `OnComponentBeginOverlap` and `OnComponentHit` with `AddDynamic` to `UFUNCTION`s.
- Chaos simulates rigid bodies; push them with impulses and forces.
- Traces (`LineTraceSingleByChannel`, sweeps, overlaps) query the world; ignore yourself with query params.

## Part III — Building a game

<a id="lesson-09"></a>
### Lesson 09 — Spawning, timers and object lifetime

**Goal:** spawn and destroy actors, schedule work with timers, and avoid lifetime bugs.

#### Spawning actors

```cpp
UPROPERTY(EditDefaultsOnly, Category = "Spawning")
TSubclassOf<AEnemy> EnemyClass;                   // pick a class (or Blueprint subclass) in the editor

void ASpawner::SpawnEnemy()
{
    FActorSpawnParameters Params;
    Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn;
    Params.Owner = this;

    AEnemy* Enemy = GetWorld()->SpawnActor<AEnemy>(EnemyClass, GetActorLocation(), GetActorRotation(), Params);
    if (Enemy) { Enemy->OnDied.AddDynamic(this, &ASpawner::HandleEnemyDied); }
}
```

`TSubclassOf<T>` holds a class reference restricted to `T` and its subclasses, so designers can choose Blueprint variants. For setup before `BeginPlay` runs, use **deferred spawning**: `SpawnActorDeferred`, set properties, then `FinishSpawning(Transform)`.

`Destroy()` marks an actor for destruction; it's removed from the world and later garbage collected. `SetLifeSpan(5.f)` destroys it after a delay.

#### Timers

Unreal's timer manager runs callbacks after a delay, optionally repeating, without ticking:

```cpp
FTimerHandle SpawnTimer;

void ASpawner::BeginPlay()
{
    Super::BeginPlay();
    GetWorldTimerManager().SetTimer(SpawnTimer, this, &ASpawner::SpawnEnemy, /*Rate*/ 2.f, /*bLoop*/ true, /*FirstDelay*/ 1.f);
}

void ASpawner::StopSpawning() { GetWorldTimerManager().ClearTimer(SpawnTimer); }

// With a lambda (use a weak pointer if the lambda outlives the object):
GetWorldTimerManager().SetTimer(Handle, FTimerDelegate::CreateWeakLambda(this, [this]() { Explode(); }), 3.f, false);

// Next tick:
GetWorldTimerManager().SetTimerForNextTick(this, &AThing::DeferredSetup);
```

Timers are cleared automatically when their owning object is destroyed (for member function timers bound to a UObject), and they're paused with the game.

#### Lifetime pitfalls

| Bug | Fix |
|---|---|
| Raw pointer to an actor that got destroyed | `TWeakObjectPtr` + `IsValid`, or clear the pointer in a destruction callback |
| UObject collected while you still use it | store it in a `UPROPERTY` |
| Lambdas capturing `this` running after destruction | `CreateWeakLambda`, or `TWeakObjectPtr` captured by value and checked |
| Accessing the world in a constructor | move it to `BeginPlay` |
| Actor destroyed during iteration | collect, then destroy after the loop |

#### Object pooling

Spawning is expensive compared with reusing: for bullets and effects, keep a pool of hidden actors (`SetActorHiddenInGame(true)`, disable collision and ticking) and reactivate them. Niagara particle systems and many engine systems pool internally.

#### Try it

1. Make a spawner that spawns an enemy every 2 seconds up to a maximum, and decrements its count when one dies.
2. Make a grenade that explodes 3 seconds after being spawned, using a timer and a radial impulse.
3. Reproduce a dangling raw pointer crash (in a test project), then fix it with `TWeakObjectPtr`.

#### Recap

- `SpawnActor` with a `TSubclassOf<T>` property lets designers pick classes; deferred spawning configures before `BeginPlay`.
- `Destroy` and `SetLifeSpan` remove actors; GC frees them later.
- The timer manager replaces ticking for delayed and repeating work.
- Guard lifetimes with `UPROPERTY`, `TWeakObjectPtr`, `IsValid` and weak lambdas.

<a id="lesson-10"></a>
### Lesson 10 — Delegates, interfaces and communication

**Goal:** let actors communicate through delegates, interfaces and casting, choosing the right tool for each case.

#### Casting

```cpp
if (AHeroCharacter* Hero = Cast<AHeroCharacter>(OtherActor)) { Hero->Heal(10.f); }
```

`Cast<T>` checks the type using reflection and returns null if it doesn't match. It's fine for a few known types, but casting to a Blueprint class from many places creates hard references that load that Blueprint (and everything it references) into memory, and couples classes tightly.

#### Interfaces

An interface lets unrelated actors respond to the same message:

```cpp
UINTERFACE(MinimalAPI, Blueprintable)
class UInteractable : public UInterface { GENERATED_BODY() };

class IInteractable
{
    GENERATED_BODY()
public:
    UFUNCTION(BlueprintNativeEvent, BlueprintCallable, Category = "Interaction")
    void Interact(AActor* Instigator);

    UFUNCTION(BlueprintNativeEvent, BlueprintCallable, Category = "Interaction")
    FText GetPrompt() const;
};

// A door implements it:
UCLASS()
class ADoor : public AActor, public IInteractable
{
    GENERATED_BODY()
    virtual void Interact_Implementation(AActor* Instigator) override { Open(); }
    virtual FText GetPrompt_Implementation() const override { return NSLOCTEXT("Door", "Open", "Open door"); }
};

// The player calls it on whatever it's looking at:
if (Hit.GetActor() && Hit.GetActor()->Implements<UInteractable>())
{
    IInteractable::Execute_Interact(Hit.GetActor(), this);    // works for C++ and Blueprint implementations
}
```

Blueprint classes can implement the same interface in Class Settings. Note the two classes (`UInteractable` for reflection, `IInteractable` for the methods) and the `Execute_` call form for Blueprint-implementable interface functions.

#### Delegates

Delegates are type-safe callbacks; **multicast** delegates call several listeners; **dynamic** delegates are reflected, so Blueprints can bind to them and they can be serialized.

```cpp
// Declaration (outside the class):
DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FOnHealthChanged, float, NewHealth, float, MaxHealth);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnDied);

// In UHealthComponent:
UPROPERTY(BlueprintAssignable, Category = "Health") FOnHealthChanged OnHealthChanged;
UPROPERTY(BlueprintAssignable, Category = "Health") FOnDied OnDied;

void UHealthComponent::ApplyDamage(float Amount)
{
    Health = FMath::Max(0.f, Health - Amount);
    OnHealthChanged.Broadcast(Health, MaxHealth);
    if (Health == 0.f) { OnDied.Broadcast(); }
}

// A listener (UFUNCTION required for dynamic delegates):
HealthComp->OnHealthChanged.AddDynamic(this, &UHealthBar::HandleHealthChanged);
```

| Delegate kind | Binds to | Speed | Blueprint |
|---|---|---|---|
| `DECLARE_DELEGATE` (single) | functions, lambdas, UObject methods | fast | no |
| `DECLARE_MULTICAST_DELEGATE` | many of the above | fast | no |
| `DECLARE_DYNAMIC_MULTICAST_DELEGATE` | `UFUNCTION`s only, by name | slower | yes (`BlueprintAssignable`) |

Remove bindings when listeners go away (`RemoveDynamic`, `RemoveAll(this)`); dynamic delegates skip destroyed UObjects safely, but non-dynamic ones bound with raw pointers don't.

#### Choosing

- **Direct reference / cast**: a known, closely related actor (a weapon and its owner).
- **Interface**: "anything that can be interacted with / damaged / saved".
- **Delegate**: "tell whoever cares that something happened" (health changed, door opened).
- **Subsystem or GameState**: global state and events (quest completed).
- The **Gameplay Message Router** (in Lyra) and **Gameplay Tags** decouple further in big projects.

#### Try it

1. Implement `IInteractable` on a door (C++) and a lever (Blueprint), and interact with both from the player with one trace.
2. Give `UHealthComponent` `OnHealthChanged` and `OnDied` delegates; bind a health bar and a death sound.
3. Replace a cast to `BP_Enemy` in some Blueprint with an interface call and compare the Reference Viewer before and after.

#### Recap

- `Cast<T>` checks types but couples classes and creates hard references.
- Interfaces (`UINTERFACE` + `I` class) let unrelated classes respond to the same calls; use `Execute_` for Blueprint-implementable functions.
- Multicast delegates broadcast events; dynamic delegates work with Blueprints.
- Unbind listeners when they're destroyed.

<a id="lesson-11"></a>
### Lesson 11 — Data assets, data tables and structs

**Goal:** separate game data from code with USTRUCTs, Data Assets and Data Tables, and reference assets softly.

#### USTRUCTs

```cpp
USTRUCT(BlueprintType)
struct FWeaponStats
{
    GENERATED_BODY()

    UPROPERTY(EditAnywhere, BlueprintReadOnly) float Damage = 10.f;
    UPROPERTY(EditAnywhere, BlueprintReadOnly) float FireRate = 5.f;     // shots per second
    UPROPERTY(EditAnywhere, BlueprintReadOnly) int32 MagazineSize = 30;
};
```

Structs are value types (copied), used for bundles of data, function parameters and table rows. Only `UPROPERTY` members are serialized and visible.

#### Data Assets

A **Primary Data Asset** is a UObject asset holding configuration, like a ScriptableObject in Unity:

```cpp
UCLASS(BlueprintType)
class UWeaponData : public UPrimaryDataAsset
{
    GENERATED_BODY()
public:
    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly) FText DisplayName;
    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly) FWeaponStats Stats;
    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly) TSoftObjectPtr<USkeletalMesh> Mesh;     // soft: not loaded automatically
    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly) TObjectPtr<USoundBase> FireSound;      // hard: loaded with this asset
};
```

Create instances with **Add › Miscellaneous › Data Asset**, choose `UWeaponData`, and fill them in. Weapons reference a `UWeaponData*`.

#### Data Tables

A **Data Table** is a spreadsheet of rows of one struct type, importable from CSV or JSON, good for large lists of similar data (items, levels, dialogue lines):

```cpp
USTRUCT(BlueprintType)
struct FItemRow : public FTableRowBase
{
    GENERATED_BODY()
    UPROPERTY(EditAnywhere, BlueprintReadOnly) FText Name;
    UPROPERTY(EditAnywhere, BlueprintReadOnly) int32 Price = 0;
    UPROPERTY(EditAnywhere, BlueprintReadOnly) TSoftObjectPtr<UTexture2D> Icon;
};

UPROPERTY(EditDefaultsOnly) TObjectPtr<UDataTable> ItemTable;

if (const FItemRow* Row = ItemTable->FindRow<FItemRow>(TEXT("HealthPotion"), TEXT("Shop lookup")))
{
    UE_LOG(LogTemp, Log, TEXT("%s costs %d"), *Row->Name.ToString(), Row->Price);
}
```

#### Hard and soft references

A **hard reference** (`TObjectPtr<T>`, a Blueprint variable of an object type, a cast to a Blueprint class) makes the referenced asset load whenever the referencing asset loads. Chains of hard references can pull most of your game into memory when the main menu loads. A **soft reference** (`TSoftObjectPtr<T>`, `TSoftClassPtr<T>`) stores only the asset's path; you load it when needed:

```cpp
// Synchronous (simple, may hitch):
USkeletalMesh* MeshAsset = WeaponData->Mesh.LoadSynchronous();

// Asynchronous:
UAssetManager::GetStreamableManager().RequestAsyncLoad(WeaponData->Mesh.ToSoftObjectPath(),
    FStreamableDelegate::CreateWeakLambda(this, [this]() { ApplyMesh(WeaponData->Mesh.Get()); }));
```

Use the **Reference Viewer** and **Size Map** (right-click an asset) to see what an asset pulls in.

#### Gameplay Tags

**Gameplay Tags** are hierarchical names (`Status.Stunned`, `Damage.Fire`, `Weapon.Rifle`) defined in project settings, used instead of strings or enums for flags and categories. `FGameplayTagContainer` holds sets of tags with fast hierarchical queries (`HasTag`, `HasAny`). They're central to the Gameplay Ability System.

#### Try it

1. Make `UWeaponData` with three instances (pistol, rifle, shotgun) and a weapon actor that reads its stats from the assigned asset.
2. Make an item Data Table, import it from a CSV file, and look up rows by name.
3. Open the Size Map of your main menu level, find a heavy hard reference, and change it to a soft reference.

#### Recap

- USTRUCTs bundle reflected data; Data Assets hold configuration objects; Data Tables hold rows imported from CSV/JSON.
- Hard references load assets automatically; soft references load on demand.
- The Reference Viewer and Size Map reveal what loads with an asset.
- Gameplay Tags replace strings and enums for categories and states.

<a id="lesson-12"></a>
### Lesson 12 — User interface with UMG

**Goal:** build a HUD and a menu with UMG widgets, bind them to game data, and handle input modes.

#### Widget Blueprints

UMG (Unreal Motion Graphics) builds UI from widgets: **Canvas Panel**, **Horizontal/Vertical Box**, **Overlay**, **Text**, **Image**, **Button**, **Progress Bar**, **List View**. Create a **Widget Blueprint** (`WBP_HUD`), lay it out in the Designer, and script it in the Graph.

A common pattern is a C++ base class with `BindWidget`, so C++ can use widgets laid out by designers:

```cpp
UCLASS()
class UHudWidget : public UUserWidget
{
    GENERATED_BODY()
public:
    void SetHealth(float Current, float Max);
    void SetScore(int32 Score);
protected:
    UPROPERTY(meta = (BindWidget)) TObjectPtr<UProgressBar> HealthBar;      // must exist in the WBP with this name
    UPROPERTY(meta = (BindWidget)) TObjectPtr<UTextBlock> ScoreText;
    UPROPERTY(meta = (BindWidgetOptional)) TObjectPtr<UTextBlock> AmmoText;
};

void UHudWidget::SetHealth(float Current, float Max) { HealthBar->SetPercent(Max > 0 ? Current / Max : 0); }
void UHudWidget::SetScore(int32 Score) { ScoreText->SetText(FText::AsNumber(Score)); }
```

Create it from the PlayerController (UI belongs to the local player):

```cpp
void AHeroController::BeginPlay()
{
    Super::BeginPlay();
    if (IsLocalController() && HudClass)
    {
        Hud = CreateWidget<UHudWidget>(this, HudClass);
        Hud->AddToViewport();
    }
}
```

Update widgets **from events** (the health component's `OnHealthChanged` delegate), not with per-frame property bindings, which UMG evaluates every frame.

#### Input modes

```cpp
FInputModeUIOnly Mode;                                  // or FInputModeGameAndUI, FInputModeGameOnly
Mode.SetWidgetToFocus(PauseMenu->TakeWidget());
SetInputMode(Mode);
SetShowMouseCursor(true);
UGameplayStatics::SetGamePaused(this, true);
```

For gamepad-friendly menus, **CommonUI** (an engine plugin used by Lyra and Fortnite) adds activatable widget stacks, input routing, platform-specific button icons and back-button handling.

#### Text and localisation

Use `FText` (not `FString`) for anything the player reads: it supports localisation, number and date formatting per culture (`FText::AsNumber`, `FText::Format`). Gather and translate text with the Localization Dashboard.

```cpp
FText Message = FText::Format(NSLOCTEXT("HUD", "Coins", "{0} coins collected"), FText::AsNumber(Coins));
```

#### Try it

1. Build `WBP_HUD` from `UHudWidget` with a health bar and score, updated from delegates.
2. Make a pause menu that pauses the game, switches to UI input mode, and restores game input on Resume.
3. Show an interaction prompt from `IInteractable::GetPrompt` when the player looks at an interactable actor.

#### Recap

- UMG widgets are laid out in Widget Blueprints; `BindWidget` connects them to C++ base classes.
- Create player UI from the PlayerController with `CreateWidget` and `AddToViewport`.
- Update UI from events, not per-frame bindings.
- Set input modes and cursor visibility for menus; consider CommonUI for gamepad and multi-platform UI.
- Use `FText` for player-facing text.

## Part IV — Game systems

<a id="lesson-13"></a>
### Lesson 13 — Animation Blueprints

**Goal:** animate characters with Animation Blueprints, blend spaces, state machines and montages.

#### The pieces

| Asset | Purpose |
|---|---|
| **Skeleton** | bone hierarchy shared by meshes and animations |
| **Animation Sequence** | one clip: idle, run, jump |
| **Blend Space** | blends clips by 1–2 parameters (speed and direction) |
| **Animation Blueprint** | per-character graph: computes variables (EventGraph) and the final pose (AnimGraph) |
| **Animation Montage** | one-off animations played from gameplay (attacks, reloads), with sections and notifies |
| **Control Rig / IK Rig** | procedural rigging and retargeting between skeletons |

#### The Animation Blueprint

The **EventGraph** (or C++ `NativeUpdateAnimation`) reads gameplay state each frame; the **AnimGraph** turns it into a pose with a **state machine** (Idle/Run → Jump Start → Falling → Land) and blend spaces.

```cpp
UCLASS()
class UHeroAnimInstance : public UAnimInstance
{
    GENERATED_BODY()
protected:
    virtual void NativeUpdateAnimation(float DeltaSeconds) override
    {
        Super::NativeUpdateAnimation(DeltaSeconds);
        if (const ACharacter* Character = Cast<ACharacter>(TryGetPawnOwner()))
        {
            const FVector Velocity = Character->GetVelocity();
            GroundSpeed = Velocity.Size2D();
            bIsFalling = Character->GetCharacterMovement()->IsFalling();
        }
    }

    UPROPERTY(BlueprintReadOnly, Category = "Locomotion") float GroundSpeed = 0.f;
    UPROPERTY(BlueprintReadOnly, Category = "Locomotion") bool bIsFalling = false;
};
```

Make your Animation Blueprint's parent class `UHeroAnimInstance`, and use `GroundSpeed` and `bIsFalling` in the AnimGraph. For performance, enable **thread-safe update** (`BlueprintThreadSafeUpdateAnimation` and property access) so animation runs on worker threads; Lyra's animation setup shows the pattern.

#### Montages and notifies

```cpp
UPROPERTY(EditDefaultsOnly) TObjectPtr<UAnimMontage> AttackMontage;

void AHeroCharacter::Attack()
{
    if (UAnimInstance* Anim = GetMesh()->GetAnimInstance(); Anim && !Anim->Montage_IsPlaying(AttackMontage))
        Anim->Montage_Play(AttackMontage);
}
```

**Anim Notifies** placed on a clip or montage timeline fire events at exact frames (a footstep, the moment a sword hits, enabling a weapon trace window); handle them in the Animation Blueprint or with custom `UAnimNotify` classes. A montage plays through a **slot** in the AnimGraph, so upper-body attacks can blend over lower-body running with **Layered blend per bone**.

#### Motion matching

UE5 includes **Motion Matching** (with the Pose Search plugin), which picks the best-matching frame from a large animation database each frame instead of hand-built state machines; the free Game Animation Sample shows it. Learn state machines first; motion matching builds on the same pieces.

#### Try it

1. Make a locomotion blend space (idle, walk, run by speed) and an Animation Blueprint driven from `NativeUpdateAnimation`.
2. Add a jump state machine: Jump Start, Falling loop, Land.
3. Play an attack montage on an upper-body slot, with a notify that performs a damage trace.

#### Recap

- Skeletons, sequences, blend spaces, Animation Blueprints and montages are the core assets.
- The anim instance gathers gameplay state; the AnimGraph builds the pose with state machines and blends.
- Montages play one-off actions through slots; notifies trigger gameplay at exact frames.
- Prefer thread-safe animation updates; motion matching is UE5's data-driven alternative.

<a id="lesson-14"></a>
### Lesson 14 — AI: navigation and behaviour trees

**Goal:** make enemies navigate with the NavMesh, decide with a behaviour tree, and perceive the player.

#### Navigation

Add a **Nav Mesh Bounds Volume** around the playable area; press **P** in the viewport to show the generated navmesh (green). An `AAIController` moves its pawn:

```cpp
void AEnemyController::ChasePlayer()
{
    if (APawn* Player = UGameplayStatics::GetPlayerPawn(this, 0))
        MoveToActor(Player, /*AcceptanceRadius*/ 150.f);
}
```

Nav modifiers mark areas with costs (avoid water), nav links connect gaps for jumps, and dynamic obstacles update the navmesh at runtime if **Runtime Generation** is set to Dynamic.

#### Behaviour trees

A **Behaviour Tree** decides what the AI does; a **Blackboard** holds its memory (keys like `TargetActor`, `LastKnownLocation`, `HasLineOfSight`).

```text
Root
└── Selector                                  tries children until one succeeds
    ├── Sequence  [Decorator: TargetActor is set]      chase and attack
    │   ├── Move To (TargetActor)
    │   └── Attack (custom task)
    ├── Sequence  [Decorator: LastKnownLocation is set] investigate
    │   ├── Move To (LastKnownLocation)
    │   └── Wait 3 s
    └── Patrol (custom task: move to next waypoint)
```

- **Composites** (Selector, Sequence) control flow; **Tasks** do things; **Decorators** are conditions (and can abort running branches when they change); **Services** run periodically to update the blackboard.
- Run a tree from the controller: `RunBehaviorTree(BehaviorTreeAsset);`

A custom task in C++:

```cpp
UCLASS()
class UBTTask_Attack : public UBTTaskNode
{
    GENERATED_BODY()
public:
    virtual EBTNodeResult::Type ExecuteTask(UBehaviorTreeComponent& Owner, uint8* NodeMemory) override
    {
        if (AEnemy* Enemy = Cast<AEnemy>(Owner.GetAIOwner()->GetPawn()))
        {
            Enemy->Attack();
            return EBTNodeResult::Succeeded;
        }
        return EBTNodeResult::Failed;
    }
};
```

#### Perception

`UAIPerceptionComponent` on the controller senses the world with configurable senses (Sight with radius and angle, Hearing, Damage). Bind `OnTargetPerceptionUpdated` and write to the blackboard:

```cpp
void AEnemyController::OnPerception(AActor* Actor, FAIStimulus Stimulus)
{
    UBlackboardComponent* BB = GetBlackboardComponent();
    if (Stimulus.WasSuccessfullySensed()) { BB->SetValueAsObject(TEXT("TargetActor"), Actor); }
    else
    {
        BB->ClearValue(TEXT("TargetActor"));
        BB->SetValueAsVector(TEXT("LastKnownLocation"), Stimulus.StimulusLocation);
    }
}
```

Alternatives: **StateTree** (a hierarchical state machine with selectors, increasingly used in UE5 and with Mass for crowds), EQS (Environment Query System) for choosing positions such as cover spots, and **Mass** for thousands of simple agents.

#### Try it

1. Make an enemy that chases the player with `MoveToActor` when it sees them (AI Perception, sight sense).
2. Build the behaviour tree above with patrol, investigate and attack branches.
3. Use the **Gameplay Debugger** (apostrophe key during play) to watch the tree, blackboard and perception live.

#### Recap

- A Nav Mesh Bounds Volume generates the navmesh; AI controllers move pawns with `MoveTo`.
- Behaviour trees choose actions with composites, tasks, decorators and services; blackboards store AI memory.
- AI Perception senses actors and updates the blackboard.
- StateTree, EQS and Mass extend AI for other needs; the Gameplay Debugger shows it all at runtime.

<a id="lesson-15"></a>
### Lesson 15 — Audio, Niagara and game feel

**Goal:** add sound with MetaSounds and attenuation, effects with Niagara, and feedback that makes actions feel good.

#### Audio

```cpp
UPROPERTY(EditDefaultsOnly) TObjectPtr<USoundBase> ImpactSound;
UGameplayStatics::PlaySoundAtLocation(this, ImpactSound, Hit.ImpactPoint, FRotator::ZeroRotator, 1.f, FMath::FRandRange(0.95f, 1.05f));
UGameplayStatics::SpawnSoundAttached(EngineLoop, GetRootComponent());   // follows the actor
```

- **Sound Waves** are imported audio; **Sound Cues** (legacy) and **MetaSounds** (UE5's procedural audio graphs) combine, randomise and modulate them. MetaSounds can generate sound from parameters (engine RPM, footstep surface).
- **Attenuation** settings control 3D falloff, spatialisation and occlusion.
- **Sound Classes** and **Submixes** group sounds for volume settings and effects; **Sound Concurrency** limits how many instances play at once.

#### Niagara

**Niagara** is the VFX system: an **emitter** defines particle behaviour with modules (spawn rate, initial velocity, forces, colour over life, collision), and a **system** combines emitters. Spawn systems from code:

```cpp
UPROPERTY(EditDefaultsOnly) TObjectPtr<UNiagaraSystem> HitEffect;

UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, HitEffect, Hit.ImpactPoint, Hit.ImpactNormal.Rotation());
UNiagaraComponent* Trail = UNiagaraFunctionLibrary::SpawnSystemAttached(TrailFX, Mesh, TEXT("Muzzle"),
    FVector::ZeroVector, FRotator::ZeroRotator, EAttachLocation::SnapToTarget, true);
Trail->SetVariableFloat(TEXT("User.Intensity"), 2.f);   // user parameters drive the effect
```

Add `"Niagara"` to your module dependencies. Niagara simulates on the CPU or GPU per emitter, and pools components automatically when **Pooling Method** is set.

#### Game feel

| Technique | Unreal tool |
|---|---|
| Camera shake | `UCameraShakeBase` (Legacy or Perlin noise patterns); `PlayerController->ClientStartCameraShake(ShakeClass)` |
| Hit stop | `UGameplayStatics::SetGlobalTimeDilation(this, 0.05f)` then restore with a timer (use `CustomTimeDilation` per actor for local slow-motion) |
| Controller rumble | Force Feedback Effect assets; `PlayerController->ClientPlayForceFeedback(Effect)` |
| Coyote time | `UCharacterMovementComponent` + a timestamp when leaving the ground (`OnMovementModeChanged`) |
| Jump buffering | store the jump press time and consume it on landing (`Landed`) |
| Impact decals | `UGameplayStatics::SpawnDecalAtLocation` |

Physical materials let you pick sounds and effects by surface (`Hit.PhysMaterial->SurfaceType`).

#### Try it

1. Play footstep sounds from animation notifies, choosing the sound by the surface's physical material.
2. Add a hit effect to your weapon: Niagara sparks, an impact sound, a decal and a small camera shake.
3. Implement hit stop with global time dilation for 0.08 seconds on a heavy hit.

#### Recap

- Play sounds at locations or attached; MetaSounds, attenuation, submixes and concurrency control audio.
- Niagara systems built from emitters and modules create effects; drive them with user parameters.
- Camera shakes, time dilation, force feedback and surface-specific effects make actions feel strong.

<a id="lesson-16"></a>
### Lesson 16 — Levels, travel and saving

**Goal:** move between levels, stream parts of the world, and save and load progress with SaveGame objects.

#### Opening levels and travel

```cpp
UGameplayStatics::OpenLevel(this, FName(TEXT("Level_02")));          // loads a new map; the old world is destroyed
```

Everything in the old world (actors, GameMode, PlayerController) is destroyed on travel; the **GameInstance** and its subsystems survive, so carry data there. In multiplayer, the server uses `GetWorld()->ServerTravel(TEXT("/Game/Maps/Level_02"))` to move everyone (seamless travel keeps connections and some actors).

#### Level streaming

- **Level streaming**: sublevels loaded and unloaded at runtime by volumes or code (`UGameplayStatics::LoadStreamLevel`), useful for interiors or linear games.
- **World Partition** (lesson 02): automatic grid-based streaming for open worlds, with **Data Layers** to toggle sets of actors (quest states, day/night) and **Level Instances** to reuse building blocks.
- A loading screen can use the **MoviePlayer** or a simple widget while streaming completes.

#### Saving with SaveGame

```cpp
UCLASS()
class UHeroSave : public USaveGame
{
    GENERATED_BODY()
public:
    UPROPERTY() int32 Version = 1;
    UPROPERTY() FName CurrentLevel;
    UPROPERTY() int32 Coins = 0;
    UPROPERTY() FTransform PlayerTransform;
    UPROPERTY() TSet<FName> CollectedItemIds;     // stable IDs, not object pointers
};

void USaveSubsystem::Save()
{
    UHeroSave* Save = Cast<UHeroSave>(UGameplayStatics::CreateSaveGameObject(UHeroSave::StaticClass()));
    // ...fill it from the game...
    UGameplayStatics::AsyncSaveGameToSlot(Save, TEXT("Slot0"), /*UserIndex*/ 0);
}

void USaveSubsystem::Load()
{
    if (UGameplayStatics::DoesSaveGameExist(TEXT("Slot0"), 0))
        if (UHeroSave* Save = Cast<UHeroSave>(UGameplayStatics::LoadGameFromSlot(TEXT("Slot0"), 0)))
        {
            // ...apply Save->Coins, open Save->CurrentLevel, mark collected items...
        }
}
```

`UPROPERTY` fields of a `USaveGame` are serialized to a platform-appropriate location. Save **state as data** (IDs, numbers, transforms), and give placed actors stable IDs (an `FName` or `FGuid` property set in the editor) so you can match saved state to them when the level loads. Add a version number to migrate old saves.

#### Try it

1. Make two levels connected by a trigger that calls `OpenLevel`, carrying the player's coins in a GameInstance subsystem.
2. Save coins, level and position with `USaveGame` on a key press and restore them on start.
3. Give every coin a stable ID and save which ones were collected, so they don't respawn after loading.

#### Recap

- `OpenLevel` replaces the world; the GameInstance and its subsystems persist across travel.
- Stream sublevels or use World Partition with data layers for large worlds.
- `USaveGame` subclasses with `UPROPERTY` fields save to slots, synchronously or asynchronously.
- Save stable IDs and values, and version your save format.

## Part V — Shipping

<a id="lesson-17"></a>
### Lesson 17 — Lighting and rendering: Lumen and Nanite

**Goal:** understand UE5's rendering features, light a scene, and choose scalability settings.

#### Nanite

**Nanite** is a virtualised geometry system: meshes are stored as clusters of triangles at many detail levels, and the GPU picks the clusters needed for each pixel. You can import film-quality meshes with millions of triangles and place thousands of them without manual LODs. Enable Nanite per static mesh (it's on by default for many imports); it also supports foliage and, in recent versions, skeletal meshes and tessellated displacement. Nanite works best for opaque, rigid geometry; check the **Nanite Visualization** view modes.

#### Lumen

**Lumen** is the default dynamic global illumination and reflection system: light bounces between surfaces in real time, so you don't bake lightmaps and can move lights, open doors and change the time of day. In 5.8, **Lumen Lite** offers a cheaper mode for lower-end targets, and **MegaLights** (now production-ready) renders many shadowed dynamic lights efficiently.

| Feature | What it replaces | Cost |
|---|---|---|
| Lumen GI and reflections | baked lightmaps, reflection captures | GPU time; tune quality per scalability level |
| Virtual Shadow Maps | cascaded shadow maps | high-resolution shadows that pair with Nanite |
| MegaLights | strict limits on shadowed lights | many shadowed lights at roughly constant cost |
| Temporal Super Resolution (TSR) | rendering at native resolution | renders lower and upscales temporally |

For mobile and low-end hardware, use the **Mobile** or **Forward** renderer, baked lighting (Lightmass) and fewer of these features.

#### Lighting a scene

Start with an **Environment Light Mixer** setup: Directional Light (sun), Sky Atmosphere, Sky Light (captures the sky for ambient light), Exponential Height Fog and Volumetric Clouds. Then add point, spot and rect lights. Use a **Post Process Volume** (Infinite Extent/Unbound for the whole level) for exposure, bloom, colour grading and ambient occlusion. Set **Exposure** to manual or clamp auto-exposure, or scenes will appear to change brightness as you move.

#### Materials

The **Material Editor** builds shaders from nodes: Base Color, Metallic, Roughness, Normal, Emissive. **Material Instances** expose parameters so artists vary one master material without new shaders:

```cpp
UMaterialInstanceDynamic* MID = Mesh->CreateAndSetMaterialInstanceDynamic(0);
MID->SetVectorParameterValue(TEXT("Tint"), FLinearColor::Red);
MID->SetScalarParameterValue(TEXT("Glow"), 5.f);
```

#### Scalability

**Settings › Engine Scalability Settings** (and `sg.*` console variables, `UGameUserSettings` in code) switch view distance, shadows, GI, reflections, textures, effects and post-processing between Low and Cinematic. Expose them in your options menu:

```cpp
UGameUserSettings* Settings = UGameUserSettings::GetGameUserSettings();
Settings->SetOverallScalabilityLevel(2);      // 0 Low ... 3 Epic, 4 Cinematic
Settings->SetScreenResolution(FIntPoint(1920, 1080));
Settings->ApplySettings(false);
```

#### Try it

1. Import a high-poly mesh, enable Nanite, place 500 copies and check frame time with `stat unit`.
2. Light an interior only with a directional light through a window and Lumen GI; open and close a door and watch the bounce light change.
3. Add an options menu that changes the overall scalability level and resolution.

#### Recap

- Nanite renders very detailed static geometry without manual LODs.
- Lumen gives dynamic GI and reflections; Lumen Lite and MegaLights scale it in 5.8.
- Virtual Shadow Maps and TSR complete UE5's high-end pipeline; mobile uses simpler renderers.
- Material instances parameterise master materials; scalability settings adapt to hardware.

<a id="lesson-18"></a>
### Lesson 18 — Debugging and profiling

**Goal:** debug C++ and Blueprints, and find performance problems with stat commands and Unreal Insights.

#### Debugging

- **C++**: launch the editor from your IDE with **DebugGame Editor** configuration for unoptimised game code (engine code stays optimised), set breakpoints, inspect variables. The Unreal debugger visualisers show `TArray`, `FString` and `FName` contents.
- **Blueprints**: set breakpoints on nodes (F9), step through, watch variable values; the **Blueprint Debugger** shows call stacks.
- **Logging**: define your own log category and use `UE_LOG`; `UE_LOGFMT` gives structured logs.

```cpp
// Header:  DECLARE_LOG_CATEGORY_EXTERN(LogHero, Log, All);
// Source:  DEFINE_LOG_CATEGORY(LogHero);
UE_LOG(LogHero, Warning, TEXT("Low health: %.0f"), Health);
GEngine->AddOnScreenDebugMessage(-1, 2.f, FColor::Yellow, FString::Printf(TEXT("Ammo %d"), Ammo));
ensureMsgf(Weapon != nullptr, TEXT("No weapon equipped"));   // logs and breaks once, continues
check(Index >= 0);                                            // fatal in development builds
```

- **Visual Logger** (Tools › Debug › Visual Logger) records AI and gameplay events with shapes over time.
- **Gameplay Debugger** (apostrophe key) shows AI, abilities and perception live.
- **Console commands**: `show collision`, `stat fps`, `slomo 0.2`, `pause`, `ToggleDebugCamera`.

#### Profiling

| Command / tool | Shows |
|---|---|
| `stat fps`, `stat unit` | frame time split into Game (game thread), Draw (render thread), GPU, RHI |
| `stat game`, `stat anim`, `stat physics` | game-thread subsystems |
| `stat gpu`, `ProfileGPU` (Ctrl+Shift+,) | GPU time per pass |
| **Unreal Insights** | full timeline traces of CPU threads, GPU, memory, loading, networking |
| `stat memory`, Memory Insights (`-trace=memory`) | memory by category and allocations |

`stat unit` tells you the bottleneck: the largest of Game, Draw and GPU limits the frame. Then capture a trace with Unreal Insights (launch with `-trace=default` or use the Trace menu in the editor's status bar) and look for the longest scopes. Add your own scopes:

```cpp
void AEnemyManager::Tick(float DeltaSeconds)
{
    TRACE_CPUPROFILER_EVENT_SCOPE(AEnemyManager::Tick);       // shows up in Insights
    // ...
}
```

#### Common problems

| Symptom | Likely cause | Fix |
|---|---|---|
| High Game time | too many ticking actors, Blueprint loops, expensive traces | disable ticks, timers, C++ for hot logic, tick intervals, significance manager |
| High Draw time | many draw calls, many dynamic shadows | instancing (ISM/HISM), merge actors, Nanite, culling distances |
| High GPU time | Lumen, shadows, translucency, resolution | scalability, TSR, lower GI quality, fewer translucent layers |
| Hitches | asset loading, shader compilation, GC | async loading, PSO caching/precaching, GC tuning and clustering |

#### Try it

1. Build in DebugGame Editor, set a breakpoint in your weapon's fire function, and inspect the hit result.
2. Spawn 1 000 ticking actors, check `stat unit` and an Insights trace, then disable ticking or use a manager and compare.
3. Add `TRACE_CPUPROFILER_EVENT_SCOPE` to your own expensive function and find it in Insights.

#### Recap

- Debug C++ in DebugGame Editor from the IDE; Blueprints have their own breakpoints and debugger.
- Log with categories; `ensure` reports problems without crashing, `check` asserts.
- `stat unit` identifies whether Game, Draw or GPU limits the frame; Unreal Insights shows why.
- Reduce ticking, draw calls and GPU-heavy features, and fix loading hitches with async loading and PSO caching.

<a id="lesson-19"></a>
### Lesson 19 — Automated testing

**Goal:** write automation tests for C++ code and gameplay, and run them from the editor and the command line.

#### The Automation system

Unreal's **Automation Test Framework** runs tests from **Tools › Session Frontend › Automation** (or the Test Automation window) and from the command line. Tests live in your modules, typically in a `Private/Tests` folder, compiled only with `WITH_DEV_AUTOMATION_TESTS`.

#### Unit-style tests

```cpp
#include "Misc/AutomationTest.h"
#include "HealthModel.h"

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FHealthModelDamageTest, "Game.Health.DamageReducesHealth",
    EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FHealthModelDamageTest::RunTest(const FString& Parameters)
{
    FHealthModel Health(100.f);
    Health.ApplyDamage(30.f);
    TestEqual(TEXT("Health after 30 damage"), Health.Current(), 70.f);

    Health.ApplyDamage(500.f);
    TestEqual(TEXT("Health clamps at zero"), Health.Current(), 0.f);
    TestTrue(TEXT("Dead at zero"), Health.IsDead());
    return true;
}
```

The newer **Low Level Tests** (Catch2-based, `Test` module type) and the **CQTest** framework (fixture-based tests with `TEST_CLASS` and before/after hooks) give a more familiar style; all report into the same tools.

#### Gameplay tests

**Functional tests** are actors (`AFunctionalTest`) placed in a test map, with a Blueprint or C++ script that sets up a situation and calls `FinishTest(EFunctionalTestResult::Succeeded, ...)`. They run the real game: physics, AI, animation.

Latent automation commands wait for frames inside C++ tests:

```cpp
IMPLEMENT_SIMPLE_AUTOMATION_TEST(FMapLoadsTest, "Game.Maps.Level01Loads",
    EAutomationTestFlags::EditorContext | EAutomationTestFlags::ProductFilter)

bool FMapLoadsTest::RunTest(const FString&)
{
    AutomationOpenMap(TEXT("/Game/Maps/Level_01"));
    ADD_LATENT_AUTOMATION_COMMAND(FWaitForMapToLoadCommand());
    ADD_LATENT_AUTOMATION_COMMAND(FEngineWaitLatentCommand(2.f));      // let it run for two seconds
    return true;
}
```

#### Testable design

As in any engine: keep rules (damage formulas, inventory, scoring) in plain C++ classes or structs without UObject dependencies, test them with simple tests, and keep actors as thin adapters. **Gauntlet** (the engine's test orchestration framework) runs packaged builds on devices for smoke and performance tests.

#### Running headless

```bash
UnrealEditor-Cmd FirstSteps.uproject -ExecCmds="Automation RunTests Game.; Quit" \
  -unattended -nullrhi -nopause -testexit="Automation Test Queue Empty" -log -ReportExportPath=TestReports
```

#### Try it

1. Move your health logic into `FHealthModel` and write simple automation tests for damage, healing and clamping.
2. Write a functional test map where a projectile is fired at a target and the test passes if the target's health drops.
3. Run your tests from the command line with `-nullrhi` and read the report.

#### Recap

- Automation tests (`IMPLEMENT_SIMPLE_AUTOMATION_TEST`, CQTest, Low Level Tests) check C++ logic.
- Functional test actors and latent commands test real gameplay in maps.
- Keep rules in plain C++ for fast tests.
- Run tests headless in CI with `UnrealEditor-Cmd ... -ExecCmds="Automation RunTests ..."`.

<a id="lesson-20"></a>
### Lesson 20 — Packaging and a final project

**Goal:** package your game for a platform and combine the course into a complete small game.

#### Packaging

**Platforms › Windows (or Mac, Linux, Android, iOS) › Package Project**, or use **Project Launcher** / the command line (`RunUAT BuildCookRun`):

1. **Build**: compiles the game executable in a configuration (Development, Shipping).
2. **Cook**: converts assets into platform-specific formats, only those referenced (from maps listed in **Project Settings › Packaging › List of maps to include** and primary assets).
3. **Stage and package**: copies files and packs them into `.pak`/IoStore containers.

| Configuration | Use |
|---|---|
| **DebugGame** | debugging game code in a packaged build |
| **Development** | testing: logs, console, stat commands, `check`s on |
| **Shipping** | release: optimised, no console or most logs, no `check`s |

Assets referenced only by string paths (soft references never resolved, or loaded by path) may be missing from the cook: add them to the Asset Manager's primary asset rules or the "additional directories to cook".

#### The final project: Relic Run

A small third-person game using every part of the course:

| Feature | Lessons |
|---|---|
| A C++ character with Enhanced Input, sprint and camera boom | 04, 07 |
| Health component with delegates; damage from traps and enemies | 05, 08, 10 |
| Relics to collect (overlaps + interface prompt), stored by stable ID | 08, 10, 16 |
| Weapon and enemy stats in Data Assets; loot in a Data Table | 11 |
| HUD and pause menu in UMG, driven by events | 12 |
| Animated character with blend space, jump states and an attack montage | 13 |
| Enemies with perception and a behaviour tree (patrol, chase, attack) | 14 |
| Niagara hit effects, MetaSound footsteps by surface, camera shake | 15 |
| Three levels, a GameInstance subsystem for progress, SaveGame slots | 06, 16 |
| Lumen lighting, scalability options | 17 |
| Automation tests for the rules, a functional test for pickups | 19 |

The GameMode's win condition, in C++:

```cpp
void ARelicGameMode::RelicCollected(APlayerController* Player, FName RelicId)
{
    URelicProgress* Progress = GetGameInstance()->GetSubsystem<URelicProgress>();
    Progress->MarkCollected(RelicId);

    if (ARelicGameState* GS = GetGameState<ARelicGameState>())
    {
        GS->RemainingRelics = FMath::Max(0, GS->RemainingRelics - 1);
        if (GS->RemainingRelics == 0)
        {
            GS->OnLevelComplete.Broadcast();
            FTimerHandle Handle;
            GetWorldTimerManager().SetTimer(Handle, FTimerDelegate::CreateWeakLambda(this, [this]()
            {
                UGameplayStatics::OpenLevel(this, NextLevelName);
            }), 3.f, false);
        }
    }
}
```

#### Where to go next

- **Lyra Starter Game**: Epic's sample of a complete, modular, multiplayer-ready project (Gameplay Ability System, CommonUI, modular gameplay features).
- **Gameplay Ability System** for abilities, effects and attributes; **multiplayer** replication (see the Interview and Deep Dive tracks).
- **Unreal Engine documentation** and the **Epic Developer Community** courses.
- **Deep Dive**: how UObject reflection, GC, the game thread and render thread, Nanite and Lumen, and replication work.

#### Try it

1. Build Relic Run (or your own small game) with three levels, a menu and saving.
2. Package a Development build, profile it with `stat unit` and Insights, and fix one hitch.
3. Package a Shipping build and compare its size and performance with Development.

#### Recap

- Packaging builds the executable, cooks referenced assets and stages them into pak/IoStore containers.
- Development builds keep debugging tools; Shipping builds strip them.
- Make sure assets loaded by path are included in the cook.
- Finish a small game end to end; then study Lyra and the Gameplay Ability System.

## References

- [Unreal Engine documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine)
- [Unreal Engine C++ API reference](https://dev.epicgames.com/documentation/en-us/unreal-engine/API)
- [Epic Developer Community learning](https://dev.epicgames.com/community/unreal-engine/learning): courses and tutorials.
- [Coding standard](https://dev.epicgames.com/documentation/en-us/unreal-engine/epic-cplusplus-coding-standard-for-unreal-engine)
- [Lyra Sample Game](https://dev.epicgames.com/documentation/en-us/unreal-engine/lyra-sample-game-in-unreal-engine)
- *Game Programming Patterns* by Robert Nystrom.
