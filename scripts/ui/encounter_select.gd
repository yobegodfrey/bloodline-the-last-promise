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

var _result: Label
var _difficulty: Button


func show_result(text: String) -> void:
	_result.text = text
	open()


func _title() -> String:
	return "Enemies and boss"


func _build() -> void:
	_result = Label.new()
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_result)
	_difficulty = add_button("", _cycle_difficulty)
	_refresh()
	for encounter: EncounterData in ENCOUNTERS:
		add_button(encounter.title, func() -> void: chosen.emit(encounter))
	for enemy: EnemyData in PRACTICE:
		add_button("Practice: %s" % enemy.display_name, func() -> void: chosen.emit(EncounterData.create_single(enemy)))
	add_button("Quit to menu", left.emit)


func _cycle_difficulty() -> void:
	GameSession.set_difficulty((GameSession.difficulty.level + 1) % GameSession.DIFFICULTIES.size())
	_refresh()


func _refresh() -> void:
	_difficulty.text = "Difficulty: %s" % GameSession.difficulty.display_name


func _cancel() -> void:
	left.emit()
