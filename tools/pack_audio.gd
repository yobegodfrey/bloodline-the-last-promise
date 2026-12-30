extends SceneTree
## Packs the WAV files made by tools/audio/build.js for the game. Run from the project folder:
## Godot --headless --path . --script res://tools/pack_audio.gd -- <folder with the WAV files>

const FOLDERS: Dictionary = {"effect": "res://assets/sound_effects/%s.res", "bed": "res://assets/sound_effects/%s.res", "music": "res://assets/music/%s.res"}
## Music that is heard once.
const ONCE: Array[String] = ["victory_calm"]


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var count: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".wav"):
			continue
		var kind: String = file.get_slice(".", 0)
		var id: String = file.get_slice(".", 1)
		var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(folder.path_join(file), {"compress/mode": 2})
		if stream == null:
			push_error("Cannot read %s" % file)
			continue
		if kind != "effect" and not id in ONCE:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		var error: Error = ResourceSaver.save(stream, FOLDERS[kind] % id, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("%s: %s" % [id, error_string(error)])
		count += 1
	print("Packed %d sounds" % count)
	quit()
