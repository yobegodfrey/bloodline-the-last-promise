extends Level
## No Surrender: the Covenant's casino, where a wheel changes the rules of every wave.

const FLOOR: Vector2 = Vector2(0, 8000)
const VAULT: Vector2 = Vector2(8800, 13600)
const LOUNGE: Vector2 = Vector2(14400, 17600)
const STAGE: Vector2 = Vector2(18400, 21600)
const BOSS_SPIN_TIME: float = 20.0

var _wheel: RuleWheel = RuleWheel.new()
var _spin_wait: float = 0.0


func _ready() -> void:
	sections = [&"entrance", &"floor", &"vault", &"lounge", &"boss"]
	super()
	_wheel.player = player
	_wheel.director = director
	$Hud.add_child(_wheel)
	director.wave_started.connect(func(_number: int, _total: int) -> void:
		if section in [&"entrance", &"floor", &"lounge"]:
			_wheel.spin())
	director.finished.connect(_wheel.clear)
	for item: String in ["Cashier", "Ledger"]:
		disable(get_node("Actors/" + item))


func _physics_process(delta: float) -> void:
	super(delta)
	if section != &"boss" or not is_fighting:
		return
	_spin_wait -= delta
	if _spin_wait <= 0.0:
		_spin_wait = BOSS_SPIN_TIME
		_wheel.spin()


func _play_entrance(is_loading: bool) -> void:
	enter(Vector2(500, 860), 4400.0, is_loading, 0.0)
	AudioManager.play_music(&"casino")
	AudioManager.play_ambience(&"crowd", -24.0)
	await talk("opening")
	titles.show_title("Level 9", "No Surrender", 3.0)
	hud.set_objective("Walk in through the front")
	await reach(2100.0)
	await talk("wheel")
	hud.show_hint("The wheel spins with every wave. Read the rule before you swing", 11.0)
	await fight_wave("entrance")
	await reach(4100.0)


func _play_floor(is_loading: bool) -> void:
	enter(Vector2(4100, 860), FLOOR.y, is_loading, 0.0)
	AudioManager.play_music(&"casino")
	hud.set_objective("Hold the main floor")
	await reach(5200.0)
	await fight_wave("floor")
	hud.set_objective("Go to the counting room")
	await use($Actors/Cashier)
	AudioManager.play(&"unlock")


func _play_vault(is_loading: bool) -> void:
	await arrive(Vector2(9100, 860), VAULT, is_loading)
	AudioManager.play_music(&"casino")
	AudioManager.play_ambience(&"hum", -18.0)
	hud.set_objective("Find who paid for the van")
	hud.show_hint("Five gates, each with its own beat", 9.0)
	await reach(12100.0)
	await fight_wave("vault")
	await use($Actors/Ledger)
	await talk("ledger")


func _play_lounge(is_loading: bool) -> void:
	await arrive(Vector2(15600, 860), LOUNGE, is_loading)
	AudioManager.play_music(&"casino")
	AudioManager.play_ambience(&"crowd", -28.0)
	hud.set_objective("Survive the private tables")
	await talk("lounge")
	await fight_wave("lounge", LOUNGE)
	await talk("lounge_after")
	await reach(17300.0)


func _play_boss(is_loading: bool) -> void:
	await arrive(Vector2(18900, 860), STAGE, is_loading)
	AudioManager.play_music(&"casino")
	hud.set_objective("Collect from the Collector")
	await reach(19800.0)
	await talk("boss_before")
	hud.set_objective("Beat the Collector")
	hud.show_hint("The wheel keeps turning. Attack when the odds are yours", 12.0)
	await fight_boss("boss", STAGE)
	await talk("boss_after")
	AudioManager.play_music(&"sorrow")
	await talk("ending")
