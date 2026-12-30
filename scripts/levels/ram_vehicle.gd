class_name RamVehicle
extends Node2D
## Something with an engine and nobody in it. Started, it drives off down the street by itself and through everyone in its
## way, smashes barricades, and ends in a blast.

signal crashed

const SPEED: float = 1050.0
const RISE: float = 2.4
const RANGE: float = 1900.0
const DAMAGE: float = 95.0
const BLAST_RADIUS: float = 300.0
const BLAST_DAMAGE: float = 60.0
const START_TIME: float = 0.45

var ink: InkBatch = InkBatch.new()

var kind: String = "forklift"
var side: float = 1.0
var player: Player

var _speed: float = 0.0
## Seconds since it was started, or -1.
var _age: float = -1.0
var _home: float = 0.0
var _swing: int = 0
var _item: Interactable
var _struck: Array[Hurtbox] = []


func _ready() -> void:
	position.y = Ledge.PLANE_Y - 2.0
	_home = position.x
	_item = Throwable.INTERACTABLE.instantiate()
	_item.verb = "Start the %s" % ("engine" if kind != "forklift" else "forklift")
	_item.interacted.connect(start)
	add_child(_item)


func is_waiting() -> bool:
	return _age < 0.0


func start() -> void:
	if not is_waiting():
		return
	_item.monitorable = false
	_age = 0.0
	_swing = HitData.next_swing_id()
	AudioManager.play_at(&"engine_start", global_position)


func _physics_process(delta: float) -> void:
	if is_waiting():
		return
	_age += delta
	if _age > START_TIME:
		_speed = minf(_speed + SPEED * RISE * delta, SPEED)
		position.x += _speed * side * delta
		_run_over()
		if absf(position.x - _home) > RANGE:
			_crash()
	queue_redraw()


func _run_over() -> void:
	var half: float = VehicleArt.get_size(kind).x
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (box.global_position.x - position.x) * side
		if box in _struck or along < -half * 0.6 or along > half + 40.0 or box.elevation > 130.0 or box.health.is_dead() or box.team == Hurtbox.Team.PLAYER:
			continue
		_struck.append(box)
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.HEAVY
		hit.damage = DAMAGE
		hit.stagger = 300.0
		hit.armour_damage = 200.0
		hit.knocks_down = true
		hit.knockback = Vector2(760.0 * side, 0.0)
		hit.move = &"environment"
		hit.swing_id = _swing
		hit.source = player
		if box.receive(hit) == Hurtbox.Result.HIT and box.team == Hurtbox.Team.ENEMY:
			player.combat.credit_environment(box, hit, "RAM")
		var thing: Breakable = box.get_parent() as Breakable
		if thing != null:
			thing.smash(side)


func _crash() -> void:
	get_tree().call_group(&"blast_effects", &"explode", global_position + Vector2(0, -70))
	AudioManager.play_at(&"explosion", global_position)
	Blast.detonate(self, BLAST_RADIUS, BLAST_DAMAGE, 0.2, "BLAST")
	crashed.emit()
	queue_free()


func _draw() -> void:
	ink.begin(self)
	var shake: float = 0.0 if is_waiting() else sin(_age * 60.0) * 2.5
	VehicleArt.paint(ink, Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(shake, 0)), kind, 4, {"lights": true}, [])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if is_waiting():
		ObjectArt.paint_mark(ink, Vector2(0, -210), 0.0)
	else:
		for i: int in 4:
			var puff: float = fmod(_age * 2.4 + i * 0.25, 1.0)
			ink.draw_circle(Vector2(-side * (VehicleArt.get_size(kind).x + puff * 120.0), -30.0 - puff * 60.0), 12.0 + puff * 26.0, Color(0.6, 0.6, 0.64, 0.4 * (1.0 - puff)))
	ink.flush()
