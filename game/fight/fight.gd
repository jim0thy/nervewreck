extends Control
## The fight: shows a run, takes input, and hands the steps the rules return to Playback.

signal moved ## a step has been shown, or the turn's steps are all done
signal over ## the room is finished
signal menu_pressed

const SCENE_HEAD := 40.0 ## the strip with the relics and the menu button
## By multiplier: how red the corridor and the crew are lit, and how strongly the cards burn.
const RED := {1: 0.0, 2: 0.12, 3: 0.5, 5: 0.95}
const ALARM := {1: 0.0, 2: 0.0, 3: 0.5, 5: 1.0}
const FIRE := {1: 0.0, 2: 0.0, 3: 0.55, 5: 1.0}
const JOLT := [0.0, -1.0, 0.8, -0.5, 0.25, 0.0]

var state := {} ## what is on the screen
var locked := false ## a panel is open over the fight
var threats: Array[Threat] = []
var _drawn := [] # the fight and threats that are on the screen
var _pulse := 0.0
var _jolt := 0.0
var _jolt_power := 0.0
var _intro := false

@onready var column: Control = $Column
@onready var scene: Control = $Column/Scene
@onready var stage: Control = $Column/Scene/Stage
@onready var row: HBoxContainer = $Column/Scene/Threats
@onready var tunnel: ColorRect = $Column/Scene/Tunnel
@onready var crew: Control = $Column/Scene/Crew
@onready var intel: Control = $Column/Scene/Intel
@onready var relics: HBoxContainer = $Column/Scene/Head/Relics
@onready var gauge: Control = $Column/Gauge
@onready var vitals: Control = $Column/Vitals
@onready var top: Label = $Column/Info/Lines/Top
@onready var sub: Label = $Column/Info/Lines/Sub
@onready var hand: Control = $Column/Table/Hand
@onready var fire: Control = $Column/Table/Fire
@onready var air: Control = $Column/Footer/Row/Air
@onready var effects: Control = $Effects
@onready var playback: Node = $Playback
var end := Look.button("End turn", "end")


func _ready() -> void:
	fire.hand = hand
	hand.picked.connect(_pick)
	hand.aimed.connect(_aim)
	hand.played.connect(func(i: int) -> void: _run(Rules.play(state, i)))
	end.custom_minimum_size.x = 160
	end.pressed.connect(func() -> void:
		if can_act():
			_run(Rules.end_turn(state)))
	$Column/Footer/Row.add_child(end)
	$Column/Scene/Head/Menu.pressed.connect(func() -> void:
		if not playback.busy:
			menu_pressed.emit())
	resized.connect(_layout)
	resized.connect(intel.close) # its lines are as wide as the screen was


## above and below are the parts of the screen that the phone covers.
func fit(above: float, below: float) -> void:
	$Column/Scene/Head.offset_top = above
	$Column/Scene/Head.offset_bottom = above + 48
	row.offset_top = above + SCENE_HEAD
	$Column/Footer.add_theme_constant_override("margin_bottom", int(maxf(12, below)))
	_layout()


## The first screen shows only the corridor and what is waiting in it.
func set_intro(on: bool) -> void:
	_intro = on
	for part: Control in column.get_children():
		part.visible = not on or part == scene
	$Column/Scene/Head.visible = not on
	for t in threats:
		t.bare = on
		t.queue_redraw()
	_layout()


func _layout() -> void:
	column.offset_bottom = -size.y * 0.34 if _intro else 0.0
	row.offset_bottom = -90.0 if _intro else -44 + minf(24, row.offset_top - SCENE_HEAD)
	for t in threats:
		t.custom_minimum_size.x = 250.0 if threats.size() == 1 else minf(158, (size.x - 12) / threats.size())


func can_act() -> bool:
	return not playback.busy and not locked and state.get("status") == "play"


## The state to save: never a half-counted hit.
func true_state() -> Dictionary:
	return playback.landing if playback.landing else state


func show_run(s: Dictionary) -> void:
	state = s
	_let_go()
	render()


func _let_go() -> void:
	hand.pick = -1
	intel.close()


func _run(steps: Array) -> void:
	if steps:
		_let_go()
		playback.run(steps)


# What the player sees

## thrown_to is where a card that has just been played flies.
func render(thrown_to := Vector2.INF) -> void:
	var drawn := [state.fights, state.threats.map(func(t: Dictionary) -> String: return t.id)]
	if drawn != _drawn:
		_drawn = drawn
		_place_threats()
	if relics.get_children().map(func(x: Node) -> String: return x.name) != state.relics:
		_place_relics()
	hand.show_cards(state.hand, range(state.hand.size()).map(func(i: int) -> Dictionary: return Words.effect(state, i)), thrown_to)
	view()


func _place_threats() -> void:
	for t in threats:
		t.queue_free()
	threats.clear()
	for i: int in state.threats.size():
		var t := Threat.new(state.threats[i].id, i)
		t.tapped.connect(_tap_threat.bind(i))
		row.add_child(t)
		threats.append(t)
	_layout()


func _place_relics() -> void:
	for old in relics.get_children():
		relics.remove_child(old)
		old.queue_free()
	for id: String in state.relics:
		var icon := TextureRect.new()
		icon.name = id
		icon.texture = Look.card_picture(id)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		relics.add_child(icon)


## Everything that also changes while a card is only being looked at.
func view(warning := "") -> void:
	var picked: bool = hand.pick >= 0
	var busy: bool = playback.busy
	var then := Rules.after(state, hand.pick) if picked else state # the run once the picked card is played
	var looking: bool = state.status == "play" and not busy
	var cast := Rules.forecast(then) if looking and then.status == "play" else {}
	gauge.show_state(state, then, then.stats.breaks.size() > state.stats.breaks.size())
	vitals.show_state(state, then, looking, cast)
	air.show_state(state, then, busy)
	var times := Rules.mult(then)
	for i in threats.size():
		threats[i].show_state(state.threats[i], then.threats[i].hp, i == state.target, times)
	var actor: String = Data.CARDS[state.hand[hand.pick]].crew if picked else state.edge
	crew.show_state(state, state.edge if actor == "" or Data.CREW[actor].immune else actor)
	hand.modulate = Color(0.6, 0.6, 0.6) if busy else Color.WHITE
	end.modulate.a = 0.45 if busy else 1.0
	if busy:
		_say(playback.said)
		return
	var ahead := Words.outlook(then, cast)
	if picked:
		_say("%s: %s" % [Data.CARDS[state.hand[hand.pick]].name, Words.effect(state, hand.pick).long], ahead.words, ahead.bad)
	else:
		var tip := ""
		if cast and not ahead.bad:
			tip = "End the turn here for a close call: +1 oxygen." if cast.close else "If panic reaches %d, the %s breaks." % [Rules.limit(state), state.edge]
		_say(warning if warning else ahead.words, tip, ahead.bad)


func _say(line: String, under := "", bad := false) -> void:
	top.text = line
	sub.text = under
	sub.add_theme_color_override("font_color", Look.WARN if bad else Look.SOFT)


func _process(delta: float) -> void:
	if state.is_empty():
		return
	# The mood of the room follows panic alone, whatever relics do to the multiplier.
	var mood := Rules.curve(state.panic)
	stage.red = move_toward(stage.red, RED[mood], delta * 1.6)
	crew.alarm = move_toward(crew.alarm, ALARM[mood], delta * 1.6)
	for t in threats:
		t.set_alarm(crew.alarm)
	_pulse = move_toward(_pulse, 0, delta * 3)
	stage.pulse = _pulse if state.panic >= 65 else 0.0
	var reach: float = tunnel.material.get_shader_parameter("reach")
	tunnel.material.set_shader_parameter("reach", lerpf(reach, 1.25 - state.panic * 0.0042, 1 - exp(-delta * 4)))
	hand.enabled = can_act()
	fire.want = FIRE[mood] if state.status == "play" and state.hand else 0.0
	_jolt = move_toward(_jolt, 0, delta)
	var x := 0.0
	if _jolt > 0 and not Look.still:
		var at := clampf(1 - _jolt / (0.16 + (_jolt_power - 4) / 50), 0, 1) * 5
		x = lerpf(JOLT[int(at)], JOLT[mini(5, int(at) + 1)], fmod(at, 1)) * _jolt_power
	column.position = Vector2(x, x / 3)


## power runs from 0 to 1.
func shake(power: float) -> void:
	_jolt = 0.16 + power * 0.32
	_jolt_power = 4 + power * 16


func beat() -> void:
	gauge.beat()
	if not Look.still:
		_pulse = 1.0


# Input

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		playback.hurry = playback.busy
		if intel.shown >= 0 and not row.get_global_rect().has_point(event.position):
			intel.close()


func _pick(i: int) -> void:
	if not can_act():
		return
	if Rules.can_play(state, i):
		hand.pick = i
		Sounds.play("pick")
		Sounds.buzz(10, 0.3)
		view()
	else:
		hand.pick = -1
		view("Not enough oxygen for that card")
	hand.settle()


## Aims at the living threat nearest to the thumb.
func _aim(x: float) -> void:
	if not _single():
		return
	var best: int = state.target
	var gap := INF
	for i in threats.size():
		var g := absf(threats[i].heart().x - x)
		if threats[i].alive() and g < gap:
			gap = g
			best = i
	if best != state.target:
		state.target = best
		Sounds.buzz(10, 0.3)
		view()


## Whether the picked card hits one threat.
func _single() -> bool:
	if hand.pick < 0:
		return false
	var c: Dictionary = Data.CARDS[state.hand[hand.pick]]
	return c.damage and not c.all


func _tap_threat(i: int) -> void:
	if not can_act():
		return
	state.target = i
	if _single():
		_run(Rules.play(state, hand.pick))
		return
	moved.emit()
	view()
	if intel.shown == i:
		intel.close()
	else:
		intel.open(i, state.threats[i], Rules.mult(state))
