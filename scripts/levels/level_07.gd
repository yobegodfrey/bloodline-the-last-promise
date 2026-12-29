extends Level
## Dead City: his old neighbourhood, and a run across its roofs to Razor.

const STREET: Vector2 = Vector2(0, 9600)
const ROOFS: Vector2 = Vector2(10400, 26400)
const ARENA: Vector2 = Vector2(23500, 26300)


func _ready() -> void:
	sections = [&"street", &"block", &"roofs", &"tower", &"boss"]
	super()
	for item: String in ["AskNeighbour", "FireEscape"]:
		disable(get_node("Actors/" + item))


func _play_street(is_loading: bool) -> void:
	enter(Vector2(500, 860), 5000.0, is_loading, 0.0)
	AudioManager.play_music(&"rooftops")
	AudioManager.play_ambience(&"rain", -30.0)
	await talk("opening")
	titles.show_title("Level 7", "Dead City", 3.0)
	hud.set_objective("Walk home")
	await reach(2300.0)
	hud.show_hint("They come fast. Parry with {parry}, then strike back for extra damage", 12.0)
	await fight_wave("street")
	await use($Actors/AskNeighbour)
	await talk("neighbour")


func _play_block(is_loading: bool) -> void:
	enter(Vector2(4700, 860), STREET.y, is_loading, 0.0)
	AudioManager.play_music(&"rooftops")
	hud.set_objective("Clear the block")
	await reach(6300.0)
	await fight_wave("block")
	await talk("candles")
	hud.set_objective("Climb to the roofs")
	await use($Actors/FireEscape)


func _play_roofs(is_loading: bool) -> void:
	await arrive(Vector2(10800, 860), ROOFS, is_loading)
	AudioManager.play_music(&"rooftops")
	hud.set_objective("Cross the roofs")
	hud.show_hint("Run with {sprint} and {jump} at the yellow edge", 11.0)
	await reach(13500.0)
	await fight_wave("roof_one", Vector2(12500, 14800))
	await reach(16500.0)
	await fight_wave("roof_two", Vector2(15250, 17850))
	await reach(19100.0)


func _play_tower(is_loading: bool) -> void:
	enter(Vector2(19100, 860), ROOFS.y, is_loading, 18950.0)
	AudioManager.play_music(&"rooftops")
	hud.set_objective("Reach the billboard")
	await reach(20000.0)
	await talk("tower")
	await fight_wave("tower", Vector2(18950, 21350))
	await reach(22900.0)


func _play_boss(is_loading: bool) -> void:
	enter(Vector2(22900, 860), ROOFS.y, is_loading, 22500.0)
	AudioManager.play_music(&"rooftops")
	hud.set_objective("Find Razor")
	await reach(24400.0)
	await talk("boss_before")
	hud.set_objective("Beat Razor")
	hud.show_hint("Long strings get answered. Strike two or three times, then parry the reply", 12.0)
	await fight_boss("boss", ARENA)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
