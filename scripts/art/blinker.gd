class_name Blinker
extends RefCounted
## Closes a character's eyes for a moment now and then. Everyone has a rhythm of their own, so a crowd never blinks
## together. Only the eyelids change: brows and mouth keep the expression.

## Seconds between two blinks.
const PAUSE: Vector2 = Vector2(1.8, 5.6)
const HALF: float = 0.035
const SHUT: float = 0.07
## Some blinks come in pairs.
const TWICE: float = 0.16
const HALF_MARK: String = "_half"
const SHUT_MARK: String = "_shut"
## Eyes that are wide with shock stay open, and laughing ones are closed already.
const STARING: Array[StringName] = [&"shocked", &"laughing"]

static var _names: Dictionary = {}

var _wait: float = randf_range(0.4, PAUSE.y)
var _age: float = -1.0
var _again: bool = false


func update(delta: float) -> void:
	if _age >= 0.0:
		_age += delta
		if _age > HALF * 2.0 + SHUT:
			_age = -1.0
			_wait = 0.09 if _again else randf_range(PAUSE.x, PAUSE.y)
			_again = false
		return
	_wait -= delta
	if _wait <= 0.0:
		_age = 0.0
		_again = randf() < TWICE and _wait > -1.0


## The mood to draw right now.
func apply(mood: StringName) -> StringName:
	if _age < 0.0 or mood in STARING:
		return mood
	return get_name(mood, SHUT_MARK if _age > HALF and _age < HALF + SHUT else HALF_MARK)


## Eyes that stay shut, for the dead.
static func get_shut(mood: StringName) -> StringName:
	return get_name(mood, SHUT_MARK)


static func get_name(mood: StringName, mark: String) -> StringName:
	var key: String = String(mood) + mark
	if not _names.has(key):
		_names[key] = StringName(key)
	return _names[key]


## Splits a drawn mood into the expression and how far the eyes are open.
static func read(mood: StringName) -> Array:
	var text: String = mood
	if text.ends_with(SHUT_MARK):
		return [StringName(text.trim_suffix(SHUT_MARK)), 0.0]
	if text.ends_with(HALF_MARK):
		return [StringName(text.trim_suffix(HALF_MARK)), 0.45]
	return [mood, 1.0]
