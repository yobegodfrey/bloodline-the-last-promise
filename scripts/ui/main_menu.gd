extends MenuScreen
## The first screen.

var _new_game: NewGameMenu = NewGameMenu.new()
var _levels: LevelSelectMenu = LevelSelectMenu.new()
var _weapons: WeaponsMenu = WeaponsMenu.new()
var _collection: CollectionMenu = CollectionMenu.new()
var _credits: CreditsMenu = CreditsMenu.new()
var _practice: PracticeMenu = PracticeMenu.new()
var _continue: Button
var _notice: Label
var _time: float = 0.0

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	# Loading can fail safely: then only a new game is offered.
	var loaded: bool = SaveManager.has_save() and SaveManager.load_save()
	super()
	_notice.text = SaveManager.notice
	_notice.visible = not SaveManager.notice.is_empty()
	_continue.visible = loaded and SaveManager.data.checkpoint != ""
	for menu: MenuScreen in [_new_game, _levels, _weapons, _collection, _credits, _practice]:
		add_submenu(menu)
	# The shared frame is created last, so bring the scene's own sub-menu back on top of it.
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)
	_new_game.started.connect(func(level: int) -> void:
		SaveManager.start_new(level)
		_play())
	_levels.chosen.connect(func(level_id: String, difficulty: int) -> void:
		SaveManager.begin_level(level_id, difficulty)
		_play())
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


func _play() -> void:
	SceneRouter.go_to(Campaign.get_level(SaveManager.data.current_level).scene)


func _get_shade() -> float:
	return 0.5


func _title() -> String:
	return "BLOODLINE: THE LAST PROMISE"


func _build() -> void:
	_notice = add_label()
	_continue = add_button("Continue", _play)
	add_button("New game", _new_game.open)
	add_button("Level selection", _levels.open)
	add_button("Weapons", _weapons.open)
	add_button("Collection", _collection.open)
	add_button("Settings", func() -> void: _controls.open())
	add_button("Practice", _practice.open)
	add_button("Credits", _credits.open)
	add_button("Exit", func() -> void: get_tree().quit())


## There is nothing behind this screen, and quitting on one press would be too easy.
func _cancel() -> void:
	pass
