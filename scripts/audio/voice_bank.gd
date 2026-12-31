class_name VoiceBank
extends RefCounted
## Which recording belongs to which words. The list is made by tools/voice together with the recordings, so that a line, its
## speaker, its file, its length and the movement of the mouth always come from the same place.
##
## Story lines have an id such as "level_01/opening/3" or "level_01/arcade.in/0". Words that are shown on their own, such as
## what a boss shouts, are found by the words themselves: "headline/Melt!". What is shouted in a fight belongs to a speaker
## and an occasion, with several takes for each.

const LIST: String = "res://data/voice/voices.json"
const FOLDER: String = "res://assets/voice/"
## Pictures of the mouth in a second.
const MOUTH_RATE: float = 20.0

static var _lines: Dictionary = {}
static var _fight: Dictionary = {}


static func _read() -> void:
	if not _lines.is_empty():
		return
	var file: JSON = load(LIST) as JSON
	if file == null or not file.data is Dictionary:
		push_error("The list of voices cannot be read")
		_lines = {"": {}}
		return
	_lines = file.data.story
	_fight = file.data.fight


## {"file", "speaker", "text", "seconds", "mouth"}, or empty when nobody says this.
static func get_line(id: String) -> Dictionary:
	_read()
	return _lines.get(id, {})


static func get_ids() -> Array:
	_read()
	return _lines.keys()


## The id for words that stand on their own.
static func get_headline_id(words: String) -> String:
	return "headline/" + words.replace("\n", " ")


## All takes for an occasion: Array of [file, words, seconds]. Sounds without words have empty words.
static func get_takes(speaker: StringName, occasion: StringName) -> Array:
	_read()
	return _fight.get(String(speaker), {}).get(String(occasion), [])


static func get_occasions(speaker: StringName) -> Array:
	_read()
	return _fight.get(String(speaker), {}).keys()


static func can_fight(speaker: StringName) -> bool:
	_read()
	return _fight.has(String(speaker))


static func get_file_path(file: String) -> String:
	return "%s%s.res" % [FOLDER, file]


## How wide the mouth is open at a moment of a line, from 0 to 1.
static func get_mouth(line: Dictionary, at: float) -> float:
	var frames: String = line.get("mouth", "")
	var i: int = int(at * MOUTH_RATE)
	return float(frames[i].to_int()) / 9.0 if at >= 0.0 and i < frames.length() else 0.0
