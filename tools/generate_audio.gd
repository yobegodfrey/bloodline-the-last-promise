extends SceneTree
## Makes all music and sound effects from scratch, without samples. Run from the project folder:
## Godot --headless --path . --script res://tools/generate_audio.gd -- <theme|effects> ...
## Themes: home street chase boss sorrow victory, and every key of THEMES. Without arguments it makes everything.

const RATE: int = 32000
## Mabullet and Nia's melody, in semitones above the root, with beats. It returns in every theme.
const PROMISE: Array = [[0, 1.0], [7, 1.0], [10, 1.5], [8, 0.5], [7, 2.0], [3, 1.0], [5, 1.0], [7, 3.0], [2, 1.0], [3, 2.0], [0, 2.0]]
## One theme per level, described by numbers. Steps are quarter beats inside a bar of sixteen.
## roots: bass note of each bar. chord: semitones above the root. arp: steps through the chord, -1 rests.
const THEMES: Dictionary = {
	# Restless, half-time, under the railway.
	"rails": {
		"bpm": 84.0, "roots": [40, 40, 43, 38, 40, 40, 36, 35], "chord": [12, 15, 19], "bass": [0, 6, 10], "arp": [0, -1, 1, -1, 2, -1, 1, -1], "voice": &"pluck",
		"kick": [0, 7, 10], "snare": [8], "hats": 2, "riff": [0, 3, 6, 10, 12], "melody": [64, &"keys", 0.08],
	},
	# Sparse and watchful.
	"warehouse": {
		"bpm": 78.0, "roots": [36, 36, 37, 36, 36, 36, 32, 31], "chord": [12, 15, 18], "bass": [0, 8], "arp": [0, -1, -1, 2, -1, -1, 1, -1], "voice": &"keys",
		"kick": [0, 6, 8], "snare": [4, 12], "hats": 1, "riff": [0, 2, 8, 10], "melody": [60, &"pluck", 0.09],
	},
	# A stamping crowd.
	"club": {
		"bpm": 112.0, "roots": [41, 41, 41, 44, 41, 41, 39, 36], "chord": [12, 15, 19], "bass": [0, 3, 6, 8, 11, 14], "arp": [0, 2, -1, 0, 2, -1, 1, -1], "voice": &"brass",
		"kick": [0, 4, 8, 12], "snare": [4, 12, 15], "hats": 2, "riff": [0, 1, 3, 6, 8, 9, 11, 14], "melody": [53, &"brass", 0.09], "tom": [2, 6, 10, 14],
	},
	# Machines keep the time.
	"industry": {
		"bpm": 120.0, "roots": [38, 38, 38, 36, 38, 38, 41, 33], "chord": [12, 17, 19], "bass": [0, 2, 4, 6, 8, 10, 12, 14], "arp": [0, 0, 2, 0, 1, 0, 2, 1], "voice": &"grit",
		"kick": [0, 4, 8, 12], "snare": [4, 12], "hats": 4, "riff": [0, 3, 4, 7, 8, 11, 12, 15], "melody": [62, &"brass", 0.07], "tom": [3, 11],
	},
	# Quiet offices and a lie in the files.
	"hideout": {
		"bpm": 96.0, "roots": [43, 43, 39, 39, 36, 36, 38, 38], "chord": [12, 15, 22], "bass": [0, 7, 12], "arp": [0, 1, 2, 1, -1, 1, 2, -1], "voice": &"pluck",
		"kick": [0, 10], "snare": [8], "hats": 2, "riff": [0, 4, 7, 10], "melody": [67, &"keys", 0.09],
	},
	# High up and exposed.
	"rooftops": {
		"bpm": 126.0, "roots": [45, 45, 41, 43, 45, 45, 48, 40], "chord": [12, 15, 19], "bass": [0, 6, 8, 14], "arp": [0, 1, 2, 0, 1, 2, 0, 2], "voice": &"pluck",
		"kick": [0, 6, 8], "snare": [4, 12], "hats": 4, "riff": [0, 2, 3, 6, 8, 10, 11, 14], "melody": [69, &"keys", 0.08],
	},
	# Heavy swell.
	"docks": {
		"bpm": 88.0, "roots": [35, 35, 35, 38, 33, 33, 35, 30], "chord": [12, 19, 24], "bass": [0, 4, 10], "arp": [0, -1, 1, -1, 2, -1, -1, 1], "voice": &"bass",
		"kick": [0, 3, 8], "snare": [4, 12], "hats": 2, "riff": [0, 3, 6, 8, 11], "melody": [59, &"brass", 0.09], "tom": [10, 13, 14],
	},
	# Swagger with a crooked smile.
	"casino": {
		"bpm": 132.0, "roots": [36, 41, 36, 43, 44, 41, 38, 43], "chord": [12, 16, 22], "bass": [0, 4, 8, 12], "arp": [-1, 0, -1, 2, -1, 1, -1, 2], "voice": &"brass",
		"kick": [0, 8], "snare": [4, 12], "hats": 3, "riff": [0, 4, 6, 8, 12, 14], "melody": [72, &"keys", 0.07],
	},
	# Marching.
	"fortress": {
		"bpm": 100.0, "roots": [34, 34, 34, 34, 37, 37, 33, 33], "chord": [12, 15, 18], "bass": [0, 2, 3, 8, 10, 11], "arp": [0, -1, 0, -1, 1, -1, 0, -1], "voice": &"grit",
		"kick": [0, 2, 8, 10], "snare": [4, 6, 12, 14], "hats": 2, "riff": [0, 2, 3, 6, 8, 10, 11], "melody": [58, &"brass", 0.08], "tom": [7, 15],
	},
	# An old friendship in a minor key.
	"betrayal": {
		"bpm": 80.0, "roots": [38, 36, 34, 33, 38, 36, 31, 33], "chord": [12, 15, 19], "bass": [0, 8], "arp": [0, 1, 2, 1, 0, 1, 2, 1], "voice": &"keys",
		"kick": [0, 3, 8, 11], "snare": [4, 12], "hats": 4, "riff": [0, 3, 6, 8, 11, 14], "melody": [74, &"keys", 0.13],
	},
	# Everything returns at once.
	"finale": {
		"bpm": 116.0, "roots": [38, 34, 41, 36, 38, 34, 31, 33], "chord": [12, 15, 19], "bass": [0, 3, 6, 8, 11, 14], "arp": [0, 1, 2, 1, 0, 2, 1, 2], "voice": &"pluck",
		"kick": [0, 6, 8, 14], "snare": [4, 12], "hats": 4, "riff": [0, 1, 3, 6, 8, 9, 11, 14], "melody": [62, &"brass", 0.11],
	},
	# Don Alessandro.
	"final_boss": {
		"bpm": 108.0, "roots": [38, 38, 39, 39, 34, 34, 33, 37], "chord": [12, 15, 18], "bass": [0, 3, 6, 8, 11, 14], "arp": [0, 2, 1, 2, 0, 2, 1, 0], "voice": &"brass",
		"kick": [0, 3, 8, 11], "snare": [4, 12, 15], "hats": 4, "riff": [0, 2, 3, 5, 6, 8, 10, 11, 13, 14], "melody": [50, &"brass", 0.12], "tom": [6, 7, 14, 15], "drums_always": true,
	},
}

var left: PackedFloat32Array
var right: PackedFloat32Array
var frames: int
var beat: float
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	for part: String in ["home", "street", "chase", "boss", "sorrow", "victory", "ending", "menu", "effects"]:
		if wanted.is_empty() or part in wanted:
			rng.seed = hash(part)
			call("_make_" + part)
	for id: String in THEMES:
		if wanted.is_empty() or id in wanted:
			rng.seed = hash(id)
			_make_theme(id, THEMES[id])
	quit()


# --- Themes

func _make_home() -> void:
	# F major with the promise in its gentlest form.
	_begin(76.0, 32)
	var chords: Array = [[41, [57, 60, 64]], [38, [57, 60, 65]], [46, [58, 62, 65]], [36, [55, 60, 64]]]
	for bar: int in 8:
		var chord: Array = chords[bar % 4]
		_note(bar * 4.0, 3.8, chord[0], &"bass", 0.2)
		for tone: int in chord[1]:
			_note(bar * 4.0, 4.2, tone, &"pad", 0.045, 0.3 if tone % 2 == 0 else -0.3)
		for i: int in 8:
			var tone: int = chord[1][[0, 1, 2, 1, 0, 2, 1, 2][i]]
			_note(bar * 4.0 + i * 0.5, 1.2, tone + 12, &"keys", 0.09 if i % 4 == 0 else 0.06, 0.4 * sin(i * 1.3))
	_melody(16.0, 65, &"keys", 0.2)
	_finish("home_calm", 0.4)


func _make_street() -> void:
	var roots: Array = [38, 38, 34, 34, 31, 31, 33, 33]
	var tones: Array = [[62, 65, 69], [62, 65, 69], [58, 62, 65], [58, 62, 65], [55, 58, 62], [55, 58, 62], [57, 61, 64], [57, 61, 64]]
	_begin(92.0, 32)
	for bar: int in 8:
		for tone: int in tones[bar]:
			_note(bar * 4.0, 4.3, tone, &"pad", 0.05, 0.4 if tone % 2 == 0 else -0.4)
		for step: float in [0.0, 1.5, 3.0]:
			_note(bar * 4.0 + step, 1.2, roots[bar], &"bass", 0.26)
		for i: int in 4:
			_note(bar * 4.0 + i + 0.5, 0.5, tones[bar][i % 3] + 12, &"pluck", 0.07, 0.5 if i % 2 == 0 else -0.5)
		_hat(bar * 4.0 + 2.0, 0.05)
	_melody(16.0, 74, &"keys", 0.07)
	_finish("street_calm", 0.35)
	_begin(92.0, 32)
	for bar: int in 8:
		var at: float = bar * 4.0
		for hit: float in [0.0, 0.75, 2.5]:
			_kick(at + hit, 0.55)
		for hit: float in [1.0, 3.0]:
			_snare(at + hit, 0.34)
		if bar % 4 == 3:
			for i: int in 4:
				_snare(at + 3.0 + i * 0.25, 0.14 + i * 0.05)
		for i: int in 16:
			_hat(at + i * 0.25, 0.1 if i % 4 == 2 else 0.05)
			if i in [0, 3, 6, 7, 10, 12, 14]:
				_note(at + i * 0.25, 0.3, roots[bar] + (12 if i in [7, 14] else 0), &"grit", 0.17)
		for hit: float in [0.0, 1.5]:
			for tone: int in tones[bar]:
				_note(at + hit, 0.45, tone, &"brass", 0.045, 0.2)
	_finish("street_drive", 0.15)


func _make_chase() -> void:
	var roots: Array = [38, 38, 41, 36, 38, 38, 34, 33]
	_begin(138.0, 64)
	for bar: int in 16:
		var root: int = roots[bar % 8]
		var at: float = bar * 4.0
		for i: int in 8:
			_note(at + i * 0.5, 0.35, root + (12 if i % 4 == 3 else 0), &"grit", 0.16)
			_kick(at + i * 0.5, 0.5 if i % 2 == 0 else 0.0)
			_hat(at + i * 0.5 + 0.25, 0.09)
		_snare(at + 1.0, 0.32)
		_snare(at + 3.0, 0.32)
		if bar % 2 == 1:
			_snare(at + 3.5, 0.2)
			_snare(at + 3.75, 0.25)
		for i: int in 16:
			_note(at + i * 0.25, 0.2, root + 24 + [0, 3, 7, 12, 10, 7, 3, 7][i % 8], &"pluck", 0.055, 0.6 * sin(i * 0.8))
		if bar % 4 == 0:
			for tone: int in [0, 3, 7]:
				_note(at, 1.5, root + 24 + tone, &"brass", 0.07)
	_melody(32.0, 62, &"brass", 0.09, 1.0)
	_finish("chase_calm", 0.2)


func _make_boss() -> void:
	var roots: Array = [38, 38, 39, 39, 38, 38, 37, 37]
	_begin(104.0, 32)
	for bar: int in 8:
		var at: float = bar * 4.0
		for tone: int in [12, 15, 18 if bar % 4 == 3 else 19]:
			_note(at, 4.2, roots[bar] + tone, &"pad", 0.055, 0.3 if tone % 2 == 0 else -0.3)
		for hit: float in [0.0, 0.75, 1.5, 2.0, 2.75, 3.5]:
			_note(at + hit, 0.4, roots[bar], &"grit", 0.21)
		for hit: float in [0.0, 1.5, 2.0]:
			_kick(at + hit, 0.65)
		for hit: float in [1.0, 3.0]:
			_snare(at + hit, 0.4)
		for i: int in 8:
			_tom(at + i * 0.5, 0.16 if i in [3, 6, 7] else 0.0, 110.0 - i * 6.0)
			_hat(at + i * 0.5, 0.07)
	_melody(16.0, 50, &"brass", 0.1)
	_finish("boss_calm", 0.2)
	# The second phase adds this layer.
	_begin(104.0, 32)
	for bar: int in 8:
		var at: float = bar * 4.0
		for i: int in 16:
			_hat(at + i * 0.25, 0.08)
			_kick(at + i * 0.25, 0.32 if i in [3, 7, 11, 14, 15] else 0.0)
			_note(at + i * 0.25, 0.18, roots[bar] + 36 + [0, 0, 1, 0, 7, 0, 6, 3][i % 8], &"pluck", 0.075, 0.7 * sin(i * 1.7))
		for hit: float in [0.0, 2.0]:
			for tone: int in [24, 30, 31]:
				_note(at + hit, 0.7, roots[bar] + tone, &"brass", 0.05)
	_finish("boss_drive", 0.2)


func _make_sorrow() -> void:
	_begin(62.0, 32)
	var chords: Array = [[38, [57, 62, 65]], [34, [58, 62, 65]], [41, [57, 60, 65]], [33, [57, 61, 64]]]
	for bar: int in 8:
		var chord: Array = chords[bar % 4]
		_note(bar * 4.0, 4.0, chord[0], &"bass", 0.16)
		for tone: int in chord[1]:
			_note(bar * 4.0, 4.4, tone, &"pad", 0.06, 0.4 if tone % 2 == 0 else -0.4)
	_melody(0.0, 62, &"keys", 0.24)
	_melody(16.0, 74, &"keys", 0.17)
	_finish("sorrow_calm", 0.5)


## The promise in a major key, over the end of the story and the credits.
func _make_ending() -> void:
	_begin(72.0, 32)
	var chords: Array = [[41, [57, 60, 65]], [36, [55, 60, 64]], [38, [57, 62, 65]], [34, [58, 62, 65]]]
	for bar: int in 8:
		var chord: Array = chords[bar % 4]
		_note(bar * 4.0, 3.9, chord[0], &"bass", 0.18)
		for tone: int in chord[1]:
			_note(bar * 4.0, 4.4, tone, &"pad", 0.06, 0.4 if tone % 2 == 0 else -0.4)
		for i: int in 8:
			_note(bar * 4.0 + i * 0.5, 1.4, chord[1][[0, 1, 2, 1, 2, 1, 0, 1][i]] + 12, &"keys", 0.07, 0.5 * sin(i * 1.1))
		if bar >= 4:
			_note(bar * 4.0, 3.5, chord[0] + 12, &"brass", 0.07)
	_melody(0.0, 65, &"keys", 0.2)
	_melody(16.0, 77, &"keys", 0.16)
	_finish("ending_calm", 0.5)


## Builds the calm layer and the driving layer of a level theme.
func _make_theme(id: String, spec: Dictionary) -> void:
	# Fast themes get twice the bars, so every loop lasts long enough not to tire.
	var bars: int = 16 if spec.bpm > 105.0 else 8
	_begin(spec.bpm, bars * 4)
	for bar: int in bars:
		var root: int = spec.roots[bar % 8]
		for i: int in spec.chord.size():
			_note(bar * 4.0, 4.3, root + spec.chord[i] + 12, &"pad", 0.05, [-0.4, 0.0, 0.4][i % 3])
		for step: int in spec.bass:
			_note(bar * 4.0 + step * 0.25, 0.9, root, &"bass", 0.24)
		for i: int in 8:
			if spec.arp[i] >= 0:
				_note(bar * 4.0 + i * 0.5, 0.55, root + 24 + spec.chord[spec.arp[i]], spec.voice, 0.06 if spec.voice != &"grit" else 0.035, 0.5 * sin(i * 1.4 + bar))
		if spec.has("drums_always"):
			_beat(bar, spec, 0.8)
	_melody(16.0, spec.melody[0], spec.melody[1], spec.melody[2])
	if bars == 16:
		_melody(40.0, spec.melody[0] + 5, spec.melody[1], spec.melody[2] * 0.8)
	_finish(id + "_calm", 0.35)
	_begin(spec.bpm, bars * 4)
	for bar: int in bars:
		if spec.has("drums_always"):
			for step: int in 16:
				_note(bar * 4.0 + step * 0.25, 0.18, spec.roots[bar % 8] + 36 + [0, 0, 3, 0, 7, 0, 6, 3][step % 8], &"pluck", 0.07, 0.7 * sin(step * 1.7))
		else:
			_beat(bar, spec, 1.0)
		for step: int in spec.riff:
			_note(bar * 4.0 + step * 0.25, 0.3, spec.roots[bar % 8] + (12 if step == spec.riff.back() else 0), &"grit", 0.17)
		if bar % 2 == 0:
			for tone: int in spec.chord:
				_note(bar * 4.0, 0.6, spec.roots[bar % 8] + tone + 12, &"brass", 0.05)
	_finish(id + "_drive", 0.18)


func _beat(bar: int, spec: Dictionary, volume: float) -> void:
	for step: int in spec.kick:
		_kick(bar * 4.0 + step * 0.25, 0.58 * volume)
	for step: int in spec.snare:
		_snare(bar * 4.0 + step * 0.25, 0.34 * volume)
	for step: int in spec.get("tom", []):
		_tom(bar * 4.0 + step * 0.25, 0.22 * volume, 90.0 + step * 4.0)
	for i: int in spec.hats * 4:
		_hat(bar * 4.0 + i / float(spec.hats), (0.1 if i % 2 == 1 else 0.06) * volume)
	if bar % 8 == 7:
		for i: int in 4:
			_snare(bar * 4.0 + 3.0 + i * 0.25, (0.14 + i * 0.05) * volume)


## Main theme: the promise over a slow, proud beat.
func _make_menu() -> void:
	var roots: Array = [38, 34, 41, 36, 38, 34, 31, 33]
	var tones: Array = [[57, 62, 65], [58, 62, 65], [57, 60, 65], [55, 60, 64], [57, 62, 65], [58, 62, 65], [55, 58, 62], [57, 61, 64]]
	_begin(76.0, 64)
	for bar: int in 16:
		var at: float = bar * 4.0
		_note(at, 3.8, roots[bar % 8], &"bass", 0.22)
		for tone: int in tones[bar % 8]:
			_note(at, 4.4, tone, &"pad", 0.055, 0.4 if tone % 2 == 0 else -0.4)
		for i: int in 8:
			_note(at + i * 0.5, 1.0, tones[bar % 8][[0, 2, 1, 2, 0, 2, 1, 2][i]] + 12, &"pluck", 0.05, 0.6 * sin(i * 1.2))
		if bar >= 4:
			_kick(at, 0.45)
			_kick(at + 2.5, 0.35)
			_snare(at + 2.0, 0.22)
			for i: int in 4:
				_hat(at + i + 0.5, 0.05)
		if bar >= 8:
			for tone: int in tones[bar % 8]:
				_note(at, 1.6, tone, &"brass", 0.05)
	_melody(16.0, 62, &"keys", 0.2)
	_melody(32.0, 62, &"brass", 0.13)
	_melody(48.0, 74, &"keys", 0.14)
	_finish("menu_calm", 0.45)


func _make_victory() -> void:
	_begin(92.0, 12)
	for i: int in 4:
		_note(i * 0.5, 1.0, [50, 57, 62, 65][i], &"brass", 0.12)
		_kick(i * 0.5, 0.4)
	for tone: int in [50, 57, 62, 66, 69]:
		_note(2.0, 5.0, tone, &"brass", 0.07)
		_note(2.0, 7.0, tone, &"pad", 0.06)
	_snare(2.0, 0.4)
	_finish("victory_calm", 0.4, false)


# --- Effects: each layer is [kind, start, seconds, pitch from, pitch to, volume, filter]

func _make_effects() -> void:
	var sounds: Dictionary = {
		"swing_light": [["noise", 0.0, 0.11, 0, 0, 0.5, 0.35]],
		"swing_heavy": [["noise", 0.0, 0.22, 0, 0, 0.7, 0.16], ["tone", 0.0, 0.2, 160, 60, 0.15, 1]],
		"hit_katana": [["noise", 0.0, 0.07, 0, 0, 0.7, 0.8], ["tone", 0.0, 0.16, 1900, 1300, 0.16, 1], ["tone", 0.0, 0.12, 170, 70, 0.6, 1]],
		"hit_axe": [["noise", 0.0, 0.12, 0, 0, 0.8, 0.25], ["tone", 0.0, 0.26, 130, 42, 0.9, 1], ["grit", 0.01, 0.1, 240, 90, 0.3, 1]],
		"hit_knives": [["noise", 0.0, 0.05, 0, 0, 0.7, 0.9], ["tone", 0.0, 0.08, 260, 110, 0.5, 1]],
		"hit_shot": [["noise", 0.0, 0.06, 0, 0, 0.6, 0.4], ["tone", 0.0, 0.08, 190, 80, 0.5, 1]],
		"pistol": [["noise", 0.0, 0.05, 0, 0, 1.0, 0.9], ["noise", 0.01, 0.22, 0, 0, 0.5, 0.18], ["tone", 0.0, 0.12, 240, 50, 0.8, 1]],
		"rifle": [["noise", 0.0, 0.04, 0, 0, 0.9, 0.95], ["noise", 0.01, 0.13, 0, 0, 0.45, 0.22], ["tone", 0.0, 0.08, 300, 70, 0.6, 1]],
		"shotgun": [["noise", 0.0, 0.08, 0, 0, 1.0, 0.8], ["noise", 0.0, 0.42, 0, 0, 0.8, 0.1], ["tone", 0.0, 0.25, 150, 32, 1.0, 1], ["click", 0.38, 0.05, 900, 700, 0.3, 1]],
		"empty": [["click", 0.0, 0.03, 1700, 1500, 0.4, 1]],
		"reload": [["click", 0.0, 0.05, 700, 500, 0.4, 1], ["click", 0.16, 0.05, 1200, 900, 0.5, 1]],
		"evade": [["noise", 0.0, 0.2, 0, 0, 0.35, 0.3], ["tone", 0.02, 0.3, 880, 1320, 0.25, 1]],
		"hurt": [["noise", 0.0, 0.08, 0, 0, 0.6, 0.25], ["tone", 0.0, 0.18, 150, 60, 0.9, 1]],
		"explosion": [["noise", 0.0, 0.12, 0, 0, 1.0, 0.7], ["noise", 0.0, 1.1, 0, 0, 1.0, 0.05], ["tone", 0.0, 0.7, 90, 24, 1.0, 1]],
		"fury_ready": [["tone", 0.0, 0.5, 440, 440, 0.25, 1], ["tone", 0.09, 0.5, 660, 660, 0.25, 1], ["tone", 0.18, 0.7, 880, 880, 0.3, 1]],
		"fury": [["noise", 0.0, 0.9, 0, 0, 0.5, 0.12], ["grit", 0.0, 0.9, 60, 240, 0.35, 1], ["tone", 0.0, 0.9, 110, 880, 0.3, 1]],
		"denied": [["grit", 0.0, 0.08, 150, 140, 0.3, 1], ["grit", 0.1, 0.08, 120, 110, 0.3, 1]],
		"alert": [["tone", 0.0, 0.1, 500, 520, 0.3, 1], ["tone", 0.09, 0.14, 760, 780, 0.3, 1]],
		"warning": [["tone", 0.0, 0.12, 1050, 1000, 0.25, 1]],
		"block": [["click", 0.0, 0.12, 820, 640, 0.6, 1], ["noise", 0.0, 0.06, 0, 0, 0.5, 0.6]],
		"guard_break": [["noise", 0.0, 0.3, 0, 0, 0.7, 0.35], ["click", 0.0, 0.3, 620, 180, 0.6, 1], ["tone", 0.0, 0.25, 120, 45, 0.8, 1]],
		"enemy_shot": [["noise", 0.0, 0.05, 0, 0, 0.8, 0.7], ["noise", 0.01, 0.2, 0, 0, 0.4, 0.14], ["tone", 0.0, 0.12, 200, 50, 0.7, 1]],
		"slam": [["noise", 0.0, 0.4, 0, 0, 0.7, 0.07], ["tone", 0.0, 0.45, 95, 26, 1.0, 1]],
		"roar": [["grit", 0.0, 0.9, 92, 58, 0.5, 1], ["noise", 0.0, 0.8, 0, 0, 0.5, 0.09], ["grit", 0.02, 0.8, 138, 84, 0.3, 1]],
		"step": [["noise", 0.0, 0.05, 0, 0, 0.45, 0.14], ["tone", 0.0, 0.05, 110, 70, 0.4, 1]],
		"pickup": [["tone", 0.0, 0.12, 660, 660, 0.3, 1], ["tone", 0.08, 0.2, 990, 990, 0.3, 1]],
		"checkpoint": [["tone", 0.0, 0.5, 294, 294, 0.25, 1], ["tone", 0.12, 0.5, 440, 440, 0.25, 1], ["tone", 0.24, 0.8, 587, 587, 0.25, 1]],
		"ui_move": [["tone", 0.0, 0.04, 520, 500, 0.25, 1]],
		"ui_accept": [["tone", 0.0, 0.06, 520, 540, 0.3, 1], ["tone", 0.05, 0.1, 780, 780, 0.25, 1]],
		"blip": [["tone", 0.0, 0.03, 330, 320, 0.2, 1]],
		"page": [["noise", 0.0, 0.2, 0, 0, 0.35, 0.5]],
		"door": [["noise", 0.0, 0.35, 0, 0, 0.9, 0.2], ["tone", 0.0, 0.3, 110, 40, 1.0, 1], ["click", 0.12, 0.2, 400, 200, 0.4, 1]],
		"knock": [["tone", 0.0, 0.08, 160, 110, 0.8, 1], ["tone", 0.25, 0.08, 160, 110, 0.8, 1], ["tone", 0.5, 0.08, 150, 100, 0.9, 1]],
		"power_down": [["grit", 0.0, 0.9, 180, 30, 0.25, 1]],
		"unlock": [["click", 0.0, 0.06, 900, 700, 0.5, 1], ["click", 0.18, 0.09, 500, 300, 0.6, 1], ["tone", 0.2, 0.3, 90, 60, 0.4, 1]],
		"tyres": [["noise", 0.0, 0.7, 0, 0, 0.35, 0.6], ["grit", 0.0, 0.6, 700, 520, 0.12, 1]],
		"crash": [["noise", 0.0, 0.5, 0, 0, 0.9, 0.3], ["click", 0.05, 0.3, 300, 120, 0.6, 1], ["tone", 0.0, 0.35, 100, 35, 0.9, 1]],
		"steam": [["noise", 0.0, 0.8, 0, 0, 0.6, 0.55]],
		"zap": [["grit", 0.0, 0.4, 900, 160, 0.3, 1], ["noise", 0.0, 0.25, 0, 0, 0.5, 0.95]],
		"alarm": [["tone", 0.0, 0.32, 720, 980, 0.4, 1], ["tone", 0.36, 0.32, 720, 980, 0.4, 1], ["tone", 0.72, 0.4, 720, 980, 0.4, 1]],
		"splash": [["noise", 0.0, 0.7, 0, 0, 0.8, 0.22], ["tone", 0.0, 0.2, 220, 70, 0.5, 1], ["noise", 0.15, 0.6, 0, 0, 0.4, 0.6]],
		"wheel": [["click", 0.0, 0.05, 900, 800, 0.4, 1], ["click", 0.1, 0.05, 900, 800, 0.4, 1], ["click", 0.22, 0.05, 900, 800, 0.4, 1], ["click", 0.36, 0.05, 900, 800, 0.4, 1], ["click", 0.54, 0.05, 900, 800, 0.4, 1], ["click", 0.78, 0.05, 900, 800, 0.4, 1], ["click", 1.1, 0.08, 1100, 900, 0.5, 1]],
		"train": [["noise", 0.0, 2.4, 0, 0, 0.8, 0.06], ["grit", 0.0, 2.2, 58, 44, 0.2, 1], ["click", 0.5, 0.12, 300, 200, 0.4, 1], ["click", 0.72, 0.12, 300, 200, 0.4, 1], ["click", 1.3, 0.12, 300, 200, 0.4, 1], ["click", 1.52, 0.12, 300, 200, 0.4, 1]],
		"whoosh": [["noise", 0.0, 0.34, 0, 0, 0.7, 0.22], ["tone", 0.0, 0.3, 90, 220, 0.12, 1]],
		"land": [["noise", 0.0, 0.1, 0, 0, 0.5, 0.12], ["tone", 0.0, 0.1, 90, 50, 0.7, 1]],
		"step_metal": [["click", 0.0, 0.09, 420, 380, 0.3, 1], ["noise", 0.0, 0.05, 0, 0, 0.35, 0.3]],
		"step_wood": [["tone", 0.0, 0.06, 190, 120, 0.6, 1], ["noise", 0.0, 0.04, 0, 0, 0.3, 0.2]],
		"step_soft": [["noise", 0.0, 0.07, 0, 0, 0.35, 0.07], ["tone", 0.0, 0.05, 80, 55, 0.3, 1]],
		"grunt": [["grit", 0.0, 0.15, 165, 105, 0.35, 1], ["noise", 0.0, 0.12, 0, 0, 0.3, 0.14]],
		"grunt_heavy": [["grit", 0.0, 0.24, 98, 62, 0.45, 1], ["noise", 0.0, 0.18, 0, 0, 0.35, 0.09]],
		"fall": [["grit", 0.0, 0.26, 150, 70, 0.3, 1], ["noise", 0.22, 0.16, 0, 0, 0.6, 0.1], ["tone", 0.22, 0.16, 85, 40, 0.7, 1]],
		"boss_fall": [["grit", 0.0, 0.8, 110, 40, 0.5, 1], ["noise", 0.6, 0.5, 0, 0, 0.8, 0.07], ["tone", 0.6, 0.6, 80, 25, 1.0, 1], ["click", 0.6, 1.1, 220, 214, 0.25, 1]],
		"hit_fury": [["noise", 0.0, 0.12, 0, 0, 0.6, 0.5], ["tone", 0.0, 0.3, 660, 220, 0.35, 1], ["tone", 0.0, 0.16, 140, 50, 0.7, 1]],
		"stamp": [["noise", 0.0, 0.06, 0, 0, 0.6, 0.3], ["tone", 0.0, 0.15, 140, 60, 0.9, 1]],
	}
	for id: String in sounds:
		_make_effect(id, sounds[id])
	_make_loop("rain", 5.0, func(i: int, low: float) -> float: return low * 0.5 + (0.12 if rng.randf() < 0.002 else 0.0) * rng.randf_range(-1, 1), 0.25)
	_make_loop("crowd", 4.0, func(i: int, low: float) -> float: return low * (0.7 + 0.3 * sin(TAU * i / (RATE * 2.0))) + 0.03 * sin(TAU * 210.0 * i / RATE) * sin(TAU * 3.0 * i / RATE), 0.12)
	_make_loop("fire", 4.0, func(i: int, low: float) -> float: return low * 0.7 + (0.5 if rng.randf() < 0.0009 else 0.0) * rng.randf_range(-1, 1), 0.07)
	_make_loop("water", 6.0, func(i: int, low: float) -> float: return low * (0.5 + 0.45 * sin(TAU * i / (RATE * 3.0))), 0.1)
	_make_loop("hum", 2.0, func(i: int, low: float) -> float: return low * 0.2 + 0.2 * sin(TAU * 60.0 * i / RATE) + 0.1 * sin(TAU * 120.0 * i / RATE), 0.05)
	_make_loop("engine", 1.0, func(i: int, low: float) -> float: return low * 0.6 + 0.25 * signf(sin(TAU * 46.0 * i / RATE)) * (0.7 + 0.3 * sin(TAU * 23.0 * i / RATE)), 0.06)


func _make_effect(id: String, layers: Array) -> void:
	var seconds: float = 0.0
	for layer: Array in layers:
		seconds = maxf(seconds, layer[1] + layer[2])
	_begin_seconds(seconds + 0.02)
	for layer: Array in layers:
		var first: int = int(layer[1] * RATE)
		var count: int = int(layer[2] * RATE)
		var phase: float = 0.0
		var low: float = 0.0
		for i: int in count:
			var t: float = float(i) / count
			phase += TAU * lerpf(layer[3], layer[4], sqrt(t)) / RATE
			var value: float = 0.0
			match layer[0]:
				"noise":
					low += (rng.randf_range(-1.0, 1.0) - low) * layer[6]
					value = low / sqrt(layer[6])
				"tone":
					value = sin(phase)
				"click":
					value = sin(phase) * 0.5 + sin(phase * 2.76) * 0.35 + sin(phase * 5.4) * 0.2
				"grit":
					value = tanh(3.0 * sin(phase) + sin(phase * 0.5))
			left[first + i] += value * minf(i / 60.0, 1.0) * pow(1.0 - t, 2.2) * layer[5]
	right = left.duplicate()
	_save("res://assets/sound_effects/%s.res" % id, false, false, 0.7)


## Loops need a hidden seam, so the end is blended into the start.
func _make_loop(id: String, seconds: float, source: Callable, filter: float) -> void:
	var seam: int = int(seconds * RATE * 0.15)
	var total: int = int(seconds * RATE)
	var raw: PackedFloat32Array = []
	var low: float = 0.0
	for i: int in total + seam:
		low += (rng.randf_range(-1.0, 1.0) - low) * filter
		raw.append(source.call(i, low))
	_begin_seconds(seconds)
	for i: int in total:
		var blend: float = clampf(float(i) / seam, 0.0, 1.0)
		left[i] = raw[i] * sqrt(blend) + raw[total + i] * sqrt(1.0 - blend) if i < seam else raw[i]
	right = left.duplicate()
	_save("res://assets/sound_effects/%s.res" % id, true, false, 0.4)


# --- Instruments. Notes that ring past the end wrap to the start, so loops are seamless.

func _begin(bpm: float, beats: float) -> void:
	beat = 60.0 / bpm
	_begin_seconds(beats * beat)


func _begin_seconds(seconds: float) -> void:
	frames = int(seconds * RATE)
	left = PackedFloat32Array()
	left.resize(frames)
	right = left.duplicate()


func _melody(at: float, root: int, voice: StringName, volume: float, stretch: float = 1.0) -> void:
	for note: Array in PROMISE:
		_note(at, note[1] * stretch * 1.1, root + note[0], voice, volume)
		at += note[1] * stretch


func _note(at: float, beats: float, midi: int, voice: StringName, volume: float, pan: float = 0.0) -> void:
	var step: float = TAU * 440.0 * pow(2.0, (midi - 69) / 12.0) / RATE
	var hold: float = beats * beat
	var release: float = {&"pad": 0.6, &"keys": 0.5, &"bass": 0.15, &"brass": 0.12, &"pluck": 0.2, &"grit": 0.05}[voice]
	var attack: float = {&"pad": 0.5, &"keys": 0.004, &"bass": 0.01, &"brass": 0.03, &"pluck": 0.002, &"grit": 0.004}[voice]
	var decay: float = {&"pad": 0.0, &"keys": 1.8, &"bass": 1.2, &"brass": 0.6, &"pluck": 7.0, &"grit": 2.0}[voice]
	var gain_left: float = volume * sqrt(0.5 * (1.0 - pan)) * 1.41
	var gain_right: float = volume * sqrt(0.5 * (1.0 + pan)) * 1.41
	var first: int = int(at * beat * RATE)
	for i: int in int((hold + release) * RATE):
		var t: float = float(i) / RATE
		var p: float = step * i
		var value: float
		match voice:
			&"pad":
				value = sin(p) + sin(p * 1.004) + 0.4 * sin(p * 2.003) + 0.15 * sin(p * 2.99)
			&"keys":
				value = sin(p + 0.9 * exp(-t * 5.0) * sin(p * 2.0)) + 0.25 * sin(p * 2.0) * exp(-t * 4.0)
			&"bass":
				value = tanh(1.6 * sin(p) + 0.4 * sin(p * 2.0))
			&"brass":
				value = sin(p + 1.4 * minf(t * 9.0, 1.0) * sin(p + 0.004 * sin(t * 33.0)))
			&"pluck":
				value = sin(p) + 0.5 * sin(p * 2.0) * exp(-t * 9.0) + 0.3 * sin(p * 3.0) * exp(-t * 14.0)
			&"grit":
				value = tanh(2.2 * sin(p) + 1.4 * sin(p * 2.01) * exp(-t * 6.0) + 0.6 * sin(p * 3.0))
		var envelope: float = minf(t / attack, 1.0) * exp(-t * decay)
		if t > hold:
			envelope *= maxf(1.0 - (t - hold) / release, 0.0)
		var index: int = (first + i) % frames
		left[index] += value * envelope * gain_left
		right[index] += value * envelope * gain_right


func _drum(at: float, seconds: float, volume: float, pan: float, shape: Callable) -> void:
	if volume <= 0.0:
		return
	var first: int = int(at * beat * RATE)
	for i: int in int(seconds * RATE):
		var value: float = shape.call(float(i) / RATE) * volume
		var index: int = (first + i) % frames
		left[index] += value * (1.0 - pan)
		right[index] += value * (1.0 + pan)


func _kick(at: float, volume: float) -> void:
	_drum(at, 0.28, volume, 0.0, func(t: float) -> float: return sin(TAU * (46.0 * t + 3.2 * (1.0 - exp(-t * 38.0)))) * exp(-t * 13.0))


func _tom(at: float, volume: float, pitch: float) -> void:
	_drum(at, 0.3, volume, 0.2, func(t: float) -> float: return sin(TAU * (pitch * t + 1.2 * (1.0 - exp(-t * 25.0)))) * exp(-t * 11.0))


func _snare(at: float, volume: float) -> void:
	_drum(at, 0.2, volume, 0.0, func(t: float) -> float: return rng.randf_range(-1, 1) * exp(-t * 20.0) * 0.8 + sin(TAU * 185.0 * t) * exp(-t * 26.0) * 0.7)


func _hat(at: float, volume: float) -> void:
	var last: Array[float] = [0.0]
	_drum(at, 0.05, volume, 0.25, func(t: float) -> float:
		var white: float = rng.randf_range(-1, 1)
		var bright: float = white - last[0]
		last[0] = white
		return bright * exp(-t * 85.0))


# --- Output

func _finish(id: String, space: float, loops: bool = true) -> void:
	var dry_left: PackedFloat32Array = left.duplicate()
	var dry_right: PackedFloat32Array = right.duplicate()
	# A few crossed echoes give room without a real reverb.
	for tap: Array in [[0.071, 0.5], [0.113, 0.42], [0.187, 0.33], [0.293, 0.24], [0.421, 0.16]]:
		var delay: int = int(tap[0] * RATE)
		var gain: float = tap[1] * space
		for i: int in frames:
			var source: int = i - delay
			if source < 0:
				if not loops:
					continue
				source += frames
			left[i] += dry_right[source] * gain
			right[i] += dry_left[source] * gain
	_save("res://assets/music/%s.res" % id, loops, true, 0.8)


func _save(path: String, loops: bool, stereo: bool, peak: float) -> void:
	var loudest: float = 0.0001
	for i: int in frames:
		loudest = maxf(loudest, maxf(absf(left[i]), absf(right[i])))
	var channels: int = 2 if stereo else 1
	var pcm: PackedByteArray = []
	pcm.resize(frames * channels * 2)
	var energy: float = 0.0
	for i: int in frames:
		var a: float = left[i] / loudest * peak
		energy += a * a
		pcm.encode_s16(i * channels * 2, int(a * 32767.0))
		if stereo:
			pcm.encode_s16(i * 4 + 2, int(right[i] / loudest * peak * 32767.0))
	var wav: PackedByteArray = "RIFF".to_ascii_buffer()
	wav.append_array(_u32(36 + pcm.size()))
	wav.append_array("WAVEfmt ".to_ascii_buffer())
	wav.append_array(_u32(16) + _u32(1 | channels << 16) + _u32(RATE) + _u32(RATE * channels * 2) + _u32(channels * 2 | 16 << 16))
	wav.append_array("data".to_ascii_buffer())
	wav.append_array(_u32(pcm.size()))
	wav.append_array(pcm)
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_buffer(wav, {"compress/mode": 2})
	if loops:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	var error: Error = ResourceSaver.save(stream, path, ResourceSaver.FLAG_COMPRESS)
	var seam: float = absf(left[0] - left[frames - 1]) / loudest
	print("%s %s: %.1f s, loudness %.1f dB, seam %.3f, %d KB" % [
		path.get_file(), error_string(error), float(frames) / RATE, linear_to_db(sqrt(energy / frames)), seam,
		FileAccess.get_file_as_bytes(path).size() / 1024,
	])


func _u32(value: int) -> PackedByteArray:
	var bytes: PackedByteArray = [0, 0, 0, 0]
	bytes.encode_u32(0, value)
	return bytes
