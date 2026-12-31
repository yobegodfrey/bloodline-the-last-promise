extends SceneTree
## Headless test runner. Exits with code 1 if any check fails.
## All suites: Godot --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd
## One suite:  add "-- combat" (or any name in SUITES). Suites are independent and can run in parallel.

const SUITES: Array[String] = [
	"input", "player", "ui", "combat", "weapons", "enemies", "boss", "groups", "brawl", "arsenal", "tactics", "overhaul", "controls", "figures", "places", "touch", "menus", "grips", "gore",
	"stages", "story", "progress", "campaign", "art", "audio", "voice", "performance", "displays", "chain", "chain_easy", "chain_hard", "fuzz",
]
## One playthrough for every level on every difficulty is added to these: level_01_easy to level_12_hard.
const LEVELS: int = 12
const DIFFICULTIES: Array[String] = ["easy", "medium", "hard"]
const INPUTS: Array[String] = ["pad", "touch", "arrows", "mouse"]

var _errors: ErrorCounter = ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(_errors)
	# Autoloads join the tree after this starts, and the suites need them to compile.
	await process_frame
	var chosen: PackedStringArray = OS.get_cmdline_user_args()
	var names: Array[String] = SUITES.duplicate()
	for level: int in LEVELS:
		for difficulty: String in DIFFICULTIES:
			names.append("level_%02d_%s" % [level + 1, difficulty])
		for input: String in INPUTS:
			names.append("level_%02d_medium_%s" % [level + 1, input])
	if not chosen.is_empty():
		names.assign(Array(chosen))
	var failures: int = 0
	for suite_name: String in names:
		var script: GDScript = load("res://tests/suite_%s.gd" % ("level" if suite_name.begins_with("level_") else ("part" if suite_name.begins_with("part_") else "trace" if suite_name.begins_with("trace_") else "chain" if suite_name.begins_with("chain") else suite_name)))
		if script == null or not script.can_instantiate():
			printerr("FAIL: suite '%s' does not load" % suite_name)
			failures += 1
			continue
		var suite: Node = script.new()
		root.add_child(suite)
		await suite.run_isolated(suite_name)
		if _errors.count > 0:
			printerr("FAIL: %d script errors during '%s'" % [_errors.count, suite_name])
			suite.failures += 1
			_errors.count = 0
		print("%s: %d checks, %d failed" % [suite_name, suite.checks, suite.failures])
		failures += suite.failures
		if suite.checks == 0:
			printerr("FAIL: suite '%s' ran no checks" % suite_name)
			failures += 1
		suite.queue_free()
		await process_frame
	quit(1 if failures > 0 else 0)

## Counts script errors, which Godot otherwise only prints.
class ErrorCounter extends Logger:
	var count: int = 0

	func _log_error(
		_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor: bool, error_type: int, _traces: Array[ScriptBacktrace]
	) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			count += 1

