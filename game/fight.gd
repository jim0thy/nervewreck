extends Control
## The fight: shows the state, plays the steps the rules return, and takes input.

signal moved ## a step has been shown, or the turn's steps are all done
signal over ## the room is finished
signal menu_pressed

const SCENE_HEAD := 40.0 ## the strip with the relics and the menu button

var state := {}
var busy := false
var hurry := false
var locked := false ## a panel is open over the fight
var sounds: Node
var gone: Control ## the black screen for a break
var _real := {} # the true state while a hit is still counting up on screen
var _threats: Array[Threat] = []
var _drawn := ""
var _said := ""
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
var end := Look.button("End turn", "end")


func _ready() -> void:
	hand.picked.connect(_pick)
	hand.aimed.connect(_aim)
	hand.played.connect(func(i: int) -> void: _run(Rules.play(state, i)))
	end.custom_minimum_size.x = 160
	end.pressed.connect(func() -> void:
		if can_act():
			_run(Rules.end_turn(state)))
	$Column/Footer/Row.add_child(end)
	$Column/Scene/Head/Menu.pressed.connect(func() -> void:
		if not busy:
			menu_pressed.emit())
	resized.connect(_layout)


## above and below are the parts of the screen that the phone covers.
func set_insets(above: float, below: float) -> void:
	$Column/Scene/Head.offset_top = above
	$Column/Scene/Head.offset_bottom = above + 48
	row.offset_top = above + SCENE_HEAD
	row.offset_bottom = -90.0 if _intro else -44 + minf(24, above)
	$Column/Footer.add_theme_constant_override("margin_bottom", int(maxf(12, below)))
	_layout()


## The first screen shows only the corridor and what is waiting in it.
func set_intro(on: bool) -> void:
	_intro = on
	row.offset_bottom = -90.0 if on else -44 + minf(24, row.offset_top - SCENE_HEAD)
	for part: Control in column.get_children():
		part.visible = not on or part == scene
	$Column/Scene/Head.visible = not on
	for t in _threats:
		t.bare = on
		t.queue_redraw()
	column.offset_bottom = -size.y * 0.34 if on else 0.0


func _layout() -> void:
	for t in _threats:
		t.custom_minimum_size.x = 250.0 if _threats.size() == 1 else minf(158, (size.x - 12) / _threats.size())


func can_act() -> bool:
	return not busy and not locked and state.get("status") == "play"


## The state to save: never a half-counted hit.
func true_state() -> Dictionary:
	return _real if _real else state


func show_run(s: Dictionary) -> void:
	state = s
	hand.pick = -1
	intel.close()
	_render()


# Playing the steps

func _run(steps: Array) -> void:
	if steps.is_empty():
		return
	intel.close()
	hand.pick = -1
	busy = true
	hurry = false
	for i in steps.size():
		var step: Dictionary = steps[i]
		var before := state
		_said = step.text
		if step.hit:
			await _strike(step, before)
			_said = step.text
		var mood := Rules.curve(state.panic)
		state = step.state
		if step.kind == "break":
			await _break(state.stats.breaks[-1])
			continue
		_render(_threats[before.target].heart() if step.kind in ["hit", "card"] else Vector2.INF)
		_show_step(step, before)
		_surge(mood)
		moved.emit()
		await _fire_relics(step.fired)
		if i < steps.size() - 1:
			await _hold({"close": 1.2, "hit": 0.42, "card": 0.42, "relic": 0.42, "team": 0.42}.get(step.kind, 0.8))
		hurry = false
	busy = false
	moved.emit()
	_render()
	if state.status != "play":
		await get_tree().create_timer(1.2).timeout
		over.emit()


## Waits, unless the player taps to hurry things along.
func _hold(seconds: float) -> void:
	while seconds > 0 and not hurry:
		await get_tree().process_frame
		seconds -= get_process_delta_time()


## Dead air: no picture, no sound, no heartbeat.
func _break(who: String) -> void:
	gauge.flat = true
	sounds.dead_air(2.0)
	sounds.buzz(500, 1.0)
	gone.show()
	gone.get_node("Text").text = ""
	moved.emit()
	_render()
	await get_tree().create_timer(0.7).timeout
	gone.get_node("Text").text = "The %s is gone." % who
	await get_tree().create_timer(1.6).timeout
	gone.hide()
	gauge.flat = false


## A hit before it lands: panic moves, the base number appears, the multiplier slams into it, and it counts up.
func _strike(step: Dictionary, before: Dictionary) -> void:
	var now: Dictionary = step.state
	var hit: Dictionary = step.hit
	var mood := Rules.curve(state.panic)
	_real = now
	_said = step.text.get_slice(" hits for", 0) # the number is still a surprise
	var thrown_to := _threats[before.target].heart()
	if step.kind == "team":
		await _gather()
	state = now.duplicate()
	state.merge({"threats": before.threats, "oxygen": before.oxygen, "target": before.target, "health": before.health, "block": before.block, "status": "play"}, true)
	_render(thrown_to)
	if _surge(mood):
		await _hold(0.2)
	var struck := range(_threats.size()).filter(func(i: int) -> bool:
		return now.threats[i].hp < before.threats[i].hp or now.threats[i].shell < before.threats[i].shell)
	var aimed := struck.filter(func(i: int) -> bool: return hit.at in [-1, i])
	if hit.times > 1 and aimed and not hurry:
		await _count_up(hit, aimed, step.kind == "team")
	# Everything stops for a moment on a killing blow, and for longer on the last one.
	var dead := struck.filter(func(i: int) -> bool: return now.threats[i].hp <= 0)
	if dead and not Look.still:
		for i: int in dead:
			_threats[i].freeze()
		await get_tree().create_timer(0.09 if now.status == "play" else 0.19).timeout
	_real = {}
	state = before


func _count_up(hit: Dictionary, aimed: Array, team: bool) -> void:
	var counts: Array = aimed.map(func(i: int) -> Label: return effects.write(_threats[i].heart(), str(hit.base), 56, Color("fff7d0")))
	sounds.note("tick", 0)
	await _hold(0.11)
	if not Look.still and not hurry:
		for i: int in aimed:
			effects.fly(air.team_spot() if team else gauge.middle(), _threats[i].heart(), "×%d" % hit.times, Look.MOOD[Rules.curve(state.panic)][0])
		await _hold(0.14)
	sounds.play("slam%d" % (5 if hit.times >= 5 else 3 if hit.times >= 3 else 2))
	sounds.buzz(30, 0.2 + 0.1 * hit.times)
	_shake(0.05 * hit.times)
	var time: float = 0.13 + 0.05 * hit.times
	var grow: float = minf(48, hit.damage * 0.6) / 56
	var k := 0.0
	var heard := 0.0
	while k < 1 and not hurry:
		await get_tree().process_frame
		k = minf(1, k + get_process_delta_time() / time)
		for label: Label in counts:
			label.text = str(roundi(lerpf(hit.base, hit.damage, k)))
			label.scale = Vector2.ONE * (1 + grow * k)
			label.add_theme_color_override("font_color", Look.WARN if hit.times >= 5 and k > 0.5 else Look.GOLD if k > 0.3 else Color("fff7d0"))
		if k * 10 >= heard:
			sounds.note("tick", k * 19)
			heard += 1.6
	await _hold(0.08)
	for label: Label in counts:
		label.queue_free()


## The crew lunge as one before the finisher lands.
func _gather() -> void:
	sounds.play("team")
	sounds.buzz(200, 0.5)
	effects.pop(scene.global_position + Vector2(scene.size.x / 2, scene.size.y * 0.74), "All together", 42, Color.WHITE)
	if not Look.still:
		crew.lunge()
	await _hold(0.38)


## Relics fire one after another, each a note higher than the last.
func _fire_relics(fired: Array) -> void:
	for n in fired.size():
		var at: int = state.relics.find(fired[n].id)
		if at < 0 or hurry:
			continue
		var icon: Control = relics.get_child(at)
		var label: Control = effects.say(icon.global_position + Vector2(4, 36), Rules.RELICS[fired[n].id].name, fired[n].text)
		if not Look.still:
			icon.pivot_offset = icon.size / 2
			var t := icon.create_tween()
			t.tween_property(icon, "scale", Vector2(2, 2), 0.12)
			t.parallel().tween_property(icon, "rotation", -0.17, 0.12)
			t.parallel().tween_property(icon, "modulate", Color(2, 2, 2), 0.06)
			t.tween_property(icon, "scale", Vector2.ONE, 0.3)
			t.parallel().tween_property(icon, "rotation", 0.0, 0.3)
			t.parallel().tween_property(icon, "modulate", Color.WHITE, 0.3)
		sounds.note("relic", [0, 3, 5, 7, 10, 12][mini(n, 5)])
		sounds.buzz(25, 0.4)
		_shake(0.05 + n * 0.06)
		await _hold(0.3)
		if n < fired.size() - 1 and is_instance_valid(label):
			label.hide()


## The multiplier has stepped up: the meter bursts and the cards jump. Returns whether it did.
func _surge(from: int) -> bool:
	var n := Rules.curve(state.panic)
	if n <= from:
		return false
	sounds.play("surge%d" % n)
	sounds.buzz(60, 0.2 + n * 0.12)
	if not Look.still:
		gauge.burst()
		hand.jump()
		effects.sparks(gauge.middle(), Look.MOOD[n][0], 8 + n * 4, 40.0 * n)
		fire.heat = maxf(fire.heat, 1)
	return true


func _show_step(step: Dictionary, before: Dictionary) -> void:
	var now: Dictionary = step.state
	var hit := 0
	for i in _threats.size():
		var t: Dictionary = now.threats[i]
		var was: Dictionary = before.threats[i]
		var lost: int = was.hp - t.hp
		var soaked: int = maxi(0, was.shell - t.shell) if step.by < 0 else 0
		if lost <= 0 and not soaked:
			continue
		var at := _threats[i].heart()
		if soaked:
			effects.pop(at - Vector2(0, 60), "Shell −%d" % soaked, 27, Look.SOFT)
			sounds.play("guard")
		var full: int = maxi(step.hit.damage, lost) if step.hit and step.hit.at in [-1, i] else lost + soaked
		hit = maxi(hit, full)
		effects.pop(at, str(full), 40 + mini(64, int(full * 0.8)), Look.GOLD if full >= 60 else Color("fff7d0"))
		if t.hp <= 0:
			sounds.play("die")
			sounds.play("shatter")
			sounds.buzz(220, 0.9)
			effects.shatter(_threats[i], Rules.curve(now.panic) == 5)
			if full > lost + soaked:
				effects.pop(at + Vector2(0, 58), "Overkill +%d" % (full - lost - soaked), 27, Look.WARN)
		else:
			_threats[i].flinch()
	if hit:
		var p := minf(1, hit / 70.0)
		sounds.shot(p)
		effects.flash(_scene_box(), Color("fff6dc"), 0.2 + p * 0.35)
		_shake(p)
	elif step.kind == "card":
		sounds.play("calm" if now.panic < before.panic else "guard" if now.block > before.block else "fear" if now.panic > before.panic else "calm")
		sounds.buzz(20, 0.4)
	if step.kind in ["device", "relic"]:
		sounds.play("device")
		gauge.work()
	var tank := air.global_position + Vector2(40, -18)
	if step.kind != "turn" and now.oxygen > before.oxygen:
		effects.pop(tank, "+%d" % (now.oxygen - before.oxygen), 34)
		sounds.play("air")
	if step.kind != "turn" and now.chain > 1 and now.chain > before.chain:
		effects.pop(air.team_spot() - Vector2(0, 34), "Chain %d" % now.chain, 30, Look.GOLD)
		sounds.note("link", [0, 0, 3, 5, 7, 10, 12, 15, 17, 19][mini(now.chain, 9)])
	if step.kind == "close":
		effects.banner(scene.global_position.y + scene.size.y * 0.76, "Close call", "+1 oxygen")
		sounds.play("close")
		sounds.buzz(300, 0.4)
	if step.by >= 0:
		_show_attack(step, before, tank)


func _show_attack(step: Dictionary, before: Dictionary, tank: Vector2) -> void:
	var now: Dictionary = step.state
	var t := _threats[step.by]
	var foe: Dictionary = now.threats[step.by]
	var was: Dictionary = before.threats[step.by]
	var m: Dictionary = step.move
	if was.step != foe.step: # the first step of this attack
		sounds.play(foe.id)
		effects.pop(t.heart(), m.name, 30, Color.WHITE, 0.2)
		if m.shell:
			sounds.play("guard")
			t.flare()
		if m.heal and foe.hp > was.hp:
			effects.pop(t.heart() + Vector2(0, 40), "+%d" % (foe.hp - was.hp), 34, Color("93e6c4"))
		if m.choke:
			sounds.play("choke")
			effects.pop(tank + Vector2(30, 0), "−%d next turn" % m.choke, 26)
	if step.kind != "hurt":
		t.lunge(0.12, 0.52)
		return
	# Each hit of the attack lands on its own.
	var hurt: int = before.health - now.health
	var share := ceili(hurt / float(m.hits))
	for k: int in m.hits:
		var part := mini(share, hurt - share * k)
		get_tree().create_timer(k * 0.2).timeout.connect(_land.bind(t, part, k, m.hits))


func _land(t: Threat, part: int, k: int, hits: int) -> void:
	if not is_instance_valid(t):
		return
	t.lunge(0.25 if hits > 1 else 0.45, 0.19 if hits > 1 else 0.52)
	effects.slash(_scene_box(), k % 2 == 1)
	var at: Vector2 = vitals.global_position + Vector2(vitals.size.x * 0.5, 0)
	if part <= 0:
		if k == 0:
			effects.pop(at, "Blocked", 34)
			sounds.play("guard")
		return
	if k:
		sounds.play("shot0", 0.6)
	effects.flash(_scene_box(), Look.RED, 0.4 if hits > 1 else 0.7)
	_shake(minf(1, part / 20.0))
	sounds.buzz(120, 0.5 + part / 30.0)
	effects.pop(at, "−%d" % part, 46)
	vitals.hurt()


func _scene_box() -> Rect2:
	return Rect2(scene.global_position, scene.size)


func _shake(power: float) -> void:
	_jolt = 0.16 + power * 0.32
	_jolt_power = 4 + power * 16


# What the player sees

func _render(thrown_to := Vector2.INF) -> void:
	var drawn := "%d %s" % [state.fights, state.threats.map(func(t: Dictionary) -> String: return t.id)]
	if drawn != _drawn:
		_drawn = drawn
		for t in _threats:
			t.queue_free()
		_threats.clear()
		for i: int in state.threats.size():
			var t := Threat.new(state.threats[i].id, i)
			t.tapped.connect(_tap_threat.bind(i))
			row.add_child(t)
			_threats.append(t)
		_layout()
	if relics.get_children().map(func(x: Node) -> String: return x.name) != state.relics:
		for old in relics.get_children():
			relics.remove_child(old)
			old.queue_free()
		for id: String in state.relics:
			var icon := TextureRect.new()
			icon.name = id
			icon.texture = Look.card_picture(id)
			icon.mouse_filter = MOUSE_FILTER_IGNORE
			relics.add_child(icon)
	hand.show_cards(state.hand, range(state.hand.size()).map(func(i: int) -> Dictionary: return Words.effect(state, i)), thrown_to)
	_view()


## Everything that also changes while a card is only being looked at.
func _view(warning := "") -> void:
	var view: Dictionary = Rules.play(state, hand.pick)[-1].state if hand.pick >= 0 else state
	var broke: bool = view.stats.breaks.size() > state.stats.breaks.size()
	var looking: bool = state.status == "play" and not busy
	gauge.show_state(state, view, broke)
	vitals.show_state(state, view, looking, Rules.forecast(view) if looking and view.status == "play" else {})
	air.show_state(state, view, busy)
	for i in _threats.size():
		_threats[i].show_state(state.threats[i], view.threats[i].hp, i == state.target, Rules.mult(view))
	var actor: String = Rules.CARDS[state.hand[hand.pick]].crew if hand.pick >= 0 else state.edge
	crew.show_state(state, state.edge if actor == "" or Rules.immune(actor) else actor)

	var ahead := Words.outlook(view)
	sub.add_theme_color_override("font_color", Look.WARN if ahead[1] and not busy else Look.SOFT)
	if busy:
		top.text = _said
		sub.text = ""
	elif hand.pick >= 0:
		top.text = "%s: %s" % [Rules.CARDS[state.hand[hand.pick]].name, Words.effect(state, hand.pick).long]
		sub.text = ahead[0]
	else:
		top.text = warning if warning else ahead[0]
		sub.text = "" if ahead[1] or state.status != "play" else "End the turn here for a close call: +1 oxygen." if ahead[2] else "If panic reaches %d, the %s breaks." % [Rules.limit(state), state.edge]
	hand.modulate = Color(0.6, 0.6, 0.6) if busy else Color.WHITE
	end.modulate.a = 0.45 if busy else 1.0


func _process(delta: float) -> void:
	if state.is_empty():
		return
	# The mood of the room follows panic alone, whatever relics do to the multiplier.
	var mood := Rules.curve(state.panic)
	stage.red = move_toward(stage.red, {1: 0.0, 2: 0.12, 3: 0.5, 5: 0.95}[mood], delta * 1.6)
	crew.alarm = move_toward(crew.alarm, {1: 0.0, 2: 0.0, 3: 0.5, 5: 1.0}[mood], delta * 1.6)
	for t in _threats:
		t.set_alarm(crew.alarm)
	_pulse = move_toward(_pulse, 0, delta * 3)
	stage.pulse = _pulse if state.panic >= 65 else 0.0
	var reach: float = tunnel.material.get_shader_parameter("reach")
	tunnel.material.set_shader_parameter("reach", lerpf(reach, 1.25 - state.panic * 0.0042, 1 - exp(-delta * 4)))
	hand.enabled = can_act()
	fire.want = {3: 0.55, 5: 1.0}.get(mood, 0.0) if state.status == "play" and state.hand else 0.0
	fire.spans = hand.spans()
	_jolt = move_toward(_jolt, 0, delta)
	var steps := [0.0, -1.0, 0.8, -0.5, 0.25, 0.0]
	var full := 0.16 + (_jolt_power - 4) / 50
	var at := clampf(1 - _jolt / full, 0, 1) * 5
	var x := 0.0 if Look.still or _jolt <= 0 else lerpf(steps[int(at)], steps[mini(5, int(at) + 1)], fmod(at, 1)) * _jolt_power
	column.position = Vector2(x, x / 3)


func beat() -> void:
	gauge.beat()
	if not Look.still:
		_pulse = 1.0


# Input

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if busy:
			hurry = true
		if intel.shown >= 0 and not row.get_global_rect().has_point(event.position):
			intel.close()


func _pick(i: int) -> void:
	if not can_act():
		return
	if Rules.can_play(state, i):
		hand.pick = i
		sounds.play("pick")
		sounds.buzz(10, 0.3)
		_view()
	else:
		hand.pick = -1
		_view("Not enough oxygen for that card")
	hand.settle()


## Aims at the living threat nearest to the thumb.
func _aim(x: float) -> void:
	if not _single():
		return
	var best: int = state.target
	var gap := INF
	for i in _threats.size():
		var g := absf(_threats[i].heart().x - x)
		if _threats[i].alive() and g < gap:
			gap = g
			best = i
	if best != state.target:
		state.target = best
		sounds.buzz(10, 0.3)
		_view()


## Whether the picked card hits one threat.
func _single() -> bool:
	var c: Dictionary = Rules.CARDS[state.hand[hand.pick]] if hand.pick >= 0 else {}
	return c.has("damage") and not c.has("all")


func _tap_threat(i: int) -> void:
	if not can_act():
		return
	state.target = i
	if _single():
		_run(Rules.play(state, hand.pick))
		return
	moved.emit()
	_view()
	if intel.shown == i:
		intel.close()
	else:
		intel.open(i, state.threats[i], Rules.mult(state))
