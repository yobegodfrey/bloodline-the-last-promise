extends SceneTree
## Packs the WAV files made by "node tools/voice/build.js finish" into assets/voice/<speaker>/. Recordings that are no longer
## in the list are removed. Run from the project folder:
## Godot --headless --path . --script res://tools/pack_voice.gd -- <folder with the WAV files>

const FOLDER: String = "res://assets/voice/"


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice/voices.json"))
	var wanted: Dictionary = {}
	for line: Dictionary in list.story.values():
		wanted[line.file] = true
	for kinds: Dictionary in list.fight.values():
		for takes: Array in kinds.values():
			for take: Array in takes:
				wanted[take[0]] = true
	var size: int = 0
	for file: String in wanted:
		var stream: AudioStreamWAV = AudioStreamWAV.load_from_file(folder.path_join(file.replace("/", ".") + ".wav"), {"compress/mode": 2})
		if stream == null:
			push_error("Cannot read %s" % file)
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER + file.get_base_dir()))
		var error: Error = ResourceSaver.save(stream, "%s%s.res" % [FOLDER, file], ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("%s: %s" % [file, error_string(error)])
		size += FileAccess.get_file_as_bytes("%s%s.res" % [FOLDER, file]).size()
	var removed: int = 0
	for speaker: String in DirAccess.get_directories_at(FOLDER):
		for file: String in DirAccess.get_files_at(FOLDER + speaker):
			if file.ends_with(".res") and not wanted.has(speaker + "/" + file.trim_suffix(".res")):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER + speaker + "/" + file))
				removed += 1
	print("Packed %d recordings, %.1f MB, removed %d" % [wanted.size(), size / 1048576.0, removed])
	quit()
