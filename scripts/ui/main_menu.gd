extends MenuScreen
## The first screen.

# Each page is made when it is opened for the first time, so the cover is there sooner.
var _new_game: NewGameMenu:
	get:
		if _new_game == null:
			_new_game = NewGameMenu.new()
			add_submenu(_new_game)
			_new_game.started.connect(func(level: int) -> void:
				SaveManager.start_new(level)
				_play())
		return _new_game
var _levels: LevelSelectMenu:
	get:
		if _levels == null:
			_levels = LevelSelectMenu.new()
			add_submenu(_levels)
			_levels.chosen.connect(func(level_id: String, difficulty: int) -> void:
				SaveManager.begin_level(level_id, difficulty)
				_play())
		return _levels
var _weapons: WeaponsMenu:
	get:
		if _weapons == null:
			_weapons = WeaponsMenu.new()
			add_submenu(_weapons)
		return _weapons
var _collection: CollectionMenu:
	get:
		if _collection == null:
			_collection = CollectionMenu.new()
			add_submenu(_collection)
		return _collection
var _credits: CreditsMenu:
	get:
		if _credits == null:
			_credits = CreditsMenu.new()
			add_submenu(_credits)
		return _credits
var _practice: PracticeMenu:
	get:
		if _practice == null:
			_practice = PracticeMenu.new()
			add_submenu(_practice)
		return _practice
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
	# The shared frame is created last, so bring the scene's own sub-menu back on top of it.
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)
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
	var fresh: ComicButton = add_button("New game", func() -> void: _new_game.open())
	fresh.custom_minimum_size.y = 100.0
	var grid: GridContainer = add_grid(2)
	for entry: Array in [
		["Level selection", func() -> void: _levels.open()], ["Weapons", func() -> void: _weapons.open()], ["Collection", func() -> void: _collection.open()],
		["Practice", func() -> void: _practice.open()], ["Settings", func() -> void: _controls.open()], ["Credits", func() -> void: _credits.open()],
	]:
		add_button(entry[0], entry[1], grid)
	var leave: Button = add_button("Exit", func() -> void: get_tree().quit())
	# Down the left side, from top to bottom.
	fresh.focus_neighbor_bottom = fresh.get_path_to(grid.get_child(0))
	leave.focus_neighbor_top = leave.get_path_to(grid.get_child(4))


## There is nothing behind this screen, and quitting on one press would be too easy.
func _cancel() -> void:
	pass


## On the cover the Menu button starts whatever is chosen, as on any title screen.
func _press_menu() -> void:
	var chosen: Button = get_viewport().gui_get_focus_owner() as Button
	if chosen != null and content.is_ancestor_of(chosen):
		chosen.pressed.emit()
