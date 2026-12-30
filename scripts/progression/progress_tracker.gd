class_name ProgressTracker
extends Node
## Awards mastery and parts during story levels. Practice arenas have none, so nothing can be farmed there.

signal stage_reached(weapon: Resource, stage: int)

const PARTS_PER_ENEMY: int = 2
const PARTS_PER_BOSS: int = 25

var player: Player
var _last_swing: int = -1


func start(new_player: Player, director: EncounterDirector) -> void:
	player = new_player
	player.combat.hit_landed.connect(_on_hit_landed)
	director.enemy_defeated.connect(func(enemy: Enemy) -> void:
		SaveManager.data.parts = int(SaveManager.data.parts) + (PARTS_PER_BOSS if enemy.data.is_boss else PARTS_PER_ENEMY))


## One swing or shot counts once, however many enemies or pellets it involves. Takedowns always count.
func _on_hit_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT or target.team != Hurtbox.Team.ENEMY or hit.is_fury or hit.move == &"environment":
		return
	var loadout: WeaponLoadout = player.combat.loadout
	var weapon: Resource = loadout.ranged if hit.kind == HitData.Kind.RANGED else loadout.melee
	var amount: int = 0
	if hit.swing_id != _last_swing:
		_last_swing = hit.swing_id
		amount += WeaponProgress.HIT_XP
	if target.health.is_dead():
		amount += WeaponProgress.TAKEDOWN_XP
	if amount > 0 and SaveManager.add_xp(weapon.id, amount):
		loadout.rebuild()
		stage_reached.emit(weapon, WeaponProgress.get_stage(SaveManager.get_xp(weapon.id)))
