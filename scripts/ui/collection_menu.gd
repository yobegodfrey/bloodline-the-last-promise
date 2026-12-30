class_name CollectionMenu
extends MenuScreen
## Notes found in the levels. A found one opens again as its comic page.

var _text: ComicCaption
var _entries: Array = []
var _reader: NoteReader = NoteReader.new()


func open() -> void:
	_refresh()
	super()


func _title() -> String:
	return "Collection"


func _get_scene() -> Dictionary:
	return {
		"actor": &"nia", "mood": &"happy", "size": 176.0, "at": Vector2(0.5, 0.58), "bubble": "I draw everything I see.\nDid you find them?", "voice": &"voice_nia",
		"top": Color(0.98, 0.74, 0.3), "bottom": Color(0.93, 0.42, 0.34), "ray": Color(1.0, 0.95, 0.7, 0.3), "dots": Color(0.6, 0.15, 0.2, 0.3), "edge": ComicButton.GOLD,
	}


func _build() -> void:
	_text = add_caption()
	_text.custom_minimum_size.y = 76.0
	for level: Dictionary in Campaign.get_levels():
		if not level.has("collectibles"):
			continue
		add_heading(level.title)
		var grid: GridContainer = add_grid(3)
		for item: Dictionary in level.collectibles:
			_entries.append([item, add_button("", _read.bind(item, level), grid)])
	add_back()
	add_child(_reader)


func _refresh() -> void:
	var found: int = 0
	for entry: Array in _entries:
		var has_it: bool = entry[0].id in SaveManager.data.collectibles
		found += int(has_it)
		entry[1].text = entry[0].title if has_it else "Not found yet"
		entry[1].is_closed = not has_it
		entry[1].queue_redraw()
	var boxes: int = 0
	var opened: int = 0
	for level: Dictionary in Campaign.get_levels():
		for id: String in Campaign.get_boxes(level.id):
			boxes += 1
			opened += int(id in SaveManager.data.collectibles)
	_text.text = "%d of %d notes found. %d of %d strongboxes opened." % [found, _entries.size(), opened, boxes]


func _read(item: Dictionary, level: Dictionary) -> void:
	if not item.id in SaveManager.data.collectibles:
		_text.text = "Look away from the main path."
	elif not _reader.is_playing():
		_text.text = item.title
		await _reader.read(item, level.title, level.collectibles.find(item) + 1)
		restore_focus()
