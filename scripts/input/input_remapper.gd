class_name InputRemapper
extends RefCounted
## Changes InputMap bindings at runtime and converts them to plain data for saving.

const KEYBOARD_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"dodge",
	&"attack_light", &"attack_heavy", &"shoot", &"aim", &"switch_melee", &"switch_ranged",
	&"ghost_fury", &"reload", &"parry", &"interact", &"sprint", &"lock_on", &"pause", &"objectives",
]
## Sticks keep movement and aiming. Chords follow the buttons they are made from.
const PAD_ACTIONS: Array[StringName] = [
	&"jump", &"dodge", &"attack_light", &"attack_heavy", &"shoot", &"aim",
	&"switch_melee", &"switch_ranged", &"sprint", &"lock_on", &"pause", &"objectives",
]


static func is_pad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func get_event(action: StringName, pad: bool) -> InputEvent:
	for event: InputEvent in InputMap.action_get_events(action):
		if is_pad_event(event) == pad:
			return event
	return null


## Assigns the input and swaps with whichever action already used it, so no action is ever
## left without a binding. Returns the action it swapped with, or an empty name.
static func rebind(action: StringName, new_event: InputEvent) -> StringName:
	var pad: bool = is_pad_event(new_event)
	var old_event: InputEvent = get_event(action, pad)
	var clean: InputEvent = from_data(to_data(new_event))
	if old_event == null or clean == null or to_data(old_event) == to_data(clean):
		return &""
	var swapped: StringName = &""
	for other: StringName in KEYBOARD_ACTIONS:
		if _replace(other, clean, old_event):
			swapped = other
			_remember(other)
			break
	if swapped != action:
		_replace(action, old_event, clean)
		_remember(action)
	return swapped


static func restore_defaults() -> void:
	SettingsManager.bindings = {}
	InputMap.load_from_project_settings()


static func apply_saved() -> void:
	for action: Variant in SettingsManager.bindings:
		var stored: Variant = SettingsManager.bindings[action]
		if not InputMap.has_action(action) or not stored is Array:
			continue
		var events: Array[InputEvent] = []
		for data: Variant in stored:
			var event: InputEvent = from_data(data)
			if event != null:
				events.append(event)
		# A damaged entry falls back to the default binding instead of removing it.
		if events.size() == InputMap.action_get_events(action).size():
			_set_events(action, events)


static func to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return {"type": "key", "code": int(code)}
	if event is InputEventJoypadButton:
		return {"type": "button", "code": int(event.button_index)}
	if event is InputEventJoypadMotion:
		return {"type": "axis", "code": int(event.axis), "dir": int(signf(event.axis_value))}
	return {}


static func from_data(data: Variant) -> InputEvent:
	if not data is Dictionary or not data.get("code") is int:
		return null
	var event: InputEvent
	match data.get("type"):
		"key":
			event = InputEventKey.new()
			event.physical_keycode = data.code
		"button":
			event = InputEventJoypadButton.new()
			event.button_index = data.code
		"axis":
			if not data.get("dir") in [-1, 1]:
				return null
			event = InputEventJoypadMotion.new()
			event.axis = data.code
			event.axis_value = data.dir
		_:
			return null
	event.device = -1 # Any device.
	return event


static func _replace(action: StringName, from: InputEvent, to: InputEvent) -> bool:
	var events: Array[InputEvent] = InputMap.action_get_events(action)
	for i: int in events.size():
		if to_data(events[i]) == to_data(from):
			events[i] = to
			_set_events(action, events)
			return true
	return false


static func _set_events(action: StringName, events: Array[InputEvent]) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)


static func _remember(action: StringName) -> void:
	SettingsManager.bindings[String(action)] = InputMap.action_get_events(action).map(to_data)
