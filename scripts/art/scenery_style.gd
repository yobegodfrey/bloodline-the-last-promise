class_name SceneryStyle
extends RefCounted
## What makes the streets and rooms of one level look like nowhere else. The values come from data/levels/scenery.json.

const PATH: String = "res://data/levels/scenery.json"

const KEYS: Array[StringName] = [&"walls", &"lights", &"neons", &"signs", &"graffiti", &"posters", &"billboards", &"buildings", &"vehicles", &"lit", &"decay", &"shut", &"is_wet", &"props", &"traffic", &"crowd", &"haze", &"board", &"doors"]

static var _loaded: Dictionary = {}

var walls: Array[Color] = [Color(0.3, 0.2, 0.28), Color(0.2, 0.23, 0.36), Color(0.34, 0.24, 0.24), Color(0.22, 0.27, 0.32)]
var lights: Array[Color] = [Color(0.98, 0.78, 0.42), Color(0.5, 0.75, 0.95)]
var neons: Array[Color] = [Color(1.0, 0.35, 0.5), Color(0.35, 0.9, 1.0), Color(1.0, 0.75, 0.25), Color(0.55, 1.0, 0.6), Color(0.85, 0.5, 1.0)]
## Share of windows with somebody at home.
var lit: float = 0.38
## 0 is well kept, 1 is falling down.
var decay: float = 0.25
## Share of shops that are closed.
var shut: float = 0.3
## Kinds of building that stand here, from FacadeArt.KINDS.
var buildings: PackedStringArray = ["brick", "stone", "loft"]
var signs: PackedStringArray = ["LUCKY'S NOODLES", "PAWN & LOAN", "NITE OWL LAUNDRY", "SAL'S BARBER", "RECORD CELLAR", "CORNER GROCER"]
var graffiti: PackedStringArray = ["NO SAINTS", "RIVER KINGS", "WAKE UP"]
var posters: PackedStringArray = ["MISSING", "FIGHT NITE", "VOTE"]
## Words on hoardings; | begins a new line.
var billboards: PackedStringArray = ["LUXURY LIVING|COMING SOON", "NEW CITY|NEW YOU", "VOTE HAYES|SAFE STREETS", "MERIDIAN|SLEEP WELL", "LOANS TODAY|PAY LATER"]
## Laid thinly over everything behind the fighters, so they stand out.
## What is written over a garage, and on the doors of a corridor.
var board: String = "CROSS & M. AUTO REPAIR"
var doors: Array = ["HOMICIDE", "EVIDENCE", "BRIEFING", "ARMOURY", "CELLS", "COMMANDER HAYES"]
var haze: Color = Color(0.12, 0.11, 0.25, 0.16)
var is_wet: bool = true
## Vehicles that may stand at the kerb, and the chance for each place.
var vehicles: PackedStringArray = ["car", "hatch", "van", "taxi", "bike"]
var traffic: float = 0.45
## People on the pavement in each block of street.
var crowd: int = 0
## Rows of [kind, x, options] painted into the street.
var props: Array = []


static func get_data(level_id: String) -> Dictionary:
	return (load(PATH) as JSON).data.get(level_id, {})


static func get_for(level_id: String) -> SceneryStyle:
	if not _loaded.has(level_id):
		var style: SceneryStyle = SceneryStyle.new()
		style._read(get_data(level_id))
		_loaded[level_id] = style
	return _loaded[level_id]


## The same style with some of its values changed, for one district.
func copy(changes: Dictionary) -> SceneryStyle:
	var other: SceneryStyle = SceneryStyle.new()
	for key: StringName in KEYS:
		other.set(key, get(key))
	other._read(changes)
	return other


## The style of the level that `node` belongs to.
static func find(node: Node) -> SceneryStyle:
	return get_for(find_level(node))


static func find_level(node: Node) -> String:
	while node != null:
		if &"level_id" in node:
			return node.get(&"level_id")
		node = node.get_parent()
	return ""


func _read(data: Dictionary) -> void:
	for key: String in ["walls", "lights", "neons"]:
		if data.has(key):
			var colors: Array[Color] = []
			colors.assign(data[key].map(func(code: String) -> Color: return Color(code)))
			set(key, colors)
	for key: String in ["signs", "graffiti", "posters", "billboards", "buildings", "vehicles"]:
		if data.has(key):
			set(key, PackedStringArray(data[key]))
	for key: String in ["lit", "decay", "shut", "is_wet", "props", "traffic", "crowd", "board", "doors"]:
		if data.has(key):
			set(key, data[key])
	if data.has("haze"):
		haze = Color(data.haze)
