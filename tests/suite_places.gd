extends TestSuite
## Scenery, the interaction prompt, things to smash and raise, and the sound of places.

const PLACES: Dictionary = {
	"res://scripts/art/street_art.gd": ["street", "market", "yard"],
	"res://scripts/art/outdoor_art.gd": ["rail", "factory", "refinery", "highway", "old_town", "roof", "dock", "deck", "compound", "bridge", "shaft"],
	"res://scripts/art/interior_art.gd": ["pawnshop", "warehouse", "cells", "club_hall", "ring", "foundry", "records", "corridor", "casino", "vault", "lounge", "bunker", "garage", "lobby", "penthouse"],
}
## Collects what would be drawn without sending it to a screen.
class QuietInk extends InkBatch:
	func flush() -> void:
		_texts.clear()

## Corners of all shapes in one block. More would cost too much video memory on a phone.
const MOST_CORNERS: int = 190000


func run() -> void:
	_test_styles()
	_test_blocks()
	_test_kits()
	_test_foreground()
	await _test_stages()
	await _test_prompt()
	await _test_breakables()
	await _test_gate()
	_test_sounds()


func _test_styles() -> void:
	var skies: Array = []
	var beds: Array = []
	for number: int in 12:
		var id: String = "level_%02d" % (number + 1)
		var data: Dictionary = SceneryStyle.get_data(id)
		check(data.has("backdrop") and data.has("sounds") and data.has("walls"), "%s has a look and a sound of its own" % id)
		check(data.props.size() >= 5, "%s tells a story with %d pieces" % [id, data.props.size()])
		check(not data.backdrop.sky in skies, "%s has its own sky" % id)
		skies.append(data.backdrop.sky)
		beds.append(data.sounds.bed)
		for row: Array in data.props:
			var kind: String = row[0]
			check(kind == "text" or kind in VehicleArt.KINDS or kind in StreetKit.KINDS or kind in InteriorKit.KINDS, "%s: %s can be drawn" % [id, kind])
		for name: String in ["far", "middle", "near"]:
			if data.backdrop.has(name):
				check(data.backdrop[name][0] in SkylineArt.KINDS, "%s: the %s row is known" % [id, name])
		for kind: String in SceneryStyle.get_for(id).vehicles:
			check(kind in VehicleArt.KINDS, "%s: %s can be parked" % [id, kind])
	var different: Dictionary = {}
	for bed: String in beds:
		different[bed] = true
	check(different.size() >= 8, "the levels sound different, %d beds" % different.size())
	check(Backdrop.FAR < Backdrop.MIDDLE and Backdrop.MIDDLE < Backdrop.NEAR and Backdrop.NEAR < 1.0 and Backdrop.FRONT > 1.0, "what is further away moves less")


## Paints one block the way the screen would, without a screen.
func _paint_block(path: String, theme: String, variant: int, level_id: String) -> Array:
	var block: SceneryBlock = (load(path) as GDScript).new()
	block.set("theme", theme)
	block.variant = variant
	block.style = SceneryStyle.get_for(level_id)
	block._rng.seed = variant * 7919
	var corners: Array[int] = [0]
	var ink: InkBatch = QuietInk.new()
	ink.keeps_text_on_top = true
	ink.begin(block)
	block.ink = ink
	block._paint()
	corners[0] += ink._points.size()
	var front: InkBatch = QuietInk.new()
	front.keeps_text_on_top = true
	front.begin(block)
	block.paint_front(front)
	corners[0] += front._points.size()
	var life: Array = block.life.duplicate()
	block.free()
	return [corners[0], life]


func _test_blocks() -> void:
	var paper: InkBatch = InkBatch.new()
	paper.begin(Node2D.new())
	var kinds: Dictionary = {}
	for path: String in PLACES:
		for theme: String in PLACES[path]:
			var sizes: Dictionary = {}
			for variant: int in 6:
				var seen: Array = _paint_block(path, theme, variant + 3, "level_%02d" % (variant * 2 + 1))
				sizes[seen[0]] = true
				check(seen[0] > 700 and seen[0] < MOST_CORNERS, "%s %d: drawn with %d corners" % [theme, variant, seen[0]])
				for entry: Array in seen[1]:
					kinds[entry[0]] = true
					if entry[0] != "walker":
						SceneryLife.paint(paper, entry, 1.7)
					var at: Vector2 = entry[1].position if entry[1] is Rect2 else entry[1]
					check(is_finite(at.x) and absf(at.x) < 4000.0, "%s: %s has a place" % [theme, entry[0]])
			check(sizes.size() >= 2 or theme == "highway", "%s: no two stretches are the same" % theme)
	check(kinds.size() >= 22, "%d kinds of things move or shine" % kinds.size())
	paper._canvas.free()


func _test_kits() -> void:
	var sheet: Node2D = Node2D.new()
	var ink: InkBatch = InkBatch.new()
	ink.keeps_text_on_top = true
	ink.begin(sheet)
	var life: Array = []
	for kind: String in VehicleArt.KINDS:
		for options: Dictionary in [{}, {"flip": true, "crashed": true, "hazard": true, "lights": true, "open": true, "dead": true, "loaded": true, "exhaust": true}]:
			var before: int = ink._points.size()
			VehicleArt.paint(ink, Transform2D.IDENTITY, kind, 3, options, life)
			check(ink._points.size() - before > 300, "%s has more to it than a box, %d corners" % [kind, ink._points.size() - before])
	for kind: String in StreetKit.KINDS:
		StreetKit.paint(ink, Vector2.ZERO, kind, 5, SceneryStyle.new(), {}, life)
	for kind: String in InteriorKit.KINDS:
		InteriorKit.paint(ink, Vector2.ZERO, kind, 5, {}, life)
	for entry: Array in life:
		if entry[0] != "walker":
			SceneryLife.paint(ink, entry, 0.4)
	check(life.size() > 30, "vehicles and furniture bring %d lights and movements" % life.size())
	# Writing stays readable on things that are turned round.
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(50, 0)))
	check(ink._get_text_place(Vector2(-60, 0), 120.0).determinant() > 0.0, "nothing is written backwards")
	sheet.free()


## Dark shapes near the viewer never cover the line where people fight.
func _test_foreground() -> void:
	for kind: String in ["street", "market", "yard", "works", "ruins", "roof", "harbour", "office", "casino", "bunker", "tower"]:
		var art: ForegroundArt = ForegroundArt.new()
		art.kind = kind
		art.ink.begin(art)
		art._rng.seed = hash(kind)
		for i: int in 6:
			art._piece(400.0 * i, i, Color.BLACK)
		var highest: float = 9999.0
		for point: Vector2 in art.ink._points:
			highest = minf(highest, point.y)
		check(highest >= ForegroundArt.LIMIT - 8.0, "%s: stays below the feet, %.0f" % [kind, highest])
		art.free()


func _test_stages() -> void:
	for number: int in 12:
		var id: String = "level_%02d" % (number + 1)
		SaveManager.start_new(1)
		SaveManager.begin_level(id, 1)
		var level: Level = (load("res://scenes/levels/%s.tscn" % id) as PackedScene).instantiate()
		level.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(level)
		await frames(4)
		var blocks: Array = level.find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is SceneryBlock)
		check(blocks.all(func(block: SceneryBlock) -> bool: return block.style == SceneryStyle.get_for(id)), "%s: %d blocks share its style" % [id, blocks.size()])
		check(level.find_children("*", "", true, false).any(func(node: Node) -> bool: return node is StageSound), "%s: has a sound" % id)
		check(level.has_node("FrontShapes") and (level.get_node("FrontShapes") as Parallax2D).z_index > 0, "%s: has something close to the viewer" % id)
		var actors: Node = level.get_node("Actors")
		var smash: int = actors.get_children().filter(func(node: Node) -> bool: return node is Breakable).size()
		check(smash >= 1, "%s: %d things to smash" % [id, smash])
		level.queue_free()
		get_tree().paused = false
		await frames(2)
	check(not SceneryLife.is_alarmed, "the street is calm again")


func _test_prompt() -> void:
	var stage: PlayableStage = (load("res://scenes/gameplay/movement_test.tscn") as PackedScene).instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(2)
	var item: Interactable = stage.get_node("Actors/Sign")
	get_tree().paused = false
	stage.player.respawn(Vector2(950, 860))
	await frames(40)
	var prompt: InteractPrompt = item.prompt
	check(prompt.visible and prompt.is_wanted() and is_equal_approx(prompt._open, 1.0), "the prompt pops up in reach")
	check(prompt.global_position.y < stage.player.position.y - 215.0, "above his head, %.0f" % prompt.global_position.y)
	check(prompt._get_key() == "E" and prompt._get_width() > 150.0, "with its key and its verb")
	var before: int = stage.get_node("Actors").get_child_count()
	await tap_key(KEY_E)
	check(stage.get_node("Actors").get_child_count() == before + 1, "a press is answered")
	await frames(int(InteractPrompt.PRESS_TIME * 60.0) + 8)
	check(stage.get_node("Actors").get_child_count() == before, "and the answer goes away")
	check(prompt.visible, "while the prompt comes back")
	stage.player.position.x = 2500.0
	await frames(2)
	check(prompt.visible and not prompt.is_wanted(), "leaving folds it")
	await frames(30)
	check(not prompt.visible, "away")
	for verb: String in _get_verbs():
		var kind: StringName = InteractPrompt.KINDS.get(verb.get_slice(" ", 0), &"")
		check(kind != &"" and InteractPrompt.COLORS.has(kind), "\"%s\" has a picture" % verb)
	stage.queue_free()
	await frames(2)


func _get_verbs() -> Array:
	var verbs: Dictionary = {"Raise the shutter": true, "Pick up": true}
	var pattern: RegEx = RegEx.create_from_string("verb = \"([^\"]+)\"")
	for number: int in 12:
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string("res://scenes/levels/level_%02d.tscn" % (number + 1))):
			verbs[found.get_string(1)] = true
	return verbs.keys()


var _arena: EncounterArena


func _open_arena() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	_arena = (load("res://scenes/gameplay/encounter_arena.tscn") as PackedScene).instantiate()
	add_child(_arena)
	_arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(2)
	_arena.select.hide()
	get_tree().paused = false
	GameSession.set_difficulty(1)
	for group: StringName in [Throwable.GROUP, HangingObject.GROUP, MachineTrap.GROUP, Breakable.GROUP]:
		for thing: Node in get_tree().get_nodes_in_group(group):
			thing.free()


func _spawn(offset: float) -> Enemy:
	var enemy: Enemy = _arena.director.spawn(load("res://resources/enemies/street_fighter.tres"), _arena.player.position + Vector2(offset, 0))
	enemy.is_aware = true
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.brain._cooldown = INF
	enemy.health.maximum = 900.0
	enemy.health.current = 900.0
	return enemy


func _test_breakables() -> void:
	await _open_arena()
	var player: Player = _arena.player
	for kind: StringName in Breakable.KINDS:
		player.respawn(Vector2(1500, 860))
		player.facing = 1
		_arena.place_objects(_arena.get_node("Actors"), [[String(kind), 1500 + int(Breakable.KINDS[kind].size.x * 0.5) + 60, 0]])
		var thing: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).back()
		var enemy: Enemy = _spawn(Breakable.KINDS[kind].size.x + 150.0)
		enemy.set_physics_process(false)
		var pickups: int = _count_pickups()
		var presses: int = 0
		while is_instance_valid(thing) and not thing.is_broken and presses < 12:
			presses += 1
			await tap_key(KEY_K)
			await frames(40)
		check(presses < 12, "%s: breaks after %d heavy blows" % [kind, presses])
		check(enemy.health.current < 900.0, "%s: hurts who stands behind it" % kind)
		await frames(4)
		check(_count_pickups() == pickups + int(Breakable.KINDS[kind].drop != ""), "%s: gives what it should" % kind)
		await frames(70)
		check(not is_instance_valid(thing), "%s: is gone" % kind)
		_arena.director.clear()
		for node: Node in _arena.get_node("Actors").get_children():
			if node is Pickup:
				node.free()
		await frames(2)
	# Somebody is thrown into one.
	_arena.place_objects(_arena.get_node("Actors"), [["stack", 1900, 0]])
	var stack: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).back()
	var thrown: Enemy = _spawn(200.0)
	thrown.velocity = Vector2(700, 0)
	thrown._vertical_speed = 400.0
	thrown.change_state(Enemy.State.KNOCKDOWN)
	await frames(30)
	check(not is_instance_valid(stack) or stack.is_broken, "somebody thrown into it breaks it")
	check(thrown.health.current < 900.0, "and himself")
	# Enemies do not waste them.
	_arena.place_objects(_arena.get_node("Actors"), [["booth", 2300, 0]])
	var booth: Breakable = get_tree().get_nodes_in_group(Breakable.GROUP).back()
	var hit: HitData = HitData.new()
	hit.source = thrown
	hit.kind = HitData.Kind.HEAVY
	check(booth._box.receive(hit) == Hurtbox.Result.IGNORED, "enemies leave them alone")


func _count_pickups() -> int:
	return _arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is Pickup).size()


func _test_gate() -> void:
	var player: Player = _arena.player
	_arena.director.clear()
	player.respawn(Vector2(2000, 860))
	_arena.place_objects(_arena.get_node("Actors"), [["gate", 2110, 0]])
	var gate: LiftGate = _arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is LiftGate).back()
	await frames(6)
	check(player.input.can_interact, "a shutter can be raised")
	check(Ledge.find_wall(2110.0, 0.0) == gate, "and stands in the way until then")
	await tap_key(KEY_E)
	await frames(60)
	check(gate.is_open and Ledge.find_wall(2110.0, 0.0) == null, "it opens for good")
	check(not player.input.can_interact, "and needs no more help")
	send_key(KEY_D, true)
	await frames(50)
	send_key(KEY_D, false)
	check(player.position.x > 2160.0 and player.height == 0.0, "the way is free")
	# An enemy who has to pass opens it himself.
	player.respawn(Vector2(1500, 860))
	_arena.place_objects(_arena.get_node("Actors"), [["gate", 1800, 0]])
	var second: LiftGate = _arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is LiftGate).back()
	var guard: Enemy = _spawn(500.0)
	# How soon he sets off is up to him.
	for i: int in 60:
		if second.is_open and guard.position.x < 1800.0:
			break
		await frames(10)
	check(second.is_open and guard.position.x < 1800.0, "an enemy opens it for himself, %.0f" % guard.position.x)
	# Hazards hurt the others as well, but not on Easy.
	for level: int in 2:
		_arena.director.clear()
		GameSession.set_difficulty(level)
		player.respawn(Vector2(1200, 860))
		var zone: HazardZone = HazardZone.new()
		zone.kind = "fire"
		zone.rest_time = 0.1
		zone.warning_time = 0.1
		zone.player = player
		zone.position = Vector2(1700, 860)
		_arena.get_node("Actors").add_child(zone)
		var enemy: Enemy = _spawn(500.0)
		enemy.set_physics_process(false)
		var unaware: Enemy = _spawn(510.0)
		unaware.is_aware = false
		unaware.set_physics_process(false)
		await frames(40)
		check((enemy.health.current < 900.0) == (level > 0), "level %d: fire burns enemies %s" % [level, "too" if level > 0 else "never"])
		check(unaware.health.current == 900.0, "level %d: guards on their round know where to step" % level)
		zone.free()
	GameSession.set_difficulty(1)
	_arena.queue_free()
	await frames(2)


func _test_sounds() -> void:
	for number: int in 12:
		var data: Dictionary = SceneryStyle.get_data("level_%02d" % (number + 1)).sounds
		check(AudioManager.get_sound(StringName(data.bed)) != null, "bed %s exists" % data.bed)
		for spot: String in data.spots:
			check(AudioManager.get_sound(StringName(spot)) != null, "%s can be heard" % spot)
	for bed: StringName in StageSound.ROOMS.values():
		var stream: AudioStreamWAV = AudioManager.get_sound(bed)
		check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s goes on for ever" % bed)
	for file: String in ResourceLoader.list_directory("res://resources/enemies"):
		var data: EnemyData = load("res://resources/enemies/" + file)
		if data is BossData:
			check(AudioManager.get_sound(StringName("sign_%s" % data.id)) != null, "%s announces himself" % data.id)
	for kind: StringName in Breakable.KINDS:
		check(AudioManager.get_sound(Breakable.KINDS[kind].sound) != null, "%s can be heard breaking" % kind)
	for sound: StringName in [&"glass_break", &"tyre_bounce", &"water_burst", &"shutter", &"rally", &"step_wet", &"prompt_press"]:
		check(AudioManager.get_sound(sound) != null, "%s exists" % sound)
