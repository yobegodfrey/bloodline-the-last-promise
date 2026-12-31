class_name PlayableStage
extends Node2D
## Shared behaviour of every scene with a player: pausing, touch controls, camera bounds, disconnection.

const MENU: String = "res://scenes/main_menu/main_menu.tscn"

@export var stage_width: float = 5400.0

var _weapons_menu: WeaponsMenu

@onready var player: Player = $Actors/Player
@onready var pause_menu: PauseMenu = $Menus/PauseMenu
@onready var camera: GameCamera = $GameCamera
@onready var touch: TouchControls = $Hud/TouchControls


func _ready() -> void:
	camera.bounds = Vector2(0.0, stage_width)
	camera.snap()
	pause_menu.quit_requested.connect(_quit)
	pause_menu.closed.connect(_on_resumed)
	pause_menu.weapons_requested.connect(_open_weapons)
	InputManager.controller_disconnected.connect(_on_controller_disconnected)
	player.combat.fury.changed.connect(func(_value: float) -> void: _show_fury())
	_show_fury()
	player.input.interact_changed.connect(touch.set_can_interact)
	touch.set_can_interact(player.input.can_interact)
	print("Stage ready: %s on %s, viewport %s" % [name, OS.get_name(), get_viewport_rect().size])


## The page with the weapons is made when it is asked for the first time.
func _open_weapons() -> void:
	if _weapons_menu == null:
		_weapons_menu = WeaponsMenu.new()
		_weapons_menu.loadout = player.combat.loadout
		pause_menu.add_submenu(_weapons_menu)
	_weapons_menu.open()


func _show_fury() -> void:
	touch.set_can_unleash(player.combat.fury.gauge >= GhostFury.MAXIMUM)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		pause()


func pause(notice: String = "") -> void:
	touch.release_all()
	$Hud.hide()
	pause_menu.pause(notice)


func _on_resumed() -> void:
	player.input.clear()
	$Hud.show()


func _on_controller_disconnected(_device: int, was_active: bool) -> void:
	if was_active:
		pause("Controller disconnected. Reconnect it, or continue with another input.")


func _quit() -> void:
	get_tree().paused = false
	SceneRouter.go_to(MENU)


## Things to throw, to drop on people and to set off. Each entry is [kind, place, seconds until a new one, or 0].
func place_objects(where: Node2D, entries: Array) -> void:
	for entry: Array in entries:
		var thing: Node2D
		if Throwable.KINDS.has(StringName(entry[0])):
			thing = Throwable.new()
			thing.kind = StringName(entry[0])
			thing.respawn_time = entry[2]
		elif Breakable.KINDS.has(StringName(entry[0])):
			thing = Breakable.new()
			thing.kind = StringName(entry[0])
		elif entry[0] == "gate":
			thing = LiftGate.new()
		elif entry[0] in ["steam", "spark", "hydrant"]:
			thing = MachineTrap.new()
			thing.kind = entry[0]
		else:
			thing = HangingObject.new()
			thing.kind = entry[0]
			thing.respawn_time = entry[2]
		thing.position.x = entry[1]
		where.add_child(thing)


## Practice places get a street of their own: the same scenery as the story, in the style called "arena".
func dress(theme: String, variant: int) -> void:
	for name_: String in ["Buildings", "Street", "Kerb"]:
		get_node(name_).hide()
	Backdrop.build(self, "arena")
	var scenery: Node2D = Node2D.new()
	scenery.name = "Scenery"
	add_child(scenery)
	move_child(scenery, 1)
	for i: int in ceili(stage_width / 1600.0) + 1:
		var block: StreetArt = StreetArt.new()
		block.theme = theme
		block.variant = variant + i
		block.position.x = i * 1600.0 - 200.0
		scenery.add_child(block)
		block.style = SceneryStyle.get_for("arena")
