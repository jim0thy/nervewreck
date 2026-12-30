extends Part
## Teaches while you play. In the first fight it says which card comes next and points at it.
## After that it gives each hint once ever, when it first matters, and rings what it is about.
## A hint never blocks anything: it goes as soon as you touch a card or end the turn.

var fight: Control
var _card := ""
var _tip := Vector2.ZERO
var _hint := ""
var _words := ""
var _ring := PackedVector2Array() # the outline of what the hint is about, on the screen
var _turn := [] # the turn that had a hint; one is enough
var _since := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	var state: Dictionary = fight.state
	var free: bool = not state.is_empty() and not fight.playback.busy and not fight.locked and fight.is_visible_in_tree() and state.status == "play" and not fight._danger.on
	_card = Rules.lesson_card(state) if free else ""
	if _card or not free or state.lesson:
		_end()
	elif _hint:
		_since += delta
		if fight.hand.pick >= 0 and _hint != "hold" or _moment(state) != _turn:
			_end()
	else:
		_look(state)
	if _hint:
		_ring = _about(state)
	var hop := 0.0 if Look.still else absf(sin(Time.get_ticks_msec() / 260.0)) * 12
	fight.hand.ring(5 + hop * 0.2 if _hint == "hold" else 0.0)
	visible = _card != "" or _hint != ""
	for part: Control in [fight.info, fight._pile]: # this takes their place
		part.modulate.a = 0.0 if visible or (fight._danger.on and fight.info.size.x >= 300) else 1.0
	if not visible:
		return
	_tip = fight.hand.spot(_card) - global_position if _card else Vector2.ZERO
	refresh([_card, _hint, _tip.round(), _ring, snappedf(hop, 0.5), minf(_since, 0.2), fight.size])


## Changes with every card played.
func _moment(state: Dictionary) -> Array:
	return [state.fights, state.turn, state.hand.size(), state.oxygen, state.chain]


func _end() -> void:
	_hint = ""


## The first hint that fits this moment and hasn't been given yet.
func _look(state: Dictionary) -> void:
	var now := _moment(state)
	if fight.hand.pick >= 0 or (_turn and _turn.slice(0, 2) == now.slice(0, 2) and not fight.spent):
		return
	for id: String in Words.TIPS:
		if id in fight.tips or not _fits(id, state) or (id != "end" and _turn and _turn.slice(0, 2) == now.slice(0, 2)):
			continue
		_hint = id
		_turn = now
		_since = 0
		var foe := _charging(state)
		_words = Words.TIPS[id].format({"limit": Rules.limit(state), "who": state.edge, "n": state.threats[foe].charge if foe >= 0 else 0})
		fight.tips.append(id)
		Sounds.play("tap", 0.7, 1.3)
		return


func _fits(id: String, state: Dictionary) -> bool:
	match id:
		"attack": return state.turn == 1 and not fight._raid()
		"end": return fight.spent
		"limit": return state.panic >= 65 and state.edge != "" and not Data.CREW[state.edge].immune
		"charge": return _charging(state) >= 0
		"runner": return _runner(state) >= 0
		"egg": return fight._raid()
		"close": return state.panic >= 90 and Rules.forecast(state).close
		"team": return state.turn >= 2 and state.crew.size() == Data.RULES.crewSize and state.acted.is_empty()
		"hold": return state.turn >= 3
	return false


## What the hint is about, on the screen.
func _about(state: Dictionary) -> PackedVector2Array:
	match _hint:
		"attack": return fight.threats[state.target].tag_shape()
		"charge": return fight.threats[maxi(0, _charging(state))].tag_shape()
		"runner": return fight.threats[maxi(0, _runner(state))].tag_shape()
		"end", "close": return fight.end.get_global_transform() * Look.cut(Rect2(Vector2.ZERO, fight.end.size - Vector2(0, 6)), 6)
		"team": return fight.air.team_shape()
	return PackedVector2Array() # a card draws its own, and there is no room around the panic bar


func _charging(state: Dictionary) -> int:
	return state.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0 and t.charge > 0)


func _runner(state: Dictionary) -> int:
	return state.threats.find_custom(func(t: Dictionary) -> bool: return t.hp > 0 and t.id == "runner")


func _draw() -> void:
	var hop := 0.0 if Look.still else absf(sin(Time.get_ticks_msec() / 260.0)) * 12
	if _hint:
		if _ring:
			var line: PackedVector2Array = Geometry2D.offset_polygon(get_global_transform().affine_inverse() * _ring, 6 + hop * 0.25, Geometry2D.JOIN_MITER)[0]
			Look.draw_shape(self, line, Look.NONE, Look.INK, 8)
			Look.draw_shape(self, line, Look.NONE, Look.GOLD, 4)
		_say(_words, 1.0 if Look.still else ease(minf(1, _since / 0.14), 0.4))
		return
	if not _card or _tip == Vector2.INF:
		return
	var at := _tip + Vector2(0, 6 - hop)
	Look.draw_shape(self, PackedVector2Array([at + Vector2(0, -34), at + Vector2(20, -12), at + Vector2(8, -12), at + Vector2(8, 8), at + Vector2(-8, 8), at + Vector2(-8, -12), at + Vector2(-20, -12)]), Look.GOLD, Look.INK, 3.4, 2)
	_say(Words.LESSON[_card], 1.0)


func _say(words: String, k: float) -> void:
	var room := Rect2(fight.info.global_position - global_position, fight.info.size)
	if room.size.x < 300: # a column at the side, on a wide screen
		room = Rect2(fight.scene.global_position - global_position, fight.scene.size)
		room.position.y = room.end.y - 40
	var big := mini(25, int(25 * (room.size.x - 44) / Look.measure(words, 25, true)))
	var w := Look.measure(words, big, true) + 30
	draw_set_transform(Vector2(room.get_center().x, room.position.y + 11), 0, Vector2(k, k))
	Look.draw_shape(self, Look.cut(Rect2(-w / 2, -19, w, 38), 6), Look.GOLD, Look.INK, 3.6, 4)
	Look.text(self, Vector2.ZERO, words, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	draw_set_transform(Vector2.ZERO)
