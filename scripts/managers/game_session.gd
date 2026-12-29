extends Node
## State of the current playthrough that must survive scene changes. Saving arrives in step 8.

signal difficulty_changed(difficulty: DifficultyData)

const DIFFICULTIES: Array[DifficultyData] = [
	preload("res://resources/difficulty/easy.tres"),
	preload("res://resources/difficulty/medium.tres"),
	preload("res://resources/difficulty/hard.tres"),
]

var difficulty: DifficultyData = DIFFICULTIES[1]


## Takes full effect the next time the player respawns or an encounter starts.
func set_difficulty(level: int) -> void:
	difficulty = DIFFICULTIES[level]
	difficulty_changed.emit(difficulty)
