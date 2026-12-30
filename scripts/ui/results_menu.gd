class_name ResultsMenu
extends MenuScreen
## Shown when a level is finished: stars, the goals behind them, and what was earned.

signal replay_requested
signal next_requested

const STAR_DELAY: float = 0.45
const STAR_STEP: float = 0.28

var _stars: int = 0
var _star_row: Control = Control.new()
var _summary: ComicCaption
var _goals: ComicChecklist = ComicChecklist.new()
var _age: float = 9.0
var _heard: int = 0
var _next: Button


func show_results(level: Dictionary, run: Dictionary, stars: int, parts: int) -> void:
	_stars = stars
	_star_row.queue_redraw()
	_summary.text = "%s\nTime %d:%02d   |   Damage %d   |   Defeats %d   |   Best combo %d\nParts earned for stars: %d   |   Strongboxes: %d of %d" % [
		level.title, int(run.time) / 60, int(run.time) % 60, roundi(run.damage), int(run.defeats), int(run.best_combo), parts, int(run.tally.get("boxes", 0)), Campaign.get_boxes(level.id).size(),
	]
	_goals.show_items(Campaign.get_goals(level, run), 1.35)
	var following: Dictionary = Campaign.get_following(level.id)
	_next.visible = not following.is_empty()
	if _next.visible:
		_next.text = "Next level%s%s" % [ComicButton.SPLIT, following.title]
	get_tree().paused = true
	open()
	_age = 0.0
	_heard = 0
	set_process(true)


func _title() -> String:
	return "Level complete"


func _get_scene() -> Dictionary:
	return {
		"actor": &"mabullet", "bust": false, "size": 3.8, "at": Vector2(0.45, 0.98), "weapon": &"katana", "mood": &"determined", "bubble": "One step closer,\nNia.", "voice": &"voice_mabullet", "acts": [&"touch_wrist", &"roll_neck"],
		"top": Color(0.98, 0.72, 0.24), "bottom": Color(0.86, 0.26, 0.2), "ray": Color(1.0, 0.95, 0.6, 0.4), "dots": Color(0.5, 0.06, 0.1, 0.35), "skyline": ["#7a2430", 0.55, "#ffe0a0"], "edge": ComicButton.GOLD,
		"pose": {"arm_f": 0.5, "elbow_f": 0.3, "weapon": -0.55, "leg_f": 0.4, "leg_b": -0.4, "arm_b": 2.75, "elbow_b": 0.35, "head": -0.14},
	}


func _turns_page() -> bool:
	return false


## The stars are hammered on one after another, then the goals are ticked off.
func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if SettingsManager.get_value(&"reduced_effects"):
		_age = maxf(_age, 9.0)
	_star_row.queue_redraw()
	while _heard < _stars and _age > STAR_DELAY + _heard * STAR_STEP:
		_heard += 1
		AudioManager.play(&"star_hit", -2.0 + _heard, 0.0)
	if _age > 3.0:
		set_process(false)


func _build() -> void:
	_star_row.custom_minimum_size.y = 176.0
	_star_row.draw.connect(_draw_stars)
	content.add_child(_star_row)
	_summary = add_caption()
	content.add_child(_goals)
	_next = add_button("Next level", next_requested.emit)
	add_button("Return to menu", close)
	add_button("Play again", replay_requested.emit)


func _cancel() -> void:
	close()


func _draw_stars() -> void:
	var ink: InkBatch = InkBatch.new()
	ink.begin(_star_row)
	for i: int in 3:
		var centre: Vector2 = Vector2(_star_row.size.x * 0.5 + (i - 1) * 190.0, 92.0 - 8.0 * float(i == 1))
		_draw_star(ink, Transform2D(0.0, Vector2(74, 74), 0.0, centre), Color(0.24, 0.21, 0.32))
		if i >= _stars:
			continue
		var share: float = clampf((_age - STAR_DELAY - i * STAR_STEP + 0.12) / 0.12, 0.0, 1.0)
		if share <= 0.0:
			continue
		var since: float = _age - STAR_DELAY - i * STAR_STEP
		if since > 0.0 and since < 0.35:
			for k: int in 12:
				var way: Vector2 = Vector2.from_angle(TAU * k / 12.0 + 0.1)
				ink.draw_line(centre + way * (84.0 + since * 120.0), centre + way * (104.0 + since * 210.0), Color(1.0, 0.9, 0.5, 1.0 - since / 0.35), 7.0)
		var large: float = 80.0 * (1.0 + (1.0 - share) * 1.6)
		_draw_star(ink, Transform2D((1.0 - share) * 0.7 + (i - 1) * 0.1, Vector2(large, large), 0.0, centre), ComicButton.GOLD)
	ink.flush()


static func _draw_star(ink: InkBatch, place: Transform2D, color: Color) -> void:
	for layer: Array in [[1.2, InkArt.INK], [1.0, color], [0.62, color.lightened(0.35)]]:
		var points: PackedVector2Array = []
		for k: int in 10:
			points.append(Vector2.from_angle(-PI * 0.5 + TAU * k / 10.0) * (1.0 if k % 2 == 0 else 0.5) * layer[0])
		ink.draw_set_transform_matrix(place)
		ink.draw_colored_polygon(points, layer[1])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

