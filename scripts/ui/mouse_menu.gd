class_name MouseMenu
extends BindingsMenu
## The buttons and the wheel of the mouse. Whatever button is pressed is what is stored, so it does not matter how a system numbers
## the buttons at the side.


func _init() -> void:
	device = InputRemapper.Device.MOUSE
	art = MouseArt.new()


func _title() -> String:
	return "Mouse"


func _get_scene() -> Dictionary:
	return {"share": 0.57, "panel": 760.0, "top": Color(0.24, 0.08, 0.12), "bottom": Color(0.82, 0.4, 0.24), "ray": Color(1.0, 0.85, 0.6, 0.18), "edge": ComicButton.RED, "centre": Vector2(0.28, 0.5)}


func _get_help() -> String:
	return "Choose an action, then press a button or turn the wheel. Its own button clears it."


func _build() -> void:
	add_back()
	for action: StringName in InputRemapper.MOUSE_ACTIONS:
		add_binding(action)
	add_caption("Buttons that a mouse sends as keys can be set on the page for the keyboard.")
	add_reset("Reset mouse")


func _can_take(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed


## Everything can also be done by keys.
func _can_be_empty(_action: StringName) -> bool:
	return true
