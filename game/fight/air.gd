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
		var tank := Rect2(i * 20, y - 14, 16, 28)
		if i < _s.oxygen:
			Look.box(self, tank, Color(Look.INK, fade))
			draw_rect(Rect2(tank.position + Vector2(2, 2), Vector2(12, 24)), Color(Look.AIR, fade))
			draw_rect(Rect2(tank.position + Vector2(2, 3), Vector2(3, 22)), Color(Color("c2f8ff"), fade))
			draw_rect(Rect2(tank.position + Vector2(11, 3), Vector2(3, 22)), Color(Look.AIR_DARK, fade))
		else:
			Look.outline(self, tank, Color(Look.AIR_DARK, fade), Look.INK)
	var words := "%d oxygen" % _s.oxygen if tanks < 4 else str(_s.oxygen)
	Look.text(self, Vector2(tanks * 20 + 2, y), words, 21, Color(Look.TEXT, fade), HORIZONTAL_ALIGNMENT_LEFT)
	for i: int in _s.started.size():
		var who: String = _s.started[i]
		var c: Array = Look.CREW[who]
		var pip := Rect2(size.x - 48 + i * 16, y - 13, 13, 26)
		if not who in _s.crew:
			Look.outline(self, pip, Color(Look.DIM, 0.4), Look.INK)
		elif who in _s.acted:
			Look.box(self, pip, c[0].lightened(0.3) if _s.teamed else c[0], c[2])
		elif who in _view.acted and Look.blink(500, 250):
			Look.box(self, pip, c[0])
		else:
			Look.outline(self, pip, c[0], Look.INK)
