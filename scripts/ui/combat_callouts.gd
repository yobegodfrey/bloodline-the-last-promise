class_name CombatCallouts
extends Node2D
## Short comic words over the heads of those they concern: a broken guard, a counter, a parry, somebody losing his temper.

const LIFE: float = 0.75
const MOST: int = 5
const QUOTE_LIFE: float = 1.7
const QUOTE_SIZE: int = 25
const GOOD: Color = Color(0.45, 0.9, 1.0)
const BAD: Color = Color(1.0, 0.36, 0.2)
const GOLD: Color = Color(1.0, 0.82, 0.3)

var ink: InkBatch = InkBatch.new()

## Each is [word, place, colour, age].
var _words: Array[Array] = []
## The same for what is said, with whether Mabullet said it.
var _quotes: Array = []


func _ready() -> void:
	z_index = 58
	set_process(false)


func watch(player: Player, director: EncounterDirector) -> void:
	player.combat.evaded.connect(func(result: Hurtbox.Result, _hit: HitData) -> void:
		if result == Hurtbox.Result.PARRIED:
			say("PARRY!", player.global_position + Vector2(0, -250.0 - player.height), GOLD))
	player.combat.bullet_dodged.connect(func(_at: Vector2, is_perfect: bool) -> void:
		if is_perfect:
			say("PERFECT!", player.global_position + Vector2(0, -230.0 - player.height), GOOD))
	director.enemy_spawned.connect(func(enemy: Enemy) -> void:
		enemy.called_out.connect(func(word: String, is_threat: bool) -> void:
			say(word, enemy.global_position + Vector2(0, -290.0 * enemy.data.size - enemy.height), BAD if is_threat else GOOD)))


func say(word: String, at: Vector2, color: Color) -> void:
	if SettingsManager.get_value(&"reduced_effects"):
		return
	# The same word at the same place says nothing new.
	for entry: Array in _words:
		if entry[0] == word and entry[1].distance_to(at) < 160.0:
			return
	_words.append([word, at, color, 0.0])
	if _words.size() > MOST:
		_words.pop_front()
	set_process(true)


## What somebody says in a fight, small and in quotes, for those who cannot hear it.
func quote(words: String, at: Vector2, is_player: bool) -> void:
	_quotes = _quotes.filter(func(entry: Array) -> bool: return entry[4] != is_player)
	_quotes.append([words, at + Vector2(0.0, -46.0), InkArt.INK if is_player else BAD.darkened(0.45), 0.0, is_player])
	set_process(true)


func _process(delta: float) -> void:
	for entry: Array in _quotes:
		entry[3] += delta
	_quotes = _quotes.filter(func(entry: Array) -> bool: return entry[3] < QUOTE_LIFE)
	for entry: Array in _words:
		entry[3] += delta
	_words = _words.filter(func(entry: Array) -> bool: return entry[3] < LIFE)
	queue_redraw()
	if _words.is_empty() and _quotes.is_empty():
		set_process(false)


func _draw() -> void:
	ink.begin(self)
	for entry: Array in _quotes:
		_paint_quote(entry)
	for entry: Array in _words:
		_paint(entry)
	ink.flush()


func _paint_quote(entry: Array) -> void:
	var fade: float = minf(minf(entry[3] * 9.0, (QUOTE_LIFE - entry[3]) * 4.0), 1.0)
	var half: float = ThemeDB.fallback_font.get_string_size(entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, QUOTE_SIZE).x * 0.5 + 16.0
	# A torn strip in the same place comes first.
	var lift: float = 0.0
	for word: Array in _words:
		if absf(word[1].x - entry[1].x) < 260.0 and absf(word[1].y - entry[1].y) < 110.0:
			lift = maxf(lift, entry[1].y - word[1].y + 78.0 + 34.0 * word[3] / LIFE)
	ink.draw_set_transform_matrix(Transform2D(0.0, to_local(entry[1]) - Vector2(0.0, lift)))
	for layer: Array in [[4.0, entry[2]], [0.0, Color(0.97, 0.95, 0.88)]]:
		var grow: float = layer[0]
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-half - grow, -20 - grow), Vector2(half + grow, -20 - grow), Vector2(half + grow, 20 + grow), Vector2(10 + grow, 20 + grow), Vector2(0, 36 + grow * 1.6), Vector2(-10 - grow, 20 + grow), Vector2(-half - grow, 20 + grow)]), Color(layer[1], fade))
	ink.draw_string(ThemeDB.fallback_font, Vector2(-half + 16.0, 9), entry[0], HORIZONTAL_ALIGNMENT_LEFT, -1, QUOTE_SIZE, Color(InkArt.INK, fade))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint(entry: Array) -> void:
	var share: float = entry[3] / LIFE
	var pop: float = 1.0 + 0.6 * maxf(1.0 - share * 7.0, 0.0)
	var fade: float = minf((1.0 - share) * 4.0, 1.0)
	var word: String = entry[0]
	var half: float = InkArt.get_title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x * 0.5 + 26.0
	var place: Transform2D = Transform2D(-0.09, Vector2(pop, pop), 0.0, to_local(entry[1]) + Vector2(0, -34.0 * share))
	ink.draw_set_transform_matrix(place)
	# A torn strip, jagged at both ends.
	for layer: Array in [[7.0, InkArt.INK], [0.0, entry[2]]]:
		var grow: float = layer[0]
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(-half - grow, -25 - grow), Vector2(half + grow, -29 - grow), Vector2(half - 13 + grow, -9), Vector2(half + 9 + grow, 3), Vector2(half - 9 + grow, 23 + grow),
			Vector2(-half - grow, 27 + grow), Vector2(-half + 12 - grow, 9), Vector2(-half - 11 - grow, -3),
		]), Color(layer[1], fade))
	InkArt.text(ink, Vector2(0, 14), word, 40, Color(1.0, 0.98, 0.9, fade), 10, 600.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
