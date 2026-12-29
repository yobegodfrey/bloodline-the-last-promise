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
const IDLE_BEFORE_ARROW: float = 2.5

@export var level_id: String = "level_01"
@export_file("*.json") var story_path: String

var sections: Array[StringName] = []
var section: StringName = &""
## Where the player should go next. The HUD arrow and the test bot follow it.
var goal: Vector2 = Vector2.ZERO
var is_fighting: bool = false
var is_finished: bool = false

var _area: Vector2 = Vector2.ZERO
var _idle: float = 0.0
var _defeat_wait: float = 0.0
var _tracker: ProgressTracker = ProgressTracker.new()

@onready var director: EncounterDirector = $EncounterDirector
@onready var feedback: ImpactFeedback = $ImpactFeedback
@onready var dialogue: DialoguePlayer = $Menus/DialoguePlayer
@onready var results: ResultsMenu = $Menus/ResultsMenu
@onready var hud: LevelHud = $Hud/LevelHud
@onready var titles: EncounterHud = $Hud/EncounterHud


func _ready() -> void:
	super()
	dialogue.load_scenes(story_path)
	results.hide()
	results.closed.connect(_quit)
	results.replay_requested.connect(func() -> void:
		SaveManager.begin_level(level_id, GameSession.difficulty.level)
		_restart())
	director.sounded.connect(AudioManager.play)
	director.enemy_spawned.connect(_on_enemy_spawned)
	var health: Health = player.combat.health
	health.damaged.connect(func(_hit: HitData, amount: float) -> void: SaveManager.data.run.damage += amount)
	health.died.connect(_on_defeated)
	player.combat.combo.changed.connect(func(count: int) -> void:
		SaveManager.data.run.best_combo = maxi(int(SaveManager.data.run.best_combo), count))
	var restart: Button = pause_menu.add_button("Restart from checkpoint", func() -> void:
		pause_menu.close()
		_restart())
	pause_menu.content.move_child(restart, 2)
	for barrel: Node in get_tree().get_nodes_in_group(&"barrels"):
		barrel.exploded.connect(func(at: Vector2) -> void:
			feedback.explode(at)
			AudioManager.play(&"explosion"))
	add_child(_tracker)
	_tracker.start(player, director)
	_tracker.stage_reached.connect(_on_stage_reached)
	_prepare_notes()
	_run.call_deferred()


func _physics_process(delta: float) -> void:
	if not is_finished:
		SaveManager.data.run.time += delta
	if _area != Vector2.ZERO:
		player.position.x = clampf(player.position.x, _area.x + 50.0, _area.y - 50.0)
	_idle = 0.0 if absf(player.velocity.x) > 60.0 or is_fighting else _idle + delta
	var ahead: float = goal.x - player.position.x
	hud.direction = int(signf(ahead)) if _idle > IDLE_BEFORE_ARROW and goal != Vector2.ZERO and absf(ahead) > 260.0 else 0
	if _defeat_wait > 0.0:
		_defeat_wait -= delta
		if _defeat_wait <= 0.0:
			_restart()
	ticked.emit()


func pause(notice: String = "") -> void:
	if dialogue.is_playing() or results.visible:
		return
	super(notice if not notice.is_empty() else _describe_objectives())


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
	goal = Vector2(x, 830.0)
	while player.position.x < x:
		await ticked


func use(item: Interactable) -> void:
	enable(item)
	goal = item.global_position
	await item.interacted
	disable(item)


func enable(item: Interactable) -> void:
	item.monitorable = true


func disable(item: Interactable) -> void:
	item.monitorable = false


## Locks the view around the player until every wave is beaten.
func fight(encounter: EncounterData, music_intensity: float = 1.0) -> void:
	var before: Vector2 = _area
	var middle: float = clampf(player.position.x, _area.x + LOCK_HALF_WIDTH, maxf(_area.y - LOCK_HALF_WIDTH, _area.x + LOCK_HALF_WIDTH))
	set_area(middle - LOCK_HALF_WIDTH, minf(middle + LOCK_HALF_WIDTH, _area.y))
	director.bounds = Rect2(_area.x + 60.0, 660.0, _area.y - _area.x - 120.0, 340.0)
	director.spawn_limits = before + Vector2(40.0, -40.0)
	is_fighting = true
	AudioManager.intensity = music_intensity
	director.start(encounter)
	await director.finished
	is_fighting = false
	AudioManager.intensity = 0.0
	set_area(before.x, before.y)
	_idle = IDLE_BEFORE_ARROW


## Limits where the player and the camera can go.
func set_area(from: float, to: float) -> void:
	_area = Vector2(from, to)
	camera.bounds = _area


## Opens a section. After loading, the player is placed at its start; otherwise he simply walks on.
func enter(start: Vector2, end_x: float, is_loading: bool, first_x: float) -> void:
	if is_loading:
		player.respawn(start)
	set_area(maxf(minf(start.x, player.position.x) - BACK_ROOM, first_x), end_x)
	if is_loading:
		camera.snap()


# --- Flow

func _run() -> void:
	player.combat.loadout.from_data(SaveManager.data.loadout)
	player.combat.fury.gauge = 0.0
	player.combat.fury.add(float(SaveManager.data.loadout.gauge))
	var first: int = maxi(sections.find(StringName(SaveManager.data.checkpoint)), 0)
	for i: int in range(first, sections.size()):
		section = sections[i]
		_save_checkpoint()
		if i > first:
			hud.show_notice("Checkpoint")
			AudioManager.play(&"checkpoint", -4.0)
		await call("_play_%s" % section, i == first)
	_complete()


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
	var run: Dictionary = SaveManager.data.run.duplicate()
	var info: Dictionary = Campaign.get_level(level_id)
	var stars: int = Campaign.rate(info, run)
	var parts: int = SaveManager.complete_level(level_id, stars, run.time)
	$Hud.hide()
	results.show_results(info, run, stars, parts)
	completed.emit(stars)


## Marks an optional objective as done for this run.
func complete_objective(id: String) -> void:
	if id in SaveManager.data.run.objectives:
		return
	SaveManager.data.run.objectives.append(id)
	hud.show_notice("Optional objective complete")
	AudioManager.play(&"fury_ready", -6.0)


## Notes are placed in the scene under Actors/Notes, named after their collectible.
func _prepare_notes() -> void:
	for item: Interactable in get_tree().get_nodes_in_group(&"notes"):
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
			dialogue.scenes[id] = [{"text": "%s: %s" % [note.title, note.text]}]
	await talk(id)
	_check_notes()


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
	AudioManager.play(&"fury_ready", -4.0)


func _on_defeated(_hit: HitData) -> void:
	SaveManager.data.run.defeats = int(SaveManager.data.run.defeats) + 1
	fail("Get up. She's waiting.")


## Returns to the last checkpoint after a moment.
func fail(message: String) -> void:
	if _defeat_wait > 0.0 or is_finished:
		return
	titles.show_title("", message, DEFEAT_DELAY)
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


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy is Boss:
		enemy.phase_started.connect(func(_boss: Boss, _phase: BossPhase) -> void: AudioManager.intensity = 1.0)
		enemy.defeated.connect(func(_boss: Enemy) -> void:
			feedback.slow_down(0.9)
			camera.shake(0.8)
			titles.show_title("", enemy.data.defeat_line, 2.4))
