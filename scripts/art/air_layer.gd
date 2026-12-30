class_name AirLayer
extends Control
## What hangs in the air: embers, dust in the light, mist, smoke, or drifting ash. It follows the place Mabullet is in.

## Kind of air for each theme of scenery. Places not listed have clear air.
const AIR: Dictionary = {
	"foundry": &"embers", "factory": &"smoke", "refinery": &"embers", "highway": &"embers", "ring": &"dust", "warehouse": &"dust", "club_hall": &"smoke",
	"garage": &"dust", "pawnshop": &"dust", "cells": &"dust", "casino": &"glitter", "vault": &"dust", "old_town": &"ash", "roof": &"ash", "dock": &"mist",
	"deck": &"mist", "compound": &"mist", "bridge": &"mist", "rail": &"mist", "bunker": &"dust", "shaft": &"dust",
	"tunnel": &"dust", "laundry": &"mist", "chapel": &"dust", "arcade": &"glitter", "greenhouse": &"dust", "backstage": &"dust",
}
const COUNTS: Dictionary = {&"embers": 34, &"dust": 26, &"smoke": 9, &"glitter": 22, &"ash": 24, &"mist": 8}
const CHECK_TIME: float = 0.4

var ink: InkBatch = InkBatch.new()

var kind: StringName = &""
var player: Player

var _time: float = 0.0
var _check: float = 0.0
var _strength: float = 0.0
var _next: StringName = &""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_TIME
		var block: SceneryBlock = SceneryBlock.find_at(get_tree(), player.global_position.x)
		_next = &"" if block == null else (&"embers" if block.get("is_burning") == true else AIR.get(block.get("theme"), &""))
	_strength = move_toward(_strength, 1.0 if _next == kind else 0.0, delta * 1.5)
	if _strength <= 0.0:
		kind = _next
	visible = kind != &"" and not SettingsManager.get_value(&"reduced_effects") and not SettingsManager.get_value(&"performance_mode")
	if visible:
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	var count: int = COUNTS.get(kind, 0)
	for i: int in count:
		# Fixed odd numbers spread the pieces without storing anything.
		var a: float = fmod(i * 0.618, 1.0)
		var b: float = fmod(i * 0.377 + 0.2, 1.0)
		call("_draw_" + kind, i, a, b)
	ink.flush()


func _draw_embers(i: int, a: float, b: float) -> void:
	var rise: float = fmod(b + _time * (0.09 + a * 0.12), 1.0)
	var at: Vector2 = Vector2(fmod(a * size.x + sin(_time * 1.3 + i) * 60.0 + size.x, size.x), size.y * (1.0 - rise))
	ink.draw_rect(Rect2(at, Vector2.ONE * (3.0 + b * 5.0)), Color(1.0, 0.45 + a * 0.4, 0.15, 0.85 * _strength * (1.0 - rise)))


func _draw_dust(i: int, a: float, b: float) -> void:
	var at: Vector2 = Vector2(fposmod(a * size.x + _time * (6.0 + b * 10.0), size.x), size.y * (0.08 + 0.62 * b) + sin(_time * 0.5 + i) * 26.0)
	ink.draw_circle(at, 1.6 + a * 2.4, Color(1.0, 0.95, 0.8, (0.16 + 0.14 * sin(_time * 0.9 + i * 2.0)) * _strength))


func _draw_glitter(i: int, a: float, b: float) -> void:
	var shine: float = maxf(sin(_time * 2.2 + i * 1.7), 0.0)
	var at: Vector2 = Vector2(a * size.x, size.y * 0.55 * b)
	var long: float = 3.0 + 9.0 * shine
	ink.draw_line(at - Vector2(long, 0), at + Vector2(long, 0), Color(1.0, 0.9, 0.55, 0.5 * shine * _strength), 2.0)
	ink.draw_line(at - Vector2(0, long), at + Vector2(0, long), Color(1.0, 0.9, 0.55, 0.5 * shine * _strength), 2.0)


func _draw_ash(i: int, a: float, b: float) -> void:
	var fall: float = fmod(b + _time * (0.04 + a * 0.05), 1.0)
	var at: Vector2 = Vector2(fposmod(a * size.x - _time * 34.0 + sin(_time + i) * 40.0, size.x), size.y * fall)
	ink.draw_set_transform(at, _time * (0.6 + a) + i)
	ink.draw_rect(Rect2(-4, -2, 7.0 + a * 4.0, 3.5), Color(0.8, 0.76, 0.84, 0.42 * _strength))
	ink.draw_set_transform(Vector2.ZERO)


func _draw_mist(i: int, a: float, b: float) -> void:
	_draw_cloud(Vector2(fposmod(a * size.x * 1.5 + _time * (14.0 + b * 16.0), size.x * 1.5) - size.x * 0.25, size.y * (0.56 + 0.4 * b)), 330.0 + a * 170.0, 40.0 + b * 26.0, Color(0.75, 0.85, 0.95, 0.055))


func _draw_smoke(i: int, a: float, b: float) -> void:
	_draw_cloud(Vector2(fposmod(a * size.x * 1.4 + _time * 18.0, size.x * 1.4) - size.x * 0.2, size.y * (0.12 + 0.35 * b) + sin(_time * 0.3 + i) * 20.0), 300.0 + b * 200.0, 60.0 + a * 40.0, Color(0.8, 0.7, 0.72, 0.045))


func _draw_cloud(at: Vector2, width: float, height: float, color: Color) -> void:
	ink.draw_set_transform(at, 0.0, Vector2(width, height))
	for ring: int in 3:
		ink.draw_circle(Vector2.ZERO, 1.0 - ring * 0.27, Color(color, color.a * _strength))
	ink.draw_set_transform(Vector2.ZERO)
