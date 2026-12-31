class_name EncounterSelect
extends MenuScreen
## Development menu: choose a difficulty and a fight.

signal chosen(encounter: EncounterData)
signal left

const ENCOUNTERS: Array[EncounterData] = [
	preload("res://resources/encounters/street_brawl.tres"),
	preload("res://resources/encounters/alley_ambush.tres"),
	preload("res://resources/encounters/elite_crew.tres"),
	preload("res://resources/encounters/street_enforcer.tres"),
]
const PRACTICE: Array[EnemyData] = [
	preload("res://resources/enemies/street_fighter.tres"),
	preload("res://resources/enemies/gunman.tres"),
	preload("res://resources/enemies/bruiser.tres"),
	preload("res://resources/enemies/assassin.tres"),
	preload("res://resources/enemies/elite_fighter.tres"),
	preload("res://resources/enemies/shield_bearer.tres"),
	preload("res://resources/enemies/mini_boss.tres"),
	preload("res://resources/enemies/knifer.tres"),
	preload("res://resources/enemies/acrobat.tres"),
	preload("res://resources/enemies/warden.tres"),
	preload("res://resources/enemies/breaker.tres"),
	preload("res://resources/enemies/ringleader.tres"),
]

var _result: ComicCaption
var _difficulty: Button


func show_result(text: String) -> void:
	_result.text = text
	_result.visible = not text.is_empty()
	open()


func _title() -> String:
	return "Enemies and boss"


func _get_scene() -> Dictionary:
	return {
		"actor": &"mabullet", "size": 180.0, "at": Vector2(0.46, 0.6), "bubble": "Who is first?", "voice": &"voice_mabullet",
		"top": Color(0.2, 0.08, 0.14), "bottom": Color(0.8, 0.28, 0.2), "skyline": ["#3c1422", 0.5, "#ffb070"],
	}


func _build() -> void:
	_result = add_caption()
	_result.hide()
	_difficulty = add_button("", _change_difficulty.bind(1))
	add_ways(_difficulty, _change_difficulty)
	_refresh()
	var fights: GridContainer = add_grid(2)
	for encounter: EncounterData in ENCOUNTERS:
		add_button(encounter.title, func() -> void: chosen.emit(encounter), fights)
	add_heading("One at a time")
	var grid: GridContainer = add_grid(4)
	for enemy: EnemyData in PRACTICE:
		add_card(enemy.display_name, func() -> void: chosen.emit(EncounterData.create_single(enemy)), CardArt.head(enemy.id, &"angry", Cast.get_look(enemy.id).accent.darkened(0.25)), 230.0, grid)
	add_button("Quit to menu", left.emit)


func _change_difficulty(step: int) -> void:
	GameSession.set_difficulty(posmod(GameSession.difficulty.level + step, GameSession.DIFFICULTIES.size()))
	_refresh()


func _refresh() -> void:
	_difficulty.text = "Difficulty:  %s" % GameSession.difficulty.display_name


func _cancel() -> void:
	left.emit()
