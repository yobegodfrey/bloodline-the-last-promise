class_name GoreLayer
extends Node2D
## Limbs that have come off. They start exactly where they were drawn on the body, fly, bounce, roll to rest and fade away.
## All of them share two meshes, one for what still moves and one for what lies still, and there is a fixed number of them.

const GRAVITY: float = 2300.0
const MOST: int = 12
const MOST_THRIFTY: int = 6
const LIFETIME: float = 4.2
const FADE: float = 0.5
## A clean cut slides for a moment before anything falls.
const SLIDE_TIME: float = 0.11
const SLIDE_SPEED: float = 90.0
const FINISHER_SHARE: float = 0.6
const BOUNCE: float = 0.34
## Slower than this it no longer jumps up again.
const LEAST_BOUNCE: float = 230.0
const DRIP_TIME: float = 0.045
## How each cut flies: share of the speed, share of the spin, half its thickness when it lies on the ground.
const WEIGHTS: Dictionary = {
	&"head": [1.0, 1.0, 21.0], &"arm": [1.0, 1.0, 11.0], &"forearm": [1.15, 1.3, 9.0], &"leg": [0.75, 0.7, 13.0], &"shin": [0.9, 0.9, 11.0], &"waist": [0.45, 0.22, 22.0],
}
## Speed and spin the weapon gives: the axe hurls, the katana only parts.
const FORCES: Dictionary = {&"axe": [880.0, 13.0], &"katana": [500.0, 6.0]}
## Joints go slack once nothing holds them.
const SLACK: Dictionary = {
	Pose.ELBOW_F: 0.35, Pose.ELBOW_B: 0.5, Pose.KNEE_F: 0.3, Pose.HEAD: 0.35,
}

var _ink: InkBatch = InkBatch.new()
var _floor_ink: InkBatch = InkBatch.new()
var _floor: Node2D = Node2D.new()
var _pieces: Array[Piece] = []
## Finished pieces wait here to be used again.
var _spare: Array[Piece] = []
var _was_moving: bool = false


class Piece extends RefCounted:
	var look: FigureLook
	var pose: PackedFloat32Array
	var weapon: StringName
	var cut: StringName
	var size: Vector2
	## The middle of the piece on the figure, and where that is in the world.
	var pivot: Vector2
	var at: Vector2
	var angle: float
	var speed: Vector2
	var spin: float
	var slide: float
	var age: float
	var thickness: float
	## Height of the ground under it, a little in front of the line people stand on.
	var depth: float
	var is_resting: bool
	var has_landed: bool
	var drip: float


func _ready() -> void:
	add_to_group(&"gore")
	z_index = 39
	# Sorted before anybody, so people stand in front of what lies there.
	_floor.position.y = 641.0
	_floor.draw.connect(_draw_floor)
	get_parent().add_child.call_deferred(_floor)


## `base` is the place, turn and size at which the figure is drawn.
func throw_piece(cut: StringName, base: Transform2D, look: FigureLook, pose: PackedFloat32Array, weapon: StringName, hit: HitData, side: float) -> void:
	if _pieces.size() >= (MOST_THRIFTY if SettingsManager.get_value(&"performance_mode") else MOST):
		_spare.append(_pieces.pop_front())
	var piece: Piece = _spare.pop_back() if not _spare.is_empty() else Piece.new()
	var weight: Array = WEIGHTS[cut]
	var force: Array = FORCES[hit.weapon]
	piece.look = look
	piece.pose = pose.duplicate()
	piece.weapon = weapon
	piece.cut = cut
	piece.size = Vector2(base.get_scale().x * signf(base.determinant()), base.get_scale().x)
	piece.pivot = _get_middle(piece)
	piece.at = base * piece.pivot
	piece.angle = 0.0
	# After the katana's finisher it only drops.
	var gentle: float = FINISHER_SHARE if hit.is_execution and hit.weapon == &"katana" else 1.0
	piece.speed = Dismemberment.get_throw(hit, side) * gentle * force[0] * weight[0] * randf_range(0.85, 1.15)
	piece.spin = force[1] * weight[1] * side * randf_range(0.7, 1.2)
	piece.slide = SLIDE_TIME if hit.weapon == &"katana" else 0.0
	piece.age = 0.0
	piece.thickness = weight[2] * piece.size.y
	piece.depth = randf_range(4.0, 24.0)
	piece.is_resting = false
	piece.has_landed = false
	piece.drip = 0.0
	_pieces.append(piece)


func count() -> int:
	return _pieces.size()


func _physics_process(delta: float) -> void:
	if _pieces.is_empty():
		return
	var changes_floor: bool = false
	for i: int in range(_pieces.size() - 1, -1, -1):
		var piece: Piece = _pieces[i]
		piece.age += delta
		if piece.age >= LIFETIME:
			_spare.append(piece)
			_pieces.remove_at(i)
			changes_floor = true
		elif not piece.is_resting:
			_move(piece, delta)
			changes_floor = changes_floor or piece.is_resting
		elif piece.age > LIFETIME - FADE:
			changes_floor = true
	if changes_floor:
		_floor.queue_redraw()


func _process(_delta: float) -> void:
	var moves: bool = _pieces.any(func(piece: Piece) -> bool: return not piece.is_resting)
	if moves or _was_moving:
		queue_redraw()
	_was_moving = moves


func _move(piece: Piece, delta: float) -> void:
	if piece.slide > 0.0:
		# For a breath nothing seems to have happened, except that the line does not quite match.
		piece.slide -= delta
		piece.at += Vector2(signf(piece.speed.x), 0.35) * SLIDE_SPEED * delta
		return
	piece.speed.y += GRAVITY * delta
	var before: float = piece.at.x
	# The height of its lower side is taken before it moves, so no fall is too fast for the top of a crate.
	var feet: float = maxf(Ledge.PLANE_Y + piece.depth - piece.thickness - piece.at.y, 0.0)
	piece.at += piece.speed * delta
	piece.angle += piece.spin * delta
	for joint: int in SLACK:
		piece.pose[joint] = lerpf(piece.pose[joint], SLACK[joint], 1.0 - exp(-7.0 * delta))
	if Ledge.find_wall(piece.at.x, feet) != null and Ledge.find_wall(before, feet) == null:
		piece.at.x = before
		piece.speed.x *= -0.35
		piece.spin *= -0.5
	if not piece.has_landed:
		piece.drip -= delta
		if piece.drip <= 0.0:
			piece.drip = DRIP_TIME
			get_tree().call_group(&"blood", &"drip", piece.at, piece.speed * 0.35, 5.0)
	var ground: float = Ledge.PLANE_Y - Ledge.find_floor(piece.at.x, feet) + piece.depth - piece.thickness
	if piece.at.y < ground:
		return
	piece.at.y = ground
	_touch_ground(piece, delta)


func _touch_ground(piece: Piece, delta: float) -> void:
	if not piece.has_landed:
		piece.has_landed = true
		AudioManager.play(&"limb_land", -7.0 if piece.cut != &"waist" else -2.0, 0.12)
		get_tree().call_group(&"blood", &"pool", piece.at + Vector2(0.0, piece.thickness), randf_range(20.0, 34.0) * (1.7 if piece.cut == &"waist" else 1.0))
	if piece.speed.y > LEAST_BOUNCE and piece.cut != &"waist":
		piece.speed = Vector2(piece.speed.x * 0.6, -piece.speed.y * BOUNCE)
		piece.spin *= 0.55
		return
	piece.speed.y = 0.0
	piece.speed.x = move_toward(piece.speed.x, 0.0, (420.0 if piece.cut == &"head" else 1500.0) * delta)
	if piece.cut == &"head":
		# It rolls as far as it is carried.
		piece.spin = piece.speed.x / piece.thickness
		piece.is_resting = absf(piece.speed.x) < 4.0
		return
	# Everything long comes to lie flat, by the shorter way.
	var axis: float = (Transform2D(piece.angle, piece.size, 0.0, Vector2.ZERO).basis_xform(_get_axis(piece))).angle()
	var turn: float = wrapf(-axis, -PI * 0.5, PI * 0.5)
	piece.spin = 0.0
	piece.angle += clampf(turn, -11.0 * delta, 11.0 * delta)
	piece.is_resting = absf(turn) < 0.02 and is_zero_approx(piece.speed.x)


static func _get_middle(piece: Piece) -> Vector2:
	var bulk: float = piece.look.bulk
	match piece.cut:
		&"head":
			return FigureArt.get_joint(piece.pose, bulk, &"head").origin
		&"waist":
			return FigureArt.get_joint(piece.pose, bulk, &"thigh").origin.lerp(FigureArt.get_joint(piece.pose, bulk, &"neck").origin, 0.5)
	var ends: Array[Vector2] = _get_ends(piece)
	return ends[0].lerp(ends[1], 0.5)


## The direction in which a piece is long.
static func _get_axis(piece: Piece) -> Vector2:
	var ends: Array[Vector2] = _get_ends(piece)
	return ends[1] - ends[0]


static func _get_ends(piece: Piece) -> Array[Vector2]:
	var far_end: StringName = {&"arm": &"hand", &"forearm": &"hand", &"leg": &"ankle", &"shin": &"ankle"}.get(piece.cut, &"neck")
	return [FigureArt.get_joint(piece.pose, piece.look.bulk, Dismemberment.JOINTS[piece.cut]).origin, FigureArt.get_joint(piece.pose, piece.look.bulk, far_end).origin]


func _draw() -> void:
	_ink.begin(self)
	for piece: Piece in _pieces:
		if not piece.is_resting:
			_paint(_ink, piece, Vector2.ZERO)
	_ink.flush()


func _draw_floor() -> void:
	_floor_ink.begin(_floor)
	for piece: Piece in _pieces:
		if piece.is_resting:
			_paint(_floor_ink, piece, _floor.position)
	_floor_ink.flush()


func _paint(ink: InkBatch, piece: Piece, origin: Vector2) -> void:
	var mark: int = ink.get_mark()
	var place: Transform2D = Transform2D(piece.angle, piece.size, 0.0, piece.at - origin) * Transform2D(0.0, -piece.pivot)
	var mood: StringName = &"shocked" if piece.age < 0.7 else Blinker.get_shut(&"neutral")
	FigureArt.draw(ink, place, piece.look, piece.pose, piece.weapon, 0.0, mood, &"", NAN, {"parts": Dismemberment.PARTS[piece.cut]})
	if piece.age > LIFETIME - FADE:
		ink.fade_since(mark, (LIFETIME - piece.age) / FADE)
