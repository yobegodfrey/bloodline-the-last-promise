extends EncounterSuite
## Everything that is spoken: each line in the game has a recording by the right person, the recording says what the page
## says, it starts and stops with its panel, and a fight is full of voices without anybody repeating himself.

const PEOPLE: Array[String] = ["mabullet", "nia", "dez", "victor_cross", "neighbour", "don_alessandro", "commander_hayes", "butcher", "razor", "collector", "dockmaster", "blackout", "rico"]

var _checked: Dictionary = {}


func run() -> void:
	seed(3)
	_test_every_line()
	_test_hidden_lines()
	_test_files()
	_test_cast()
	await _test_dialogue()
	await _test_skipping()
	await _test_silence()
	await _test_menus()
	await load_arena()
	remove_barrels()
	await _test_mix()
	await _test_no_repeats()
	await _test_occasions()
	await _test_fight()


func _read(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _check_line(id: String, text: String, speaker: String) -> void:
	var line: Dictionary = VoiceBank.get_line(id)
	_checked[id] = true
	check(not line.is_empty(), "%s has a voice: %s" % [id, text.left(40)])
	if line.is_empty():
		return
	check(line.text == text, "%s: the recording belongs to these words" % id)
	check(line.speaker == speaker and String(line.file).begins_with(speaker + "/"), "%s: %s says it, not %s" % [id, speaker, line.speaker])


## Both kinds of story files. Captions have no speaker, and Mabullet reads them.
func _test_every_line() -> void:
	for n: int in range(1, 13):
		var level: String = "level_%02d" % n
		var scenes: Dictionary = _read("res://data/dialogue/%s.json" % level)
		for district: Dictionary in _read("res://data/stages/%s.json" % level).districts:
			for talk: String in district.get("talks", {}):
				scenes["%s.%s" % [district.id, talk]] = district.talks[talk]
		for scene: String in scenes:
			for i: int in scenes[scene].size():
				var line: Dictionary = scenes[scene][i]
				_check_line("%s/%s/%d" % [level, scene, i], line.text, line.get("speaker", "mabullet"))


## Words outside the story files: what bosses shout and say last, headlines in fights, defeat, and balloons in menus.
func _test_hidden_lines() -> void:
	for folder: String in ["res://resources/enemies/", "res://resources/captains/"]:
		for file: String in ResourceLoader.list_directory(folder):
			var data: BossData = load(folder + file) as BossData
			if data == null:
				continue
			for phase: BossPhase in data.phases:
				if not phase.line.is_empty():
					_check_line("headline/" + phase.line, phase.line, String(data.id))
			if not data.defeat_line.is_empty():
				_check_line("headline/" + data.defeat_line, data.defeat_line, String(data.id) if data.defeat_line.contains("...") else "mabullet")
	for n: int in range(1, 13):
		for district: Dictionary in _read("res://data/stages/level_%02d.json" % n).districts:
			_look_for_headlines(district)
	var pattern: RegEx = RegEx.create_from_string("(?:fail\\(|\"bubble\": |get_scene\\(&\"katana\", )\"((?:[^\"\\\\]|\\\\.)+)\"")
	var found: int = 0
	for folder: String in ["res://scripts/ui/", "res://scripts/levels/"]:
		for file: String in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for hit: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(folder + file)):
					var words: String = hit.get_string(1).c_unescape().replace("\n", " ")
					check(not VoiceBank.get_line("headline/" + words).is_empty(), "%s: \"%s\" has a voice" % [file, words])
					_checked["headline/" + words] = true
					found += 1
	check(found >= 12, "balloons and calls after a defeat were found, %d" % found)
	for words: String in PauseMenu.LINES + ["Reinforcements!"]:
		check(not VoiceBank.get_line("headline/" + words).is_empty(), "\"%s\" has a voice" % words)
		_checked["headline/" + words] = true
	for id: String in VoiceBank.get_ids():
		check(_checked.has(id), "%s is still said somewhere" % id)


func _look_for_headlines(what: Variant) -> void:
	if what is Array:
		if what.size() == 2 and what[0] is String and what[0] == "say":
			check(not VoiceBank.get_line("headline/" + what[1]).is_empty(), "%s has a voice" % what[1])
			_checked["headline/" + what[1]] = true
		for part: Variant in what:
			_look_for_headlines(part)
	elif what is Dictionary:
		if what.has("line") and what.line is String:
			check(not VoiceBank.get_line("headline/" + what.line).is_empty(), "\"%s\" has a voice" % what.line)
			_checked["headline/" + what.line] = true
		for part: Variant in what.values():
			_look_for_headlines(part)


## Every recording can be played, is as long as the list says, and belongs to one line only.
func _test_files() -> void:
	var owners: Dictionary = {}
	for id: String in VoiceBank.get_ids():
		var line: Dictionary = VoiceBank.get_line(id)
		var stream: AudioStreamWAV = load(VoiceBank.get_file_path(line.file))
		check(not owners.has(line.file), "%s is used once" % line.file)
		owners[line.file] = id
		check(stream != null and absf(stream.get_length() - float(line.seconds)) < 0.06, "%s can be played" % line.file)
		check(line.mouth.length() >= int(float(line.seconds) * VoiceBank.MOUTH_RATE) - 1 and line.mouth.contains("9"), "%s: the mouth moves" % line.file)
		var letters: float = line.text.length()
		check(float(line.seconds) > letters / 32.0 and float(line.seconds) < letters / 4.0 + 1.8, "%s: %.1f seconds for %d letters" % [line.file, line.seconds, letters])
	for speaker: StringName in _get_fighters():
		for occasion: String in VoiceBank.get_occasions(speaker):
			for take: Array in VoiceBank.get_takes(speaker, occasion):
				var stream: AudioStreamWAV = load(VoiceBank.get_file_path(take[0]))
				check(stream != null and stream.get_length() > 0.08 and stream.get_length() < 4.5 and not owners.has(take[0]), "%s can be played" % take[0])
				owners[take[0]] = occasion
				check((take[1] != "") == (StringName(occasion) in CombatVoices.WORDS), "%s: words are shown, sounds are not" % take[0])


func _get_fighters() -> Array[StringName]:
	var fighters: Array[StringName] = [&"mabullet"]
	for folder: String in ["res://resources/enemies/", "res://resources/captains/"]:
		for file: String in ResourceLoader.list_directory(folder):
			fighters.append((load(folder + file) as EnemyData).id)
	return fighters


## Middle pitch of somebody's recordings in hertz, from the first few seconds of speech.
func _get_pitch(speaker: String) -> float:
	var found: Array[float] = []
	for id: String in VoiceBank.get_ids():
		var line: Dictionary = VoiceBank.get_line(id)
		if line.speaker != speaker or found.size() > 60:
			continue
		var stream: AudioStreamWAV = load(VoiceBank.get_file_path(line.file))
		var playback: AudioStreamPlayback = stream.instantiate_playback()
		playback.start()
		var wave: PackedVector2Array = playback.mix_audio(AudioServer.get_mix_rate() / stream.mix_rate if false else 1.0, int(minf(stream.get_length(), 2.0) * AudioServer.get_mix_rate()))
		var rate: float = AudioServer.get_mix_rate()
		for at: int in range(0, wave.size() - 3200, 3000):
			var energy: float = 0.0
			for i: int in range(0, 1200, 4):
				energy += wave[at + i].x * wave[at + i].x
			if energy < 0.6:
				continue
			var best: float = 0.0
			var best_lag: int = 0
			for lag: int in range(int(rate / 420.0), int(rate / 55.0), 3):
				var sum: float = 0.0
				var other: float = 0.0001
				for i: int in range(0, 1200, 4):
					sum += wave[at + i].x * wave[at + i + lag].x
					other += wave[at + i + lag].x * wave[at + i + lag].x
				var fit: float = sum / sqrt(energy * other)
				if fit > best + 0.05:
					best = fit
					best_lag = lag
			if best > 0.6:
				found.append(rate / best_lag)
	found.sort()
	return found[found.size() / 2] if not found.is_empty() else 0.0


func _test_cast() -> void:
	var pitches: Dictionary = {}
	for speaker: String in ["mabullet", "nia", "butcher", "collector"]:
		pitches[speaker] = _get_pitch(speaker)
	print("PITCH %s" % pitches)
	check(pitches.nia > pitches.mabullet * 1.5, "Nia is a child")
	check(pitches.butcher < pitches.mabullet * 0.97, "the Butcher is deeper than Mabullet")
	check(pitches.collector > pitches.mabullet * 1.15, "the Collector is higher")
	check(pitches.mabullet > 75.0 and pitches.mabullet < 135.0, "Mabullet is medium deep")
	for enemy: StringName in _get_fighters():
		check(VoiceBank.can_fight(enemy), "%s has a voice in a fight" % enemy)
		for occasion: StringName in [&"shout", &"hurt", &"fall", &"taunt", &"laugh" if enemy != &"mabullet" else &"parry"]:
			check(not VoiceBank.get_takes(enemy, occasion).is_empty(), "%s: %s" % [enemy, occasion])
		check(VoiceBank.get_takes(enemy, &"hurt").size() >= 2 and VoiceBank.get_takes(enemy, &"taunt").size() >= 3, "%s: more than one of each" % enemy)


func _make_player() -> DialoguePlayer:
	var scene: DialoguePlayer = DialoguePlayer.new()
	add_child(scene)
	scene.load_scenes("res://data/dialogue/level_01.json")
	return scene


func _until(condition: Callable, limit: int = 600) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


## The voice starts with the panel, the words keep up with it, the mouth moves, and the next line waits for a press.
func _test_dialogue() -> void:
	var scene: DialoguePlayer = _make_player()
	scene.play("opening")
	for i: int in 4:
		var id: String = scene.get_voice_id(i)
		check(scene._index == i and AudioManager.get_speech().get("file", "") == VoiceBank.get_line(id).file, "%s is spoken when it appears" % id)
		check(await _until(func() -> bool: return AudioManager._is_line_on(), 60), "%s: at once" % id)
		var widest: float = 0.0
		var heads: Dictionary = {}
		var started: int = Time.get_ticks_msec()
		while AudioManager.is_speaking() and Time.get_ticks_msec() - started < 9000:
			widest = maxf(widest, AudioManager.get_mouth())
			heads[Blinker.talk(&"happy", AudioManager.get_mouth())] = true
			await get_tree().process_frame
		check(not AudioManager.is_speaking(), "%s: it ends by itself" % id)
		check(scene._is_complete(), "%s: all words are there when the voice is done" % id)
		check(widest > 0.7 and heads.size() >= 3, "%s: the mouth moves, %d shapes" % [id, heads.size()])
		check(scene._index == i, "%s: nothing turns the page but the player" % id)
		await frames(12)
		scene._press()
	check(not scene.is_playing() and not AudioManager.is_speaking(), "and then it is over")
	scene.queue_free()
	await frames(2)


## Turning the page, skipping and leaving all end the voice, and never two at once.
func _test_skipping() -> void:
	var scene: DialoguePlayer = _make_player()
	SaveManager.mark_seen("candles")
	scene.play("candles")
	for i: int in 4:
		await _until(func() -> bool: return AudioManager._is_line_on(), 60)
		scene._age = 1.0
		scene._press()
		check(scene._is_complete() and scene._index == i, "the first press shows all words")
		check(AudioManager.is_speaking(), "and lets him finish the sentence")
		scene._press()
		check(AudioManager.get_speech().file == VoiceBank.get_line(scene.get_voice_id(i + 1)).file, "the second one goes on to the next voice")
	await _until(func() -> bool: return AudioManager._is_line_on(), 60)
	scene.skip()
	check(not scene.is_playing() and not AudioManager.is_speaking(), "skipping ends the voice")
	await get_tree().create_timer(0.25, true, false, true).timeout
	check(not AudioManager._speech.playing, "for good")
	# Quickly through everything.
	scene.play("aftermath")
	for i: int in 20:
		scene._age = 1.0
		scene._press()
	await get_tree().create_timer(0.25, true, false, true).timeout
	check(not scene.is_playing() and not AudioManager._speech.playing, "rushing through leaves nobody talking")
	# Leaving in the middle: the scene is gone and so is the voice.
	scene.play("street")
	await _until(func() -> bool: return AudioManager._is_line_on(), 60)
	scene._end()
	await get_tree().create_timer(0.25, true, false, true).timeout
	check(not AudioManager._speech.playing, "an interrupted scene is silent")
	scene.queue_free()
	await frames(2)


func _test_silence() -> void:
	SettingsManager.set_value(&"voice_volume", 0.0)
	var scene: DialoguePlayer = _make_player()
	scene.play("drawer")
	await frames(5)
	check(not scene._is_voiced and not AudioManager.is_speaking(), "with voices turned off the words tick as before")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")), "and the bus is closed")
	scene._end()
	scene.queue_free()
	SettingsManager.set_value(&"voice_volume", 1.0)
	SettingsManager.set_value(&"music_volume", 0.0)
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")), "voices do not depend on the music")
	SettingsManager.set_value(&"music_volume", 0.7)
	await frames(2)


func _test_menus() -> void:
	MenuBackdrop._said.clear()
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.scene = {"bubble": "Which one\ntonight?"}
	backdrop._speak()
	check(AudioManager.get_speech().get("text", "") == "Which one tonight?", "balloons in menus speak")
	AudioManager.hush()
	backdrop._speak()
	check(not AudioManager.is_speaking(), "but not every time")
	backdrop.free()
	await frames(8)


## Words can be understood over the loudest fight, and do not drown it.
func _test_mix() -> void:
	var loudness: Array[float] = []
	for id: String in ["level_01/opening/2", "level_04/boss_before/0", "level_12/boss_before/2", "headline/Melt!"]:
		var stream: AudioStreamWAV = load(VoiceBank.get_file_path(VoiceBank.get_line(id).file))
		var playback: AudioStreamPlayback = stream.instantiate_playback()
		playback.start()
		var peak: float = 0.0
		var energy: Array[float] = []
		var wave: PackedVector2Array = playback.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate()))
		for at: int in range(0, wave.size() - 480, 480):
			var sum: float = 0.0
			for i: int in range(0, 480, 3):
				sum += wave[at + i].x * wave[at + i].x
				peak = maxf(peak, absf(wave[at + i].x))
			energy.append(sum / 160.0)
		energy.sort()
		loudness.append(linear_to_db(sqrt(energy[int(energy.size() * 0.7)])))
		check(peak < 0.99, "%s does not clip, %.2f" % [id, peak])
	print("LOUDNESS %s" % [loudness])
	check(loudness.max() - loudness.min() < 5.0 and loudness.min() > -26.0, "everybody is equally loud, %s" % [loudness])
	for bus: StringName in [&"Music", &"SFX", &"Ambience"]:
		var index: int = AudioServer.get_bus_index(bus)
		var makes_room: bool = false
		for i: int in AudioServer.get_bus_effect_count(index):
			var effect: AudioEffectCompressor = AudioServer.get_bus_effect(index, i) as AudioEffectCompressor
			makes_room = makes_room or effect != null and effect.sidechain == &"Voice"
		check(makes_room, "%s steps back for words" % bus)
	await frames(1)


func _test_no_repeats() -> void:
	var voices: CombatVoices = CombatVoices.new()
	for count: int in [2, 3, 6]:
		var last: int = -1
		var seen: Dictionary = {}
		for i: int in count * 40:
			var take: int = voices._draw("x%d" % count, count)
			check(take != last, "never the same take twice in a row, of %d" % count)
			last = take
			seen[take] = int(seen.get(take, 0)) + 1
		check(seen.size() == count and seen.values().max() - seen.values().min() <= 1, "all of %d are used equally" % count)
	voices.free()
	await frames(1)


func _get_voices() -> CombatVoices:
	for child: Node in arena.get_children():
		if child is CombatVoices:
			return child
	return null


## What happens to somebody is heard from him, in his own voice.
func _test_occasions() -> void:
	var voices: CombatVoices = _get_voices()
	check(voices != null, "the arena has voices")
	for id: String in ["bruiser", "acrobat", "knifer"]:
		var enemy: Enemy = await place(id, Vector2(300, 0))
		await get_tree().create_timer(0.3).timeout
		for occasion: StringName in [&"hurt", &"fall", &"taunt"]:
			voices._next.clear()
			voices._quiet_until = 0.0
			for cry: Dictionary in AudioManager._cries:
				cry.player.stop()
			var is_heard: bool = false
			for i: int in 30:
				is_heard = is_heard or voices.speak(enemy, occasion)
			check(is_heard and AudioManager.is_crying(enemy.get_instance_id()), "%s: %s" % [id, occasion])
			var stream: AudioStream = null
			for cry: Dictionary in AudioManager._cries:
				if cry.player.playing and cry.speaker == enemy.get_instance_id():
					stream = cry.player.stream
			check(stream != null and stream.resource_path.contains("/%s/" % id), "%s: in his own voice" % id)
	var enemy: Enemy = await place("bruiser", Vector2(300, 0))
	AudioManager.say("level_01/opening/2")
	check(not voices.speak(enemy, &"taunt"), "nobody taunts while a line is spoken")
	AudioManager.hush()


## A whole fight, counted.
func _test_fight() -> void:
	var voices: CombatVoices = _get_voices()
	var heard: Dictionary = {}
	var together: Array[int] = [0]
	var words: Array = []
	voices.spoke.connect(func(text: String, _at: Vector2, is_player: bool) -> void: words.append([voices._clock, text, is_player]))
	await place("street_fighter", Vector2(300, 0), 1)
	director._gap_left = 0.0
	for id: String in ["knifer", "bruiser", "gunman"]:
		director.spawn(get_enemy(id), SPOT + Vector2(-400 if id == "knifer" else 520, 0))
	var bot: FightBot = FightBot.new()
	bot.stage = arena
	bot.director = director
	add_child(bot)
	var before: Dictionary = {}
	var start: float = voices._clock
	for i: int in 60 * 40:
		await get_tree().physics_frame
		player.combat.health.current = maxf(player.combat.health.current, player.combat.health.maximum * 0.5)
		for enemy: Enemy in director.enemies:
			enemy.health.current = maxf(enemy.health.current, enemy.health.maximum * 0.5)
		var count: int = 0
		for cry: Dictionary in AudioManager._cries:
			if cry.player.playing:
				count += 1
				if before.get(cry.player) != cry.since:
					before[cry.player] = cry.since
					var path: String = cry.player.stream.resource_path
					heard[path] = int(heard.get(path, 0)) + 1
		together[0] = maxi(together[0], count)
	bot.set_physics_process(false)
	bot.release()
	bot.queue_free()
	var seconds: float = voices._clock - start
	var total: int = heard.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	print("VOICES in %.0f s: %d cries from %d recordings, %d with words, most together %d, most often %d" % [seconds, total, heard.size(), words.size(), together[0], heard.values().max()])
	check(total > 20 and heard.size() > 15, "a fight is full of voices, %d" % total)
	check(words.size() >= 4 and words.size() < seconds * 0.7, "with some words, not a flood of them, %d" % words.size())
	check(together[0] <= AudioManager.CRIES, "never more than there are voices")
	check(heard.values().max() <= maxf(total * 0.2, 5.0), "nobody repeats himself all the time")
	for i: int in range(1, words.size()):
		check(words[i][1] != words[i - 1][1], "nobody says the same thing twice in a row")
	director.clear()
	await frames(5)
