extends MenuScreen
## The first screen.

var _new_game: NewGameMenu = NewGameMenu.new()
var _levels: LevelSelectMenu = LevelSelectMenu.new()
var _weapons: WeaponsMenu = WeaponsMenu.new()
var _collection: CollectionMenu = CollectionMenu.new()
var _credits: CreditsMenu = CreditsMenu.new()
var _practice: PracticeMenu = PracticeMenu.new()
var _continue: ComicButton
var _notice: ComicCaption

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	# Loading can fail safely: then only a new game is offered.
	var loaded: bool = SaveManager.has_save() and SaveManager.load_save()
	super()
	_notice.text = SaveManager.notice
	_notice.visible = not SaveManager.notice.is_empty()
	var target: Dictionary = Campaign.get_continue() if loaded else {}
	_continue.visible = not target.is_empty()
	if _continue.visible:
		_continue.text = "Continue%s%s" % [ComicButton.SPLIT, target.title]
		(backdrop as CoverArt).issue = "No. %d   %s" % [Campaign.get_levels().find(target) + 1, target.title]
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
	AudioManager.play_music(&"ending" if GameSession.shows_credits else &"menu")
	_last_focus = null
	restore_focus()
	enter()
	if GameSession.shows_credits:
		GameSession.shows_credits = false
		_credits.open()


## Resumes a checkpoint, or opens the next level of the story.
func _resume() -> void:
	var target: Dictionary = Campaign.get_continue()
	if SaveManager.data.checkpoint == "":
		SaveManager.begin_level(target.id, GameSession.difficulty.level)
	_play()


func _play() -> void:
	SceneRouter.go_to(Campaign.get_level(SaveManager.data.current_level).scene)


func _title() -> String:
	return ""


func _create_backdrop() -> MenuBackdrop:
	return CoverArt.new()


func _build() -> void:
	# The name stands above, drawn by the cover.
	title.words = ""
	title.custom_minimum_size.y = 336.0
	_notice = add_caption()
	_continue = add_button("Continue", _resume)
	_continue.custom_minimum_size.y = 118.0
	var fresh: ComicButton = add_button("New game", _new_game.open)
	fresh.custom_minimum_size.y = 100.0
	var grid: GridContainer = add_grid(2)
	for entry: Array in [["Level selection", _levels.open], ["Weapons", _weapons.open], ["Collection", _collection.open], ["Practice", _practice.open], ["Settings", func() -> void: _controls.open()], ["Credits", _credits.open]]:
		add_button(entry[0], entry[1], grid)
	var leave: Button = add_button("Exit", func() -> void: get_tree().quit())
	# Down the left side, from top to bottom.
	fresh.focus_neighbor_bottom = fresh.get_path_to(grid.get_child(0))
	leave.focus_neighbor_top = leave.get_path_to(grid.get_child(4))


## There is nothing behind this screen, and quitting on one press would be too easy.
func _cancel() -> void:
	pass
