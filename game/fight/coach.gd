extends Part
## In the first fight, says which card comes next and points at it. The mission commander
## (screens/guide.gd) teaches everything else.

var fight: Control
var _card := ""
var _tip := Vector2.ZERO


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	_card = Rules.lesson_card(fight.state) if fight.state and fight.can_act() and fight.is_visible_in_tree() else ""
	visible = _card != ""
	for part: Control in [fight.info, fight._pile]: # this takes their place
		part.modulate.a = 0.0 if visible or (fight._danger.on and fight.info.size.x >= 300) else 1.0
	if visible:
		_tip = fight.hand.spot(_card) - global_position
		refresh([_card, _tip.round(), snappedf(_hop(), 0.5), fight.size])


func _hop() -> float:
	return 0.0 if Look.still else absf(sin(Time.get_ticks_msec() / 260.0)) * 12


func _draw() -> void:
	if not _card or _tip == Vector2.INF:
		return
	var at := _tip + Vector2(0, 6 - _hop())
	Look.draw_shape(self, PackedVector2Array([at + Vector2(0, -34), at + Vector2(20, -12), at + Vector2(8, -12), at + Vector2(8, 8), at + Vector2(-8, 8), at + Vector2(-8, -12), at + Vector2(-20, -12)]), Look.GOLD, Look.INK, 3.4, 2)
	_say(Words.LESSON[_card])


func _say(words: String) -> void:
	var room := Rect2(fight.info.global_position - global_position, fight.info.size)
	if room.size.x < 300: # a column at the side, on a wide screen
		room = Rect2(fight.scene.global_position - global_position, fight.scene.size)
		room.position.y = room.end.y - 40
	var big := mini(25, int(25 * (room.size.x - 44) / Look.measure(words, 25, true)))
	var w := Look.measure(words, big, true) + 30
	draw_set_transform(Vector2(room.get_center().x, room.position.y + 11))
	Look.draw_shape(self, Look.cut(Rect2(-w / 2, -19, w, 38), 6), Look.GOLD, Look.INK, 3.6, 4)
	Look.text(self, Vector2.ZERO, words, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
	draw_set_transform(Vector2.ZERO)
