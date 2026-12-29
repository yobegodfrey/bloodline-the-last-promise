extends Level
## The Shipment: across moving barges and swinging containers to sink a ship full of guns.

const DOCK: Vector2 = Vector2(0, 14400)
const SHIP: Vector2 = Vector2(15200, 21600)
const QUAY: Vector2 = Vector2(22400, 25600)
const CARGO_TIME: float = 9.0
const VALVE_FIGHTS: Array[String] = ["", "engine", ""]

var _cargo_wait: float = CARGO_TIME
var _from_right: bool = true


func _ready() -> void:
	sections = [&"pier", &"barges", &"stacks", &"ship", &"valves", &"boss"]
	super()
	for item: String in ["Gangway", "Radio", "Valve1", "Valve2", "Valve3"]:
		disable(get_node("Actors/" + item))


## The crane keeps working: on the open pier, and all through the fight with its master.
func _physics_process(delta: float) -> void:
	super(delta)
	var on_pier: bool = section == &"pier" and not is_fighting and player.position.x > 2900.0 and player.position.x < 4500.0
	if not on_pier and not (section == &"boss" and is_fighting):
		return
	_cargo_wait -= delta
	if _cargo_wait <= 0.0:
		_cargo_wait = CARGO_TIME
		send_rolling("container", clampf(player.position.y, 735.0, 925.0), _from_right or on_pier, 760.0)
		_from_right = not _from_right
		AudioManager.play(&"warning")


func _play_pier(is_loading: bool) -> void:
	enter(Vector2(500, 860), 5150.0, is_loading, 0.0)
	AudioManager.play_music(&"docks")
	AudioManager.play_ambience(&"water", -10.0)
	await talk("opening")
	titles.show_title("Level 8", "The Shipment", 3.0)
	player.combat.loadout.select(&"shotgun")
	hud.set_objective("Follow the pier")
	hud.show_hint("Shotgun in hand. {shoot} up close clears a crowd", 11.0)
	await reach(1900.0)
	await fight_wave("pier")
	hud.show_hint("Containers swing along the red lane. Step out of it", 10.0)
	await reach(4600.0)


func _play_barges(is_loading: bool) -> void:
	enter(Vector2(4600, 860), 11300.0, is_loading, 0.0)
	AudioManager.play_music(&"docks")
	hud.set_objective("Cross the water on the barges")
	hud.show_hint("Wait for the barge to touch the quay, then walk on", 11.0)
	await reach(8600.0)
	await fight_wave("yard", Vector2(8000, 11100))
	await reach(11100.0)


func _play_stacks(is_loading: bool) -> void:
	enter(Vector2(11100, 860), DOCK.y, is_loading, 8000.0)
	AudioManager.play_music(&"docks")
	hud.set_objective("Board the ship")
	await reach(12600.0)
	await fight_wave("stacks", Vector2(11300, 14300))
	await use($Actors/Gangway)


func _play_ship(is_loading: bool) -> void:
	await arrive(Vector2(15500, 860), SHIP, is_loading)
	AudioManager.play_music(&"docks")
	hud.set_objective("Listen to the ship's radio")
	await use($Actors/Radio)
	AudioManager.play_music(&"sorrow")
	await talk("radio")
	AudioManager.play_music(&"docks")
	hud.set_objective("Take the deck")
	await reach(17200.0)
	await fight_wave("deck")
	await reach(18200.0)


func _play_valves(is_loading: bool) -> void:
	enter(Vector2(18200, 860), SHIP.y, is_loading, SHIP.x)
	AudioManager.play_music(&"docks")
	hud.set_objective("Open the three sea valves")
	for i: int in 3:
		var valve: Interactable = get_node("Actors/Valve%d" % (i + 1))
		await use(valve)
		valve.get_node("Look").open = true
		AudioManager.play(&"steam")
		camera.shake(0.3 + i * 0.2)
		if VALVE_FIGHTS[i] != "":
			await fight_wave(VALVE_FIGHTS[i])
	AudioManager.play(&"explosion")
	camera.shake(1.0)
	await talk("sinking")


func _play_boss(is_loading: bool) -> void:
	await arrive(Vector2(22800, 860), QUAY, is_loading)
	AudioManager.play_music(&"docks")
	hud.set_objective("Get off the quay")
	await reach(23800.0)
	await talk("boss_before")
	hud.set_objective("Beat the Dockmaster")
	hud.show_hint("His crane swings cargo at you. Watch the red lane", 12.0)
	await fight_boss("boss", QUAY)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
