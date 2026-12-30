class_name EnemyData
extends Resource
## Everything that makes one enemy type different from another.

enum Slot { MELEE, RANGED }

@export var id: StringName
@export var display_name: String
## Leave empty for the shared enemy scene. Bosses bring their own.
@export var scene: PackedScene
@export var slot: Slot = Slot.MELEE
@export var moves: Array[EnemyMove] = []

@export_group("Durability")
@export var health: float = 60.0
@export var armour: float = 0.0
## Stagger needed to interrupt it. High poise shrugs off light attacks.
@export var poise: float = 25.0
## Seconds after an opening during which it cannot be staggered again. Prevents endless stun-locks.
@export var stagger_guard: float = 0.0
## Heavy stagger the shield absorbs before it breaks. 0 means no shield.
@export var shield: float = 0.0
@export var fury_damage_scale: float = 1.0
## Hits someone of this kind can take in the air before he falls. 0 cannot be launched at all.
@export var juggle_limit: int = 6
## Seconds after getting up in which nothing knocks him down again.
@export var fall_guard: float = 2.6
@export var is_boss: bool = false
@export var shows_boss_bar: bool = false

@export_group("Movement")
@export var walk_speed: float = 170.0
@export var run_speed: float = 330.0
@export var detection_range: float = 700.0
## Distance it keeps while waiting for a turn.
@export var waiting_distance: float = 270.0

@export_group("Behaviour")
## Average pause between its attacks, before difficulty.
@export var cooldown: float = 1.6
## Length of the aiming before he fires, on top of the difficulty. Below 1 is for people who are very good with a gun.
@export var aim_scale: float = 1.0
@export_range(0, 1) var block_chance: float = 0.0
@export_range(0, 1) var dodge_chance: float = 0.0

## Moves he keeps for the right moment. See EnemyMove.answers.
@export var specials: Array[EnemyMove] = []
## How well he reads Mabullet, from 0 to 1. Multiplies the chance the difficulty gives.
@export_range(0, 1) var wits: float = 0.0
## What he does when he is badly hurt: nothing, "desperate" (faster), "cautious" (keeps away) or "rage" (hits through blows).
@export var temper: StringName
## Jumps over Mabullet to get behind him.
@export var vaults: bool = false
## Dodges with a forward roll along the ground, and rolls past Mabullet to get behind him. See EnemyRoll.
@export var rolls: bool = false
## Seconds between two calls that drive the others on. 0 never calls.
@export var rally_time: float = 0.0

@export_group("Size")
@export var color: Color = Color(0.6, 0.4, 0.3)
@export var size: float = 1.0
@export var weapon_length: float = 0.0
@export_group("Look")
## Weapon from WeaponArt. Empty means bare hands, or the default for this type.
@export var weapon: StringName
