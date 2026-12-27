extends SceneTree
## Makes every sound in res://sounds from code; there are no recordings.
## Run after changing a sound: godot --headless --path game -s tools/make_sounds.gd

const RATE := 22050
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 7
	# The ship: low notes that beat against each other, and air in the vents.
	var ship := hiss(10.0, 260, 0.6, 0.05)
	for f: float in [41.0, 43.3, 82.7]:
		mix(ship, wave("saw", 10.0, f, 130, 0.05))
	save("ship", ship)
	save("breath", hiss(4.0, 900, 1.4, 1.0))
	save("ring", wave("sine", 1.0, 6100, 0, 0.3))

	save("beat", [
		{"type": "sine", "from": 78, "to": 38, "time": 0.16, "level": 1.0},
		{"type": "sine", "from": 62, "to": 34, "time": 0.18, "level": 0.7, "delay": 0.17},
		# A phone's speaker can't play notes that low, so each thump has a knock on top.
		{"type": "triangle", "from": 210, "to": 90, "time": 0.07, "level": 0.25},
		{"type": "triangle", "from": 180, "to": 80, "time": 0.07, "level": 0.17, "delay": 0.17},
	])
	for n in 3:
		var p := [0.1, 0.45, 1.0][n] as float
		save("shot%d" % n, [
			{"from": 5000, "to": 180, "time": 0.18 + p * 0.5, "level": 0.35 + p * 0.6},
			{"type": "sine", "from": 150, "to": 32, "time": 0.2 + p * 0.5, "level": 0.4 + p * 0.5},
		])
	save("calm", [{"from": 1400, "to": 300, "time": 0.9, "level": 0.22, "band": true, "attack": 0.25}])
	save("fear", [{"from": 400, "to": 2200, "time": 0.35, "level": 0.22, "band": true, "attack": 0.2}])
	save("guard", [
		{"type": "triangle", "from": 210, "to": 120, "time": 0.25, "level": 0.35},
		{"from": 2500, "to": 900, "time": 0.08, "level": 0.2},
	])
	save("screamer", [
		{"type": "saw", "from": 710, "to": 1207, "time": 0.75, "level": 0.07, "attack": 0.12},
		{"type": "saw", "from": 757, "to": 1287, "time": 0.75, "level": 0.07, "attack": 0.12},
		{"type": "saw", "from": 1130, "to": 1921, "time": 0.75, "level": 0.07, "attack": 0.12},
		{"from": 1500, "to": 3400, "time": 0.75, "level": 0.3, "band": true, "q": 3, "attack": 0.1},
	])
	save("stalker", [
		{"type": "saw", "from": 74, "to": 36, "time": 0.8, "level": 0.3, "attack": 0.15},
		{"from": 240, "to": 70, "time": 0.7, "level": 0.8, "attack": 0.1},
	])
	save("die", [
		{"type": "saw", "from": 190, "to": 28, "time": 1.0, "level": 0.25},
		{"from": 1800, "to": 60, "time": 0.9, "level": 0.4},
	])
	save("pick", [{"from": 2600, "to": 1800, "time": 0.03, "level": 0.12}])
	quit()


## One short sound: a tone, or filtered noise when no type is given.
func hit(out: PackedFloat32Array, h: Dictionary) -> void:
	var time: float = h.time
	var attack: float = h.get("attack", 0.004)
	var start := int(h.get("delay", 0.0) * RATE)
	var filter := Biquad.new()
	var phase := 0.0
	for i in int(time * RATE):
		var t := float(i) / RATE
		var freq: float = h.from * pow(float(h.to) / h.from, t / time)
		var v: float
		if h.has("type"):
			phase = fmod(phase + freq / RATE, 1.0)
			v = shape(h.type, phase)
		else:
			if i % 16 == 0:
				filter.tune(freq, h.get("q", 0.8), h.has("band"))
			v = filter.step(rng.randf_range(-1, 1))
		var env := pow(h.level / 0.0001, t / attack) * 0.0001 if t < attack \
			else h.level * pow(0.0001 / h.level, (t - attack) / (time - attack)) as float
		out[start + i] += v * env


func shape(type: String, phase: float) -> float:
	match type:
		"saw": return phase * 2.0 - 1.0
		"triangle": return absf(phase * 4.0 - 2.0) - 1.0
	return sin(phase * TAU)


## A steady tone that loops cleanly, because it ends on a whole number of cycles.
func wave(type: String, seconds: float, freq: float, cut: float, level: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var filter := Biquad.new()
	if cut > 0:
		filter.tune(cut, 0.8, false)
	for i in range(-RATE, n): # one second for the filter to settle
		var v := shape(type, fposmod(i * freq / RATE, 1.0))
		if cut > 0:
			v = filter.step(v)
		if i >= 0:
			out[i] = v * level
	return out


## Filtered noise whose last half second fades into its start, so it loops.
func hiss(seconds: float, freq: float, q: float, level: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var fade := RATE / 2
	var filter := Biquad.new()
	filter.tune(freq, q, true)
	var raw := PackedFloat32Array()
	for i in n + fade:
		raw.append(filter.step(rng.randf_range(-1, 1)) * level)
	for i in fade:
		var k := float(i) / fade
		raw[i] = raw[i] * sqrt(k) + raw[n + i] * sqrt(1 - k)
	raw.resize(n)
	return raw


func mix(into: PackedFloat32Array, other: PackedFloat32Array) -> void:
	for i in into.size():
		into[i] += other[i]


func save(name: String, what: Variant) -> void:
	var data := PackedFloat32Array()
	if what is PackedFloat32Array:
		data = what
	else:
		var length := 0.0
		for h: Dictionary in what:
			length = maxf(length, h.time + h.get("delay", 0.0))
		data.resize(int(length * RATE) + 1)
		for h: Dictionary in what:
			hit(data, h)
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1, 1) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav("res://sounds/%s.wav" % name)


class Biquad:
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0

	func tune(freq: float, q: float, band: bool) -> void:
		var w := TAU * freq / RATE
		var alpha := sin(w) / (2 * q)
		var a0 := 1 + alpha
		b0 = (alpha if band else (1 - cos(w)) / 2) / a0
		b1 = 0.0 if band else (1 - cos(w)) / a0
		b2 = -b0 if band else b0
		a1 = -2 * cos(w) / a0
		a2 = (1 - alpha) / a0

	func step(x: float) -> float:
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		return y
