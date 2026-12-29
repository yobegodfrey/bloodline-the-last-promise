extends SceneTree
## Composes all music from scratch, without samples. Run from the project folder, with a few themes at a time:
## Godot --headless --path . --script res://tools/generate_audio.gd -- <theme> ...
## Themes: home sorrow ending menu victory, and every key of THEMES. Sound effects: generate_effects.gd.

const Synth: GDScript = preload("res://tools/audio_synth.gd")
## Average level of each layer. The driving layer stands above the calm one, so a fight lifts the whole game.
const CALM_DB: float = -12.5
const DRIVE_DB: float = -11.0
const FULL_DB: float = -10.5
## Mabullet and Nia's melody, in semitones above the root, with beats. It returns in every theme.
const PROMISE: Array = [[0, 1.0], [7, 1.0], [10, 1.5], [8, 0.5], [7, 2.0], [3, 1.0], [5, 1.0], [7, 3.0], [2, 1.0], [3, 2.0], [0, 2.0]]
## Dusty rock for a man with nothing left to lose: one theme per level, described by numbers. Steps are sixteenths.
## roots: bass note of each bar. lick: [step in two bars, semitones above the root, steps long], played by `voice`.
## chug: short muted guitar. hits: open chords. perc: hand drums or metal under the calm layer.
const THEMES: Dictionary = {
	# Swagger on wet asphalt.
	"street": {
		"bpm": 104.0, "roots": [38, 38, 41, 36, 38, 38, 34, 33], "voice": &"twang", "bass": [0, 3, 6, 10, 12],
		"lick": [[0, 12, 3], [3, 15, 3], [6, 17, 2], [8, 18, 1], [9, 17, 3], [12, 15, 4], [16, 12, 3], [19, 10, 3], [22, 12, 6]],
		"kick": [0, 3, 10], "snare": [4, 12], "hats": 2, "chug": [0, 2, 3, 6, 8, 10, 11, 14], "hits": [0, 6], "perc": [&"bongo", &"bongo_low"], "lead": &"whistle",
	},
	# Restless, half-time, under the railway.
	"rails": {
		"bpm": 96.0, "roots": [40, 40, 43, 38, 40, 40, 36, 35], "voice": &"twang", "bass": [0, 6, 8, 14],
		"lick": [[0, 12, 6], [6, 15, 2], [8, 19, 8], [18, 17, 2], [20, 15, 2], [22, 13, 2], [24, 12, 8]],
		"kick": [0, 7, 10], "snare": [8], "hats": 2, "chug": [0, 1, 3, 4, 6, 10, 11, 13, 14], "hits": [0, 8], "perc": [&"anvil", &"shaker"], "lead": &"whistle", "swing": 0.02,
	},
	# Sparse and watchful.
	"warehouse": {
		"bpm": 90.0, "roots": [36, 36, 37, 36, 36, 36, 32, 31], "voice": &"nylon", "bass": [0, 7, 8],
		"lick": [[0, 24, 2], [4, 25, 2], [6, 24, 2], [10, 19, 4], [16, 24, 2], [20, 27, 2], [22, 25, 2], [26, 24, 6]],
		"kick": [0, 6, 8], "snare": [4, 12], "hats": 2, "chug": [0, 2, 3, 8, 10, 11], "hits": [0, 7], "perc": [&"shaker", &"bongo_low"], "lead": &"twang",
	},
	# A stamping crowd.
	"club": {
		"bpm": 118.0, "roots": [41, 41, 41, 44, 41, 41, 39, 36], "voice": &"brass", "bass": [0, 3, 6, 8, 11, 14],
		"lick": [[0, 12, 2], [3, 12, 1], [4, 15, 2], [8, 17, 2], [11, 18, 1], [12, 17, 3], [16, 12, 2], [19, 12, 1], [20, 10, 2], [24, 12, 6]],
		"kick": [0, 4, 8, 12], "snare": [4, 12], "hats": 2, "chug": [0, 1, 3, 6, 8, 9, 11, 14], "hits": [0, 4, 11], "perc": [&"clap", &"tom"], "lead": &"lead", "tom": [2, 6, 10, 14],
	},
	# Machines keep the time.
	"industry": {
		"bpm": 124.0, "roots": [38, 38, 38, 36, 38, 38, 41, 33], "voice": &"twang", "bass": [0, 2, 4, 6, 8, 10, 12, 14],
		"lick": [[0, 12, 2], [2, 13, 2], [4, 12, 2], [8, 8, 2], [10, 12, 4], [16, 12, 2], [18, 13, 2], [20, 15, 2], [22, 13, 2], [24, 12, 6]],
		"kick": [0, 4, 8, 12], "snare": [4, 12], "hats": 4, "chug": [0, 1, 2, 4, 5, 6, 8, 9, 10, 12, 13, 14], "hits": [0, 12], "perc": [&"anvil", &"tom"], "lead": &"lead",
	},
	# Quiet offices and a lie in the files.
	"hideout": {
		"bpm": 106.0, "roots": [43, 43, 39, 39, 36, 36, 38, 38], "voice": &"nylon", "bass": [0, 4, 7, 12],
		"lick": [[0, 12, 2], [2, 15, 2], [4, 19, 2], [6, 18, 2], [8, 15, 4], [14, 14, 2], [16, 12, 2], [18, 15, 2], [20, 14, 2], [22, 11, 2], [24, 12, 6]],
		"kick": [0, 6, 10], "snare": [4, 12], "hats": 2, "chug": [0, 3, 4, 7, 10, 11, 14], "hits": [0, 10], "perc": [&"bongo", &"shaker"], "lead": &"whistle",
	},
	# High up and exposed.
	"rooftops": {
		"bpm": 138.0, "roots": [45, 45, 41, 43, 45, 45, 48, 40], "voice": &"twang", "bass": [0, 2, 4, 6, 8, 10, 12, 14],
		"lick": [[0, 12, 1], [1, 15, 1], [2, 19, 2], [4, 12, 1], [5, 15, 1], [6, 20, 2], [8, 19, 4], [14, 17, 2], [16, 15, 2], [18, 17, 2], [20, 15, 2], [22, 14, 2], [24, 12, 6]],
		"kick": [0, 2, 6, 8, 10], "snare": [4, 12], "hats": 4, "chug": [0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15], "hits": [0, 8], "perc": [&"bongo", &"bongo_low"], "lead": &"lead",
	},
	# Heavy swell.
	"docks": {
		"bpm": 96.0, "roots": [35, 35, 35, 38, 33, 33, 35, 30], "voice": &"brass", "bass": [0, 4, 7, 10],
		"lick": [[0, 12, 4], [6, 12, 2], [8, 15, 4], [12, 14, 4], [16, 12, 4], [22, 7, 2], [24, 12, 8]],
		"kick": [0, 3, 8, 11], "snare": [4, 12], "hats": 2, "chug": [0, 3, 6, 8, 11, 14], "hits": [0, 8], "perc": [&"tom", &"anvil"], "lead": &"lead", "tom": [10, 13, 14], "swing": 0.05,
	},
	# Swagger with a crooked smile.
	"casino": {
		"bpm": 136.0, "roots": [36, 41, 36, 43, 44, 41, 38, 43], "voice": &"brass", "bass": [0, 4, 8, 12],
		"lick": [[2, 12, 1], [3, 15, 1], [4, 16, 2], [8, 19, 2], [11, 21, 1], [12, 19, 3], [18, 18, 1], [19, 17, 1], [20, 15, 2], [24, 12, 4]],
		"kick": [0, 6, 8], "snare": [4, 12], "hats": 2, "chug": [0, 4, 6, 8, 12, 14], "hits": [2, 10], "perc": [&"clap", &"shaker"], "lead": &"twang", "swing": 0.07,
	},
	# Marching.
	"fortress": {
		"bpm": 108.0, "roots": [34, 34, 34, 34, 37, 37, 33, 33], "voice": &"brass", "bass": [0, 2, 3, 8, 10, 11],
		"lick": [[0, 12, 6], [6, 13, 2], [8, 12, 8], [16, 15, 6], [22, 13, 2], [24, 12, 8]],
		"kick": [0, 2, 8, 10], "snare": [4, 6, 7, 12, 14], "hats": 2, "chug": [0, 1, 2, 3, 6, 8, 9, 10, 11, 14], "hits": [0, 6], "perc": [&"tom", &"tom_high"], "lead": &"lead", "tom": [7, 15],
	},
	# An old friendship in a minor key.
	"betrayal": {
		"bpm": 92.0, "roots": [38, 36, 34, 33, 38, 36, 31, 33], "voice": &"nylon", "bass": [0, 6, 8, 14],
		"lick": [[0, 12, 2], [2, 19, 2], [4, 24, 2], [6, 22, 2], [8, 19, 4], [12, 15, 4], [16, 14, 2], [18, 15, 2], [20, 19, 4], [24, 14, 4], [28, 12, 4]],
		"kick": [0, 3, 8, 11], "snare": [4, 12], "hats": 4, "chug": [0, 3, 6, 8, 11, 14], "hits": [0, 8], "perc": [&"bongo_low", &"shaker"], "lead": &"whistle",
	},
	# Everything returns at once.
	"finale": {
		"bpm": 128.0, "roots": [38, 34, 41, 36, 38, 34, 31, 33], "voice": &"twang", "bass": [0, 3, 6, 8, 11, 14],
		"lick": [[0, 12, 3], [3, 19, 3], [6, 22, 3], [9, 20, 1], [10, 19, 6], [16, 15, 3], [19, 17, 3], [22, 19, 8]],
		"kick": [0, 6, 8, 14], "snare": [4, 12], "hats": 4, "chug": [0, 1, 3, 4, 6, 8, 9, 11, 12, 14], "hits": [0, 6, 12], "perc": [&"tom", &"clap"], "lead": &"lead",
	},
	# On foot behind a van, with no time to think.
	"chase": {
		"bpm": 150.0, "roots": [38, 38, 41, 36, 38, 38, 34, 33], "voice": &"twang", "bass": [0, 2, 4, 6, 8, 10, 12, 14], "full": true,
		"lick": [[0, 12, 1], [1, 12, 1], [2, 15, 2], [4, 12, 1], [5, 12, 1], [6, 17, 2], [8, 18, 2], [10, 17, 2], [12, 15, 4], [16, 12, 1], [17, 12, 1], [18, 10, 2], [20, 12, 8]],
		"kick": [0, 2, 6, 8, 10], "snare": [4, 12], "hats": 4, "chug": [0, 2, 3, 4, 6, 7, 8, 10, 11, 12, 14, 15], "hits": [0], "perc": [&"bongo", &"tom"], "lead": &"lead",
	},
	# Every ordinary boss: a low riff with a sour note in it.
	"boss": {
		"bpm": 116.0, "roots": [38, 38, 39, 39, 38, 38, 37, 37], "voice": &"brass", "bass": [0, 3, 6, 8, 11, 14], "band": true,
		"lick": [[0, 12, 3], [3, 13, 3], [6, 12, 2], [8, 18, 4], [12, 17, 4], [16, 12, 3], [19, 13, 3], [22, 15, 2], [24, 13, 8]],
		"kick": [0, 3, 6, 8, 11], "snare": [4, 12], "hats": 2, "chug": [0, 1, 3, 4, 6, 8, 9, 11, 12, 14], "hits": [0, 6], "perc": [&"tom", &"anvil"], "lead": &"lead", "tom": [7, 14, 15],
	},
	# Don Alessandro.
	"final_boss": {
		"bpm": 126.0, "roots": [38, 38, 39, 39, 34, 34, 33, 37], "voice": &"brass", "bass": [0, 2, 3, 6, 8, 10, 11, 14], "band": true,
		"lick": [[0, 12, 2], [2, 15, 2], [4, 18, 4], [8, 17, 2], [10, 15, 2], [12, 13, 4], [16, 12, 2], [18, 15, 2], [20, 19, 4], [24, 18, 8]],
		"kick": [0, 2, 3, 6, 8, 10, 11, 14], "snare": [4, 12], "hats": 4, "chug": [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 12, 14, 15], "hits": [0, 4, 11], "perc": [&"tom", &"tom_high"], "lead": &"lead", "tom": [6, 7, 14, 15],
	},
}

var s: RefCounted = Synth.new()


func _initialize() -> void:
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for part: String in ["home", "sorrow", "victory", "ending", "menu"]:
		if wanted.is_empty() or part in wanted:
			s.rng.seed = hash(part)
			call("_make_" + part)
	for id: String in THEMES:
		if wanted.is_empty() or id in wanted:
			s.rng.seed = hash(id)
			_make_theme(id, THEMES[id])
	quit()


func _finish(id: String, room: float, loudness: float, loops: bool = true) -> void:
	s.add_room(room, 0.55, loops)
	s.master(loudness)
	if not loops:
		var fade: int = s.rate
		for i: int in fade:
			s.left[s.frames - 1 - i] *= float(i) / fade
			s.right[s.frames - 1 - i] *= float(i) / fade
	s.save("res://assets/music/%s.res" % id, loops, true)


func _promise(at: float, root: int, voice: StringName, volume: float, stretch: float = 1.0, pan: float = 0.0) -> void:
	for part: Array in PROMISE:
		s.note(at, part[1] * stretch * 0.96, root + part[0], voice, volume, pan)
		# A slap echo behind it.
		s.note(at + 0.375, part[1] * stretch * 0.96, root + part[0], voice, volume * 0.22, -0.6)
		at += part[1] * stretch


# --- Level themes: sixteen bars in two layers of the same length

func _make_theme(id: String, spec: Dictionary) -> void:
	const BARS: int = 16
	s.begin(spec.bpm, BARS * 4)
	for bar: int in BARS:
		_play_calm(bar, spec)
		if spec.has("band") or spec.has("full"):
			_play_drums(bar, spec, 1.0)
			_play_guitars(bar, spec, 1.0)
	if spec.has("full"):
		for bar: int in range(8, BARS):
			_play_horns(bar, spec)
		_promise(32.0, _fit(spec.roots[0], 62), spec.lead, 0.4, 2.0)
	elif not spec.has("band"):
		_promise(32.0, _fit(spec.roots[0], 62 if spec.lead != &"whistle" else 74), spec.lead if spec.lead != &"lead" else &"twang", 0.5, 2.0, 0.15)
	_finish(id + "_calm", 0.5, FULL_DB if spec.has("band") or spec.has("full") else CALM_DB)
	if spec.has("full"):
		return
	s.begin(spec.bpm, BARS * 4)
	for bar: int in BARS:
		if spec.has("band"):
			# The boss is angry: double time, and the horns come in.
			for i: int in 16:
				s.hit(_step(bar, i, spec), &"kick" if i % 2 == 1 else &"tom_high", 0.34)
			_play_horns(bar, spec)
		else:
			_play_drums(bar, spec, 1.0)
			_play_guitars(bar, spec, 1.0)
			if bar % 8 >= 4:
				_play_horns(bar, spec)
	if spec.has("band"):
		_promise(0.0, _fit(spec.roots[0], 62), spec.lead, 0.5, 2.0)
	_promise(32.0, _fit(spec.roots[0], 62), &"lead", 0.42, 2.0, -0.1)
	_finish(id + "_drive", 0.3, DRIVE_DB)


## The bar's position of a sixteenth, with every second one a little late where a theme swings.
func _step(bar: int, step: int, spec: Dictionary) -> float:
	return bar * 4.0 + step * 0.25 + (float(spec.get("swing", 0.0)) if step % 2 == 1 else 0.0)


## Moves a root by octaves until it lies just below `near`.
func _fit(root: int, near: int) -> int:
	while root + 12 <= near:
		root += 12
	return root


func _play_calm(bar: int, spec: Dictionary) -> void:
	var root: int = spec.roots[bar % 8]
	for i: int in spec.bass.size():
		var step: int = spec.bass[i]
		var next: int = spec.bass[i + 1] if i + 1 < spec.bass.size() else 16
		# The last note of every second bar walks to the next one.
		var walks: bool = bar % 2 == 1 and i == spec.bass.size() - 1
		s.note(_step(bar, step, spec), (next - step) * 0.23, root + (7 if walks else 0), &"bass", 0.62)
	for tone: int in [12, 19]:
		s.note(bar * 4.0, 4.0, root + tone, &"strings", 0.18, -0.5 if tone == 12 else 0.5)
	for part: Array in spec.lick:
		if int(part[0]) / 16 == bar % 2:
			var pitch: int = _fit(root, 45) + int(part[1])
			s.note(_step(bar, int(part[0]) % 16, spec), part[2] * 0.24, pitch, spec.voice, 0.72 if bar < 8 else 0.56, -0.2)
			s.note(_step(bar, int(part[0]) % 16, spec) + 0.75, part[2] * 0.24, pitch, spec.voice, 0.17, 0.7)
	# A pulse even in quiet places.
	s.hit(bar * 4.0, &"kick", 0.8)
	s.hit(bar * 4.0 + 2.5, &"kick", 0.5)
	for i: int in 16:
		if i % 2 == 0:
			s.hit(_step(bar, i, spec), &"shaker", 0.3 if i % 4 == 2 else 0.17, 0.4)
	for step: int in [3, 6, 11, 14]:
		s.hit(_step(bar, step, spec), spec.perc[0], 0.42, -0.45)
	for step: int in [4, 12]:
		s.hit(_step(bar, step, spec), spec.perc[1], 0.55, 0.35)


func _play_drums(bar: int, spec: Dictionary, volume: float) -> void:
	var is_fill: bool = bar % 8 == 7
	for step: int in spec.kick:
		s.hit(_step(bar, step, spec), &"kick", 1.35 * volume)
	for step: int in spec.snare:
		if not is_fill or step < 8:
			s.hit(_step(bar, step, spec), &"snare", (1.15 if step in [4, 8, 12] else 0.5) * volume)
			if step in [4, 8, 12]:
				s.hit(_step(bar, step, spec), &"clap", 0.3 * volume, 0.2)
	for step: int in spec.get("tom", []):
		s.hit(_step(bar, step, spec), &"tom", 0.8 * volume, -0.4)
	for i: int in spec.hats * 4:
		s.hit(bar * 4.0 + i / float(spec.hats), &"hat", (0.3 if i % 2 == 0 else 0.18) * volume, 0.35)
	s.hit(bar * 4.0 + 3.5, &"open_hat", 0.2 * volume, 0.35)
	if bar % 8 == 0:
		s.hit(bar * 4.0, &"crash", 0.5 * volume, -0.3)
	elif bar % 4 == 0:
		s.hit(bar * 4.0, &"crash", 0.3 * volume, 0.4)
	if is_fill:
		for i: int in 8:
			s.hit(bar * 4.0 + 2.0 + i * 0.25, [&"snare", &"snare", &"tom_high", &"tom_high", &"tom", &"tom", &"snare", &"snare"][i], (0.8 + i * 0.05) * volume, 0.4 - i * 0.1)


func _play_guitars(bar: int, spec: Dictionary, volume: float) -> void:
	var root: int = _fit(spec.roots[bar % 8], 47) if spec.roots[bar % 8] < 36 else spec.roots[bar % 8]
	for step: int in spec.chug:
		if not step in spec.hits:
			s.doubled(_step(bar, step, spec), 0.22, root, &"chug", 0.17 * volume)
	for i: int in spec.hits.size():
		var next: int = spec.hits[i + 1] if i + 1 < spec.hits.size() else 16
		s.doubled(_step(bar, spec.hits[i], spec), minf((next - spec.hits[i]) * 0.24, 1.6), root + (3 if bar % 4 == 3 and i > 0 else 0), &"power", 0.2 * volume)


func _play_horns(bar: int, spec: Dictionary) -> void:
	var root: int = _fit(spec.roots[bar % 8], 57)
	for step: int in [0, 3, 6]:
		for tone: int in [0, 7, 12]:
			s.note(_step(bar, step, spec), 0.3 if step < 6 else 1.2, root + tone, &"brass", 0.16, [-0.4, 0.4, 0.0][tone % 3])


# --- Special pieces

## The promise in its gentlest form: one guitar, and someone whistling in the kitchen.
func _make_home() -> void:
	s.begin(80.0, 32)
	var chords: Array = [[41, [57, 60, 64]], [38, [57, 60, 65]], [46, [58, 62, 65]], [36, [55, 60, 64]]]
	for bar: int in 8:
		var chord: Array = chords[bar % 4]
		s.note(bar * 4.0, 2.6, chord[0] + 12 if chord[0] < 40 else chord[0], &"nylon", 0.5)
		for tone: int in chord[1]:
			s.note(bar * 4.0, 4.0, tone, &"strings", 0.07, 0.3 if tone % 2 == 0 else -0.3)
		for i: int in 8:
			s.note(bar * 4.0 + i * 0.5, 1.4, chord[1][[0, 1, 2, 1, 0, 2, 1, 2][i]] + (12 if i % 4 == 3 else 0), &"nylon", 0.42 if i % 4 == 0 else 0.3, 0.4 * sin(i * 1.3))
	_promise(16.0, 77, &"whistle", 0.2)
	_finish("home_calm", 0.7, -15.0)


func _make_sorrow() -> void:
	s.begin(66.0, 32)
	var chords: Array = [[38, [57, 62, 65]], [34, [58, 62, 65]], [41, [57, 60, 65]], [33, [57, 61, 64]]]
	for bar: int in 8:
		var chord: Array = chords[bar % 4]
		s.note(bar * 4.0, 3.9, chord[0], &"bass", 0.4)
		for tone: int in chord[1]:
			s.note(bar * 4.0, 4.0, tone, &"strings", 0.17, 0.4 if tone % 2 == 0 else -0.4)
		for i: int in 4:
			s.note(bar * 4.0 + i, 1.6, chord[1][i % 3], &"nylon", 0.26, 0.3 * sin(i * 2.0))
	_promise(0.0, 62, &"twang", 0.3)
	_promise(16.0, 74, &"whistle", 0.22)
	_finish("sorrow_calm", 0.9, -14.5)


## The promise in a major key, over the end of the story and the credits.
func _make_ending() -> void:
	s.begin(78.0, 64)
	var chords: Array = [[41, [57, 60, 65]], [36, [55, 60, 64]], [38, [57, 62, 65]], [34, [58, 62, 65]]]
	for bar: int in 16:
		var chord: Array = chords[bar % 4]
		s.note(bar * 4.0, 3.8, chord[0], &"bass", 0.42)
		for tone: int in chord[1]:
			s.note(bar * 4.0, 4.0, tone, &"strings", 0.12, 0.4 if tone % 2 == 0 else -0.4)
		for i: int in 8:
			s.note(bar * 4.0 + i * 0.5, 1.4, chord[1][[0, 1, 2, 1, 2, 1, 0, 1][i]], &"nylon", 0.34, 0.5 * sin(i * 1.1))
		if bar >= 4:
			s.hit(bar * 4.0, &"kick", 0.8)
			s.hit(bar * 4.0 + 2.0, &"snare", 0.24)
			for i: int in 8:
				s.hit(bar * 4.0 + i * 0.5, &"shaker", 0.12, 0.4)
		if bar >= 8:
			s.note(bar * 4.0, 3.5, chord[0] + 24, &"brass", 0.13)
	_promise(0.0, 77, &"whistle", 0.24)
	_promise(16.0, 65, &"twang", 0.34)
	_promise(32.0, 65, &"brass", 0.24)
	_promise(48.0, 77, &"whistle", 0.26)
	_finish("ending_calm", 0.7, -13.0)


## Main theme: a lone guitar, then the whole band.
func _make_menu() -> void:
	var roots: Array = [38, 34, 41, 36, 38, 34, 31, 33]
	var tones: Array = [[57, 62, 65], [58, 62, 65], [57, 60, 65], [55, 60, 64], [57, 62, 65], [58, 62, 65], [55, 58, 62], [57, 61, 64]]
	s.begin(88.0, 96)
	for bar: int in 24:
		var at: float = bar * 4.0
		var has_band: bool = bar >= 12 and bar < 22
		var root: int = roots[bar % 8]
		for i: int in 8:
			s.note(at + i * 0.5, 1.0, tones[bar % 8][[0, 2, 1, 2, 0, 2, 1, 2][i]], &"nylon", 0.32, 0.6 * sin(i * 1.2))
		if bar >= 4:
			for step: float in [0.0, 1.5, 2.5]:
				s.note(at + step, 0.9, root, &"bass", 0.55)
			for i: int in 8:
				s.hit(at + i * 0.5, &"shaker", 0.12, 0.4)
			s.hit(at, &"kick", 0.75)
			s.hit(at + 2.5, &"kick", 0.6)
			s.hit(at + 1.0 if has_band else at + 2.0, &"snare" if has_band else &"clap", 0.75 if has_band else 0.3)
		for tone: int in tones[bar % 8]:
			s.note(at, 4.0, tone, &"strings", 0.1, 0.4 if tone % 2 == 0 else -0.4)
		if has_band:
			s.hit(at + 3.0, &"snare", 0.8)
			var low: int = root if root >= 36 else root + 12
			s.doubled(at, 1.4, low, &"power", 0.3)
			for step: float in [1.5, 1.75, 2.0]:
				s.doubled(at + step, 0.2, low, &"chug", 0.26)
			s.doubled(at + 2.5, 1.3, low, &"power", 0.28)
			for i: int in 8:
				s.hit(at + i * 0.5, &"hat", 0.24, 0.35)
			if bar % 4 == 0:
				s.hit(at, &"crash", 0.45, -0.3)
				for tone: int in tones[bar % 8]:
					s.note(at, 1.8, tone, &"brass", 0.13)
	_promise(16.0, 62, &"twang", 0.42)
	_promise(32.0, 74, &"whistle", 0.24)
	_promise(48.0, 62, &"lead", 0.36)
	_promise(64.0, 74, &"lead", 0.3)
	_promise(80.0, 62, &"twang", 0.36)
	_finish("menu_calm", 0.6, -11.5)


func _make_victory() -> void:
	s.begin(104.0, 14)
	for i: int in 4:
		s.doubled(i * 0.5, 0.45, [38, 38, 41, 43][i], &"power", 0.34)
		s.hit(i * 0.5, &"kick", 0.9)
		s.hit(i * 0.5, &"tom", 0.6)
	s.doubled(2.0, 5.0, 38, &"power", 0.4)
	for tone: int in [50, 57, 62, 66]:
		s.note(2.0, 4.0, tone, &"brass", 0.16)
	s.hit(2.0, &"crash", 0.7)
	s.hit(2.0, &"kick", 1.0)
	s.note(4.0, 1.0, 74, &"whistle", 0.22)
	s.note(5.0, 1.0, 81, &"whistle", 0.22)
	s.note(6.0, 4.0, 78, &"whistle", 0.22)
	_finish("victory_calm", 0.8, -11.0, false)
