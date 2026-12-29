extends Part
## In the first fight only: says which card to play next, and points at it.

var fight: Control
var _card := ""
var _tip := Vector2.ZERO


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var state: Dictionary = fight.state
	_card = "" if state.is_empty() or fight.playback.busy or fight.locked else Rules.lesson_card(state)
	visible = _card != ""
	for part: Control in [fight.info, fight._pile]: # this takes their place
		part.modulate.a = 0.0 if visible else 1.0
	if not visible:
		return
	_tip = fight.hand.spot(_card) - global_position
	var hop := 0.0 if Look.still else absf(sin(Time.get_ticks_msec() / 260.0)) * 12
	refresh([_card, _tip.round(), snappedf(hop, 0.5), fight.size])


func _draw() -> void:
	if not _card or _tip == Vector2.INF:
		return
	var hop := 0.0 if Look.still else absf(sin(Time.get_ticks_msec() / 260.0)) * 12
	var at := _tip + Vector2(0, 6 - hop)
	Look.draw_shape(self, PackedVector2Array([at + Vector2(0, -34), at + Vector2(20, -12), at + Vector2(8, -12), at + Vector2(8, 8), at + Vector2(-8, 8), at + Vector2(-8, -12), at + Vector2(-20, -12)]), Look.GOLD, Look.INK, 3.4, 2)
	var words: String = Words.LESSON[_card]
	var room := Rect2(fight.info.global_position - global_position, fight.info.size)
	if room.size.x < 300: # a column at the side, on a wide screen
		room = Rect2(fight.scene.global_position - global_position, fight.scene.size)
		room.position.y = room.end.y - 40
	var big := mini(25, int(25 * (room.size.x - 44) / Look.measure(words, 25, true)))
	var w := Look.measure(words, big, true) + 30
	var box := Rect2(room.get_center().x - w / 2, room.position.y - 8, w, 38)
	Look.draw_shape(self, Look.cut(box, 6), Look.GOLD, Look.INK, 3.6, 4)
	Look.text(self, box.get_center(), words, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
