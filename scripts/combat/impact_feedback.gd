class_name ImpactFeedback
extends CanvasLayer
## Makes blows feel solid: hit-stop, camera shake, rumble, flashes and slow motion.
## This is the only script allowed to change Engine.time_scale.

const FROZEN: float = 0.05
const SLOW: float = 0.35
const FURY_SLOW_TIME: float = 0.35
## A perfectly dodged bullet slows the world for a moment, but not again for a while.
const PERFECT_SLOW: float = 0.22
const PERFECT_PAUSE: float = 4.0
## The strongest blows of a hot combo get a frame of their own: white, with lines rushing at the place where it lands. Never
## two of them within this time, or nothing could be seen for light.
const IMPACT_PAUSE: float = 0.9
## Per hit kind: freeze seconds, shake strength, burst colour, burst radius.
const STYLES: Dictionary = {
	HitData.Kind.LIGHT: [0.035, 0.12, Color(1.0, 0.95, 0.8), 46.0],
	HitData.Kind.HEAVY: [0.085, 0.4, Color(1.0, 0.6, 0.2), 84.0],
	HitData.Kind.RANGED: [0.0, 0.1, Color(1.0, 0.85, 0.35), 34.0],
	HitData.Kind.EXPLOSIVE: [0.12, 1.0, Color(1.0, 0.4, 0.1), 150.0],
}

@export var player: Player
@export var camera: GameCamera

var _freeze_left: float = 0.0
var _slow_left: float = 0.0
var _perfect_wait: float = 0.0
var _impact_wait: float = 0.0
var _flash: ColorRect = ColorRect.new()
var _lines: SpeedLines = SpeedLines.new()


func _ready() -> void:
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	add_child(_lines)
	add_to_group(&"blast_effects")
	var combat: PlayerCombat = player.combat
	combat.hit_landed.connect(_on_hit_landed)
	combat.evaded.connect(_on_evaded)
	combat.bullet_dodged.connect(_on_bullet_dodged)
	combat.health.damaged.connect(func(hit: HitData, _amount: float) -> void: _on_player_hurt(hit))
	combat.health.died.connect(_on_player_hurt)
	combat.gun.fired.connect(_on_fired)
	combat.fury.activated.connect(_on_fury)
	combat.finisher_started.connect(func(_weapon: StringName, _target: Enemy) -> void: camera.punch_in(0.9))
	combat.finisher_struck.connect(_on_finisher)
	var blood: BloodLayer = BloodLayer.new()
	player.get_parent().add_child.call_deferred(blood)
	player.get_parent().add_child.call_deferred(GoreLayer.new())


func _notification(what: int) -> void:
	# Menus must run at normal speed even if the game was paused during a freeze.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	var real_delta: float = delta / Engine.time_scale
	_freeze_left = maxf(_freeze_left - real_delta, 0.0)
	_perfect_wait = maxf(_perfect_wait - real_delta, 0.0)
	_impact_wait = maxf(_impact_wait - real_delta, 0.0)
	if _freeze_left <= 0.0:
		_slow_left = maxf(_slow_left - real_delta, 0.0)
	Engine.time_scale = FROZEN if _freeze_left > 0.0 else (SLOW if _slow_left > 0.0 else 1.0)
	_flash.color.a = maxf(_flash.color.a - real_delta * 4.0, 0.0)


func freeze(seconds: float) -> void:
	if SettingsManager.get_value(&"hit_stop"):
		_freeze_left = maxf(_freeze_left, seconds)


func slow_down(seconds: float) -> void:
	_slow_left = maxf(_slow_left, seconds)


func flash(color: Color, strength: float) -> void:
	if SettingsManager.get_value(&"screen_flash"):
		_flash.color = Color(color, strength)


func explode(at: Vector2) -> void:
	_play(HitData.Kind.EXPLOSIVE, at, ImpactEffect.Style.BLAST, true)
	flash(Color(1.0, 0.7, 0.4), 0.3)
	InputManager.rumble(0.6, 1.0, 0.3)


## Someone driven into the ground from above.
func slam(at: Vector2) -> void:
	freeze(0.06)
	camera.shake(0.6)
	ImpactEffect.spawn(player.get_parent(), at, ImpactEffect.Style.DUST, Color(0.85, 0.8, 0.76), 130.0)
	ImpactEffect.spawn(player.get_parent(), at + Vector2(0, -20), ImpactEffect.Style.CHOP, Color(1.0, 0.75, 0.4), 70.0)
	InputManager.rumble(0.4, 0.9, 0.16)


func _on_finisher(weapon: StringName, target: Enemy, beat: Array, is_last: bool) -> void:
	var at: Vector2 = target.global_position + Vector2(0.0, -target.height - (60.0 if weapon == &"rifle" else 118.0))
	camera.shake(beat[2])
	if is_last:
		freeze(0.12)
		slow_down(0.16)
		_lines.burst(target.get_global_transform_with_canvas().origin + Vector2(0, -target.height - 118.0), InkArt.INK)
		InputManager.rumble(0.7, 1.0, 0.25)
	else:
		freeze(0.03)
		_spill(at, Vector2(player.facing, -0.15), weapon, 0.6)
		InputManager.rumble(0.2, 0.5, 0.08)
	if weapon in [&"pistol", &"rifle", &"shotgun"] and beat[1] != &"impact":
		var barrel: Transform2D = player.visual.get_drawn_muzzle()
		ShotEffect.spawn(player.get_parent(), barrel.origin, PackedVector2Array([barrel.origin + barrel.x * 60.0]), weapon)


func _spill(at: Vector2, way: Vector2, weapon: StringName, force: float) -> void:
	get_tree().call_group(&"blood", &"spill", at, way, weapon, force)


func _play(kind: HitData.Kind, at: Vector2, look: ImpactEffect.Style, with_word: bool = false, angle: float = 0.0) -> void:
	var style: Array = STYLES[kind]
	freeze(style[0])
	camera.shake(style[1])
	ImpactEffect.spawn(player.get_parent(), at, look, style[2], style[3], angle, with_word)


func _on_hit_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result == Hurtbox.Result.HIT:
		var chest: Vector2 = Vector2(0.0, -target.elevation - target.body_height * 0.6)
		var is_shot: bool = hit.kind == HitData.Kind.RANGED
		var look: ImpactEffect.Style = ImpactEffect.Style.BULLET if is_shot else ImpactEffect.WEAPON_STYLES.get(hit.weapon, ImpactEffect.Style.STRIKE)
		var is_big: bool = hit.knocks_down and not is_shot
		if target.team == Hurtbox.Team.ENEMY and target.health.armour <= 0.0:
			var force: float = 1.7 if hit.is_execution else (1.25 if target.health.is_dead() else (0.8 if is_big or hit.kind == HitData.Kind.HEAVY else 0.45))
			var way: Vector2 = Vector2(signf(hit.knockback.x) if hit.knockback.x != 0.0 else float(player.facing), -1.2 if hit.launch > 0.0 else (0.9 if hit.slams else -0.2))
			_spill(target.global_position + chest, way, hit.weapon, force)
			if target.health.is_dead():
				get_tree().create_timer(0.75).timeout.connect(_leave_pool.bind(target.global_position + Vector2(signf(hit.knockback.x) * 40.0, 14.0)))
		var angle: float = 0.0 if player.facing > 0 else PI
		if hit.launch > 0.0 and hit.weapon == &"knives":
			# The uppercut tears upward, and he pushes off the ground.
			angle = -PI * 0.5 + 0.2 * player.facing
			ImpactEffect.spawn(player.get_parent(), player.global_position + Vector2(0.0, -player.height), ImpactEffect.Style.DUST, Color(0.8, 0.78, 0.8), 46.0)
		var enemy: Enemy = target.get_parent() as Enemy
		var is_cut: bool = enemy != null and enemy.cut != &"" and target.health.is_dead()
		if not is_cut:
			_play(hit.kind, target.global_position + chest, look, is_big, angle)
		if is_big and not is_cut and player.combat.combo.get_tier() >= 1:
			_show_impact(target.get_global_transform_with_canvas().origin + chest)
		if is_cut:
			_show_cut(enemy, hit, target.global_position + chest)
		elif is_big and target.health.is_dead():
			_lines.burst(target.get_global_transform_with_canvas().origin + chest, InkArt.INK)
			camera.punch_in()
		if hit.kind != HitData.Kind.RANGED:
			InputManager.rumble(0.2, 0.5 if hit.kind == HitData.Kind.HEAVY else 0.2, 0.1)
	elif result == Hurtbox.Result.BLOCKED:
		var guard: Vector2 = target.global_position.lerp(player.global_position, 0.3) + Vector2(0.0, -130.0 - target.elevation)
		ImpactEffect.spawn(player.get_parent(), guard, ImpactEffect.Style.GUARD, Color(0.6, 0.75, 0.95), 46.0, PI if player.facing > 0 else 0.0)


func _show_impact(at: Vector2) -> void:
	if _impact_wait > 0.0 or SettingsManager.get_value(&"reduced_effects"):
		return
	_impact_wait = IMPACT_PAUSE
	freeze(0.12)
	flash(Color(1.0, 0.98, 0.92), 0.34)
	_lines.burst(at, InkArt.INK)
	camera.shake(0.55)


## In the tick in which the part comes off. The katana draws a line and lets the world hold its breath; the axe stops
## everything dead and shakes it.
func _show_cut(enemy: Enemy, hit: HitData, chest: Vector2) -> void:
	var side: float = Dismemberment.get_side(hit)
	var joint: Vector2 = enemy.global_position + Vector2(0.0, -enemy.height - {&"head": 178.0, &"leg": 92.0, &"shin": 52.0, &"waist": 104.0}.get(enemy.cut, 150.0) * enemy.data.size)
	var at: Vector2 = chest if enemy.is_down() or enemy.died_lying else joint
	var is_calm: bool = SettingsManager.get_value(&"reduced_effects")
	var line: float = Dismemberment.get_line(hit)
	_spill(at, Dismemberment.get_throw(hit, side), hit.weapon, 1.6)
	if hit.weapon == &"katana":
		freeze(0.05)
		if not is_calm:
			slow_down(0.14)
		camera.shake(0.22)
		ImpactEffect.spawn(player.get_parent(), at, ImpactEffect.Style.CUT, Color.WHITE, 120.0, line if side > 0.0 else PI - line, true)
		InputManager.rumble(0.5, 0.3, 0.1)
		return
	freeze(0.14)
	camera.shake(0.8)
	ImpactEffect.spawn(player.get_parent(), at, ImpactEffect.Style.HACK, Color.WHITE, 86.0, line if side > 0.0 else PI - line, true)
	ImpactEffect.spawn(player.get_parent(), enemy.global_position + Vector2(0.0, -enemy.height), ImpactEffect.Style.DUST, Color(0.85, 0.8, 0.76), 90.0)
	_lines.burst(enemy.get_global_transform_with_canvas().origin + at - enemy.global_position, InkArt.INK)
	if not is_calm:
		camera.punch_in()
	InputManager.rumble(0.8, 1.0, 0.26)


func _leave_pool(at: Vector2) -> void:
	if is_inside_tree():
		get_tree().call_group(&"blood", &"pool", at, randf_range(46.0, 74.0))


func _on_evaded(result: Hurtbox.Result, hit: HitData) -> void:
	# Bullets are followed by _on_bullet_dodged.
	freeze(0.03 if result == Hurtbox.Result.DODGED and hit.kind == HitData.Kind.RANGED else 0.08)
	var color: Color = Color(0.5, 0.9, 1.0) if result == Hurtbox.Result.DODGED else Color(1.0, 0.95, 0.6)
	ImpactEffect.spawn(player.get_parent(), player.global_position + Vector2(40 * player.facing, -140 - player.height), ImpactEffect.Style.EVADE, color, 90.0)


func _on_bullet_dodged(at: Vector2, is_perfect: bool) -> void:
	ImpactEffect.spawn(player.get_parent(), Vector2(at.x, player.global_position.y - player.height - 128.0), ImpactEffect.Style.GRAZE, Color(1.0, 0.85, 0.4), 60.0, 0.0 if at.x < player.global_position.x else PI)
	if not is_perfect:
		return
	ImpactEffect.spawn(player.get_parent(), player.global_position + Vector2(0, -60 - player.height), ImpactEffect.Style.EVADE, Color(0.5, 0.9, 1.0), 130.0)
	if _perfect_wait <= 0.0 and not SettingsManager.get_value(&"reduced_effects"):
		_perfect_wait = PERFECT_PAUSE
		slow_down(PERFECT_SLOW)


func _on_player_hurt(hit: HitData) -> void:
	_play(hit.kind, player.global_position + Vector2(0, -130 - player.height), ImpactEffect.Style.STRIKE)
	flash(Color(0.8, 0.05, 0.05), 0.25)
	InputManager.rumble(0.5, 0.8, 0.2)


func _on_fired(weapon: RangedWeaponData, muzzle: Vector2, ends: PackedVector2Array) -> void:
	ShotEffect.spawn(player.get_parent(), muzzle, ends, weapon.id, weapon.get_range() * 0.97)
	camera.shake(0.35 if weapon.pellets > 1 else 0.08)
	InputManager.rumble(0.1, 0.6 if weapon.pellets > 1 else 0.2, 0.08)


func _on_fury() -> void:
	_slow_left = FURY_SLOW_TIME
	camera.shake(0.5)
	flash(Color(0.5, 0.85, 1.0), 0.35)
	_lines.burst(player.get_global_transform_with_canvas().origin + Vector2(0, -120), Color(0.3, 0.75, 1.0))
	camera.punch_in(0.5)
	InputManager.rumble(0.8, 1.0, 0.5)
