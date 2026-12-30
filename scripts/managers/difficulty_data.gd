class_name DifficultyData
extends Resource
## One campaign difficulty. The defaults describe a neutral game, so whatever a file leaves out changes nothing.
## Easy leaves out everything in the groups Durability, Bosses, Behaviour and Ambushes.

@export var id: StringName
@export var display_name: String
## 0 Easy, 1 Medium, 2 Hard. Encounters and boss combinations use it to add or remove content.
@export_range(0, 2) var level: int = 1
@export var enemy_damage: float = 1.0
@export var player_health: float = 1.0
## Pause between an enemy's attacks. Higher is calmer.
@export var cooldown_scale: float = 1.0
## Length of attack warnings. Higher is more readable.
@export var warning_scale: float = 1.0
## Length of the aiming before a shot, on top of `warning_scale`.
@export var aim_scale: float = 1.0
## Chance of enemies blocking and dodging.
@export var defence_scale: float = 1.0
## Longest attack combination enemies use, compared with EnemyMove.follow_up_level.
@export_range(0, 2) var combo_level: int = 1
@export var melee_slots: int = 2
@export var ranged_slots: int = 1
## Least time between two enemies starting to attack.
@export var attack_gap: float = 0.5
@export var pickup_scale: float = 1.0

@export_group("Durability")
@export var enemy_health: float = 1.0
## Stagger an enemy withstands before he is interrupted.
@export var enemy_poise: float = 1.0
## How long nothing knocks an enemy down again after he got up.
@export var fall_guard: float = 1.0
## Quick blows in a row that make someone flinch, before he shrugs off the next ones.
@export var flinches: int = 4
## Share of the usual hits someone can take in the air.
@export var juggle: float = 1.0
## Share of a swing that is lost on everyone after the second it hits. One swing cannot clear a street.
@export_range(0.0, 0.5) var crowd_loss: float = 0.0
## Damage of a move used again and again. 1 turns this off.
@export_range(0.3, 1.0) var stale_damage: float = 1.0
## Every fall makes the next one harder, by this share of the guard.
@export var fall_growth: float = 0.0
## Scales how weak somebody must be for a finisher.
@export var finish_share: float = 1.0

@export_group("Bosses")
@export var boss_health: float = 1.0
@export var boss_guard: float = 1.0
## Damage a boss still takes from a blow he has just seen several times. 1 turns this off.
@export_range(0.1, 1.0) var boss_repeat_damage: float = 1.0
## Chance that a boss holds a blow longer to catch someone who dodges too early.
@export_range(0.0, 1.0) var boss_delay_chance: float = 0.0
## Bosses throw Mabullet back when they recover from being stunned.
@export var boss_breaks_free: bool = false

@export_group("Behaviour")
## Chance that an enemy strikes at once when Mabullet reloads, swings at nothing or lifts something.
@export_range(0.0, 1.0) var punish_chance: float = 0.0
## Ranged enemies keep away from someone who comes close.
@export var keeps_distance: bool = false
## Two who strike at the same time come from both sides.
@export var pincers: bool = false
## Chance to see through what Mabullet does: jumping, repeating himself, leaving an opening.
@export_range(0.0, 1.0) var read_chance: float = 0.0
## Pause before somebody can dodge or block again. Lower is quicker.
@export var reaction_scale: float = 1.0
## Chance that the next one follows at once when a string ends.
@export_range(0.0, 1.0) var relay_chance: float = 0.0
## Chance that a string takes its other way.
@export_range(0.0, 1.0) var mixup_chance: float = 0.0
## Blows in a row after which everybody has to draw breath. 0 turns this off, for slow fights.
@export var breath_after: int = 0
## Being badly hurt changes how somebody fights.
@export var has_tempers: bool = false
## How long Mabullet is safe after a blow. Three blows in a row always give him time.
@export var mercy: float = 1.0

@export_group("Ambushes")
## Fighters who can be in the street at once. The others wait outside until there is room.
@export var most_enemies: int = 6
