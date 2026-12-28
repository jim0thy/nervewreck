extends Node
## Plays the sounds that tools/make_sounds.gd made, and the vibration that goes with them.

const SILENT := -80.0
const LOOPS := ["ship", "breath", "ring"]

var vibrate := true
var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, muted)

var _players := {}
var _bar := 0


func _ready() -> void:
	for file in ResourceLoader.list_directory("res://sounds"):
		if not file.ends_with(".wav"):
			continue
		var id := file.get_basename()
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sounds/" + file)
		p.max_polyphony = 4
		add_child(p)
		_players[id] = p
		if id in LOOPS:
			p.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			p.stream.loop_end = p.stream.data.size() / 2
			p.volume_db = 0.0 if id == "ship" else SILENT
			p.play()


func play(id: String, level := 1.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _players[id]
	p.volume_db = linear_to_db(level)
	p.pitch_scale = pitch
	p.play()


## The same sound, this many semitones higher.
func note(id: String, semitones: float, level := 1.0) -> void:
	play(id, level, pow(2, semitones / 12))


## strength runs from 0 to 1.
func buzz(ms: int, strength: float) -> void:
	if vibrate:
		Input.vibrate_handheld(ms, clampf(strength, 0.05, 1.0))


## Called on every heartbeat, so the bass, breathing and ringing ears all follow it.
func beat(panic: int, gap: float) -> void:
	# A bass line that gains a layer at each step of the multiplier.
	var step := 3 if panic >= 90 else 2 if panic >= 65 else 1 if panic >= 40 else 0
	var root: float = [55.0, 55.0, 65.4, 49.0][(_bar >> 2) & 3]
	_bar += 1
	if step >= 1:
		play("bass", 1.0, root / 55)
	if step >= 2:
		for d: float in [0.5, 0.75]:
			_after(gap * d, play.bind("blip", 1.0, root / 55))
	if step >= 3:
		var notes := [4.0, 4.76, 6.0, 4.76]
		for i in 4:
			_after(gap * i / 4, play.bind("blip", 0.7, root * notes[i] / 110))
	var p := panic / 100.0
	play("beat", minf(1, 0.12 + 0.8 * p * p))
	if panic >= 65:
		buzz(35, p * 0.6)
		_after(0.17, buzz.bind(25, p * 0.4))
	_fade("ring", 0.04 if panic >= 90 else 0.0, 0.8)
	var deep := (panic - 55) / 45.0 * 0.3 if panic >= 65 else 0.0
	_fade("breath", deep, 0.2)
	_after(0.25, _fade.bind("breath", deep * 0.1, 0.2))


## power runs from 0 to 1.
func shot(power: float) -> void:
	play("shot%d" % (0 if power < 0.25 else 1 if power < 0.7 else 2), 0.5 + power * 0.5)
	buzz(40 + int(power * 140), 0.35 + power * 0.65)


## A break: everything stops at once, then the ship fades back in.
func dead_air(seconds: float) -> void:
	for id: String in _players:
		if not id in LOOPS:
			_players[id].stop()
	AudioServer.set_bus_volume_db(0, SILENT)
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(v)), 0.001, 1.0, 1.2)


func _after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(what)


func _fade(id: String, level: float, time: float) -> void:
	create_tween().tween_property(_players[id], "volume_db", maxf(SILENT, linear_to_db(level)), time)
