class_name Darkness
extends ColorRect
## Lights out. Mabullet keeps a small circle of light. Enemies show glowing eyes, and their warnings stay visible.
## The eyes belong to the drawn head: EnemyVisual says where it is, HeadArt where the eyes are in it.

const SHADER: Shader = preload("res://assets/shaders/darkness.gdshader")
const DEEPEST: float = 0.94
const PLAYER_LIGHT: float = 330.0
const WARNING_LIGHT: float = 210.0
const MOST_LIGHTS: int = 6
const FADE_SPEED: float = 1.6
const EYES: Color = Color(1.0, 0.45, 0.3)
const BOSS_EYES: Color = Color(0.3, 1.0, 0.7)
## Green eyes light the face around them, up to this distance, so that they never hang in the air by themselves.
const FACE_LIGHT: float = 78.0

var player: Player
var director: EncounterDirector
var is_dark: bool = false

var _strength: float = 0.0
var _eyes: Control = Control.new()


func _ready() -> void:
	# After everybody has moved and been posed, so that the eyes are drawn for the same picture as the faces.
	process_priority = 100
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
	_eyes.queue_redraw()


## Runs when the picture is put together, with the camera and everybody where they are shown.
func _draw_eyes() -> void:
	var ink: InkBatch = InkBatch.new()
	ink.begin(_eyes)
	var lights: PackedVector3Array = []
	var faces: PackedVector3Array = []
	var at: Vector2 = player.get_global_transform_with_canvas().origin
	lights.append(Vector3(at.x, at.y - 110.0, PLAYER_LIGHT))
	# They light up as it gets dark, and not all at once on a face that is still lit.
	var glow: float = _strength / DEEPEST
	for enemy: Enemy in director.enemies:
		if enemy.is_attacking() and lights.size() < MOST_LIGHTS:
			at = enemy.get_global_transform_with_canvas().origin
			lights.append(Vector3(at.x, at.y - 110.0, WARNING_LIGHT))
		var visual: EnemyVisual = enemy.get_node(^"Visual")
		var openness: float = visual.get_openness()
		if openness <= 0.0:
			continue
		var face: Transform2D = visual.get_face()
		HeadArt.paint_glow(ink, face, visual.get_look(), Color(BOSS_EYES if enemy is Boss else EYES, glow), openness)
		if enemy is Boss and faces.size() < MOST_LIGHTS:
			faces.append(Vector3(face.origin.x, face.origin.y, FACE_LIGHT * enemy.data.size))
	ink.flush()
	material.set_shader_parameter(&"light_count", lights.size())
	material.set_shader_parameter(&"face_count", faces.size())
	lights.resize(MOST_LIGHTS)
	faces.resize(MOST_LIGHTS)
	material.set_shader_parameter(&"lights", lights)
	material.set_shader_parameter(&"faces", faces)
	material.set_shader_parameter(&"view", size)
	material.set_shader_parameter(&"strength", _strength)
