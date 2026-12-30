class_name MountedGun
extends Node2D
## A heavy gun on a tripod with one belt left in it. Whoever stands behind it holds a whole street, but cannot dodge there.

signal emptied

const BELT: int = 90
const INTERVAL: float = 0.085
const DAMAGE: float = 17.0
const STAGGER: float = 26.0
const RANGE: float = 1900.0
const BARREL: Vector2 = Vector2(96.0, -132.0)
## Bullets of this size go on through the first in line.
const PIERCES: int = 2
const SPREAD: float = 0.03

var ink: InkBatch = InkBatch.new()

var player: Player
var facing: int = 1
var rounds: int = BELT
var is_manned: bool = false

var _item: Interactable
var _flash: float = 0.0
var _kick: float = 0.0
var _trail: float = 0.0


func _ready() -> void:
	add_to_group(&"mounted_guns")
	position.y = Ledge.PLANE_Y - 1.0
	_item = Throwable.INTERACTABLE.instantiate()
	_item.verb = "Man the gun"
	_item.interacted.connect(_on_taken)
	add_child(_item)


func _process(delta: float) -> void:
	if _flash <= 0.0 and _kick <= 0.0 and not is_manned:
		return
	_flash = maxf(_flash - delta * 18.0, 0.0)
	_kick = maxf(_kick - delta * 9.0, 0.0)
	queue_redraw()


func _on_taken() -> void:
	if rounds <= 0 or not player.state_machine.current.name in [&"Ground", &"Land"]:
		return
	player.combat.mounted = self
	player.state_machine.change_to(&"Mount")


func set_manned(on: bool) -> void:
	is_manned = on
	_item.set_deferred(&"monitorable", not on and rounds > 0)
	queue_redraw()


## One round. The nearest people on the line are hit, up to PIERCES of them.
func fire() -> void:
	rounds -= 1
	_flash = 1.0
	_kick = 1.0
	AudioManager.play_at(&"mounted_gun", global_position)
	var from: float = global_position.x
	var aim: Vector2 = Vector2(facing, randf_range(-SPREAD, SPREAD))
	var reach: float = Ledge.trace(from, -BARREL.y, aim, RANGE)
	var found: Array[Hurtbox] = []
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (box.global_position.x - from) * facing
		if box.is_hostile_to(Hurtbox.Team.PLAYER) and not box.health.is_dead() and along > 0.0 and along < reach and box.elevation <= -BARREL.y and box.elevation + box.body_height >= -BARREL.y - 60.0:
			found.append(box)
	found.sort_custom(func(a: Hurtbox, b: Hurtbox) -> bool: return absf(a.global_position.x - from) < absf(b.global_position.x - from))
	_trail = reach
	var swing: int = HitData.next_swing_id()
	for i: int in mini(found.size(), PIERCES):
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.RANGED
		hit.damage = DAMAGE
		hit.stagger = STAGGER
		hit.armour_damage = 12.0
		hit.knockback = Vector2(120.0 * facing, 0.0)
		hit.weapon = &"rifle"
		hit.move = &"mounted"
		hit.swing_id = swing
		hit.source = player
		var result: Hurtbox.Result = found[i].receive(hit)
		player.combat.hit_landed.emit(found[i], hit, result)
		if i == PIERCES - 1:
			_trail = absf(found[i].global_position.x - from)
	if rounds <= 0:
		AudioManager.play_at(&"empty", global_position)
		emptied.emit()


func _draw() -> void:
	ink.begin(self)
	var steel: Color = Color(0.3, 0.33, 0.38) if rounds > 0 else Color(0.22, 0.22, 0.25)
	for x: float in [-58.0, 4.0, 62.0]:
		ink.draw_line(Vector2(0, -92), Vector2(x, 0), InkArt.INK, 15.0)
		ink.draw_line(Vector2(0, -92), Vector2(x, 0), steel.lightened(0.15), 7.0)
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2(-_kick * 9.0 * facing, 0)))
	InkArt.box(ink, Rect2(-56, -152, 108, 40), steel, 6.0)
	InkArt.box(ink, Rect2(50, -141, 96, 17), steel.darkened(0.2), 5.0)
	for i: int in 4:
		ink.draw_line(Vector2(64 + i * 18, -140), Vector2(64 + i * 18, -126), InkArt.INK, 4.0)
	InkArt.box(ink, Rect2(-20, -112, 52, 44), Color(0.36, 0.4, 0.26), 5.0)
	for i: int in mini(ceili(rounds / 15.0), 6):
		ink.draw_line(Vector2(-14 + i * 8, -122), Vector2(-14 + i * 8, -108), Color(0.92, 0.74, 0.32), 5.0)
	ink.draw_line(Vector2(-56, -140), Vector2(-82, -122), InkArt.INK, 11.0)
	if _flash > 0.0:
		var size: float = 40.0 + 34.0 * _flash
		InkArt.shape(ink, PackedVector2Array([Vector2(144, -133), Vector2(150 + size * 0.5, -133 - size * 0.5), Vector2(150 + size * 1.6, -133), Vector2(150 + size * 0.5, -133 + size * 0.5)]), Color(1.0, 0.86, 0.4), 4.0)
		ink.draw_line(Vector2(170, -133), Vector2(maxf(_trail, 200.0), -133), Color(1.0, 0.92, 0.62, 0.75 * _flash), 6.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not is_manned and rounds > 0:
		ObjectArt.paint_mark(ink, Vector2(0, -178), 0.0)
	ink.flush()
