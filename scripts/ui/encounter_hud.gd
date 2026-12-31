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
## Set while the page of a defeat is shown.
var _headline: String = ""
var _was_empty: bool = false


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
	_headline = ""
	if not VoiceBank.get_line(VoiceBank.get_headline_id(subtitle)).is_empty():
		AudioManager.say(VoiceBank.get_headline_id(subtitle), 0.1)


## He is down, or something went wrong. The page tears, and somebody calls him back.
func show_defeat(headline: String, line: String, seconds: float) -> void:
	show_title("", line, seconds)
	_headline = headline


func _process(delta: float) -> void:
	_title_left = maxf(_title_left - delta, 0.0)
	# Every other frame is enough for bars and text.
	if Engine.get_process_frames() % 2 == 1:
		var is_empty: bool = _title_left <= 0.0 and director.enemies.is_empty() and not is_instance_valid(_boss)
		if not is_empty or not _was_empty:
			queue_redraw()
		_was_empty = is_empty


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
	if _headline != "":
		_draw_defeat(safe, age)
		return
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


## Three panels: his face on the ground, the word, and Nia.
func _draw_defeat(safe: Rect2, age: float) -> void:
	var fade: float = clampf(age * 3.0, 0.0, 1.0)
	ink.draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.02, 0.05, 0.62 * fade))
	var centre: Vector2 = Vector2(safe.get_center().x, size.y * 0.5 - 20.0)
	var wide: float = minf(safe.size.x * 0.3, 620.0)
	for i: int in 2:
		var share: float = ease(clampf((age - 0.08 - i * 0.5) / 0.2, 0.0, 1.0), 0.25)
		if share <= 0.0:
			continue
		var way: float = -1.0 if i == 0 else 1.0
		var box: Rect2 = Rect2(-wide * 0.5, -230, wide, 460)
		var place: Transform2D = Transform2D(Vector2(1, 0.02 * way), Vector2(-0.12, 1), centre + Vector2(way * (wide * 0.5 + 24.0 + (1.0 - share) * size.x * 0.5), way * 26.0))
		ink.draw_set_transform_matrix(place)
		for layer: Array in [[20.0, InkArt.INK], [13.0, ComicButton.PAPER], [5.0, InkArt.INK]]:
			ink.draw_rect(box.grow(layer[0]), layer[1])
		var top: Color = Color(0.3, 0.05, 0.1) if i == 0 else Color(0.98, 0.7, 0.28)
		var foot: Color = Color(0.1, 0.04, 0.1) if i == 0 else Color(0.92, 0.42, 0.3)
		ink.draw_polygon(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), PackedColorArray([top, top, foot, foot]))
		var mark: int = ink.get_mark()
		CardArt._rays(ink, Vector2.ZERO, 700.0, Color(1, 1, 1, 0.08), 0.2)
		var tilt: Transform2D = place * Transform2D(-1.15 if i == 0 else 0.0, Vector2(0, 60 if i == 0 else 10))
		ComicArt._bust(ink, tilt, &"mabullet" if i == 0 else &"nia", Vector2.ZERO, Vector2(128.0 * -way, 128.0), Blinker.get_shut(&"worried") if i == 0 and age < 1.3 else &"worried")
		ink.clip_since(mark, place, box)
	var slam: float = clampf((age - 0.28) / 0.14, 0.0, 1.0)
	if slam > 0.0:
		var large: float = 1.0 + (1.0 - slam) * 1.6
		var tall: float = InkLetters.fit(_headline, 170.0, safe.size.x - 200.0)
		InkLetters.draw_centred(ink, _headline, Vector2.ZERO, tall, ComicButton.PAPER, 15.0, Vector2(14, 16), ComicButton.RED, Transform2D(-0.05, Vector2(large, large), 0.0, centre + Vector2(0, -270)))
	if age > 0.75:
		var font: Font = ComicButton.get_bold()
		var width: float = font.get_string_size(_subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 90.0
		InkArt.panel(ink, Rect2(centre.x - width * 0.5, centre.y + 250.0, width, 82.0), Color(1.0, 0.86, 0.45), 12.0, 7.0)
		ink.draw_string(font, Vector2(centre.x - width * 0.5, centre.y + 306.0), _subtitle, HORIZONTAL_ALIGNMENT_CENTER, width, 40, InkArt.INK)
