class_name StageSound
extends Node
## What a place sounds like while nobody fights: a bed that suits the theme of the scenery under Mabullet's feet, and now
## and then something far away. The distant sounds of each level are listed in data/levels/scenery.json.

## Rooms have a bed of their own. Everywhere else the bed of the level is heard.
const ROOMS: Dictionary = {
	"pawnshop": &"office_hum", "warehouse": &"bunker_hum", "cells": &"bunker_hum", "club_hall": &"crowd_low", "ring": &"crowd_low", "foundry": &"machinery", "records": &"office_hum",
	"corridor": &"office_hum", "casino": &"casino_floor", "lounge": &"casino_floor", "vault": &"bunker_hum", "bunker": &"bunker_hum", "garage": &"rain_roof", "lobby": &"tower_air",
	"penthouse": &"tower_air", "shaft": &"machinery", "highway": &"wind",
	"tunnel": &"tunnel_air", "kitchen": &"kitchen_busy", "arcade": &"arcade_floor", "clinic": &"clinic_hum", "chapel": &"chapel_air", "laundry": &"laundry_steam", "carriage": &"train_ride", "greenhouse": &"greenhouse_air",
	"backstage": &"theatre_low",
}
## Rooms with something of their own to listen to. In all others the street is heard through the wall.
const ROOM_SPOTS: Dictionary = {
	"tunnel": [&"train_far", &"drip_far", &"neon_far"], "kitchen": [&"clank_far", &"talk_far", &"steam_far"], "arcade": [&"coins_far", &"talk_far"], "clinic": [&"phone_far", &"talk_far", &"neon_far"], "chapel": [&"bell_far", &"crow"],
	"laundry": [&"steam_far", &"clank_far"], "carriage": [&"train_far"], "greenhouse": [&"drip_far", &"bird_call"], "backstage": [&"cheer_far", &"talk_far"], "bunker": [&"clank_far", &"neon_far", &"radio_far"], "foundry": [&"clank_far", &"steam_far"],
	"casino": [&"coins_far", &"cheer_far", &"talk_far"], "corridor": [&"phone_far", &"talk_far", &"radio_far"], "garage": [&"clank_far", &"neon_far", &"traffic_far"], "vault": [&"clock_far", &"clank_far"],
}
const BED_VOLUME: float = 0.0
const SPOT_VOLUME: Vector2 = Vector2(-6.0, 0.0)
## Walls take this much from what happens outside.
const WALL_LOSS: float = 7.0
const PAUSE: Vector2 = Vector2(6.0, 15.0)
const CHECK_TIME: float = 0.5

var player: Player
var bed: StringName = &""

var _level_bed: StringName = &""
var _spots: Array[StringName] = []
var _level_spots: Array[StringName] = []
var _theme: String = ""
var _last_spot: StringName = &""
var _wait: float = 4.0
var _check: float = 0.0
var _is_inside: bool = false


func start(level_id: String, new_player: Player) -> void:
	player = new_player
	var data: Dictionary = SceneryStyle.get_data(level_id).get("sounds", {})
	_level_bed = StringName(data.get("bed", ""))
	_level_spots.assign(data.get("spots", []))


func _exit_tree() -> void:
	AudioManager.play_bed(&"")


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = CHECK_TIME
		_update_bed()
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(PAUSE.x, PAUSE.y)
		_play_spot()


func _update_bed() -> void:
	var block: SceneryBlock = SceneryBlock.find_at(get_tree(), player.global_position.x)
	if block == null or block.get("is_burning") == true:
		bed = &""
	else:
		var theme: String = str(block.get("theme"))
		_theme = theme
		_is_inside = ROOMS.has(theme) and not ROOM_SPOTS.has(theme)
		bed = ROOMS.get(theme, _level_bed)
	AudioManager.play_bed(bed, BED_VOLUME)


func _play_spot() -> void:
	# In a fight nobody listens to dogs.
	_spots.assign(ROOM_SPOTS.get(_theme, _level_spots))
	if _spots.is_empty() or bed == &"" or SceneryLife.is_alarmed:
		return
	var choice: Array[StringName] = _spots.filter(func(id: StringName) -> bool: return id != _last_spot or _spots.size() == 1)
	_last_spot = choice.pick_random()
	AudioManager.play_far(_last_spot, randf_range(SPOT_VOLUME.x, SPOT_VOLUME.y) - (WALL_LOSS if _is_inside else 0.0))
