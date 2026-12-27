extends Control
## Runs one fight: shows the state, plays the steps the rules return, and takes input.

const SAVE := "user://fight.dat"
const ABOUT := """Panic multiplies your damage, up to ×5 at 90. A card's panic lands before its hit.

At 100 someone breaks. It is whoever acted last, and all their cards are gone.

Touch a card to see what it does. Swipe it up to play it, or tap it twice."""

var state := {}
var busy := false
var hurry := false
var fights := 0
var _threats: Array[Threat] = []
var _calm_motion := false # the phone asks for less movement
var _shake := 0.0
var _red := 0.0
var _close := 0.0
var _pulse := 0.0
var _flash := 0.0
var _flash_colour := Color.WHITE

@onready var game: Control = $Game
@onready var room: Control = $Game/Column/Room
@onready var corridor: ShaderMaterial = $Game/Column/Room/Corridor.material
@onready var tunnel: ShaderMaterial = $Game/Column/Room/Tunnel.material
@onready var status: Control = $Game/Column/Room/Status
@onready var gauge: Control = $Game/Column/Gauge
@onready var hand: Control = $Game/Column/Hand
@onready var top: Label = $Game/Column/Info/Lines/Top
@onready var sub: Label = $Game/Column/Info/Lines/Sub
@onready var oxygen: Control = $Game/Column/Footer/Row/Oxygen
@onready var end: Button = $Game/Column/Footer/Row/End
@onready var gone: ColorRect = $Gone
@onready var sheet: ColorRect = $Sheet
@onready var sounds: Node = $Sounds
@onready var store: Node = $Store
@onready var crew := {"Marine": $Game/Column/Room/Marine, "Medic": $Game/Column/Room/Medic}


func _ready() -> void:
	_calm_motion = DisplayServer.accessibility_should_reduce_animation() == 1
	_fit_safe_area()
	get_viewport().size_changed.connect(_fit_safe_area)
	hand.picked.connect(_pick)
	hand.aimed.connect(_aim)
	hand.played.connect(func(i: int) -> void: _run(Rules.play(state, i)))
	end.pressed.connect(func() -> void:
		if _ready_for_input():
			_run(Rules.end_turn(state)))
	$Game/Column/Room/Status/Menu.pressed.connect(func() -> void:
		if _ready_for_input():
			_menu())
	oxygen.draw.connect(_draw_oxygen)
	store.changed.connect(func() -> void:
		if sheet.visible and sheet.get_meta("shop", false):
			_shop())

	await get_tree().process_frame # the containers lay themselves out first
	var saved := _load()
	if saved.is_empty():
		_show_fight(Rules.new_fight(1))
		_sheet("Fear makes you stronger, until it breaks you", "Turn your ringer and your sound on.\n\n" + ABOUT, [["Start", _begin]])
	else:
		fights = saved.fights
		sounds.muted = saved.muted
		sounds.vibrate = saved.vibrate
		_show_fight(saved.state)
		if state.status == "play":
			_sheet("Still in the dark", ABOUT, [["Carry on", func() -> void: pass], ["Start a new fight", _begin]])
		else:
			_finish()
	_beat()


## Keeps text and buttons clear of the notch and the home bar.
func _fit_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := DisplayServer.get_display_safe_area()
	var scale_down := size.y / DisplayServer.window_get_size().y
	var above := safe.position.y * scale_down
	var below := maxf(0, size.y - safe.end.y * scale_down)
	status.offset_top = above
	status.offset_bottom = above + 46
	$Game/Column/Room/Threats.offset_top = above + 50
	$Game/Column/Footer.add_theme_constant_override("margin_bottom", int(maxf(12, below)))
	$Sheet/Panel.get_theme_stylebox("panel").content_margin_bottom = maxf(14, below)


# The fight

func _begin() -> void:
	fights += 1
	_show_fight(Rules.new_fight(randi()))
	_save()


func _show_fight(s: Dictionary) -> void:
	for t in _threats:
		t.queue_free()
	_threats.clear()
	for i: int in s.threats.size():
		var t := Threat.new(s.threats[i].id, i)
		t.tapped.connect(_tap_threat.bind(i))
		$Game/Column/Room/Threats.add_child(t)
		_threats.append(t)
	state = s
	hand.pick = -1
	_render()


func _run(steps: Array) -> void:
	if steps.is_empty():
		return
	var target: Threat = _threats[state.target]
	var thrown_to := target.global_position + target.size * Vector2(0.5, 0.6)
	busy = true
	hurry = false
	for i in steps.size():
		var step: Dictionary = steps[i]
		var before := state
		state = step.state
		hand.pick = -1
		if step.kind == "break":
			await _break(state.breaks[-1])
			continue
		_render(step.text, thrown_to if step.kind in ["hit", "card"] else Vector2.INF)
		_show_step(step, before)
		if i < steps.size() - 1:
			var wait := 0.8
			while wait > 0 and not hurry:
				await get_tree().process_frame
				wait -= get_process_delta_time()
			hurry = false
	busy = false
	_save()
	_render()
	if state.status != "play":
		await get_tree().create_timer(1.1).timeout
		_finish()


## Dead air: no picture, no sound, no heartbeat.
func _break(who: String) -> void:
	gauge.flat = true
	sounds.dead_air(2.0)
	sounds.buzz(500, 1.0)
	gone.show()
	$Gone/Text.text = ""
	_save()
	_render()
	await get_tree().create_timer(0.8).timeout
	$Gone/Text.text = "The %s is gone." % who
	await get_tree().create_timer(1.5).timeout
	gone.hide()
	gauge.flat = false


func _show_step(step: Dictionary, before: Dictionary) -> void:
	var now: Dictionary = step.state
	var hit := 0
	for i in _threats.size():
		var lost: int = before.threats[i].hp - now.threats[i].hp
		if lost > 0:
			hit = maxi(hit, lost)
			_threats[i].flinch()
			_pop(_threats[i], str(lost), 34 + mini(44, lost))
			if now.threats[i].hp <= 0:
				sounds.play("die")
	if hit:
		var power := minf(1, hit / 50.0)
		sounds.shot(power)
		_flash_now(Color("fff6dc"), 0.3 + power * 0.7)
		_jolt(power)
	elif step.kind == "card":
		sounds.play("calm" if now.panic < before.panic else "guard" if now.block > before.block else "fear" if now.panic > before.panic else "calm")
		sounds.buzz(20, 0.4)
	if step.by >= 0:
		sounds.play(now.threats[step.by].id)
		_threats[step.by].lunge(0.45 if step.kind == "hurt" else 0.12)
		var hurt: int = before.health - now.health
		if hurt > 0:
			_flash_now(Color("e0202c"), 0.7)
			_jolt(minf(1, hurt / 20.0))
			sounds.buzz(120, 0.5 + hurt / 30.0)
			_pop(status, "−%d" % hurt, 34)


func _finish() -> void:
	var won: bool = state.status == "won"
	var why := "The room is clear." if won else "Nobody is left to hold the line." if state.crew.is_empty() else "The threats got you."
	var best := "%d, %s" % [state.best, state.best_name] if state.best else "none"
	var broken: String = "none" if state.breaks.is_empty() else ", ".join(state.breaks)
	_sheet("You made it out" if won else "Dead air",
		"%s\n\nTurns: %d\nHighest panic: %d\nBiggest hit: %s\nTurns ended at 90 or more: %d\nCrew broken: %s\nFights started on this phone: %d" \
		% [why, state.turn, state.peak, best, state.turns_high, broken, fights], [["Go again", _begin], ["Try the unlock", _shop]])


# What the player sees

func _render(said := "", thrown_to := Vector2.INF) -> void:
	var faces := range(state.hand.size()).map(_face)
	hand.show_cards(state.hand, faces, thrown_to)
	_view(said)


## Everything that also changes while a card is only being looked at.
func _view(said := "") -> void:
	var view: Dictionary = Rules.play(state, hand.pick)[-1].state if hand.pick >= 0 else state
	var broke: bool = view.breaks.size() > state.breaks.size()
	gauge.show_panic(state.panic, view.panic, broke)
	status.health = state.health
	status.block = state.block
	oxygen.queue_redraw()
	for i in _threats.size():
		_threats[i].show_state(state.threats[i], view.threats[i].hp, i == state.target, state.panic, Rules.mult(view.panic))
	var risk: String = Rules.CARDS[state.hand[hand.pick]].crew if hand.pick >= 0 else state.edge
	for who: String in crew:
		var picture: TextureRect = crew[who]
		var here: bool = who in state.crew
		var t := create_tween().set_parallel()
		t.tween_property(picture, "modulate", Color(1, 1, 1, 0) if not here else Color.WHITE if who == risk else Color(0.6, 0.6, 0.6), 0.3)
		t.tween_property(picture, "position:y", room.size.y - (84 if who != risk else 94), 0.3)
	var outlook := _outlook(view)
	if said:
		top.text = said
		sub.text = ""
	elif hand.pick >= 0:
		top.text = "%s: %s" % [Rules.CARDS[state.hand[hand.pick]].name, _face(hand.pick).long]
		sub.text = outlook[0]
	else:
		top.text = outlook[0]
		sub.text = "" if outlook[1] else "The %s acted last, and breaks at %d." % [state.edge, Rules.LIMIT]
	sub.modulate = Color("ff9a90") if outlook[1] else Color.WHITE
	hand.enabled = not busy
	hand.modulate.a = 0.5 if busy else 1.0
	$Game/Column/Footer.modulate.a = 0.5 if busy else 1.0


## What a card would do now: big and small go on the card, long is the sentence.
func _face(i: int) -> Dictionary:
	var id: String = state.hand[i]
	var c: Dictionary = Rules.CARDS[id]
	var w := Rules.worth(state, id)
	var face := {"playable": Rules.can_play(state, i), "fatal": w.breaks, "big": "Breaks", "small": "the " + c.crew, "long": "breaks the %s, no effect" % c.crew}
	if w.breaks:
		return face
	var bits := []
	if c.has("damage"): bits.append([str(w.damage), "%d damage%s" % [w.damage, " to every threat" if c.has("all") else ""], "damage"])
	if c.has("block"): bits.append([str(c.block), "block %d" % c.block, "block"])
	if c.has("heal"): bits.append(["+%d" % c.heal, "heal %d" % c.heal, "health"])
	if c.has("set_panic"): bits.append([str(c.set_panic), "set panic to %d" % c.set_panic, "panic"])
	if c.has("draw"): bits.append(["Draw %d" % c.draw, "draw %d" % c.draw, ""])
	var panic: int = c.get("panic", 0)
	if panic < 0: bits.append(["−%d" % -panic, "calm by %d" % -panic, "panic"])
	face.big = bits[0][0]
	face.small = bits[0][2]
	if panic > 0 or (panic < 0 and c.has("block")):
		face.small = "%s%d panic" % ["+" if panic > 0 else "−", absi(panic)]
	face.long = ", ".join(bits.map(func(b: Array) -> String: return b[1]))
	return face


## [what the threats will do next, whether that is bad news]
func _outlook(s: Dictionary) -> Array:
	if s.status == "won":
		return ["That clears the room", false]
	if s.status == "lost":
		return ["That ends the fight", true]
	var f := Rules.forecast(s)
	var hurt := "%d damage" % f.damage if f.damage else "no damage"
	if f.dead:
		return ["Threats next: %s. That kills you." % hurt, true]
	if f.breaks:
		return ["Threats next: %s, and the %s breaks" % [hurt, " and ".join(f.breaks)], true]
	return ["Threats next: %s, panic to %d" % [hurt, f.panic], false]


func _draw_oxygen() -> void:
	if state.is_empty():
		return
	var mint := Color("a9d6cb")
	for i in Rules.OXYGEN:
		var tank := StyleBoxFlat.new()
		tank.bg_color = mint if i < state.oxygen else Color.TRANSPARENT
		tank.border_color = mint
		tank.set_border_width_all(2)
		tank.set_corner_radius_all(4)
		oxygen.draw_style_box(tank, Rect2(i * 20, oxygen.size.y / 2 - 12, 15, 24))
	oxygen.draw_string(get_theme_default_font(), Vector2(62, oxygen.size.y / 2 + 5), "%d oxygen" % state.oxygen, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)


# Effects

func _process(delta: float) -> void:
	if state.is_empty():
		return
	var panic: int = state.panic
	var ease_in := 1 - exp(-delta * 3)
	_red = lerpf(_red, {1: 0.0, 2: 0.12, 3: 0.5, 5: 0.95}[Rules.mult(panic)], ease_in)
	_close = lerpf(_close, panic / 100.0, ease_in)
	_pulse = move_toward(_pulse, 0, delta * 3)
	_flash = move_toward(_flash, 0, delta * 3.5)
	_shake = move_toward(_shake, 0, delta * 3)
	corridor.set_shader_parameter("size", room.size)
	corridor.set_shader_parameter("zoom", 1 + _close * 0.25)
	corridor.set_shader_parameter("red", minf(1, _red * (1 + 0.3 * _pulse)))
	corridor.set_shader_parameter("flash", _flash if _flash_colour.b > 0.5 else 0.0)
	tunnel.set_shader_parameter("close", _close)
	tunnel.set_shader_parameter("pulse", _pulse)
	room.modulate = Color.WHITE.lerp(_flash_colour * 1.6, _flash * 0.6)
	game.position = Vector2.ZERO if _calm_motion else Vector2(randf_range(-1, 1), randf_range(-0.4, 0.4)) * _shake * 14


func _flash_now(colour: Color, level: float) -> void:
	_flash_colour = colour
	_flash = level * (0.3 if _calm_motion else 1.0)


func _jolt(power: float) -> void:
	_shake = 0.3 + power * 0.7


func _pop(over: Control, text: String, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", Threat.BOLD)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.z_index = 3
	over.add_child(label)
	label.reset_size()
	label.pivot_offset = label.size / 2
	label.position = Vector2(over.size.x / 2, over.size.y * 0.45) - label.size / 2 if over is Threat else Vector2(20, 30)
	label.scale = Vector2(1.7, 1.7)
	var t := label.create_tween()
	t.tween_property(label, "scale", Vector2.ONE, 0.18)
	t.tween_interval(0.25)
	t.tween_property(label, "position:y", label.position.y - 46, 0.5)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	t.tween_callback(label.queue_free)


## The heart runs on its own clock; the picture, sound and vibration all follow it.
func _beat() -> void:
	while is_inside_tree():
		if not gauge.flat:
			gauge.beat()
			sounds.beat(state.panic)
			if state.panic >= 65 and not _calm_motion:
				_pulse = 1.0
		await get_tree().create_timer(60.0 / minf(155, 50 + state.panic)).timeout


# Input

func _ready_for_input() -> bool:
	return not busy and state.status == "play" and not sheet.visible


func _input(event: InputEvent) -> void:
	if busy and event is InputEventMouseButton and event.pressed:
		hurry = true


func _pick(i: int) -> void:
	if not _ready_for_input():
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
	var c: Dictionary = Rules.CARDS[state.hand[hand.pick]]
	if not c.has("damage") or c.has("all"):
		return
	var best: int = state.target
	var gap := INF
	for i in _threats.size():
		var t := _threats[i]
		var g := absf(t.global_position.x + t.size.x / 2 - x)
		if t.alive() and g < gap:
			gap = g
			best = i
	if best != state.target:
		state.target = best
		sounds.buzz(10, 0.3)
		_view()


func _tap_threat(i: int) -> void:
	if not _ready_for_input():
		return
	state.target = i
	if hand.pick >= 0 and Rules.CARDS[state.hand[hand.pick]].has("damage"):
		_run(Rules.play(state, hand.pick))
	else:
		_view()


# Panels

func _sheet(title: String, body: String, actions: Array, shop := false) -> void:
	sheet.set_meta("shop", shop)
	sheet.open(title, body, actions)


func _menu() -> void:
	_sheet("Paused", ABOUT, [
		["Keep playing", func() -> void: pass],
		["Turn sound on" if sounds.muted else "Turn sound off", func() -> void:
			sounds.muted = not sounds.muted
			_save()
			_menu()],
		["Turn vibration off" if sounds.vibrate else "Turn vibration on", func() -> void:
			sounds.vibrate = not sounds.vibrate
			_save()
			_menu()],
		["Try the unlock", _shop],
		["Start a new fight", _begin],
	])


func _shop() -> void:
	var where := "This is a pretend shop, because this isn't an iPhone." if store.pretend else "This asks Apple's test shop. No money moves."
	var body: String = "You own the full game." if store.unlocked else "One payment, no adverts, no subscription."
	var actions := []
	if store.unlocked:
		actions.append(["Back", _back])
	else:
		if store.price and not store.busy:
			actions.append(["Unlock for %s" % store.price, store.buy])
		if not store.busy:
			actions.append(["Restore a purchase", store.restore])
		actions.append(["Back", _back])
	_sheet("Unlocked" if store.unlocked else "Unlock Dead Air", "%s\n%s%s" % [body, where, "\n\n" + store.message if store.message else ""], actions, true)


func _back() -> void:
	if state.status == "play":
		_menu()
	else:
		_finish()


# Saving. The fight is saved after every move, so it can be left at any time.

func _save() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	if file:
		file.store_var({"v": 1, "state": state, "fights": fights, "muted": sounds.muted, "vibrate": sounds.vibrate})


func _load() -> Dictionary:
	if not FileAccess.file_exists(SAVE):
		return {}
	var data: Variant = FileAccess.open(SAVE, FileAccess.READ).get_var()
	return data if data is Dictionary and data.get("v") == 1 else {}
