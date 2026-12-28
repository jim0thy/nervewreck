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
	save("guard", [tone("triangle", 210, 120, 0.25, 0.35), {"from": 2500, "to": 900, "time": 0.08, "level": 0.2}])
	save("pick", [{"from": 2600, "to": 1800, "time": 0.03, "level": 0.12}])
	save("device", range(3).map(func(i: int) -> Dictionary: return tone("square", 320, 90, 0.07, 0.16, i * 0.09)))
	save("door", [{"from": 300, "to": 900, "time": 0.5, "level": 0.35, "band": true, "attack": 0.2}, tone("sine", 70, 36, 0.5, 0.6, 0.42)])
	save("signal", range(4).map(func(i: int) -> Dictionary:
		return {"from": 1800 + i * 500, "to": 700, "time": 0.14, "level": 0.22, "delay": i * 0.13, "band": true, "q": 6}) \
		+ [tone("sine", 440, 431, 1.4, 0.06, 0.3)])
	save("weld", range(9).map(func(i: int) -> Dictionary:
		return {"from": 7000, "to": 3000, "time": 0.05 + (i % 3) * 0.03, "level": 0.3, "delay": i * 0.07, "high": true}) \
		+ [tone("saw", 100, 97, 0.75, 0.12)])

	# The threats
	save("crawler", range(6).map(func(i: int) -> Dictionary:
		return {"from": 3200, "to": 1500, "time": 0.05, "level": 0.3, "delay": i * 0.055, "band": true, "q": 5}) \
		+ [{"from": 900, "to": 90, "time": 0.3, "level": 0.6, "delay": 0.32}])
	save("screamer", [710, 757, 1130].map(func(f: int) -> Dictionary: return tone("saw", f, f * 1.7, 0.75, 0.07, 0.0, 0.12)) \
		+ [{"from": 1500, "to": 3400, "time": 0.75, "level": 0.3, "band": true, "q": 3, "attack": 0.1}])
	save("stalker", [tone("saw", 74, 36, 0.8, 0.3, 0.0, 0.15), {"from": 240, "to": 70, "time": 0.7, "level": 0.8, "attack": 0.1}])
	save("bloom", [tone("sine", 60, 130, 0.6, 0.5, 0.0, 0.3), {"from": 700, "to": 200, "time": 0.6, "level": 0.4, "attack": 0.25, "band": true}])
	save("captain", [58.0, 87.0, 116.5].map(func(f: float) -> Dictionary: return tone("saw", f, f * 0.94, 1.0, 0.16, 0.0, 0.08)) \
		+ [{"from": 500, "to": 60, "time": 0.8, "level": 0.7}])
	save("die", [tone("saw", 190, 28, 1.0, 0.25), {"from": 1800, "to": 60, "time": 0.9, "level": 0.4}])
	save("shatter", range(12).map(func(i: int) -> Dictionary:
		return tone("square", 2400 - i * 150, 900 - i * 50, 0.06, 0.07, 0.03 + i * 0.035)) \
		+ [tone("sine", 130, 28, 0.7, 0.9), {"from": 6000, "to": 700, "time": 0.5, "level": 0.35, "high": true}])
	save("choke", [{"from": 3000, "to": 200, "time": 0.45, "level": 0.3, "band": true}, tone("sine", 240, 90, 0.4, 0.25)])

	# Hits counting up, chains and rewards. sounds.gd raises the pitch of tick, link, relic and flip.
	save("tick", [tone("square", 262, 262, 0.05, 0.09)])
	save("link", [tone("triangle", 294, 294, 0.22, 0.2)])
	save("relic", [tone("triangle", 294, 294, 0.7, 0.2, 0.0, 0.01), tone("triangle", 440, 440, 0.7, 0.2, 0.06, 0.01), tone("square", 588, 588, 0.06, 0.06)])
	save("flip", [{"from": 3000, "to": 900, "time": 0.07, "level": 0.3}, tone("triangle", 330, 330, 0.12, 0.12)])
	for n: int in [2, 3, 5]:
		save("slam%d" % n, [tone("sine", 190, 45, 0.22, 0.7), {"from": 3500, "to": 500, "time": 0.1, "level": 0.3}, tone("square", 110 * n, 110 * n, 0.12, 0.08)])
		var notes := [220, 262, 330, 440, 523, 659].slice(0, 6 if n == 5 else n + 1)
		save("surge%d" % n, range(notes.size()).map(func(i: int) -> Dictionary: return tone("square", notes[i], notes[i], 0.16, 0.1, i * 0.05)) \
			+ [{"from": 200, "to": 5000, "time": 0.35, "level": 0.3, "band": true, "attack": 0.2}, tone("sine", 120, 36, 0.6, 0.7, 0.05)])
	save("air", [{"from": 900, "to": 5000, "time": 0.3, "level": 0.25, "band": true, "attack": 0.08}, tone("triangle", 587, 880, 0.2, 0.14, 0.05)])
	var team := []
	for note: Array in [[147, 0.0], [220, 0.1], [294, 0.2], [440, 0.3]]:
		team += [tone("saw", note[0], note[0], 0.5 - note[1], 0.12, note[1]), tone("sine", 90, 50, 0.12, 0.5, note[1])]
	save("team", team)
	save("close", tune("triangle", [330, 392, 494, 659], [0.0, 0.09, 0.18, 0.3], 0.9, 0.22) \
		+ [{"from": 2400, "to": 300, "time": 1.1, "level": 0.25, "band": true, "attack": 0.3}])
	save("hush", [{"from": 200, "to": 3000, "time": 0.5, "level": 0.22, "band": true, "attack": 0.45}])
	save("rare", tune("triangle", [523, 659, 784, 1047, 1319], [0.0, 0.06, 0.12, 0.18, 0.24], 0.8, 0.16) + [tone("sine", 110, 55, 0.5, 0.5)])
	save("unlock", tune("square", [392, 494, 587], [0.0, 0.11, 0.22], 0.12, 0.07) + [tone("square", 784, 784, 0.6, 0.07, 0.33)])

	# The bass line under the heartbeat, played at different pitches.
	save("bass", [tone("triangle", 55, 55, 0.6, 0.2)])
	save("blip", [tone("square", 110, 110, 0.09, 0.05)])

	# The Matron creaks and hisses, the Choir is three voices not quite in tune, the Runner skitters.
	save("matron", [tone("saw", 52, 30, 0.9, 0.3, 0.0, 0.1), {"from": 4200, "to": 1200, "time": 0.8, "level": 0.3, "band": true, "q": 3, "attack": 0.15}] \
		+ range(4).map(func(i: int) -> Dictionary: return {"from": 2400, "to": 900, "time": 0.06, "level": 0.35, "delay": i * 0.09, "band": true, "q": 6}))
	save("choir", [196, 233, 277, 294].map(func(f: int) -> Dictionary: return tone("triangle", f, f * 1.06, 1.0, 0.13, 0.0, 0.25)) \
		+ [{"from": 600, "to": 2400, "time": 0.9, "level": 0.2, "band": true, "q": 4, "attack": 0.3}])
	save("egg", [tone("sine", 90, 60, 0.3, 0.4), {"from": 900, "to": 300, "time": 0.25, "level": 0.25, "band": true}])
	save("hatchling", range(5).map(func(i: int) -> Dictionary: return tone("square", 900 + i * 90, 1500, 0.05, 0.07, i * 0.06)))
	save("hatch", [{"from": 5000, "to": 500, "time": 0.3, "level": 0.5, "high": true}] + range(6).map(func(i: int) -> Dictionary: return tone("square", 700, 1400 + i * 80, 0.05, 0.07, 0.15 + i * 0.05)))
	save("form", [tone("saw", 49, 98, 1.3, 0.35, 0.1, 0.5), {"from": 300, "to": 5000, "time": 1.0, "level": 0.45, "band": true, "attack": 0.6}, tone("sine", 80, 28, 0.8, 0.9, 0.9)])
	save("runner", range(9).map(func(i: int) -> Dictionary:
		return {"from": 4600, "to": 2600, "time": 0.03, "level": 0.3, "delay": i * 0.04, "band": true, "q": 6}))

	# A charging attack, breaking it, the last breath, catching the Runner or losing it, and scrap.
	save("charge", range(3).map(func(i: int) -> Dictionary: return tone("saw", 98, 117, 0.16, 0.14, i * 0.2)) \
		+ [{"from": 200, "to": 1800, "time": 0.6, "level": 0.25, "band": true, "attack": 0.4}])
	save("broke", [{"from": 7000, "to": 400, "time": 0.4, "level": 0.6, "high": true}, tone("sine", 150, 30, 0.6, 0.9)] \
		+ tune("square", [523, 659, 784, 1047], [0.05, 0.11, 0.17, 0.25], 0.22, 0.08))
	save("last", [tone("sine", 55, 41, 1.6, 0.8, 0.25), {"from": 500, "to": 2600, "time": 0.9, "level": 0.3, "band": true, "attack": 0.7}, tone("sine", 1760, 1760, 1.2, 0.05, 0.3)])
	save("caught", tune("triangle", [392, 523, 659, 784, 1047], [0.0, 0.07, 0.14, 0.21, 0.3], 0.6, 0.18))
	save("fled", [tone("square", 440, 110, 0.4, 0.08), {"from": 2600, "to": 300, "time": 0.4, "level": 0.3, "band": true}])
	save("scrap", [tone("square", 988, 988, 0.05, 0.06), tone("square", 1319, 1319, 0.16, 0.06, 0.05), {"from": 5000, "to": 2500, "time": 0.05, "level": 0.2, "high": true}])
	quit()


func tone(type: String, from: float, to: float, time: float, level: float, delay := 0.0, attack := 0.004) -> Dictionary:
	return {"type": type, "from": from, "to": to, "time": time, "level": level, "delay": delay, "attack": attack}


func tune(type: String, notes: Array, delays: Array, time: float, level: float) -> Array:
	return range(notes.size()).map(func(i: int) -> Dictionary: return tone(type, notes[i], notes[i], time, level, delays[i]))


## One short sound: a tone, or filtered noise when no type is given.
func hit(out: PackedFloat32Array, h: Dictionary) -> void:
	var time: float = h.time
	var attack: float = h.get("attack", 0.004)
	var start := int(h.get("delay", 0.0) * RATE)
	var filter := Biquad.new()
	var low := Biquad.new()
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
				low.tune(freq, 0.8, false)
			var raw := rng.randf_range(-1, 1)
			v = raw - low.step(raw) if h.has("high") else filter.step(raw)
		var env := pow(h.level / 0.0001, t / attack) * 0.0001 if t < attack \
			else h.level * pow(0.0001 / h.level, (t - attack) / (time - attack)) as float
		out[start + i] += v * env


func shape(type: String, phase: float) -> float:
	match type:
		"saw": return phase * 2.0 - 1.0
		"square": return 1.0 if phase < 0.5 else -1.0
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
