extends Control
## The fight: shows a run, takes input, and hands the steps the rules return to Playback.

signal moved ## a step has been shown, or the turn's steps are all done
signal over ## the room is finished
signal menu_pressed

const SCENE_HEAD := 40.0 ## the strip with the relics and the menu button
## By multiplier: how red the corridor and the crew are lit, and how strongly the cards burn.
const RED := {1: 0.0, 2: 0.12, 3: 0.5, 5: 0.95}
const ALARM := {1: 0.0, 2: 0.0, 3: 0.5, 5: 1.0}
const RULE_H := 24.0 ## the strip that says what is special about this room
## The corridor's light in each kind of room, over its usual colours.
const TINTS := {"steam": Color(1.3, 0.95, 0.7), "cold": Color(0.65, 0.95, 1.5), "thin": Color(0.8, 1.15, 0.8), "fuel": Color(1.35, 1.15, 0.5), "breach": Color(0.95, 0.7, 1.45), "nest": Color(0.6, 1.35, 0.75), "bridge": Color(1.35, 0.7, 0.75)}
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
var _shape := Look.PHONE
var _above := 0.0
var _rule := {}
var _strip := Control.new()

@onready var column: Control = $Column
@onready var scene: Control = $Column/Scene
@onready var stage: Control = $Stage
@onready var row: HBoxContainer = $Column/Scene/Threats
@onready var tunnel: ColorRect = $Column/Scene/Tunnel
@onready var crew: Control = $Column/Scene/Crew
@onready var intel: Control = $Column/Scene/Intel
@onready var relics: HBoxContainer = $Column/Scene/Head/Relics
@onready var gauge: Control = $Column/Below/Parts/Bars/Gauge
@onready var vitals: Control = $Column/Below/Parts/Bars/Vitals
@onready var top: Label = $Column/Below/Parts/Desk/Info/Lines/Top
@onready var sub: Label = $Column/Below/Parts/Desk/Info/Lines/Sub
@onready var hand: Control = $Column/Below/Parts/Desk/Table/Hand
@onready var fire: Control = $Column/Below/Parts/Desk/Table/Fire
@onready var air: Control = $Column/Below/Parts/Desk/Footer/Row/Air
@onready var bars: BoxContainer = $Column/Below/Parts/Bars
@onready var desk: BoxContainer = $Column/Below/Parts/Desk
@onready var info: Control = $Column/Below/Parts/Desk/Info
@onready var table: Control = $Column/Below/Parts/Desk/Table
@onready var footer: MarginContainer = $Column/Below/Parts/Desk/Footer
@onready var effects: Control = $Effects
@onready var playback: Node = $Playback
var end := Look.button("End turn", "end")


func _ready() -> void:
	fire.hand = hand
	_strip.mouse_filter = MOUSE_FILTER_IGNORE
	_strip.set_anchors_preset(PRESET_TOP_WIDE)
	_strip.draw.connect(_draw_rule)
	scene.add_child(_strip)
	hand.picked.connect(_pick)
	hand.aimed.connect(_aim)
	hand.played.connect(func(i: int) -> void: _run(Rules.play(state, i)))
	end.custom_minimum_size.x = 160
	end.pressed.connect(func() -> void:
		if can_act():
			_run(Rules.end_turn(state)))
	footer.get_node("Row").add_child(end)
	$Column/Scene/Head/Menu.pressed.connect(func() -> void:
		if not playback.busy:
			menu_pressed.emit())
	resized.connect(_layout)
	table.resized.connect(_fill_table)
	scene.resized.connect(_place_stage)
	resized.connect(intel.close) # its lines are as wide as the screen was


## Lays the fight out for a screen. safe is the part of it that nothing covers.
func fit(safe: Rect2) -> void:
	_shape = Look.shape(safe)
	var wide := _shape == Look.WIDE
	var above := safe.position.y
	var left := safe.position.x
	var right := safe.end.x - size.x
	for part: Control in [$Column/Scene/Head, crew, intel, effects]:
		part.offset_left = left
		part.offset_right = right
	row.offset_left = left + 6
	row.offset_right = right - 6
	$Column/Scene/Head.offset_top = above
	$Column/Scene/Head.offset_bottom = above + 48
	_above = above
	_strip.offset_left = left
	_strip.offset_right = right
	$Column/Below.add_theme_constant_override("margin_left", int(left))
	$Column/Below.add_theme_constant_override("margin_right", int(-right))

	# On a wide screen: panic beside health, then the words, the cards and the button side by side.
	bars.vertical = not wide
	desk.vertical = not wide
	footer.get_node("Row").vertical = wide
	gauge.bleed = Vector2(Look.BLEED, 0 if wide else Look.BLEED)
	vitals.bleed = Vector2(0 if wide else Look.BLEED, Look.BLEED)
	for bar: Control in [gauge, vitals]:
		bar.size_flags_horizontal = SIZE_EXPAND_FILL
	info.custom_minimum_size.x = 360 if wide else 0
	footer.custom_minimum_size.x = 240 if wide else 0
	table.size_flags_horizontal = SIZE_EXPAND_FILL
	air.custom_minimum_size.y = 60 if wide else 0
	end.custom_minimum_size.y = 80 if wide else 52
	hand.widest = 82.0 if _shape == Look.PHONE else 100.0
	crew.zoom = 1.5 if wide else 1.0
	var zoom := 1.3 if wide else 1.0
	table.custom_minimum_size.y = 174 * zoom
	fire.scale = Vector2(zoom, zoom)
	hand.scale = fire.scale
	_fill_table()
	var below := int(maxf(12, size.y - safe.end.y))
	$Column/Below.add_theme_constant_override("margin_bottom", below if wide else 0)
	footer.add_theme_constant_override("margin_bottom", 0 if wide else below)
	_layout()


func _fill_table() -> void:
	hand.size = table.size / hand.scale
	fire.size.x = hand.size.x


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
	row.offset_top = _above + SCENE_HEAD + (RULE_H if _rule else 0.0)
	_strip.offset_top = _above + SCENE_HEAD
	_strip.offset_bottom = _strip.offset_top + RULE_H
	_strip.visible = not _rule.is_empty() and not _intro
	row.offset_bottom = -90.0 if _intro else -44 + minf(24, _above)
	var room := size.x + row.offset_right - row.offset_left
	var wide := _shape == Look.WIDE
	for t in threats:
		t.biggest = 3.0 if wide else 2.0
		t.custom_minimum_size.x = (420.0 if wide else 250.0) if threats.size() == 1 else minf([158, 190, 330][_shape], room / threats.size())
	_place_column()
	_place_stage()


## Follows the shaking stage. On the first screen it leaves room for the words.
func _place_column() -> void:
	column.offset_left = stage.position.x
	column.offset_right = stage.position.x
	column.offset_top = stage.position.y
	column.offset_bottom = stage.position.y - (size.y * 0.34 if _intro else 0.0)


## The corridor sits behind the threats, or behind everything on a bigger screen.
func _place_stage() -> void:
	stage.size = scene.size if _shape == Look.PHONE else size
	stage.floor_at = scene.size.y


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
	var rule := Rules.house_rule(state)
	if rule != _rule:
		_rule = rule
		var kind: String = Rules.hazard(state)
		stage.tint = TINTS.get(kind if kind else Rules.room(state).type if state.at else "", Color.WHITE)
		_layout()
		_strip.queue_redraw()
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


func _draw_rule() -> void:
	if _rule.is_empty():
		return
	var words: String = _rule.name + ": "
	var x := (_strip.size.x - Look.measure(words + _rule.text, 19)) / 2
	_strip.draw_rect(Rect2(-Look.BLEED, 0, _strip.size.x + Look.BLEED * 2, RULE_H - 2), Color(Look.INK, 0.75))
	x += Look.text(_strip, Vector2(x, 11), words, 19, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	Look.text(_strip, Vector2(x, 11), _rule.text, 19, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)


## Walking in: what is special about this room, in big letters.
func announce() -> void:
	if _rule:
		effects.banner(gauge.global_position.y - 60, _rule.name, _rule.text, Look.RED if Rules.room(state).type == "bridge" else Look.ORANGE)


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
	# They overlap once there are too many for the strip.
	relics.add_theme_constant_override("separation", mini(-6, int(260.0 / maxi(1, state.relics.size() - 1)) - 40))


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
		var ahead_of: Dictionary = then.threats[i] if then.threats[i].id == state.threats[i].id else {"hp": 0, "charge": 0} # something else has taken its place
		threats[i].show_state(state.threats[i], ahead_of, i == state.target, times)
	var actor: String = Data.CARDS[state.hand[hand.pick]].crew if picked else state.edge
	crew.show_state(state, state.edge if actor == "" or Data.CREW[actor].immune else actor)
	hand.modulate = Color(0.6, 0.6, 0.6) if busy else Color.WHITE
	end.modulate = Color(1.0, 0.35, 0.3) if state.last else Color.WHITE # the last breath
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
	stage.red = move_toward(stage.red, 1.0 if state.last else RED[mood], delta * 1.6)
	stage.drained = state.last and state.status == "play"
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
	stage.position = Vector2(x, x / 3)
	_place_column()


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
