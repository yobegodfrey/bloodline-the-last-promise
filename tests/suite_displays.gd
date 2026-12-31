extends LevelSuite
## The displays over the game are only drawn again when something on them has changed. Nothing old may ever stay on them.


## Display -> fingerprint of what is on the screen, how often it rested, and how often that was wrong.
var _shown: Dictionary = {}
var _stood: Dictionary = {}
var _wrong: Dictionary = {}
## What has to be on the screen after this frame, and how often each was drawn.
var _due: Dictionary = {}
var _draws: Dictionary = {}
var _draws_before: Dictionary = {}


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	await _test_quiet_huds()
	await _test_every_change()


## What would be drawn, instead of drawing it: shapes, colours and words.
class Recorder extends InkBatch:
	var words: Array = []

	func draw_string(_font: Font, at: Vector2, text: String, _alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, size: int = 16, color: Color = Color.WHITE) -> void:
		words.append([_place * at, text, width, size, color])

	func draw_string_outline(_font: Font, at: Vector2, text: String, _alignment: HorizontalAlignment, width: float, size: int, outline: int, color: Color) -> void:
		words.append([_place * at, text, width, size, outline, color])


func _record(hud: Control) -> int:
	var before: InkBatch = hud.ink
	var recorder: Recorder = Recorder.new()
	recorder.begin(hud)
	hud.ink = recorder
	hud._paint()
	hud.ink = before
	return hash([recorder._points, recorder._colors, recorder.words])


## Whenever one of them stands still, drawing it anew
## has to give exactly what is on the screen already.
func _test_quiet_huds() -> void:
	level_id = "level_04"
	SaveManager.start_new(1)
	SaveManager.begin_level(level_id, 1)
	SaveManager.data.checkpoint = "lockers"
	await open_level()
	seed(3)
	bot = LevelBot.new()
	bot.skill = 0.8
	add_child(bot)
	_follow()
	var huds: Array[Control] = []
	for node: Node in level.find_children("*", "Control", true, false):
		if node is CombatHud or node is LevelHud or node is EncounterHud:
			huds.append(node)
	check(huds.size() == 3, "all three displays are there")
	for hud: Control in huds:
		_stood[hud] = 0
		_wrong[hud] = 0
		hud.draw.connect(func() -> void:
			_shown[hud] = _record(hud)
			_draws[hud] = _draws.get(hud, 0) + 1)
	# After the displays have made up their minds in the same frame.
	process_priority = 1000
	await frames(50 * 60)
	set_process(false)
	for hud: Control in huds:
		var name_: String = (hud.get_script() as GDScript).get_global_name()
		check(_wrong[hud] == 0, "%s never shows anything old, but %d times" % [name_, _wrong[hud]])
		check(_stood[hud] > 40, "%s rests when there is nothing new, %d times" % [name_, _stood[hud]])
	bot.release()
	bot.free()
	_shown.clear()
	_due.clear()
	await close_level()


## In a quiet moment every single thing that is shown is changed by itself. In the practice arena, where no story interrupts.
func _test_every_change() -> void:
	var arena: EncounterArena = (load("res://scenes/gameplay/encounter_arena.tscn") as PackedScene).instantiate()
	add_child(arena)
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	arena.select.hide()
	arena.director.clear()
	get_tree().paused = false
	var hud: CombatHud = arena.find_children("*", "Control", true, false).filter(func(node: Node) -> bool: return node is CombatHud)[0]
	hud.draw.connect(func() -> void: _shown[hud] = _record(hud))
	arena.get_node("Hud").show()
	var combat: PlayerCombat = arena.player.combat
	await frames(240)
	var changes: Dictionary = {
		"a round": func() -> void: combat.loadout._magazines[combat.loadout.ranged.id] -= 1, "the reserve": func() -> void: combat.loadout._reserves[combat.loadout.ranged.id] -= 1,
		"the blade": func() -> void: combat.loadout.cycle_melee(), "the gun": func() -> void: combat.loadout.cycle_ranged(), "fury": func() -> void: combat.fury.gauge = 21.0,
		"health": func() -> void: combat.health.current -= 13.0, "the size": func() -> void: SettingsManager.set_value(&"hud_scale", 1.15), "a counter": func() -> void: combat._counter_time = 0.5,
		"no weapons": func() -> void: combat.is_armed = false, "a locked weapon": func() -> void: arena.player.state_machine.change_to(&"Reload"),
	}
	for what: String in changes:
		combat.is_armed = true
		await frames(150)
		check(hud._drawn != 0, "it is quiet before %s changes" % what)
		var before: int = _shown[hud]
		changes[what].call()
		await frames(5)
		check(_shown[hud] != before, "%s is seen at once" % what)
	arena.queue_free()
	await frames(2)


## Every display decides in every other frame whether to draw. What it would draw at that moment is noted, and must be on the
## screen when the frame is over, whether it was drawn again or left alone.
func _process(_delta: float) -> void:
	for hud: Control in _due:
		_wrong[hud] += int(_due[hud] != _shown[hud])
		_stood[hud] += int(_draws.get(hud, 0) == _draws_before[hud])
	_due.clear()
	for hud: Control in _shown:
		if get_tree().paused or not hud.is_visible_in_tree() or Engine.get_process_frames() % 2 != (0 if hud is CombatHud else 1):
			continue
		_due[hud] = _record(hud)
		_draws_before[hud] = _draws.get(hud, 0)
