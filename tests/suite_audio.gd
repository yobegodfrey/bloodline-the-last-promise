extends TestSuite
## What can be known about the sound without hearing it: that weapons differ, that loud moments fall on the right frame, that
## the mix has room, that voices are shared out fairly, and that music and places change smoothly.

const MIX_RATE: float = 44100.0
const THEMES: Array[String] = ["street", "rails", "warehouse", "club", "industry", "hideout", "rooftops", "docks", "casino", "fortress", "betrayal", "finale"]


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	_test_weapons_differ()
	_test_swings_fall_on_the_blow()
	_test_mix_of_layers()
	_test_every_id()
	await _test_voices()
	await _test_music_changes()
	await _test_groups()
	await _test_in_a_fight()


func _read(sound: StringName) -> PackedVector2Array:
	return _mix(AudioManager.get_sound(sound))


func _mix(stream: AudioStream) -> PackedVector2Array:
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start(0.0)
	return playback.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate()))


## How bright a sound is, from how often it crosses the middle; how long until it has died away; and when it is loudest.
func _describe(sound: StringName) -> Dictionary:
	var wave: PackedVector2Array = _read(sound)
	var rate: float = AudioServer.get_mix_rate()
	var window: int = int(rate * 0.02)
	var crossings: float = 0.0
	var weight: float = 0.0
	var sum: float = 0.0
	var most: float = 0.0
	var at: int = 0
	for i: int in range(1, wave.size()):
		sum += wave[i].x * wave[i].x - (wave[i - window].x * wave[i - window].x if i >= window else 0.0)
		if sum > most:
			most = sum
			at = i
		var energy: float = absf(wave[i].x)
		weight += energy
		if wave[i].x * wave[i - 1].x < 0.0:
			crossings += energy + absf(wave[i - 1].x)
	return {"bright": crossings / maxf(weight, 0.0001) * rate * 0.5, "seconds": wave.size() / rate, "loudest_at": (at - window * 0.5) / rate, "level": linear_to_db(sqrt(most / window))}


## Light blades are quick and bright, heavy ones slow and dark, and no two firearms share a voice.
func _test_weapons_differ() -> void:
	var swings: Dictionary = {}
	var hits: Dictionary = {}
	for id: StringName in [&"katana", &"axe", &"knives"]:
		swings[id] = _describe(StringName("swing_%s" % id))
		hits[id] = _describe(StringName("hit_%s" % id))
		var heavy: Dictionary = _describe(StringName("swing_%s_heavy" % id))
		check(heavy.seconds > swings[id].seconds and heavy.level > swings[id].level, "%s: a heavy swing is longer and louder" % id)
		check(_describe(StringName("hit_%s_heavy" % id)).level > hits[id].level, "%s: and so is its blow" % id)
	check(swings.knives.seconds < swings.katana.seconds and swings.katana.seconds < swings.axe.seconds, "knives are quicker than the sword, and the sword quicker than the axe")
	check(swings.knives.bright > swings.katana.bright and swings.katana.bright > swings.axe.bright * 1.5, "and brighter: %.0f, %.0f, %.0f" % [swings.knives.bright, swings.katana.bright, swings.axe.bright])
	check(hits.axe.bright < hits.katana.bright and hits.katana.bright < hits.knives.bright, "their blows as well")
	var guns: Array = []
	for id: StringName in [&"pistol", &"rifle", &"shotgun", &"mounted_gun", &"enemy_pistol", &"enemy_rifle", &"enemy_smg", &"enemy_machine_gun", &"enemy_cannon", &"sniper"]:
		var gun: Dictionary = _describe(id)
		for other: Array in guns:
			check(absf(gun.bright / other[1].bright - 1.0) > 0.04 or absf(gun.seconds - other[1].seconds) > 0.05 or absf(gun.level - other[1].level) > 1.0, "%s does not sound like %s" % [id, other[0]])
		guns.append([id, gun])
	check(_describe(&"shotgun").bright < _describe(&"pistol").bright and _describe(&"pistol").bright < _describe(&"rifle").bright, "the shotgun is deepest, the rifle sharpest")
	var parry: Dictionary = _describe(&"parry")
	check(parry.bright > _describe(&"block").bright * 1.5 and parry.seconds > _describe(&"block").seconds * 2.0 and parry.level > _describe(&"block").level, "a parry rings, a block only knocks")
	check(_describe(&"hit_fist").seconds < 0.3 and _describe(&"hit_kick").bright < _describe(&"hit_fist").bright, "a kick is duller than a fist")


## The loudest moment of a swing comes when the edge arrives.
func _test_swings_fall_on_the_blow() -> void:
	for id: String in ["katana", "axe", "knives"]:
		var data: MeleeWeaponData = load("res://resources/weapons/%s.tres" % id)
		for attack: AttackData in data.light_combo + data.heavy_combo:
			var key: String = "%s%s" % [id, "" if attack.kind == HitData.Kind.LIGHT else "_heavy"]
			var loudest: float = CombatSounds.get_swing_delay(key, attack.startup) + _describe(StringName("swing_%s" % key)).loudest_at
			check(loudest > attack.startup - 0.05 and loudest < attack.startup + attack.active + 0.075, "%s %s: heard at %.3f, lands at %.3f" % [id, attack.animation, loudest, attack.startup])
	for sound: StringName in [&"hit_katana", &"hit_axe", &"hit_knives", &"parry", &"block", &"pistol", &"hit_fist", &"impact"]:
		check(_describe(sound).loudest_at < 0.03, "%s is there at once" % sound)


## All three layers at once are as loud as a fight should be, and leave room for it.
func _test_mix_of_layers() -> void:
	for id: String in THEMES + ["boss", "final_boss"]:
		var layers: Array = []
		for layer: String in AudioManager.LAYERS:
			layers.append(load("res://assets/music/%s_%s.res" % [id, layer]))
		check(layers.all(func(stream: AudioStreamWAV) -> bool: return is_equal_approx(stream.get_length(), layers[0].get_length()) and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD), "%s: three layers in step" % id)
		check(layers[0].get_length() > 40.0, "%s: %.0f seconds before anything repeats" % [id, layers[0].get_length()])
	# One of them in full; tools/audio measures all of them when they are made.
	var sum: PackedVector2Array = _mix(load("res://assets/music/street_calm.res"))
	var calm: float = _get_level(sum)
	for layer: String in ["drive", "peak"]:
		var more: PackedVector2Array = _mix(load("res://assets/music/street_%s.res" % layer))
		for i: int in mini(sum.size(), more.size()):
			sum[i] += more[i]
	check(_get_level(sum) > calm + 3.0 and _get_level(sum) < -10.0, "a fight lifts the music by %.1f dB" % (_get_level(sum) - calm))
	var peak: float = 0.0
	for frame: Vector2 in sum:
		peak = maxf(peak, absf(frame.x))
	check(peak * float(SettingsManager.DEFAULTS[&"music_volume"]) < 1.15, "and it does not need squeezing, peak %.2f" % peak)
	var last: float = -1.0
	for step: int in 11:
		var share: float = AudioManager.get_layer_share(1, step / 10.0) + AudioManager.get_layer_share(2, step / 10.0)
		check(share >= last, "more fight, more music")
		last = share
	check(AudioManager.get_layer_share(2, 0.6) == 0.0 and AudioManager.get_layer_share(2, 1.0) == 1.0, "the last layer is kept for the end")


func _get_level(wave: PackedVector2Array) -> float:
	var energy: float = 0.0
	for i: int in range(0, wave.size(), 3):
		energy += wave[i].x * wave[i].x
	return linear_to_db(sqrt(energy / (wave.size() / 3.0)))


## Whatever a name is put together from, there is a sound for it.
func _test_every_id() -> void:
	var wanted: Array[StringName] = [&"parry", &"parry_heavy", &"roll", &"hit_fist", &"hit_kick", &"hit_blunt", &"hit_blade", &"block_soft", &"shell_heavy", &"lights_on", &"power_up"]
	for gun: String in ["pistol", "rifle", "shotgun"]:
		wanted.append_array([StringName("reload_%s" % gun), StringName("draw_%s" % gun), StringName(gun), StringName("hit_%s" % gun)])
	for blade: String in ["katana", "axe", "knives"]:
		wanted.append_array([StringName("draw_%s" % blade), StringName("swing_%s" % blade), StringName("swing_%s_heavy" % blade)])
	for voice: String in ["grunt", "fall"]:
		wanted.append_array([StringName(voice), StringName(voice + "_light"), StringName(voice + "_heavy")])
	for sound: StringName in EnemySounds.GUNS.values() + CombatSounds.LEDGES.values() + CombatSounds.SURFACES.values() + [&"swing_heavy", &"swing_blade", &"swing_blunt", &"swing_fist", &"enemy_pistol"]:
		wanted.append(sound)
	for spots: Array in StageSound.ROOM_SPOTS.values():
		wanted.append_array(spots)
	for strike: Dictionary in PointStrike.KINDS.values():
		wanted.append(strike.sound)
	for file: String in ResourceLoader.list_directory("res://resources/enemies") :
		var enemy: Enemy = Enemy.new()
		enemy.data = load("res://resources/enemies/" + file)
		wanted.append_array([EnemySounds.get_swing(enemy), EnemySounds.get_shot(enemy), EnemySounds.get_shout(enemy), EnemySounds.get_block(enemy), EnemySounds.get_voice(enemy, &"grunt"), EnemySounds.get_voice(enemy, &"fall")])
		enemy.free()
	for number: int in 12:
		for district: Dictionary in (load(StageScript.FOLDER % ("level_%02d" % (number + 1))) as JSON).data.districts:
			if district.has("ambience"):
				wanted.append(StringName(district.ambience[0]))
			for step: Array in district.steps:
				if step[0] == "sound":
					wanted.append(StringName(step[1]))
				for part: Variant in step:
					if part is Dictionary and part.has("sound"):
						wanted.append(StringName(part.sound))
	for sound: StringName in wanted:
		check(AudioManager.get_sound(sound) != null, "%s exists" % sound)
	for sound: StringName in [&"step", &"step_metal", &"step_gravel", &"grunt", &"effort", &"swing_katana", &"hit_katana", &"pistol"]:
		check(AudioManager._get_takes(sound).size() >= 4, "%s has %d takes" % [sound, AudioManager._get_takes(sound).size()])


func _count_playing(sound: StringName) -> int:
	return (AudioManager._voices + AudioManager._placed).filter(func(voice: Dictionary) -> bool: return voice.sound == sound and voice.player.playing).size()


func _test_voices() -> void:
	await frames(200)
	for i: int in 12:
		AudioManager.play(&"glass_break")
	check(_count_playing(&"glass_break") == 1, "the same sound at the same moment is one sound")
	for i: int in 12:
		await frames(3)
		AudioManager.play(&"glass_break")
	check(_count_playing(&"glass_break") <= AudioManager.MOST_ALIKE, "one kind never fills the room, %d" % _count_playing(&"glass_break"))
	# Every voice taken by something unimportant; a parry still gets through.
	var filler: Array = AudioManager._takes.keys().filter(func(id: StringName) -> bool: return AudioManager._get_rank(id) <= 2 and not AudioManager._get_takes(id).is_empty() and AudioManager.get_sound(id).get_length() > 0.8)
	for id: StringName in filler:
		AudioManager.play(id)
	check(AudioManager._voices.all(func(voice: Dictionary) -> bool: return voice.player.playing), "all voices are taken")
	AudioManager.play(&"parry")
	check(_count_playing(&"parry") == 1, "a parry is heard all the same")
	for voice: Dictionary in AudioManager._voices:
		voice.player.stop()
		voice.sound = &"parry_%d" % 0
	for voice: Dictionary in AudioManager._voices:
		voice.player.stream = AudioManager.get_sound(&"roar")
		voice.player.play()
		voice.rank = 4
	AudioManager.play(&"step")
	check(_count_playing(&"step") == 0, "but a footstep does not push out what matters")
	for voice: Dictionary in AudioManager._voices:
		voice.player.stop()
	AudioManager.play_at(&"explosion", Vector2(640, 360))
	var placed: Dictionary = AudioManager._placed.filter(func(voice: Dictionary) -> bool: return voice.sound == &"explosion")[0]
	check(placed.player.global_position == Vector2(640, 360) and placed.player.max_distance == AudioManager.HEARING, "a blast is heard from where it is")
	check(AudioManager._to_warm.is_empty(), "everything has been read before it is needed")


func _test_music_changes() -> void:
	AudioManager.play_music(&"street")
	await frames(90)
	AudioManager.play_music(&"boss", 1.0)
	var lowest: float = INF
	for i: int in 70:
		await get_tree().process_frame
		var power: float = 0.0
		for deck: AudioStreamPlayer in AudioManager._decks:
			power += db_to_linear(deck.volume_db) ** 2 if deck.playing else 0.0
		lowest = minf(lowest, power)
	check(lowest > 0.45, "one theme hands over to the next without a hole, %.2f" % lowest)
	await frames(30)
	check(AudioManager.music == &"boss" and not AudioManager._decks[1 - AudioManager._deck].playing, "and then it is alone")
	var loop: AudioStreamWAV = (AudioManager._decks[AudioManager._deck].stream as AudioStreamSynchronized).get_sync_stream(0)
	check(loop.loop_begin == 0 and absf(loop.loop_end - loop.get_length() * loop.mix_rate) < 2.0, "it goes round from end to start")
	AudioManager.play_music(&"menu")
	await frames(4)


func _test_groups() -> void:
	for pair: Array in [[&"Music", &"music_volume"], [&"SFX", &"sfx_volume"], [&"Ambience", &"ambience_volume"]]:
		for other: Array in [[&"Music", &"music_volume"], [&"SFX", &"sfx_volume"], [&"Ambience", &"ambience_volume"]]:
			SettingsManager.set_value(other[1], SettingsManager.DEFAULTS[other[1]])
		SettingsManager.set_value(pair[1], 0.0)
		for bus: StringName in [&"Music", &"SFX", &"Ambience"]:
			check(AudioServer.is_bus_mute(AudioServer.get_bus_index(bus)) == (bus == pair[0]), "%s is set apart from %s" % [pair[0], bus])
	SettingsManager.set_value(&"ambience_volume", 0.8)
	AudioManager.play_ambience(&"rain", -13.0)
	await frames(10)
	var quiet: float = AudioManager._ambience.volume_db
	AudioManager.is_fighting = true
	await frames(90)
	check(AudioManager._ambience.volume_db < quiet - 5.0 and AudioManager._ambience.bus == &"Ambience", "the rain steps back in a fight")
	AudioManager.is_fighting = false
	AudioManager.stop_ambience()


## A crowd on Hard, seen from the desk.
func _test_in_a_fight() -> void:
	var stage: EncounterArena = (load("res://scenes/gameplay/encounter_arena.tscn") as PackedScene).instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(2)
	stage.select.hide()
	get_tree().paused = false
	GameSession.set_difficulty(2)
	stage.director.start(Waves.read(["street_fighter*4 gunman*2 knifer*2", "bruiser*2 shield_bearer*2 assassin*2"]))
	var heard: Dictionary = {}
	stage.director.sounded.connect(func(sound: StringName, _at: Vector2) -> void: heard[sound] = true)
	var bot: FightBot = FightBot.new()
	bot.stage = stage
	bot.director = stage.director
	bot.skill = 0.9
	add_child(bot)
	var most: int = 0
	for i: int in 60 * 40:
		await get_tree().physics_frame
		stage.player.combat.health.refill()
		most = maxi(most, (AudioManager._voices + AudioManager._placed).filter(func(voice: Dictionary) -> bool: return voice.player.playing).size())
		if not stage.director.is_running():
			break
	check(heard.size() >= 8, "a crowd has many voices, %s" % [heard.keys()])
	check(most <= AudioManager.VOICES + AudioManager.PLACED_VOICES and most > 4, "never more than there are, %d at once" % most)
	for sound: StringName in heard:
		check(not AudioManager._get_takes(sound).is_empty(), "%s can be heard" % sound)
	bot.release()
	bot.queue_free()
	stage.queue_free()
	GameSession.set_difficulty(1)
	await frames(2)
