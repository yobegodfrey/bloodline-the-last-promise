class_name CreditsMenu
extends MenuScreen
## Credits and the licence notices the game must show. Every paragraph can take focus, so a controller
## or keyboard can scroll through all of it.

const LINES_PER_PARAGRAPH: int = 10

var _has_notices: bool = false


func _title() -> String:
	return "Credits"


func _get_scene() -> Dictionary:
	return {"doodle": "family", "bubble": "Thank you\nfor playing.", "top": Color(0.2, 0.14, 0.32), "bottom": Color(0.9, 0.5, 0.36), "edge": ComicButton.GOLD, "at": Vector2(0.45, 0.5)}


func _build() -> void:
	_add_paragraph("BLOODLINE: THE LAST PROMISE\nAn original game. All characters, places and organisations are invented.")
	_add_paragraph("Art, music and sound effects were generated for this game by its own code, written with Claude, an AI model by Anthropic.")
	_add_paragraph("The voices are synthetic. No actor was recorded or imitated. They were invented for these characters and spoken by two open models: Kokoro-82M (Apache 2.0) and Chatterbox by Resemble AI (MIT).")
	_add_paragraph("This game is open source under the MIT licence.")
	_add_paragraph("Made with Godot Engine %s" % Engine.get_version_info().string)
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
