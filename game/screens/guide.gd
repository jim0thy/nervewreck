extends Control
## The mission commander, who teaches the game over the radio while it is played. Each lesson in
## Words.COMMANDER comes up once ever, when it first matters. Everything waits while he talks:
## the screen goes dark except for what he means. Next goes on, and so does doing what he says:
## a press on something lit goes straight through to it.
## _fits() decides when a lesson comes and _about() what it points at.

const PRESSED := ["foe", "end", "out", "shield", "hand", "next", "exits", "marked", "picks"] ## what does something when it is pressed
const FACE := Vector2(112, 124) ## his picture
const URGENT := ["last", "dying", "breaking", "lost"] ## these may come at any point in a turn
const SIZE := 21 ## of the lettering
const ALSO := ["end", "edge"] ## and so may these
const REST := 0.45 ## seconds the screen has to be quiet before he speaks

var on := true ## the player wants to hear him
var up := false
var heard: Array = [] ## the lessons given so far, in any run
var lesson := "" ## the one being given
var _pages: Array = [] # what is left of it: [what it is about, what he says]
var _mood := "calm"
var _lines := PackedStringArray()
var _turn := [] # the turn that had a lesson; one is enough
var _quiet := 0.0
var _since := 0.0 # since this page came up
var _drawn := []
var _box := Rect2() # his picture and his words together
var _safe := Rect2(0, 0, 390, 844)
var _next := Look.button("Next", "go")
var _off := Look.button("Turn off", "alt")

@onready var main: Control = get_parent()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_next.custom_minimum_size = Vector2(118, 46)
	_next.add_theme_font_size_override("font_size", 27)
	_next.pressed.connect(_go_on)
	_off.custom_minimum_size = Vector2(84, 40)
	_off.add_theme_font_size_override("font_size", 18)
	_off.pressed.connect(_hush)
	add_child(_off)
	add_child(_next)
	hide()


func fit(safe: Rect2) -> void:
	_safe = safe


## Forgets what has been taught, so that every lesson comes again.
func again() -> void:
	heard.clear()
	_turn = []
	on = true


func _process(delta: float) -> void:
	delta /= maxf(Engine.time_scale, 0.1)
	if up:
		_since += delta
		_lay()
		return
	_quiet = _quiet + delta if on and _free() else 0.0
	if _quiet >= REST:
		_look()


# When he speaks

## Whether nothing is moving, open or held, so that he can cut in.
func _free() -> bool:
	if not main._loaded or main.title.visible or main.sheet.visible or main.moment.visible or main.wipe.busy or main.fight.playback.gone.visible or main.toast.visible or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return false
	if main.prizes.up:
		return main.prizes.settled()
	if main.map.visible:
		return main.map._walk < 0
	return main.fight.visible and main.fight.can_act() and main.fight.hand.pick < 0 and not main.fight.effects.announcing()


func _look() -> void:
	var s: Dictionary = main.state
	var now := [s.floor, s.at, s.fights, s.turn, s.status]
	var fighting: bool = s.status == "play"
	var cast := Rules.forecast(s) if fighting else {}
	for id: String in Words.COMMANDER:
		if id in heard or (now == _turn and not id in URGENT + ALSO):
			continue
		if _fits(id, s, cast):
			_turn = now
			_start(id, _facts(id, s, cast))
			return


func _fits(id: String, s: Dictionary, cast: Dictionary) -> bool:
	if main.prizes.up:
		var kinds: Array = Rules.offers(s).map(func(o: Dictionary) -> String: return o.kind) if s.status != "shop" else []
		match id:
			"shop": return s.status == "shop"
			"prize": return "card" in kinds
			"relic": return "relic" in kinds
			"weld": return "weld" in kinds
		return false
	if main.map.visible:
		match id:
			"map": return true
			"hazard": return not _marked().is_empty()
		return false
	if s.status != "play":
		return false
	if s.lesson: # the first fight, card by card
		return id == "hello" or (id == "edge" and Rules.lesson_card(s) == "shotgun")
	var stuck := Rules.stuck(s) # then there is no use in saying what would help
	var move: Dictionary = Rules.move(s.threats[_foe(id, s)]) if _foe(id, s) >= 0 else {}
	match id:
		"last": return s.last and not stuck
		"dying": return (cast.dead or cast.last) and not s.last and not stuck
		"breaking": return not cast.breaks.is_empty() and not stuck
		"lost": return not s.stats.breaks.is_empty()
		"hello": return not _raid()
		"end": return main.fight.spent
		"nest": return _raid()
		"oxygen": return not _raid()
		"boss": return Rules.room(s).type == "bridge"
		"room": return Rules.hazard(s) != "" and main.fight._strip.visible
		"limit": return s.panic >= 65 and s.edge != "" and not Data.CREW[s.edge].immune
		"close": return s.panic >= 90 and cast.close
		"team": return s.turn >= 2 and s.crew.size() == Data.RULES.crewSize and s.acted.is_empty()
		"device": return not s.devices.is_empty()
		"block": return cast.damage > 0 and _shield(s) != ""
		"list": return s.turn >= 2 and not _raid()
		"read": return s.turn >= 3
	return not move.is_empty() # all the rest are about one threat


## The threat that a lesson is about, or -1 if there is none like that in the room.
func _foe(id: String, s: Dictionary) -> int:
	var like := func(what: Callable) -> int:
		return s.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0 and not t.stunned and what.call(t, Rules.move(t)))
	match id:
		"charge": return like.call(func(t: Dictionary, _m: Dictionary) -> bool: return t.charge > 0)
		"runner": return like.call(func(t: Dictionary, _m: Dictionary) -> bool: return t.id == "runner")
		"panics": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.panic > 0)
		"shells": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.shell > 0)
		"chokes": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.choke > 0)
		"heals": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.heal > 0)
		"fears": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.fear)
		"grows": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.grow > 0)
		"hits": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.hits > 1)
		"lays": return like.call(func(_t: Dictionary, m: Dictionary) -> bool: return m.lay)
		"foe": return s.target
	return -1


## A card in the hand that blocks and can be played, or "".
func _shield(s: Dictionary) -> String:
	for i: int in s.hand.size():
		if Data.CARDS[s.hand[i]].block and Rules.can_play(s, i):
			return s.hand[i]
	return ""


func _raid() -> bool:
	return Rules.room(main.state).type == "nest"


## The rooms ahead that carry a hazard.
func _marked() -> Array:
	return Rules.exits(main.state).filter(func(at: Array) -> bool: return main.state.map[at[0]][at[1]].get("hazard", "") != "")


## The numbers and names that go into his words.
func _facts(id: String, s: Dictionary, cast: Dictionary) -> Dictionary:
	var facts := {"limit": Rules.limit(s), "panic": s.panic, "health": s.health, "times": Rules.mult(s),
		"boss": Data.THREATS[Data.DECKS[s.floor - 1].boss].name}
	if not cast.is_empty():
		facts.damage = cast.damage
		facts.who = " and ".join(cast.breaks)
	if id == "dying": # all of it, not only what there is to lose
		facts.damage = Rules.forecast(s.merged({"health": 999, "max": 999}, true)).damage
	if id == "lost":
		facts.who = s.stats.breaks[-1]
	if id == "room":
		facts.name = Data.HAZARDS[Rules.hazard(s)].name
		facts.rule = Data.HAZARDS[Rules.hazard(s)].text
	if id == "edge":
		facts.after = Rules.worth(s, "shotgun").panic
	if id == "block":
		facts.card = Data.CARDS[_shield(s)].name
	facts.go = " Swipe %s up to raise it." % Data.CARDS[Rules.lesson_card(s)].name if Rules.lesson_card(s) else ""
	var at := _foe("foe" if id == "hello" else id, s)
	if at >= 0:
		var t: Dictionary = s.threats[at]
		var m := Rules.move(t)
		if id == "hello":
			m.charge = 0 # stopping an attack is for another day
		facts.merge({"foe": Data.THREATS[t.id].name, "attack": Words.attack(m, Rules.mult(s)), "charge": t.charge, "fright": m.panic, "shell": m.shell, "choke": m.choke, "heal": m.heal, "hits": m.hits})
	return facts


# What he points at

## The outlines of what this page is about, on the screen. live leaves only what can be pressed.
func _shapes(live := false) -> Array:
	var all := []
	for what: String in _pages[0][0].split("+", false):
		if not live or what in PRESSED:
			all.append_array(_about(what))
	return all


func _about(what: String) -> Array:
	var s: Dictionary = main.state
	var fight: Control = main.fight
	var frame := func(part: Control, less := 0.0) -> PackedVector2Array: return part.get_global_transform() * Look.cut(Rect2(Vector2.ZERO, part.size - Vector2(0, less)), 4)
	match what:
		"foe": return [fight.threats[_foe("foe" if lesson in ["hello", "list"] else lesson, s)].tag_shape()]
		"health": return [frame.call(fight.vitals)]
		"panic": return [frame.call(fight.gauge)]
		"air": return [fight.air.tank_shape()]
		"end": return [frame.call(fight.end, 6.0)]
		"team": return [fight.air.team_shape()]
		"rule": return [frame.call(fight._strip)] if fight._strip.visible else []
		"out": return [frame.call(fight._out, 4.0)] if fight._out.visible else []
		"crew" when fight._danger.on and fight.info.size.x < 300: # the alarm lies over the crew on a wide screen
			return [frame.call(fight.gauge)]
		"crew":
			var who: Array = Rules.forecast(s).breaks if lesson == "breaking" else [s.stats.breaks[-1]]
			return who.map(func(w: String) -> PackedVector2Array: return fight.crew.outline(w)).filter(func(shape: PackedVector2Array) -> bool: return not shape.is_empty())
		"shield": return [fight.hand.outline(_shield(s))]
		"hand": return fight.hand.outlines()
		"next": return [fight.hand.outline(Rules.lesson_card(s))] if Rules.lesson_card(s) else []
		"picks": return main.prizes.outlines(lesson)
		"exits": return Rules.exits(s).map(func(at: Array) -> PackedVector2Array: return main.map.outline(at[0], at[1]))
		"marked": return _marked().map(func(at: Array) -> PackedVector2Array: return main.map.outline(at[0], at[1]))
	return []


# While he speaks

func _start(id: String, facts: Dictionary) -> void:
	lesson = id
	_mood = "alarm" if id in URGENT else "calm"
	_pages = Words.COMMANDER[id].map(func(page: Array) -> Array: return [page[0], page[1].format(facts)])
	up = true
	main.fight.locked = true # at once, not on the next frame
	modulate.a = 1
	show()
	Sounds.play("comms")
	Sounds.feel("warn" if _mood == "alarm" else "tap")
	_page()


func _page() -> void:
	_since = 0
	_drawn = []
	_next.text = "Next" if _pages.size() > 1 else "Got it"
	_lay()


func _go_on() -> void:
	if not up:
		return
	_pages.pop_front()
	if _pages:
		_page()
		return
	_finish()


func _finish() -> void:
	heard.append(lesson)
	_done()


## A press on something lit is the start of doing it, so he gets out of the way before it lands:
## the same touch can swipe a card. While he has more to say, it only brings that on.
func _input(event: InputEvent) -> void:
	if not up or not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or _covers(event.position):
		return
	if not _shapes(true).any(func(shape: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(event.position, _around(shape, 5))):
		return
	if _pages.size() > 1:
		get_viewport().set_input_as_handled()
		Sounds.play("tap")
		_go_on()
		return
	var button: Button = {"end": main.fight.end, "out": main.fight._out}.get(_pages[0][0])
	_finish()
	if button: # it only takes a press if it was under the thumb beforehand, which he was instead
		get_viewport().set_input_as_handled()
		button.button_down.emit()
		button.button_up.emit()
		button.pressed.emit()


## Whether his face, his words or his buttons are at this place.
func _covers(at: Vector2) -> bool:
	return Rect2(_box.position, _box.size - Vector2(0, 52)).has_point(at) or _next.get_rect().has_point(at) or _off.get_rect().has_point(at)


## No more lessons, until they are turned back on in Settings.
func _hush() -> void:
	if not up:
		return
	on = false
	_done()
	main.toast.add("", "Commander off", "Settings turns him back on.")


func _done() -> void:
	up = false
	lesson = ""
	_quiet = 0
	hide()
	main.fight.locked = main.prizes.up # at once, for a press that is on its way
	main.fight.hand.enabled = main.fight.can_act()
	main.save()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed: # only the button goes on
		Motion.bump(_next, 1.12)


## Works out where he goes: out of the way of what he points at, and near the thumb if he can be.
func _lay() -> void:
	var shapes := _shapes()
	var now := [shapes, size, _safe, minf(_since, 0.3), _talking(), _hop(), _pages]
	if now == _drawn:
		return
	_drawn = now
	var wide := minf(_safe.size.x - 16, 470)
	_lines = Look.wrap(_pages[0][1], SIZE, wide - FACE.x - 34)
	var tall := maxf(FACE.y + 22, 24 + _lines.size() * (SIZE + 3)) + 48
	var marks: Array = shapes.map(func(shape: PackedVector2Array) -> Rect2: return _bounds(shape).grow(12))
	var foot := minf(_safe.end.y, size.y - 12) - tall - 4
	var left := _safe.position.x + 8
	var right := _safe.end.x - wide - 8
	var top := _safe.position.y + 8
	var spots := [Vector2(left, foot), Vector2(right, foot)]
	for mark: Rect2 in marks:
		for x: float in [left, right]:
			spots.append_array([Vector2(x, mark.position.y - tall), Vector2(x, mark.end.y)])
	spots.append_array([Vector2(left, top), Vector2(right, top)])
	var best: Vector2 = spots[0]
	var least := INF
	for at: Vector2 in spots:
		var place := Rect2(Vector2(at.x, clampf(at.y, top, maxf(foot, top))), Vector2(wide, tall))
		var over: float = marks.reduce(func(sum: float, mark: Rect2) -> float: return sum + place.intersection(mark).get_area(), 0.0)
		if over < least:
			least = over
			best = place.position
	_box = Rect2(best, Vector2(wide, tall))
	_next.size = _next.custom_minimum_size
	_next.position = _box.end - _next.size - Vector2(4, 0)
	_off.size = _off.custom_minimum_size
	_off.position = Vector2(_box.position.x + 4, _box.end.y - _off.size.y)
	queue_redraw()


func _talking() -> bool:
	return not Look.still and _since < 0.25 + _pages[0][1].length() * 0.016 and fmod(_since, 0.22) < 0.12


func _hop() -> float:
	return 0.0 if Look.still else snappedf(absf(sin(_since * 3.8)) * 5, 0.5)


func _draw() -> void:
	if not up:
		return
	var land := 1.0 if Look.still or _pages.is_empty() else ease(minf(1, _since / 0.16), 0.3)
	var shapes := _shapes()
	var lit := shapes.map(func(shape: PackedVector2Array) -> PackedVector2Array: return _around(shape, 5))
	_draw_dark(lit)
	for line: PackedVector2Array in _joined(shapes.map(func(shape: PackedVector2Array) -> PackedVector2Array: return _around(shape, 5 + _hop() * 0.6))):
		Look.draw_shape(self, line, Look.NONE, Look.INK, 9)
		Look.draw_shape(self, line, Look.NONE, Look.GOLD, 5)
	var alarm := _mood == "alarm"
	# His words, in a balloon whose tail points at him.
	var balloon := Rect2(_box.position + Vector2(FACE.x + 10, 0), Vector2(_box.size.x - FACE.x - 10, _box.size.y - 56))
	draw_set_transform(balloon.get_center() * (1 - lerpf(0.9, 1, land)), 0, Vector2.ONE * lerpf(0.9, 1, land))
	var shape := Look.cut(balloon, 5)
	var tail := balloon.position + Vector2(3, 62)
	Look.draw_shape(self, PackedVector2Array([tail + Vector2(4, -12), tail + Vector2(4, 14), tail + Vector2(-17, 6)]), Look.TEXT, Look.INK, 4, 4)
	Look.draw_shape(self, shape, Look.TEXT, Look.INK, 4, 4)
	draw_colored_polygon(PackedVector2Array([tail + Vector2(9, -13), tail + Vector2(9, 15), tail + Vector2(-8, 6)]), Look.TEXT)
	var y := balloon.get_center().y - (_lines.size() - 1) * (SIZE + 3) / 2.0
	for i in _lines.size():
		Look.text(self, Vector2(balloon.position.x + 13, y + i * (SIZE + 3)), _lines[i], SIZE, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0)
	# His face, on a screen.
	draw_set_transform(Vector2.ZERO)
	var frame := Rect2(_box.position, FACE)
	var pane := Look.cut(frame, 5)
	Look.draw_shape(self, pane, Look.RED.darkened(0.2) if alarm else Look.MOOD[1][0].darkened(0.2), Look.NONE, 3, 5)
	Page.through(self, pane, Look.picture("rays"), frame.grow(30))
	var talk := _talking()
	var face := Look.picture("commander-" + (("alarm" if talk else "calm") if alarm else ("talk" if talk else "calm")))
	Page.through(self, pane, face, Rect2(frame.position + Vector2(-3, 4), Vector2(118, 122)))
	Look.draw_shape(self, pane, Look.NONE, Look.INK, 5)
	var plate := Rect2(frame.position.x - 1, frame.end.y - 9, FACE.x + 2, 22)
	Look.draw_shape(self, Look.cut(plate, 3), Look.GOLD, Look.INK, 3)
	Look.text(self, plate.get_center(), "Commander", 18, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)


func _bounds(shape: PackedVector2Array) -> Rect2:
	var box := Rect2(shape[0], Vector2.ZERO)
	for p in shape:
		box = box.expand(p)
	return box


## One outline around things that touch, such as the cards in a hand.
func _joined(shapes: Array) -> Array:
	var all: Array = []
	for shape: PackedVector2Array in shapes:
		var one := shape
		var apart: Array = []
		for other: PackedVector2Array in all:
			var both := Geometry2D.merge_polygons(one, other)
			if both.size() == 1:
				one = both[0]
			else:
				apart.append(other)
		all = apart + [one]
	return all


func _around(shape: PackedVector2Array, far: float) -> PackedVector2Array:
	var grown := Geometry2D.offset_polygon(shape, far, Geometry2D.JOIN_MITER)
	return grown[0] if grown else shape


## Everything goes dark but these. They have to be convex: the dark is cut off along each side in turn.
func _draw_dark(lit: Array) -> void:
	var left: Array = [PackedVector2Array([Vector2(-20, -20), Vector2(size.x + 20, -20), size + Vector2(20, 20), Vector2(-20, size.y + 20)])]
	for hole: PackedVector2Array in lit:
		var turn := 1.0 if not Geometry2D.is_polygon_clockwise(hole) else -1.0
		var outside: Array = []
		for i in hole.size():
			var a := hole[i]
			var along := (hole[(i + 1) % hole.size()] - a).normalized() * 4000
			var out := along.orthogonal() * turn
			var inside: Array = []
			for piece: PackedVector2Array in left:
				outside.append_array(Geometry2D.intersect_polygons(piece, PackedVector2Array([a - along, a + along, a + along + out, a - along + out])))
				inside.append_array(Geometry2D.intersect_polygons(piece, PackedVector2Array([a - along, a + along, a + along - out, a - along - out])))
			left = inside
		left = outside
	for piece: PackedVector2Array in left:
		if Geometry2D.triangulate_polygon(piece):
			draw_colored_polygon(piece, Color(Look.INK, 0.72))
