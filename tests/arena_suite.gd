class_name ArenaSuite
extends TestSuite
## Shared setup for suites that fight in the test arena.

const SPOT: Vector2 = Vector2(700, 820)

var arena: Node
var player: Player
var combat: PlayerCombat
var plain: TrainingDummy
var armoured: TrainingDummy
var sparring: TrainingDummy
var boss: TrainingDummy


func load_arena() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	arena = (load("res://scenes/gameplay/combat_arena.tscn") as PackedScene).instantiate()
	add_child(arena)
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	player = arena.player
	combat = player.combat
	plain = arena.get_node("Actors/Plain")
	armoured = arena.get_node("Actors/Armoured")
	sparring = arena.get_node("Actors/Sparring")
	boss = arena.get_node("Actors/Boss")
	arena.set_attacks(false)
	combat.gun.spread_scale = 0.0
	await frames(2)


## Puts the player at SPOT facing right with one target in front and everyone else far away.
func setup(target: TrainingDummy, distance: float = 110.0, depth: float = 0.0) -> void:
	for dummy: TrainingDummy in [plain, armoured, sparring, boss]:
		dummy._home = Vector2(3400, 1010)
		dummy.reset()
	target.position = SPOT + Vector2(distance, depth)
	target._home = target.position
	player.respawn(SPOT)
	player.facing = 1
	combat._safe_time = 0.0
	combat.loadout.refill()
	combat.fury.gauge = 0.0
	combat.fury._last_gain.clear()
	combat.gun._cooldown = 0.0
	await frames(2)


func equip_melee(id: StringName) -> void:
	while combat.loadout.melee.id != id:
		combat.loadout.cycle_melee()


func equip_ranged(id: StringName) -> void:
	while combat.loadout.ranged.id != id:
		combat.loadout.cycle_ranged()


func lost(dummy: TrainingDummy) -> float:
	return dummy.health.maximum - dummy.health.current


func state() -> StringName:
	return player.state_machine.current.name


func wait_for(state_name: StringName, limit: int = 240) -> bool:
	for i: int in limit:
		if state() == state_name:
			return true
		await frames(1)
	return false


func strike(damage: float, knocks_down: bool = false, from: Node2D = plain) -> Hurtbox.Result:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.knocks_down = knocks_down
	hit.can_parry = true
	hit.source = from
	return combat.hurtbox.receive(hit)
