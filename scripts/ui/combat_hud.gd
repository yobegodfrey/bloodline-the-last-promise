class_name CombatHud
extends Control
## Health, Ghost Fury, weapons, ammunition and combo.

const BAR_WIDTH: float = 460.0
## Below this share the heart beats.
const LOW_HEALTH: float = 0.3
const READY_COLOR: Color = Color(0.45, 0.9, 1.0)

var ink: InkBatch = InkBatch.new()

@export var player: Player

var _time: float = 0.0
var _denied: float = 0.0
## Follows the health bar down slowly.
var _shown_health: float = 1.0
var _combo: ComboDisplay
var _place: Transform2D = Transform2D.IDENTITY
## Everything that was shown the last time, as one number. 0 after something that moves.
var _drawn: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combo = ComboDisplay.new(player.combat.combo)
	player.combat.fury.denied.connect(func() -> void: _denied = 1.0)


func _process(delta: float) -> void:
	_time += delta
	_denied = maxf(_denied - delta * 3.0, 0.0)
	_combo.update(delta)
	_shown_health = move_toward(_shown_health, player.combat.health.current / player.combat.health.maximum, delta * 0.35)
	# Every other frame is enough for bars and text.
	if Engine.get_process_frames() % 2 == 0 and _has_news():
		queue_redraw()


## False while everything on it is as it was drawn last, which is most of the time between fights.
func _has_news() -> bool:
	var combat: PlayerCombat = player.combat
	var share: float = combat.health.current / combat.health.maximum
	var fury: float = combat.fury.gauge / GhostFury.MAXIMUM
	if share <= LOW_HEALTH or _shown_health > share or fury >= 0.5 or _denied > 0.0 or combat.combo.count > 0 or _combo.is_ending() or is_instance_valid(combat.targeting.locked):
		# Something beats, runs down or moves.
		_drawn = 0
		return true
	var now: int = hash([
		combat.health.current, combat.health.maximum, fury, combat.is_armed, combat.can_switch(), combat.has_counter(), combat.loadout.melee.id, combat.loadout.ranged.id, combat.loadout.get_magazine(),
		combat.loadout.get_reserve(), SettingsManager.get_value(&"hud_scale"), SafeArea.get_rect(get_viewport()),
	])
	if now == _drawn:
		return false
	_drawn = now
	return true


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	_draw_lock(player.combat.targeting.locked)
	var hud_scale: float = SettingsManager.get_value(&"hud_scale")
	_place = Transform2D(0.0, Vector2.ONE * hud_scale, 0.0, SafeArea.get_rect(get_viewport()).position + Vector2(48, 40))
	ink.draw_set_transform_matrix(_place)
	_draw_status(player.combat, Vector2.ZERO)
	ink.draw_set_transform(Vector2.ZERO)


func _draw_status(combat: PlayerCombat, origin: Vector2) -> void:
	var health: float = combat.health.current / combat.health.maximum
	var is_low: bool = health <= LOW_HEALTH
	_shown_health = maxf(_shown_health, health)
	var beat: float = 1.0 + (0.16 * maxf(sin(_time * 9.0), 0.0) if is_low else 0.0)
	_draw_bar(origin + Vector2(34, 0), 34.0, health, Color(1.0, 0.45, 0.1) if is_low else Color(0.85, 0.2, 0.2), _shown_health)
	_icon(&"heart", origin + Vector2(16, 17), 25.0 * beat, Color(0.95, 0.3, 0.28))
	_text(origin + Vector2(62, 27), "%d" % ceili(combat.health.current), 26)
	if not combat.is_armed:
		return
	_draw_fury(origin + Vector2(34, 48), combat.fury.gauge / GhostFury.MAXIMUM)
	var tint: Color = Color.WHITE if combat.can_switch() else Color(1, 1, 1, 0.45)
	var loadout: WeaponLoadout = combat.loadout
	_draw_weapon(origin + Vector2(0, 86), loadout.melee.id, loadout.melee.display_name, tint)
	_draw_weapon(origin + Vector2(178, 86), loadout.ranged.id, loadout.ranged.display_name, tint)
	var magazine: int = loadout.get_magazine()
	var low: bool = magazine <= ceili(loadout.ranged.magazine * 0.25)
	_text(origin + Vector2(364, 132), "%d" % magazine, 44, Color(1.0, 0.5, 0.3) if low else Color.WHITE)
	_text(origin + Vector2(424, 132), "/ %d" % loadout.get_reserve(), 26, Color(0.85, 0.85, 0.9))
	_combo.paint(ink, _place * Transform2D(0.0, origin + Vector2(0, 176)))
	ink.draw_set_transform_matrix(_place)
	if combat.has_counter():
		_title(origin + Vector2(330, 236), "COUNTER!", 44, READY_COLOR)


func _draw_weapon(at: Vector2, id: StringName, title: String, tint: Color) -> void:
	var box: Rect2 = Rect2(at, Vector2(162, 62))
	InkArt.panel(ink, box, Color(0.14, 0.12, 0.19, 0.82 * tint.a), 7.0, 3.5)
	WeaponArt.draw(ink, _place * WeaponArt.fit(id, Rect2(box.position + Vector2(8, 5), Vector2(146, 34)), -0.12), id)
	ink.draw_set_transform_matrix(_place)
	_text(at + Vector2(6, 58), title, 19, tint)


func _draw_fury(at: Vector2, share: float) -> void:
	var color: Color = Color(0.3, 0.5, 0.75)
	if share >= 1.0:
		color = READY_COLOR.lerp(Color.WHITE, 0.5 + 0.5 * sin(_time * 9.0))
	elif share >= 0.5:
		color = Color(0.35, 0.65, 0.95).lerp(READY_COLOR, 0.5 + 0.5 * sin(_time * 4.0))
	if share >= 0.5:
		InkArt.glow(ink, at + Vector2(-18, 11), 34.0 + 18.0 * share, Color(READY_COLOR, share * 0.6))
	_draw_bar(at, 22.0, share, color, share)
	_icon(&"ghost_fury", at + Vector2(-18, 9), 20.0, color)
	if share >= 1.0:
		_title(at + Vector2(BAR_WIDTH + 26, 22), "GHOST FURY READY", 30, READY_COLOR)
	else:
		_text(at + Vector2(BAR_WIDTH + 22, 20), "%d%%" % int(share * 100.0), 24, Color.WHITE.lerp(Color.RED, _denied))


## `trail` is where the bar stood a moment ago, so a loss can be seen.
func _draw_bar(at: Vector2, height: float, share: float, color: Color, trail: float) -> void:
	InkArt.panel(ink, Rect2(at, Vector2(BAR_WIDTH, height)), Color(0.12, 0.1, 0.16, 0.85), 6.0, 5.0)
	for part: Array in [[trail, Color(1.0, 0.9, 0.7)], [share, color]]:
		if part[0] > 0.005:
			var end: float = BAR_WIDTH * part[0]
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(5, 3), at + Vector2(end + 4, 3), at + Vector2(end - 4, height - 3), at + Vector2(-3, height - 3)]), part[1])
	if share > 0.02:
		ink.draw_line(at + Vector2(9, 8), at + Vector2(BAR_WIDTH * share - 3, 8), Color(1, 1, 1, 0.35), 5.0)


func _icon(id: StringName, at: Vector2, size: float, color: Color) -> void:
	ink.draw_set_transform_matrix(_place)
	# The outline is the same symbol, a little larger.
	IconArt.draw(ink, _place * at, size * 1.22 * _place.get_scale().x, id, InkArt.INK)
	IconArt.draw(ink, _place * at, size * _place.get_scale().x, id, color)
	ink.draw_set_transform_matrix(_place)


func _title(at: Vector2, text: String, font_size: int, color: Color) -> void:
	ink.draw_string_outline(InkArt.get_title_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 14, InkArt.INK)
	ink.draw_string(InkArt.get_title_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_lock(target: Hurtbox) -> void:
	if not is_instance_valid(target):
		return
	var at: Vector2 = target.get_global_transform_with_canvas().origin + Vector2(0, -target.body_height * 0.6)
	ink.draw_arc(at, 62.0, 0.0, TAU, 32, Color(1.0, 0.3, 0.2), 5.0)


func _text(at: Vector2, text: String, font_size: int, color: Color = Color.WHITE) -> void:
	ink.draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 9, Color(InkArt.INK, color.a))
	ink.draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
