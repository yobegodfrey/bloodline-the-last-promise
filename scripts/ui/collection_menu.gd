class_name CollectionMenu
extends MenuScreen
## Notes found in the levels, and the optional objectives.

var _text: Label
var _entries: Array = []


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
			_entries.append([item, add_button("", _read.bind(item))])
	add_button("Back", close)


func _refresh() -> void:
	var found: int = 0
	for entry: Array in _entries:
		var has_it: bool = entry[0].id in SaveManager.data.collectibles
		found += int(has_it)
		entry[1].text = entry[0].title if has_it else "Not found yet"
	_text.text = "%d of %d notes found." % [found, _entries.size()]


func _read(item: Dictionary) -> void:
	_text.text = item.text if item.id in SaveManager.data.collectibles else "Look away from the main path."
