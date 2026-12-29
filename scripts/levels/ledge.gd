class_name Ledge
extends Node2D
## Something to stand on: a crate, a car roof, a scaffold. Its position is the middle of its foot.
## Solid ones block the way until climbed or jumped. The others are entered from below and left by dropping down.

const GROUP: StringName = &"ledges"
## The one line everybody stands and fights on. Only height and x ever differ.
const PLANE_Y: float = 860.0
## Edges this low are simply walked onto.
const STEP: float = 14.0
## Feet may hang over an edge this far.
const TOE: float = 18.0
## Half the width of a body that bumps into something solid.
const BODY: float = 30.0

var ink: InkBatch = InkBatch.new()

@export var kind: StringName = &"crate"
@export var width: float = 180.0
@export var height: float = 120.0
@export var is_solid: bool = true


## All ledges in the scene. Every body asks several times in each tick, so looking up the group would be slow.
static var _all: Array[Ledge] = []


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _ready() -> void:
	add_to_group(GROUP)
	# Drawn just behind those who stand at its side or on top of it.
	position.y = PLANE_Y - 2.0


func covers(x: float, margin: float = 0.0) -> bool:
	return absf(x - position.x) <= width * 0.5 + margin


## Height of the ground under someone at `x` whose feet are at `feet`.
static func find_floor(x: float, feet: float) -> float:
	var top: float = 0.0
	for ledge: Ledge in _all:
		if ledge.height > top and ledge.height <= feet + STEP and ledge.covers(x, TOE):
			top = ledge.height
	return top


## The solid thing a body at `x` is standing in, or null.
static func find_wall(x: float, feet: float) -> Ledge:
	for ledge: Ledge in _all:
		if ledge.is_solid and ledge.height > feet + STEP and ledge.covers(x, BODY):
			return ledge
	return null


## Moves a body out of anything solid, toward the side it came from. Returns what stopped it.
static func push_out(body: Node2D, feet: float, came_from: float) -> Ledge:
	var wall: Ledge = find_wall(body.position.x, feet)
	if wall == null:
		return null
	var side: float = signf(came_from - wall.position.x)
	if side == 0.0:
		side = -1.0
	var found: Ledge = wall
	# Things may stand side by side, so he goes on until there is room.
	for attempt: int in 6:
		body.position.x = found.position.x + side * (found.width * 0.5 + BODY + 0.5)
		found = find_wall(body.position.x, feet)
		if found == null:
			break
	return wall


## How far a shot travels along `aim` from `x` at `altitude` before something solid stops it.
static func trace(x: float, altitude: float, aim: Vector2, distance: float) -> float:
	if absf(aim.x) < 0.01:
		return distance
	for ledge: Ledge in _all:
		if not ledge.is_solid or ledge.covers(x):
			continue
		var gap: float = (ledge.position.x - signf(aim.x) * ledge.width * 0.5 - x) / aim.x
		if gap > 0.0 and gap < distance and altitude - aim.y * gap < ledge.height:
			distance = gap
	return distance


func _draw() -> void:
	ink.begin(self)
	LedgeArt.paint(ink, kind, width, height)
	ink.flush()
