extends MenuScreen
## First screen: continue, new game and settings, plus the development arenas. Step 8 turns it into the
## full main menu.

const LEVEL: String = "res://scenes/levels/level_01.tscn"
const STAGE: String = "res://scenes/gameplay/movement_test.tscn"
const ARENA: String = "res://scenes/gameplay/combat_arena.tscn"
const ENCOUNTERS: String = "res://scenes/gameplay/encounter_arena.tscn"

var _new_game: NewGameMenu = NewGameMenu.new()
var _continue: Button
var _notice: Label = Label.new()
var _time: float = 0.0

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	# Loading can fail safely: then only a new game is offered.
	var loaded: bool = SaveManager.has_save() and SaveManager.load_save()
	super()
	_notice.text = SaveManager.notice
	_continue.visible = loaded and SaveManager.data.checkpoint != ""
	add_child(_new_game)
	_new_game.hide()
	_new_game.closed.connect(restore_focus)
	_new_game.started.connect(func(level: int) -> void:
		SaveManager.start_new(level)
		SceneRouter.go_to(LEVEL))
	# The shared frame is created last, so bring the sub-menu back on top of it.
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)
	AudioManager.stop_ambience()
	AudioManager.play_music(&"sorrow")
	_last_focus = null
	restore_focus()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var ratio: float = maxf(view.x / ComicArt.PAGE.x, view.y / ComicArt.PAGE.y)
	ComicArt.draw(self, Transform2D(0.0, Vector2.ONE * ratio, 0.0, (view - ComicArt.PAGE * ratio) * Vector2(0.5, 1.0)), &"title", _time)


func restore_focus() -> void:
	if is_node_ready() and not _controls.visible and not _new_game.visible:
		super()


func _get_shade() -> float:
	return 0.55


func _title() -> String:
	return "BLOODLINE: THE LAST PROMISE"


func _build() -> void:
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_notice)
	_continue = add_button("Continue", func() -> void: SceneRouter.go_to(LEVEL))
	add_button("New game", _new_game.open)
	add_button("Settings", func() -> void: _controls.open())
	add_button("Enemies and boss (practice)", func() -> void: SceneRouter.go_to(ENCOUNTERS))
	add_button("Combat arena (test)", func() -> void: SceneRouter.go_to(ARENA))
	add_button("Movement test (test)", func() -> void: SceneRouter.go_to(STAGE))
	add_button("Exit", func() -> void: get_tree().quit())


## There is nothing behind this screen, and quitting on one press would be too easy.
func _cancel() -> void:
	pass
