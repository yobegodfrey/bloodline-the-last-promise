class_name CreditsMenu
extends MenuScreen
## Who made the game, what helped, and the licence notices it has to show. The panels roll by on their own until the player
## takes over. Every panel and paragraph can take the focus, so a controller or keyboard can go through all of it.

const LINES_PER_PARAGRAPH: int = 10
const CREATOR: String = "Godfrey Mkandawire"
const PANELS: Array = [
	{"over": "Created by:", "name": CREATOR, "text": ["Creator of Bloodline: The Last Promise"], "tint": Color(0.8, 0.16, 0.16), "height": 430.0, "letters": 112.0, "people": [[&"mabullet", &"determined"]]},
	{"over": "AI development assistance:", "name": "Claude", "text": ["An AI model by Anthropic. It assisted with code, and the code", "draws the pictures and plays the music and sounds."], "tint": Color(0.14, 0.42, 0.46), "height": 270.0, "letters": 58.0, "ink": ComicButton.PAPER, "icon": &"gear"},
	{"over": "Voices:", "name": "Synthetic speech", "text": ["Kokoro-82M (Apache 2.0) and Chatterbox by Resemble AI (MIT).", "Invented for these characters. No actor was recorded or imitated."], "tint": Color(0.42, 0.24, 0.52), "height": 270.0, "letters": 50.0, "ink": ComicButton.PAPER, "people": [[&"nia", &"happy"], [&"dez", &"happy"], [&"butcher", &"angry"]]},
	{"over": "Made with:", "name": "Godot Engine", "text": ["Free and open source. Its notices follow below.", "The lettering of longer texts is Open Sans, which comes with it."], "tint": Color(0.18, 0.34, 0.62), "height": 270.0, "letters": 50.0, "ink": ComicButton.PAPER, "icon": &"pad"},
	{"over": "The story:", "name": "All invented", "text": ["Every character, place and organisation is made up.", "This game is open source under the MIT licence."], "tint": Color(0.86, 0.46, 0.14), "height": 270.0, "letters": 50.0, "ink": ComicButton.PAPER, "icon": &"heart"},
]
## The panels start to roll after a while, in pixels per second.
const ROLL_WAIT: float = 3.0
const ROLL_SPEED: float = 46.0

var _has_notices: bool = false
var _panels: Array[CreditPanel] = []
## Seconds until the panels roll, or INF once the player has taken over.
var _roll_wait: float = INF
var _roll: float = 0.0


func open() -> void:
	super()
	_scroll.scroll_vertical = 0
	_roll = 0.0
	_roll_wait = INF if SettingsManager.get_value(&"reduced_effects") else ROLL_WAIT
	for panel: CreditPanel in _panels:
		panel.replay()


func _process(delta: float) -> void:
	if not visible or _roll_wait == INF:
		return
	_roll_wait -= delta
	if _roll_wait > 0.0:
		return
	_roll += ROLL_SPEED * delta
	_scroll.scroll_vertical = int(_roll)
	# As far as the last panel. The notices are for reading.
	if _roll >= _panels[-1].position.y + _panels[-1].size.y - _scroll.size.y:
		_roll_wait = INF


## Whoever presses, turns or drags anything reads at a pace of their own.
func _input(event: InputEvent) -> void:
	if visible and (event.is_pressed() or event is InputEventScreenDrag or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_roll_wait = INF
	super(event)


func _title() -> String:
	return "Credits"


func _get_scene() -> Dictionary:
	return {"kind": &"wide", "width": 1560.0, "bubble": "Thank you\nfor playing.", "top": Color(0.2, 0.14, 0.32), "bottom": Color(0.9, 0.5, 0.36), "edge": ComicButton.GOLD, "centre": Vector2(0.5, 0.4)}


func _build() -> void:
	for data: Dictionary in PANELS:
		var panel: CreditPanel = CreditPanel.new(data)
		content.add_child(panel)
		_panels.append(panel)
	add_caption("Thank you for playing.")
	_add_paragraph("Bloodline: The Last Promise, created by %s.\nMade with Godot Engine %s" % [CREATOR, Engine.get_version_info().string])
	_add_text(Engine.get_license_text())
	add_button("Show notices of the software inside Godot", _show_notices)
	add_back()


func _show_notices() -> void:
	if _has_notices:
		return
	_has_notices = true
	for component: Dictionary in Engine.get_copyright_info():
		var lines: PackedStringArray = [component.name]
		for part: Dictionary in component.parts:
			for holder: String in part.copyright:
				lines.append("Copyright %s" % holder)
			lines.append("Licence: %s" % part.license)
		_add_text("\n".join(lines))
	var licences: Dictionary = Engine.get_license_info()
	for id: String in licences:
		_add_text("%s\n\n%s" % [id, licences[id]])


func _add_text(text: String) -> void:
	var lines: PackedStringArray = text.split("\n")
	for i: int in range(0, lines.size(), LINES_PER_PARAGRAPH):
		_add_paragraph("\n".join(lines.slice(i, i + LINES_PER_PARAGRAPH)))


func _add_paragraph(text: String) -> void:
	var label: Label = add_label(text)
	label.focus_mode = Control.FOCUS_ALL
	label.add_theme_font_size_override(&"font_size", 26)
	label.focus_entered.connect(func() -> void: label.modulate = ACCENT)
	label.focus_exited.connect(func() -> void: label.modulate = Color.WHITE)
