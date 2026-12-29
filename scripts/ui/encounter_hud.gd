class_name EncounterHud
extends Control
## Boss bar, title cards and arrows toward enemies outside the view. Drawn placeholder.

const BAR_WIDTH: float = 600.0
const EDGE: float = 46.0

var ink: InkBatch = InkBatch.new()

@export var director: EncounterDirector

var _boss: Enemy
var _title: String = ""
var _subtitle: String = ""
var _title_left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	director.enemy_spawned.connect(_on_enemy_spawned)


func show_title(title: String, subtitle: String = "", seconds: float = 2.0) -> void:
	_title = title
	_subtitle = subtitle
	_title_left = seconds


func _process(delta: float) -> void:
	_title_left = maxf(_title_left - delta, 0.0)
	queue_redraw()


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy.data.shows_boss_bar:
		_boss = enemy
	if enemy is Boss:
		enemy.introduced.connect(func(boss: Boss) -> void:
			show_title(boss.data.display_name, boss.data.subtitle, Boss.INTRO_TIME))
		enemy.phase_started.connect(func(_b: Boss, phase: BossPhase) -> void: show_title("", phase.line, Boss.PHASE_TIME))


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	if _title_left > 0.0:
		var alpha: float = minf(_title_left * 3.0, 1.0)
		_centred(Vector2(safe.get_center().x, 372), _title, 72, Color(1.0, 0.75, 0.25, alpha))
		_centred(Vector2(safe.get_center().x, 432), _subtitle, 36, Color(1, 1, 1, alpha))
	if is_instance_valid(_boss):
		_draw_boss_bar(Vector2(safe.get_center().x - BAR_WIDTH * 0.5, safe.end.y - 54))
	_draw_arrows(safe)


func _draw_boss_bar(at: Vector2) -> void:
	var share: float = _boss.health.current / _boss.health.maximum
	_centred(at + Vector2(BAR_WIDTH * 0.5, -10), _boss.data.display_name, 28, Color.WHITE)
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH, 24)), Color(0, 0, 0, 0.7))
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH * share, 24)), Color(0.8, 0.15, 0.15))
	if _boss.health.armour > 0.0:
		ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH * _boss.health.armour / _boss.health.maximum_armour, 7)), Color(0.75, 0.8, 0.9))
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH, 24)), Color(1, 1, 1, 0.6), false, 2.0)
	if _boss is Boss:
		for phase: BossPhase in _boss.data.phases.slice(1):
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


func _centred(at: Vector2, text: String, font_size: int, color: Color) -> void:
	ink.draw_string_outline(ThemeDB.fallback_font, at - Vector2(600, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1200, font_size, 10, Color(0, 0, 0, color.a))
	ink.draw_string(ThemeDB.fallback_font, at - Vector2(600, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 1200, font_size, color)
