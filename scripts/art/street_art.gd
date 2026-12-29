class_name StreetArt
extends Node2D
## One stretch of street: buildings, shop fronts, pavement and road. Every shop name is invented.
## It is drawn when the camera comes near and dropped again behind it, because a whole level of drawn
## buildings would fill the video memory of a phone.

const BACK_EDGE: float = 616.0
const BOTTOM: float = 1080.0

@export var width: float = 1600.0
@export var variant: int = 1
@export_enum("street", "market", "yard") var theme: String = "street"

const SIGNS: Array[String] = ["LUCKY'S NOODLES", "PAWN & LOAN", "NITE OWL LAUNDRY", "SAL'S BARBER", "RECORD CELLAR", "CORNER GROCER", "HOTEL MERIDIAN", "KEYS CUT 24H"]
const NEONS: Array[Color] = [Color(1.0, 0.35, 0.5), Color(0.35, 0.9, 1.0), Color(1.0, 0.75, 0.25), Color(0.55, 1.0, 0.6), Color(0.85, 0.5, 1.0)]
const WALLS: Dictionary = {
	"street": [Color(0.3, 0.2, 0.28), Color(0.2, 0.23, 0.36), Color(0.34, 0.24, 0.24), Color(0.22, 0.27, 0.32)],
	"market": [Color(0.32, 0.22, 0.36), Color(0.2, 0.28, 0.38), Color(0.38, 0.24, 0.3)],
	"yard": [Color(0.25, 0.25, 0.3), Color(0.31, 0.26, 0.25)],
}

## Distance from the camera to the nearest edge at which a block is drawn, and at which it is dropped.
const DRAW_DISTANCE: float = 1900.0
const DROP_DISTANCE: float = 3000.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_drawn: bool = false


func _process(_delta: float) -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var x: float = camera.global_position.x - global_position.x
	var distance: float = maxf(maxf(-x, x - width), 0.0)
	var is_near: bool = distance <= (DROP_DISTANCE if _is_drawn else DRAW_DISTANCE)
	if is_near != _is_drawn:
		_is_drawn = is_near
		queue_redraw()


func _draw() -> void:
	if not _is_drawn:
		return
	_rng.seed = variant * 7919
	var x: float = 0.0
	while x < width:
		var size: float = minf(_rng.randf_range(380.0, 560.0), width - x)
		if width - x - size < 380.0:
			size = width - x
		if theme == "yard":
			_yard_wall(x, size)
		else:
			_building(x, size)
		x += size
	_ground()
	for lamp_x: float in [width * 0.28, width * 0.78]:
		_lamp(lamp_x)


func _building(x: float, size: float) -> void:
	var walls: Array = WALLS[theme]
	var wall: Color = walls[_rng.randi() % walls.size()]
	var top: float = _rng.randf_range(-120.0, 90.0)
	InkArt.box(self, Rect2(x, top, size, BACK_EDGE - top), wall, 6.0)
	draw_rect(Rect2(x, top, size * 0.16, BACK_EDGE - top), Color(InkArt.INK, 0.25))
	InkArt.box(self, Rect2(x - 8, top - 18, size + 16, 24), wall.lightened(0.12), 4.0)
	# A few loose bricks suggest the whole wall.
	for i: int in 14:
		var at: Vector2 = Vector2(x + _rng.randf_range(20, size - 60), _rng.randf_range(top + 30, 400))
		draw_rect(Rect2(at, Vector2(34, 13)), wall.lightened(0.07))
	var columns: int = int(size / 125.0)
	var gap: float = size / columns
	for row: int in 3:
		for column: int in columns:
			_window(Rect2(x + gap * (column + 0.5) - 34, top + 50 + row * 128, 68, 86), wall)
	if _rng.randf() < 0.5:
		_fire_escape(x + size * 0.5, top + 150)
	_shop(x + 24, size - 48, wall)


func _window(rect: Rect2, wall: Color) -> void:
	if rect.end.y > 385.0:
		return
	var lit: bool = _rng.randf() < 0.38
	var glass: Color = Color(0.98, 0.78, 0.42) if lit else Color(0.1, 0.12, 0.2)
	if lit and _rng.randf() < 0.3:
		glass = Color(0.5, 0.75, 0.95)
	InkArt.box(self, rect, glass, 5.0)
	if lit:
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 20)), glass.darkened(0.25))
	draw_line(rect.position + Vector2(rect.size.x * 0.5, 0), rect.position + Vector2(rect.size.x * 0.5, rect.size.y), InkArt.INK, 4.0)
	draw_line(rect.position + Vector2(0, rect.size.y * 0.5), rect.position + Vector2(rect.size.x, rect.size.y * 0.5), InkArt.INK, 4.0)
	InkArt.box(self, Rect2(rect.position.x - 7, rect.end.y, rect.size.x + 14, 10), wall.lightened(0.18), 3.0)


func _fire_escape(x: float, y: float) -> void:
	for floor_y: float in [y, y + 128]:
		draw_rect(Rect2(x - 85, floor_y, 170, 7), InkArt.INK)
		for i: int in 9:
			draw_line(Vector2(x - 85 + i * 21, floor_y - 34), Vector2(x - 85 + i * 21, floor_y), InkArt.INK, 3.0)
		draw_line(Vector2(x - 85, floor_y - 34), Vector2(x + 85, floor_y - 34), InkArt.INK, 4.0)
	draw_line(Vector2(x - 60, y + 128), Vector2(x + 40, y), InkArt.INK, 5.0)
	draw_line(Vector2(x - 40, y + 128), Vector2(x + 60, y), InkArt.INK, 5.0)


func _shop(x: float, size: float, wall: Color) -> void:
	var neon: Color = NEONS[_rng.randi() % NEONS.size()]
	var top: float = 400.0
	InkArt.box(self, Rect2(x, top, size, BACK_EDGE - top), wall.darkened(0.35), 5.0)
	var shut: bool = _rng.randf() < 0.35
	var glass: Rect2 = Rect2(x + 18, top + 62, size - 150, 108)
	if shut:
		InkArt.box(self, glass, Color(0.36, 0.36, 0.42), 5.0)
		for i: int in 7:
			draw_line(glass.position + Vector2(0, 14 + i * 14), Vector2(glass.end.x, glass.position.y + 14 + i * 14), Color(InkArt.INK, 0.5), 3.0)
		draw_polyline(PackedVector2Array([
			glass.position + Vector2(40, 80), glass.position + Vector2(70, 30), glass.position + Vector2(95, 82), glass.position + Vector2(130, 34), glass.position + Vector2(150, 78),
		]), Color(neon, 0.6), 8.0)
	else:
		InkArt.box(self, glass, neon.lerp(Color(0.95, 0.8, 0.55), 0.55).darkened(0.25), 5.0)
		for i: int in 4:
			var item: float = glass.position.x + glass.size.x * (i + 0.5) / 4.0
			draw_rect(Rect2(item - 17, glass.end.y - 46 - (i % 2) * 18, 34, 46 + (i % 2) * 18), Color(InkArt.INK, 0.45))
		draw_colored_polygon(PackedVector2Array([
			glass.position + Vector2(20, 0), glass.position + Vector2(64, 0), glass.position + Vector2(24, 108), glass.position + Vector2(0, 108), glass.position + Vector2(0, 40),
		]), Color(1, 1, 1, 0.16))
	InkArt.box(self, Rect2(x + size - 112, top + 52, 84, BACK_EDGE - top - 52), wall.darkened(0.55), 5.0)
	draw_circle(Vector2(x + size - 44, top + 142), 5.0, Color(0.85, 0.7, 0.35))
	var board: Rect2 = Rect2(x + 8, top + 6, size - 16, 44)
	InkArt.glow(self, board.get_center(), size * 0.42, Color(neon, 0.22))
	InkArt.box(self, board, Color(0.09, 0.07, 0.13), 4.0)
	var words: String = SIGNS[_rng.randi() % SIGNS.size()]
	var length: float = ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var letters: int = mini(30, int(30.0 * (board.size.x - 24.0) / length))
	InkArt.text(self, board.get_center() + Vector2(0, 12), words, letters, neon.lightened(0.25), 0, board.size.x)
	if _rng.randf() < 0.5:
		for i: int in int((size - 16) / 40.0):
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + 8 + i * 40, top + 50), Vector2(x + 48 + i * 40, top + 50), Vector2(x + 44 + i * 40, top + 78), Vector2(x + 2 + i * 40, top + 78),
			]), Color(0.75, 0.2, 0.24) if i % 2 == 0 else Color(0.88, 0.85, 0.78))


func _yard_wall(x: float, size: float) -> void:
	var walls: Array = WALLS["yard"]
	var wall: Color = walls[_rng.randi() % walls.size()]
	if _rng.randf() < 0.45:
		# Chain-link fence with the city behind it.
		draw_rect(Rect2(x, 420, size, BACK_EDGE - 420), Color(0.1, 0.1, 0.17, 0.85))
		for i: int in int(size / 26.0) + 8:
			var from: float = x + i * 26.0 - 196.0
			draw_line(Vector2(maxf(from, x), 420 + maxf(x - from, 0)), Vector2(minf(from + 196, x + size), minf(616, 420 + x + size - from)), Color(0.55, 0.6, 0.7, 0.45), 2.0)
			draw_line(Vector2(maxf(from, x), 616 - maxf(x - from, 0)), Vector2(minf(from + 196, x + size), maxf(420, 616 - (x + size - from))), Color(0.55, 0.6, 0.7, 0.45), 2.0)
		for i: int in 4:
			InkArt.box(self, Rect2(x + i * size / 3.0 - 6, 400, 12, BACK_EDGE - 400), Color(0.45, 0.48, 0.55), 3.0)
		return
	InkArt.box(self, Rect2(x, 150, size, BACK_EDGE - 150), wall, 6.0)
	for i: int in int(size / 34.0):
		draw_line(Vector2(x + i * 34.0, 156), Vector2(x + i * 34.0, 610), Color(InkArt.INK, 0.28), 5.0)
	InkArt.box(self, Rect2(x + size * 0.2, 330, size * 0.6, BACK_EDGE - 330), wall.lightened(0.1), 5.0)
	for i: int in 8:
		draw_line(Vector2(x + size * 0.2, 360 + i * 32), Vector2(x + size * 0.8, 360 + i * 32), Color(InkArt.INK, 0.5), 4.0)
	InkArt.text(self, Vector2(x + size * 0.5, 300), "DEPOT %d" % (3 + variant % 6), 54, Color(0.9, 0.75, 0.4, 0.8), 0, size)


func _ground() -> void:
	var pavement: Color = Color(0.36, 0.35, 0.43) if theme != "yard" else Color(0.32, 0.31, 0.35)
	var road: Color = Color(0.21, 0.21, 0.28) if theme != "yard" else Color(0.27, 0.26, 0.3)
	draw_rect(Rect2(0, BACK_EDGE, width, 104), pavement)
	draw_line(Vector2(0, BACK_EDGE), Vector2(width, BACK_EDGE), InkArt.INK, 6.0)
	for i: int in int(width / 130.0) + 1:
		draw_line(Vector2(i * 130.0, BACK_EDGE), Vector2(i * 130.0 - 40, 720), Color(InkArt.INK, 0.35), 3.0)
	InkArt.box(self, Rect2(-4, 720, width + 8, 16), pavement.lightened(0.2), 4.0)
	draw_rect(Rect2(0, 736, width, BOTTOM - 736 + 400), road)
	draw_line(Vector2(0, 737), Vector2(width, 737), InkArt.INK, 5.0)
	if theme != "yard":
		for i: int in int(width / 320.0):
			draw_colored_polygon(PackedVector2Array([
				Vector2(i * 320 + 60, 1030), Vector2(i * 320 + 230, 1030), Vector2(i * 320 + 218, 1046), Vector2(i * 320 + 44, 1046),
			]), Color(0.85, 0.75, 0.45, 0.6))
	# Rain on the road mirrors the neon.
	for i: int in 9:
		var at: Vector2 = Vector2(_rng.randf_range(60, width - 60), _rng.randf_range(770, 1040))
		var size: Vector2 = Vector2(_rng.randf_range(50, 150), _rng.randf_range(7, 14))
		var color: Color = NEONS[_rng.randi() % NEONS.size()] if i % 2 == 0 else Color(0.55, 0.6, 0.8)
		draw_colored_polygon(FigureArt._oval(at, size), Color(color, 0.13))
		draw_line(at - Vector2(size.x * 0.6, 0), at + Vector2(size.x * 0.4, 0), Color(1, 1, 1, 0.16), 3.0)
	var drain: Vector2 = Vector2(width * _rng.randf_range(0.4, 0.6), 890)
	draw_colored_polygon(FigureArt._oval(drain, Vector2(56, 17)), InkArt.INK)
	draw_colored_polygon(FigureArt._oval(drain, Vector2(49, 13)), Color(0.32, 0.32, 0.38))


func _lamp(x: float) -> void:
	InkArt.box(self, Rect2(x - 6, 250, 12, 380), Color(0.2, 0.22, 0.28), 4.0)
	InkArt.box(self, Rect2(x - 14, 610, 28, 26), Color(0.2, 0.22, 0.28), 4.0)
	draw_line(Vector2(x, 254), Vector2(x + 66, 240), InkArt.INK, 12.0)
	InkArt.shape(self, PackedVector2Array([Vector2(x + 50, 232), Vector2(x + 108, 232), Vector2(x + 118, 252), Vector2(x + 42, 252)]), Color(0.25, 0.27, 0.33), 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 48, 254), Vector2(x + 112, 254), Vector2(x + 260, 760), Vector2(x - 110, 760)]), Color(1.0, 0.85, 0.5, 0.07))
	InkArt.glow(self, Vector2(x + 80, 256), 80.0, Color(1.0, 0.85, 0.5, 0.55))
	draw_colored_polygon(FigureArt._oval(Vector2(x + 75, 760), Vector2(200, 34)), Color(1.0, 0.85, 0.5, 0.1))
