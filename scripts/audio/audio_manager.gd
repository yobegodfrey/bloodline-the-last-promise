extends Node
## Autoload "AudioManager". Everything that can be heard goes through here: music in layers, the sound of places, and the
## voices of the fight. Every sound is original and made by the tools in tools/audio.
##
## Four groups can be set apart by the player: music, effects, surroundings and voices. In a big fight the voices are shared out
## by rank, so a parry is never lost under footsteps, and the same sound never piles up on itself.

const MUSIC_FOLDER: String = "res://assets/music/"
const SOUND_FOLDER: String = "res://assets/sound_effects/"
const LAYERS: Array[String] = ["calm", "drive", "peak"]
## Voices in the middle, for Mabullet and the page, and voices with a place in the world.
const VOICES: int = 18
const PLACED_VOICES: int = 18
const SILENT_DB: float = -60.0
const DUCKED_DB: float = -9.0
const FADE_SPEED: float = 0.9
## A line that is cut off fades this fast, in seconds, so it does not click.
const HUSH_TIME: float = 0.07
const CRIES: int = 6
const INTENSITY_SPEED: float = 1.1
const MOST_TAKES: int = 6
## No two blows are equally loud, in decibels.
const LOUDNESS_DRIFT: float = 1.2
## Louder and quieter fighting than this pushes the surroundings back.
const FIGHT_AMBIENCE_DB: float = -7.0

## A sound from this far away is no longer heard, and how much of its side can be told.
const HEARING: float = 3600.0
const PANNING: float = 0.75
## The same sound within this time is one sound, only once. How many of one kind may ring together.
const MERGE_TIME: float = 0.035
const MOST_ALIKE: int = 3
const FEW_ALIKE: Dictionary = {
	&"explosion": 2, &"crash": 2, &"slam": 2, &"stinger": 1, &"warning": 2, &"aim_raise": 2, &"aim_lock": 1, &"alert": 1, &"roar": 1, &"rally": 1, &"fury": 1, &"perfect": 1, &"denied": 1, &"alarm": 1,
	&"grunt": 2, &"grunt_light": 2, &"grunt_heavy": 2, &"shout": 2, &"effort": 1, &"hurt": 1, &"fall": 2, &"fall_light": 2, &"fall_heavy": 1, &"steam": 2, &"zap": 2, &"mounted_gun": 4, &"enemy_smg": 4, &"enemy_machine_gun": 4,
}
## Who may push whom out when all voices are taken. Everything else has rank 2.
const RANKS: Dictionary = {
	0: ["step", "shell", "body", "cloth", "ricochet", "limb_land", "bullet_by", "land", "lift"], 1: ["grunt", "shout", "effort", "swing", "whoosh", "tyre", "planks"],
	3: ["hit", "finish", "sever", "pistol", "rifle", "shotgun", "mounted", "explosion", "crash", "slam", "guard", "block", "hurt", "sniper"], 4: ["parry", "perfect", "warning", "aim", "alarm", "sign", "roar", "boss", "fury", "train", "denied", "ui", "menu", "checkpoint", "dare", "secret", "stash"],
}

## Id of the music that is playing or fading in, or empty.
var music: StringName = &""
## 0 plays only the calm layer. Up to 0.6 the driving layer comes in, and above 0.7 the one for the last wave.
var intensity: float = 0.0
## Id of the sound that fills the place, and how loud it is.
var ambience: StringName = &""
var ambience_volume: float = 0.0
## While somebody fights, dogs and traffic step back.
var is_fighting: bool = false

var _sounds: Dictionary = {}
## Sound -> all its takes, and which one was heard last.
var _takes: Dictionary = {}
var _last_take: Dictionary = {}
## One entry for each voice: {"player", "sound", "rank", "since"}.
var _voices: Array[Dictionary] = []
var _placed: Array[Dictionary] = []
## Sound -> when it was started last.
var _started: Dictionary = {}
var _ranks: Dictionary = {}
var _clock: float = 0.0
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
var _far: AudioStreamPlayer = AudioStreamPlayer.new()
var _bed_id: StringName = &""
var _next_bed: StringName = &""
var _bed_volume: float = 0.0
var _bed_level: float = 0.0
var _fight_dip: float = 0.0
## Whoever speaks a line. One at a time, so nobody talks over anybody else.
var _speech: AudioStreamPlayer = AudioStreamPlayer.new()
var _speech_line: Dictionary = {}
var _speech_wait: float = 0.0
var _hush: float = 0.0
## Shouts and taunts of a fight: one entry for each voice, as above, with a "speaker".
var _cries: Array[Dictionary] = []
var _recordings: Dictionary = {}
## Effects still to be read, a few in every frame, so that none has to be read in the middle of a fight.
var _to_warm: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in [&"Music", &"SFX", &"Ambience", &"Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_add_mastering()
	for i: int in 2:
		_decks.append(_add_player(&"Music"))
	for i: int in VOICES:
		_voices.append({"player": _add_player(&"SFX"), "sound": &"", "rank": 0, "since": -1.0})
	for i: int in PLACED_VOICES:
		var player: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		player.bus = &"SFX"
		player.max_distance = HEARING
		player.attenuation = 1.3
		player.panning_strength = PANNING
		add_child(player)
		_placed.append({"player": player, "sound": &"", "rank": 0, "since": -1.0})
	_speech.bus = &"Voice"
	add_child(_speech)
	for i: int in CRIES:
		var crier: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		crier.bus = &"Voice"
		crier.max_distance = HEARING
		crier.attenuation = 0.8
		crier.panning_strength = PANNING * 0.7
		add_child(crier)
		_cries.append({"player": crier, "speaker": 0, "rank": 0, "since": -1.0})
	_ambience.bus = &"Ambience"
	add_child(_ambience)
	_bed.bus = &"Ambience"
	add_child(_bed)
	_far.bus = &"Ambience"
	add_child(_far)
	SettingsManager.changed.connect(func(_key: StringName) -> void: _apply_volumes())
	_apply_volumes()
	for file: String in ResourceLoader.list_directory(SOUND_FOLDER):
		if file.ends_with(".res") and not file.trim_suffix(".res").right(2) in ["_2", "_3", "_4", "_5", "_6"]:
			_to_warm.append(StringName(file.trim_suffix(".res")))


func _exit_tree() -> void:
	for player: Node in _decks + [_ambience, _bed, _far, _speech] + (_voices + _placed + _cries).map(func(voice: Dictionary) -> Node: return voice.player):
		player.stop()
		player.stream = null


func _process(delta: float) -> void:
	_clock += delta
	for i: int in 2:
		if not _to_warm.is_empty():
			_get_takes(_to_warm.pop_back())
	for i: int in 2:
		var target: float = 1.0 if i == _deck and music != &"" else 0.0
		_levels[i] = move_toward(_levels[i], target, delta * FADE_SPEED)
		if _levels[i] <= 0.0 and _decks[i].playing:
			_decks[i].stop()
	_update_bed(delta)
	_update_speech(delta)
	_shown_intensity = move_toward(_shown_intensity, intensity, delta * INTENSITY_SPEED)
	_duck = move_toward(_duck, 1.0 if _is_ducked else 0.0, delta * 4.0)
	_fight_dip = move_toward(_fight_dip, float(is_fighting), delta * 1.2)
	_ambience.volume_db = ambience_volume + _fight_dip * FIGHT_AMBIENCE_DB + _duck * DUCKED_DB * 0.5
	for i: int in 2:
		# Equal power, so that the music does not sag in the middle of a change.
		_decks[i].volume_db = maxf(linear_to_db(sin(_levels[i] * PI * 0.5)), SILENT_DB) + _duck * DUCKED_DB
	var stream: AudioStreamSynchronized = _decks[_deck].stream as AudioStreamSynchronized
	if stream != null:
		for i: int in range(1, stream.stream_count):
			stream.set_sync_stream_volume(i, maxf(linear_to_db(get_layer_share(i, _shown_intensity)), SILENT_DB))


## How much of a layer is heard at a given intensity.
static func get_layer_share(layer: int, strength: float) -> float:
	return [1.0, smoothstep(0.0, 0.55, strength), smoothstep(0.7, 1.0, strength)][layer]


# --- Music

## Crossfades to a theme. Asking for the current one only changes the intensity.
func play_music(id: StringName, new_intensity: float = 0.0) -> void:
	intensity = new_intensity
	if id == music:
		return
	music = id
	_deck = 1 - _deck
	_shown_intensity = new_intensity
	var layers: Array[AudioStream] = []
	for layer: String in LAYERS:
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
		stream.set_sync_stream_volume(i, maxf(linear_to_db(get_layer_share(i, new_intensity)), SILENT_DB))
	_decks[_deck].stream = stream
	_decks[_deck].play()


## Reads a theme on another thread, so that it is there when it is wanted.
func prepare_music(id: StringName) -> void:
	for layer: String in LAYERS:
		var path: String = "%s%s_%s.res" % [MUSIC_FOLDER, id, layer]
		if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


func stop_music() -> void:
	music = &""


## Lowers the music under dialogue and menus.
func duck(on: bool) -> void:
	_is_ducked = on


# --- Effects

## A sound without a place: Mabullet's own, and those of the page.
func play(sound: StringName, volume_db: float = 0.0, variation: float = 0.06) -> void:
	var voice: Dictionary = _find_voice(_voices, sound)
	if voice.is_empty():
		return
	_start(voice, sound, volume_db, variation)


## A sound that comes from somewhere: quieter with distance, and from its side.
func play_at(sound: StringName, at: Vector2, volume_db: float = 0.0, variation: float = 0.06) -> void:
	var voice: Dictionary = _find_voice(_placed, sound)
	if voice.is_empty():
		return
	(voice.player as AudioStreamPlayer2D).global_position = at
	_start(voice, sound, volume_db, variation)


func _start(voice: Dictionary, sound: StringName, volume_db: float, variation: float) -> void:
	voice.sound = sound
	voice.rank = _get_rank(sound)
	voice.since = _clock
	_started[sound] = _clock
	voice.player.stream = _pick_take(sound)
	voice.player.volume_db = volume_db + randf_range(-LOUDNESS_DRIFT, LOUDNESS_DRIFT)
	voice.player.pitch_scale = randf_range(1.0 - variation, 1.0 + variation)
	voice.player.play()


## A free voice, or that of something less important. Empty when the sound would only add to the noise.
func _find_voice(voices: Array[Dictionary], sound: StringName) -> Dictionary:
	if _get_takes(sound).is_empty() or _clock - float(_started.get(sound, -9.0)) < MERGE_TIME:
		return {}
	var free: Dictionary = {}
	var oldest_alike: Dictionary = {}
	var weakest: Dictionary = {}
	var alike: int = 0
	for voice: Dictionary in voices:
		if not voice.player.playing:
			free = voice
			continue
		if voice.sound == sound:
			alike += 1
			if oldest_alike.is_empty() or voice.since < oldest_alike.since:
				oldest_alike = voice
		if weakest.is_empty() or voice.rank < weakest.rank or voice.rank == weakest.rank and voice.since < weakest.since:
			weakest = voice
	if alike >= int(FEW_ALIKE.get(sound, MOST_ALIKE)):
		return oldest_alike
	if not free.is_empty():
		return free
	return weakest if weakest.rank <= _get_rank(sound) else {}


func _get_rank(sound: StringName) -> int:
	if not _ranks.has(sound):
		_ranks[sound] = 2
		for rank: int in RANKS:
			for start: String in RANKS[rank]:
				if String(sound).begins_with(start):
					_ranks[sound] = rank
	return _ranks[sound]


func get_sound(sound: StringName) -> AudioStream:
	if not _sounds.has(sound):
		var path: String = "%s%s.res" % [SOUND_FOLDER, sound]
		_sounds[sound] = load(path) if ResourceLoader.exists(path) else null
		if _sounds[sound] == null:
			push_warning("No sound called %s" % sound)
	return _sounds[sound]


## All takes of a sound, or nothing when there is no such sound.
func _get_takes(sound: StringName) -> Array:
	if not _takes.has(sound):
		var takes: Array[AudioStream] = []
		if get_sound(sound) != null:
			takes.append(get_sound(sound))
			for i: int in range(2, MOST_TAKES + 1):
				var path: String = "%s%s_%d.res" % [SOUND_FOLDER, sound, i]
				if not ResourceLoader.exists(path):
					break
				takes.append(load(path))
		_takes[sound] = takes
	return _takes[sound]


## Sounds that are heard often come in several takes. The same one never plays twice in a row.
func _pick_take(sound: StringName) -> AudioStream:
	var takes: Array = _get_takes(sound)
	if takes.size() <= 1:
		return takes[0] if takes.size() == 1 else null
	var take: int = (int(_last_take.get(sound, 0)) + randi_range(1, takes.size() - 1)) % takes.size()
	_last_take[sound] = take
	return takes[take]


# --- Voices

## Speaks a line from VoiceBank, after `wait` seconds. Whoever is still speaking stops. Returns false when nobody says it.
func say(id: String, wait: float = 0.0) -> bool:
	var line: Dictionary = VoiceBank.get_line(id)
	if line.is_empty():
		hush()
		return false
	_speech_line = line
	_speech_wait = maxf(wait, HUSH_TIME if _speech.playing else 0.0)
	_hush = HUSH_TIME if _speech.playing else 0.0
	prepare_line(id)
	return true


## Reads a line on another thread, so that it is there when its turn comes.
func prepare_line(id: String) -> void:
	var line: Dictionary = VoiceBank.get_line(id)
	if not line.is_empty():
		var path: String = VoiceBank.get_file_path(line.file)
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path)


## Whoever speaks stops at once, without a click.
func hush() -> void:
	_speech_line = {}
	_speech_wait = 0.0
	if _speech.playing:
		_hush = HUSH_TIME


## True from the moment a line is asked for until its last word.
func is_speaking() -> bool:
	return not _speech_line.is_empty()


## Seconds until the present line is over.
func get_speech_left() -> float:
	if _speech_line.is_empty():
		return 0.0
	return float(_speech_line.seconds) + maxf(_speech_wait, 0.0) - (_speech.get_playback_position() if _is_line_on() else 0.0)


## The line that is being spoken, or empty, and how wide the speaker's mouth is open.
func get_speech() -> Dictionary:
	return _speech_line


func get_mouth() -> float:
	return VoiceBank.get_mouth(_speech_line, _speech.get_playback_position() + AudioServer.get_time_since_last_mix()) if _is_line_on() else 0.0


func _is_line_on() -> bool:
	return not _speech_line.is_empty() and _speech_wait <= 0.0 and _speech.playing


func _update_speech(delta: float) -> void:
	if _hush > 0.0:
		_hush -= delta
		_speech.volume_db = linear_to_db(maxf(_hush / HUSH_TIME, 0.001))
		if _hush <= 0.0:
			_speech.stop()
	if _speech_line.is_empty():
		return
	if _speech_wait > 0.0 or not _speech.playing:
		if _speech_wait < 0.0:
			# It has been spoken to the end.
			_speech_line = {}
			_speech_wait = 0.0
			return
		_speech_wait -= delta
		if _speech_wait <= 0.0:
			_speech.stop()
			_speech.stream = load(VoiceBank.get_file_path(_speech_line.file))
			_speech.volume_db = 0.0
			_hush = 0.0
			_speech.play()
			_speech_wait = -1.0


## A cry in a fight, from its place. `speaker` is an instance id: one mouth makes one sound at a time. A higher rank may
## interrupt a lower one. Returns false when there is no room for it.
func cry(file: String, at: Vector2, speaker: int, rank: int, volume_db: float = 0.0) -> bool:
	var chosen: Dictionary = {}
	for voice: Dictionary in _cries:
		if voice.player.playing and voice.speaker == speaker:
			if voice.rank > rank:
				return false
			chosen = voice
			break
		if not voice.player.playing:
			chosen = voice
		elif chosen.is_empty() or chosen.player.playing and voice.rank < chosen.rank:
			chosen = voice
	if chosen.player.playing and chosen.speaker != speaker and chosen.rank >= rank:
		return false
	if not _recordings.has(file):
		_recordings[file] = load(VoiceBank.get_file_path(file))
	chosen.speaker = speaker
	chosen.rank = rank
	chosen.since = _clock
	var player: AudioStreamPlayer2D = chosen.player
	player.global_position = at
	player.stream = _recordings[file]
	player.volume_db = volume_db + randf_range(-LOUDNESS_DRIFT, LOUDNESS_DRIFT)
	# Enough to make two cries differ, too little to make somebody else of him.
	player.pitch_scale = randf_range(0.965, 1.035)
	player.play()
	return true


func is_crying(speaker: int) -> bool:
	return _cries.any(func(voice: Dictionary) -> bool: return voice.player.playing and voice.speaker == speaker)


## Forgets the recordings of people who are not here any more.
func clear_cries() -> void:
	for voice: Dictionary in _cries:
		voice.player.stop()
		voice.player.stream = null
	_recordings.clear()


## Reads what somebody may shout before he has to.
func prepare_cries(speaker: StringName) -> void:
	for occasion: String in VoiceBank.get_occasions(speaker):
		for take: Array in VoiceBank.get_takes(speaker, occasion):
			var path: String = VoiceBank.get_file_path(take[0])
			if not _recordings.has(take[0]) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(path)


# --- Places

## Something in the distance, among the surroundings.
func play_far(sound: StringName, volume_db: float = 0.0) -> void:
	if _get_takes(sound).is_empty():
		return
	_far.stream = _pick_take(sound)
	_far.volume_db = volume_db
	_far.pitch_scale = randf_range(0.92, 1.08)
	_far.play()


func play_ambience(sound: StringName, volume_db: float = -8.0) -> void:
	ambience_volume = volume_db
	if ambience == sound and _ambience.playing:
		return
	ambience = sound
	_ambience.stream = get_sound(sound)
	_ambience.volume_db = volume_db
	_ambience.play()


func stop_ambience() -> void:
	ambience = &""
	_ambience.stop()


## The bed under a place. An empty name lets it fade away.
func play_bed(sound: StringName, volume_db: float = 0.0) -> void:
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
	_bed.volume_db = maxf(linear_to_db(_bed_level) + _bed_volume + _duck * DUCKED_DB * 0.5 + _fight_dip * FIGHT_AMBIENCE_DB, SILENT_DB)


# --- The desk

## Blows push the music down for a moment, so they cut through. Limiters keep every sum from distorting.
func _add_mastering() -> void:
	var dip: AudioEffectCompressor = AudioEffectCompressor.new()
	dip.sidechain = &"SFX"
	dip.threshold = -13.0
	dip.ratio = 2.6
	dip.attack_us = 3000.0
	dip.release_ms = 180.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Music"), dip)
	# Words push the music, and a little of the fight, further back, so they are understood without being loud.
	for row: Array in [[&"Music", -23.0, 1.75], [&"SFX", -20.0, 1.35], [&"Ambience", -26.0, 1.7]]:
		var room: AudioEffectCompressor = AudioEffectCompressor.new()
		room.sidechain = &"Voice"
		room.threshold = row[1]
		room.ratio = row[2]
		room.attack_us = 8000.0
		room.release_ms = 260.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(row[0]), room)
	for row: Array in [[&"Music", -2.0, 60.0], [&"SFX", -1.5, 45.0], [&"Voice", -1.0, 80.0], [&"Master", -0.6, 80.0]]:
		var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = row[1]
		limiter.release = row[2] / 1000.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(row[0]), limiter)


func _add_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _apply_volumes() -> void:
	for pair: Array in [[&"Music", &"music_volume"], [&"SFX", &"sfx_volume"], [&"Ambience", &"ambience_volume"], [&"Voice", &"voice_volume"]]:
		var bus: int = AudioServer.get_bus_index(pair[0])
		var volume: float = SettingsManager.get_value(pair[1])
		AudioServer.set_bus_mute(bus, volume <= 0.0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))
