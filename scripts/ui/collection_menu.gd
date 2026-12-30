class_name CollectionMenu
extends MenuScreen
## Notes found in the levels. A found one opens again as its comic page.

var _text: Label
var _entries: Array = []
var _reader: NoteReader = NoteReader.new()


func open() -> void:
	_refresh()
	super()


func _title() -> String:
	return "Collection"


func _build() -> void:
	_text = add_label()
	_text.modulate = ACCENT
	_text.custom_minimum_size.y = 110.0
	for level: Dictionary in Campaign.get_levels():
		if not level.has("collectibles"):
			continue
		add_label(level.title)
		for item: Dictionary in level.collectibles:
			_entries.append([item, add_button("", _read.bind(item, level))])
	add_button("Back", close)
	add_child(_reader)


func _refresh() -> void:
	var found: int = 0
	for entry: Array in _entries:
		var has_it: bool = entry[0].id in SaveManager.data.collectibles
		found += int(has_it)
		entry[1].text = entry[0].title if has_it else "Not found yet"
	_text.text = "%d of %d notes found." % [found, _entries.size()]


func _read(item: Dictionary, level: Dictionary) -> void:
	if not item.id in SaveManager.data.collectibles:
		_text.text = "Look away from the main path."
	elif not _reader.is_playing():
		_text.text = item.title
		await _reader.read(item, level.title, level.collectibles.find(item) + 1)
		restore_focus()
