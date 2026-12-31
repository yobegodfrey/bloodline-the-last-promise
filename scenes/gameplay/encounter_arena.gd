class_name EncounterArena
extends PlayableStage
## Step 6 test scene for enemies, groups and the first boss. Not game content.

const RESULT_DELAY: float = 2.6
## One of each, so everything can be tried here.
const PRACTICE_OBJECTS: Array = [
	["engine", 960, 12], ["box", 1130, 12], ["bottle", 1290, 12], ["bin", 1420, 12], ["stack", 700, 0], ["drum", 1900, 12], ["tyre", 2050, 12], ["gas", 2180, 12], ["lamp", 2330, 12],
	["hydrant", 2480, 0], ["steam", 2680, 0], ["trolley", 2860, 12], ["booth", 3560, 0], ["chair", 3200, 12], ["vending", 3680, 0], ["spark", 3420, 0],
]

var _result: String = ""
var _result_wait: float = 0.0

@onready var director: EncounterDirector = $EncounterDirector
@onready var select: EncounterSelect = $Menus/EncounterSelect
@onready var feedback: ImpactFeedback = $ImpactFeedback
@onready var _hud: EncounterHud = $Hud/EncounterHud
@onready var _debug: CombatDebugDraw = $CombatDebugDraw
@onready var _start: Vector2 = player.position


func _ready() -> void:
	super()
	dress("street", 40)
	for barrel: Node in [$Actors/BarrelA, $Actors/BarrelB]:
		barrel.exploded.connect(func(at: Vector2) -> void:
			feedback.explode(at)
			$Sounds.play(&"explosion"))
	director.sounded.connect(AudioManager.play_at)
	var callouts: CombatCallouts = CombatCallouts.new()
	$Actors.add_child(callouts)
	callouts.watch(player, director)
	var voices: CombatVoices = CombatVoices.new()
	add_child(voices)
	voices.watch(player, director)
	voices.spoke.connect(callouts.quote)
	director.wave_started.connect(func(number: int, total: int) -> void:
		if total > 1:
			_hud.show_title("Wave %d of %d" % [number, total], "", 1.4))
	director.enemy_defeated.connect(_on_enemy_defeated)
	director.finished.connect(_on_finished)
	player.combat.health.died.connect(func(_hit: HitData) -> void: _finish("You were defeated. Try again?"))
	pause_menu.add_button("Choose another fight", func() -> void:
		pause_menu.close()
		open_select(""))
	pause_menu.add_button("Show hit volumes", func() -> void: _debug.visible = not _debug.visible)
	select.chosen.connect(begin)
	select.left.connect(_quit)
	place_objects($Actors, PRACTICE_OBJECTS)
	open_select("")


func _physics_process(delta: float) -> void:
	if _result_wait > 0.0:
		_result_wait -= delta
		if _result_wait <= 0.0:
			open_select(_result)


func pause(notice: String = "") -> void:
	if not select.visible:
		super(notice)


func open_select(result: String) -> void:
	_result_wait = 0.0
	touch.release_all()
	$Hud.hide()
	get_tree().paused = true
	select.show_result(result)


func begin(encounter: EncounterData) -> void:
	select.hide()
	get_tree().paused = false
	$Hud.show()
	_result_wait = 0.0
	player.input.clear()
	player.respawn(_start)
	player.combat.loadout.refill()
	player.combat.fury.gauge = 0.0
	camera.snap()
	director.start(encounter)


func _on_enemy_defeated(enemy: Enemy) -> void:
	if enemy is Boss:
		feedback.slow_down(0.9)
		camera.shake(0.8)
		_hud.show_title("", enemy.data.defeat_line, RESULT_DELAY)


func _on_finished() -> void:
	if player.combat.health.is_dead():
		return
	player.state_machine.change_to(&"Victory")
	_finish("Victory! %d%% health left." % ceili(100.0 * player.combat.health.current / player.combat.health.maximum))


func _finish(result: String) -> void:
	# Whichever comes first counts, so a late bullet cannot turn a win into a loss.
	if _result_wait <= 0.0:
		_result = result
		_result_wait = RESULT_DELAY
