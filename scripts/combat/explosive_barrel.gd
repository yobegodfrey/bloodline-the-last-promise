class_name ExplosiveBarrel
extends Node2D
## A heavy blow, a shot or another blast lights the fuse. It stands on the line where people fight, so quick
## swings and ordinary enemies leave it alone. A boss's slam does not, which can be used against him. The blast hurts everyone, Mabullet less than the others.

signal exploded(at: Vector2)

const FUSE: float = 0.6
const PLAYER_SHARE: float = 0.4

@export var radius: float = 330.0
@export var damage: float = 60.0
## Seconds until it returns. 0 removes it for good.
@export var respawn_time: float = 0.0

## Whoever is hurt by it was hurt by Mabullet, also when one barrel lights the next.
var credits_player: bool = false

var _fuse_left: float = -1.0
var _respawn_left: float = 0.0

@onready var _health: Health = $Health


func _ready() -> void:
	$Hurtbox.interceptor = _intercept
	_health.died.connect(func(_hit: HitData) -> void: _fuse_left = FUSE)


func _physics_process(delta: float) -> void:
	if _fuse_left > 0.0:
		_fuse_left -= delta
		modulate = Color(2.0, 1.2, 1.0) if fmod(_fuse_left, 0.1) > 0.05 else Color.WHITE
		if _fuse_left <= 0.0:
			_explode()
	elif not visible:
		_respawn_left -= delta
		if _respawn_left <= 0.0:
			_health.refill()
			modulate = Color.WHITE
			show()


func _intercept(hit: HitData) -> Hurtbox.Result:
	var is_meant: bool = hit.kind in [HitData.Kind.RANGED, HitData.Kind.EXPLOSIVE] or hit.kind == HitData.Kind.HEAVY and (hit.source is Player or hit.source is Boss)
	if not is_meant:
		return Hurtbox.Result.IGNORED
	credits_player = hit.source is Player or hit.source.get(&"credits_player") == true
	return Hurtbox.Result.HIT


func _explode() -> void:
	hide()
	exploded.emit(global_position + Vector2(0, -60))
	Blast.detonate(self, radius, damage, PLAYER_SHARE, "BLAST" if credits_player else "")
	_respawn_left = respawn_time
	if respawn_time <= 0.0:
		queue_free()
