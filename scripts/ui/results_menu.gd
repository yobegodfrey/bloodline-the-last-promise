class_name ResultsMenu
extends MenuScreen
## Shown when a level is finished.

signal replay_requested

var _summary: Label = Label.new()
var _stars: int = 0


func show_results(stars: int, run: Dictionary) -> void:
	_stars = stars
	_summary.text = "%s\n\nTime  %d:%02d      Damage taken  %d      Defeats  %d      Best combo  %d" % [
		"Rating: %d of 3 stars" % stars, int(run.time) / 60, int(run.time) % 60, roundi(run.damage), run.defeats, run.best_combo,
	]
	get_tree().paused = true
	open()


func _title() -> String:
	return "Level 1: The Last Night"


func _build() -> void:
	var space: Control = Control.new()
	space.custom_minimum_size.y = 170.0
	space.draw.connect(func() -> void:
		for i: int in 3:
			var points: PackedVector2Array = []
			for k: int in 10:
				points.append(Vector2(space.size.x * 0.5 + (i - 1) * 170.0, 90.0) + Vector2.from_angle(-PI * 0.5 + TAU * k / 10.0) * (72.0 if k % 2 == 0 else 31.0))
			InkArt.shape(space, points, Color(1.0, 0.78, 0.25) if i < _stars else Color(0.25, 0.24, 0.32), 6.0))
	content.add_child(space)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_summary)
	add_button("Return to menu", close)
	add_button("Play again", replay_requested.emit)


func _cancel() -> void:
	close()
