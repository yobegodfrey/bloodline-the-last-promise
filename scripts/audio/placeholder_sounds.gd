class_name PlaceholderSounds
extends Node
## PLACEHOLDER. Synthesises simple sounds so hits can be heard before real audio exists.
## The Audio Manager and licensed or original recordings replace it in step 7.

const RATE: int = 22050
const VOICES: int = 8
## name -> [seconds, start pitch in Hz, end pitch in Hz, share of noise, volume]
const RECIPES: Dictionary = {
	&"swing_light": [0.09, 700.0, 300.0, 0.9, 0.18],
	&"swing_heavy": [0.18, 420.0, 140.0, 0.9, 0.25],
	&"hit_katana": [0.12, 1500.0, 500.0, 0.55, 0.4],
	&"hit_axe": [0.2, 190.0, 60.0, 0.45, 0.6],
	&"hit_knives": [0.07, 1100.0, 700.0, 0.6, 0.32],
	&"hit_shot": [0.06, 500.0, 200.0, 0.7, 0.25],
	&"pistol": [0.16, 320.0, 70.0, 0.8, 0.5],
	&"rifle": [0.09, 420.0, 110.0, 0.85, 0.4],
	&"shotgun": [0.34, 170.0, 40.0, 0.85, 0.65],
	&"empty": [0.03, 1800.0, 1500.0, 0.2, 0.25],
	&"reload": [0.12, 900.0, 1300.0, 0.5, 0.25],
	&"evade": [0.22, 900.0, 1900.0, 0.05, 0.3],
	&"hurt": [0.18, 240.0, 90.0, 0.4, 0.5],
	&"explosion": [0.7, 110.0, 25.0, 0.85, 0.75],
	&"fury_ready": [0.45, 440.0, 1320.0, 0.0, 0.35],
	&"fury": [0.8, 90.0, 700.0, 0.35, 0.55],
	&"denied": [0.12, 200.0, 160.0, 0.1, 0.25],
	&"alert": [0.14, 500.0, 800.0, 0.1, 0.2],
	&"warning": [0.1, 1000.0, 1000.0, 0.0, 0.16],
	&"block": [0.1, 900.0, 600.0, 0.35, 0.35],
	&"guard_break": [0.35, 700.0, 90.0, 0.6, 0.55],
	&"enemy_shot": [0.15, 260.0, 80.0, 0.8, 0.4],
	&"slam": [0.4, 90.0, 28.0, 0.5, 0.7],
	&"roar": [0.9, 130.0, 60.0, 0.45, 0.6],
}

@export var player: Player

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0


func _ready() -> void:
	for sound: StringName in RECIPES:
		_streams[sound] = synthesise(RECIPES[sound])
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.volume_db = -6.0
		_voices.append(voice)
		add_child(voice)
	var combat: PlayerCombat = player.combat
	combat.swing_started.connect(func(attack: AttackData) -> void:
		play(&"swing_light" if attack.kind == HitData.Kind.LIGHT else &"swing_heavy"))
	combat.hit_landed.connect(_on_hit)
	combat.gun.fired.connect(func(weapon: RangedWeaponData, _m: Vector2, _e: PackedVector2Array) -> void: play(weapon.id))
	combat.evaded.connect(func(_r: Hurtbox.Result, _h: HitData) -> void: play(&"evade"))
	combat.gun_empty.connect(play.bind(&"empty"))
	combat.reload_started.connect(play.bind(&"reload"))
	combat.health.damaged.connect(func(_h: HitData, _a: float) -> void: play(&"hurt"))
	combat.fury.became_ready.connect(play.bind(&"fury_ready"))
	combat.fury.activated.connect(play.bind(&"fury"))
	combat.fury.denied.connect(play.bind(&"denied"))


func play(sound: StringName) -> void:
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = _streams[sound]
	voice.pitch_scale = randf_range(0.94, 1.06)
	voice.play()


static func synthesise(recipe: Array) -> AudioStreamWAV:
	var count: int = int(recipe[0] * RATE)
	var bytes: PackedByteArray = []
	bytes.resize(count * 2)
	var phase: float = 0.0
	for i: int in count:
		var progress: float = float(i) / count
		phase += TAU * lerpf(recipe[1], recipe[2], progress) / RATE
		var value: float = lerpf(sin(phase), randf_range(-1.0, 1.0), recipe[3])
		# A quick fade in avoids a click; the squared tail sounds like a natural decay.
		var envelope: float = minf(progress * 30.0, 1.0) * pow(1.0 - progress, 2.0)
		bytes.encode_s16(i * 2, int(value * envelope * recipe[4] * 32767.0))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream


func _on_hit(_target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT:
		return
	if hit.kind == HitData.Kind.RANGED:
		play(&"hit_shot")
	else:
		play(StringName("hit_%s" % player.combat.loadout.melee.id))
