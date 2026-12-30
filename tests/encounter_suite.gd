class_name EncounterSuite
extends TestSuite
## Shared setup for suites that use the encounter arena, including fights played by a bot.

const SPOT: Vector2 = Vector2(1500, 860)
const TIME_LIMIT: int = 60 * 240

var arena: EncounterArena
var player: Player
var director: EncounterDirector


func load_arena() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	arena = (load("res://scenes/gameplay/encounter_arena.tscn") as PackedScene).instantiate()
	add_child(arena)
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	player = arena.player
	director = arena.director
	await frames(2)


## Rule tests must not depend on a barrel that happens to stand nearby.
func remove_barrels() -> void:
	for group: StringName in [Throwable.GROUP, HangingObject.GROUP, MachineTrap.GROUP, Breakable.GROUP]:
		for thing: Node in get_tree().get_nodes_in_group(group):
			thing.free()
	arena.get_node("Actors/BarrelA").free()
	arena.get_node("Actors/BarrelB").free()


func get_enemy(id: String) -> EnemyData:
	return load("res://resources/enemies/%s.tres" % id)


func get_encounter(id: String) -> EncounterData:
	return load("res://resources/encounters/%s.tres" % id)


## Clears the arena and places one enemy near the player, already fighting but with no turn to attack.
func place(id: String, offset: Vector2 = Vector2(110, 0), level: int = 1) -> Enemy:
	GameSession.set_difficulty(level)
	arena.select.hide()
	get_tree().paused = false
	arena._result_wait = 0.0
	director.clear()
	player.respawn(SPOT)
	player.facing = 1
	player.combat._safe_time = 0.0
	player.combat.fury.gauge = 0.0
	player.combat.fury._last_gain.clear()
	player.combat.loadout.refill()
	director._gap_left = INF
	var enemy: Enemy = director.spawn(get_enemy(id), SPOT + offset)
	enemy.face_player()
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.brain._react_cooldown = INF
	await frames(1)
	return enemy


func strike(enemy: Enemy, damage: float, stagger: float = 0.0, extra: Dictionary = {}) -> Hurtbox.Result:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.stagger = stagger
	hit.source = player
	for key: String in extra:
		hit.set(key, extra[key])
	return enemy.hurtbox.receive(hit)


## Lets the bot play a whole encounter. Returns what happened.
func play(encounter: EncounterData, level: int, skill: float, seed_value: int) -> Dictionary:
	GameSession.set_difficulty(level)
	seed(seed_value)
	var result: Dictionary = {"seconds": 0.0, "won": false, "crowded": 0, "shortest": 9.0, "health": 0.0}
	arena.begin(encounter)
	var bot: FightBot = FightBot.new()
	bot.stage = arena
	bot.director = director
	bot.skill = skill
	add_child(bot)
	var limit: int = GameSession.difficulty.melee_slots + GameSession.difficulty.ranged_slots
	for i: int in TIME_LIMIT:
		await get_tree().physics_frame
		var attacking: int = 0
		for enemy: Enemy in director.enemies:
			if enemy.is_attacking():
				attacking += 1
				result.shortest = minf(result.shortest, enemy.attack.warning_time)
		if attacking > limit:
			result.crowded += 1
		if not director.is_running() or player.combat.health.is_dead():
			result.won = not player.combat.health.is_dead()
			result.seconds = i / 60.0
			break
	result.health = player.combat.health.current / player.combat.health.maximum
	bot.release()
	bot.queue_free()
	await frames(2)
	return result
