extends Level
## Bloodline: the tower, the Don, and the way home.

const LOBBY: Vector2 = Vector2(0, 4800)
const LIFT: Vector2 = Vector2(5600, 8000)
const GALLERY: Vector2 = Vector2(8800, 15200)
const HALL: Vector2 = Vector2(16000, 19200)
const ROOMS: Vector2 = Vector2(20000, 23200)
const FIRE: Vector2 = Vector2(37200, 50000)
const HOME: Vector2 = Vector2(34000, 36400)

@onready var _nia: Companion = $Actors/Nia
@onready var _fire: FireFront = $Actors/Fire


func _ready() -> void:
	sections = [&"lobby", &"lift", &"gallery", &"boss", &"rescue", &"escape", &"home"]
	super()
	for item: String in ["LiftDoor", "NiaDoor", "Exit", "Cake"]:
		disable(get_node("Actors/" + item))
	_nia.hide()
	_fire.touched.connect(count.bind("burns"))
	player.combat.fury.activated.connect(count.bind("fury"))


func _play_lobby(is_loading: bool) -> void:
	enter(Vector2(500, 860), LOBBY.y, is_loading, 0.0)
	AudioManager.play_music(&"finale")
	AudioManager.play_ambience(&"hum", -28.0)
	await talk("opening")
	titles.show_title("Level 12", "Bloodline", 3.0)
	hud.set_objective("Take the lobby")
	await reach(2000.0)
	await fight_wave("lobby")
	hud.set_objective("Take the lift")
	await use($Actors/LiftDoor)
	AudioManager.play(&"door")


func _play_lift(is_loading: bool) -> void:
	await arrive(Vector2(6800, 860), LIFT, is_loading)
	AudioManager.play_music(&"finale")
	AudioManager.play_ambience(&"engine", -18.0)
	director.drops_in = true
	hud.set_objective("Stay alive until the top floor")
	await talk("lift")
	await fight_wave("lift", LIFT)
	director.drops_in = false


func _play_gallery(is_loading: bool) -> void:
	await arrive(Vector2(9200, 860), GALLERY, is_loading)
	AudioManager.play_music(&"finale")
	AudioManager.play_ambience(&"hum", -28.0)
	hud.set_objective("Cross the gallery")
	await reach(12400.0)
	await talk("gallery")
	await fight_wave("gallery")
	await reach(14900.0)


func _play_boss(is_loading: bool) -> void:
	await arrive(Vector2(16400, 860), HALL, is_loading)
	AudioManager.play_music(&"finale")
	hud.set_objective("Face Don Alessandro")
	await reach(17200.0)
	await talk("boss_before")
	hud.set_objective("Beat Don Alessandro")
	hud.show_hint("His guards come first. He is open when he leans out to fire", 12.0)
	await fight_boss("boss", HALL, &"final_boss")
	_set_blaze(false)
	await talk("boss_after")


## In the last phase the hall burns.
func _on_boss_phase(boss: Boss) -> void:
	if boss.phase_index == 2:
		_set_blaze(true)
		AudioManager.play_ambience(&"fire", -10.0)
		for block: InteriorArt in [$Scenery/Penthouse160, $Scenery/Penthouse176]:
			block.is_burning = true


func _play_rescue(is_loading: bool) -> void:
	await arrive(Vector2(20500, 860), ROOMS, is_loading)
	AudioManager.play_music(&"sorrow")
	AudioManager.play_ambience(&"fire", -20.0)
	player.combat.is_armed = false
	hud.set_objective("Find Nia")
	await use($Actors/NiaDoor)
	_nia.show()
	AudioManager.play_music(&"home")
	await talk("rescue")


func _play_escape(is_loading: bool) -> void:
	await arrive(Vector2(38100, 860), FIRE, is_loading)
	player.combat.is_armed = false
	AudioManager.play_music(&"chase")
	AudioManager.play_ambience(&"fire", -4.0)
	_walk_with_nia(Vector2(38000, 850))
	hud.set_objective("Get Nia to the roof")
	hud.show_hint("She stays right behind you. Run with {sprint}, {jump} over the flames", 9.0)
	_fire.start(37300.0)
	await reach(49000.0)
	_fire.stop()
	await use($Actors/Exit)
	await talk("roof")


func _play_home(is_loading: bool) -> void:
	await arrive(Vector2(36000, 860), HOME, is_loading)
	player.combat.is_armed = false
	player.facing = -1
	AudioManager.play_music(&"ending")
	AudioManager.play_ambience(&"rain", -26.0)
	_nia.is_following = false
	_nia.show()
	_nia.mood = &"happy"
	_nia.position = Vector2(35055, 716)
	hud.set_objective("Sit down with Nia")
	await use($Actors/Cake)
	await talk("ending")
	GameSession.shows_credits = true


func _walk_with_nia(at: Vector2) -> void:
	_nia.show()
	_nia.position = at
	_nia.mood = &"determined"
	_nia.is_following = true


func _set_blaze(burning: bool) -> void:
	for name_text: String in ["Blaze1", "Blaze2", "Blaze3"]:
		get_node("Actors/" + name_text).is_enabled = burning
