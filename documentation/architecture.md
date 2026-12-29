# Technical architecture

Engine: Godot 4.8 stable, typed GDScript, Mobile renderer. Base canvas 1920×1080, stretch mode
`canvas_items`, aspect `expand`, sensor landscape.

Input, settings, movement, combat, the camera and the test scenes exist today. Enemies, final audio,
levels and saving are the agreed design for later steps and are marked **planned**.

## Principles

1. Shared systems never contain level-specific logic. Levels supply data and listen to signals.
2. Numbers live in Resources under `resources/`, never in combat scripts.
3. Calls go down the scene tree and signals go up. Siblings communicate through their parent.
4. An autoload is allowed only for state that must outlive a scene change.
5. Actors are built from components (health, hurtbox, hitbox), not from a deep class hierarchy.

## Autoloads

| Autoload | Owns | Status |
|---|---|---|
| `InputManager` | Active device, pad family, button prompts | Built |
| `SettingsManager` | Player settings and changed bindings | Built for controls; audio, video and accessibility come in phase 7 |
| `SaveManager` | Reading, validating, migrating and writing saves | Planned, phase 7 |
| `AudioManager` | Music layers, crossfades, ducking, sound pool | Planned, phase 6 |
| `SceneRouter` | Scene changes, transitions and loading | Planned, phase 6 |

### InputManager interface

- `device_changed(kind)`, `controller_connected(device, name)`, `controller_disconnected(device, was_active)`
- `device_kind`, `active_pad`, `pad_family`
- `rumble(weak, strong, seconds)`, `release_all_actions()`

Prompts come from `InputPrompts.for_action(action)`.

## Player

- `Player` owns position, height, facing and movement. States decide what happens.
- `PlayerInput` buffers presses and resolves chords. States take a press with `consume(action)`.
- States are nodes under `StateMachine`: Ground (idle, walk, run), Jump, Land, Dodge. Each returns the
  name of the next state. Combat adds Attack, Shoot, Reload, Parry, Fury, Hurt, Knockdown, Dead, Victory.
- `PlayerCombat` connects weapons, health, combo and gauge, and decides whether a blow is dodged, parried
  or taken.
- `PlayerVisual` is a drawn placeholder. Final art replaces it behind the same `play(animation)` call.
- Tuning lives in `resources/player/mabullet_movement.tres`.
- Obstacles block at any height for now; jumping onto or over them is not supported.

## Fighting plane

An actor has a ground position `(x, depth)` and a separate `height`. Screen y is depth minus height.

- Movement and collision use a `CharacterBody2D` footprint on the ground plane, with no gravity.
- Jumping changes only `height`, which offsets the sprite and its hit volumes.
- A hit lands only when the volumes overlap **and** the depth difference is within the attack's
  `depth_reach` **and** the height ranges overlap. This stops hits on enemies who only look close.
- Actors are y-sorted by ground position.

## Planned scene ownership

```text
Level (Node2D)
├── ParallaxLayers
├── Actors (y-sorted): Player, enemies, breakables, pickups
├── EncounterDirector: spawns waves, owns attack slots
├── Checkpoints
├── GameCamera: follow, bounds, shake
└── Hud (CanvasLayer): bars, prompts, touch controls

Player (CharacterBody2D)
├── PlayerInput: buffer and controller chords
├── StateMachine
├── Visual (Node2D, offset by height)
├── Hurtbox / Hitbox (Area2D)
└── Health, WeaponLoadout, GhostFury
```

## Combat contract

1. A state opens the attacker's `Hitbox` with an `AttackData` resource. That gives the swing a new ID.
2. While open, the state ticks the hitbox. It checks x, depth and height against every `Hurtbox`.
3. Each target is hit at most `max_hits_per_target` times per swing (default 1). Dodged and parried blows
   count, so a long swing cannot catch the end of a dodge.
4. `Hurtbox.receive(hit)` first asks its owner's `interceptor` (dodge, parry, safety), then `Health`.
5. Listeners react: stagger, `ImpactFeedback`, sound, `ComboCounter`, `GhostFury`.
6. `exit()` of every attacking state closes the hitbox, even when a hit interrupts it.

Volumes are compared with plain arithmetic instead of `Area2D`. Results arrive in the same physics tick,
in a fixed order, and depth is handled exactly. With a few dozen actors this is also cheap.

**Guns** are instant traces along the plane. World collision is cover. Pellets on one target are merged into
one hit, so a shotgun cannot multiply gauge or hit reactions.

**Ghost Fury** clamps the gauge to 0–100, activates only at 100, resets on activation, and gains nothing
while running. One swing pays once per target and for at most three targets, and each target has a short
cooldown. Bosses take a reduced share through `Hurtbox.fury_damage_scale`.

**Time:** `ImpactFeedback` is the only script that may change `Engine.time_scale`. It restores normal
speed when the game pauses or the scene ends.

**Attack slots (planned, step 6):** the `EncounterDirector` grants a limited number of melee and ranged
slots. Difficulty changes that number.

## Combat data

| Resource | Where | Status |
|---|---|---|
| `MeleeWeaponData`, `RangedWeaponData` | `resources/weapons/` | Built. Hold the GDD's 0–100 scores; `get_` functions convert them to real units |
| `AttackData` | Inside each melee weapon | Built. Timing, shape and multipliers of one move |
| `GhostFuryData` | `resources/player/ghost_fury.tres` | Built. Gains and limits |

## Planned data resources

| Resource | Main fields |
|---|---|
| `EnemyData` | health, speed, preferred range, attacks, poise, slot type |
| `DifficultyData` | enemy damage, player health, attack slots, telegraph scale, pickup scale |
| `LevelData` | id, title, scene, music, objectives, next level |

## Planned save format

JSON in `user://saves/slot_N.json`:

```json
{
  "version": 1,
  "difficulty": "medium",
  "current_level": "level_01",
  "checkpoint": "start",
  "levels": {"level_01": {"completed": false, "stars": 0}},
  "weapons": {"katana": {"unlocked": true, "mastery": 1, "upgrades": []}},
  "loadout": {"melee": "katana", "ranged": "pistol"},
  "collectibles": []
}
```

- Write to a temporary file, keep the previous save as `.bak`, then rename.
- On load, check the version and each field's type and range, then migrate old versions one step at a time.
- If a save cannot be read, try `.bak`. If that also fails, tell the player and keep the damaged file.
- Settings live in a separate file, so losing a save never loses the control layout.

## Main risks

| Risk | Response |
|---|---|
| Final hand-drawn animation is far beyond what code can generate | Decide the art source before phase 6; mark all placeholders |
| Texture memory for large hand-drawn sprites on phones | Agree sprite size after a memory test on a real phone |
| Six hours of varied content | Prove the 10–15 minute slice first and measure how long it took |
| Controller differences on Android | Position prompts, remapping and a physical test log |

## Naming

Files and folders use `snake_case`, classes `PascalCase`, private members a leading underscore, and
signals the past tense. One main class per file, with parameters and return values typed.
