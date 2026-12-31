# Technical architecture

How the code fits together, and the rules that keep it that way. If you are new here, read the principles and the autoloads first, then jump to the part you want to change.

The game uses Godot 4.8 stable with typed GDScript and the Mobile renderer. The canvas is 1920×1080, stretched with `canvas_items` and aspect `expand`, in landscape.

## Principles

1. Shared systems never contain level-specific logic. Levels supply data and listen to signals.
2. Numbers live in Resources under `resources/`, never in combat scripts.
3. Calls go down the scene tree and signals go up. Siblings communicate through their parent.
4. An autoload is allowed only for state that must outlive a scene change.
5. Actors are built from components (health, hurtbox, hitbox), not from a deep class hierarchy.

## Autoloads

| Autoload | What it looks after |
|---|---|
| `SettingsManager` | Player settings, changed bindings and the touch layout, in a file of their own |
| `InputManager` | The device in use, the kind of controller, and vibration |
| `GameSession` | The chosen difficulty |
| `SaveManager` | The campaign save: reading, checking, updating old versions and writing. One slot |
| `AudioManager` | Music in layers, effects, surroundings and voices |
| `SceneRouter` | Changing scenes and turning menu pages |
| `GraphicsManager` | The graphics profile, the frame limit, and the window or full screen on a computer |

### InputManager interface

- `device_changed(kind)`, `controller_connected(device, name)`, `controller_disconnected(device, was_active)`
- `device_kind`, `active_pad`, `pad_family`
- `rumble(weak, strong, seconds)`, `release_all_actions()`

Prompts come from `InputPrompts.for_action(action)`.

### Window and full screen

The setting `full_screen` is the only truth. F11, Alt+Enter and the Settings page all change it, and `GraphicsManager.apply_window()` makes the window follow. It remembers whether the window was maximised before, so leaving full screen puts it back. None of this happens on a phone: `has_window()` is false there, and the Settings page leaves the row out. If the player gives F11 to an action, the action wins.

## Player

- `Player` owns position, height, facing and movement. States decide what happens.
- `InputRemapper` keeps keys, mouse buttons and pad inputs of an action apart (`Device`), and changes, saves and resets each kind by itself. A new kind of controller needs only a row in `FAMILY_HINTS` and its names in `InputPrompts`.
- `BindingsMenu` is the page for one device: rows on the right, a `DeviceArt` on the left (`PadArt`, `KeyboardArt`, `MouseArt`).
- `PlayerInput` buffers presses and resolves chords. States take a press with `consume(action)`.
- States are nodes under `StateMachine`: Ground (idle and run; there is no walking), Jump, Land, Dodge. Each returns the
  name of the next state. Combat adds Attack, Shoot, Reload, Parry, Fury, Hurt, Knockdown, Dead, Victory.
- `PlayerCombat` connects weapons, health, combo and gauge, and decides whether a blow is dodged, parried
  or taken.
- `PlayerVisual` turns animation names into poses. Sprites could replace it behind the same `play(animation)` call.
- Tuning lives in `resources/player/mabullet_movement.tres`.

## One line

Since version 0.10 the game is strictly side-scrolling. Everybody stands on `Ledge.PLANE_Y`; only `position.x` and `height` differ. Nothing can move
into or out of the screen.

- `Ledge` is anything to stand on. Solid ones block, stop bullets and are climbed; thin ones are jumped onto from below and left with down and jump.
  `Ledge.find_floor`, `find_wall`, `push_out` and `trace` answer every question about ground, walls and shots.
- Each level's ledges are rows in `data/levels/terrain.json`: kind, middle, width, height, solid or not.
- A hit lands when the volumes overlap along the line and in height.
- Things in the background, such as doors and people, are used from the line in front of them.

## Who owns what in a scene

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
2. While open, the state ticks the hitbox. It checks x and height against every `Hurtbox`.
3. Each target is hit at most `max_hits_per_target` times per swing (default 1). Dodged and parried blows
   count, so a long swing cannot catch the end of a dodge.
4. `Hurtbox.receive(hit)` first asks its owner's `interceptor` (dodge, parry, safety), then `Health`.
5. Listeners react: stagger, `ImpactFeedback`, sound, `ComboCounter`, `GhostFury`.
6. `exit()` of every attacking state closes the hitbox, even when a hit interrupts it.

Volumes are compared with plain arithmetic instead of `Area2D`. Results arrive in the same physics tick,
in a fixed order. With a few dozen actors this is also cheap.

**Guns** are instant traces along the line, up or down to higher or lower targets. Solid ledges are cover. Pellets on one target are merged into
one hit, so a shotgun cannot multiply gauge or hit reactions.

**Ghost Fury** clamps the gauge to 0–100, activates only at 100, resets on activation, and gains nothing
while running. One swing pays once per target and for at most three targets, and each target has a short
cooldown. Bosses take a reduced share through `Hurtbox.fury_damage_scale`.

**Time:** `ImpactFeedback` is the only script that may change `Engine.time_scale`. It restores normal
speed when the game pauses or the scene ends.

## The brawl

**Moves** are data. `MeleeWeaponData` lists the light chain, its extensions, heavies, enders, launcher, low, ground, back and air attacks and the slam.
`SwingArt` holds the matching body movement. `PlayerAttackState` picks the next move from the button, the stick, the length of the chain and what the
enemy is doing. Recovery can be cancelled into nearly anything; startup only by a dodge.

**Several key poses:** a move that needs a windup, a hit and a follow-through has an entry in `SwingArt.KEYED`. Each pose names its share of the whole
move; the pose of the hit sits at `startup` divided by the duration. The knives' launcher, `n_rise`, is built this way.

**Enemies who roll:** `EnemyData.rolls` gives an enemy an `EnemyRoll`, which owns movement, turn, safe window and size of the target. A blow with the style "roll" (kind CHARGE) is drawn the same way. `Enemy.get_roll()` tells the picture how far he is, and `RollArt` draws him. Never turn a figure with `Pose.ROOT` for this: its pivot is at the feet.

**Things on a face:** `FigureArt.get_head_place()` is the one transform that puts a head on a body, and `HeadArt.EYES` says where the eyes are in it. `EnemyVisual.get_face()` keeps the place of the last drawing, so `Darkness` can draw shining eyes above the dark without losing the face. It does so while the picture is put together, after everybody has moved.

**The roll:** `PlayerDodgeState` owns movement and turn, and hands the turn to `PlayerVisual.roll_turn`, so picture and travel cannot drift apart. `RollArt`
turns the body about its own middle and rests its lowest joint on the ground. Blocked early, he rocks back; blocked late, he completes the turn. The
safe window covers the whole turn. Outside it his hurtbox is 120 high instead of 210.

**The combo** (`ComboCounter`) holds count, time window, forgiven misses and the reason it ended; all of these are exported values. `ComboDisplay` only draws it.
`PlayerCombat.open_transition()` starts the time in which the next blow becomes `MeleeWeaponData.switch_attack`. Whatever hurts an enemy without being a blow
reports to `PlayerCombat.credit_environment()`.

**In the air:** a launcher puts a light enemy into `LAUNCHED`. Each hit holds him up a little less, `juggle_limit` and 2.6 seconds end it, and a slam ends
it at once. Heavy enemies fly only when off balance. Bosses and shields never do.

**On the ground:** after getting up, `fall_guard` seconds must pass before he can be knocked down again. After four quick light hits in a row he stops
flinching for a moment and strikes back, so one button is never enough. Heavy attacks and launchers still move him.

**Finishers:** `Enemy.is_finishable()` is true for a moment when someone weak is off balance or lying down. `PlayerExecuteState` plays the entry of the
weapon from `FinisherLibrary`, which holds the poses of both people, the distances, and the beats with their sounds. Both read the same clock.
If anything interrupts it, `exit()` lets the enemy go, and an enemy held too long frees himself.

**Dismemberment:** when a blow kills, `Enemy._on_died` asks `Dismemberment.choose()` for a cut. `WAYS` says which way the edge travels in each move (moves that push or stab are
missing), `TARGETS` what that weapon can take off in that direction, and `get_chance()` weighs strength, what was left of him, size and finishers. `Enemy.severed` goes out in the same
tick as the hit. `EnemyVisual` then draws him without the part (`detail.parts` in `FigureArt.draw()`), and hands the part, in the pose of that moment, to `GoreLayer`, which moves up to
12 of them and reuses them. A new move of the axe or katana needs an entry in `WAYS`; `suite_gore` checks it. The dice are its own, so looks never change a fight.

**Blood** (`BloodLayer`) is one node with two meshes and fixed limits. It can be turned off in Settings.

## Things to use

`Throwable`, `HangingObject` and `MachineTrap` are neutral hurtboxes that react only to what Mabullet does. Where they stand is data: `data/levels/objects.json`,
as kind, place and seconds until a new one comes. Their damage grows with enemy health on Medium and Hard, so they keep their worth.

## Enemies and bosses

| Part | Job |
|---|---|
| `Enemy` | Body: states, movement, stagger, knockdown, shield, death |
| `EnemyBrain` | Patrol, detection, positioning, choice of move, dodging and blocking |
| `EnemyAttack` | Warning, strike, recovery and follow-ups of one `EnemyMove` |
| `Boss` | Adds an introduction and phases. Cover, helpers, returning armour, shields and counterattacks are switched on per phase in its `BossData` |
| `EncounterDirector` | Waves, spawn points, waiting positions, and whose turn it is to attack |

A new enemy type or boss normally needs only a new resource, not code.

**Where a blow lands:** `AttackRegion` is the only place that knows. `Hitbox` asks it whether Mabullet is hit, and `WarningArt` paints exactly that ground. A blow goes forward from the middle of the attacker; only slams and spins are `both_sides`, and `suite_overhaul` fails if anything else is.

**Chains:** strings planned in the data come first. When one ends, `Boss.improvise()` may add a blow that suits where Mabullet stands. `BossData.chain` says how: 1 for captains, who go through their moves in order and can be learnt, 2 for bosses, who choose. It adds nothing beyond the third blow of a captain or the fourth of a boss, one more in a boss's later phases on Hard, and nothing at all on Easy; strings planned in the data may be longer. Added blows do 75% of their damage, and after a chain with added blows the next one keeps to the plan. Each is announced in full, red ones for at least 0.48 seconds, and the pause at the end grows by 22% for every blow. `tools/style_bosses.gd` gives each blow a movement.

**Fairness rules, all covered by tests**

- An enemy attacks only while holding a slot. Melee and ranged slots are limited, and turns are spaced in time.
- No warning is shorter than 0.35 seconds, follow-ups included.
- Every blow can be dodged, and every bullet can be sent back with a parry.
- A boss phase cannot be skipped by a large hit. Bosses resist stagger for a while after each opening, except
  from a parry or from crashing into a wall.
- Difficulty changes damage, warnings, pauses, combinations, slots, defence, group make-up and pickups. It never
  changes enemy health on Easy.

## Levels and story

- `Level` runs a list of sections. Each begins with a checkpoint and is one function, `_play_<section>()`, written
  as a plain sequence: `await talk("street")`, `await fight(...)`, `await reach(x)`, `await use(door)`.
- Restarting reloads the whole scene from the save, so no half-finished state can survive a defeat.
- `DialoguePlayer` shows scenes from `data/dialogue/<level>.json`: text, speaker, mood, picture and sound.
- Levels 2 to 12 inherit `scenes/levels/story_level.tscn`, which holds the camera, HUD, menus and director. A level scene adds only its own scenery and objects.
- Reusable pieces, all in `scripts/levels/`: `HazardZone` (steam, lasers, live floor, fire, bullets), `WatchLight`, `FallingLoad`, `RollingHazard`, `Gap`, `MovingPlatform`, `FireFront`, `Darkness`, `RuleWheel`, `Companion`, `LoopScroller` and `Chase`.
- Every hazard marks its area and warns before it hurts. Falls cost health but never the last of it.
- `Level.count()` tallies things for the optional objectives. `tallies` and `limits` in `campaign.json` say what completes them.
- `Cast.OUTFITS` dresses the same enemy types differently in each part of the city.
- `goal` drives the HUD arrow and the test bot, so if the bot can finish a level, the arrow leads a player there too.

## Progression

- `WeaponProgress.build()` returns a copy of a weapon with mastery and upgrades applied. Weapon files never change.
- `ProgressTracker` awards mastery and parts, in story levels only. One swing or shot counts once.
- `Campaign` reads `data/missions/campaign.json`: the twelve levels, their goals, notes and optional objectives.
- Finishing earns one star. Meeting 2 of the 5 goals earns two stars, and 4 of 5 earns three.
- "New game" erases the campaign. Level selection replays a level and keeps everything earned.

## Hands and weapons

`WeaponGrip` is the only place that knows where a weapon is held, where the other hand goes, and where barrel, ejection port and magazine well are. Everything else reads it:

- `WeaponArt` and `GunArt` draw the weapon with the gripping hand at the origin. `HandArt` draws the hand that fits it, and the fingers of the other hand in front of it.
- `HandArt.LEFT` and `HandArt.RIGHT` hold the grips for the two directions. Neither is the mirror image of the other: facing left the hand is in front of the weapon without a thumb, facing right it is behind it, with the thumb and fingertips in front. `FigureArt.draw()` reads the direction from its transform; a node that is turned round itself passes `is_mirrored`.
- `FigureArt.faces_left` is set while somebody who faces left is painted, and is part of the key of every stored drawing. Ask for it for anything that sits on one side of a body.
- `StowedArt` draws what he carries and does not hold: on the back, at the belt, on the thigh. `PlayerVisual.get_stowed()` decides what that is.
- A mounted gun is drawn as a weapon in his hands, on the tripod that `MountedGun` draws. Its numbers are in `WeaponGrip` like those of every other gun.
- `FigureArt.reach()` bends an arm so that its hand lands on a point. `WeaponGrip.attach()` uses it to put the second hand on the weapon. Both visuals call it last, after poses have been blended, so the hand stays there while the body moves.
- `GunPose` holds the shared poses for carrying, aiming and loading. The barrel is laid on the line of the shot, and `GunPose.get_muzzle()` returns its end for the same line, so flash, bullet and drawing agree.
- What a shot hits is still decided at `Gun.SHOT_HEIGHT` and `EnemyProjectile.FLIGHT_HEIGHT`. The drawing follows the rules, never the other way round.

A new weapon needs an entry in `WeaponGrip.GRIPS`, a drawing, and for a gun a flash in `ShotEffect.FLASHES`. `suite_grips` checks all of it.

## Menus

Pages inside a menu are made when they are opened for the first time: see the getters in `main_menu.gd` and `controls_menu.gd`. Building all of them at once cost every level start 12 to 25 milliseconds.

Every screen extends `MenuScreen`. `add_submenu()` stacks one on another: the one behind is hidden, B closes only the
top one, and focus returns to the button that opened it. `add_back()` puts the way back into `_header`, above the `ScrollContainer`; never add it to `content`. `suite_progress` walks through all of them with a D-pad.

### How a page is drawn

`MenuScreen._get_scene()` describes the illustration (who, mood, pose, words, colours) and `MenuBackdrop` draws it: a shader for paper, dots and rays, a district, the person, the panel and
the balloon. Only the person is redrawn all the time. `CoverArt` is the version for the main menu. `ComicButton` letters its own `text`; what follows `"   |   "` or `":  "` becomes a tag, and a
button with `art` is a card. `InkLetters` holds the alphabet, `MenuIcons` the symbols, `CardArt` the pictures of cards. `SceneRouter.turn_page()` sweeps the colours. The controls always stand in
their final place: movement is only drawn, so input never waits for it.

## Art

Everything is drawn by code in one ink-and-flat-colour style. `Cast` holds each character's look, `Pose` the joint
angles, and `FigureArt` draws them. Pictures for story scenes are described as data in
`data/dialogue/pictures.json`. Fights, portraits and comic panels share these, so clothes and tattoos always match.
All of it goes through `InkBatch`, which offers the usual drawing calls and sends each object to the graphics card as one
mesh. Draw with `ink.draw_...()`, never directly on the node: separate polygons ran at 7 frames per second on Android.
`SceneryBlock` (streets, rooms and outdoor places) draws near the camera only; keeping them all would waste video memory.

- `ImpactEffect` has one look per weapon and kind of hit. `ImpactFeedback` decides which, and adds shake, zoom, speed lines and comic words.
- `AirLayer` and footsteps read the theme of the `SceneryBlock` Mabullet stands on, so a new place needs no wiring.
- `PromptArt` draws every `[Button]` in a hint as a key or pad button.
- "Reduced effects" removes words, chips, speed lines, zoom and air. "Performance graphics" removes the air and glows.

## Combat data

| Resource | Where | Status |
|---|---|---|
| `MeleeWeaponData`, `RangedWeaponData` | `resources/weapons/` | Built. Hold the GDD's 0–100 scores; `get_` functions convert them to real units |
| `AttackData` | Inside each melee weapon | Built. Timing, shape and multipliers of one move |
| `EnemyData`, `EnemyMove` | `resources/enemies/` | Built. One file per enemy type |
| `BossData`, `BossPhase` | `resources/enemies/street_enforcer.tres` | Built |
| `EncounterData` | `resources/encounters/` | Built. Waves, with entries per difficulty |
| `DifficultyData` | `resources/difficulty/` | Built. Easy, Medium, Hard |
| `GhostFuryData` | `resources/player/ghost_fury.tres` | Built. Gains and limits |

## Save format

JSON in `user://saves/slot_1.json`. `SaveManager.TEMPLATE` is the full list of fields: version, difficulty, level,
checkpoint, run statistics, loadout with ammunition and gauge, finished levels, parts, weapon mastery and upgrades,
notes, and scenes already seen. Fields missing from an older save get their defaults.

- Write to a temporary file, keep the previous save as `.bak`, then rename.
- On load, check the version and each field's type and range, then migrate old versions one step at a time.
- If a save cannot be read, try `.bak`. If that also fails, tell the player and keep the damaged file.
- Settings live in a separate file, so losing a save never loses the control layout.

## Main risks

| Risk | What we do about it |
|---|---|
| Phones may be slower than the PC and the emulator suggest | A Performance profile, a battery saver, and measuring on a real phone before release |
| Controllers behave differently on Android | Prompts by position for unknown pads, full remapping, and a log of tested controllers |
| A change in one place quietly breaks a fight somewhere else | Tests for every rule, a bot that finishes all levels, and recorded fights to compare |

## Naming

Files and folders use `snake_case`, classes `PascalCase`, private members a leading underscore, and
signals the past tense. One main class per file, with parameters and return values typed.

## Difficulty

`DifficultyData` is neutral by default. Easy leaves out the groups Durability, Bosses, Behaviour and Ambushes, so nothing there can change it; tests compare it
with its old values. Medium and Hard:

| | Easy | Medium | Hard |
|---|---|---|---|
| Enemy health | 1.0 | 1.7 | 2.0 |
| Boss health | 1.0 | 1.18 | 1.32 |
| Safe from a second knockdown | 1.0 | 1.3 | 1.7 |
| Quick blows until he shrugs them off | 4 | 4 | 3 |
| Fighters in the street at once | 6 | 6 | 8 |
| Last stand of a boss, shaking him off, delayed blows | no | yes | yes, more often |
| Uses your mistakes, guns keep away, attacks from both sides | no | sometimes | yes |

**Bosses** remember the last eight blows. One they have seen three times does 80% (Medium) or 70% (Hard) of its damage.

**Waves:** up to five arrive together, the rest one by one while there is room. Nobody appears within 420 pixels of Mabullet.

**Eyes:** a `Blinker` per character adds `_half` or `_shut` to the mood handed to `HeadArt`, which changes only the lids.

**Notes:** `NoteReader` shows a note as a comic page; `NoteArt` draws its picture from `data/missions/notes.json`.

## Scenery

`data/levels/scenery.json` holds everything that makes a level look and sound like itself: colours, kinds of buildings, words, the rows of the skyline, the
sounds, and `props`, the pieces that tell its story, as `[kind, x, options]`. `SceneryStyle` reads it, and every `SceneryBlock` finds the style of its level.

| Part | Job |
|---|---|
| `StreetArt`, `OutdoorArt`, `InteriorArt` | One painter for each theme. They arrange pieces; the kits draw them |
| `FacadeArt`, `ShopArt`, `WallMarks` | Houses, ground floors, and what time and people leave on walls |
| `VehicleArt`, `StreetKit`, `InteriorKit` | Vehicles, street furniture, rooms and machines |
| `SceneryFront` | A block's furniture, drawn once above all neighbouring blocks, so nothing is cut at the seams |
| `SceneryLife` | The few things that move, drawn twenty times a second and only in view. Lights that never change are painted into the front layer |
| `Backdrop` | Sky (`SkyArt`), three rows of `SkylineArt`, `FarTraffic`, and `ForegroundArt` in front |

Order from back to front (`z_index`): skyline -20 to -15, walls -4, furniture -3, life -2, fighters 0, foreground 40. A block costs nothing until the camera is near.
Foreground shapes may not reach above y 1006, where people stand; a test checks it.

A piece adds light or movement by appending an entry such as `["neon", rect, colour, flickers]` to `life`. Triangles that change every time go through
`SceneryLife._add_triangle`, because `InkBatch` would otherwise store each new shape.

## Enemy tactics

- A string is `EnemyMove.follow_up`, with `follow_up_level`, `follow_on` (always, after a hit, or while he is near) and an `alternate`. No string exceeds five blows,
  every blow is announced for at least 0.35 seconds, and recovery grows with each one.
- `EnemyData.specials` are kept for a moment: a jump, an opening, a blocked blow, or Mabullet behind him. `wits` times `DifficultyData.read_chance` decides whether he sees it.
- `MoveMemory` remembers moves (for damage) and habits (for guards and held blows).
- `EncounterDirector.pass_turn` sends the next one; `note_strike` counts blows and gives everybody a breath; `rally` lends one more turn.
- `temper` shows below 38% health: desperate, cautious or rage.
- `EnemySwingArt` gives each blow a warning and a strike pose; `IdleArt` lays small habits over the resting pose of enemies and Mabullet.
- `Enemy.get_toughness` gives people with guns only half of the extra health.

| | Easy | Medium | Hard |
|---|---|---|---|
| Enemy health | 1.0 | 1.7 | 2.0 |
| Longest string | 1 to 2 | 2 to 3 | 3 to 5 |
| Loss for each further person in a swing | 0 | 14% | 20% |
| A stale move | 100% | 85% | 72% |
| Sees through him | never | 0.35 x wits | 0.6 x wits |
| The next one follows at once | never | 30% | 50% |
| Breath after | off | 5 blows | 8 blows |
| Safety after a blow | 100% | 80% | 65% |

## Using things

`Interactable` owns an `InteractPrompt`, a balloon drawn in the world. It places itself over the thing but above Mabullet's head, and shrinks to the key when an
enemy is within 640 pixels. A press leaves a short-lived copy behind, because the thing itself may vanish at once.
`Breakable` and `LiftGate` come from `objects.json` like the rest. Enemies raise a shutter that is in their way.

`PlayerInput.interact_changed` shows and hides the touch button. Anything that is an `Interactable` gets this for free.

## Moving by touch

`TouchControls` shows either `TouchJoystick` or two `TouchArrow`, by the setting `touch_arrows`. All of them send the same actions, so nothing else in the game knows the difference.
`TouchLayout.get_actions()` lists what is on the screen in each mode.

## Ambience

`StageSound` picks a bed from the theme under Mabullet's feet and now and then plays a distant sound from the level's list. Some rooms list their own distant sounds in `ROOM_SPOTS`. Recipes are in `tools/audio/effects.js`.

## Districts

A district is a place between two sections of a level, described in `data/stages/level_XX.json`: its scenery, terrain, things, people and a list of steps. `StageScript` puts it behind the section named in `after`, builds it behind
the curtain when Mabullet arrives, plays its steps with the same building blocks the levels use (`reach`, `fight`, `talk`), and removes everything when he leaves. Only one exists at a time, so length costs no memory.
A district is a section with a checkpoint like any other; old saves keep working because the old sections kept their names. After a district the next section of the level starts as if loaded, but he keeps his wounds.

- `Waves` reads fights from lines such as `street_fighter*3 +gunman ++assassin`.
- `StageEvent` is what a place does during a fight, `PointStrike` anything that comes down on a mark, `ArrivingVan` help from outside.
- `HoldZone`, `HighItem`, `Stash`, `ChallengePost`, `MountedGun`, `RamVehicle` and `CrumblingLedge` are the things in it. `Breakable.KINDS` lists what can be smashed; `solid` ones block the way and `Level` never lets a fight reach behind them.
- `Level.is_away` and `is_visiting` stop the main list of steps while he takes a dare or looks into a side room.
- Captains are `BossData` in `resources/captains/`, put together by `tools/make_captains.gd`.

## Audio

- `AudioManager` owns the buses for music, effects, surroundings and voices, each with its own setting, below Master. Music and SFX have limiters, and blows dip the music.
- `play()` is for Mabullet and the page, `play_at()` for anything with a place: it is quieter with distance and comes from its side. `play_far()` belongs to the surroundings.
- Voices are limited. The same sound within 35 ms is one sound; `FEW_ALIKE` says how many of a kind may ring; `RANKS` says who may push out whom.
- Music has up to three layers of equal length. `intensity` brings in the second up to 0.55 and the third above 0.7.
- `CombatSounds.PEAKS` holds how long each swing takes to its loudest moment; the sound starts that much before the blow lands.
- `EnemySounds` picks sounds by build, weapon and kind of blow.
- Loudness is part of each recipe, so calls normally need no volume.
