class_name Level
extends PlayableStage
## Runs a story level as a list of sections. Every section begins with a checkpoint, and each one is a
## function named _play_<section>() in the level's own script.

signal restart_requested
signal ticked
signal completed(stars: int)

const DEFEAT_DELAY: float = 2.2
const LOCK_HALF_WIDTH: float = 1300.0
## Room a returning player gets behind the checkpoint.
const BACK_ROOM: float = 1300.0
## Close enough to a goal counts as there.
const ARRIVAL_SLACK: float = 20.0
const TERRAIN: String = "res://data/levels/terrain.json"
const OBJECTS: String = "res://data/levels/objects.json"
const IDLE_BEFORE_ARROW: float = 2.5

@export var level_id: String = "level_01"
@export_file("*.json") var story_path: String
## Who answers an alarm.
@export var alarm_wave: EncounterWave
@export var alarm_outfit: StringName

var sections: Array[StringName] = []
var section: StringName = &""
## Where the player should go next. The HUD arrow and the test bot follow it.
var goal: Vector2 = Vector2.ZERO:
	set(value):
		goal = value
		goal_rise = 0.0
## How high up it is, for things that stand on a ledge.
var goal_rise: float = 0.0
var is_fighting: bool = false
var is_finished: bool = false
var darkness: Darkness
var notes: NoteReader
## The places between the sections. See data/stages.
var stage: StageScript
## Busy beside the way: a dare, or a door that is just closing. The way waits.
var is_away: bool = false
## In a side room.
var is_visiting: bool = false
## Clothes of whoever arrives in the district he is in.
var district_outfit: StringName = &""
## Seconds left to get somewhere. The HUD shows them.
var countdown: float = 0.0

var _area: Vector2 = Vector2.ZERO
var _idle: float = 0.0
var _defeat_wait: float = 0.0
var _tracker: ProgressTracker

@onready var director: EncounterDirector = $EncounterDirector
@onready var feedback: ImpactFeedback = $ImpactFeedback
@onready var dialogue: DialoguePlayer = $Menus/DialoguePlayer
@onready var results: ResultsMenu = $Menus/ResultsMenu
@onready var hud: LevelHud = $Hud/LevelHud
@onready var titles: EncounterHud = $Hud/EncounterHud
@onready var actors: Node2D = $Actors


func _ready() -> void:
	# Not made with the variables: the base scene would make them once more, and nobody would free those.
	darkness = Darkness.new()
	notes = NoteReader.new()
	_tracker = ProgressTracker.new()
	super()
	$Menus.add_child(notes)
	Backdrop.build(self, level_id)
	SceneryLife.is_alarmed = false
	AudioManager.is_fighting = false
	var sound: StageSound = StageSound.new()
	sound.start(level_id, player)
	add_child(sound)
	_build_terrain()
	place_objects($Actors, (load(OBJECTS) as JSON).data.get(level_id, []))
	dialogue.load_scenes(story_path)
	dialogue.seen_prefix = "" if level_id == "level_01" else level_id + "/"
	stage = StageScript.new()
	stage.name = "Stage"
	add_child(stage)
	stage.start(self)
	stage.add_sections(sections)
	results.hide()
	results.closed.connect(_quit)
	results.next_requested.connect(_go_on)
	results.replay_requested.connect(func() -> void:
		SaveManager.begin_level(level_id, GameSession.difficulty.level)
		_restart())
	director.sounded.connect(AudioManager.play_at)
	AudioManager.prepare_music(&"boss")
	director.enemy_spawned.connect(_on_enemy_spawned)
	director.wave_started.connect(_on_wave_started)
	var health: Health = player.combat.health
	health.damaged.connect(func(_hit: HitData, amount: float) -> void: SaveManager.data.run.damage += amount)
	health.died.connect(_on_defeated)
	player.combat.combo.changed.connect(func(count: int) -> void:
		SaveManager.data.run.best_combo = maxi(int(SaveManager.data.run.best_combo), count))
	var restart: Button = pause_menu.add_button("Restart from checkpoint", func() -> void:
		pause_menu.close()
		_restart())
	pause_menu.content.move_child(restart, 2)
	for barrel: Node in _get_own(&"barrels"):
		barrel.exploded.connect(on_barrel)
	_prepare_hazards()
	player.combat.gun.fired.connect(func(_w: RangedWeaponData, _m: Vector2, _e: PackedVector2Array) -> void: count("shots"))
	player.combat.evaded.connect(func(result: Hurtbox.Result, _hit: HitData) -> void: count("parries" if result == Hurtbox.Result.PARRIED else "dodges"))
	add_child(_tracker)
	_tracker.start(player, director)
	var callouts: CombatCallouts = CombatCallouts.new()
	$Actors.add_child(callouts)
	callouts.watch(player, director)
	var voices: CombatVoices = CombatVoices.new()
	add_child(voices)
	voices.watch(player, director)
	voices.spoke.connect(callouts.quote)
	_tracker.stage_reached.connect(_on_stage_reached)
	_prepare_notes()
	_run.call_deferred()


func _physics_process(delta: float) -> void:
	if not is_finished:
		SaveManager.data.run.time += delta
	if _area != Vector2.ZERO:
		player.position.x = clampf(player.position.x, _area.x + 50.0, _area.y - 50.0)
	countdown = maxf(countdown - delta, 0.0)
	hud.timer = maxf(director.time_left, countdown)
	_idle = 0.0 if absf(player.velocity.x) > 60.0 or is_fighting else _idle + delta
	var ahead: float = goal.x - player.position.x
	hud.direction = int(signf(ahead)) if _idle > IDLE_BEFORE_ARROW and goal != Vector2.ZERO and absf(ahead) > 260.0 else 0
	if _defeat_wait > 0.0:
		_defeat_wait -= delta
		if _defeat_wait <= 0.0:
			_restart()
	ticked.emit()


func pause(notice: String = "") -> void:
	if is_reading() or results.visible:
		return
	super(notice if not notice.is_empty() else _describe_objectives())


## Everything that can be climbed in this level comes from one table: kind, middle, width, height, solid or not.
func _build_terrain() -> void:
	for entry: Array in (load(TERRAIN) as JSON).data.get(level_id, []):
		var ledge: Ledge = Ledge.new()
		ledge.kind = StringName(entry[0])
		ledge.width = entry[2]
		ledge.height = entry[3]
		ledge.is_solid = entry[4]
		ledge.position.x = entry[1]
		$Actors.add_child(ledge)


# --- Building blocks for sections. Each returns when it is over.

func talk(scene_id: String) -> void:
	touch.release_all()
	$Hud.hide()
	await dialogue.play(scene_id)
	$Hud.show()
	player.input.clear()


func wait(seconds: float) -> void:
	while seconds > 0.0:
		await ticked
		seconds -= get_physics_process_delta_time()


func reach(x: float) -> void:
	goal = Vector2(x, Ledge.PLANE_Y)
	# Side rooms lie far beyond everything else, and being there is not getting there.
	while is_away or player.position.x < x - ARRIVAL_SLACK or player.position.x > x + StageScript.SPACING:
		await ticked


## For an attempt that is over. Loading the checkpoint replaces the scene.
func never() -> void:
	while true:
		await ticked


func use(item: Interactable) -> void:
	enable(item)
	goal = item.global_position
	await item.interacted
	# Not in the middle of a dare.
	while is_away:
		await item.interacted
	disable(item)


func enable(item: Interactable) -> void:
	item.monitorable = true


func disable(item: Interactable) -> void:
	item.monitorable = false


## Locks the view around the player, or to `arena`, until every wave is beaten.
func fight(encounter: EncounterData, music_intensity: float = 1.0, arena: Vector2 = Vector2.ZERO) -> void:
	var before: Vector2 = _area
	var middle: float = clampf(player.position.x, _area.x + LOCK_HALF_WIDTH, maxf(_area.y - LOCK_HALF_WIDTH, _area.x + LOCK_HALF_WIDTH))
	if arena == Vector2.ZERO:
		arena = Vector2(middle - LOCK_HALF_WIDTH, minf(middle + LOCK_HALF_WIDTH, _area.y))
	arena = _keep_in_front_of_walls(arena)
	begin_brawl(arena, music_intensity)
	director.start(encounter)
	await director.finished
	end_brawl(before)


## Locks the view and calls everybody to arms. Whoever comes is up to the caller.
func begin_brawl(arena: Vector2, music_intensity: float = 1.0) -> void:
	var before: Vector2 = _area
	set_area(arena.x, arena.y)
	_set_battlefield(before)
	is_fighting = true
	director.is_pressing = true
	SceneryLife.is_alarmed = true
	AudioManager.is_fighting = true
	AudioManager.intensity = music_intensity
	AudioManager.play(&"stinger")


func end_brawl(area: Vector2) -> void:
	is_fighting = false
	director.is_pressing = false
	SceneryLife.is_alarmed = false
	AudioManager.is_fighting = false
	AudioManager.intensity = 0.0
	set_area(area.x, area.y)
	_idle = IDLE_BEFORE_ARROW


## A fight never reaches behind something that has to be broken down first.
func _keep_in_front_of_walls(arena: Vector2) -> Vector2:
	for node: Node in get_tree().get_nodes_in_group(Breakable.GROUP):
		var wall: Breakable = node as Breakable
		if wall == null or not wall.is_solid() or wall.position.x <= arena.x or wall.position.x >= arena.y:
			continue
		if wall.position.x > player.position.x:
			arena.y = wall.position.x
		else:
			arena.x = wall.position.x
	return arena


## Plays one of this level's own fights by name.
func fight_wave(id: String, arena: Vector2 = Vector2.ZERO) -> void:
	await fight(load("res://resources/encounters/%s/%s.tres" % [level_id, id]), 1.0, arena)


## A boss fight with its music, his fall and a moment to breathe.
func fight_boss(id: String, arena: Vector2, theme: StringName = &"boss") -> void:
	AudioManager.play_music(theme)
	await fight(load("res://resources/encounters/%s/%s.tres" % [level_id, id]), 0.0, arena)
	player.state_machine.change_to(&"Victory")
	AudioManager.play_music(&"victory")
	await wait(3.2)


## Puts guards on patrol who have not noticed him. Each entry is [enemy id, x].
func place_guards(guards: Array, outfit: StringName) -> void:
	_set_battlefield(_area)
	for entry: Array in guards:
		var data: EnemyData = load("res://resources/enemies/%s.tres" % entry[0])
		director.spawn(data, Vector2(entry[1], Ledge.PLANE_Y), outfit).facing = 1 if player.position.x > entry[1] else -1


## Returns when nobody is left to fight.
func clear_guards() -> void:
	while not director.enemies.is_empty():
		goal = director.enemies[0].position
		await ticked


## Moves him elsewhere behind a closed curtain.
func cut_to(place: Vector2, area: Vector2) -> void:
	await SceneRouter.cover()
	player.position = Vector2(place.x, Ledge.PLANE_Y)
	player.height = 0.0
	player.vertical_speed = 0.0
	player.velocity = Vector2.ZERO
	player.state_machine.change_to(&"Ground")
	director.clear()
	set_area(area.x, area.y)
	camera.snap()
	SceneRouter.uncover()


## Sends something heavy across the arena.
func send_rolling(kind: String, from_right: bool, speed: float) -> RollingHazard:
	var hazard: RollingHazard = RollingHazard.new()
	hazard.kind = kind
	hazard.player = player
	hazard.speed = speed if from_right else -speed
	hazard.lifetime = 5200.0 / speed
	hazard.position = Vector2(camera.global_position.x + (2100.0 if from_right else -2100.0), Ledge.PLANE_Y)
	$Actors.add_child(hazard)
	return hazard


## Counts something for the optional objectives in campaign.json.
func count(what: String, amount: int = 1) -> void:
	var tally: Dictionary = SaveManager.data.run.tally
	tally[what] = int(tally.get(what, 0)) + amount
	var wanted: Dictionary = Campaign.get_level(level_id).get("tallies", {})
	for id: String in wanted:
		if wanted[id][0] == what and tally[what] >= int(wanted[id][1]):
			complete_objective(id)


## Limits where the player and the camera can go.
func set_area(from: float, to: float) -> void:
	_area = Vector2(from, to)
	camera.bounds = stage.widen(_area) if stage != null else _area


## Opens a section. After loading, the player is placed at its start; otherwise he simply walks on.
func enter(start: Vector2, end_x: float, is_loading: bool, first_x: float) -> void:
	if is_loading:
		player.respawn(start)
	set_area(maxf(minf(start.x, player.position.x) - BACK_ROOM, first_x), end_x)
	if is_loading:
		camera.snap()


## Opens a section in a separate place: a cut when he comes from the section before, or a direct start after loading.
func arrive(start: Vector2, area: Vector2, is_loading: bool) -> void:
	if not is_loading:
		await cut_to(start, area)
		return
	player.respawn(start)
	set_area(area.x, area.y)
	camera.snap()


## Walks past guards. Whoever noticed him has to be dealt with before he goes on.
func sneak_to(x: float) -> void:
	await reach(x)
	while true:
		var awake: Array[Enemy] = director.enemies.filter(func(enemy: Enemy) -> bool: return enemy.is_aware)
		if awake.is_empty():
			AudioManager.intensity = 0.0
			return
		goal = awake[0].position
		await ticked


func get_area() -> Vector2:
	return _area


## Where the scenery of this level hangs.
func get_scenery() -> Node2D:
	return get_node("Scenery") if has_node("Scenery") else get_node("Street")


func was_seen() -> bool:
	return int(SaveManager.data.run.tally.get("alarms", 0)) > 0


# --- Flow

func _run() -> void:
	player.combat.loadout.from_data(SaveManager.data.loadout)
	player.combat.fury.gauge = 0.0
	player.combat.fury.add(float(SaveManager.data.loadout.gauge))
	var first: int = maxi(sections.find(StringName(SaveManager.data.checkpoint)), 0)
	for i: int in range(first, sections.size()):
		section = sections[i]
		if i > first:
			SaveManager.data.run.step = 0
		_save_checkpoint()
		var district: Dictionary = stage.find(section)
		if i > first:
			hud.show_notice("Checkpoint" if district.is_empty() else "Checkpoint: %s" % district.title)
			AudioManager.play(&"checkpoint")
		if not district.is_empty():
			await stage.play(section, i == first)
		elif stage.is_in_district():
			await _return_to(section)
		else:
			await call("_play_%s" % section, i == first)
	_complete()


## From a district back into the level's own scene. The section starts as it does after loading, behind the curtain, but he
## keeps the wounds he came with, apart from a short rest.
func _return_to(next: StringName) -> void:
	await SceneRouter.cover()
	var health: float = player.combat.health.current
	stage.leave()
	_open_curtain.call_deferred(minf(health + player.combat.health.maximum * StageScript.REST, player.combat.health.maximum))
	await call("_play_%s" % next, true)


func _open_curtain(health: float) -> void:
	player.combat.health.current = health
	player.combat.health.changed.emit(health, player.combat.health.maximum)
	SceneRouter.uncover()


## Remembers how far he has come in a district.
func save_step(index: int, x: float) -> void:
	SaveManager.data.run.step = index
	SaveManager.data.run.step_x = x
	_save_checkpoint()
	hud.show_notice("Checkpoint")
	AudioManager.play(&"checkpoint")


func _save_checkpoint() -> void:
	var loadout: Dictionary = player.combat.loadout.to_data()
	loadout.gauge = player.combat.fury.gauge
	SaveManager.data.loadout = loadout
	SaveManager.data.current_level = level_id
	SaveManager.data.checkpoint = String(section)
	if not SaveManager.save():
		hud.show_notice("Progress could not be saved")


func _complete() -> void:
	is_finished = true
	var limits: Dictionary = Campaign.get_level(level_id).get("limits", {})
	for id: String in limits:
		if int(SaveManager.data.run.tally.get(limits[id][0], 0)) <= int(limits[id][1]):
			complete_objective(id)
	var run: Dictionary = SaveManager.data.run.duplicate()
	var info: Dictionary = Campaign.get_level(level_id)
	var stars: int = Campaign.rate(info, run)
	var parts: int = SaveManager.complete_level(level_id, stars, run.time)
	$Hud.hide()
	AudioManager.play_music(&"results")
	results.show_results(info, run, stars, parts)
	completed.emit(stars)


## Marks an optional objective as done for this run.
func complete_objective(id: String) -> void:
	if id in SaveManager.data.run.objectives:
		return
	SaveManager.data.run.objectives.append(id)
	hud.show_notice("Optional objective complete")
	AudioManager.play(&"fury_ready", -2.0)


func _set_battlefield(limits: Vector2) -> void:
	director.bounds = Rect2(_area.x + 60.0, 660.0, _area.y - _area.x - 120.0, 340.0)
	director.spawn_limits = limits + Vector2(40.0, -40.0)


## Connects every hazard placed in the scene. Levels switch them on and off by section.
func _prepare_hazards() -> void:
	darkness.player = player
	darkness.director = director
	var air: AirLayer = AirLayer.new()
	air.player = player
	$Weather.add_child(air)
	$Weather.add_child(darkness)
	for group: StringName in [&"hazards", &"watch_lights", &"gaps", &"platforms", &"companions", &"fire_fronts"]:
		for node: Node in _get_own(group):
			node.player = player
	for light: WatchLight in _get_own(&"watch_lights"):
		light.spotted.connect(on_spotted)
	for gap: Gap in _get_own(&"gaps"):
		gap.fell.connect(on_fell)
	for load_node: FallingLoad in _get_own(&"loads"):
		load_node.dropped.connect(func(enemies: int) -> void: count("loads", enemies))


## Members of a group in this level only. For a moment, two levels can exist at once.
func _get_own(group: StringName) -> Array[Node]:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return is_ancestor_of(node))


func on_spotted() -> void:
	if is_fighting or is_finished:
		return
	# The objectives speak of the first part of a level only.
	count("late_alarms" if stage.is_in_district() else "alarms")
	hud.show_notice("Alarm! You were seen")
	AudioManager.play(&"alarm")
	_set_battlefield(_area)
	AudioManager.intensity = 0.4
	director.alert_all()
	director.summon(alarm_wave, alarm_outfit)


func on_barrel(at: Vector2) -> void:
	feedback.explode(at)
	AudioManager.play_at(&"explosion", at)


## A strongbox was found.
func on_stash(_stash: Stash) -> void:
	count("boxes")
	hud.show_notice("Strongbox: %d parts, strength and ammunition" % Stash.PARTS)


## A note that belongs to a district.
func place_note(id: String, x: float, elevation: float) -> void:
	if id in SaveManager.data.collectibles:
		return
	var item: Interactable = Throwable.INTERACTABLE.instantiate()
	item.name = id
	item.verb = "Read the note"
	item.position = Vector2(x, 690.0 - elevation)
	var look: PropArt = PropArt.new()
	look.name = "Look"
	look.kind = "note"
	item.add_child(look)
	actors.add_child(item)
	item.interacted.connect(_read_note.bind(item))


## Falling costs some health but never the last of it.
func on_fell(gap: Gap) -> void:
	count("slips" if stage.is_in_district() else "falls")
	AudioManager.play(&"splash" if gap.kind == "water" else &"slam", -4.0)
	var health: Health = player.combat.health
	var cost: float = minf(12.0 * GameSession.difficulty.enemy_damage, health.current - 1.0)
	health.heal(-cost)
	SaveManager.data.run.damage += cost
	player.position = gap.get_return_point(player.position.x)
	player.velocity = Vector2.ZERO
	player.height = 0.0
	player.vertical_speed = 0.0
	player.combat.make_safe(1.2)
	player.state_machine.change_to(&"Land")
	camera.shake(0.5)


## Notes are placed in the scene under Actors/Notes, named after their collectible.
func _prepare_notes() -> void:
	for item: Interactable in _get_own(&"notes"):
		if String(item.name) in SaveManager.data.collectibles:
			item.queue_free()
		else:
			item.interacted.connect(_read_note.bind(item))
	_check_notes.call_deferred()


func _read_note(item: Interactable) -> void:
	var id: String = item.name
	SaveManager.collect(id)
	item.queue_free()
	AudioManager.play(&"pickup")
	for note: Dictionary in Campaign.get_level(level_id).collectibles:
		if note.id == id:
			touch.release_all()
			$Hud.hide()
			await notes.read(note, Campaign.get_level(level_id).title, Campaign.get_level(level_id).collectibles.find(note) + 1)
			$Hud.show()
			player.input.clear()
	_check_notes()


## True while a story scene or a note covers the street.
func is_reading() -> bool:
	return dialogue.is_playing() or notes.is_playing()


func _check_notes() -> void:
	var notes: Array = Campaign.get_level(level_id).collectibles
	if notes.all(func(note: Dictionary) -> bool: return note.id in SaveManager.data.collectibles):
		complete_objective("notes")


func _describe_objectives() -> String:
	var lines: PackedStringArray = ["Objective: %s" % hud.objective]
	var optional: Dictionary = Campaign.get_level(level_id).objectives
	for id: String in optional:
		lines.append("%s  Optional: %s" % ["[x]" if id in SaveManager.data.run.objectives else "[  ]", optional[id]])
	return "\n".join(lines)


func _on_stage_reached(weapon: Resource, stage: int) -> void:
	hud.show_notice("%s mastery %d: %s" % [weapon.display_name, stage, WeaponProgress.get_rewards(weapon)[stage - 1]])
	AudioManager.play(&"fury_ready")


func _on_defeated(_hit: HitData) -> void:
	SaveManager.data.run.defeats = int(SaveManager.data.run.defeats) + 1
	fail("Get up. She's waiting.", "Down!")


## Returns to the last checkpoint after a moment.
func fail(message: String, headline: String = "Not yet!") -> void:
	if _defeat_wait > 0.0 or is_finished:
		return
	titles.show_defeat(headline, message, DEFEAT_DELAY)
	SaveManager.save()
	_defeat_wait = DEFEAT_DELAY


func _restart() -> void:
	if get_tree().current_scene == self:
		SceneRouter.go_to(scene_file_path)
	else:
		restart_requested.emit()


func _quit() -> void:
	SaveManager.save()
	SceneRouter.go_to(MENU)


## Straight on to the next level, on the same difficulty.
func _go_on() -> void:
	var next: Dictionary = Campaign.get_following(level_id)
	SaveManager.begin_level(next.id, GameSession.difficulty.level)
	SceneRouter.go_to(next.scene)


## The music grows with the waves, and the last one gets everything.
func _on_wave_started(number: int, total: int) -> void:
	if is_fighting and AudioManager.intensity > 0.0:
		AudioManager.intensity = 1.0 if number >= total else lerpf(0.5, 0.75, number / float(total))


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.get_node("Health").died.connect(_on_takedown.bind(enemy))
	if enemy is Boss:
		enemy.phase_started.connect(func(boss: Boss, _phase: BossPhase) -> void:
			AudioManager.intensity = 1.0
			_on_boss_phase(boss))
		enemy.defeated.connect(func(_boss: Enemy) -> void:
			feedback.slow_down(0.9)
			camera.shake(0.8)
			titles.show_title("", enemy.data.defeat_line, 2.4))


func _on_takedown(hit: HitData, enemy: Enemy) -> void:
	count("defeated")
	if not enemy.is_aware:
		count("unaware")
	if hit.kind == HitData.Kind.RANGED:
		count("ranged")
		count(String(player.combat.loadout.ranged.id))
	elif hit.kind == HitData.Kind.EXPLOSIVE:
		count("explosive")

## Levels change their arena here when a boss begins a new phase.
func _on_boss_phase(_boss: Boss) -> void:
	pass

