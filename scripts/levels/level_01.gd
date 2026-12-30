extends Level
## The Last Night: birthday dinner, the kidnapping, a chase, and the Street Enforcer.

const FIGHTS: String = "res://resources/encounters/level_01/%s.tres"
const HOME_END: float = 2400.0
const STREET_START: float = 4000.0
const CHASE_START: float = 9000.0
const MARKET_START: float = 24800.0
const YARD_START: float = 31200.0
const BOSS_START: float = 36000.0
const STREET_END: float = 39200.0

@onready var _home: HomeArt = $Home
@onready var _nia: NpcFigure = $Actors/Nia
@onready var _drawer: Interactable = $Actors/Drawer/Use
@onready var _cake: Interactable = $Actors/Table/Use
@onready var _photo: Interactable = $Actors/PhotoUse
@onready var _box: Interactable = $Actors/Lockbox/Use
@onready var _door: Interactable = $Actors/DoorUse
@onready var _rain: RainLayer = $Weather/Rain
@onready var _chase: Chase = $Chase


func _ready() -> void:
	sections = [&"home", &"aftermath", &"street", &"chase", &"market", &"yard", &"boss"]
	_chase.player = player
	_chase.actors = $Actors
	hud.chase = _chase
	for item: Interactable in [_drawer, _cake, _photo, _box, _door]:
		disable(item)
	super()


# --- Home

func _play_home(is_loading: bool) -> void:
	_set_scene(false, false)
	enter(Vector2(720, 860), HOME_END, is_loading, 0.0)
	AudioManager.play_music(&"home")
	await talk("opening")
	titles.show_title("Level 1", "The Last Night", 3.0)
	hud.set_objective("Find the birthday candles")
	hud.show_hint(_move_hint(), 9.0)
	_photo.interacted.connect(_look_at_photo)
	enable(_photo)
	await use(_drawer)
	$Actors/Drawer.open = true
	AudioManager.play(&"unlock", -6.0)
	await talk("drawer")
	hud.set_objective("Take the candles to Nia")
	hud.clear_hint()
	await use(_cake)
	disable(_photo)
	$Actors/Table/Cake.open = true
	AudioManager.stop_music()
	await talk("candles")


func _look_at_photo() -> void:
	disable(_photo)
	await talk("photo")


# --- After the break-in

func _play_aftermath(is_loading: bool) -> void:
	_set_scene(true, false)
	enter(Vector2(1000, 880), HOME_END, is_loading, 0.0)
	AudioManager.play_music(&"sorrow")
	await talk("aftermath")
	hud.set_objective("Open the locked box by the shelf")
	hud.show_hint("Stand close and use {interact}", 7.0)
	_door.interacted.connect(_try_door)
	enable(_door)
	await use(_box)
	_door.interacted.disconnect(_try_door)
	disable(_door)
	$Actors/Lockbox.open = true
	await talk("box")
	player.combat.is_armed = true
	player.combat.loadout.refill()
	hud.set_objective("Go after them")
	hud.show_hint("{switch_melee} changes blade. In the middle of a combo, the next blow is stronger for it", 11.0)
	await use(_door)
	AudioManager.play(&"door")
	await _cut_to(Vector2(STREET_START + 1500.0, 860.0))


func _try_door() -> void:
	await talk("door_locked")


# --- Street

func _play_street(is_loading: bool) -> void:
	_set_scene(true, true)
	enter(Vector2(STREET_START + 1500.0, 860.0), CHASE_START + 400.0, is_loading, STREET_START)
	AudioManager.play_music(&"street")
	hud.set_objective("Get down the street")
	await reach(STREET_START + 2100.0)
	await talk("street")
	hud.show_hint("{attack_light} light, {attack_heavy} heavy. Every number of lights ends in a different heavy", 12.0)
	await _fight("welcome")
	hud.show_hint("A red mark means he is finished: {attack_heavy} or {shoot} beside him ends it", 11.0)
	await reach(STREET_START + 3700.0)
	hud.show_hint("Yellow circle: {parry} parries. Red triangle: dodge or step away", 12.0)
	await _fight("corner")
	await reach(CHASE_START - 100.0)


# --- Chase

func _play_chase(is_loading: bool) -> void:
	_set_scene(true, true)
	enter(Vector2(CHASE_START, 860.0), MARKET_START + 1200.0, is_loading, STREET_START)
	AudioManager.play_music(&"chase")
	await talk("chase")
	hud.set_objective("Run! Keep the van in sight")
	hud.show_hint(_run_hint(), 7.0)
	goal = Vector2(MARKET_START, 830.0)
	_chase.start(MARKET_START)
	AudioManager.play(&"tyres")
	if not await _chase.finished:
		fail("The van is gone. Run faster.")
		# This attempt is over; loading the checkpoint replaces the scene.
		while true:
			await ticked
	hud.clear_hint()
	if _chase.drum_hits == 0:
		complete_objective("drums")


# --- Market

func _play_market(is_loading: bool) -> void:
	_set_scene(true, true)
	enter(Vector2(MARKET_START, 860.0), YARD_START + 400.0, is_loading, CHASE_START)
	AudioManager.play_music(&"street")
	hud.set_objective("Find out where the van went")
	await reach(MARKET_START + 900.0)
	await talk("market")
	hud.show_hint(_shoot_hint(), 12.0)
	await _fight("market")
	hud.show_hint("Hold up and press {attack_heavy} to throw someone into the air. Then keep hitting", 13.0)
	await reach(MARKET_START + 2700.0)
	hud.show_hint("{reload} reloads. Crates stop bullets, and can be climbed", 8.0)
	await reach(MARKET_START + 3900.0)
	await _fight("alley")
	await talk("market_after")
	hud.set_objective("Go through the depot")
	await reach(YARD_START - 100.0)


# --- Depot yard

func _play_yard(is_loading: bool) -> void:
	_set_scene(true, true)
	enter(Vector2(YARD_START, 860.0), BOSS_START + 300.0, is_loading, MARKET_START)
	AudioManager.play_music(&"street")
	hud.set_objective("Cross the depot")
	await reach(YARD_START + 900.0)
	hud.show_hint("Shields stop light attacks. Use {attack_heavy}, or blow up a barrel", 12.0)
	await _fight("yard")
	await reach(YARD_START + 3000.0)
	await talk("fury")
	player.combat.fury.add(GhostFury.MAXIMUM)
	hud.show_hint("Your gauge is full: {ghost_fury} unleashes Ghost Fury", 14.0)
	await _fight("fury")
	await reach(BOSS_START - 100.0)


# --- Boss

func _play_boss(is_loading: bool) -> void:
	_set_scene(true, true)
	enter(Vector2(BOSS_START, 860.0), STREET_END - 200.0, is_loading, YARD_START + 1600.0)
	hud.set_objective("Get past the gate")
	AudioManager.play_music(&"street")
	await reach(BOSS_START + 1300.0)
	_set_gates(true)
	AudioManager.play(&"crash")
	set_area($Gates/Left.position.x, $Gates/Right.position.x)
	await talk("boss_before")
	hud.set_objective("Beat the Street Enforcer")
	AudioManager.play_music(&"boss")
	await fight(load(FIGHTS % "boss"), 0.0)
	player.state_machine.change_to(&"Victory")
	AudioManager.play_music(&"victory")
	await wait(3.2)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")


# --- Helpers

func _fight(id: String) -> void:
	await fight(load(FIGHTS % id))


func _set_scene(ruined: bool, outside: bool) -> void:
	_home.ruined = ruined
	_nia.visible = not ruined
	$Actors/Table/Cake.visible = not ruined
	$Actors/Chair.open = ruined
	$Actors/Sketchbook.visible = ruined
	player.combat.is_armed = outside
	_rain.visible = outside
	$Weather/Shade.visible = outside
	AudioManager.play_ambience(&"rain", -13.0 if outside else -26.0)
	_set_gates(false)


func _set_gates(closed: bool) -> void:
	for gate: StaticBody2D in [$Gates/Left, $Gates/Right]:
		gate.visible = closed
		gate.collision_layer = 1 if closed else 0


func _cut_to(place: Vector2) -> void:
	await SceneRouter.cover()
	player.position = Vector2(place.x, Ledge.PLANE_Y)
	player.velocity = Vector2.ZERO
	_area = Vector2.ZERO
	camera.bounds = Vector2(STREET_START, STREET_END)
	camera.snap()
	SceneRouter.uncover()


func _move_hint() -> String:
	match InputManager.device_kind:
		InputManager.DeviceKind.TOUCH:
			return "Move with the left thumb. Interact appears beside things you can use. Tap it, or the balloon"
		InputManager.DeviceKind.GAMEPAD:
			return "Move with the left stick. {interact} uses things"
	return "Move with {move_left} {move_right}. {interact} uses things"


func _run_hint() -> String:
	match InputManager.device_kind:
		InputManager.DeviceKind.TOUCH:
			if SettingsManager.get_value(&"touch_arrows"):
				return "Hold an arrow to run. Jump over the drums"
			return "Push the stick to its edge to run. Jump over the drums"
		InputManager.DeviceKind.GAMEPAD:
			return "Click {sprint} to run. {jump} over the drums"
	return "Hold {sprint} to run. {jump} over the drums"


func _shoot_hint() -> String:
	return "Tap Shoot to fire, or drag from it to aim" if InputManager.device_kind == InputManager.DeviceKind.TOUCH else "{shoot} fires, {aim} aims"
