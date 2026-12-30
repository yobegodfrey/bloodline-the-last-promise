class_name EncounterHud
extends Control
## Boss bar, title cards and arrows toward enemies outside the view.

const BAR_WIDTH: float = 600.0
const EDGE: float = 46.0

var ink: InkBatch = InkBatch.new()

@export var director: EncounterDirector

var _boss: Enemy
var _title: String = ""
var _subtitle: String = ""
var _title_left: float = 0.0
var _title_total: float = 1.0
## Who is being introduced, or empty.
var _portrait: StringName = &""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	director.enemy_spawned.connect(_on_enemy_spawned)


func show_title(title: String, subtitle: String = "", seconds: float = 2.0) -> void:
	_title = title
	_subtitle = subtitle
	_title_left = seconds
	_title_total = maxf(seconds, 0.1)
	_portrait = &""


func _process(delta: float) -> void:
	_title_left = maxf(_title_left - delta, 0.0)
	# Every other frame is enough for bars and text.
	if Engine.get_process_frames() % 2 == 1:
		queue_redraw()


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy.data.shows_boss_bar:
		_boss = enemy
	if enemy is Boss:
		enemy.introduced.connect(func(boss: Boss) -> void:
			show_title(boss.data.display_name, boss.data.subtitle, Boss.INTRO_TIME)
			_portrait = boss.data.id)
		enemy.phase_started.connect(func(_b: Boss, phase: BossPhase) -> void: show_title("", phase.line, Boss.PHASE_TIME))


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	if _title_left > 0.0:
		_draw_title(safe)
	if is_instance_valid(_boss):
		_draw_boss_bar(Vector2(safe.get_center().x - BAR_WIDTH * 0.5, safe.end.y - 54))
	_draw_arrows(safe)


## A banner sweeps in. Bosses bring their portrait.
func _draw_title(safe: Rect2) -> void:
	var age: float = _title_total - _title_left
	var slide: float = ease(clampf(age * 4.0, 0.0, 1.0), 0.25) * minf(_title_left * 5.0, 1.0)
	var centre: float = safe.get_center().x
	if _title.is_empty():
		_centred(Vector2(centre, 432), _subtitle, 40, Color(1, 1, 1, slide))
		return
	var half: float = size.x * 0.62 * slide
	InkArt.panel(ink, Rect2(centre - half, 340, half * 2.0, 176), Color(0.1, 0.08, 0.14, 0.9), 60.0, 0.0)
	for y: float in [346.0, 506.0]:
		ink.draw_line(Vector2(centre - half, y), Vector2(centre + half, y), Color(0.85, 0.2, 0.2), 6.0)
	var shift: float = 0.0
	if _portrait != &"":
		shift = 130.0
		var look: FigureLook = Cast.get_look(_portrait)
		var at: Vector2 = Vector2(centre - 430.0 - (1.0 - slide) * 500.0, 424.0)
		InkArt.panel(ink, Rect2(at.x - 118, at.y - 122, 236, 244), look.accent.lerp(look.top, 0.4), 24.0, 8.0)
		FigureArt.draw_head(ink, Transform2D(0.0, Vector2(82, 82), 0.0, at + Vector2(0, 14)), look, &"angry")
		ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	InkArt.text(ink, Vector2(centre + shift, 432), _title, 76 if _title.length() < 22 else 62, Color(1.0, 0.78, 0.28, slide), 14, 1300.0)
	InkArt.text(ink, Vector2(centre + shift, 486), _subtitle, 36, Color(1, 1, 1, slide), 8, 1300.0)


func _draw_boss_bar(at: Vector2) -> void:
	var share: float = _boss.health.current / _boss.health.maximum
	_centred(at + Vector2(BAR_WIDTH * 0.5, -10), _boss.data.display_name, 28, Color.WHITE)
	InkArt.panel(ink, Rect2(at - Vector2(4, 4), Vector2(BAR_WIDTH + 8, 32)), Color(0.12, 0.1, 0.16), 8.0, 5.0)
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH * share, 24)), Color(0.85, 0.18, 0.16))
	ink.draw_rect(Rect2(at + Vector2(0, 3), Vector2(BAR_WIDTH * share, 5)), Color(1, 1, 1, 0.3))
	if _boss.health.armour > 0.0:
		ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH * _boss.health.armour / _boss.health.maximum_armour, 7)), Color(0.75, 0.8, 0.9))
	if _boss is Boss:
		for phase: BossPhase in _boss.get_phases().slice(1):
			var x: float = at.x + BAR_WIDTH * phase.starts_at
			ink.draw_line(Vector2(x, at.y), Vector2(x, at.y + 24), Color.WHITE, 3.0)


func _draw_arrows(safe: Rect2) -> void:
	for enemy: Enemy in director.enemies:
		var at: Vector2 = enemy.get_global_transform_with_canvas().origin
		if at.x >= 0.0 and at.x <= size.x:
			continue
		var side: float = -1.0 if at.x < 0.0 else 1.0
		var tip: Vector2 = Vector2(safe.position.x + EDGE if side < 0.0 else safe.end.x - EDGE, 420.0)
		var back: float = -34.0 * side
		var color: Color = EnemyVisual.DANGER_COLOR if enemy.is_attacking() else Color(1, 1, 1, 0.7)
		ink.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(back, -24), tip + Vector2(back, 24)]), color)
		if enemy.state == Enemy.State.WINDUP and enemy.attack.move != null and enemy.attack.move.kind == EnemyMove.Kind.SHOT:
			# Somebody out of sight is aiming.
			var sight: Vector2 = tip + Vector2(back * 2.4, 0.0)
			for layer: Array in [[11.0, InkArt.INK], [5.0, EnemyVisual.DANGER_COLOR]]:
				ink.draw_arc(sight, lerpf(34.0, 18.0, enemy.attack.get_warning_progress()), 0.0, TAU, 22, layer[1], layer[0])
			ink.draw_circle(sight, 6.0, EnemyVisual.DANGER_COLOR)


func _centred(at: Vector2, text: String, font_size: int, color: Color) -> void:
	ink.draw_string_outline(ThemeDB.fallback_font, at - Vector2(600, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1200, font_size, 10, Color(0, 0, 0, color.a))
	ink.draw_string(ThemeDB.fallback_font, at - Vector2(600, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1200, font_size, color)
