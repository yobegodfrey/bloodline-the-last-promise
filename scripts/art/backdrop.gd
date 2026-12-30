class_name Backdrop
extends RefCounted
## Builds what lies behind and in front of the street from data/levels/scenery.json: sky, three rows of buildings at their own
## speeds, traffic in the distance, and dark shapes close to the viewer.

## How far each layer moves with the camera. 1 is the street itself.
const FAR: float = 0.1
const MIDDLE: float = 0.24
const NEAR: float = 0.42
const FRONT: float = 1.32
## Order from back to front. The scenery blocks lie at SceneryBlock.DEPTH.
const DEPTHS: Dictionary = {"far": -20, "middle": -18, "traffic": -17, "near": -15, "front": 40}


static func build(stage: Node2D, level_id: String) -> void:
	var data: Dictionary = SceneryStyle.get_data(level_id).get("backdrop", {})
	if data.is_empty():
		return
	_build_sky(stage, data)
	var light: Color = Color(data.get("light", "ffd180"))
	for name: String in ["far", "middle", "near"]:
		var row: Array = data.get(name, [])
		var layer: Parallax2D = _get_layer(stage, {"far": "FarCity", "middle": "MiddleCity", "near": "NearCity"}[name])
		layer.visible = not row.is_empty()
		if row.is_empty():
			continue
		layer.scroll_scale = Vector2({"far": FAR, "middle": MIDDLE, "near": NEAR}[name], 1.0)
		layer.z_index = DEPTHS[name]
		var art: SkylineArt = layer.get_node("Art")
		art.kind = row[0]
		art.color = Color(row[1])
		art.top = row[2]
		art.light = light
		art.has_moon = false
		art.variant = level_id.hash() % 90 + layer.z_index + 30
		art.queue_redraw()
	if data.get("traffic", "") != "":
		var road: FarTraffic = FarTraffic.new()
		road.kind = data.traffic
		road.color = Color(data.middle[1]).darkened(0.12) if data.has("middle") else Color(data.near[1])
		road.line = data.get("traffic_line", 440.0)
		road.z_index = 1
		stage.get_node("MiddleCity").add_child(road)
	if data.get("front", "") != "":
		var front: Parallax2D = _get_layer(stage, "FrontShapes", ForegroundArt.WIDTH, false)
		front.scroll_scale = Vector2(FRONT, 1.0)
		front.z_index = DEPTHS.front
		var shapes: ForegroundArt = ForegroundArt.new()
		shapes.kind = data.front
		front.add_child(shapes)


static func _build_sky(stage: Node2D, data: Dictionary) -> void:
	var sky: SkyArt = SkyArt.new()
	sky.top_color = Color(data.sky[0])
	sky.low_color = Color(data.sky[1])
	sky.cloud_color = Color(data.get("clouds", "6a5a8040"))
	sky.stars = data.get("stars", 0)
	sky.body = data.get("body", "")
	sky.beams = data.get("beams", 0)
	stage.get_node("Backdrop").add_child(sky)
	stage.get_node("Backdrop/Sky").hide()


static func _get_layer(stage: Node2D, name: String, size: float = SkylineArt.WIDTH, with_art: bool = true) -> Parallax2D:
	if stage.has_node(name):
		return stage.get_node(name)
	var layer: Parallax2D = Parallax2D.new()
	layer.name = name
	layer.repeat_size = Vector2(size, 0)
	layer.repeat_times = 3
	if with_art:
		var art: SkylineArt = SkylineArt.new()
		art.name = "Art"
		layer.add_child(art)
	stage.add_child(layer)
	# Before everything that is drawn on the street.
	stage.move_child(layer, 1)
	return layer
