class_name StageScript
extends Node
## Plays the districts of a level: places of their own between its sections, each described in data/stages/<level>.json.
## A district is built behind the curtain when Mabullet comes to it and taken down when he leaves, so however long a level
## gets, only one of them ever exists. The words a district can use are listed in documentation/level_design.md.

signal step_started(step: Array)

const FOLDER: String = "res://data/stages/%s.json"
## Districts stand far beyond everything in the level's own scene, each at its own place.
const BASE: float = 100000.0
const SPACING: float = 20000.0
const ROOM_BASE: float = 400000.0
const BLOCK: float = 1600.0
const START: float = 420.0
const PAINTERS: Dictionary = {
	"street": "res://scripts/art/street_art.gd", "outdoor": "res://scripts/art/outdoor_art.gd", "interior": "res://scripts/art/interior_art.gd", "local": "res://scripts/art/local_art.gd",
}
const INTERACTABLE: PackedScene = preload("res://scenes/gameplay/interactable.tscn")
const BARREL: PackedScene = preload("res://scenes/gameplay/explosive_barrel.tscn")
## Work after which the way there is remembered, so that a defeat never costs more than one fight.
const WORK: Array[String] = ["fight", "captain", "wreck", "hold", "switches", "sneak", "escape"]
## Between two places he catches his breath.
const REST: float = 0.15
## Seconds between two groups while a place has to be held or wrecked.
const PRESS_PAUSE: float = 2.2
const PRESS_LEFT: int = 1

var level: Level
var districts: Array = []
## The district he is in, or empty.
var current: Dictionary = {}
## What he has to strike, for the arrow and for the test bot.
var targets: Array[Breakable] = []
## Where he has to stay, or null.
var hold_zone: HoldZone

var _base: float = 0.0
var _made: Array[Node] = []
var _scenery: Node2D
var _had_rain: bool = false
var _had_shade: bool = false
var _old_ambience: StringName = &""
var _old_volume: float = 0.0


func start(new_level: Level) -> void:
	level = new_level
	var path: String = FOLDER % level.level_id
	if ResourceLoader.exists(path):
		districts = (load(path) as JSON).data.districts
	for district: Dictionary in districts:
		for scene_id: String in district.get("talks", {}):
			level.dialogue.scenes["%s.%s" % [district.id, scene_id]] = district.talks[scene_id]


## Puts every district behind the section it follows. Several behind the same one keep the order of the file.
func add_sections(sections: Array[StringName]) -> void:
	for district: Dictionary in districts:
		var at: int = sections.find(StringName(district.after))
		if at < 0:
			push_error("%s follows %s, which does not exist" % [district.id, district.after])
			continue
		while at + 1 < sections.size() and find(sections[at + 1]).get("after", "") == district.after:
			at += 1
		sections.insert(at + 1, StringName(district.id))


func find(section: StringName) -> Dictionary:
	for district: Dictionary in districts:
		if StringName(district.id) == section:
			return district
	return {}


func is_in_district() -> bool:
	return not current.is_empty()


func play(section: StringName, is_loading: bool) -> void:
	var district: Dictionary = find(section)
	if not is_loading:
		await SceneRouter.cover()
	leave()
	_old_ambience = AudioManager.ambience
	_old_volume = AudioManager.ambience_volume
	_enter(district, BASE + districts.find(district) * SPACING)
	var first: int = 0
	if is_loading:
		first = clampi(int(SaveManager.data.run.step), 0, district.steps.size() - 1)
		level.player.respawn(Vector2(_base + (START if first == 0 else clampf(SaveManager.data.run.step_x, 80.0, district.blocks.size() * BLOCK - 80.0)), Ledge.PLANE_Y))
	else:
		_put_down(_base + START)
		level.player.combat.health.heal(level.player.combat.health.maximum * REST)
	level.camera.snap()
	if not is_loading:
		SceneRouter.uncover()
	AudioManager.play_music(StringName(district.get("music", "street")))
	if district.has("ambience"):
		AudioManager.play_ambience(StringName(district.ambience[0]), district.ambience[1])
	else:
		AudioManager.stop_ambience()
	_catch_up(district.steps, first)
	await run(district.steps, false, first)
	level.goal = Vector2.ZERO


## What the camera may show while he is kept in a small part of a district: at least a whole screen, but nothing beyond
## the ends of the place.
func widen(area: Vector2) -> Vector2:
	if current.is_empty():
		return area
	var missing: float = get_viewport().get_visible_rect().size.x - (area.y - area.x)
	if missing <= 0.0:
		return area
	var end: float = _base + current.blocks.size() * BLOCK
	var from: float = clampf(area.x - missing * 0.5, _base, maxf(end - (area.y - area.x) - missing, _base))
	return Vector2(from, from + area.y - area.x + missing)


## Runs a list of steps, one after the other. While he is somewhere beside the way, the way waits.
func run(steps: Array, is_beside: bool = false, first: int = 0) -> void:
	for i: int in range(first, steps.size()):
		var step: Array = steps[i]
		while level.is_away or level.is_visiting and not is_beside:
			await level.ticked
		step_started.emit(step)
		await _do(step)
		if not is_beside and step[0] in WORK and i + 1 < steps.size() and not level.player.combat.health.is_dead():
			level.save_step(i + 1, level.player.position.x - _base)


## What earlier steps have left behind: the objective, the music and the light.
func _catch_up(steps: Array, first: int) -> void:
	var objective: Array = []
	for step: Array in steps.slice(0, first):
		if step[0] == "objective":
			objective = step
		elif step[0] == "music":
			AudioManager.play_music(StringName(step[1]))
		elif step[0] == "dark":
			level.darkness.is_dark = step[1]
	if not objective.is_empty():
		level.hud.set_objective(objective[1])


## Takes the current place down. The curtain has to be closed.
func leave() -> void:
	if current.is_empty():
		return
	level.director.clear()
	_clear_nodes(BASE)
	_scenery.free()
	_scenery = null
	level.get_node("Weather/Rain").visible = _had_rain
	level.get_node("Weather/Shade").visible = _had_shade
	if _old_ambience != &"":
		AudioManager.play_ambience(_old_ambience, _old_volume)
	current = {}
	targets.clear()
	hold_zone = null
	level.district_outfit = &""
	level.countdown = 0.0
	level.hud.clear_task()


## Everything that was put there or has dropped there since.
func _clear_nodes(from: float) -> void:
	for node: Node in level.actors.get_children():
		if node is Node2D and not node is Player and not node is Companion and node.position.x > from - BLOCK:
			node.free()
	_made.clear()


func _put_down(x: float) -> void:
	var player: Player = level.player
	player.position = Vector2(x, Ledge.PLANE_Y)
	player.height = 0.0
	player.vertical_speed = 0.0
	player.velocity = Vector2.ZERO
	player.input.clear()
	player.state_machine.change_to(&"Ground")


# --- Building a place

func _enter(district: Dictionary, base: float) -> void:
	current = district
	_base = base
	level.district_outfit = StringName(district.get("outfit", ""))
	var rain: CanvasItem = level.get_node("Weather/Rain")
	var shade: CanvasItem = level.get_node("Weather/Shade")
	_had_rain = rain.visible
	_had_shade = shade.visible
	rain.visible = _had_rain and not district.get("inside", false)
	shade.visible = _had_shade and not district.get("inside", false)
	_scenery = _build_scenery(district, base)
	_build_things(district, base)
	level.set_area(base, base + district.blocks.size() * BLOCK)


func _build_scenery(district: Dictionary, base: float) -> Node2D:
	var scenery: Node2D = Node2D.new()
	scenery.name = "District"
	level.get_scenery().add_child(scenery)
	scenery.global_position = Vector2(base, 0.0)
	var own: SceneryStyle = SceneryStyle.get_for(level.level_id).copy(district.get("style", {}))
	own.props = district.get("props", []).map(func(row: Array) -> Array: return [row[0], float(row[1]) + base, row[2] if row.size() > 2 else {}])
	for i: int in district.blocks.size():
		var parts: PackedStringArray = String(district.blocks[i]).split(":")
		var block: SceneryBlock = (load(PAINTERS[parts[0]]) as GDScript).new()
		block.set(&"theme", parts[1])
		block.variant = int(district.get("variant", 100)) + i
		block.position.x = i * BLOCK
		scenery.add_child(block)
		block.style = own
	return scenery


func _build_things(district: Dictionary, base: float) -> void:
	var before: Array[Node] = level.actors.get_children()
	var player: Player = level.player
	# Order counts: whatever lies on a ledge looks for it.
	for row: Array in district.get("terrain", []):
		var ledge: Ledge = CrumblingLedge.new() if row[0] == "planks" else Ledge.new()
		ledge.kind = StringName(row[0])
		ledge.width = row[2]
		ledge.height = row[3]
		ledge.is_solid = row[4] if row.size() > 4 else false
		ledge.position.x = base + row[1]
		if ledge is CrumblingLedge:
			ledge.player = player
		level.actors.add_child(ledge)
	for row: Dictionary in district.get("gaps", []):
		var gap: Gap = Gap.new()
		gap.width = row.width
		gap.kind = row.get("kind", "alley")
		gap.player = player
		gap.fell.connect(level.on_fell)
		_scenery.add_child(gap)
		gap.position.x = row.x
	for row: Dictionary in district.get("platforms", []):
		var platform: MovingPlatform = MovingPlatform.new()
		platform.position.x = row.x
		platform.travel = row.travel
		platform.half_width = row.get("half", 190.0)
		platform.player = player
		_scenery.add_child(platform)
	for row: Dictionary in district.get("hazards", []):
		level.actors.add_child(_make_hazard(row, base))
	for row: Dictionary in district.get("lights", []):
		var light: WatchLight = WatchLight.new()
		light.position = Vector2(base + row.x, Ledge.PLANE_Y)
		light.sweep = row.get("sweep", 480.0)
		light.sweep_time = row.get("time", 6.0)
		light.offset = row.get("offset", 0.0)
		light.player = player
		light.spotted.connect(level.on_spotted)
		level.actors.add_child(light)
	for row: Dictionary in district.get("loads", []):
		var load_: FallingLoad = FallingLoad.new()
		load_.position = Vector2(base + row.x, Ledge.PLANE_Y)
		load_.lever_offset = Vector2(row.get("lever", -430.0), 0.0)
		load_.dropped.connect(func(enemies: int) -> void: level.count("loads", enemies))
		level.actors.add_child(load_)
	level.place_objects(level.actors, district.get("objects", []).map(func(row: Array) -> Array: return [row[0], base + row[1], row[2] if row.size() > 2 else 0]))
	for x: float in district.get("barrels", []):
		var barrel: ExplosiveBarrel = BARREL.instantiate()
		barrel.position = Vector2(base + x, Ledge.PLANE_Y - 3.0)
		barrel.exploded.connect(level.on_barrel)
		level.actors.add_child(barrel)
	for row: Array in district.get("pickups", []):
		var pickup: Pickup = Pickup.new()
		pickup.kind = Pickup.Kind.HEALTH if row[0] == "health" else Pickup.Kind.AMMO
		pickup.share = row[2] if row.size() > 2 else 0.4
		pickup.elevation = row[3] if row.size() > 3 else 0.0
		pickup.player = player
		pickup.position = Vector2(base + row[1], Ledge.PLANE_Y + 24.0)
		level.actors.add_child(pickup)
	for x: float in district.get("guns", []):
		var gun: MountedGun = MountedGun.new()
		gun.player = player
		gun.position.x = base + x
		level.actors.add_child(gun)
	for row: Array in district.get("rams", []):
		var ram: RamVehicle = RamVehicle.new()
		ram.kind = row[0]
		ram.position.x = base + row[1]
		ram.side = row[2]
		ram.player = player
		level.actors.add_child(ram)
	for row: Array in district.get("people", []):
		var person: NpcFigure = NpcFigure.new()
		person.look_id = StringName(row[0])
		person.position = Vector2(base + row[1], 716.0)
		person.mood = StringName(row[2] if row.size() > 2 else "worried")
		person.facing = -1
		level.actors.add_child(person)
	for i: int in district.get("stashes", []).size():
		_place_stash(district.stashes[i], base, "%s_%s_box_%d" % [level.level_id, district.id, i + 1])
	for row: Array in district.get("notes", []):
		level.place_note(row[0], base + row[1], row[2] if row.size() > 2 else 0.0)
	if district.has("challenge"):
		_place_challenge(district.challenge, base)
	for row: Dictionary in district.get("rooms", []):
		_place_room_door(row, base)
	for node: Node in level.actors.get_children():
		if not node in before:
			_made.append(node)


func _make_hazard(row: Dictionary, base: float) -> HazardZone:
	var zone: HazardZone = HazardZone.new()
	zone.kind = row.kind
	zone.half = Vector2(row.get("half", 80.0), 30.0)
	zone.rest_time = row.get("rest", 1.8)
	zone.warning_time = row.get("warning", 0.9)
	zone.danger_time = row.get("danger", 0.9)
	zone.offset = row.get("offset", 0.0)
	zone.clear_height = row.get("clear", 400.0)
	zone.damage = row.get("damage", 9.0)
	zone.is_enabled = not row.get("event", false)
	if row.get("event", false):
		zone.set_meta(&"event", true)
	zone.player = level.player
	zone.position = Vector2(base + row.x, Ledge.PLANE_Y - 20.0)
	return zone


## [x, height it stands at, what hides it]. A hidden one appears once its cover is broken.
func _place_stash(row: Array, base: float, id: String) -> void:
	var stash: Stash = Stash.new()
	stash.id = id
	stash.player = level.player
	stash.position.x = base + row[0]
	stash.elevation = row[1] if row.size() > 1 else 0.0
	level.actors.add_child(stash)
	stash.opened.connect(level.on_stash)
	if row.size() > 2:
		stash.hide()
		stash.is_enabled = false
		var cover: Breakable = Breakable.new()
		cover.kind = StringName(row[2])
		cover.position.x = base + row[0]
		cover.broken.connect(func(_thing: Breakable) -> void:
			stash.show()
			stash.is_enabled = true
			AudioManager.play(&"secret", -3.0))
		level.actors.add_child(cover)


func _place_challenge(data: Dictionary, base: float) -> void:
	var post: ChallengePost = ChallengePost.new()
	post.rule = data.rule
	post.amount = data.amount
	post.position.x = base + data.x
	post.rung.connect(_dare.bind(post, data))
	level.actors.add_child(post)


## A door to a small place beside the way, with a district of its own behind it.
func _place_room_door(room: Dictionary, base: float) -> void:
	var door: Interactable = INTERACTABLE.instantiate()
	door.verb = room.get("verb", "Go inside")
	door.position = Vector2(base + room.x, 700.0)
	level.actors.add_child(door)
	door.interacted.connect(_visit.bind(door, room))
	if room.has("cover"):
		door.monitorable = false
		var cover: Breakable = Breakable.new()
		cover.kind = StringName(room.cover)
		cover.position.x = base + room.x
		cover.broken.connect(func(_thing: Breakable) -> void:
			door.set_deferred(&"monitorable", true)
			AudioManager.play(&"secret", -3.0))
		level.actors.add_child(cover)


# --- Beside the way

func _can_turn_aside() -> bool:
	return not level.is_away and not level.is_visiting and not level.is_fighting and not level.is_finished


## A fight with a rule. The way on waits until it is over.
func _dare(post: ChallengePost, data: Dictionary) -> void:
	if not _can_turn_aside():
		return
	level.is_away = true
	post.is_open = false
	var player: Player = level.player
	var combat: PlayerCombat = player.combat
	var counts: Dictionary = {"clean": 0, "throw": 0, "finisher": 0, "combo": 0, "parry": 0}
	var on_hurt: Callable = func(_hit: HitData, _amount: float) -> void: counts.clean += 1
	var on_combo: Callable = func(count: int) -> void: counts.combo = maxi(counts.combo, count)
	var on_parry: Callable = func(result: Hurtbox.Result, _hit: HitData) -> void: counts.parry += int(result == Hurtbox.Result.PARRIED)
	var on_finish: Callable = func(_weapon: StringName, _target: Enemy, _beat: Array, is_last: bool) -> void: counts.finisher += int(is_last)
	var on_death: Callable = func(enemy: Enemy) -> void:
		counts.throw += int(enemy.health.last_move == &"environment")
	combat.health.damaged.connect(on_hurt)
	combat.combo.changed.connect(on_combo)
	combat.evaded.connect(on_parry)
	combat.finisher_struck.connect(on_finish)
	level.director.enemy_defeated.connect(on_death)
	level.hud.show_hint(post.get_text(), 6.0)
	if post.rule == "time":
		level.countdown = float(post.amount)
	level.hud.countdown_word = "BEAT THEM"
	level.fight(Waves.read(data.waves, level.district_outfit, "Dare"))
	while level.is_fighting:
		var share: float = 0.0
		match post.rule:
			"clean":
				share = 1.0 - counts.clean / float(post.amount + 1)
				level.hud.show_task("Blows taken: %d of %d" % [counts.clean, post.amount], share)
			"time":
				if level.countdown <= 0.0:
					level.director.end()
			_:
				share = minf(counts[post.rule] / float(post.amount), 1.0)
				level.hud.show_task("%d of %d" % [mini(counts[post.rule], post.amount), post.amount], share)
		await level.ticked
	var is_won: bool = level.countdown > 0.0 if post.rule == "time" else (counts.clean <= post.amount if post.rule == "clean" else counts[post.rule] >= post.amount)
	combat.health.damaged.disconnect(on_hurt)
	combat.combo.changed.disconnect(on_combo)
	combat.evaded.disconnect(on_parry)
	combat.finisher_struck.disconnect(on_finish)
	level.director.enemy_defeated.disconnect(on_death)
	level.countdown = 0.0
	level.hud.countdown_word = ""
	level.hud.clear_task()
	if combat.health.is_dead():
		return
	if is_won:
		var reward: int = data.get("reward", 30)
		level.count("dares")
		SaveManager.data.parts = int(SaveManager.data.parts) + reward
		combat.health.heal(combat.health.maximum * 0.4)
		combat.fury.add(40.0)
		level.titles.show_title("Dare won", "%d parts" % reward, 2.2)
		AudioManager.play(&"dare_won")
	else:
		level.titles.show_title("", "Not this time. Ring again if you like.", 2.2)
		AudioManager.play(&"denied")
	if is_instance_valid(post):
		post.is_won = is_won
		post.is_open = not is_won
	level.is_away = false


## Through a side door and back again. The place he came from stays as it is.
func _visit(door: Interactable, room: Dictionary) -> void:
	if not _can_turn_aside():
		return
	level.is_away = true
	# A second tap on the door must not open it once more from inside.
	door.set_deferred(&"monitorable", false)
	AudioManager.play(&"door")
	await SceneRouter.cover()
	var back: float = level.player.position.x
	var area: Vector2 = level.get_area()
	var goal: Vector2 = level.goal
	var outside: Dictionary = current
	var outside_base: float = _base
	var outside_made: Array[Node] = _made.duplicate()
	var outside_scenery: Node2D = _scenery
	var rain: bool = level.get_node("Weather/Rain").visible
	_made = []
	var place: Dictionary = room.place.duplicate()
	place.id = "%s_%s" % [outside.id, room.id]
	place.outfit = place.get("outfit", outside.get("outfit", ""))
	_enter(place, ROOM_BASE)
	level.get_node("Weather/Rain").hide()
	_put_down(_base + 260.0)
	level.camera.snap()
	SceneRouter.uncover()
	level.is_away = false
	level.is_visiting = true
	await run(place.get("steps", []), true)
	await _use(place.blocks.size() * BLOCK - 240.0, "Go back", "")
	level.is_away = true
	AudioManager.play(&"door")
	await SceneRouter.cover()
	level.director.clear()
	_clear_nodes(ROOM_BASE)
	_scenery.free()
	current = outside
	_base = outside_base
	_made = outside_made
	_scenery = outside_scenery
	level.get_node("Weather/Rain").visible = rain
	_had_rain = rain
	level.district_outfit = StringName(outside.get("outfit", ""))
	_put_down(back)
	level.set_area(area.x, area.y)
	level.camera.snap()
	level.goal = goal
	if is_instance_valid(door):
		door.queue_free()
	SceneRouter.uncover()
	level.is_visiting = false
	level.is_away = false


# --- Steps

func _do(step: Array) -> void:
	match step[0]:
		"objective":
			level.hud.set_objective(step[1])
		"hint":
			level.hud.show_hint(step[1], step[2] if step.size() > 2 else 9.0)
		"say":
			level.titles.show_title("", step[1], 2.6)
		"title":
			level.titles.show_title(step[1], step[2], 2.4)
		"talk":
			await level.talk("%s.%s" % [current.id, step[1]])
		"wait":
			await level.wait(step[1])
		"sound":
			AudioManager.play(StringName(step[1]))
		"shake":
			level.camera.shake(step[1])
		"music":
			AudioManager.play_music(StringName(step[1]))
		"dark":
			level.darkness.is_dark = step[1]
			AudioManager.play(&"power_down" if step[1] else &"lights_on")
		"reach":
			await level.reach(_base + step[1])
		"use":
			await _use(step[1], step[2], step[3] if step.size() > 3 else "")
		"leave":
			await _use(step[1], step[2], "")
			AudioManager.play(StringName(step[3] if step.size() > 3 else "door"))
		"fight":
			await _fight(step[1], step[2] if step.size() > 2 else {})
		"captain":
			await _fight([step[1]] if step[1] is String else step[1], (step[2] if step.size() > 2 else {}).merged({"music": "boss"}))
			level.feedback.slow_down(0.6)
		"sneak":
			await _sneak(step[1], step[2], step[3])
		"switches":
			await _switches(step[1], step[2] if step.size() > 2 else {})
		"hold":
			await _hold(step[1], step[2], step[3])
		"wreck":
			await _wreck(step[1], step[2] if step.size() > 2 else {})
		"race":
			await _race(step[1], step[2], step[3])
		"escape":
			await _escape(step[1], step[2] if step.size() > 2 else {})
		"chase":
			await _chase(step[1], step[2] if step.size() > 2 else {})
		"hazards":
			_switch_hazards(step[1])
		_:
			push_error("A district cannot %s" % step[0])


func _use(x: float, verb: String, look: String) -> void:
	var item: Interactable = INTERACTABLE.instantiate()
	item.verb = verb
	item.position = Vector2(_base + x, 720.0)
	if look != "":
		var picture: PropArt = PropArt.new()
		picture.name = "Look"
		picture.kind = look
		item.add_child(picture)
	level.actors.add_child(item)
	_made.append(item)
	await level.use(item)
	if look != "" and is_instance_valid(item):
		item.get_node("Look").open = true
		AudioManager.play(&"unlock", -4.0)


func _fight(waves: Array, options: Dictionary) -> void:
	var encounter: EncounterData = Waves.read(waves, StringName(options.get("outfit", level.district_outfit)), options.get("title", ""))
	encounter.survive_seconds = options.get("survive", 0.0)
	encounter.is_ambush = options.get("ambush", false)
	var arena: Vector2 = Vector2.ZERO
	if options.has("arena"):
		arena = Vector2(_base + options.arena[0], _base + options.arena[1])
	var before: StringName = AudioManager.music
	if options.has("music"):
		AudioManager.play_music(StringName(options.music))
	level.director.drops_in = options.get("drops", false)
	var events: Array[StageEvent] = _start_events(options.get("events", []))
	_switch_hazards(true)
	await level.fight(encounter, 1.0, arena)
	_switch_hazards(false)
	_stop_events(events)
	level.director.drops_in = false
	if options.has("music"):
		AudioManager.play_music(before)


func _start_events(list: Array) -> Array[StageEvent]:
	var events: Array[StageEvent] = []
	for data: Dictionary in list:
		var event: StageEvent = StageEvent.create(data, level)
		add_child(event)
		events.append(event)
	return events


func _stop_events(events: Array[StageEvent]) -> void:
	for event: StageEvent in events:
		if is_instance_valid(event):
			event.queue_free()


## Hazards marked "event" only work while something is going on.
func _switch_hazards(on: bool) -> void:
	for node: Node in _made:
		if is_instance_valid(node) and node is HazardZone and node.has_meta(&"event"):
			node.is_enabled = on


func _sneak(guards: Array, to_x: float, seen: Array) -> void:
	var before: int = int(SaveManager.data.run.tally.get("late_alarms", 0))
	level.place_guards(guards.map(func(row: Array) -> Array: return [row[0], _base + row[1]]), level.district_outfit)
	await level.sneak_to(_base + to_x)
	if int(SaveManager.data.run.tally.get("late_alarms", 0)) > before and not seen.is_empty():
		await _fight(seen, {})
	else:
		level.director.clear()


## Levers and valves, in any order. Some stand high up. `options.waves`: who comes after each of them.
func _switches(rows: Array, options: Dictionary) -> void:
	var open: Array[HighItem] = []
	for row: Array in rows:
		var item: HighItem = HighItem.new()
		item.position.x = _base + row[0]
		item.elevation = row[1]
		item.look = row[2] if row.size() > 2 else "lever"
		item.verb = row[3] if row.size() > 3 else "Pull the lever"
		item.player = level.player
		level.actors.add_child(item)
		_made.append(item)
		open.append(item)
	var total: int = open.size()
	var done: int = 0
	var waves: Array = options.get("waves", [])
	var label: String = options.get("label", "%d of %d")
	while not open.is_empty():
		var nearest: HighItem = open[0]
		for item: HighItem in open:
			if absf(item.position.x - level.player.position.x) < absf(nearest.position.x - level.player.position.x):
				nearest = item
		level.goal = nearest.position
		level.goal_rise = nearest.elevation
		level.hud.show_task(label % [done, total] if "%d" in label else label, done / float(total))
		await level.ticked
		for item: HighItem in open.duplicate():
			if not item.is_done:
				continue
			open.erase(item)
			done += 1
			AudioManager.play(StringName(options.get("sound", "unlock")))
			level.camera.shake(0.2)
			if done <= waves.size() and waves[done - 1] != "":
				level.hud.clear_task()
				await _fight([waves[done - 1]], options)
	level.hud.clear_task()
	level.goal = Vector2.ZERO


## Holds a stretch of ground while they keep coming. options: half, waves, label, thing, events, sound.
func _hold(x: float, seconds: float, options: Dictionary) -> void:
	hold_zone = HoldZone.new()
	hold_zone.position.x = _base + x
	hold_zone.half = options.get("half", 330.0)
	hold_zone.seconds = seconds
	hold_zone.thing = options.get("thing", "")
	hold_zone.player = level.player
	level.actors.add_child(hold_zone)
	_made.append(hold_zone)
	level.goal = hold_zone.position
	while not hold_zone.is_inside():
		await level.ticked
	await _press(options, func() -> bool:
		level.goal = hold_zone.position
		level.hud.show_task(options.get("label", "Hold your ground"), hold_zone.share)
		return hold_zone.share >= 1.0)
	AudioManager.play(StringName(options.get("sound", "checkpoint")))
	hold_zone.queue_free()
	hold_zone = null


## Things that have to be broken while people try to stop him. options: waves, label, events.
func _wreck(rows: Array, options: Dictionary) -> void:
	targets.clear()
	for row: Array in rows:
		var thing: Breakable = Breakable.new()
		thing.kind = StringName(row[0])
		thing.position.x = _base + row[1]
		thing.is_target = true
		thing.broken.connect(func(broken: Breakable) -> void:
			targets.erase(broken)
			level.count("wrecked"))
		level.actors.add_child(thing)
		_made.append(thing)
		targets.append(thing)
	var total: int = targets.size()
	await _press(options, func() -> bool:
		if not targets.is_empty():
			level.goal = get_nearest_target().position
		level.hud.show_task("%s  %d of %d" % [options.get("label", "Wreck it"), total - targets.size(), total], (total - targets.size()) / float(total))
		return targets.is_empty())


func get_nearest_target() -> Breakable:
	var best: Breakable = null
	for thing: Breakable in targets:
		if best == null or absf(thing.position.x - level.player.position.x) < absf(best.position.x - level.player.position.x):
			best = thing
	return best


## Sends in one group after another until `is_done` says so, and then lets him finish whoever is left.
func _press(options: Dictionary, is_done: Callable) -> void:
	var waves: Array = options.get("waves", [])
	var arena: Vector2 = Vector2(_base + options.arena[0], _base + options.arena[1]) if options.has("arena") else level.get_area()
	var before: Vector2 = level.get_area()
	level.begin_brawl(arena, 0.8)
	var events: Array[StageEvent] = _start_events(options.get("events", []))
	_switch_hazards(true)
	var sent: int = 0
	var wait: float = 0.8
	while not is_done.call():
		if not waves.is_empty() and level.director.count_left() <= PRESS_LEFT:
			wait -= get_physics_process_delta_time()
			if wait <= 0.0:
				wait = PRESS_PAUSE
				level.director.summon(Waves.read_wave(waves[sent % waves.size()]), level.district_outfit)
				sent += 1
		await level.ticked
	level.hud.clear_task()
	while level.director.count_left() > 0:
		await level.ticked
	_switch_hazards(false)
	_stop_events(events)
	level.end_brawl(before)


## Somewhere in time, or it starts again from the checkpoint.
func _race(to_x: float, seconds: float, word: String) -> void:
	# The clock is kinder where the fighting is.
	level.countdown = seconds * [1.5, 1.2, 1.0][GameSession.difficulty.level]
	level.hud.countdown_word = word
	level.goal = Vector2(_base + to_x, Ledge.PLANE_Y)
	while level.player.position.x < _base + to_x - Level.ARRIVAL_SLACK:
		if level.countdown <= 0.0:
			level.fail("Too slow. Again.")
			await level.never()
		await level.ticked
	level.countdown = 0.0
	level.hud.countdown_word = ""


## Something comes after him: fire, water or a falling roof. options: kind, speed, damage from above.
func _escape(to_x: float, options: Dictionary) -> void:
	var front: FireFront = FireFront.new()
	front.kind = options.get("kind", "fire")
	front.speed = options.get("speed", 430.0)
	front.player = level.player
	front.z_index = 5
	level.actors.add_child(front)
	_made.append(front)
	front.start(level.player.position.x - 900.0)
	var events: Array[StageEvent] = _start_events(options.get("events", []))
	_switch_hazards(true)
	await level.reach(_base + to_x)
	front.stop()
	_switch_hazards(false)
	_stop_events(events)


func _chase(to_x: float, options: Dictionary) -> void:
	var chase: Chase = Chase.new()
	chase.player = level.player
	chase.actors = level.actors
	chase.vehicle = options.get("vehicle", "van")
	add_child(chase)
	level.hud.chase = chase
	level.hud.chase_word = options.get("label", "KEEP THE VAN IN SIGHT")
	level.goal = Vector2(_base + to_x, Ledge.PLANE_Y)
	AudioManager.play(&"tyres")
	chase.start(_base + to_x)
	if not await chase.finished:
		level.fail("Gone. Run faster.")
		await level.never()
	level.hud.chase = null
	chase.queue_free()
