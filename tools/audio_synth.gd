extends RefCounted
## The instruments, drums, room and mastering used by generate_audio.gd and generate_effects.gd.
## Everything is calculated; no recording is used. Notes ring past the end into the start, so loops have no seam.

var rate: int = 32000
var frames: int = 0
var left: PackedFloat32Array
var right: PackedFloat32Array
var beat: float = 0.5
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Finished notes and drums, because a tune repeats them.
var _store: Dictionary = {}


func begin(bpm: float, beats: float) -> void:
	beat = 60.0 / bpm
	begin_seconds(beats * beat)
	_store.clear()


func begin_seconds(seconds: float) -> void:
	frames = int(seconds * rate)
	left = PackedFloat32Array()
	left.resize(frames)
	right = left.duplicate()


# --- Placing sounds

## Plays a note of `beats` length. `take` picks another recording of the same note, as two guitarists would.
func note(at: float, beats: float, midi: int, voice: StringName, volume: float, pan: float = 0.0, take: int = 0) -> void:
	var key: String = "%s %d %d %d" % [voice, midi, roundi(beats * 48.0), take]
	if not _store.has(key):
		_store[key] = _play(voice, 440.0 * pow(2.0, (midi - 69) / 12.0), beats * beat, take)
	mix(_store[key], at, volume, pan)


## The same part played twice, once in each ear. This is what makes guitars sound wide.
func doubled(at: float, beats: float, midi: int, voice: StringName, volume: float) -> void:
	note(at, beats, midi, voice, volume, -0.85, 0)
	note(at + 0.018, beats, midi, voice, volume, 0.85, 1)


func hit(at: float, drum: StringName, volume: float, pan: float = 0.0) -> void:
	if volume <= 0.0:
		return
	var take: int = rng.randi() % 3
	var key: String = "%s %d" % [drum, take]
	if not _store.has(key):
		_store[key] = _strike(drum)
	mix(_store[key], at + rng.randf_range(0.0, 0.012), volume * rng.randf_range(0.88, 1.06), pan)


func mix(sound: PackedFloat32Array, at: float, volume: float, pan: float) -> void:
	var first: int = int(at * beat * rate)
	var gain_left: float = volume * sqrt(0.5 * (1.0 - pan)) * 1.41
	var gain_right: float = volume * sqrt(0.5 * (1.0 + pan)) * 1.41
	var index: int = posmod(first, frames)
	for value: float in sound:
		left[index] += value * gain_left
		right[index] += value * gain_right
		index += 1
		if index == frames:
			index = 0


# --- Instruments

func _play(voice: StringName, pitch: float, hold: float, take: int) -> PackedFloat32Array:
	match voice:
		&"nylon":
			return _release(_string(pitch, hold + 0.5, 0.35, 0.45, 0.9985, 0.0), hold, 0.4)
		&"twang":
			# Bridge pickup, a slight bend and a valve amplifier.
			var tone: PackedFloat32Array = _string(pitch, hold + 0.35, 0.95, 0.24, 0.9975, 0.0035)
			_drive(tone, 2.4)
			return _release(tone, hold, 0.3)
		&"power":
			return _amplify(pitch, [1.0, 1.4983, 2.0], hold, 0.9985, 9.0, 4600.0, take)
		&"chug":
			return _amplify(pitch, [1.0, 1.4983], minf(hold, 0.16), 0.965, 11.0, 3000.0, take)
		&"lead":
			return _amplify(pitch, [1.0], hold, 0.9993, 14.0, 5200.0, take, 0.006)
		&"bass":
			var low: PackedFloat32Array = _string(pitch, hold + 0.12, 0.55, 0.36, 0.9975, 0.0)
			for i: int in low.size():
				low[i] = low[i] * 0.8 + 0.75 * sin(TAU * pitch * i / rate) * minf(i / 90.0, 1.0) * exp(-i * 1.1 / rate)
			_drive(low, 2.2)
			_low_pass(low, 2600.0)
			return _release(low, hold, 0.1)
		&"brass":
			return _saws(pitch, hold, 0.035, 0.14, 500.0, 3400.0, 0.05, 2)
		&"strings":
			return _saws(pitch, hold, 0.35, 0.6, 700.0, 1700.0, 0.6, 3)
		&"organ":
			return _saws(pitch, hold, 0.02, 0.2, 1500.0, 1200.0, 0.2, 2)
		&"whistle":
			return _whistle(pitch, hold)
	return _keys(pitch, hold)


## A plucked string: a burst of noise that circles in a delay as long as one wave, losing brightness each time.
func _string(pitch: float, seconds: float, bright: float, pick: float, sustain: float, bend: float) -> PackedFloat32Array:
	var count: int = int(seconds * rate)
	var shine: float = lerpf(0.5, 0.14, bright)
	# The filter in the loop is itself a small delay.
	var period: float = rate / pitch - shine
	var size: int = int(period) + 3
	var burst: PackedFloat32Array = []
	burst.resize(size)
	var soft: float = 0.0
	for i: int in size:
		soft += (rng.randf_range(-1.0, 1.0) - soft) * lerpf(0.12, 1.0, bright)
		burst[i] = soft
	var pluck: int = maxi(int(size * pick), 1)
	var result: PackedFloat32Array = []
	result.resize(count)
	var last: float = 0.0
	for i: int in count:
		var value: float = 0.0
		if i < size:
			# Plucking near one end removes some overtones.
			value = burst[i] - (burst[i - pluck] if i >= pluck else 0.0)
		var delay: float = period
		if bend > 0.0:
			var time: float = float(i) / rate
			delay *= 1.0 + bend * sin(time * 33.0) * minf(time * 3.0, 1.0)
		var back: float = i - delay
		if back >= 1.0:
			var whole: int = int(back)
			var part: float = back - whole
			var echo: float = result[whole] * (1.0 - part) + result[mini(whole + 1, i - 1)] * part
			value += sustain * (echo * (1.0 - shine) + last * shine)
			last = echo
		result[i] = value
	return _level(result, 0.8)


## Several strings into one overloaded amplifier and speaker.
func _amplify(pitch: float, ratios: Array, hold: float, sustain: float, gain: float, cut: float, take: int, bend: float = 0.0) -> PackedFloat32Array:
	var detune: float = 1.0 + take * 0.0016
	var sum: PackedFloat32Array = _string(pitch * detune, hold + 0.12, 0.8, 0.3, sustain, bend)
	for i: int in range(1, ratios.size()):
		var other: PackedFloat32Array = _string(pitch * ratios[i] * detune * (1.0 + 0.0007 * i), hold + 0.12, 0.8, 0.3, sustain, bend)
		for k: int in sum.size():
			sum[k] += other[k] * 0.8
	_high_pass(sum, 95.0)
	_drive(sum, gain)
	_low_pass(sum, cut)
	_low_pass(sum, cut * 1.3)
	return _release(_level(sum, 0.8), hold, 0.07)


func _saws(pitch: float, hold: float, attack: float, release: float, cut_from: float, cut_to: float, cut_time: float, voices: int) -> PackedFloat32Array:
	var count: int = int((hold + release) * rate)
	var result: PackedFloat32Array = []
	result.resize(count)
	var phases: PackedFloat32Array = []
	for i: int in voices:
		phases.append(rng.randf())
	var a: float = 0.0
	var b: float = 0.0
	for i: int in count:
		var time: float = float(i) / rate
		var wobble: float = 1.0 + 0.0025 * sin(time * 31.0) * minf(time * 2.0, 1.0)
		var value: float = 0.0
		for k: int in voices:
			phases[k] = fposmod(phases[k] + pitch * wobble * (1.0 + (k - (voices - 1) * 0.5) * 0.006) / rate, 1.0)
			value += phases[k] * 2.0 - 1.0
		var cut: float = 1.0 - exp(-TAU * lerpf(cut_from, cut_to, minf(time / cut_time, 1.0)) / rate)
		a += (value - a) * cut
		b += (a - b) * cut
		result[i] = tanh(b * 1.3) * minf(time / attack, 1.0)
	return _release(result, hold, release)


func _whistle(pitch: float, hold: float) -> PackedFloat32Array:
	var count: int = int((hold + 0.16) * rate)
	var result: PackedFloat32Array = []
	result.resize(count)
	var phase: float = 0.0
	var breath: float = 0.0
	for i: int in count:
		var time: float = float(i) / rate
		# Slides up into the note, and trembles once it is held.
		phase += TAU * pitch * (1.0 - 0.05 * exp(-time * 26.0) + 0.009 * sin(time * 35.0) * minf(maxf(time - 0.18, 0.0) * 4.0, 1.0)) / rate
		breath += (rng.randf_range(-1.0, 1.0) - breath) * 0.4
		result[i] = (sin(phase) + 0.1 * sin(phase * 2.0) + breath * 0.07) * minf(time / 0.05, 1.0) * 0.7
	return _release(result, hold, 0.15)


func _keys(pitch: float, hold: float) -> PackedFloat32Array:
	var count: int = int((hold + 0.6) * rate)
	var result: PackedFloat32Array = []
	result.resize(count)
	for i: int in count:
		var time: float = float(i) / rate
		var p: float = TAU * pitch * time
		result[i] = (sin(p + 1.1 * exp(-time * 5.0) * sin(p * 2.0)) + 0.25 * sin(p * 3.0) * exp(-time * 7.0)) * minf(time / 0.004, 1.0) * exp(-time * 1.6) * 0.8
	return _release(result, hold, 0.55)


# --- Drums

func _strike(drum: StringName) -> PackedFloat32Array:
	match drum:
		&"kick":
			var kick: PackedFloat32Array = _sweep(0.42, 190.0, 47.0, 34.0, 8.5, 2.6)
			return _join(kick, _noise(0.02, 1800.0, 6000.0, 190.0), 0.5)
		&"snare":
			var body: PackedFloat32Array = _sweep(0.24, 330.0, 182.0, 40.0, 17.0, 2.0)
			return _join(_join(body, _noise(0.34, 900.0, 9000.0, 15.0), 1.0), _noise(0.03, 3000.0, 12000.0, 120.0), 0.7)
		&"clap":
			var clap: PackedFloat32Array = _noise(0.3, 900.0, 3600.0, 17.0)
			for i: int in clap.size():
				var time: float = float(i) / rate
				clap[i] *= 1.0 if time > 0.03 else 0.35 + 0.65 * absf(sin(time * PI / 0.0101))
			return clap
		&"hat":
			return _noise(0.07, 7000.0, 15000.0, 62.0)
		&"open_hat":
			return _noise(0.42, 6000.0, 15000.0, 9.0)
		&"shaker":
			var shaker: PackedFloat32Array = _noise(0.11, 5000.0, 12000.0, 30.0)
			for i: int in shaker.size():
				shaker[i] *= minf(i / (rate * 0.03), 1.0)
			return shaker
		&"crash":
			return _join(_noise(2.2, 3000.0, 14000.0, 2.2), _bell(1.6, 410.0, 3.0), 0.25)
		&"tom_high":
			return _join(_sweep(0.42, 230.0, 142.0, 22.0, 8.0, 1.8), _noise(0.05, 900.0, 5000.0, 70.0), 0.3)
		&"tom":
			return _join(_sweep(0.55, 165.0, 88.0, 20.0, 6.5, 1.9), _noise(0.05, 700.0, 4000.0, 70.0), 0.3)
		&"bongo":
			return _join(_sweep(0.2, 420.0, 330.0, 60.0, 19.0, 1.2), _noise(0.015, 1500.0, 6000.0, 220.0), 0.4)
		&"bongo_low":
			return _join(_sweep(0.26, 300.0, 215.0, 50.0, 15.0, 1.2), _noise(0.015, 1200.0, 5000.0, 220.0), 0.35)
		&"anvil":
			return _join(_bell(0.9, 620.0, 6.0), _noise(0.02, 3000.0, 12000.0, 180.0), 0.5)
	push_error("No drum called %s" % drum)
	return [0.0]


## A pitch that falls quickly, pushed into saturation: the body of every drum and blow.
func _sweep(seconds: float, from: float, to: float, fall: float, decay: float, gain: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * rate))
	var phase: float = 0.0
	for i: int in result.size():
		var time: float = float(i) / rate
		phase += TAU * (to + (from - to) * exp(-time * fall)) / rate
		result[i] = tanh(sin(phase) * gain * exp(-time * decay)) * minf(i / 24.0, 1.0)
	return _release(result, seconds * 0.8, seconds * 0.2)


func _noise(seconds: float, low: float, high: float, decay: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * rate))
	for i: int in result.size():
		result[i] = rng.randf_range(-1.0, 1.0)
	_low_pass(result, high)
	_high_pass(result, low)
	_high_pass(result, low * 0.7)
	for i: int in result.size():
		result[i] *= exp(-float(i) / rate * decay)
	return _level(result, 0.9)


func _bell(seconds: float, pitch: float, decay: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * rate))
	for part: Array in [[1.0, 1.0, 1.0], [2.76, 0.7, 1.5], [4.07, 0.5, 2.1], [5.4, 0.45, 2.7], [8.93, 0.3, 4.0], [11.3, 0.2, 5.5]]:
		var step: float = TAU * pitch * part[0] * rng.randf_range(0.985, 1.015) / rate
		if step > PI * 0.9:
			continue
		for i: int in result.size():
			result[i] += sin(step * i) * part[1] * exp(-float(i) / rate * decay * part[2])
	return _level(result, 0.9)


# --- Shaping

func _join(a: PackedFloat32Array, b: PackedFloat32Array, volume: float) -> PackedFloat32Array:
	if b.size() > a.size():
		a.resize(b.size())
	for i: int in b.size():
		a[i] += b[i] * volume
	return _level(a, 0.95)


func _level(sound: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var loudest: float = 0.0001
	for value: float in sound:
		loudest = maxf(loudest, absf(value))
	for i: int in sound.size():
		sound[i] *= peak / loudest
	return sound


func _release(sound: PackedFloat32Array, hold: float, seconds: float) -> PackedFloat32Array:
	var first: int = int(hold * rate)
	for i: int in range(first, sound.size()):
		sound[i] *= maxf(1.0 - (i - first) / (seconds * rate), 0.0)
	return sound


func _drive(sound: PackedFloat32Array, gain: float) -> void:
	for i: int in sound.size():
		sound[i] = tanh(sound[i] * gain + 0.12) - 0.119


func _low_pass(sound: PackedFloat32Array, cut: float) -> void:
	var share: float = 1.0 - exp(-TAU * minf(cut, rate * 0.45) / rate)
	var low: float = 0.0
	for i: int in sound.size():
		low += (sound[i] - low) * share
		sound[i] = low


## With `loops`, the filter starts as the end of the sound leaves it.
func _high_pass(sound: PackedFloat32Array, cut: float, loops: bool = false) -> void:
	var share: float = 1.0 - exp(-TAU * cut / rate)
	var low: float = 0.0
	if loops:
		for i: int in range(maxi(sound.size() - rate, 0), sound.size()):
			low += (sound[i] - low) * share
	for i: int in sound.size():
		low += (sound[i] - low) * share
		sound[i] -= low


# --- Room and mastering

## Adds a room of `size` (0 to 1). Its echoes run through the loop twice, so they are already there at the start.
func add_room(amount: float, size: float, loops: bool = true) -> void:
	var send: PackedFloat32Array = []
	send.resize(frames)
	for i: int in frames:
		send[i] = (left[i] + right[i]) * 0.5
	# Deep notes stay dry, or the room turns to mud.
	_high_pass(send, 240.0)
	for side: int in 2:
		var wet: PackedFloat32Array = []
		wet.resize(frames)
		for comb: float in [0.0297, 0.0371, 0.0411, 0.0437]:
			var length: int = int((comb + side * 0.0007) * lerpf(0.6, 1.5, size) * rate)
			var line: PackedFloat32Array = []
			line.resize(length)
			var keep: float = lerpf(0.62, 0.84, size)
			var soft: float = 0.0
			var at: int = 0
			for lap: int in 2 if loops else 1:
				var is_last: bool = lap == 1 or not loops
				for i: int in frames:
					var echo: float = line[at]
					soft += (echo - soft) * 0.55
					line[at] = send[i] + soft * keep
					at += 1
					if at == length:
						at = 0
					if is_last:
						wet[i] += echo
		if side == 0:
			for i: int in frames:
				left[i] += wet[i] * amount * 0.25
		else:
			for i: int in frames:
				right[i] += wet[i] * amount * 0.25


## Evens out the volume, then raises everything to `loudness` (average level in decibels) without clipping.
func master(loudness: float, peak: float = 0.8) -> void:
	_high_pass(left, 30.0, true)
	_high_pass(right, 30.0, true)
	_brighten(left)
	_brighten(right)
	var mean: float = 0.0
	for i: int in frames:
		mean += left[i] * left[i] + right[i] * right[i]
	mean = sqrt(mean / (frames * 2.0)) + 0.00001
	var level: float = mean * 1.4
	var fast: float = 1.0 - exp(-1.0 / (0.02 * rate))
	var slow: float = 1.0 - exp(-1.0 / (0.16 * rate))
	# Starts as the end of the loop leaves it, so the volume does not jump at the seam.
	for i: int in range(maxi(frames - rate, 0), frames):
		var before: float = maxf(absf(left[i]), absf(right[i]))
		level += (before - level) * (fast if before > level else slow)
	for i: int in frames:
		var now: float = maxf(absf(left[i]), absf(right[i]))
		level += (now - level) * (fast if now > level else slow)
		var gain: float = pow(maxf(level / (mean * 2.0), 1.0), -0.4) / mean
		left[i] *= gain
		right[i] *= gain
	# The soft ceiling takes some loudness away, so the level is set in a few rounds.
	var target: float = db_to_linear(loudness)
	var push: float = target
	for attempt: int in 4:
		var energy: float = 0.0
		for i: int in range(0, frames, 5):
			var value: float = _ceiling(left[i] * push, peak)
			energy += value * value
		push *= clampf(target / (sqrt(energy / (frames / 5.0)) + 0.00001), 0.5, 1.6)
	for i: int in frames:
		left[i] = _ceiling(left[i] * push, peak)
		right[i] = _ceiling(right[i] * push, peak)


## Lifts what a phone's small speaker can play, so tunes do not vanish with the bass.
func _brighten(sound: PackedFloat32Array) -> void:
	var clear: PackedFloat32Array = sound.duplicate()
	_high_pass(clear, 650.0, true)
	for i: int in sound.size():
		sound[i] += clear[i] * 0.9


func _ceiling(value: float, peak: float) -> float:
	var knee: float = peak * 0.6
	var size: float = absf(value)
	if size <= knee:
		return value
	return signf(value) * (knee + (peak - knee) * tanh((size - knee) / (peak - knee)))


func save(path: String, loops: bool, stereo: bool) -> void:
	var channels: int = 2 if stereo else 1
	var pcm: PackedByteArray = []
	pcm.resize(frames * channels * 2)
	var energy: float = 0.0
	var loudest: float = 0.0
	for i: int in frames:
		energy += left[i] * left[i]
		loudest = maxf(loudest, absf(left[i]))
		pcm.encode_s16(i * channels * 2, clampi(int(left[i] * 32767.0), -32767, 32767))
		if stereo:
			pcm.encode_s16(i * 4 + 2, clampi(int(right[i] * 32767.0), -32767, 32767))
	var wav: PackedByteArray = "RIFF".to_ascii_buffer()
	wav.append_array(_u32(36 + pcm.size()))
	wav.append_array("WAVEfmt ".to_ascii_buffer())
	wav.append_array(_u32(16) + _u32(1 | channels << 16) + _u32(rate) + _u32(rate * channels * 2) + _u32(channels * 2 | 16 << 16))
	wav.append_array("data".to_ascii_buffer())
	wav.append_array(_u32(pcm.size()))
	wav.append_array(pcm)
	var stream: AudioStreamWAV = AudioStreamWAV.load_from_buffer(wav, {"compress/mode": 2})
	if loops:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	var error: Error = ResourceSaver.save(stream, path, ResourceSaver.FLAG_COMPRESS)
	print("%s %s: %.1f s, average %.1f dB, peak %.2f, seam %.3f, %d KB" % [
		path.get_file(), error_string(error), float(frames) / rate, linear_to_db(sqrt(energy / frames)), loudest,
		absf(left[0] - left[frames - 1]), FileAccess.get_file_as_bytes(path).size() / 1024,
	])


func _u32(value: int) -> PackedByteArray:
	var bytes: PackedByteArray = [0, 0, 0, 0]
	bytes.encode_u32(0, value)
	return bytes
