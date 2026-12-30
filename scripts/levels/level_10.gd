extends Level
## The Fortress: searchlights, gun turrets, laser gates, and a fight in the dark.

const WALLS: Vector2 = Vector2(0, 9600)
const BUNKER: Vector2 = Vector2(10400, 20000)
const CELLS: Vector2 = Vector2(20800, 24000)
const CORE: Vector2 = Vector2(24800, 28000)


func _ready() -> void:
	sections = [&"wall", &"courtyard", &"sector", &"cells", &"boss"]
	super()
	for item: String in ["Console1", "Bunker", "Console2", "Cell", "Lift"]:
		disable(get_node("Actors/" + item))


func _play_wall(is_loading: bool) -> void:
	enter(Vector2(500, 860), 6100.0, is_loading, 0.0)
	AudioManager.play_music(&"fortress")
	AudioManager.play_ambience(&"rain", -13.0)
	await talk("opening")
	titles.show_title("Level 10", "The Fortress", 3.0)
	hud.set_objective("Get past the searchlights")
	hud.show_hint("Three lights, three rhythms. Take guards from behind", 11.0)
	place_guards([["rifleman", 1700], ["elite_fighter", 2900], ["rifleman", 4000], ["shield_bearer", 4900]], &"fortress")
	await sneak_to(5600.0)
	if was_seen():
		await talk("seen")
		await fight_wave("gate")
	else:
		await talk("unseen")


func _play_courtyard(is_loading: bool) -> void:
	enter(Vector2(5600, 860), WALLS.y, is_loading, 0.0)
	AudioManager.play_music(&"fortress")
	hud.set_objective("Shut down the wall guns")
	hud.show_hint("The guns sweep one half of the yard, then the other. Stay in the half at rest, and keep the others in the line of fire", 12.0)
	_set_turrets(true)
	await reach(7300.0)
	await fight_wave("courtyard", Vector2(6000, 9300))
	await use($Actors/Console1)
	$Actors/Console1/Look.open = true
	_set_turrets(false)
	AudioManager.play(&"power_down")
	hud.set_objective("Enter the bunker")
	await use($Actors/Bunker)
	AudioManager.play(&"door")


func _play_sector(is_loading: bool) -> void:
	await arrive(Vector2(10800, 860), BUNKER, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"fortress")
	AudioManager.play_ambience(&"hum", -16.0)
	hud.set_objective("Open the inner door")
	hud.show_hint("Beams, then live floor. Jump the floor, never the beams", 11.0)
	await use($Actors/Console2)
	$Actors/Console2/Look.open = true
	AudioManager.play(&"unlock")
	await talk("sector")
	await reach(16600.0)
	await fight_wave("sector")
	hud.set_objective("Go down to the cells")
	await use($Actors/Lift)


func _play_cells(is_loading: bool) -> void:
	await arrive(Vector2(21200, 860), CELLS, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"fortress")
	await talk("cells")
	hud.set_objective("Survive the dark")
	hud.show_hint("Their eyes show where they stand. Their warnings still light up", 11.0)
	_set_dark(true)
	await fight_wave("cells", CELLS)
	_set_dark(false)
	hud.set_objective("Search the cell")
	await use($Actors/Cell)
	AudioManager.play_music(&"sorrow")
	await talk("empty_cell")


func _play_boss(is_loading: bool) -> void:
	await arrive(Vector2(25300, 860), CORE, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"fortress")
	hud.set_objective("Get out of the fortress")
	await reach(26200.0)
	await talk("boss_before")
	hud.set_objective("Beat Blackout")
	hud.show_hint("When the lights go, watch for green eyes and listen for the warning", 12.0)
	await fight_boss("boss", CORE)
	_set_dark(false)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")


## The first phase is lit. After that, he cuts the power for good.
func _on_boss_phase(_boss: Boss) -> void:
	_set_dark(true)


func _on_defeated(hit: HitData) -> void:
	super(hit)
	_set_dark(false)


func _set_dark(dark: bool) -> void:
	if darkness.is_dark != dark:
		AudioManager.play(&"power_down")
	darkness.is_dark = dark


func _set_turrets(active: bool) -> void:
	$Actors/Turret1.is_enabled = active
	$Actors/Turret2.is_enabled = active
	$Actors/Turret1.visible = active
	$Actors/Turret2.visible = active
