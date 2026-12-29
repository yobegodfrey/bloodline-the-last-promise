class_name CombatHud
extends Control
## Health, Ghost Fury, weapons, ammunition and combo. Drawn placeholder; the data wiring is final.

const BAR_WIDTH: float = 460.0
const READY_COLOR: Color = Color(0.45, 0.9, 1.0)

var ink: InkBatch = InkBatch.new()

@export var player: Player

var _time: float = 0.0
var _denied: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.combat.fury.denied.connect(func() -> void: _denied = 1.0)


func _process(delta: float) -> void:
	_time += delta
	_denied = maxf(_denied - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	_draw_lock(player.combat.targeting.locked)
	var hud_scale: float = SettingsManager.get_value(&"hud_scale")
	ink.draw_set_transform(SafeArea.get_rect(get_viewport()).position + Vector2(48, 40), 0.0, Vector2.ONE * hud_scale)
	_draw_status(player.combat, Vector2.ZERO)
	ink.draw_set_transform(Vector2.ZERO)


func _draw_status(combat: PlayerCombat, origin: Vector2) -> void:
	var health: float = combat.health.current / combat.health.maximum
	_draw_bar(origin, 34.0, health, Color(0.85, 0.2, 0.2) if health > 0.3 else Color(1.0, 0.45, 0.1))
	_text(origin + Vector2(12, 27), "%d" % ceili(combat.health.current), 26)
	if not combat.is_armed:
		return
	_draw_fury(origin + Vector2(0, 46), combat.fury.gauge / GhostFury.MAXIMUM)
	var tint: Color = Color.WHITE if combat.can_switch() else Color(1, 1, 1, 0.4)
	var loadout: WeaponLoadout = combat.loadout
	_text(origin + Vector2(0, 122), loadout.melee.display_name, 30, tint)
	_text(origin + Vector2(170, 122), loadout.ranged.display_name, 30, tint)
	var magazine: int = loadout.get_magazine()
	var low: bool = magazine <= ceili(loadout.ranged.magazine * 0.25)
	_text(
		origin + Vector2(390, 122), "%d / %d" % [magazine, loadout.get_reserve()], 30,
		Color(1.0, 0.5, 0.3) if low else Color.WHITE
	)
	if combat.combo.count >= 2:
		_text(origin + Vector2(0, 190), "%d HITS" % combat.combo.count, 48, Color(1.0, 0.75, 0.25))
	if combat.has_counter():
		_text(origin + Vector2(230, 190), "COUNTER!", 40, READY_COLOR)


func _draw_fury(at: Vector2, share: float) -> void:
	var color: Color = Color(0.3, 0.5, 0.75)
	if share >= 1.0:
		color = READY_COLOR.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 9.0))
	elif share >= 0.5:
		color = Color(0.35, 0.65, 0.95).lerp(READY_COLOR, 0.5 + 0.5 * sin(_time * 4.0))
	_draw_bar(at, 22.0, share, color)
	if share >= 1.0:
		ink.draw_rect(Rect2(at - Vector2(5, 5), Vector2(BAR_WIDTH + 10, 32)), color, false, 4.0)
		_text(at + Vector2(BAR_WIDTH + 22, 20), "GHOST FURY READY", 26, READY_COLOR)
	else:
		_text(at + Vector2(BAR_WIDTH + 22, 20), "%d%%" % int(share * 100.0), 24, Color.WHITE.lerp(Color.RED, _denied))


func _draw_bar(at: Vector2, height: float, share: float, color: Color) -> void:
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH, height)), Color(0, 0, 0, 0.6))
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH * share, height)), color)
	ink.draw_rect(Rect2(at, Vector2(BAR_WIDTH, height)), Color(1, 1, 1, 0.5), false, 2.0)


func _draw_lock(target: Hurtbox) -> void:
	if not is_instance_valid(target):
		return
	var at: Vector2 = target.get_global_transform_with_canvas().origin + Vector2(0, -target.body_height * 0.6)
	ink.draw_arc(at, 62.0, 0.0, TAU, 32, Color(1.0, 0.3, 0.2), 5.0)


func _text(at: Vector2, text: String, font_size: int, color: Color = Color.WHITE) -> void:
	ink.draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 9, Color(InkArt.INK, color.a))
	ink.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
