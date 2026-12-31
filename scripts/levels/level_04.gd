extends Level
## No Way Back: three rounds and a champion in an underground fight club.

const PIT: Vector2 = Vector2(8800, 12000)
const CORNER: Vector2 = Vector2(9900, 860)


func _ready() -> void:
	sections = [&"stairs", &"lockers", &"round_one", &"round_two", &"round_three", &"boss"]
	super()
	for item: String in ["List", "Phone"]:
		disable(get_node("Actors/" + item))


func _play_stairs(is_loading: bool) -> void:
	enter(Vector2(400, 860), 3900.0, is_loading, 0.0)
	AudioManager.play_music(&"club")
	AudioManager.play_ambience(&"crowd", -26.0)
	await talk("opening")
	titles.show_title("Level 4", "No Way Back", 3.0)
	hud.set_objective("Answer the phone")
	await use($Actors/Phone)
	await talk("victor")
	hud.set_objective("Get past the doormen")
	await reach(2000.0)
	hud.show_hint("Bruisers shrug off light blows. Dodge the red warnings, then use {attack_heavy}", 12.0)
	await fight_wave("door")
	await reach(3500.0)


func _play_lockers(is_loading: bool) -> void:
	enter(Vector2(3500, 860), 8000.0, is_loading, 0.0)
	AudioManager.play_music(&"club")
	hud.set_objective("Sign the fighters' list")
	hud.show_hint("From 8 hits on, {attack_light} goes after whoever your finishing blow sent flying", 11.0)
	await reach(5000.0)
	await talk("contenders")
	hud.show_hint("Elite fighters block. Break their guard with {attack_heavy}, or parry with {parry}", 12.0)
	await fight_wave("lockers")
	await use($Actors/List)
	await talk("sign")


func _play_round_one(is_loading: bool) -> void:
	await _enter_pit(is_loading)
	await talk("round_one")
	hud.set_objective("Survive round one")
	await fight_wave("round_one", PIT)


func _play_round_two(is_loading: bool) -> void:
	if is_loading:
		await _enter_pit(true)
	await talk("round_two")
	hud.set_objective("Win round two")
	hud.show_hint("The floor strips go live in turns. Step off, or jump", 10.0)
	_set_floor(true)
	await fight_wave("round_two", PIT)
	_set_floor(false)


func _play_round_three(is_loading: bool) -> void:
	if is_loading:
		await _enter_pit(true)
	await talk("round_three")
	hud.set_objective("Win round three")
	await fight_wave("round_three", PIT)


func _play_boss(is_loading: bool) -> void:
	if is_loading:
		await _enter_pit(true)
	await talk("boss_before")
	hud.set_objective("Beat the Butcher")
	hud.show_hint("Only {attack_heavy} wears down his armour", 12.0)
	await fight_boss("boss", PIT)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")


func _enter_pit(is_loading: bool) -> void:
	await arrive(CORNER, PIT, is_loading)
	AudioManager.play_music(&"club")
	AudioManager.play_ambience(&"crowd", -8.0)


func _set_floor(live: bool) -> void:
	for strip: String in ["Cage1", "Cage2", "Cage3"]:
		get_node("Actors/" + strip).is_enabled = live
