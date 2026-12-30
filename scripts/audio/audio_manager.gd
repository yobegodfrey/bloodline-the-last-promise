extends Node
## Autoload "AudioManager". Music with a calm and a driving layer, ambience, and a pool of effect voices.
## Every sound is original and made by tools/generate_audio.gd.

const MUSIC_FOLDER: String = "res://assets/music/"
const SOUND_FOLDER: String = "res://assets/sound_effects/"
const VOICES: int = 24
const SILENT_DB: float = -60.0
const DUCKED_DB: float = -9.0
const FADE_SPEED: float = 0.9
const INTENSITY_SPEED: float = 1.4
const MOST_TAKES: int = 3
## No two blows are equally loud, in decibels.
const LOUDNESS_DRIFT: float = 1.2

## Id of the music that is playing or fading in, or empty.
var music: StringName = &""
## 0 plays only the calm layer, 1 adds the driving layer in full.
var intensity: float = 0.0

var _sounds: Dictionary = {}
## Sound -> all its takes, and which one was heard last.
var _takes: Dictionary = {}
var _last_take: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
## Two decks, so one theme can fade out while the next fades in.
var _decks: Array[AudioStreamPlayer] = []
var _levels: Array[float] = [0.0, 0.0]
var _deck: int = 0
var _shown_intensity: float = 0.0
var _duck: float = 0.0
var _is_ducked: bool = false
var _ambience: AudioStreamPlayer = AudioStreamPlayer.new()
## The quiet sound of a place, under everything else. It fades out before another one fades in.
var _bed: AudioStreamPlayer = AudioStreamPlayer.new()
var _bed_id: StringName = &""
var _next_bed: StringName = &""
var _bed_volume: float = 0.0
var _bed_level: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in [&"Music", &"SFX"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_add_mastering()
	for i: int in 2:
		_decks.append(_add_player(&"Music"))
	for i: int in VOICES:
		_voices.append(_add_player(&"SFX"))
	_ambience.bus = &"SFX"
	add_child(_ambience)
	_bed.bus = &"SFX"
	add_child(_bed)
	SettingsManager.changed.connect(func(_key: StringName) -> void: _apply_volumes())
	_apply_volumes()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _decks + _voices + [_ambience, _bed]:
		player.stop()
		player.stream = null


func _process(delta: float) -> void:
	for i: int in 2:
		var target: float = 1.0 if i == _deck and music != &"" else 0.0
		_levels[i] = move_toward(_levels[i], target, delta * FADE_SPEED)
		if _levels[i] <= 0.0 and _decks[i].playing:
			_decks[i].stop()
	_update_bed(delta)
	_shown_intensity = move_toward(_shown_intensity, intensity, delta * INTENSITY_SPEED)
	_duck = move_toward(_duck, 1.0 if _is_ducked else 0.0, delta * 4.0)
	for i: int in 2:
		_decks[i].volume_db = maxf(linear_to_db(_levels[i]), SILENT_DB) + _duck * DUCKED_DB
	var stream: AudioStreamSynchronized = _decks[_deck].stream as AudioStreamSynchronized
	if stream != null and stream.stream_count > 1:
		stream.set_sync_stream_volume(1, maxf(linear_to_db(_shown_intensity), SILENT_DB))


## Crossfades to a theme. Asking for the current one only changes the intensity.
func play_music(id: StringName, new_intensity: float = 0.0) -> void:
	intensity = new_intensity
	if id == music:
		return
	music = id
	_deck = 1 - _deck
	_shown_intensity = new_intensity
	var layers: Array[AudioStream] = []
	for layer: String in ["calm", "drive"]:
		var path: String = "%s%s_%s.res" % [MUSIC_FOLDER, id, layer]
		if ResourceLoader.exists(path):
			layers.append(load(path))
	if layers.is_empty():
		push_warning("No music called %s" % id)
		return
	var stream: AudioStreamSynchronized = AudioStreamSynchronized.new()
	stream.stream_count = layers.size()
	for i: int in layers.size():
		stream.set_sync_stream(i, layers[i])
	_decks[_deck].stream = stream
	_decks[_deck].play()


func stop_music() -> void:
	music = &""


## Lowers the music under dialogue and menus.
func duck(on: bool) -> void:
	_is_ducked = on


func play(sound: StringName, volume_db: float = 0.0, variation: float = 0.06) -> void:
	var stream: AudioStream = _pick_take(sound)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db + randf_range(-LOUDNESS_DRIFT, LOUDNESS_DRIFT)
	voice.pitch_scale = randf_range(1.0 - variation, 1.0 + variation)
	voice.play()


func play_ambience(sound: StringName, volume_db: float = -8.0) -> void:
	_ambience.stream = get_sound(sound)
	_ambience.volume_db = volume_db
	_ambience.play()


func stop_ambience() -> void:
	_ambience.stop()


## The bed under a place. An empty name lets it fade away.
func play_bed(sound: StringName, volume_db: float = -19.0) -> void:
	_next_bed = sound
	_bed_volume = volume_db


func _update_bed(delta: float) -> void:
	var is_right: bool = _bed_id == _next_bed and _bed_id != &""
	_bed_level = move_toward(_bed_level, 1.0 if is_right else 0.0, delta * 0.8)
	if _bed_level <= 0.0 and not is_right:
		if _bed_id != &"":
			_bed.stop()
		_bed_id = _next_bed
		if _bed_id != &"":
			_bed.stream = get_sound(_bed_id)
			_bed.play()
	_bed.volume_db = maxf(linear_to_db(_bed_level) + _bed_volume + _duck * DUCKED_DB, SILENT_DB)


func get_sound(sound: StringName) -> AudioStream:
	if not _sounds.has(sound):
		var path: String = "%s%s.res" % [SOUND_FOLDER, sound]
		_sounds[sound] = load(path) if ResourceLoader.exists(path) else null
		if _sounds[sound] == null:
			push_warning("No sound called %s" % sound)
	return _sounds[sound]


## Sounds that are heard often come in several takes. The same one never plays twice in a row.
func _pick_take(sound: StringName) -> AudioStream:
	if not _takes.has(sound):
		var takes: Array[AudioStream] = [get_sound(sound)]
		for i: int in range(2, MOST_TAKES + 1):
			var path: String = "%s%s_%d.res" % [SOUND_FOLDER, sound, i]
			if ResourceLoader.exists(path):
				takes.append(load(path))
		_takes[sound] = takes
	var count: int = _takes[sound].size()
	if count == 1:
		return _takes[sound][0]
	var take: int = (int(_last_take.get(sound, 0)) + randi_range(1, count - 1)) % count
	_last_take[sound] = take
	return _takes[sound][take]


## Blows push the music down for a moment, so they cut through. A limiter keeps the sum from distorting.
func _add_mastering() -> void:
	var dip: AudioEffectCompressor = AudioEffectCompressor.new()
	dip.sidechain = &"SFX"
	dip.threshold = -15.0
	dip.ratio = 3.0
	dip.attack_us = 4000.0
	dip.release_ms = 220.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), dip)
	var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
	limiter.pre_gain_db = 3.0
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)


func _add_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _apply_volumes() -> void:
	for pair: Array in [[&"Music", &"music_volume"], [&"SFX", &"sfx_volume"]]:
		var bus: int = AudioServer.get_bus_index(pair[0])
		var volume: float = SettingsManager.get_value(pair[1])
		AudioServer.set_bus_mute(bus, volume <= 0.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))
