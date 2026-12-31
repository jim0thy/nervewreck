extends Node
## The music: a bed for the place you are in, and layers over it that follow panic. Every
## piece has the same key and speed and is 16 or 32 seconds long, so any of them fit together.
## sound-source/music.py makes them.
##
## Each piece has a bus of its own, named after its file, and fades by the bus. Never change the
## volume of a player while it plays: Godot 4.8 can free the old volume while the audio thread is
## still reading it, and then the whole game closes. A bus's volume is safe to change.

const GRID := 0.125 ## seconds: every note, and every heartbeat, falls on this
const LOUDNESS := 0.55
## By multiplier: how loud each layer is.
const MIX := {
	1: {"bed": 1.0, "pulse": 0.0, "chase": 0.0, "dread": 0.0},
	2: {"bed": 0.85, "pulse": 0.6, "chase": 0.0, "dread": 0.0},
	3: {"bed": 0.7, "pulse": 0.65, "chase": 0.6, "dread": 0.0},
	5: {"bed": 0.6, "pulse": 0.7, "chase": 0.7, "dread": 0.85},
}
const REST := 16.0 ## how often, in seconds, the pulse may drop out for a while

var muted := false:
	set(value):
		muted = value
		AudioServer.set_bus_mute(_bus, muted)

var _bus := AudioServer.get_bus_index("Music")
var _players := {}
var _level := {} # how loud each piece is now
var _want := {} # how loud each piece should be; the rest fade out
var _bed := ""
var _web := OS.has_feature("web")
var _zero := 0.0 # when the music would have been at its start, by the clock
var _unpacked: Array[String] = []
var _unpack_in := 0.0
var _duck := 0.0
var _resting := false
var _rest_in := REST


func _ready() -> void:
	for file in ResourceLoader.list_directory("res://music"):
		if not file.ends_with(".ogg"):
			continue
		var p := AudioStreamPlayer.new()
		p.stream = load("res://music/" + file)
		p.stream.loop = true
		p.bus = file.get_basename()
		add_child(p)
		_players[p.bus] = p
		_set_level(p.bus, 0)


## Says what should be playing now. Safe to call on every frame.
func play(bed: String, pulse := "", times := 1) -> void:
	var mix: Dictionary = MIX[times]
	_bed = bed
	_want = {bed: mix.bed}
	if pulse:
		_want[pulse] = mix.pulse * (0.0 if _resting and times < 3 else 1.0)
		_want.chase = mix.chase
		_want.dread = mix.dread


## Browsers need each piece unpacked before it first plays, which takes long enough to drop a
## few frames. So this is called on the map, where nothing much moves. It does one at a time.
func warm(pieces: Array) -> void:
	if _unpack_in <= 0:
		for id: String in pieces:
			if _unpack(id):
				_unpack_in = 0.4
				return


## Returns whether there was anything to do.
func _unpack(id: String) -> bool:
	if not _web or id in _unpacked:
		return false
	AudioServer.register_stream_as_sample(_players[id].stream)
	_unpacked.append(id)
	return true


## The music steps back for a moment, so that something big can be heard. power runs from 0 to 1.
func duck(power: float) -> void:
	_duck = maxf(_duck, power)


## The nearest wait to this one that ends on the grid, so the heart beats in time with the music.
func to_beat(gap: float) -> float:
	if muted or not _bed or not _players[_bed].playing:
		return gap
	var now := _position()
	var wait := snappedf(now + gap, GRID) - now
	return wait if wait > 0.2 else gap


## How far into the bed we are. Browsers report it late, so there the clock is the better
## guide, unless the two have come apart because the page was asleep.
func _position() -> float:
	var p: AudioStreamPlayer = _players[_bed]
	var said := p.get_playback_position() + AudioServer.get_time_since_last_mix()
	if not _web:
		return said
	var long: float = p.stream.get_length()
	var timed := fposmod(_clock() - _zero, long)
	if absf(wrapf(timed - said, -long / 2, long / 2)) > 0.2:
		_zero = _clock() - said
		return said
	return timed


func _clock() -> float:
	return Time.get_ticks_usec() / 1e6


func _process(delta: float) -> void:
	_unpack_in -= delta
	_rest_in -= delta
	if _rest_in < 0:
		_rest_in = REST
		_resting = not _resting and randf() < 0.3
	_duck = move_toward(_duck, 0, delta * 1.4)
	AudioServer.set_bus_volume_linear(_bus, LOUDNESS * (1 - 0.7 * minf(1, _duck)))
	if _want.keys().any(func(id: String) -> bool: return not _players[id].playing):
		_start()
	for id: String in _players:
		var p: AudioStreamPlayer = _players[id]
		var want: float = _want.get(id, 0.0)
		# Tension arrives fast and leaves slowly.
		if _level[id] != want:
			_set_level(id, move_toward(_level[id], want, delta * (1.6 if want > _level[id] else 0.35)))
		if p.playing and not id in _want and not _level[id]:
			p.stop()


func _set_level(id: String, level: float) -> void:
	_level[id] = level
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(id), level)


## Starts every layer of a piece at once, silent ones too, so that they stay in step. They join
## whatever is playing at the same point, or start on any bar if nothing is.
func _start() -> void:
	for id: String in _want:
		_unpack(id)
	AudioServer.lock() # nothing moves on between asking and starting
	var at := randi_range(0, 7) * 2.0
	for other: AudioStreamPlayer in _players.values():
		if other.playing:
			at = fposmod(_clock() - _zero, 32) if _web else other.get_playback_position()
			if other.stream.get_length() > 20: # one of the long ones knows which half this is
				break
	_zero = _clock() - at
	for id: String in _want:
		var p: AudioStreamPlayer = _players[id]
		if not p.playing or not _level[id]:
			p.play(fmod(at, p.stream.get_length()))
	AudioServer.unlock()
