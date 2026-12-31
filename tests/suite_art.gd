extends EncounterSuite
## Art and sound: nothing is missing, effects follow the settings, and each weapon has its own moves.

const SOUND_CALLS: String = "(?:AudioManager\\.play|sounded\\.emit|(?<![\\w.])play|play_ambience)(?:\\.bind)?\\(&\"([a-z_]+)\""


func run() -> void:
	_test_files()
	_test_sounds()
	_test_takes()
	_test_music()
	_test_cast()
	_test_prompts()
	await load_arena()
	await _test_effects()
	await _test_finishers()
	await _test_camera()
	arena.queue_free()
	await frames(2)
	await _test_wipe()
	await _test_places()


func _test_files() -> void:
	check(ProjectSettings.get_setting("application/config/icon") == "res://assets/ui/icon/icon.png", "the game has its own icon")
	for file: String in ["icon", "launcher", "adaptive_foreground", "adaptive_background", "adaptive_monochrome", "loading"]:
		var picture: Texture2D = load("res://assets/ui/icon/%s.png" % file)
		check(picture != null and picture.get_width() >= 192, "icon file %s is there" % file)
	var presets: ConfigFile = ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "export presets can be read")
	for preset: int in 2:
		for key: String in ["main_192x192", "adaptive_foreground_432x432", "adaptive_background_432x432", "adaptive_monochrome_432x432"]:
			check(ResourceLoader.exists(presets.get_value("preset.%d.options" % preset, "launcher_icons/" + key, "")), "preset %d has its %s icon" % [preset, key])


## Every sound named anywhere in the code exists.
func _test_sounds() -> void:
	var pattern: RegEx = RegEx.create_from_string(SOUND_CALLS)
	var found: Dictionary = {}
	for path: String in _get_scripts("res://scripts"):
		if path.ends_with("_visual.gd") or "/states/" in path:
			continue
		for call_: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			found[call_.get_string(1)] = path
	for sound: StringName in CombatSounds.SURFACES.values():
		found[String(sound)] = "footsteps"
	check(found.size() >= 30, "the scan finds the sounds, %d" % found.size())
	for sound: String in found:
		check(AudioManager.get_sound(StringName(sound)) != null, "sound %s, used in %s, exists" % [sound, found[sound]])
	check(ResourceLoader.exists("res://assets/music/menu_calm.res"), "the main menu has its own theme")


## Sounds heard often vary, and all of them are strong enough to be heard.
func _test_takes() -> void:
	for sound: StringName in [&"swing_katana", &"hit_katana_heavy", &"swing_axe", &"swing_knives", &"hit_pistol", &"hit_rifle", &"hit_shotgun", &"hit_katana", &"hit_axe", &"hit_knives", &"grunt", &"shout", &"step", &"shotgun"]:
		var last: AudioStream = AudioManager._pick_take(sound)
		check(AudioManager._takes[sound].size() >= 3, "%s has three takes or more" % sound)
		var repeats: int = 0
		for i: int in 20:
			var next: AudioStream = AudioManager._pick_take(sound)
			repeats += 1 if next == last else 0
			last = next
		check(repeats == 0, "%s never repeats a take at once" % sound)
	for sound: StringName in [&"hit_katana", &"hit_axe", &"hit_knives", &"impact", &"shotgun", &"explosion", &"stinger"]:
		check(_measure(AudioManager.get_sound(sound)).loudest > -17.5, "%s has body, %.1f dB" % [sound, _measure(AudioManager.get_sound(sound)).loudest])
	check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Music")) >= 1 and AudioServer.get_bus_effect_count(0) >= 1, "blows cut through the music, and a limiter prevents distortion")


## Every layer is loud enough and does not click where it repeats. suite_audio listens to them together.
func _test_music() -> void:
	for file: String in ResourceLoader.list_directory("res://assets/music/"):
		if not file.ends_with(".res"):
			continue
		var music: AudioStreamWAV = load("res://assets/music/" + file)
		var found: Dictionary = _measure(music)
		check(found.average > (-23.0 if "home" in file or "sorrow" in file or "ending" in file or "_peak" in file else -18.5) and found.average < -8.0, "%s: loudness %.1f dB" % [file, found.average])
		check(found.peak < 1.0, "%s: does not distort" % file)
		if music.loop_mode == AudioStreamWAV.LOOP_FORWARD:
			check(found.seam <= found.steepest * 1.1, "%s: no click where it repeats, %.2f of %.2f" % [file, found.seam, found.steepest])


## Average level, peak, and the step from the last sample to the first compared with the steepest one elsewhere.
func _measure(stream: AudioStreamWAV) -> Dictionary:
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start(0.0)
	var frames_: PackedVector2Array = playback.mix_audio(1.0, int(stream.get_length() * AudioServer.get_mix_rate()) + 400)
	var energy: float = 0.0
	var peak: float = 0.0
	var steepest: float = 0.0
	var seam: float = 0.0
	var end: int = frames_.size() - 400
	# The loudest twentieth of a second, which is what a blow is judged by.
	var window: int = int(AudioServer.get_mix_rate() * 0.05)
	var sum: float = 0.0
	var most: float = 0.0
	for i: int in range(1, frames_.size()):
		var step: float = absf(frames_[i].x - frames_[i - 1].x)
		if i > end - 20:
			seam = maxf(seam, step)
		else:
			steepest = maxf(steepest, step)
			energy += frames_[i].x * frames_[i].x
			peak = maxf(peak, absf(frames_[i].x))
		sum += frames_[i].x * frames_[i].x - (frames_[i - window].x * frames_[i - window].x if i > window else 0.0)
		most = maxf(most, sum)
	return {"average": linear_to_db(sqrt(energy / end)), "peak": peak, "seam": seam, "steepest": steepest, "loudest": linear_to_db(sqrt(most / window))}


## Everyone can be drawn in every mood, nobody looks like anybody else, and only Mabullet wears the bracelet.
func _test_cast() -> void:
	var paper: Node2D = Node2D.new()
	var ink: InkBatch = InkBatch.new()
	ink.begin(paper)
	var seen: Dictionary = {}
	for id: StringName in Cast.get_ids():
		var look: FigureLook = Cast.get_look(id)
		var features: int = hash([look.skin, look.hair, look.hair_color, look.top, look.bulk, look.tails, look.scarf, look.pauldron])
		check(not seen.has(features), "%s has a design of their own" % id)
		seen[features] = id
		check(look.bracelet == (id == &"mabullet"), "%s: the bracelet belongs to Mabullet" % id)
		for mood: StringName in HeadArt.MOODS:
			FigureArt.draw(ink, Transform2D.IDENTITY, look, Pose.make(), &"katana", 0.0, mood)
	for outfit: StringName in Cast.OUTFITS:
		for id: StringName in [&"street_fighter", &"gunman", &"bruiser", &"assassin", &"heavy_gunner"]:
			FigureArt.draw(ink, Transform2D.IDENTITY, Cast.get_look(id, outfit), Pose.make())
	check(ink._points.size() > 1000, "all of them were drawn")
	# Both hands stay on a two-handed weapon in any swing.
	var bulk: float = Cast.get_look(&"mabullet").bulk
	var worst: float = 0.0
	for turn: int in 24:
		var pose: PackedFloat32Array = Pose.make({"weapon": turn * 0.26 - 3.0, "arm_f": PI * 0.5 - (turn * 0.26 - 3.0), "elbow_f": 0.5})
		FigureArt.support(pose, bulk, WeaponGrip.get_support(&"katana"))
		check(is_finite(pose[Pose.ARM_B]) and is_finite(pose[Pose.ELBOW_B]), "swing %d: the far arm can reach" % turn)
		worst = maxf(worst, absf(pose[Pose.ARM_B] - pose[Pose.ARM_F]))
	check(worst < PI + 1.0, "the far arm never swings the long way round, %.2f" % worst)
	paper.free()


func _get_scripts(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			result.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		result.append_array(_get_scripts(folder.path_join(child)))
	return result


func _test_prompts() -> void:
	var plain: float = PromptArt.get_width("Run with Shift now", 30)
	check(PromptArt.get_width("Run with [Shift] now", 30) > plain, "a drawn key takes more room than its name")
	check(PromptArt.get_width("", 30) == 0.0, "nothing to draw is harmless")
	check(PromptArt.get_width("[A]", 30) >= 30.0, "single letters get a full button")
	var parts: int = PromptArt._pattern.search_all("[A] [D] move, [E] uses").size()
	check(parts == 6, "text and keys are told apart, %d" % parts)


func _count_effects() -> int:
	return arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is ImpactEffect and node.visible).size()


func _test_effects() -> void:
	arena.select.hide()
	get_tree().paused = false
	var actors: Node = arena.get_node("Actors")
	for style: int in ImpactEffect.Style.values():
		ImpactEffect._next_word = 0
		var effect: ImpactEffect = ImpactEffect.spawn(actors, SPOT, style, Color.WHITE, 60.0, 0.0, true)
		check(ImpactEffect.LIFETIMES.has(style), "effect %d ends by itself" % style)
		check(ImpactEffect.WORDS.has(style) == not effect.word.is_empty(), "effect %d speaks only when it should" % style)
		if ImpactEffect.WORDS.has(style):
			check(ImpactEffect.spawn(actors, SPOT, style, Color.WHITE, 60.0, 0.0, true).word.is_empty(), "effect %d: never two words at once" % style)
	for weapon: StringName in ShotEffect.FLASHES:
		ShotEffect.spawn(actors, SPOT, PackedVector2Array([SPOT + Vector2(400, 0)]), weapon)
	await frames(60)
	check(_count_effects() == 0 and not actors.get_children().any(func(node: Node) -> bool: return node is ShotEffect and node.visible), "all effects clean up after themselves")
	SettingsManager.set_value(&"reduced_effects", true)
	check(ImpactEffect.spawn(actors, SPOT, ImpactEffect.Style.CHOP, Color.WHITE, 60.0, 0.0, true).word.is_empty(), "reduced effects removes the comic words")
	SettingsManager.set_value(&"reduced_effects", false)
	await frames(40)


func _test_finishers() -> void:
	# His state machine would ask for the idle pose again.
	player.set_physics_process(false)
	var seen: Array[StringName] = []
	for id: StringName in [&"katana", &"axe", &"knives"]:
		player.combat.loadout.select(id)
		var weapon: MeleeWeaponData = player.combat.loadout.melee
		var built: MeleeWeaponData = WeaponProgress.build(weapon, 9999, [])
		for attack: AttackData in [weapon.combo_finisher, built.mastery_finisher]:
			check(SwingArt.has_move(attack.animation), "%s: %s has a swing" % [id, attack.animation])
			check(not attack.animation in seen, "%s: %s belongs to this weapon alone" % [id, attack.animation])
			seen.append(attack.animation)
			player.visual.play(attack.animation, 0.3, true)
			await frames(6)
			check(player.visual._pose.size() == Pose.COUNT, "%s: %s can be posed" % [id, attack.animation])
		player.visual.play(&"fury", 0.3, true)
		await frames(4)
	for id: StringName in [&"pistol", &"rifle", &"shotgun"]:
		player.combat.loadout.select(id)
		for step: StringName in [&"aim", &"shoot", &"reload"]:
			player.visual.play(step, 0.4, true)
			await frames(5)
	check(player.visual.animation == &"reload", "every gun can be aimed, fired and reloaded")
	player.visual.play(&"idle")
	player.set_physics_process(true)


func _test_camera() -> void:
	arena.camera.punch_in(0.2)
	await frames(8)
	check(arena.camera.zoom.x > 1.03, "a finishing blow brings the view closer")
	await frames(60)
	check(absf(arena.camera.zoom.x - 1.0) < 0.01, "and lets it go again")
	SettingsManager.set_value(&"reduced_effects", true)
	arena.camera.punch_in(0.2)
	await frames(8)
	check(absf(arena.camera.zoom.x - 1.0) < 0.01, "but not with reduced effects")
	SettingsManager.set_value(&"reduced_effects", false)


func _test_wipe() -> void:
	await SceneRouter.cover()
	check(is_equal_approx(SceneRouter.amount, 1.0), "the ink covers the scene")
	await SceneRouter.uncover()
	check(is_zero_approx(SceneRouter.amount), "and clears completely")


## Air and footsteps follow the place he is in.
func _test_places() -> void:
	SaveManager.start_new(1)
	SaveManager.begin_level("level_05", 1)
	SaveManager.data.checkpoint = "foundry"
	var level: Level = (load("res://scenes/levels/level_05.tscn") as PackedScene).instantiate()
	add_child(level)
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(120)
	var block: SceneryBlock = SceneryBlock.find_at(get_tree(), level.player.position.x)
	check(block != null and block.get("theme") == "foundry", "the place under his feet is known")
	check(CombatSounds.SURFACES["foundry"] == &"step_metal", "and it rings like metal")
	var air: Array[Node] = level.get_node("Weather").get_children().filter(func(node: Node) -> bool: return node is AirLayer)
	check(air.size() == 1 and air[0].kind == &"embers" and air[0].visible, "embers fly in the foundry")
	SettingsManager.set_value(&"performance_mode", true)
	await frames(3)
	check(not air[0].visible, "but not in performance mode")
	SettingsManager.set_value(&"performance_mode", false)
	level.queue_free()
	await frames(2)
