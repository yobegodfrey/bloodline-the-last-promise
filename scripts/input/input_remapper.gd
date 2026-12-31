class_name InputRemapper
extends RefCounted
## Changes InputMap bindings at runtime and converts them to plain data for saving. An action can have keys, mouse buttons and
## controller buttons side by side; each kind of device is changed, saved and reset on its own.

enum Device { KEYBOARD, MOUSE, PAD }

const KEYBOARD_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"dodge",
	&"attack_light", &"attack_heavy", &"parry", &"shoot", &"aim", &"reload", &"blade_1", &"blade_2", &"blade_3", &"blade_4",
	&"switch_melee", &"switch_melee_back", &"switch_ranged", &"ghost_fury", &"interact", &"lock_on", &"pause", &"objectives",
]
## Moving needs keys: a mouse has no four directions to hold.
const MOUSE_ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"interact", &"switch_melee", &"switch_melee_back", &"switch_ranged",
	&"shoot", &"aim", &"dodge", &"parry", &"jump", &"reload", &"ghost_fury", &"lock_on",
]
## Sticks and D-pad keep movement and aiming. The last four follow the chords of InputPrompts until they get a button of their own.
const PAD_ACTIONS: Array[StringName] = [
	&"jump", &"dodge", &"attack_light", &"attack_heavy", &"shoot", &"aim",
	&"switch_melee_back", &"switch_melee", &"lock_on", &"objectives", &"pause",
	&"ghost_fury", &"parry", &"reload", &"switch_ranged",
]
const PAD_FIXED: Array[JoyButton] = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_GUIDE]
const NAMES: Dictionary = {
	&"move_left": "Move left", &"move_right": "Move right", &"move_up": "Up", &"move_down": "Down", &"jump": "Jump", &"dodge": "Dodge and roll",
	&"attack_light": "Light attack", &"attack_heavy": "Heavy attack", &"parry": "Parry", &"shoot": "Fire gun", &"aim": "Aim gun", &"reload": "Reload",
	&"blade_1": "Primary weapon 1", &"blade_2": "Primary weapon 2", &"blade_3": "Primary weapon 3", &"blade_4": "Primary weapon 4",
	&"switch_melee": "Next primary", &"switch_melee_back": "Previous primary", &"switch_ranged": "Next gun",
	&"ghost_fury": "Ghost Fury", &"interact": "Interact", &"lock_on": "Lock on", &"pause": "Pause", &"objectives": "Objective",
}
## Bindings before version 0.19.0 that have become others since. Whoever never changed them gets the new ones.
const OLD_KEYS: Dictionary = {"switch_melee": KEY_1, "switch_ranged": KEY_2}
const OLD_PAD: Dictionary = {"switch_ranged": JOY_BUTTON_LEFT_SHOULDER}
## For an action whose new default key is already in use for something else in old settings.
const SPARE_KEYS: Array[Key] = [KEY_X, KEY_Z, KEY_T, KEY_B, KEY_N, KEY_M, KEY_O, KEY_P, KEY_H, KEY_Y]
const SECTION_NAMES: Dictionary = {Device.KEYBOARD: "key", Device.MOUSE: "mouse", Device.PAD: "pad"}


static func is_pad_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func get_device(event: InputEvent) -> Device:
	if is_pad_event(event):
		return Device.PAD
	return Device.MOUSE if event is InputEventMouseButton else Device.KEYBOARD


static func get_actions(device: Device) -> Array[StringName]:
	return [KEYBOARD_ACTIONS, MOUSE_ACTIONS, PAD_ACTIONS][device]


## Everything of one kind that triggers an action, the most important first.
static func get_events(action: StringName, device: Device) -> Array[InputEvent]:
	return InputMap.action_get_events(action).filter(func(event: InputEvent) -> bool: return get_device(event) == device)


## The first key or controller input of an action, or null.
static func get_event(action: StringName, pad: bool) -> InputEvent:
	var events: Array[InputEvent] = get_events(action, Device.PAD if pad else Device.KEYBOARD)
	return null if events.is_empty() else events[0]


## The action that already uses this input, or an empty name.
static func find_owner(event: InputEvent) -> StringName:
	var wanted: Dictionary = to_data(event)
	for action: StringName in KEYBOARD_ACTIONS:
		if InputMap.action_get_events(action).any(func(other: InputEvent) -> bool: return to_data(other) == wanted):
			return action
	return &""


## Assigns the input. Whichever action used it before takes the old one in exchange, or loses it when there was none.
## `slot` is 1 for the second key of an action. Returns the action it was taken from, or an empty name.
static func rebind(action: StringName, new_event: InputEvent, slot: int = 0) -> StringName:
	var device: Device = get_device(new_event)
	var clean: InputEvent = from_data(to_data(new_event))
	if clean == null:
		return &""
	var events: Array[InputEvent] = get_events(action, device)
	var old_event: InputEvent = events[slot] if slot < events.size() else null
	if old_event != null and to_data(old_event) == to_data(clean):
		return &""
	var owner: StringName = find_owner(clean)
	if owner == action:
		# Its own second key: the two change places.
		if old_event != null:
			events.sort_custom(func(a: InputEvent, _b: InputEvent) -> bool: return to_data(a) == to_data(clean))
			_set_device_events(action, device, events)
			_remember(action)
		return owner
	if owner != &"":
		_replace(owner, clean, old_event)
		_remember(owner)
	_replace(action, old_event, clean)
	_remember(action)
	return owner


static func unbind(action: StringName, event: InputEvent) -> void:
	_replace(action, event, null)
	_remember(action)


static func restore_defaults() -> void:
	SettingsManager.bindings = {}
	InputMap.load_from_project_settings()


## Forgets what was changed for one kind of device only.
static func restore_device(device: Device) -> void:
	var kept: Dictionary = {}
	for action: String in SettingsManager.bindings:
		var stored: Variant = SettingsManager.bindings[action]
		if stored is Dictionary:
			stored = stored.duplicate()
			stored.erase(SECTION_NAMES[device])
			if not stored.is_empty():
				kept[action] = stored
	SettingsManager.bindings = kept
	InputMap.load_from_project_settings()
	apply_saved()


## Puts saved bindings over the defaults. A damaged entry keeps its default. Settings of older versions are understood.
static func apply_saved() -> void:
	var clean: Dictionary = {}
	for action: Variant in SettingsManager.bindings:
		if not (action is String or action is StringName) or not StringName(action) in KEYBOARD_ACTIONS:
			continue
		var stored: Variant = SettingsManager.bindings[action]
		if stored is Array:
			stored = _read_old(String(action), stored)
		if not stored is Dictionary:
			continue
		for device: Device in SECTION_NAMES:
			var events: Variant = _read_events(stored.get(SECTION_NAMES[device]), device)
			if events == null:
				stored.erase(SECTION_NAMES[device])
			else:
				_set_device_events(action, device, events)
		if not stored.is_empty():
			clean[String(action)] = stored
	SettingsManager.bindings = clean
	_settle()


static func to_data(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		return {"type": "key", "code": int(code)}
	if event is InputEventMouseButton:
		return {"type": "mouse", "code": int(event.button_index)}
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
		"mouse":
			if data.code < 1:
				return null
			event = InputEventMouseButton.new()
			event.button_index = data.code
			# Only real mice. The clicks that Android makes from touches come from another device.
			event.device = InputEvent.DEVICE_ID_MOUSE
			return event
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


## Until version 0.18.0 an action was saved as one list of all its keys and pad inputs, and nothing could be without one.
static func _read_old(action: String, list: Array) -> Dictionary:
	var result: Dictionary = {}
	for data: Variant in list:
		var event: InputEvent = from_data(data)
		if event == null:
			return {}
		var section: String = SECTION_NAMES[get_device(event)]
		result[section] = result.get(section, []) + [data]
	if result.get("key", []) == [{"type": "key", "code": int(OLD_KEYS.get(action, 0))}]:
		result.erase("key")
	if result.get("pad", []) == [{"type": "button", "code": int(OLD_PAD.get(action, -1))}]:
		result.erase("pad")
	# What has been added since stays, such as the second key for dodging.
	var defaults: Array[InputEvent] = get_events(action, Device.KEYBOARD)
	if result.has("key") and result.key.size() < defaults.size():
		result.key += defaults.slice(result.key.size()).map(to_data)
	return result


## The events of a saved list, or null when there is none or it is damaged.
static func _read_events(list: Variant, device: Device) -> Variant:
	if not list is Array:
		return null
	var events: Array[InputEvent] = []
	for data: Variant in list:
		var event: InputEvent = from_data(data)
		if event == null or get_device(event) != device:
			return null
		events.append(event)
	return events


## Nothing may do two things at once. What the player chose wins over a default.
static func _settle() -> void:
	var order: Array[StringName] = KEYBOARD_ACTIONS.duplicate()
	order.sort_custom(func(a: StringName, b: StringName) -> bool:
		var is_first: bool = SettingsManager.bindings.has(String(a))
		return is_first and not SettingsManager.bindings.has(String(b)))
	var used: Dictionary = {}
	for action: StringName in order:
		for event: InputEvent in InputMap.action_get_events(action):
			var data: Dictionary = to_data(event)
			if used.has(data):
				_replace(action, event, null)
			else:
				used[data] = action
	for action: StringName in KEYBOARD_ACTIONS:
		if action == &"switch_melee_back" or not get_events(action, Device.KEYBOARD).is_empty() or SettingsManager.bindings.get(String(action), {}).has("key"):
			continue
		for code: Key in SPARE_KEYS:
			var data: Dictionary = {"type": "key", "code": int(code)}
			if not used.has(data):
				used[data] = action
				_replace(action, null, from_data(data))
				break


## Puts `to` in the place of `from`. Without `from` it is added, without `to` something is taken away.
static func _replace(action: StringName, from: InputEvent, to: InputEvent) -> void:
	var device: Device = get_device(from if from != null else to)
	var events: Array[InputEvent] = get_events(action, device)
	var at: int = -1
	for i: int in events.size():
		if from != null and to_data(events[i]) == to_data(from):
			at = i
	if at >= 0:
		events.remove_at(at)
	if to != null:
		events.insert(at if at >= 0 else events.size(), to)
	_set_device_events(action, device, events)


static func _set_device_events(action: StringName, device: Device, events: Array[InputEvent]) -> void:
	var all: Array[InputEvent] = []
	for kind: Device in SECTION_NAMES:
		all.append_array(events if kind == device else get_events(action, kind))
	InputMap.action_erase_events(action)
	for event: InputEvent in all:
		InputMap.action_add_event(action, event)


static func _remember(action: StringName) -> void:
	var stored: Dictionary = {}
	var defaults: Array = ProjectSettings.get_setting("input/%s" % action).events.map(to_data)
	for device: Device in SECTION_NAMES:
		var now: Array = get_events(action, device).map(to_data)
		if now != defaults.filter(func(data: Dictionary) -> bool: return get_device(from_data(data)) == device):
			stored[SECTION_NAMES[device]] = now
	if stored.is_empty():
		SettingsManager.bindings.erase(String(action))
	else:
		SettingsManager.bindings[String(action)] = stored
