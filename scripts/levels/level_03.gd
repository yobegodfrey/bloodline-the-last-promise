extends Level
## Broken Promises: into a warehouse by night, past searchlights, to free Dez.

const FLOOR: Vector2 = Vector2(8800, 20000)
const CELLS: Vector2 = Vector2(20800, 24000)
const LINE: Vector2 = Vector2(24800, 34400)
const ARENA: Vector2 = Vector2(31400, 34200)


func _ready() -> void:
	sections = [&"yard", &"racks", &"cells", &"line", &"boss"]
	super()
	for item: String in ["SideDoor", "Fuse1", "Fuse2", "FreeDez", "RackDoor"]:
		disable(get_node("Actors/" + item))


func _play_yard(is_loading: bool) -> void:
	enter(Vector2(500, 860), 8000.0, is_loading, 0.0)
	AudioManager.play_music(&"warehouse")
	AudioManager.play_ambience(&"hum", -24.0)
	await talk("opening")
	titles.show_title("Level 3", "Broken Promises", 3.0)
	hud.set_objective("Reach the side door unseen")
	hud.show_hint("Stay out of the light. A blow from behind does triple damage", 12.0)
	place_guards([["street_fighter", 2500], ["gunman", 3700], ["street_fighter", 5300], ["street_fighter", 6000]], &"warehouse")
	await sneak_to(7300.0)
	if was_seen():
		await talk("seen")
		await fight_wave("dock_door")
	else:
		await talk("unseen")
	await use($Actors/SideDoor)
	AudioManager.play(&"door")


func _play_racks(is_loading: bool) -> void:
	await arrive(Vector2(9200, 860), FLOOR, is_loading)
	AudioManager.play_music(&"warehouse")
	hud.set_objective("Find where they keep Dez")
	await reach(11700.0)
	hud.show_hint("Strike the yellow lever to drop the load on whoever stands under it", 12.0)
	await fight_wave("racks")
	hud.show_hint("Jump and strike what hangs overhead. {attack_heavy} at a valve or fuse box turns it on them", 12.0)
	hud.set_objective("Get past the night shift")
	place_guards([["street_fighter", 15000], ["shield_bearer", 16900], ["gunman", 17700], ["street_fighter", 18300]], &"warehouse")
	await sneak_to(19300.0)
	await use($Actors/RackDoor)
	AudioManager.play(&"unlock")


func _play_cells(is_loading: bool) -> void:
	await arrive(Vector2(21100, 860), CELLS, is_loading)
	AudioManager.play_music(&"warehouse")
	hud.set_objective("Cut the power at both boxes")
	await talk("cells")
	for item: Interactable in [$Actors/Fuse1, $Actors/Fuse2]:
		await use(item)
		item.get_node("Look").open = true
		AudioManager.play(&"power_down")
	await fight_wave("cells", CELLS)
	hud.set_objective("Untie Dez")
	await use($Actors/FreeDez)
	AudioManager.stop_music()
	await talk("dez")


func _play_line(is_loading: bool) -> void:
	await arrive(Vector2(25100, 860), LINE, is_loading)
	AudioManager.play_music(&"warehouse")
	hud.set_objective("Get out through the loading line")
	hud.show_hint("Wait for the steam to stop, then move", 9.0)
	await reach(28600.0)
	await fight_wave("press")
	await reach(30700.0)


func _play_boss(is_loading: bool) -> void:
	enter(Vector2(30700, 860), LINE.y, is_loading, LINE.x)
	AudioManager.play_music(&"warehouse")
	hud.set_objective("Reach the exit")
	await reach(32000.0)
	await talk("boss_before")
	hud.set_objective("Beat the Warehouse Boss")
	hud.show_hint("Blades slide off his armour. Drop a load on him to break it", 12.0)
	await fight_boss("boss", ARENA)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
