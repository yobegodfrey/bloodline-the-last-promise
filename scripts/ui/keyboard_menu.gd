class_name KeyboardMenu
extends BindingsMenu
## The keys of every action. Some have a second one, which suits a hand that rests on W, A, S and D beside a mouse.

const GROUPS: Array = [
	["Moving", [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"dodge"]],
	["Fighting", [&"attack_light", &"attack_heavy", &"parry", &"ghost_fury", &"lock_on"]],
	["Weapons", [&"blade_1", &"blade_2", &"blade_3", &"blade_4", &"switch_melee", &"switch_melee_back", &"shoot", &"aim", &"reload", &"switch_ranged"]],
	["Other", [&"interact", &"objectives", &"pause"]],
]
const SECOND: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"dodge", &"shoot", &"aim"]


func _init() -> void:
	device = InputRemapper.Device.KEYBOARD
	art = KeyboardArt.new()


func _title() -> String:
	return "Keyboard"


func _get_scene() -> Dictionary:
	return {"share": 0.57, "panel": 760.0, "top": Color(0.08, 0.12, 0.28), "bottom": Color(0.32, 0.42, 0.72), "ray": Color(0.8, 0.9, 1.0, 0.16), "edge": Color(0.36, 0.56, 0.9), "centre": Vector2(0.28, 0.5)}


func _get_help() -> String:
	return "Choose an action, then press its new key.\nEsc cancels."


func _build() -> void:
	add_back()
	for group: Array in GROUPS:
		add_heading(group[0])
		for action: StringName in group[1]:
			add_binding(action)
			if action in SECOND:
				add_binding(action, 1)
	add_caption("Menus always listen to the arrow keys, Enter or Space to confirm, and Esc to go back.")
	add_reset("Reset keyboard")


func _can_take(event: InputEvent) -> bool:
	return event.is_pressed() and not event.is_echo()


## Only what other keys do as well.
func _can_be_empty(action: StringName) -> bool:
	return action == &"switch_melee_back" or InputRemapper.get_events(action, device).size() > 1
