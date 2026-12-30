extends Control
## The fight: shows a run, takes input, and hands the steps the rules return to Playback.

signal moved ## a step has been shown, or the turn's steps are all done
signal over ## the room is finished
signal menu_pressed
signal deck_pressed

const SCENE_HEAD := 40.0 ## the strip with the relics and the menu button
const RULE_H := 30.0 ## the caption that says what is special about this room
## By multiplier: how red the panels are, and how strongly the table glows.
const ALARM := {1: 0.0, 2: 0.0, 3: 0.5, 5: 1.0}
const FIRE := {1: 0.0, 2: 0.0, 3: 0.55, 5: 1.0}
const JOLT := [0.0, -1.0, 0.8, -0.5, 0.25, 0.0]

var state := {} ## what is on the screen
var locked := false ## a panel is open over the fight
var threats: Array[Threat] = []
var _standing: Array = [] # the threats still alive when the room was last laid out
var _drawn := [] # the fight and threats that are on the screen
var _pulse := 0.0
var _jolt := 0.0
var _jolt_power := 0.0
var _shape := Look.PHONE
var _safe := Rect2()
var _near := 0.0 # how close the threats have come, from 0 to 1
var _punch := 0.0
var _tags := Control.new()
var _haul := Control.new() # what has been taken from a nest so far
var _out := Look.button("Get out", "go")
var _rule := {}
var _strip := Control.new()
var _pile := preload("res://fight/pile.gd").new()
var _aim_marks := preload("res://fight/aim.gd").new()
var tally := preload("res://fight/tally.gd").new() ## the damage done this turn
var tips: Array = [] ## the hints given so far, in any run
var spent := false # nothing left to play this turn
var _danger := preload("res://fight/danger.gd").new()
var _coach := preload("res://fight/coach.gd").new()
var _sure := false # End turn has been tapped once, and it would cost someone

@onready var column: Control = $Column
@onready var scene: Control = $Column/Scene
@onready var stage: Control = $Stage
@onready var row: Control = $Column/Scene/Threats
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
	_strip.draw.connect(_draw_rule)
	scene.add_child(_strip)
	_haul.mouse_filter = MOUSE_FILTER_IGNORE
	_haul.draw.connect(_draw_haul)
	scene.add_child(_haul)
	scene.add_child(_out)
	scene.move_child(intel, -1) # its words go over the button
	_out.custom_minimum_size.y = 0
	_out.add_theme_font_size_override("font_size", 24)
	_out.pressed.connect(func() -> void:
		if can_act():
			_run(Rules.leave(state)))
	_tags.mouse_filter = MOUSE_FILTER_IGNORE
	for part: Control in [_tags, stage.front]: # over the threats, under everything else
		row.add_sibling(part)
	hand.picked.connect(_pick)
	hand.aimed.connect(_aim)
	hand.played.connect(func(i: int) -> void: _run(Rules.play(state, i), state.hand[i]))
	end.custom_minimum_size.x = 160
	end.pressed.connect(_end_turn)
	_pile.pressed.connect(func() -> void:
		if can_act():
			_let_go()
			view()
			deck_pressed.emit())
	add_child(_pile)
	move_child(_pile, effects.get_index())
	_aim_marks.fight = self
	_aim_marks.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_aim_marks)
	move_child(_aim_marks, effects.get_index())
	add_child(tally)
	move_child(tally, effects.get_index())
	hand.landed.connect(func(at: Vector2, who: String) -> void: effects.ring(at, Look.CREW[who][0]))
	_danger.fight = self
	_danger.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_danger)
	move_child(_danger, effects.get_index())
	_coach.fight = self
	add_child(_coach)
	move_child(_coach, effects.get_index())
	info.item_rect_changed.connect(_place_pile)
	footer.get_node("Row").add_child(end)
	$Column/Scene/Head/Menu.pressed.connect(func() -> void:
		if not playback.busy:
			menu_pressed.emit())
	resized.connect(_layout)
	table.resized.connect(_fill_table)
	scene.resized.connect(_layout)
	var menu: Button = $Column/Scene/Head/Menu
	for look: String in ["normal", "hover", "pressed"]: # the paper is pale, so it needs a plate
		var style := Cut.new()
		style.fill = Look.INK
		style.shadow = 0
		menu.add_theme_stylebox_override(look, style)
	menu.add_theme_font_override("font", Look.LOUD)
	resized.connect(intel.close) # its lines are as wide as the screen was


## Lays the fight out for a screen. safe is the part of it that nothing covers.
func fit(safe: Rect2) -> void:
	_shape = Look.shape(safe)
	_safe = safe
	var wide := _shape == Look.WIDE
	var above := safe.position.y
	var left := safe.position.x
	var right := safe.end.x - size.x
	for part: Control in [$Column/Scene/Head, intel, effects]:
		part.offset_left = left
		part.offset_right = right
	$Column/Scene/Head.offset_top = above
	$Column/Scene/Head.offset_bottom = above + 48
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
	info.custom_minimum_size.x = 232 if wide else 0
	info.add_theme_constant_override("margin_right", 16 if wide else 62) # room for the pile
	for line: Label in [top, sub]:
		line.custom_minimum_size.x = 200 if wide else 280
	footer.custom_minimum_size.x = 214 if wide else 0
	table.size_flags_horizontal = SIZE_EXPAND_FILL
	air.custom_minimum_size.y = 60 if wide else 0
	end.custom_minimum_size.y = 80 if wide else 52
	hand.widest = 82.0 if _shape == Look.PHONE else 100.0
	var zoom := 1.3 if wide else 1.0
	table.custom_minimum_size.y = 174 * zoom
	fire.scale = Vector2(zoom, zoom)
	hand.scale = fire.scale
	_fill_table()
	var below := int(maxf(12, size.y - safe.end.y))
	$Column/Below.add_theme_constant_override("margin_bottom", below if wide else 0)
	footer.add_theme_constant_override("margin_bottom", 0 if wide else below)
	_layout()


## At the end of the line that says what comes next.
func _place_pile() -> void:
	hand.from = info.global_position + Vector2(info.size.x - 48, 0)
	_pile.position = info.global_position - global_position + Vector2(info.size.x - _pile.size.x - 6, 3 if _shape != Look.WIDE else info.size.y - _pile.size.y)


func _fill_table() -> void:
	hand.size = table.size / hand.scale
	fire.size.x = hand.size.x


## Stands the threats in the room, side by side, with the crew's heads in the corner. When one
## falls the others close up.
func _layout() -> void:
	_place_column()
	_place_pile.call_deferred()
	tally.size = Vector2(120, 62)
	tally.position = Vector2(_safe.end.x - 120, scene.size.y * (0.2 if _raid() else 0.5))
	stage.size = scene.size
	stage.front.size = scene.size
	var area := Rect2(_safe.position.x + 4, 0, minf(_safe.size.x, size.x) - 8, scene.size.y - 8)
	_strip.visible = not _rule.is_empty() and area.end.y - _safe.position.y > 150 # with less, walking in has to do
	_strip.position = Vector2(area.position.x, _safe.position.y + SCENE_HEAD + 2)
	_strip.size = Vector2(area.size.x, RULE_H)
	_strip.queue_redraw()
	var top := _safe.position.y + SCENE_HEAD + 14 + (RULE_H if _strip.visible else 0.0)
	area.position.y = top
	area.size.y -= top
	if area.size.x < 50 or area.size.y < 50:
		return
	crew.visible = area.size.y > 190 # on a short screen the threats need the room
	if crew.visible:
		var tall := clampf(area.size.y * (0.17 if _raid() else 0.21), 42, 76 if _raid() else 92)
		area.size.y -= tall + 4
		crew.lay(Rect2(area.position.x + 4, area.end.y + 4, tall * 3.9, tall))
	var raid := _raid()
	_out.visible = raid
	_haul.visible = raid
	if raid: # the way out, in the other corner
		if not crew.visible:
			area.size.y -= 38
		_out.size = Vector2(118, scene.size.y - area.end.y - 8)
		_out.position = Vector2(area.end.x - 122, area.end.y + 2)
		var from := area.position.x + (4 + 3.9 * (scene.size.y - area.end.y - 12) if crew.visible else 0.0)
		_haul.position = Vector2(from, area.end.y + 2)
		_haul.size = Vector2(_out.position.x - from, _out.size.y)
		_haul.queue_redraw()
		_lay_brood(area)
		return
	var here := threats.filter(func(t: Threat) -> bool: return t.alive())
	if here.is_empty():
		return
	var total: float = here.reduce(func(sum: float, t: Threat) -> float: return sum + Page.weight(t.id), 0.0)
	var x := area.position.x
	for t: Threat in here:
		var wide := area.size.x * Page.weight(t.id) / total
		t.lay(Rect2(x, area.position.y, wide, area.size.y), scene.size.y - area.end.y)
		x += wide


func _raid() -> bool:
	return not state.is_empty() and state.at and Rules.room(state).type == "nest"


## Eggs keep their places, so the room empties as you take them. The back row comes first.
func _lay_brood(area: Rect2) -> void:
	var n := threats.size()
	var rows := 1 if area.size.x / n > 110 or area.size.y < 150 else 2
	var across := ceili(float(n) / rows)
	var tall := area.size.y / (1.0 if rows == 1 else 1.86)
	var wide := area.size.x / (across + (0.0 if rows == 1 else 0.5))
	for i in n:
		var back := rows == 2 and i < across
		threats[i].lay(Rect2(area.position.x + wide * (i % across + (0.5 if rows == 2 and not back else 0.0)), area.position.y + (0.0 if back or rows == 1 else area.size.y - tall), wide, tall), 0)


## Where the next prize goes.
func haul_spot() -> Vector2:
	return _haul.global_position + Vector2(_haul.size.x - 24, _haul.size.y / 2)


## The prizes you will get away with.
func _draw_haul() -> void:
	var n: int = state.haul.size()
	var side := minf(_haul.size.y - 8, 34)
	var step := minf(side + 2, (_haul.size.x - side - 8) / maxi(1, n - 1))
	for i in n:
		_haul.draw_texture_rect(Look.picture("mark-haul-" + state.haul[i]), Rect2(_haul.size.x - 6 - side - step * (n - 1 - i), (_haul.size.y - side) / 2, side, side), false)


## Follows the shaking stage.
func _place_column() -> void:
	column.offset_left = stage.position.x
	column.offset_right = stage.position.x
	column.offset_top = stage.position.y
	column.offset_bottom = stage.position.y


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
	_sure = false
	hand.pick = -1
	intel.close()


## One tap ends the turn, unless that would kill you, use up the last breath or break someone.
## Then it takes two, but only while there is still something else you could do.
func _end_turn() -> void:
	if not can_act() or Rules.lesson_card(state):
		return
	var cast := Rules.forecast(state)
	if (cast.dead or cast.last or cast.breaks) and not _sure and not Rules.stuck(state):
		_let_go()
		hand.settle()
		_sure = true
		Sounds.play("hush")
		Sounds.feel("warn")
		view()
		return
	_run(Rules.end_turn(state))


func _run(steps: Array, card := "") -> void:
	if steps:
		_let_go()
		playback.run(steps, card)


# What the player sees

## thrown_to is where a card that has just been played flies.
func render(thrown_to := Vector2.INF) -> void:
	var drawn := [state.fights, state.threats.map(func(t: Dictionary) -> String: return t.id)]
	if drawn != _drawn:
		_drawn = drawn
		tally.clear()
		_place_threats()
	var rule := Rules.house_rule(state)
	if rule != _rule: # some change from turn to turn
		_rule = rule
		_layout()
	if relics.get_children().map(func(x: Node) -> String: return x.name) != state.relics:
		_place_relics()
	hand.show_cards(state.hand, range(state.hand.size()).map(func(i: int) -> Dictionary: return Words.effect(state, i)), thrown_to)
	view()
	hand.set_burns(_burns())


## For each card in the hand: 1 if it would kill a threat, whichever one it is aimed at, and 2 if
## it would clear the room.
func _burns() -> Array:
	if playback.busy or state.status != "play":
		return []
	return range(state.hand.size()).map(func(i: int) -> int:
		if not Rules.can_play(state, i):
			return 0
		var best := 0
		for at: int in range(state.threats.size()) if Rules.aims(state.hand[i]) else [state.target]:
			if state.threats[at].hp <= 0:
				continue
			var from := state.duplicate()
			from.target = at
			var then := Rules.after(from, i)
			if then.stats.breaks.size() > state.stats.breaks.size() or then.status == "lost":
				continue
			if then.status in ["cleared", "won"]:
				return 2
			for n: int in state.threats.size():
				if state.threats[n].hp > 0 and then.threats[n].hp <= 0 and not then.threats[n].fled:
					best = 1
		return best)


func _place_threats() -> void:
	for t in threats:
		t.tag.queue_free()
		t.queue_free()
	threats.clear()
	stage.setting = Page.setting(state)
	stage.hazard = Rules.hazard(state)
	for i: int in state.threats.size():
		var t := Threat.new(state.threats[i].id, i)
		t.tapped.connect(_tap_threat.bind(i))
		t.brood = _raid()
		row.add_child(t)
		_tags.add_child(t.tag)
		threats.append(t)
	_layout()


## A caption, as a comic would have it.
func _draw_rule() -> void:
	if _rule.is_empty():
		return
	var title: String = _rule.name
	var gap := 9.0
	var full := Look.measure(title, 18, true) + gap + Look.measure(_rule.text, 17) + 20
	var k := minf(1, _strip.size.x / full)
	_strip.draw_set_transform(Vector2((_strip.size.x - full * k) / 2, RULE_H / 2 - 2), 0, Vector2(k, k))
	Look.draw_shape(_strip, Look.cut(Rect2(0, -12, full, 24)), Look.GOLD, Look.INK, 2.6, 2)
	var x := 10 + gap + Look.text(_strip, Vector2(10, 0), title, 18, Look.EMBER, HORIZONTAL_ALIGNMENT_LEFT, 0, true)
	Look.text(_strip, Vector2(x, 0), _rule.text, 17, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0)


## Walking in: the threats come out of the dark, and what is special about this room.
func announce() -> void:
	for i in threats.size():
		if not _raid():
			threats[i].arrive(0.04 + i * 0.13)
	if _rule:
		effects.banner(gauge.global_position.y - 60, _rule.name, Data.NEST.call if _raid() else _rule.text, Look.RED if Rules.room(state).type == "bridge" else Look.ORANGE)


func _place_relics() -> void:
	for old in relics.get_children():
		relics.remove_child(old)
		old.queue_free()
	for id: String in state.relics:
		var icon := TextureRect.new()
		icon.name = id
		icon.texture = Look.card_picture(id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(44, 44)
		icon.accessibility_name = Data.RELICS[id].name
		icon.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and can_act():
				_tap_relic(id))
		relics.add_child(icon)
	# They overlap once there are too many for the strip.
	relics.add_theme_constant_override("separation", mini(-2, int(260.0 / maxi(1, state.relics.size() - 1)) - 42))


## Everything that also changes while a card is only being looked at.
func view(warning := "") -> void:
	var picked: bool = hand.pick >= 0
	var busy: bool = playback.busy
	var then := Rules.after(state, hand.pick) if picked else state # the run once the picked card is played
	var looking: bool = state.status == "play" and not busy
	var cast := Rules.forecast(then) if looking and then.status == "play" else {}
	gauge.show_state(state, then, then.stats.breaks.size() > state.stats.breaks.size(), cast)
	vitals.show_state(state, then, looking, cast)
	air.show_state(state, then, busy)
	var times := Rules.mult(then)
	for i in threats.size():
		var ahead_of: Dictionary = then.threats[i] if then.threats[i].id == state.threats[i].id else {"hp": 0, "charge": 0} # something else has taken its place
		threats[i].show_state(state.threats[i], ahead_of, i == state.target and Rules.living(state).size() > 1, times)
	var standing := threats.filter(func(t: Threat) -> bool: return t.alive())
	_haul.queue_redraw()
	_out.modulate.a = 1.0 if looking and Rules.can_leave(state) else 0.45
	if threats and not _raid():
		row.move_child(threats[state.target], -1) # in front of the others
	if standing != _standing:
		_standing = standing
		_layout()
	var peril := Words.peril(state, then, cast) if looking else {}
	crew.show_state(state, then.stats.breaks.slice(state.stats.breaks.size()) + cast.get("breaks", []))
	if picked and looking:
		var does := "%s: %s" % [Data.CARDS[state.hand[hand.pick]].name, Words.effect(state, hand.pick).long]
		var before := Words.peril(state, state, Rules.forecast(state))
		if peril and (before or then.stats.breaks.size() > state.stats.breaks.size()): # the danger is known, so say what the card does
			peril.words = does
		elif before and then.status == "play":
			peril = {"kind": "saved", "title": "That saves the " + state.edge if before.kind == "break" else "That keeps you alive", "words": does}
	_danger.warn(peril)
	var alarmed: bool = peril.get("kind", "saved") != "saved"
	_pile.show_state(state)
	var theirs: bool = busy and playback.card == "" # the threats are moving
	_pile.modulate.a = 0.45 if theirs else 1.0
	spent = looking and not picked and not Rules.lesson_card(state) and not range(state.hand.size()).any(func(i: int) -> bool: return Rules.can_play(state, i))
	_aim_marks.show_targets(range(threats.size()).filter(func(i: int) -> bool:
		return state.threats[i].hp > 0 and (then.threats[i].id != state.threats[i].id or ["hp", "shell", "charge"].any(func(key: String) -> bool: return then.threats[i][key] < state.threats[i][key]))) if picked and looking else [])
	end.text = "Sure?" if _sure else "End turn"
	end.modulate = Color(1.0, 0.35, 0.3) if _sure or ((state.last or alarmed) and not picked and not Rules.stuck(state)) else Color.WHITE # the last breath
	end.modulate.a = 0.45 if theirs or Rules.lesson_card(state) else 1.0
	if busy:
		_say(playback.said)
		return
	var ahead := Words.outlook(then, cast)
	if picked:
		_say("%s: %s" % [Data.CARDS[state.hand[hand.pick]].name, Words.effect(state, hand.pick).long], ahead.words, ahead.bad)
	else:
		var tip := ""
		if cast and not ahead.bad:
			tip = "Close call: end here for +1 oxygen." if cast.close else "At %d, you lose someone." % Rules.limit(state) if state.panic >= 65 else ""
		if _sure:
			tip = "Tap again to do it anyway."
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
	var wanted: float = 1.0 if state.last else ALARM[mood]
	crew.alarm = move_toward(crew.alarm, wanted, delta * 1.6)
	stage.alarm = crew.alarm
	stage.drained = state.last and state.status == "play"
	_pulse = move_toward(_pulse, 0, delta * 3)
	_near = lerpf(_near, 1.0 if state.last else state.panic / 100.0, 1 - exp(-delta * 4))
	# With each heartbeat they come a little closer and the dark closes in.
	var beat_ := _pulse if state.panic >= 65 or state.last else 0.0
	var turns := Rules.matron_in(state)
	stage.shade = move_toward(stage.shade, clampf(1.0 - (turns - 1) / 5.0, 0.15, 1) if turns > 0 else 0.0, delta * 0.6)
	stage.reach = 1.2 - _near * 0.45 - beat_ * 0.07
	for t in threats:
		t.set_mood(crew.alarm, _near + beat_ * 0.12)
	hand.enabled = can_act()
	fire.glow = move_toward(fire.glow, FIRE[mood] if state.status == "play" and state.hand else 0.0, delta * 2)
	_jolt = move_toward(_jolt, 0, delta)
	var x := 0.0
	if _jolt > 0 and not Look.still:
		var at := clampf(1 - _jolt / (0.16 + (_jolt_power - 4) / 50), 0, 1) * 5
		x = lerpf(JOLT[int(at)], JOLT[mini(5, int(at) + 1)], fmod(at, 1)) * _jolt_power
	stage.position = Vector2(x, x / 3)
	_place_column()
	_punch = move_toward(_punch, 0, delta * 5)
	stage.scale = Vector2.ONE * (1 + 0.2 * _punch * _punch)
	for t in threats:
		t.zoom = stage.scale.x


## The view jumps in at a place on the screen, and the room turns to light and lines.
func impact(at: Vector2, colour: Color, time: float) -> void:
	if Look.still:
		return
	stage.impact(at, colour, time)
	stage.pivot_offset = at - scene.global_position
	for t in threats:
		t.zoom_at = at
	_punch = 1.0


## power runs from 0 to 1.
func shake(power: float) -> void:
	_jolt = 0.16 + power * 0.32
	_jolt_power = 4 + power * 16


func beat() -> void:
	gauge.beat()
	if spent and can_act(): # the only thing left to do
		Motion.bump(end, 1.09)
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
	_sure = false
	var first := Rules.lesson_card(state)
	if first and state.hand[i] != first:
		hand.pick = -1
		view("%s first" % Data.CARDS[first].name)
	elif Rules.can_play(state, i):
		hand.pick = i
		Sounds.play("pick")
		Sounds.feel("tap")
		view()
	else:
		hand.pick = -1
		Sounds.play("tap", 1.0, 0.6)
		Motion.refuse(air)
		view("Not enough oxygen for that card")
	hand.settle()


## Aims at the living threat nearest to the thumb.
func _aim(x: float) -> void:
	if x == INF or not _single():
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
		view()


## Whether the picked card hits one threat.
func _single() -> bool:
	if hand.pick < 0:
		return false
	return Rules.aims(state.hand[hand.pick])


func _tap_relic(id: String) -> void:
	var at: int = state.relics.find(id)
	if intel.shown == intel.RELICS + at:
		intel.close()
	else:
		Sounds.play("pick")
		intel.open_relic(at, id)


func _tap_threat(i: int) -> void:
	if not can_act():
		return
	state.target = i
	if _single():
		_run(Rules.play(state, hand.pick), state.hand[hand.pick])
		return
	moved.emit()
	view()
	if intel.shown == i:
		intel.close()
	else:
		intel.open(i, state.threats[i], Rules.mult(state))
