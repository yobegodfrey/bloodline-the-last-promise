extends LevelSuite
## The districts: whether their files make sense, and whether everything that can be done in them works.

const THEMES: Dictionary = {
	"street": ["street", "market", "yard"], "outdoor": ["rail", "factory", "refinery", "highway", "old_town", "roof", "dock", "deck", "compound", "bridge", "shaft"],
	"interior": ["pawnshop", "warehouse", "cells", "club_hall", "ring", "foundry", "records", "corridor", "casino", "vault", "lounge", "bunker", "garage", "lobby", "penthouse"],
	"local": ["tunnel", "kitchen", "arcade", "clinic", "chapel", "laundry", "carriage", "greenhouse", "backstage"],
}
const MACHINES: Array[String] = ["steam", "spark", "hydrant", "gate", "lamp", "engine", "sign"]
## Highest step somebody can take: a jump brings his feet this far, and hands a little further onto solid things.
const STEP_UP: float = 188.0
const EVENTS: Array[String] = ["van", "crash"]
## What the hard work of each step is, to see that no two places ask for the same.
const WORK: Array[String] = ["wreck", "hold", "switches", "captain", "sneak", "escape", "race", "chase", "use"]


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	_test_waves()
	for number: int in 12:
		_test_file("level_%02d" % (number + 1))
	_test_captains()
	await _test_flow()
	await _test_steps_are_kept()
	await _test_wreck_and_hold()
	await _test_switches_and_stash()
	await _test_dares()
	await _test_room()
	await _test_strikes_and_train()
	await _test_machines_of_war()
	await _test_planks()
	await _test_barricade()
	await _test_help_arrives()
	await _test_escape_and_race()


func _test_waves() -> void:
	var wave: EncounterWave = Waves.read_wave("street_fighter*3 +gunman ++assassin*2 -bruiser")
	check(wave.entries.size() == 4 and wave.entries[0].count == 3 and wave.entries[1].lowest_level == 1 and wave.entries[2].lowest_level == 2 and wave.entries[2].count == 2 and wave.entries[3].highest_level == 0, "a line of names becomes a wave")


# --- The files

func _test_file(id: String) -> void:
	var districts: Array = (load(StageScript.FOLDER % id) as JSON).data.districts
	check(districts.size() >= 5, "%s: %d districts" % [id, districts.size()])
	var seen: Dictionary = {}
	var themes: Dictionary = {}
	var works: Dictionary = {}
	var events: Dictionary = {}
	for district: Dictionary in districts:
		var where: String = "%s %s" % [id, district.id]
		check(not seen.has(district.id), "%s: has a name of its own" % where)
		seen[district.id] = true
		themes[str(district.blocks)] = true
		_test_place(district, where)
		var work: Array = []
		for step: Array in district.steps:
			if step[0] in WORK:
				work.append(step[0])
			for part: Variant in step:
				if part is Dictionary:
					for event: Dictionary in part.get("events", []):
						events[event.kind] = true
		works[str(work)] = true
		check(district.steps[-1][0] == "leave", "%s: ends with a way out" % where)
		check(FileAccess.file_exists("res://assets/music/%s_calm.res" % district.music), "%s: music %s" % [where, district.music])
		for room: Dictionary in district.get("rooms", []):
			_test_place(room.place, "%s %s" % [where, room.id])
			_test_verb(room.verb, where)
	check(themes.size() == districts.size(), "%s: no two districts look the same" % id)
	check(works.size() >= districts.size() - 1, "%s: nor do they ask for the same, %s" % [id, works.keys()])
	check(events.size() >= 3, "%s: the places take part in the fights, %s" % [id, events.keys()])
	check(Campaign.get_boxes(id).size() >= 5, "%s: %d strongboxes" % [id, Campaign.get_boxes(id).size()])
	var notes: Array = []
	for district: Dictionary in districts:
		for row: Array in district.get("notes", []):
			notes.append(row[0])
	check(notes == ["%s_note_4" % id] and Campaign.get_level(id).collectibles.any(func(note: Dictionary) -> bool: return note.id == notes[0]), "%s: its note is known" % id)


func _test_verb(verb: String, where: String) -> void:
	check(InteractPrompt.KINDS.has(verb.get_slice(" ", 0)), "%s: \"%s\" has a picture" % [where, verb])


func _test_place(place: Dictionary, where: String) -> void:
	var width: float = place.blocks.size() * StageScript.BLOCK
	for block: String in place.blocks:
		check(block.get_slice(":", 1) in THEMES.get(block.get_slice(":", 0), []), "%s: %s can be painted" % [where, block])
	var ledges: Array = place.get("terrain", [])
	var gaps: Array = place.get("gaps", [])
	for row: Array in ledges:
		check(row[1] - row[2] * 0.5 >= 480.0 and row[1] + row[2] * 0.5 <= width - 60.0, "%s: %s at %d stands inside" % [where, row[0], row[1]])
		check(_can_reach(row[3], row[1], row[2], ledges, []), "%s: %s at %d can be climbed" % [where, row[0], row[1]])
	for row: Array in place.get("objects", []):
		var kind: StringName = StringName(row[0])
		check(Throwable.KINDS.has(kind) or Breakable.KINDS.has(kind) or row[0] in MACHINES, "%s: there is such a thing as a %s" % [where, row[0]])
		_check_free(row[1], 0.0, ledges, gaps, "%s: %s at %d" % [where, row[0], row[1]])
	for row: Array in place.get("pickups", []):
		check(row[0] in ["health", "ammo"], "%s: pickup" % where)
		_check_free(row[1], row[3] if row.size() > 3 else 0.0, ledges, gaps, "%s: %s at %d" % [where, row[0], row[1]])
	for row: Array in place.get("stashes", []):
		_check_free(row[0], row[1], ledges, gaps, "%s: strongbox at %d" % [where, row[0]])
		check(row.size() < 3 or Breakable.KINDS.has(StringName(row[2])), "%s: its cover exists" % where)
	for row: Array in place.get("notes", []):
		_check_free(row[1], row[2] if row.size() > 2 else 0.0, ledges, gaps, "%s: note at %d" % [where, row[1]])
	for x: float in place.get("barrels", []) + place.get("guns", []):
		_check_free(x, 0.0, ledges, gaps, "%s: barrel or gun at %d" % [where, x])
	for row: Array in place.get("rams", []):
		check(row[0] in VehicleArt.KINDS and absf(row[2]) == 1.0, "%s: %s can be driven" % [where, row[0]])
	for row: Dictionary in place.get("hazards", []):
		check(row.kind in ["steam", "laser", "current", "fire", "bullets", "press"] and row.get("warning", 0.9) >= 0.7, "%s: %s is announced" % [where, row.kind])
		check(row.x - row.get("half", 80.0) > StageScript.START + 60.0, "%s: nobody starts in danger" % where)
	for row: Dictionary in gaps:
		var is_crossed: bool = row.width <= 300.0 or ledges.any(func(ledge: Array) -> bool: return ledge[3] <= STEP_UP and absf(ledge[1] - row.x) < row.width * 0.5)
		check(is_crossed, "%s: the gap at %d can be crossed" % [where, row.x])
	for row: Array in place.get("props", []):
		check(row[0] == "text" or row[0] in VehicleArt.KINDS or row[0] in StreetKit.KINDS or row[0] in InteriorKit.KINDS, "%s: %s can be drawn" % [where, row[0]])
	if place.has("challenge"):
		check(ChallengePost.RULES.has(place.challenge.rule) and place.challenge.waves.size() >= 2, "%s: the dare has a rule" % where)
		_check_free(place.challenge.x, 0.0, ledges, gaps, "%s: bell" % where)
		_test_enemies(place.challenge.waves, where)
	_test_talks(place, where)
	_test_steps(place, where, width, ledges, gaps)


func _test_enemies(lines: Array, where: String) -> void:
	for line: String in lines:
		var wave: EncounterWave = Waves.read_wave(line) if line != "" else null
		check(line == "" or not wave.entries.is_empty() and wave.entries.all(func(entry: SpawnEntry) -> bool: return entry.enemy != null and entry.count > 0 and entry.count <= 5), "%s: \"%s\" is a wave" % [where, line])
		check(line == "" or wave.entries.any(func(entry: SpawnEntry) -> bool: return entry.lowest_level == 0), "%s: \"%s\" is not empty on Easy" % [where, line])


func _test_talks(place: Dictionary, where: String) -> void:
	var used: Array = place.steps.filter(func(step: Array) -> bool: return step[0] == "talk").map(func(step: Array) -> String: return step[1])
	for scene_id: String in place.get("talks", {}):
		check(scene_id in used, "%s: scene %s is used" % [where, scene_id])
		for line: Dictionary in place.talks[scene_id]:
			check(line.text.length() <= 90, "%s %s: short enough for a panel, %d" % [where, scene_id, line.text.length()])
			check(Cast.NAMES.has(StringName(line.speaker)), "%s: speaker %s exists" % [where, line.speaker])
	for scene_id: String in used:
		check(place.get("talks", {}).has(scene_id), "%s: scene %s is written" % [where, scene_id])


func _test_steps(place: Dictionary, where: String, width: float, ledges: Array, gaps: Array) -> void:
	var known: Array = (StageScript as GDScript).source_code.split("\n")
	for step: Array in place.get("steps", []):
		check(known.any(func(line: String) -> bool: return line.begins_with('\t\t"%s":' % step[0])), "%s: %s is a step" % [where, step[0]])
		match step[0]:
			"reach", "escape", "race":
				check(step[1] > 500.0 and step[1] < width - 60.0, "%s: %d can be reached" % [where, step[1]])
			"leave", "use":
				_test_verb(step[2], where)
				_check_free(step[1], 0.0, ledges, gaps, "%s: \"%s\"" % [where, step[2]])
			"fight":
				_test_enemies(step[1], where)
				_test_options(step[2] if step.size() > 2 else {}, where, width, gaps)
			"captain":
				_test_enemies([step[1]], where)
				_test_options(step[2] if step.size() > 2 else {}, where, width, gaps)
			"wreck":
				for row: Array in step[1]:
					check(Breakable.KINDS.has(StringName(row[0])), "%s: %s can be wrecked" % [where, row[0]])
					_check_free(row[1], 0.0, ledges, gaps, "%s: %s to wreck at %d" % [where, row[0], row[1]])
				_test_enemies(step[2].waves, where)
			"hold":
				_test_enemies(step[3].waves, where)
				check(step[2] >= 14.0 and step[2] <= 32.0 and step[3].waves.size() >= 2, "%s: held for a fair time" % where)
				check(step[1] - step[3].get("half", 330.0) > 0.0 and step[1] + step[3].get("half", 330.0) < width, "%s: the marks stand inside" % where)
			"switches":
				for row: Array in step[1]:
					_check_free(row[0], row[1], ledges, gaps, "%s: switch at %d" % [where, row[0]])
					_test_verb(row[3], where)
			"sneak":
				check(step[1].size() >= 2, "%s: somebody keeps watch" % where)
				_test_enemies(step[3], where)
		for token: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(str(step[1])):
			if step[0] == "hint":
				check(TouchLayout.CONTROLS.has(StringName(token.get_string(1))), "%s: the hint for %s makes sense on touch" % [where, token.get_string(1)])


func _test_options(options: Dictionary, where: String, width: float, gaps: Array) -> void:
	for event: Dictionary in options.get("events", []):
		check(StageEvent.DEFAULTS.has(event.kind) or event.kind in EVENTS, "%s: %s can happen" % [where, event.kind])
		if event.kind in EVENTS:
			_test_enemies([event.wave], where)
	if options.has("arena"):
		check(options.arena[1] - options.arena[0] >= 900.0 and options.arena[1] <= width, "%s: the arena %s has room" % [where, options.arena])
		for gap: Dictionary in gaps:
			check(gap.x + gap.width * 0.5 <= options.arena[0] + 60.0 or gap.x - gap.width * 0.5 >= options.arena[1] - 60.0, "%s: nobody fights across the gap at %d in %s" % [where, gap.x, options.arena])
	elif not gaps.is_empty():
		check(false, "%s: a fight beside a gap needs an arena" % where)


## Things on the ground stand clear of solid things and gaps, and things higher up have something under them.
func _check_free(x: float, elevation: float, ledges: Array, gaps: Array, what: String) -> void:
	if elevation > 0.0:
		check(ledges.any(func(row: Array) -> bool: return absf(row[3] - elevation) < 1.0 and absf(row[1] - x) <= row[2] * 0.5 and _can_reach(row[3], row[1], row[2], ledges, [])), "%s stands on something that can be reached" % what)
		return
	for row: Array in ledges:
		if row.size() > 4 and row[4]:
			check(absf(row[1] - x) > row[2] * 0.5 + 24.0, "%s is not inside the %s at %d" % [what, row[0], row[1]])
	for gap: Dictionary in gaps:
		check(absf(gap.x - x) > gap.width * 0.5 + 20.0, "%s is not over the gap at %d" % [what, gap.x])


## From the ground, or from something lower close by.
func _can_reach(height: float, x: float, width: float, ledges: Array, tried: Array) -> bool:
	if height <= STEP_UP:
		return true
	for row: Array in ledges:
		var is_solid: bool = row.size() > 4 and row[4]
		if row in tried or row[3] > height or height - row[3] > STEP_UP + (130.0 if is_solid else 0.0):
			continue
		if absf(row[1] - x) <= (row[2] + width) * 0.5 + 200.0 and _can_reach(row[3], row[1], row[2], ledges, tried + [row]):
			return true
	return false


func _test_captains() -> void:
	var seen: Dictionary = {}
	for number: int in 12:
		var id: String = "level_%02d" % (number + 1)
		var found: int = 0
		for district: Dictionary in (load(StageScript.FOLDER % id) as JSON).data.districts:
			for step: Array in district.steps:
				if step[0] != "captain":
					continue
				found += 1
				var boss: BossData = Waves.get_enemy(step[1])
				check(not seen.has(boss.id), "%s: %s is met once" % [id, boss.id])
				seen[boss.id] = true
				check(boss.phases.size() == 2 and not boss.subtitle.is_empty() and not boss.defeat_line.is_empty() and boss.phases[1].line != "", "%s is presented" % boss.id)
				check(Cast.NAMES.has(boss.id) and boss.id in Cast.get_ids(), "%s has a look and a name" % boss.id)
				check(AudioManager.get_sound(StringName("sign_%s" % boss.id)) != null, "%s announces himself" % boss.id)
				for phase: BossPhase in boss.phases:
					for move: EnemyMove in phase.moves:
						var blow: EnemyMove = move
						while blow != null:
							check(blow.attack.startup >= 0.35 and blow.damage <= 20.0, "%s: every blow is announced and fair" % boss.id)
							blow = blow.follow_up
		check(found == 1, "%s: one captain, %d" % [id, found])


# --- In the game

## The stage files stay in memory while they are changed.
var _files: Dictionary = {}
var _steps: Dictionary = {}

## `is_quiet` leaves out what the district would do by itself, so that one thing can be tried at a time.
func _open(id: String, section: String, difficulty: int = 1, is_quiet: bool = true) -> void:
	level_id = id
	_files[id] = load(StageScript.FOLDER % id)
	for district: Dictionary in _files[id].data.districts:
		if district.id == section and not _steps.has(section):
			_steps[section] = district.steps
		if district.id == section:
			district.steps = [["reach", 9000000.0]] if is_quiet else _steps[section]
	SaveManager.start_new(difficulty)
	SaveManager.begin_level(id, difficulty)
	SaveManager.data.checkpoint = section
	SaveManager.save()
	await open_level()
	await _read_on()


func _read_on() -> void:
	for i: int in 300:
		await frames(1)
		if level.dialogue.is_playing():
			level.dialogue._can_skip = true
			level.dialogue.skip()
		elif i > 6:
			return


func _local(x: float) -> float:
	return level.stage._base + x


## Ends whatever fight goes on. Returns false when it takes too long.
func _clear(seconds: float = 40.0) -> bool:
	for i: int in int(seconds * 60.0):
		if not level.is_fighting:
			return true
		for enemy: Enemy in level.director.enemies.duplicate():
			enemy.queue_free()
			level.director._on_defeated(enemy)
		level.player.combat._safe_time = 1.0
		await get_tree().physics_frame
	return false


func _press_use() -> void:
	for i: int in 40:
		if level.player.input.can_interact:
			break
		await frames(1)
	await tap_key(KEY_E)


## Runs only these steps in the district that is open.
func _play(steps: Array) -> Array:
	var done: Array = [false]
	var runner: Callable = func() -> void:
		await level.stage.run(steps)
		done[0] = true
	runner.call()
	return done


## Into a district and out of it again: one place at a time, and his wounds go with him.
func _test_flow() -> void:
	await _open("level_01", "street")
	_files.level_01.data.districts[1].steps = [["reach", 9000000.0]]
	check(level.sections.find(&"arcade") == level.sections.find(&"street") + 1 and level.sections.size() == 12, "districts take their place in the level")
	check(level.sections.find(&"impound") == level.sections.find(&"courtyards") + 1, "in the order in which they are written")
	var nodes: int = level.actors.get_child_count()
	level.player.combat.health.current = 40.0
	level.stage.play(&"station", false)
	await frames(90)
	await _read_on()
	var narrow: Vector2 = level.stage.widen(Vector2(level.stage._base, level.stage._base + 900.0))
	check(narrow.x == level.stage._base and narrow.y - narrow.x >= get_viewport().get_visible_rect().size.x - 1.0, "the camera never looks past the end of a place, %s" % narrow)
	check(level.stage.is_in_district() and level.player.position.x > StageScript.BASE and level.actors.get_child_count() > nodes + 15, "a district is built when he comes")
	check(is_equal_approx(level.player.combat.health.current, 40.0 + level.player.combat.health.maximum * StageScript.REST), "he keeps his wounds, after a short rest")
	check(level.get_scenery().get_node("District").get_child_count() == 4, "with its own scenery")
	check(not level._rain.visible, "it does not rain indoors")
	level.stage.leave()
	await frames(3)
	check(level.actors.get_child_count() == nodes and not level.get_scenery().has_node("District") and level._rain.visible, "and nothing of it stays behind, %d of %d" % [level.actors.get_child_count(), nodes])
	await close_level()
	# The section after a district starts where it always did.
	await _open("level_01", "impound")
	level.player.combat.health.current = 50.0
	level._return_to(&"boss")
	await frames(100)
	check(not level.stage.is_in_district() and absf(level.player.position.x - 36000.0) < 60.0 and level.player.combat.health.current < 70.0, "back on the main way, at %.0f with %.0f" % [level.player.position.x, level.player.combat.health.current])
	await close_level()


## A defeat inside a district leads back to the last thing he finished there, not to its door.
func _test_steps_are_kept() -> void:
	await _open("level_01", "arcade")
	var steps: Array = [["objective", "Test"], ["fight", ["street_fighter"]], ["reach", 4000]]
	_files.level_01.data.districts[0].steps = steps
	var done: Array = _play(steps)
	level.player.position.x = _local(1500)
	await frames(40)
	await _clear()
	await frames(6)
	check(int(SaveManager.data.run.step) == 2 and absf(SaveManager.data.run.step_x - 1500.0) < 40.0, "a finished fight is remembered, step %d" % SaveManager.data.run.step)
	level.player.combat._safe_time = 0.0
	await close_level()
	check(SaveManager.load_save(), "after a defeat or a break")
	await open_level()
	await _read_on()
	check(level.section == &"arcade" and absf(level.player.position.x - _local(1500)) < 40.0 and not level.is_fighting and level.hud.objective == "Test", "he goes on from there")
	check(level.goal.x == _local(4000) and not done[0], "with what comes next")
	await close_level()
	_files.level_01.data.districts[0].steps = _steps.arcade


func _test_wreck_and_hold() -> void:
	await _open("level_01", "arcade")
	var done: Array = _play([["wreck", [["slots", 900], ["cargo", 1300]], {"waves": ["street_fighter"], "label": "Test"}]])
	await frames(70)
	check(level.is_fighting and level.stage.targets.size() == 2 and level.director.enemies.size() == 1, "somebody defends what has to be wrecked")
	check(level.hud._task.contains("0 of 2") and level.goal.x == level.stage.get_nearest_target().position.x, "the page says what is left and where")
	for thing: Breakable in level.stage.targets.duplicate():
		thing.smash(1.0)
	await frames(4)
	check(level.stage.targets.is_empty() and not done[0] and level.is_fighting, "whoever is left has to be beaten")
	await _clear()
	await frames(4)
	check(done[0] and not level.is_fighting and level.hud._task.is_empty(), "then it is over")
	done = _play([["hold", 1000, 2, {"half": 200, "waves": ["street_fighter"]}]])
	level.player.position.x = _local(1000)
	await frames(8)
	var zone: HoldZone = level.stage.hold_zone
	check(zone != null and zone.is_inside(), "a place to hold")
	await frames(40)
	var share: float = zone.share
	check(share > 0.2, "standing there fills the bar")
	level.player.position.x = _local(1500)
	await frames(30)
	check(is_equal_approx(zone.share, share) or zone.share - share < 0.02, "leaving stops it, and loses nothing")
	level.player.position.x = _local(1000)
	level.player.combat._safe_time = 9.0
	await frames(120)
	await _clear()
	await frames(4)
	check(done[0] and level.stage.hold_zone == null, "and then it is held")
	await close_level()


func _test_switches_and_stash() -> void:
	await _open("level_01", "station")
	var done: Array = _play([["switches", [[900, 0, "lever", "Pull the lever"], [4060, 330, "lever", "Pull the lever"]], {"label": "Power: %d of %d"}]])
	level.player.position.x = _local(900)
	await frames(10)
	await _press_use()
	await frames(6)
	check(level.hud._task == "Power: 1 of 2" and level.goal_rise == 330.0, "one lever pulled, the next is higher up")
	level.player.position.x = _local(4060)
	await frames(20)
	check(not level.player.input.can_interact, "it cannot be reached from the ground")
	level.player.height = 332.0
	await frames(12)
	check(level.player.height == 330.0 and level.player.input.can_interact, "but from beside it")
	var stash: Stash = get_tree().get_nodes_in_group(&"stashes").filter(func(box: Stash) -> bool: return box.elevation == 330.0)[0]
	stash.position.x = _local(4000)
	await _press_use()
	await frames(6)
	check(done[0], "all of them pulled")
	level.player.combat.health.current = 30.0
	level.player.position.x = stash.position.x
	var parts: int = SaveManager.data.parts
	await frames(10)
	await _press_use()
	await frames(4)
	check(stash.is_done and SaveManager.data.parts == parts + Stash.PARTS and level.player.combat.health.current > 60.0 and stash.id in SaveManager.data.collectibles, "a strongbox gives parts and strength")
	check(int(SaveManager.data.run.tally.boxes) == 1, "and is counted")
	await close_level()
	# Again: strength, but no parts.
	SaveManager.data.checkpoint = "station"
	await open_level()
	await _read_on()
	stash = get_tree().get_nodes_in_group(&"stashes").filter(func(box: Stash) -> bool: return box.elevation == 330.0)[0]
	parts = SaveManager.data.parts
	stash._on_used()
	check(SaveManager.data.parts == parts and stash.is_done, "its parts are paid once")
	# One behind loose bricks.
	await close_level()
	await _open("level_01", "arcade")
	stash = get_tree().get_nodes_in_group(&"stashes").filter(func(box: Stash) -> bool: return not box.visible)[0]
	var cover: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).filter(func(thing: Breakable) -> bool: return thing.kind == &"hollow")[0]
	check(not stash.is_enabled, "a hidden strongbox cannot be opened")
	cover.smash(1.0)
	await frames(3)
	check(stash.visible and stash.is_enabled, "until its wall comes down")
	await close_level()


func _test_dares() -> void:
	await _open("level_01", "arcade")
	var post: ChallengePost = get_tree().get_first_node_in_group(&"challenges")
	level.player.position.x = post.position.x
	await frames(10)
	var parts: int = SaveManager.data.parts
	await _press_use()
	await frames(4)
	check(level.is_away and level.is_fighting and level.countdown > 40.0, "the bell starts a dare against the clock")
	level.countdown = 0.05
	await frames(8)
	check(not level.is_fighting and not level.is_away and not post.is_won and post.is_open and SaveManager.data.parts == parts, "too slow: nothing lost, and he may try again")
	await frames(20)
	await _press_use()
	await frames(8)
	check(level.is_fighting, "the second try")
	await _clear()
	await frames(4)
	check(post.is_won and int(SaveManager.data.run.tally.dares) == 1 and SaveManager.data.parts >= parts + 30, "won: parts for it")
	check(level.section == &"arcade" and not level.stage.current.is_empty(), "and the way goes on where it was")
	await close_level()
	# Blows taken are counted.
	await _open("level_02", "back_market")
	post = get_tree().get_first_node_in_group(&"challenges")
	level.stage._dare(post, level.stage.current.challenge)
	await frames(6)
	for i: int in 4:
		var hit: HitData = HitData.new()
		hit.damage = 1.0
		level.player.combat.health.apply(hit)
	await _clear()
	await frames(4)
	check(not post.is_won and post.is_open, "too many blows lose that kind of dare")
	await close_level()


func _test_room() -> void:
	await _open("level_01", "station")
	level.player.position.x = _local(5650)
	var cover: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).filter(func(thing: Breakable) -> bool: return thing.kind == &"hollow")[0]
	await frames(6)
	check(not level.player.input.can_interact, "nobody sees the way behind the wall")
	cover.smash(1.0)
	await frames(6)
	level.reach(_local(7000))
	var door: Interactable = level.player._nearby[0]
	await _press_use()
	for i: int in 100:
		door.interacted.emit()
		await frames(1)
	check(level.is_visiting and level.player.position.x > StageScript.ROOM_BASE and level.stage.current.id == "station_shaft", "a side room")
	level.player.position.x = StageScript.ROOM_BASE + 700.0
	await frames(6)
	await frames(30)
	check(level.is_fighting, "with somebody in it")
	await _clear()
	level.player.position.x = StageScript.ROOM_BASE + StageScript.BLOCK - 240.0
	await frames(8)
	await _press_use()
	await frames(110)
	check(not level.is_visiting and not level.is_away and absf(level.player.position.x - _local(5650)) < 30.0 and level.stage.current.id == "station", "and back to where he left")
	check(level.get_scenery().find_children("District*", "", false, false).size() == 1, "the room is gone")
	await close_level()


func _test_strikes_and_train() -> void:
	await _open("level_01", "station")
	var player: Player = level.player
	level._set_battlefield(level.get_area())
	for kind: StringName in PointStrike.KINDS:
		player.position.x = _local(900)
		await frames(3)
		player.combat._safe_time = 0.0
		player.combat.health.refill()
		var enemy: Enemy = level.director.spawn(load("res://resources/enemies/bruiser.tres"), Vector2(_local(930), 0))
		enemy.wake_up()
		enemy.set_physics_process(false)
		var strike: PointStrike = PointStrike.drop(level.actors, kind, player.position.x, player)
		var before: float = enemy.health.current
		await frames(int(PointStrike.KINDS[kind].warning * 60.0) - 6)
		check(player.combat.health.current == player.combat.health.maximum, "%s: warns first" % kind)
		await frames(12)
		check(player.combat.health.current < player.combat.health.maximum and enemy.health.current < before, "%s: hurts whoever is under it, friend or foe" % kind)
		level.director.clear()
		await frames(50)
		check(not is_instance_valid(strike), "%s: leaves nothing behind" % kind)
	# The train.
	for height: float in [0.0, 130.0]:
		player.respawn(Vector2(_local(1500 if height > 0.0 else 2000), 0))
		player.height = height
		await frames(4)
		player.combat._safe_time = 0.0
		level.send_rolling("train", true, 1500.0)
		await frames(170)
		check((player.combat.health.current < player.combat.health.maximum) == (height == 0.0), "a train %s" % ("runs over whoever stands on the rails" if height == 0.0 else "passes below the platform"))
		for node: Node in level.actors.get_children():
			if node is RollingHazard:
				node.free()
	await close_level()


func _test_machines_of_war() -> void:
	await _open("level_05", "picket_line")
	var player: Player = level.player
	level._set_battlefield(level.get_area())
	var gun: MountedGun = get_tree().get_first_node_in_group(&"mounted_guns")
	player.position.x = gun.position.x
	player.facing = 1
	await frames(10)
	await _press_use()
	await frames(6)
	check(player.state_machine.is_in(&"Mount") and gun.is_manned, "he mans the gun")
	var enemy: Enemy = level.director.spawn(load("res://resources/enemies/bruiser.tres"), Vector2(gun.position.x + 600, 0))
	enemy.wake_up()
	enemy.set_physics_process(false)
	var before: float = enemy.health.current
	send_key(KEY_I, true)
	await frames(60)
	check(gun.rounds < MountedGun.BELT - 5 and enemy.health.current < before - 80.0, "it mows down who stands ahead, %d rounds left" % gun.rounds)
	send_key(KEY_I, false)
	send_key(KEY_A, true)
	await frames(4)
	send_key(KEY_A, false)
	check(gun.facing == -1 and player.facing == -1, "and turns with him")
	await tap_key(KEY_L)
	await frames(4)
	check(not player.state_machine.is_in(&"Mount") and not gun.is_manned, "a roll leaves it")
	level.director.clear()
	await close_level()
	await _open("level_01", "impound")
	player = level.player
	level._set_battlefield(level.get_area())
	var ram: RamVehicle = level.actors.get_children().filter(func(node: Node) -> bool: return node is RamVehicle)[0]
	enemy = level.director.spawn(load("res://resources/enemies/street_fighter.tres"), Vector2(ram.position.x + 500, 0))
	enemy.wake_up()
	enemy.set_physics_process(false)
	before = enemy.health.current
	ram.start()
	await frames(80)
	check(enemy.health.current < before - 60.0 or enemy.health.is_dead(), "a forklift with nobody in it runs people over")
	await frames(120)
	check(not is_instance_valid(ram), "and blows up in the end")
	await close_level()


func _test_planks() -> void:
	await _open("level_02", "washing_roofs")
	var player: Player = level.player
	var plank: CrumblingLedge = get_tree().get_nodes_in_group(&"crumbling")[0]
	player.position.x = plank.position.x
	player.height = plank.height + 20.0
	await frames(12)
	check(player.height == plank.height and int(SaveManager.data.run.tally.get("slips", 0)) == 0, "planks carry him over the gap")
	await frames(int(CrumblingLedge.HOLDS * 60.0) + 40)
	check(int(SaveManager.data.run.tally.get("slips", 0)) == 1 and player.height == 0.0, "but not for long")
	await frames(int(CrumblingLedge.GONE * 60.0))
	check(plank.is_whole() and Ledge.find_floor(plank.position.x, 400.0) == plank.height, "and they come back")
	await close_level()


func _test_barricade() -> void:
	await _open("level_01", "arcade")
	level.place_objects(level.actors, [["barricade", _local(1000), 0]])
	await frames(3)
	var wall: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).filter(func(thing: Breakable) -> bool: return thing.kind == &"barricade")[0]
	level.player.position.x = _local(800)
	send_key(KEY_D, true)
	await frames(20)
	await tap_key(KEY_SPACE)
	await frames(50)
	check(level.player.position.x < _local(1000), "nobody runs or jumps past a barricade")
	send_key(KEY_D, false)
	check(level._keep_in_front_of_walls(Vector2(_local(0), _local(3000))).y == wall.position.x, "and no fight reaches behind it")
	for i: int in 6:
		if is_instance_valid(wall) and not wall.is_broken:
			await tap_key(KEY_K)
			await frames(40)
	await frames(4)
	send_key(KEY_D, true)
	await frames(50)
	send_key(KEY_D, false)
	check(level.player.position.x > _local(1040), "until it is broken down")
	await close_level()


func _test_help_arrives() -> void:
	await _open("level_01", "impound")
	for kind: String in ["van", "crash"]:
		var done: Array = _play([["fight", ["street_fighter*3"], {"events": [{"kind": kind, "wave": "knifer*2", "left": 1}]}]])
		await frames(30)
		check(level.director.enemies.size() == 3, "%s: a fight of three" % kind)
		for enemy: Enemy in level.director.enemies.slice(0, 2):
			enemy.queue_free()
			level.director._on_defeated(enemy)
		await frames(3)
		check(level.director.count_left() == 3, "%s: help is on its way, %d" % [kind, level.director.count_left()])
		var last: Enemy = level.director.enemies[0]
		last.queue_free()
		level.director._on_defeated(last)
		level.player.combat._safe_time = 9.0
		await frames(130)
		check(level.is_fighting and level.director.enemies.size() == 2 and level.director.expected == 0, "%s: and the fight waits for it" % kind)
		await _clear()
		await frames(3)
		check(done[0], "%s: until all are beaten" % kind)
	await close_level()


func _test_escape_and_race() -> void:
	await _open("level_03", "drain", 1, false)
	check(level.actors.get_children().any(func(node: Node) -> bool: return node is FireFront and node.kind == "water" and node.is_running), "the water comes")
	level.player.combat._safe_time = 0.0
	await frames(240)
	check(level.player.combat.health.current < level.player.combat.health.maximum, "and hurts whoever waits for it")
	await close_level()
	await _open("level_05", "rolling_mill")
	_play([["race", 3000, 5, "BOILER"]])
	await frames(5)
	check(level.countdown > 5.0 and level.hud.timer > 5.0 and level.hud.countdown_word == "BOILER", "a race against the clock")
	level.countdown = 0.02
	await frames(20)
	check(level._defeat_wait > 0.0, "too slow, and it starts again from the checkpoint")
	await close_level()
