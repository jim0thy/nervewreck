extends Node
## Plays the sounds that sound-source/effects.py made, and the vibration that goes with them.

const SILENT := -80.0
const LOOPS := ["ship", "breath", "ring"]
## What a card sounds like as it lands. The rest go by what they change.
const CARDS := {
	"burst": "rifle", "close": "rifle", "suppress": "rifle", "shotgun": "shotgun", "berserk": "shotgun", "flare": "flare",
	"breach": "blast", "fireball": "blast", "mine": "blast", "butt": "punch", "servo": "punch", "rivet": "rivet", "steady": "rivet",
	"rail": "rail", "execute": "rail", "sweep": "frost", "core": "frost", "coolant": "frost", "over": "turret", "drive": "turret",
	"adren": "inject", "pulse": "inject", "defib": "defib", "dress": "bandage", "stabil": "bandage", "scan": "scan",
	"firing": "rifle", "cornered": "shotgun", "finish": "rifle", "shock": "blast", "cry": "team", "grit": "punch", "weak": "scan", "scalpel": "rivet", "transfuse": "inject",
	"scream": "screamer", "radio": "far_radio", "distress": "team", "o2": "air",
	"numb": "inject", "arc": "turret", "overheat": "rail", "drillarm": "rivet", "protocol": "rail", "calc": "punch",
}
## These are never quite the same twice. Anything with a tune in it stays in tune.
const VARIED := ["shot0", "shot1", "shot2", "rifle", "shotgun", "flare", "blast", "punch", "rivet", "rail", "frost", "turret", "guard", "hurt", "pick",
	"crawler", "screamer", "stalker", "bloom", "hatchling", "hatch", "runner", "shatter", "scrap", "door"]

var vibrate := true
var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, muted)

var _players := {}
var _far: Array[String] = [] ## noises from somewhere else on the ship
var _far_in := 8.0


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
		if id.begins_with("far_"):
			_far.append(id)
		if id in LOOPS:
			p.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			p.stream.loop_end = roundi(p.stream.get_length() * p.stream.mix_rate)
			p.volume_db = 0.0 if id == "ship" else SILENT
			p.play()


func play(id: String, level := 1.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = _players[id]
	p.volume_db = linear_to_db(level)
	p.pitch_scale = pitch * (randf_range(0.95, 1.05) if id in VARIED else 1.0)
	p.play()


## The sound of this card, or false if it has none of its own.
func card(id: String) -> bool:
	var sound: String = CARDS.get(Data.plain(id), "")
	if sound:
		play(sound)
	return sound != ""


## The same sound, this many semitones higher.
func note(id: String, semitones: float, level := 1.0) -> void:
	play(id, level, pow(2, semitones / 12))


## strength runs from 0 to 1.
func buzz(ms: int, strength: float) -> void:
	if vibrate:
		Input.vibrate_handheld(ms, clampf(strength, 0.05, 1.0))


## Called on every heartbeat, so the breathing and ringing ears follow it too.
func beat(panic: int, gap: float) -> void:
	_far_in -= gap
	if _far_in < 0:
		_far_in = randf_range(9, 24)
		if panic < 90:
			play(_far.pick_random(), randf_range(0.5, 1.0), randf_range(0.8, 1.15))
	var p := panic / 100.0
	play("beat", minf(1, 0.12 + 0.8 * p * p))
	if panic >= 65:
		buzz(35, p * 0.6)
		_after(0.17, buzz.bind(25, p * 0.4))
	_fade("ring", 0.025 if panic >= 90 else 0.0, 0.8)
	var deep := (panic - 55) / 45.0 * 0.3 if panic >= 65 else 0.0
	_fade("breath", deep, 0.2)
	_after(0.25, _fade.bind("breath", deep * 0.1, 0.2))


## power runs from 0 to 1.
func shot(power: float) -> void:
	play("shot%d" % (0 if power < 0.25 else 1 if power < 0.7 else 2), 0.5 + power * 0.5)
	Music.duck(power)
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
