extends Node
## Plays the sounds that sound-source/effects.py made, and the vibration that goes with them.

const SILENT := -80.0
const LOOPS := ["ship", "breath", "ring"] ## each on a bus of its own, except the ship, which never fades
const VOICES := 4 ## how many of the same sound can overlap
## What a card sounds like as it lands. The rest go by what they change.
const CARDS := {
	"burst": "rifle", "close": "rifle", "suppress": "rifle", "shotgun": "shotgun", "berserk": "shotgun", "flare": "flare",
	"breach": "blast", "fireball": "blast", "mine": "blast", "butt": "punch", "servo": "punch", "rivet": "rivet", "steady": "rivet",
	"rail": "rail", "execute": "rail", "sweep": "frost", "core": "frost", "coolant": "frost", "over": "turret", "drive": "turret",
	"adren": "inject", "pulse": "inject", "defib": "defib", "dress": "bandage", "stabil": "bandage", "scan": "scan",
	"firing": "rifle", "cornered": "shotgun", "finish": "rifle", "shock": "blast", "cry": "team", "grit": "punch", "weak": "scan", "scalpel": "rivet", "transfuse": "inject",
	"scream": "screamer", "radio": "far_radio", "distress": "team", "o2": "air",
	"numb": "inject", "arc": "turret", "overheat": "rail", "drillarm": "rivet", "protocol": "rail", "calc": "punch",
	"tracer": "rifle", "cover": "rifle", "auto": "rifle", "button": "inject", "relay": "turret", "shaped": "blast", "lockdown": "form", "purge": "frost", "triage": "bandage",
}
## These are never quite the same twice. Anything with a tune in it stays in tune.
const VARIED := ["shot0", "shot1", "shot2", "rifle", "shotgun", "flare", "blast", "punch", "rivet", "rail", "frost", "turret", "guard", "hurt", "pick",
	"crawler", "screamer", "stalker", "bloom", "hatchling", "hatch", "runner", "stowaway", "sleeper", "sentinel", "shatter", "scrap", "door", "tap", "whoosh", "deal", "stamp"]

## Vibration, as [seconds in, milliseconds, strength from 0 to 1]. Short ones feel like a tap, and
## a long weak one after a short strong one feels heavy. Only what matters has one, so that it
## still means something forty minutes in. One never cuts off a heavier one.
const FEEL := {
	"beat": [[0.0, 30, 0.5], [0.17, 20, 0.35]],
	"tap": [[0.0, 10, 0.5]],
	"knock": [[0.0, 25, 0.75]],
	"warn": [[0.0, 15, 0.9], [0.09, 15, 0.9]],
	"gain": [[0.0, 15, 0.6], [0.09, 30, 0.9]],
	"thud": [[0.0, 45, 1.0], [0.06, 90, 0.5]],
	"kill": [[0.0, 55, 1.0], [0.07, 160, 0.55]],
	"crush": [[0.0, 500, 1.0]],
}

var vibrate := true
var _felt := 0 # how heavy the last vibration was, by its place in FEEL
var _felt_until := 0
var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(0, muted)

var _voices := {} # the players of each sound, the one that started longest ago first
var _far: Array[String] = [] ## noises from somewhere else on the ship
var _far_in := 8.0


func _ready() -> void:
	for file in ResourceLoader.list_directory("res://sounds"):
		if not file.ends_with(".wav"):
			continue
		var id := file.get_basename()
		var p := _add_voice(load("res://sounds/" + file))
		_voices[id] = [p]
		if id.begins_with("far_"):
			_far.append(id)
		if id in LOOPS:
			p.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			p.stream.loop_end = roundi(p.stream.get_length() * p.stream.mix_rate)
			if id != "ship":
				p.bus = id
				AudioServer.set_bus_volume_db(AudioServer.get_bus_index(id), SILENT)
			p.play()


func _add_voice(sound: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = sound
	add_child(p)
	return p


## A player for this sound that is safe to set up: one that has finished, a new one, or the one
## that started longest ago, cut short. music.gd says why a playing one's volume must not change.
func _voice(id: String) -> AudioStreamPlayer:
	var all: Array = _voices[id]
	var at := all.find_custom(func(v: AudioStreamPlayer) -> bool: return not v.playing)
	var p: AudioStreamPlayer = _add_voice(all[0].stream) if at < 0 and all.size() < VOICES else all.pop_at(maxi(at, 0))
	p.stop() # lets go of the last play, even one that has only just run out
	all.append(p)
	return p


func play(id: String, level := 1.0, pitch := 1.0) -> void:
	var p := _voice(id)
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


func feel(id: String) -> void:
	var weight := FEEL.keys().find(id)
	var now := Time.get_ticks_msec()
	if not vibrate or (now < _felt_until and weight < _felt):
		return
	_felt = weight
	_felt_until = now + int(FEEL[id][-1][0] * 1000) + FEEL[id][-1][1]
	for part: Array in FEEL[id]:
		if part[0]:
			_after(part[0], func() -> void:
				if _felt == weight:
					Input.vibrate_handheld(part[1], part[2]))
		else:
			Input.vibrate_handheld(part[1], part[2])


## Called on every heartbeat, so the breathing and ringing ears follow it too.
func beat(panic: int, gap: float) -> void:
	_far_in -= gap
	if _far_in < 0:
		_far_in = randf_range(9, 24)
		if panic < 90:
			play(_far.pick_random(), randf_range(0.5, 1.0), randf_range(0.8, 1.15))
	var p := panic / 100.0
	play("beat", minf(1, 0.12 + 0.8 * p * p))
	if panic >= 90:
		feel("beat")
	_fade("ring", 0.025 if panic >= 90 else 0.0, 0.8)
	var deep := (panic - 55) / 45.0 * 0.3 if panic >= 65 else 0.0
	_fade("breath", deep, 0.2)
	_after(0.25, _fade.bind("breath", deep * 0.1, 0.2))


## power runs from 0 to 1.
func shot(power: float) -> void:
	play("shot%d" % (0 if power < 0.25 else 1 if power < 0.7 else 2), 0.5 + power * 0.5)
	Music.duck(power)
	feel("tap" if power < 0.25 else "knock" if power < 0.7 else "thud")


## A break: everything stops at once, then the ship comes back.
func dead_air(seconds: float) -> void:
	for id: String in _voices:
		if not id in LOOPS:
			for p: AudioStreamPlayer in _voices[id]:
				p.stop()
	AudioServer.set_bus_volume_db(0, SILENT)
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(v)), 0.001, 1.0, 0.1)


func _after(seconds: float, what: Callable) -> void:
	get_tree().create_timer(seconds).timeout.connect(what)


func _fade(id: String, level: float, time: float) -> void:
	var bus := AudioServer.get_bus_index(id)
	create_tween().tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bus, v), AudioServer.get_bus_volume_db(bus), maxf(SILENT, linear_to_db(level)), time)
