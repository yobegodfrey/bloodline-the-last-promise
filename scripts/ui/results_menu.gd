class_name ResultsMenu
extends MenuScreen
## Shown when a level is finished: stars, the goals behind them, and what was earned.

signal replay_requested
signal next_requested

var _stars: int = 0
var _star_row: Control = Control.new()
var _summary: Label
var _goals: Label
var _next: Button


func show_results(level: Dictionary, run: Dictionary, stars: int, parts: int) -> void:
	_stars = stars
	_star_row.queue_redraw()
	_summary.text = "%s\nTime %d:%02d   |   Damage %d   |   Defeats %d   |   Best combo %d\nParts earned for stars: %d" % [
		level.title, int(run.time) / 60, int(run.time) % 60, roundi(run.damage), int(run.defeats), int(run.best_combo), parts,
	]
	var lines: PackedStringArray = []
	var goals: Dictionary = Campaign.get_goals(level, run)
	for goal: String in goals:
		lines.append("%s  %s" % ["[x]" if goals[goal] else "[  ]", goal])
	var following: Dictionary = Campaign.get_following(level.id)
	_next.visible = not following.is_empty()
	if _next.visible:
		_next.text = "Next level: %s" % following.title
	_goals.text = "\n".join(lines)
	get_tree().paused = true
	open()


func _title() -> String:
	return "Level complete"


func _build() -> void:
	_star_row.custom_minimum_size.y = 170.0
	_star_row.draw.connect(_draw_stars)
	content.add_child(_star_row)
	_summary = add_label()
	_goals = add_label()
	_next = add_button("Next level", next_requested.emit)
	add_button("Return to menu", close)
	add_button("Play again", replay_requested.emit)


func _draw_stars() -> void:
	var ink: InkBatch = InkBatch.new()
	ink.begin(_star_row)
	for i: int in 3:
		var points: PackedVector2Array = []
		for k: int in 10:
			var centre: Vector2 = Vector2(_star_row.size.x * 0.5 + (i - 1) * 170.0, 90.0)
			points.append(centre + Vector2.from_angle(-PI * 0.5 + TAU * k / 10.0) * (72.0 if k % 2 == 0 else 31.0))
		InkArt.shape(ink, points, Color(1.0, 0.78, 0.25) if i < _stars else Color(0.25, 0.24, 0.32), 6.0)
	ink.flush()


func _cancel() -> void:
	close()
