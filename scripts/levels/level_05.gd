extends Level
## Concrete Jungle: steelworks, a fight on a moving lorry, and Rico.

const FOUNDRY: Vector2 = Vector2(8800, 15200)
const DEPOT: Vector2 = Vector2(16000, 19200)
const LORRY: Vector2 = Vector2(20000, 22400)
const WRECK: Vector2 = Vector2(24000, 28800)
const ARENA: Vector2 = Vector2(24600, 27400)
## Rare enough to finish a chain between two of them.
const DRUM_TIME: float = 6.5

var _drum_wait: float = 0.0

@onready var _road: LoopScroller = $Scenery/Road


func _ready() -> void:
	sections = [&"gate", &"foundry", &"convoy", &"lorry", &"wreck", &"boss"]
	super()
	disable($Actors/Lorry)
	_road.hide()


## The driver kicks drums loose while they fight on the trailer.
func _physics_process(delta: float) -> void:
	super(delta)
	if section != &"lorry" or not is_fighting:
		return
	_drum_wait -= delta
	if _drum_wait <= 0.0:
		_drum_wait = DRUM_TIME * lerpf(1.0, GameSession.difficulty.cooldown_scale, 0.5)
		var drum: RollingHazard = send_rolling("drum", true, 430.0)
		drum.position.x = LORRY.y - 40.0
		drum.lifetime = 5.2


func _play_gate(is_loading: bool) -> void:
	enter(Vector2(500, 860), 8000.0, is_loading, 0.0)
	AudioManager.play_music(&"industry")
	AudioManager.play_ambience(&"hum", -18.0)
	await talk("opening")
	titles.show_title("Level 5", "Concrete Jungle", 3.0)
	player.combat.loadout.select(&"rifle")
	hud.set_objective("Get into the steelworks")
	hud.show_hint("Rifle in hand. Hold {shoot} to fire in bursts", 11.0)
	await reach(1900.0)
	await fight_wave("gate")
	await reach(5000.0)
	hud.show_hint("A red ring on the ground is a grenade. Get out of it", 10.0)
	await fight_wave("plant")
	await reach(7700.0)


func _play_foundry(is_loading: bool) -> void:
	await arrive(Vector2(9200, 860), FOUNDRY, is_loading)
	AudioManager.play_music(&"industry")
	AudioManager.play_ambience(&"fire", -14.0)
	hud.set_objective("Cross the foundry")
	await reach(11600.0)
	await talk("foundry")
	await fight_wave("foundry")
	await reach(14900.0)


func _play_convoy(is_loading: bool) -> void:
	await arrive(Vector2(16300, 860), DEPOT, is_loading)
	AudioManager.play_music(&"industry")
	hud.set_objective("Search the depot")
	await reach(17300.0)
	await talk("convoy")
	hud.set_objective("Jump on the last lorry")
	await use($Actors/Lorry)
	AudioManager.play(&"tyres")


func _play_lorry(is_loading: bool) -> void:
	await arrive(Vector2(20900, 860), LORRY, is_loading)
	# It is longer than the lorry and would slide through the depot and the wreck beside it.
	_road.show()
	AudioManager.play_music(&"chase")
	AudioManager.play_ambience(&"engine", -14.0)
	director.drops_in = true
	hud.set_objective("Fight your way to the driver")
	hud.show_hint("Jump the drums. {jump}, or stand on the crate", 9.0)
	await fight_wave("lorry_one", LORRY)
	await talk("lorry")
	await fight_wave("lorry_two", LORRY)
	director.drops_in = false
	await reach(22200.0)
	AudioManager.play(&"crash")
	camera.shake(1.0)


func _play_wreck(is_loading: bool) -> void:
	await arrive(Vector2(24500, 860), WRECK, is_loading)
	_road.hide()
	AudioManager.play_music(&"industry")
	AudioManager.play_ambience(&"fire", -16.0)
	await talk("crash")
	hud.set_objective("Do not let Rico run you down")
	await reach(25800.0)
	set_area(ARENA.x, ARENA.y)
	hud.show_hint("Jump over the car as it comes, or get up on the scaffold", 10.0)
	for i: int in 4:
		AudioManager.play(&"tyres")
		send_rolling("car", i % 2 == 0, 1150.0)
		await wait(4.0)
	AudioManager.play(&"crash")
	camera.shake(0.9)


func _play_boss(is_loading: bool) -> void:
	if is_loading:
		player.respawn(Vector2(25800, 860))
		_road.hide()
		AudioManager.play_music(&"industry")
		AudioManager.play_ambience(&"fire", -16.0)
	set_area(ARENA.x, ARENA.y)
	if is_loading:
		camera.snap()
	await talk("boss_before")
	hud.set_objective("Beat Rico")
	await fight_boss("boss", ARENA)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
