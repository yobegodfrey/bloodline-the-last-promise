extends LevelSuite
## Takes a fingerprint of a fight: where everybody stands, how they are and what they do, in every frame. With the same luck, two
## versions of the code that play exactly alike leave the same numbers. Not part of the full run: it proves that a change which
## should change nothing did change nothing. run_tests.gd -- trace_04_hard_round_one~2, then compare the output of both versions.
## It also reports the processor time of a frame.

const LENGTH: int = 90 * 60
const NAMES: Array[String] = ["easy", "medium", "hard"]
const STEP: int = 600

var _luck: int = 0
var _frame: int = 0


## New luck at the start of every frame, always the same. Pictures draw random numbers, too, and not always equally many.
func _physics_process(_delta: float) -> void:
	if _luck > 0:
		_frame += 1
		seed(_luck * 100000 + _frame)


func run() -> void:
	var parts: PackedStringArray = suite_name.split("_", true, 3)
	level_id = "level_%s" % parts[1]
	var difficulty: int = NAMES.find(parts[2])
	var section: String = parts[3].get_slice("~", 0)
	SettingsManager.set_value(&"hit_stop", false)
	_silence()
	SaveManager.start_new(difficulty)
	SaveManager.begin_level(level_id, difficulty)
	SaveManager.data.checkpoint = section
	SaveManager.save()
	await open_level()
	for node: Node in level.find_children("*", "", true, false):
		if node is CombatVoices:
			node.free()
	seed(11 + int(parts[3].get_slice("~", 1)))
	Dismemberment.rng.seed = 5
	process_physics_priority = -1000
	_luck = 11 + int(parts[3].get_slice("~", 1))
	bot = LevelBot.new()
	bot.skill = 0.8
	add_child(bot)
	_follow()
	var print_: int = 0
	var spent: float = 0.0
	var worst: float = 0.0
	var marks: PackedStringArray = []
	var last: int = Time.get_ticks_usec()
	for frame: int in LENGTH:
		await get_tree().physics_frame
		if level.section != StringName(section) or level.is_finished or _wants_restart:
			break
		print_ = hash([print_, _get_state()])
		var now: int = Time.get_ticks_usec()
		if frame > 120:
			spent += now - last
			worst = maxf(worst, now - last)
		last = Time.get_ticks_usec()
		if frame % STEP == STEP - 1:
			marks.append("%08x" % print_)
	check(not marks.is_empty(), "%s: something was played" % suite_name)
	print("TRACE %s %s last %08x" % [suite_name, " ".join(marks), print_])
	print("COST %s %.3f ms a frame, worst %.1f ms, %d nodes, %.1f MB" % [suite_name, spent / 1000.0 / maxf(marks.size() * STEP, 1.0), worst / 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


## Whether a sound still rings depends on the clock of the computer, and with it how many random numbers are drawn. Words over
## blows are timed by the same clock.
func _silence() -> void:
	SettingsManager.set_value(&"voice_volume", 0.0)
	AudioManager._to_warm.clear()
	for file: String in ResourceLoader.list_directory(AudioManager.SOUND_FOLDER):
		AudioManager._takes[StringName(file.trim_suffix(".res"))] = []
	ImpactEffect._next_word = 1 << 60


func _get_state() -> Array:
	var player: Player = level.player
	var state: Array = [
		player.position, player.velocity, player.height, player.facing, player.state_machine.current.name, player.combat.health.current, player.combat.fury.gauge, player.combat.combo.count,
		player.combat.loadout.melee.id, player.combat.loadout.get_magazine(), player.visual.animation,
	]
	for enemy: Enemy in level.director.enemies:
		state.append([enemy.data.id, enemy.position, enemy.velocity, enemy.height, enemy.facing, enemy.state, enemy.health.current, enemy.attack.starts])
	for node: Node in level.get_node("Actors").get_children():
		if node is EnemyProjectile or node is Throwable or node is RollingHazard or node is EnemyGrenade:
			state.append(node.position)
	return state
