class_name LevelHud
extends Control
## Objective, control hints, checkpoint notice, the way forward and the chase meter.

const OBJECTIVE_TIME: float = 5.0

var ink: InkBatch = InkBatch.new()

## What touch players do instead of pressing a button.
const TOUCH_WORDS: Dictionary = {&"sprint": "the stick at its edge", &"aim": "dragging it"}
## The same for those who move with arrows, which always run.
const ARROW_WORDS: Dictionary = {&"sprint": "either arrow", &"aim": "dragging it"}

var objective: String = ""
var chase: Chase
## Shows an arrow toward the next place: -1 left, 1 right, 0 none.
var direction: int = 0
## Seconds left to survive. 0 shows nothing.
var timer: float = 0.0

var _hint: String = ""
var _hint_left: float = 0.0
var _objective_left: float = 0.0
var _notice: String = ""
var _notice_left: float = 0.0
var _time: float = 0.0
var _objective_age: float = 9.0
var _hint_age: float = 9.0
var _notice_age: float = 9.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_objective(text: String) -> void:
	objective = text
	show_objective()


func show_objective() -> void:
	if _objective_left <= 0.0:
		_objective_age = 0.0
	_objective_left = OBJECTIVE_TIME


## {action} in the text becomes the button for the device in use, even if the device changes.
func show_hint(text: String, seconds: float = 8.0) -> void:
	if text != _hint or _hint_left <= 0.0:
		_hint_age = 0.0
	_hint = text
	_hint_left = seconds


func clear_hint() -> void:
	_hint_left = 0.0


func show_notice(text: String) -> void:
	_notice = text
	_notice_left = 2.4
	_notice_age = 0.0


static func expand(text: String) -> String:
	var words: Dictionary = ARROW_WORDS if SettingsManager.get_value(&"touch_arrows") else TOUCH_WORDS
	if InputManager.device_kind == InputManager.DeviceKind.TOUCH and words == TOUCH_WORDS:
		text = text.replace("{move_left} {move_right}", "the stick")
	for action: StringName in InputMap.get_actions():
		var token: String = "{%s}" % action
		if token in text:
			var prompt: String = InputPrompts.for_action(action)
			if prompt.is_empty():
				if words.has(action):
					text = text.replace(token, words[action])
					continue
				prompt = TouchLayout.get_label(action)
			text = text.replace(token, "[%s]" % prompt)
	return text


func _process(delta: float) -> void:
	_time += delta
	_objective_age += delta
	_hint_age += delta
	_notice_age += delta
	_hint_left = maxf(_hint_left - delta, 0.0)
	_objective_left = maxf(_objective_left - delta, 0.0)
	_notice_left = maxf(_notice_left - delta, 0.0)
	# Every other frame is enough for bars and text.
	if Engine.get_process_frames() % 2 == 1:
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"objectives"):
		show_objective()


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	var centre: float = safe.get_center().x
	if _objective_left > 0.0 and not objective.is_empty():
		_caption(Vector2(centre, safe.position.y + 170.0), objective, 30, DialoguePlayer.CAPTION, minf(_objective_left * 2.0, 1.0), _objective_age)
	if chase != null and chase.is_running:
		_draw_chase(Vector2(centre - 260.0, safe.position.y + 92.0))
	if timer > 0.0:
		InkArt.text(ink, Vector2(centre, safe.position.y + 110.0), "SURVIVE  %d:%02d" % [int(timer) / 60, int(timer) % 60], 44, Color(1.0, 0.85, 0.4), 12)
	if _hint_left > 0.0:
		_caption(Vector2(centre, safe.position.y + 250.0), expand(_hint), 32, DialoguePlayer.BALLOON, minf(_hint_left * 2.0, 1.0), _hint_age)
	if _notice_left > 0.0:
		_caption(Vector2(centre, safe.end.y - 74.0), _notice, 32, Color(0.62, 0.94, 0.7), minf(_notice_left * 2.0, 1.0), _notice_age)
	if direction != 0 and fmod(_time, 0.9) < 0.65:
		var at: Vector2 = Vector2(centre + direction * safe.size.x * 0.32, 420.0)
		InkArt.text(ink, at + Vector2(-direction * 50.0, 16), "GO", 46, Color.WHITE, 12, 200.0)
		InkArt.shape(ink, PackedVector2Array([at + Vector2(0, -34), at + Vector2(direction * 52.0, 0), at + Vector2(0, 34)]), Color(1.0, 0.75, 0.25), 6.0)


func _draw_chase(at: Vector2) -> void:
	var share: float = chase.get_closeness()
	InkArt.text(ink, at + Vector2(260, -12), "KEEP THE VAN IN SIGHT", 26, Color.WHITE, 8)
	ink.draw_rect(Rect2(at - Vector2(4, 4), Vector2(528, 28)), InkArt.INK)
	ink.draw_rect(Rect2(at, Vector2(520 * share, 20)), Color(0.95, 0.3, 0.2).lerp(Color(0.4, 0.9, 0.55), share))


## `age` is the time since it appeared: it comes down a little too large and settles.
func _caption(at: Vector2, text: String, font_size: int, color: Color, alpha: float, age: float = 9.0) -> void:
	font_size = int(font_size * SettingsManager.get_value(&"subtitle_scale"))
	var width: float = PromptArt.get_width(text, font_size) + 60.0
	var limit: float = get_viewport_rect().size.x - 60.0
	if width > limit:
		font_size = int(font_size * limit / width)
		width = limit
	var box: Rect2 = Rect2(at.x - width * 0.5, at.y - font_size - 10.0, width, font_size + 32.0)
	var slap: float = 0.0 if SettingsManager.get_value(&"reduced_effects") else maxf(1.0 - age * 6.0, 0.0)
	var middle: Vector2 = box.get_center()
	ink.draw_set_transform_matrix(Transform2D(-0.05 * slap, Vector2.ONE * (1.0 + 0.35 * slap), 0.0, middle) * Transform2D(0.0, -middle))
	InkArt.panel(ink, box, Color(color, alpha), 9.0)
	# Printing dots in the corner, as everywhere on these pages.
	for i: int in 12:
		ink.draw_circle(Vector2(box.end.x - 16 - (i % 6) * 13, box.end.y - 9 - int(i / 6.0) * 12), 4.4 - (i % 6) * 0.6, Color(InkArt.INK, 0.13 * alpha))
	PromptArt.draw(ink, Vector2(box.get_center().x - PromptArt.get_width(text, font_size) * 0.5, at.y + 2.0), text, font_size, Color(InkArt.INK, alpha))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
