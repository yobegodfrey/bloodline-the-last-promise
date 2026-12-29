extends Level
## The Betrayal: an old garage, an old friend, and the truth about the ledger.

const GARAGE: Vector2 = Vector2(0, 3200)
const FIRE: Vector2 = Vector2(25600, 38400)
const YARD: Vector2 = Vector2(11200, 14400)
const BRIDGE: Vector2 = Vector2(15200, 24800)
const ARENA: Vector2 = Vector2(21900, 24700)

@onready var _fire: FireFront = $Actors/Fire


func _ready() -> void:
	sections = [&"reunion", &"ambush", &"fire", &"yard", &"bridge", &"boss"]
	super()
	for item: String in ["Memory1", "Memory2", "Memory3", "AskVictor"]:
		disable(get_node("Actors/" + item))
	_fire.touched.connect(count.bind("burns"))


## Nobody fights here. He looks around, or goes straight to Victor.
func _play_reunion(is_loading: bool) -> void:
	enter(Vector2(300, 860), GARAGE.y, is_loading, 0.0)
	$Weather/Rain.hide()
	player.combat.is_armed = false
	AudioManager.play_music(&"home")
	AudioManager.play_ambience(&"rain", -24.0)
	await talk("opening")
	titles.show_title("Level 11", "The Betrayal", 3.0)
	hud.set_objective("Talk to Victor")
	hud.show_hint("Look around first, if you like. {interact} uses things", 9.0)
	for i: int in 3:
		var memory: Interactable = get_node("Actors/Memory%d" % (i + 1))
		memory.interacted.connect(_remember.bind(memory, i + 1))
		enable(memory)
	await use($Actors/AskVictor)
	AudioManager.play_music(&"betrayal")
	await talk("confession")
	player.combat.is_armed = true


func _play_ambush(is_loading: bool) -> void:
	enter(Vector2(1600, 860), GARAGE.y, is_loading, 0.0)
	$Weather/Rain.hide()
	$Actors/Victor.hide()
	AudioManager.play_music(&"betrayal")
	# Victor emptied his guns while they talked.
	player.combat.loadout.empty()
	hud.set_objective("Survive the ambush")
	hud.show_hint("He emptied your guns. Find ammunition, or do without", 11.0)
	await fight_wave("ambush", GARAGE)
	await talk("burn")


func _play_fire(is_loading: bool) -> void:
	await arrive(Vector2(26500, 860), FIRE, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"chase")
	AudioManager.play_ambience(&"fire", -4.0)
	hud.set_objective("Get out before the roof comes down")
	hud.show_hint("Run with {sprint}. Go around the flames", 10.0)
	_fire.start(25700.0)
	await reach(37900.0)
	_fire.stop()


func _play_yard(is_loading: bool) -> void:
	await arrive(Vector2(11600, 860), YARD, is_loading)
	$Weather/Rain.show()
	AudioManager.play_music(&"betrayal")
	AudioManager.play_ambience(&"rain", -12.0)
	hud.set_objective("Go after Victor")
	await reach(12700.0)
	await fight_wave("yard", YARD)
	await talk("phone")
	await reach(14100.0)


func _play_bridge(is_loading: bool) -> void:
	await arrive(Vector2(15600, 860), BRIDGE, is_loading)
	AudioManager.play_music(&"betrayal")
	hud.set_objective("Cross the bridge")
	await reach(17600.0)
	await fight_wave("bridge")
	await reach(21000.0)


func _play_boss(is_loading: bool) -> void:
	enter(Vector2(21000, 860), BRIDGE.y, is_loading, BRIDGE.x)
	AudioManager.play_music(&"betrayal")
	hud.set_objective("Face Victor")
	await reach(22900.0)
	await talk("boss_before")
	hud.set_objective("Beat Victor Cross")
	hud.show_hint("He knows your moves. When his ghosts appear, parry or dodge every dash", 12.0)
	await fight_boss("boss", ARENA)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")


func _remember(item: Interactable, number: int) -> void:
	disable(item)
	count("memories")
	await talk("memory_%d" % number)
