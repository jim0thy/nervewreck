extends Node
## Plays the sounds that tools/make_sounds.gd made, and the vibration that goes with them.

const SHOTS := ["beat", "shot0", "shot1", "shot2", "calm", "fear", "guard", "screamer", "stalker", "die", "pick"]
const SILENT := -80.0

var vibrate := true
var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, muted)

var _players := {}
var _loops := {}


func _ready() -> void:
	for id: String in SHOTS:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sounds/%s.wav" % id)
		p.max_polyphony = 3
		add_child(p)
		_players[id] = p
	for id: String in ["ship", "breath", "ring"]:
		var stream: AudioStreamWAV = load("res://sounds/%s.wav" % id)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = 0.0 if id == "ship" else SILENT
		add_child(p)
		p.play()
		_loops[id] = p


func play(id: String, level := 1.0) -> void:
	_players[id].volume_db = linear_to_db(level)
	_players[id].play()


## strength runs from 0 to 1. Phones without a fine motor ignore it.
func buzz(ms: int, strength: float) -> void:
	if vibrate:
		Input.vibrate_handheld(ms, clampf(strength, 0.05, 1.0))


## Called on every heartbeat, so breathing and ringing ears follow it.
func beat(panic: int) -> void:
	var p := panic / 100.0
	play("beat", 0.12 + 0.8 * p * p)
	if panic >= 65:
		buzz(35, p * 0.6)
		get_tree().create_timer(0.17).timeout.connect(buzz.bind(25, p * 0.4))
	_fade("ring", 0.04 if panic >= 90 else 0.0, 0.8)
	var deep := (panic - 55) / 45.0 * 0.3 if panic >= 65 else 0.0
	_fade("breath", deep, 0.2)
	get_tree().create_timer(0.25).timeout.connect(_fade.bind("breath", deep * 0.1, 0.2))


func shot(power: float) -> void:
	play("shot%d" % (0 if power < 0.25 else 1 if power < 0.7 else 2), 0.5 + power * 0.5)
	buzz(40 + int(power * 140), 0.35 + power * 0.65)


## A break: everything stops at once, then the ship fades back in.
func dead_air(seconds: float) -> void:
	for p: AudioStreamPlayer in _players.values():
		p.stop()
	AudioServer.set_bus_volume_db(0, SILENT)
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(v)), 0.001, 1.0, 1.2)


func _fade(id: String, level: float, time: float) -> void:
	create_tween().tween_property(_loops[id], "volume_db", maxf(SILENT, linear_to_db(level)), time)
