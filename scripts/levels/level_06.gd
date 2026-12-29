extends Level
## The Informant: into a police annex for a file, and out past its commander.

const ARCHIVE: Vector2 = Vector2(5600, 10400)
const HALLS: Vector2 = Vector2(11200, 20800)
const MOTOR_POOL: Vector2 = Vector2(21600, 26400)
const LOBBY: Vector2 = Vector2(27200, 30400)
const CABINETS: Array[String] = ["CabinetA", "CabinetB", "CabinetC"]
const RIGHT_CABINET: String = "CabinetB"

signal cabinet_opened(cabinet: String)


func _ready() -> void:
	sections = [&"annex", &"records", &"halls", &"motor_pool", &"boss"]
	super()
	for item: String in ["BackDoor", "Desk1", "Desk2", "Desk3"] + CABINETS:
		disable(get_node("Actors/" + item))
	for id: String in CABINETS:
		get_node("Actors/" + id).interacted.connect(cabinet_opened.emit.bind(id))


func _play_annex(is_loading: bool) -> void:
	enter(Vector2(400, 860), 4800.0, is_loading, 0.0)
	AudioManager.play_music(&"hideout")
	AudioManager.play_ambience(&"rain", -13.0)
	await talk("opening")
	titles.show_title("Level 6", "The Informant", 3.0)
	hud.set_objective("Get to the back door unseen")
	hud.show_hint("The cameras sweep in a rhythm. Go when the light turns away", 11.0)
	place_guards([["street_fighter", 1500, 760], ["rifleman", 2700, 900], ["shield_bearer", 3900, 780]], &"police")
	await sneak_to(4200.0)
	await use($Actors/BackDoor)
	AudioManager.play(&"unlock")


func _play_records(is_loading: bool) -> void:
	await arrive(Vector2(5900, 860), ARCHIVE, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_ambience(&"hum", -20.0)
	AudioManager.play_music(&"hideout")
	hud.set_objective("Find out which file is his")
	await talk("records")
	for i: int in 3:
		var desk: Interactable = get_node("Actors/Desk%d" % (i + 1))
		await use(desk)
		desk.get_node("Look").open = true
		await talk("clue_%d" % (i + 1))
	hud.set_objective("Open the right cabinet")
	hud.show_hint("The night Amara died. The seal Hayes uses", 14.0)
	await _choose_cabinet()
	await talk("file")
	await fight_wave("records", ARCHIVE)
	await reach(10000.0)


func _play_halls(is_loading: bool) -> void:
	await arrive(Vector2(11600, 860), HALLS, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"hideout")
	hud.set_objective("Get out through the precinct")
	hud.show_hint("Squads work together. Take the rifles first, or throw the shields off balance", 11.0)
	await reach(12700.0)
	await fight_wave("squad")
	await reach(16000.0)
	await talk("halls")
	await fight_wave("briefing")
	hud.show_hint("Pass each gate while its beams are off", 9.0)
	await reach(20500.0)


func _play_motor_pool(is_loading: bool) -> void:
	await arrive(Vector2(22000, 860), MOTOR_POOL, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"hideout")
	hud.set_objective("Cross the motor pool")
	await reach(23300.0)
	await fight_wave("garage")
	await reach(26000.0)


func _play_boss(is_loading: bool) -> void:
	await arrive(Vector2(27600, 860), LOBBY, is_loading)
	$Weather/Rain.hide()
	AudioManager.play_music(&"hideout")
	hud.set_objective("Leave by the front door")
	await reach(28600.0)
	await talk("boss_before")
	hud.set_objective("Beat Commander Hayes")
	hud.show_hint("The shield returns with every squad. Strike after an attack, or use {attack_heavy}", 12.0)
	await fight_boss("boss", LOBBY)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")


## A wrong cabinet is noisy: two guards come to look, and the clues still stand.
func _choose_cabinet() -> void:
	var first_try: bool = true
	while true:
		for id: String in CABINETS:
			enable(get_node("Actors/" + id))
		goal = get_node("Actors/" + RIGHT_CABINET).position
		var chosen: String = await cabinet_opened
		for id: String in CABINETS:
			disable(get_node("Actors/" + id))
		if chosen == RIGHT_CABINET:
			get_node("Actors/" + chosen + "/Look").open = true
			AudioManager.play(&"unlock")
			if first_try:
				count("right_file")
			return
		first_try = false
		AudioManager.play(&"alarm")
		await talk("wrong_file")
		await fight_wave("wrong_file", ARCHIVE)
