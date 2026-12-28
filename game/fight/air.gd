extends Part
## Oxygen left this turn, and which crew have acted. All three set off the finisher.

var _s := {}
var _view := {}
var _dim := false


func show_state(s: Dictionary, view: Dictionary, busy: bool) -> void:
	_s = s
	_view = view
	_dim = busy
	queue_redraw()


func team_spot() -> Vector2:
	return global_position + Vector2(size.x - 24, size.y / 2)


func _process(_delta: float) -> void:
	refresh([Look.blink(500, 250)])


func _draw() -> void:
	if _s.is_empty():
		return
	var y := size.y / 2
	var tanks := maxi(Data.RULES.oxygen, _s.oxygen)
	var fade := 0.45 if _dim else 1.0
	for i in tanks:
		var full: bool = i < _s.oxygen
		Look.rounded(self, Rect2(i * 20 + 1, y - 13, 17, 30), Color(Look.INK, fade), Look.NONE, 0, 5)
		Look.rounded(self, Rect2(i * 20, y - 15, 17, 30), Color(Look.AIR_LIGHT if full else Look.RAISE, fade), Color(Look.INK, fade), 3, 5)
		if full:
			draw_rect(Rect2(i * 20 + 5, y - 10, 2.5, 18), Color(1, 1, 1, 0.8 * fade))
	var words := "%d oxygen" % _s.oxygen if tanks < 4 else str(_s.oxygen)
	Look.text(self, Vector2(tanks * 20 + 4, y), words, 20, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in _s.started.size():
		var who: String = _s.started[i]
		var c: Array = Look.CREW[who]
		var pip := Rect2(size.x - 48 + i * 16, y - 13, 13, 26)
		if not who in _s.crew:
			Look.draw_shape(self, Look.cut(pip), Color(Look.INK, 0.5), Look.INK, 2)
		elif who in _s.acted or (who in _view.acted and Look.blink(500, 250)):
			Look.draw_shape(self, Look.cut(pip), c[0].lightened(0.3) if _s.teamed else c[0], Look.INK, 2.6)
		else:
			Look.draw_shape(self, Look.cut(pip), Look.INK, c[0], 2)
