class_name SafeArea
extends RefCounted
## Finds the part of the viewport that notches and rounded corners do not cover.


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
