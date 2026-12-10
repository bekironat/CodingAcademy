# Unreal Engine Cheat Sheet

Gameplay C++, Blueprints, editor workflow and tooling on one page, for quick lookup while you build. Targets **Unreal Engine 5.8** (most of it applies to UE 5.3 and later).

Legend: `// →` shows a result. **Gotcha:** marks a common mistake.

## Contents

- [Part I — C++ and the object model](#part-i-c-and-the-object-model): reflection macros, specifiers, object lifetime, strings and containers, math, logging
- [Part II — Gameplay framework](#part-ii-gameplay-framework): actors and components, framework classes, Enhanced Input, collision and traces, timers and delegates, interfaces and casting, data
- [Part III — Presentation](#part-iii-presentation): UMG, animation, audio and Niagara, rendering
- [Part IV — Project and performance](#part-iv-project-and-performance): levels and saving, AI, networking basics, console commands, profiling, builds, testing

## Part I — C++ and the object model

### 1. Reflection macros

```cpp
// MyActor.h
#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "MyActor.generated.h"          // must be the LAST include

UCLASS(Blueprintable)
class MYGAME_API AMyActor : public AActor
{
    GENERATED_BODY()
public:
    AMyActor();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
};

USTRUCT(BlueprintType)  struct FMyStats { GENERATED_BODY() UPROPERTY(EditAnywhere) int32 Hp = 100; };
UENUM(BlueprintType)    enum class EWeaponKind : uint8 { Sword, Bow UMETA(DisplayName = "Long Bow") };
UINTERFACE(MinimalAPI)  class UInteractable : public UInterface { GENERATED_BODY() };
```

Prefixes: `A` actor, `U` other UObject, `F` struct/plain class, `E` enum, `I` interface, `T` template, `b` bool member. `MYGAME_API` exports the class from the module.

**Gotcha:** after adding or changing a `UPROPERTY`/`UFUNCTION`, close the editor and build from your IDE, or use Live Coding only for function bodies.

### 2. Property and function specifiers

| `UPROPERTY(...)` | Meaning |
|---|---|
| `EditAnywhere` / `EditDefaultsOnly` / `EditInstanceOnly` | editable in defaults and instances / class defaults only / placed instances only |
| `VisibleAnywhere` | shown read-only (use for component pointers) |
| `BlueprintReadOnly` / `BlueprintReadWrite` | Blueprint access |
| `Category = "Combat"` | Details panel group |
| `meta = (ClampMin = 0, UIMin = 0, AllowPrivateAccess = true)` | editor hints; private members visible to BP |
| `Transient` | not saved |
| `Replicated` / `ReplicatedUsing = OnRep_Health` | network replication |
| `SaveGame` | included when serialising with the SaveGame flag |

| `UFUNCTION(...)` | Meaning |
|---|---|
| `BlueprintCallable` | callable node with exec pins |
| `BlueprintPure` | no exec pins; must not change state |
| `BlueprintImplementableEvent` | declared in C++, implemented in BP (no C++ body) |
| `BlueprintNativeEvent` | C++ default in `Foo_Implementation`, BP may override |
| `Server, Reliable` / `Client` / `NetMulticast` | RPCs; body in `Foo_Implementation` |
| `Exec` | console command on certain classes (PlayerController, Pawn, GameMode, CheatManager) |
| `CallInEditor` | button in the Details panel |

### 3. Object lifetime and pointers

```cpp
UPROPERTY() TObjectPtr<UMyComponent> Comp;      // strong, GC-visible member (UE5 style)
UPROPERTY() TArray<TObjectPtr<AActor>> Targets;
TWeakObjectPtr<AActor> Weak;                    // doesn't keep alive; Weak.IsValid(), Weak.Get()
TSoftObjectPtr<UTexture2D> Icon;                // asset path; Icon.LoadSynchronous() or async-load
TSoftClassPtr<AActor> LazyClass;
TSubclassOf<AProjectile> ProjectileClass;       // a UClass* restricted to AProjectile subclasses

UMyObject* Obj = NewObject<UMyObject>(this);    // Outer = this
auto* Sub = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh")); // constructor only
AActor* A = GetWorld()->SpawnActor<AEnemy>(EnemyClass, Location, Rotation);
A->Destroy();  A->SetLifeSpan(3.f);
IsValid(A)                                       // non-null and not pending kill
TSharedPtr<FThing> S = MakeShared<FThing>();     // non-UObject only; TUniquePtr, TSharedRef
```

**Gotcha:** a raw `UObject*` member **without** `UPROPERTY()` is invisible to the garbage collector: the object can be collected and you are left with a dangling pointer. Never `new`/`delete` a UObject.

### 4. Strings and text

| Type | Use |
|---|---|
| `FString` | mutable string; general purpose, debug output |
| `FName` | case-insensitive, hashed identifier: sockets, bones, tags, row names |
| `FText` | localisable, user-facing text |

```cpp
FString S = FString::Printf(TEXT("Hp %d / %.1f"), Hp, Ratio);
S.Len()  S.Contains(TEXT("x"))  S.Split(TEXT(","), &L, &R)  S.ToUpper()  FString::FromInt(5)
FName N(TEXT("hand_r"));        N.ToString()
FText T = NSLOCTEXT("HUD", "Score", "Score: {0}");
FText::Format(T, FText::AsNumber(Score));  FText::FromString(S)
*S                               // TCHAR* for printf-style APIs
```

Wrap literals in `TEXT("...")`.

### 5. Containers

```cpp
TArray<int32> A = {3, 1, 2};
A.Add(4);  A.Emplace(5);  A.AddUnique(1);  A.Remove(3);  A.RemoveAt(0);  A.RemoveAll([](int32 X){ return X > 3; });
A.Num()  A.IsEmpty()  A.Contains(2)  A.Find(2)  A.IndexOfByKey(2)  A.Sort()  A.Last()
A.FindByPredicate([](int32 X){ return X % 2 == 0; })   // → int32* or nullptr
A.Reserve(64);  A.Reset();  A.Empty();
for (int32 X : A) {}          // **Gotcha:** don't add/remove while iterating

TMap<FName, int32> M;   M.Add("Gold", 10);  M.FindOrAdd("Gold") += 5;
if (int32* P = M.Find("Gold")) {}  M.Contains("Gold")  M.Remove("Gold");
for (const TPair<FName, int32>& Pair : M) { Pair.Key; Pair.Value; }

TSet<AActor*> Seen;  Seen.Add(Actor);  Seen.Contains(Actor);
```

Only `TArray`, `TMap` and `TSet` can be `UPROPERTY`s (no nested containers: wrap the inner one in a `USTRUCT`).

### 6. Math

```cpp
FVector V(1, 0, 0);           // X forward, Y right, Z up; units are centimetres
V.Size()  V.SizeSquared()  V.GetSafeNormal()  FVector::Dist(A, B)  FVector::DotProduct(A, B)  FVector::CrossProduct(A, B)
FVector::ForwardVector  FVector::UpVector  FVector::ZeroVector

FRotator R(Pitch, Yaw, Roll);  R.Vector()  R.Quaternion()  (B - A).Rotation()
FQuat Q = FQuat(FVector::UpVector, FMath::DegreesToRadians(90.f));
FTransform T(R, Location, Scale);  T.TransformPosition(Local)  T.InverseTransformPosition(World)

FMath::Clamp(X, 0.f, 1.f)  FMath::Lerp(A, B, Alpha)  FMath::FInterpTo(Cur, Target, Dt, Speed)
FMath::VInterpTo(...)  FMath::RInterpTo(...)  FMath::RandRange(1, 6)  FMath::IsNearlyEqual(A, B)
UKismetMathLibrary::FindLookAtRotation(From, To)
```

UE 5 uses double precision (`FVector` is `TVector<double>`) for Large World Coordinates.

### 7. Logging and debugging

```cpp
DECLARE_LOG_CATEGORY_EXTERN(LogMyGame, Log, All);   // .h
DEFINE_LOG_CATEGORY(LogMyGame);                      // .cpp
UE_LOG(LogMyGame, Warning, TEXT("Hit %s for %d"), *Other->GetName(), Damage);
UE_LOGFMT(LogMyGame, Log, "Hit {Name}", Other->GetName());   // #include "Logging/StructuredLog.h"

GEngine->AddOnScreenDebugMessage(-1, 2.f, FColor::Yellow, TEXT("Hello"));
DrawDebugSphere(GetWorld(), Loc, 50.f, 12, FColor::Red, false, 2.f);
DrawDebugLine(GetWorld(), Start, End, FColor::Green, false, 1.f, 0, 2.f);

check(Ptr);  checkf(Hp >= 0, TEXT("bad hp %d"), Hp);   // fatal in dev builds
ensure(Ptr);  ensureMsgf(...)                         // logs + breaks once, continues
verify(Expr);                                        // like check, but Expr always runs
```

Verbosity: `Fatal`, `Error`, `Warning`, `Display`, `Log`, `Verbose`, `VeryVerbose`. Console: `Log LogMyGame Verbose`.

## Part II — Gameplay framework

### 8. Actors and components

```cpp
AMyActor::AMyActor()
{
    PrimaryActorTick.bCanEverTick = true;            // false if you don't need Tick
    Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
    SetRootComponent(Root);
    Mesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Mesh"));
    Mesh->SetupAttachment(Root);                       // constructor: SetupAttachment
}
Comp->AttachToComponent(Other, FAttachmentTransformRules::SnapToTargetIncludingScale, TEXT("hand_r")); // runtime

GetActorLocation()  SetActorLocation(L, /*bSweep*/ true)  AddActorWorldOffset(D)  GetActorForwardVector()
SetActorHiddenInGame(true)  SetActorEnableCollision(false)  SetActorTickEnabled(false)
FindComponentByClass<UHealthComponent>()  GetComponents<UPrimitiveComponent>(Out)
Tags.Add("Enemy");  ActorHasTag("Enemy")
```

| Lifecycle | When |
|---|---|
| Constructor | building the class default object (CDO); no world, no gameplay |
| `PostInitializeComponents` | components initialised, before BeginPlay |
| `BeginPlay` | play starts or actor spawned in a running world |
| `Tick(DeltaSeconds)` | each frame, in its tick group |
| `EndPlay(Reason)` | destroyed, level unloaded, PIE ended |

Component types: `USceneComponent` (transform), `UPrimitiveComponent` (render/collide), `UActorComponent` (logic only, no transform).

### 9. Framework classes

| Class | Lives | Job |
|---|---|---|
| `UGameInstance` | whole app session | persistent data across levels, subsystems |
| `AGameModeBase` / `AGameMode` | server only, per level | rules, spawning, which classes to use |
| `AGameStateBase` | server + replicated | match state visible to everyone |
| `APlayerController` | owning client + server | input, UI, camera ownership; persists across pawn deaths |
| `APlayerState` | everyone | per-player replicated data (name, score) |
| `APawn` / `ACharacter` | everyone | the body; `ACharacter` adds capsule + `UCharacterMovementComponent` |
| `AHUD` | owning client | legacy canvas drawing, often a UI owner |

```cpp
GetWorld()->GetAuthGameMode<AMyGameMode>()          // nullptr on clients
UGameplayStatics::GetPlayerController(this, 0)  UGameplayStatics::GetPlayerCharacter(this, 0)
GetGameInstance()->GetSubsystem<UMySaveSubsystem>()
```

Subsystems (`UGameInstanceSubsystem`, `UWorldSubsystem`, `ULocalPlayerSubsystem`) are auto-created singletons with a defined lifetime: prefer them to global managers.

### 10. Enhanced Input

```cpp
// Build.cs: PublicDependencyModuleNames.Add("EnhancedInput");
UPROPERTY(EditDefaultsOnly) TObjectPtr<UInputMappingContext> DefaultContext;
UPROPERTY(EditDefaultsOnly) TObjectPtr<UInputAction> MoveAction;   // Value Type: Axis2D

void AMyCharacter::BeginPlay()
{
    Super::BeginPlay();
    if (auto* PC = Cast<APlayerController>(GetController()))
        if (auto* Sub = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
            Sub->AddMappingContext(DefaultContext, /*Priority*/ 0);
}
void AMyCharacter::SetupPlayerInputComponent(UInputComponent* PIC)
{
    auto* EIC = CastChecked<UEnhancedInputComponent>(PIC);
    EIC->BindAction(MoveAction, ETriggerEvent::Triggered, this, &AMyCharacter::Move);
    EIC->BindAction(JumpAction, ETriggerEvent::Started, this, &ACharacter::Jump);
    EIC->BindAction(JumpAction, ETriggerEvent::Completed, this, &ACharacter::StopJumping);
}
void AMyCharacter::Move(const FInputActionValue& Value)
{
    const FVector2D Axis = Value.Get<FVector2D>();
    AddMovementInput(GetActorForwardVector(), Axis.Y);
    AddMovementInput(GetActorRightVector(), Axis.X);
}
```

Trigger events: `Started`, `Ongoing`, `Triggered`, `Completed`, `Canceled`. Modifiers (Negate, Swizzle, Dead Zone) and triggers (Hold, Tap, Pressed) live on the mapping. Swap contexts for vehicles, menus, etc.

### 11. Collision and physics

| Response | Effect |
|---|---|
| Ignore | nothing |
| Overlap | overlap events if both sides overlap/block and `Generate Overlap Events` is on |
| Block | physical blocking; hit events need `Simulation Generates Hit Events` (physics) or a sweep |

```cpp
Mesh->SetCollisionProfileName(TEXT("BlockAllDynamic"));
Mesh->SetCollisionEnabled(ECollisionEnabled::QueryOnly);   // NoCollision, QueryOnly, PhysicsOnly, QueryAndPhysics
Mesh->SetCollisionResponseToChannel(ECC_Pawn, ECR_Overlap);
Mesh->SetSimulatePhysics(true);  Mesh->AddImpulse(Dir * 1000.f, NAME_None, /*bVelChange*/ true);

Box->OnComponentBeginOverlap.AddDynamic(this, &AMyActor::OnOverlap);  // bind in BeginPlay
UFUNCTION() void OnOverlap(UPrimitiveComponent* Overlapped, AActor* Other, UPrimitiveComponent* OtherComp,
                          int32 BodyIndex, bool bFromSweep, const FHitResult& Sweep);
Mesh->OnComponentHit.AddDynamic(this, &AMyActor::OnHit);
```

Custom channels: Project Settings → Collision. Physics is **Chaos**.

### 12. Traces and queries

```cpp
FHitResult Hit;
FCollisionQueryParams Params(SCENE_QUERY_STAT(WeaponTrace), /*bTraceComplex*/ false, this); // ignore self
if (GetWorld()->LineTraceSingleByChannel(Hit, Start, End, ECC_Visibility, Params))
{
    Hit.GetActor();  Hit.ImpactPoint;  Hit.ImpactNormal;  Hit.Distance;  Hit.BoneName;
}
GetWorld()->SweepSingleByChannel(Hit, Start, End, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeSphere(30.f), Params);
GetWorld()->LineTraceMultiByObjectType(Hits, Start, End, FCollisionObjectQueryParams(ECC_PhysicsBody));
GetWorld()->OverlapMultiByChannel(Overlaps, Center, FQuat::Identity, ECC_Pawn, FCollisionShape::MakeSphere(500.f));
UGameplayStatics::ApplyDamage(Target, 10.f, GetInstigatorController(), this, UDamageType::StaticClass());
```

By channel (what blocks this trace channel) vs by object type (which object types to hit). Debug: `UKismetSystemLibrary::LineTraceSingle` has a `DrawDebugType` parameter.

### 13. Timers and delegates

```cpp
FTimerHandle Handle;
GetWorldTimerManager().SetTimer(Handle, this, &AMyActor::Fire, 0.2f, /*bLoop*/ true, /*FirstDelay*/ 0.f);
GetWorldTimerManager().SetTimer(Handle, [this]{ Explode(); }, 3.f, false);
GetWorldTimerManager().ClearTimer(Handle);   GetWorldTimerManager().IsTimerActive(Handle)
GetWorldTimerManager().SetTimerForNextTick(this, &AMyActor::Init);

DECLARE_DELEGATE_OneParam(FOnPicked, int32);                              // single, C++ only
DECLARE_MULTICAST_DELEGATE_OneParam(FOnScore, int32);                      // many, C++ only
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnHealthChanged, float, NewHealth); // BP-assignable
UPROPERTY(BlueprintAssignable) FOnHealthChanged OnHealthChanged;

OnHealthChanged.AddDynamic(this, &UHud::HandleHealth);   // handler must be a UFUNCTION
OnHealthChanged.Broadcast(Health);
OnScore.AddUObject(this, &AThing::Handle);  OnScore.AddLambda([](int32 S){});   // returns FDelegateHandle
```

**Gotcha:** `AddDynamic` silently fails to fire if the handler isn't a `UFUNCTION()`. Unbind in `EndPlay` if the source outlives the listener.

### 14. Interfaces and casting

```cpp
class IInteractable { GENERATED_BODY() public:
    UFUNCTION(BlueprintNativeEvent, BlueprintCallable) void Interact(AActor* Instigator); };

if (Other->Implements<UInteractable>())                       // works for BP-implemented too
    IInteractable::Execute_Interact(Other, this);              // call BP-callable interface functions via Execute_

AEnemy* E = Cast<AEnemy>(Other);        // nullptr if wrong type
AEnemy* E2 = CastChecked<AEnemy>(Other); // asserts in dev builds
Other->IsA<AEnemy>()   Other->GetClass()->IsChildOf(AEnemy::StaticClass())
```

**Gotcha:** casting to a Blueprint class in BP creates a hard reference and loads that asset (and everything it references). Prefer interfaces or C++ base classes.

### 15. Data: assets, tables, gameplay tags

```cpp
UCLASS(BlueprintType) class UWeaponData : public UPrimaryDataAsset { GENERATED_BODY() public:
    UPROPERTY(EditDefaultsOnly) float Damage = 10.f;
    UPROPERTY(EditDefaultsOnly) TSoftObjectPtr<USkeletalMesh> Mesh; };

USTRUCT(BlueprintType) struct FEnemyRow : public FTableRowBase { GENERATED_BODY()
    UPROPERTY(EditAnywhere) int32 Hp = 0; };
if (const FEnemyRow* Row = Table->FindRow<FEnemyRow>(TEXT("Goblin"), TEXT("Lookup"))) {}

// Gameplay tags (module "GameplayTags"; tags in Project Settings or .ini)
UPROPERTY(EditAnywhere) FGameplayTagContainer Tags;
Tags.HasTag(FGameplayTag::RequestGameplayTag(TEXT("Status.Stunned")));
```

Data Assets for designer-authored objects, Data Tables for spreadsheet rows (import CSV/JSON), Curve Tables and `UCurveFloat` for tuning.

## Part III — Presentation

### 16. UMG

```cpp
// Build.cs: "UMG", "Slate", "SlateCore"
UCLASS() class UHealthBar : public UUserWidget { GENERATED_BODY()
    UPROPERTY(meta = (BindWidget)) TObjectPtr<UProgressBar> Bar;          // must exist in the WBP with this name
    UPROPERTY(meta = (BindWidgetOptional)) TObjectPtr<UTextBlock> Label;
public: void SetPercent(float P) { Bar->SetPercent(P); } };

UHealthBar* W = CreateWidget<UHealthBar>(PC, HealthBarClass);
W->AddToViewport();  W->RemoveFromParent();
PC->SetInputMode(FInputModeUIOnly());  PC->SetInputMode(FInputModeGameOnly());  PC->SetShowMouseCursor(true);
```

Prefer event-driven updates over property bindings (bindings evaluate every frame). Common UI plugin (`UCommonActivatableWidget`) handles menu stacks and gamepad focus. Widget Components put UI in the world.

### 17. Animation

| Asset | Purpose |
|---|---|
| Skeleton / Skeletal Mesh | bones + skinned mesh |
| Animation Sequence | one clip |
| Blend Space | blend clips by 1–2 parameters (speed, direction) |
| Animation Blueprint | Event Graph computes variables; Anim Graph builds the pose (state machines, blends) |
| Montage | one-shot sections played from gameplay (attacks, reloads), with notifies and slots |
| Control Rig / IK Rig | procedural rigging, retargeting |

```cpp
UAnimInstance* Anim = GetMesh()->GetAnimInstance();
float Len = Anim->Montage_Play(AttackMontage, 1.f);
Anim->Montage_JumpToSection(TEXT("Combo2"), AttackMontage);
Anim->OnPlayMontageNotifyBegin.AddDynamic(this, &AMyCharacter::OnNotify);
```

Override `NativeUpdateAnimation(float)` in a C++ `UAnimInstance` subclass; use **Thread Safe** update functions and property access to keep AnimBP work off the game thread.

### 18. Audio and Niagara

```cpp
UGameplayStatics::PlaySound2D(this, ClickSound);
UGameplayStatics::PlaySoundAtLocation(this, ShotSound, GetActorLocation());
UAudioComponent* AC = UGameplayStatics::SpawnSoundAttached(Loop, Mesh);  AC->FadeOut(1.f, 0.f);

// Build.cs: "Niagara"
UNiagaraFunctionLibrary::SpawnSystemAtLocation(this, ImpactFX, Hit.ImpactPoint, Hit.ImpactNormal.Rotation());
UNiagaraComponent* NC = UNiagaraFunctionLibrary::SpawnSystemAttached(TrailFX, Mesh, TEXT("muzzle"),
    FVector::ZeroVector, FRotator::ZeroRotator, EAttachLocation::SnapToTarget, true);
NC->SetVariableFloat(TEXT("User.Intensity"), 2.f);
```

MetaSounds are node-graph sound sources (procedural audio); Sound Classes, Submixes and Sound Attenuation control mixing and falloff. Camera shakes: `PC->ClientStartCameraShake(ShakeClass)`.

### 19. Rendering

| Feature | Notes |
|---|---|
| **Nanite** | virtualised geometry; enable per static mesh (and many skeletal/foliage cases in recent versions) |
| **Lumen** | dynamic global illumination and reflections; software or hardware ray tracing |
| **Virtual Shadow Maps** | high-resolution shadows that pair with Nanite |
| **TSR** | Temporal Super Resolution upscaler |
| Materials | node graphs compiled to shaders; Material Instances change parameters without recompiling |
| Post Process Volume | exposure, bloom, colour grading; `Infinite Extent (Unbound)` for global |

```cpp
UMaterialInstanceDynamic* MID = Mesh->CreateDynamicMaterialInstance(0);
MID->SetScalarParameterValue(TEXT("Glow"), 5.f);
MID->SetVectorParameterValue(TEXT("Tint"), FLinearColor::Red);
```

Scalability: `sg.ShadowQuality 0-4`, `r.ScreenPercentage`, `t.MaxFPS 60`. View modes: Lit, Unlit, Wireframe, Shader Complexity, Nanite and Lumen visualisations.

## Part IV — Project and performance

### 20. Levels, World Partition and saving

```cpp
UGameplayStatics::OpenLevel(this, TEXT("/Game/Maps/Arena"));           // hard travel
GetWorld()->ServerTravel(TEXT("/Game/Maps/Arena?listen"));              // multiplayer, server
UGameplayStatics::LoadStreamLevel(this, TEXT("Dungeon"), true, false, LatentInfo); // level streaming

UCLASS() class UMySave : public USaveGame { GENERATED_BODY() public:
    UPROPERTY() int32 Coins = 0;  UPROPERTY() FVector PlayerLocation; };
auto* Save = Cast<UMySave>(UGameplayStatics::CreateSaveGameObject(UMySave::StaticClass()));
UGameplayStatics::SaveGameToSlot(Save, TEXT("Slot1"), 0);
UGameplayStatics::AsyncSaveGameToSlot(Save, TEXT("Slot1"), 0);
auto* Loaded = Cast<UMySave>(UGameplayStatics::LoadGameFromSlot(TEXT("Slot1"), 0));
UGameplayStatics::DoesSaveGameExist(TEXT("Slot1"), 0)
```

**World Partition** splits big maps into a grid streamed by distance; **Data Layers** toggle sets of actors; **One File Per Actor** reduces merge conflicts. **Level Instances** and Packed Level Actors reuse level chunks.

### 21. AI

| Piece | Role |
|---|---|
| `AAIController` | possesses an AI pawn, runs behaviour |
| Nav Mesh Bounds Volume | builds the navmesh (press `P` to view) |
| Behavior Tree + Blackboard | decision tree reading shared keys; tasks, decorators, services |
| State Tree | general-purpose hierarchical state machine (increasingly used for AI) |
| AI Perception | sight, hearing, damage senses |
| EQS | queries world points scored by tests (cover, flanking) |

```cpp
AAIController* AI = Cast<AAIController>(GetController());
AI->MoveToActor(Target, /*AcceptanceRadius*/ 100.f);
AI->MoveToLocation(Loc);  AI->RunBehaviorTree(Tree);
AI->GetBlackboardComponent()->SetValueAsObject(TEXT("Target"), Player);
```

Set the pawn's `AIControllerClass` and `AutoPossessAI` (Placed in World or Spawned).

### 22. Networking basics

```cpp
bReplicates = true;  SetReplicateMovement(true);           // actor constructor
UPROPERTY(ReplicatedUsing = OnRep_Health) float Health;
UFUNCTION() void OnRep_Health();
void AMyChar::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const
{
    Super::GetLifetimeReplicatedProps(Out);
    DOREPLIFETIME(AMyChar, Health);
    DOREPLIFETIME_CONDITION(AMyChar, Ammo, COND_OwnerOnly);
}
UFUNCTION(Server, Reliable) void ServerFire(FVector_NetQuantize Aim);
void AMyChar::ServerFire_Implementation(FVector_NetQuantize Aim) { /* runs on server */ }

HasAuthority()  IsLocallyControlled()  GetLocalRole() == ROLE_AutonomousProxy  GetNetMode() == NM_Client
```

The server is authoritative. Replication goes server → clients only; clients talk to the server through Server RPCs on actors they own (their PlayerController, Pawn, PlayerState). Test with **Play → Net Mode: Play As Listen Server/Client**, 2+ players.

### 23. Console commands and profiling

| Command | Shows |
|---|---|
| `stat fps` / `stat unit` | frame rate; Frame, Game, Draw, GPU, RHIT times |
| `stat game` / `stat scenerendering` | game thread and renderer counters |
| `stat gpu` / `ProfileGPU` | GPU passes |
| `stat memory` / `memreport -full` | memory |
| `show collision` / `show bounds` | debug visualisation |
| `slomo 0.5` / `pause` | time scale |
| `r.Nanite.Visualize.Overview` (via view modes) | Nanite debug |
| `obj list class=Actor` | object counts |
| `ke * MyEvent` | call custom events on all actors |

**Unreal Insights**: launch with `-trace=default,memory` (or `Trace.Start` in the console) and open the `.utrace` in Insights for timing, memory, networking and asset loading. `TRACE_CPUPROFILER_EVENT_SCOPE(MyScope);` adds your own timers. Profile **packaged Development/Test builds**, not PIE.

### 24. Builds and modules

```csharp
// MyGame.Build.cs
PublicDependencyModuleNames.AddRange(new[] { "Core", "CoreUObject", "Engine", "InputCore", "EnhancedInput" });
PrivateDependencyModuleNames.AddRange(new[] { "UMG", "Niagara", "AIModule", "GameplayTags" });
```

| Configuration | Use |
|---|---|
| DebugGame | debug your game module, optimised engine |
| Development | everyday; editor and dev builds, console enabled |
| Test | near-shipping performance with some tooling |
| Shipping | final; no console, no stats, logs stripped |

Package: Platforms → Windows → Package Project, or `RunUAT BuildCookRun -project=... -platform=Win64 -clientconfig=Shipping -build -cook -stage -pak -archive`. Cook only maps you list (Project Settings → Packaging → List of maps to include). Use the Asset Manager and Primary Asset Labels to control chunks. Plugins group reusable modules; Game Feature plugins load gameplay at runtime.

### 25. Testing

```cpp
// Automation Spec (Development builds, Session Frontend or command line)
BEGIN_DEFINE_SPEC(FHealthSpec, "MyGame.Health", EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)
END_DEFINE_SPEC(FHealthSpec)
void FHealthSpec::Define()
{
    Describe("TakeDamage", [this]() {
        It("clamps at zero", [this]() {
            FHealth H{10};
            H.TakeDamage(50);
            TestEqual("hp", H.Current, 0);
        });
    });
}
```

Run: Tools → Session Frontend → Automation, or `UnrealEditor-Cmd MyGame.uproject -ExecCmds="Automation RunTests MyGame;Quit" -unattended -nullrhi`. Functional Tests (`AFunctionalTest`) are actors placed in a test map. Gauntlet drives packaged builds in CI. The low-level test framework (Catch2-based) is for non-UObject code.

## References

- [Unreal Engine 5 documentation](https://dev.epicgames.com/documentation/en-us/unreal-engine) and [C++ API reference](https://dev.epicgames.com/documentation/en-us/unreal-engine/API)
- [Unreal Engine C++ coding standard](https://dev.epicgames.com/documentation/en-us/unreal-engine/epic-cplusplus-coding-standard-for-unreal-engine)
- [Gameplay Framework](https://dev.epicgames.com/documentation/en-us/unreal-engine/gameplay-framework-in-unreal-engine) · [Enhanced Input](https://dev.epicgames.com/documentation/en-us/unreal-engine/enhanced-input-in-unreal-engine) · [Networking overview](https://dev.epicgames.com/documentation/en-us/unreal-engine/networking-overview-for-unreal-engine)
- [Unreal Insights](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-insights-in-unreal-engine) · [Console variables reference](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-engine-console-variables-reference)
- [Epic Developer Community learning library](https://dev.epicgames.com/community/unreal-engine/learning) and the Lyra sample project
