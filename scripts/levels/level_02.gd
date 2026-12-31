extends Level
## Blood on the Streets: Nia's drawings lead to an ambush, a pawnshop under siege and the man who hired the van.

const SHOP: Vector2 = Vector2(11600, 14800)
const RAIL: Vector2 = Vector2(15600, 23600)
const ARENA: Vector2 = Vector2(20800, 23400)
const TRAIN_TIME: float = 16.0

var _train_wait: float = 4.0


func _ready() -> void:
	sections = [&"trail", &"ambush", &"shop", &"rail", &"boss"]
	super()
	for item: String in ["Drawing", "AskWitness", "ShopDoor", "AskDez", "BackDoor"]:
		disable(get_node("Actors/" + item))


func _process(delta: float) -> void:
	if section not in [&"rail", &"boss"] or get_tree().paused:
		return
	_train_wait -= delta
	if _train_wait <= 0.0:
		_train_wait = TRAIN_TIME
		AudioManager.play(&"train", -2.0)
		camera.shake(0.3)
		TrainArt.pass_by($Scenery, camera.global_position.x)


func _play_trail(is_loading: bool) -> void:
	enter(Vector2(500, 860), 5600.0, is_loading, 0.0)
	AudioManager.play_music(&"rails")
	AudioManager.play_ambience(&"rain", -30.0)
	await talk("opening")
	titles.show_title("Level 2", "Blood on the Streets", 3.0)
	hud.set_objective("Look for a sign of Nia")
	await use($Actors/Drawing)
	$Actors/Drawing.hide()
	await talk("drawing")
	hud.set_objective("Follow the street")
	await reach(2700.0)
	hud.show_hint("{shoot} fires, {aim} aims. {switch_ranged} changes gun", 11.0)
	await fight_wave("corner")
	hud.show_hint("Golden marks show what can be used. {interact} picks things up, {attack_light} throws them", 12.0)
	await reach(5000.0)


func _play_ambush(is_loading: bool) -> void:
	enter(Vector2(5000, 860), 11200.0, is_loading, 0.0)
	AudioManager.play_music(&"rails")
	hud.set_objective("Find someone who saw the van")
	await reach(7000.0)
	await talk("ambush")
	hud.show_hint("Climb onto crates to get above them. Shoot the red barrel when they stand near it", 11.0)
	await fight_wave("ambush")
	await use($Actors/AskWitness)
	await talk("witness")
	hud.set_objective("Go to Moreau Loans")
	hud.show_hint("Strike out of a run: {attack_light} goes right through, {attack_heavy} comes down from above", 10.0)
	await use($Actors/ShopDoor)
	AudioManager.play(&"door")


func _play_shop(is_loading: bool) -> void:
	await arrive(Vector2(12000, 860), SHOP, is_loading)
	AudioManager.play_music(&"rails")
	hud.set_objective("Talk to the owner")
	await use($Actors/AskDez)
	await talk("dez")
	hud.set_objective("Keep them away from Dez")
	hud.show_hint("Hold out until the clock runs down, then finish them", 9.0)
	$Actors/Dez.hide()
	await fight_wave("siege", SHOP)
	$Actors/Dez.show()
	await use($Actors/AskDez)
	await talk("dez_after")
	hud.set_objective("Leave by the back door")
	await use($Actors/BackDoor)
	AudioManager.play(&"door")


func _play_rail(is_loading: bool) -> void:
	await arrive(Vector2(15900, 860), RAIL, is_loading)
	AudioManager.play_music(&"rails")
	hud.set_objective("Follow the tracks to the crew's yard")
	await reach(16700.0)
	hud.show_hint("A gun sight means somebody is aiming. When it turns red and beeps, {dodge} under the shot", 12.0)
	await fight_wave("rail")
	hud.show_hint("The live rail sparks in a rhythm. Jump it, or wait", 9.0)
	await reach(18900.0)
	await fight_wave("captain")
	await reach(20100.0)


func _play_boss(is_loading: bool) -> void:
	enter(Vector2(20100, 860), RAIL.y, is_loading, RAIL.x)
	AudioManager.play_music(&"rails")
	hud.set_objective("Find the Gang Lieutenant")
	await reach(21700.0)
	await talk("boss_before")
	hud.set_objective("Beat the Gang Lieutenant")
	hud.show_hint("He hides behind the barricade. Hit him when he leans out to shoot", 12.0)
	await fight_boss("boss", ARENA)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
