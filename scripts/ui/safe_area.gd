class_name SafeArea
extends RefCounted
## Finds the part of the viewport that notches and rounded corners do not cover.


## How large the touch controls should be on this screen. They keep about the size of a thumb: a tablet does not blow them
## up, and a very small phone gets slightly larger ones.
static func get_touch_fit() -> float:
	if not OS.has_feature("mobile"):
		return 1.0
	return fit_for_height(DisplayServer.window_get_size().y / maxf(DisplayServer.screen_get_dpi(), 1.0))


static func fit_for_height(inches: float) -> float:
	if inches > 3.0:
		return maxf(3.0 / inches, 0.65)
	if inches > 0.5 and inches < 2.3:
		return minf(2.3 / inches, 1.12)
	return 1.0


static func get_rect(viewport: Viewport) -> Rect2:
	var full: Rect2 = viewport.get_visible_rect()
	if not OS.has_feature("mobile"):
		return full
	var window: Vector2 = Vector2(DisplayServer.window_get_size())
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or window.y <= 0.0 or not safe.has_area():
		return full
	var scale: Vector2 = full.size / window
	return full.intersection(Rect2(safe.position * scale, safe.size * scale))
