class_name RuleWheel
extends Control
## The Collector's wheel. Every spin changes one rule of the fight for both sides, and says so on screen.

const SPIN_TIME: float = 1.6
## Rule id -> title and explanation.
const RULES: Dictionary = {
	&"double": ["DOUBLE OR NOTHING", "Everyone deals double damage"],
	&"house": ["THE HOUSE PAYS", "Health and ammunition for you"],
	&"hot": ["HOT TABLE", "Ghost Fury fills by half"],
	&"fast": ["FAST HANDS", "Enemies move faster"],
	&"slow": ["LAST ORDERS", "Enemies move slower"],
	&"armour": ["LOADED DICE", "Enemies wear armour. Hit hard"],
}

var ink: InkBatch = InkBatch.new()

var player: Player
var director: EncounterDirector
var rule: StringName = &""

var _spin_left: float = 0.0
var _shown_left: float = 0.0
var _next: StringName = &""
var _angle: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	director.enemy_spawned.connect(func(enemy: Enemy) -> void: _apply_to.call_deferred(enemy))


func spin() -> void:
	var choices: Array = RULES.keys().filter(func(id: StringName) -> bool: return id != rule)
	_next = choices.pick_random()
	_spin_left = SPIN_TIME
	AudioManager.play(&"wheel")


## Takes every rule back.
func clear() -> void:
	rule = &""
	_spin_left = 0.0
	director.speed_scale = 1.0
	player.combat.hurtbox.damage_scale = 1.0
	for enemy: Enemy in director.enemies:
		enemy.hurtbox.damage_scale = 1.0


func _physics_process(delta: float) -> void:
	_shown_left = maxf(_shown_left - delta, 0.0)
	if _spin_left > 0.0:
		_spin_left -= delta
		_angle += delta * 13.0 * clampf(_spin_left / SPIN_TIME + 0.15, 0.0, 1.0)
		if _spin_left <= 0.0:
			_set_rule(_next)
	queue_redraw()


func _set_rule(id: StringName) -> void:
	clear()
	rule = id
	_shown_left = 3.2
	AudioManager.play(&"stamp")
	match id:
		&"double":
			player.combat.hurtbox.damage_scale = 2.0
		&"house":
			player.combat.health.heal(player.combat.health.maximum * 0.25)
			player.combat.loadout.add_ammo(0.4)
		&"hot":
			player.combat.fury.add(50.0)
		&"fast":
			director.speed_scale = 1.35
		&"slow":
			director.speed_scale = 0.7
	for enemy: Enemy in director.enemies:
		_apply_to(enemy)


func _apply_to(enemy: Enemy) -> void:
	if not is_instance_valid(enemy) or enemy.health.is_dead():
		return
	if rule == &"double":
		enemy.hurtbox.damage_scale = 2.0
	elif rule == &"armour" and enemy.health.maximum_armour <= 0.0:
		enemy.health.maximum_armour = 40.0
		enemy.health.armour = 40.0


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if _spin_left <= 0.0 and rule == &"":
		return
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	var big: bool = _spin_left > 0.0 or _shown_left > 0.0
	# Large while it matters, then small and out of the way of objectives and hints.
	var centre: Vector2 = safe.get_center() - Vector2(0.0, 80.0) if big else Vector2(safe.get_center().x + 430.0, safe.position.y + 74.0)
	var radius: float = 120.0 if big else 44.0
	var colors: Array[Color] = [Color(0.75, 0.12, 0.2), Color(0.12, 0.1, 0.14), Color(0.8, 0.62, 0.25)]
	ink.draw_circle(centre, radius + 9.0, InkArt.INK)
	for i: int in 12:
		var from: float = _angle + TAU * i / 12.0
		ink.draw_colored_polygon(PackedVector2Array([centre, centre + Vector2.from_angle(from) * radius, centre + Vector2.from_angle(from + TAU / 24.0) * radius * 1.01, centre + Vector2.from_angle(from + TAU / 12.0) * radius]), colors[i % 3])
	ink.draw_circle(centre, radius * 0.28, Color(0.95, 0.85, 0.5))
	InkArt.shape(ink, PackedVector2Array([centre + Vector2(-14, -radius - 18), centre + Vector2(14, -radius - 18), centre + Vector2(0, -radius + 12)]), Color.WHITE, 4.0)
	if _spin_left > 0.0:
		return
	var words: Array = RULES[rule]
	if big:
		InkArt.text(ink, centre + Vector2(0, radius + 66), words[0], 56, Color(1.0, 0.85, 0.35), 14)
		InkArt.text(ink, centre + Vector2(0, radius + 108), words[1], 32, Color.WHITE, 10)
	else:
		InkArt.text(ink, centre + Vector2(0, radius + 36), words[1], 24, Color(1.0, 0.92, 0.7), 8)
