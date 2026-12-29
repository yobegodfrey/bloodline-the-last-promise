# Technical architecture

Engine: Godot 4.8 stable, typed GDScript, Mobile renderer. Base canvas 1920×1080, stretch mode
`canvas_items`, aspect `expand`, sensor landscape.

Input, settings, the player's movement, the camera and the test menus exist today. Combat, enemies,
audio, levels and saving are the agreed design for later steps and are marked **planned**.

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
  name of the next state. Attack, hurt, knockdown, death and victory states join in step 5.
- `PlayerVisual` is a drawn placeholder. Final art replaces it behind the same `play(animation)` call.
- Tuning lives in `resources/player/mabullet_movement.tres`.
- Obstacles block at any height for now; jumping onto or over them is not supported.

## Fighting plane

An actor has a ground position `(x, depth)` and a separate `height`. Screen y is depth minus height.

- Movement and collision use a `CharacterBody2D` footprint on the ground plane, with no gravity.
- Jumping changes only `height`, which offsets the sprite and its hit volumes.
- A hit lands only when the areas overlap **and** the depth difference is within the attack's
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

1. An animation event opens the hitbox with an `AttackData` resource and a new swing ID.
2. A hurtbox accepts each swing ID at most `max_hits_per_target` times (default 1).
3. `Health` applies damage and emits `damaged(hit)` or `died(hit)`.
4. Listeners react: stagger, hit-stop, sound, combo counter, Ghost Fury gauge.
5. Leaving the attack state always closes the hitbox, even when the attack is interrupted.

**Ghost Fury** clamps the gauge to 0–100, activates only at exactly 100, refuses to start twice, resets
on activation and gains nothing from its own hits. Gain is limited per swing and per target.

**Attack slots:** the `EncounterDirector` grants a limited number of melee and ranged slots. Difficulty
changes that number.

## Planned data resources

| Resource | Main fields |
|---|---|
| `WeaponData` | id, category, damage, speed, range, stagger, combo, magazine, reload time, spread |
| `AttackData` | damage multiplier, startup, active, recovery, depth reach, stagger, max hits per target |
| `EnemyData` | health, speed, preferred range, attacks, poise, slot type |
| `DifficultyData` | enemy damage, player health, attack slots, telegraph scale, pickup scale |
| `LevelData` | id, title, scene, music, objectives, next level |

The 0–100 weapon scores in the GDD are design scores. Each weapon resource converts them to real values
such as damage points and seconds, so balancing never requires a code change.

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
