class_name Darkness
extends ColorRect
## Lights out. Mabullet keeps a small circle of light. Enemies show glowing eyes, and their warnings stay visible.

const SHADER: Shader = preload("res://assets/shaders/darkness.gdshader")
const DEEPEST: float = 0.94
const PLAYER_LIGHT: float = 330.0
const WARNING_LIGHT: float = 210.0
const MOST_LIGHTS: int = 6
const FADE_SPEED: float = 1.6

var player: Player
var director: EncounterDirector
var is_dark: bool = false

var _strength: float = 0.0
var _eyes: Control = Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = SHADER
	_eyes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eyes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eyes.draw.connect(_draw_eyes)
	add_child(_eyes)
	hide()


func _process(delta: float) -> void:
	_strength = move_toward(_strength, DEEPEST if is_dark else 0.0, delta * FADE_SPEED)
	visible = _strength > 0.0
	if not visible:
		return
	var lights: PackedVector3Array = []
	var at: Vector2 = player.get_global_transform_with_canvas().origin
	lights.append(Vector3(at.x, at.y - 110.0, PLAYER_LIGHT))
	for enemy: Enemy in director.enemies:
		if enemy.is_attacking() and lights.size() < MOST_LIGHTS:
			at = enemy.get_global_transform_with_canvas().origin
			lights.append(Vector3(at.x, at.y - 110.0, WARNING_LIGHT))
	material.set_shader_parameter(&"light_count", lights.size())
	lights.resize(MOST_LIGHTS)
	material.set_shader_parameter(&"lights", lights)
	material.set_shader_parameter(&"view", size)
	material.set_shader_parameter(&"strength", _strength)
	_eyes.queue_redraw()


func _draw_eyes() -> void:
	var ink: InkBatch = InkBatch.new()
	ink.begin(_eyes)
	for enemy: Enemy in director.enemies:
		var at: Vector2 = enemy.get_global_transform_with_canvas().origin + Vector2(enemy.facing * 8.0, -205.0 * enemy.data.size - enemy.height)
		var color: Color = Color(0.3, 1.0, 0.7) if enemy is Boss else Color(1.0, 0.45, 0.3)
		for x: float in [-8.0, 8.0]:
			ink.draw_circle(at + Vector2(x, 0), 12.0, Color(color, 0.25))
			ink.draw_circle(at + Vector2(x, 0), 5.0, color)
	ink.flush()
