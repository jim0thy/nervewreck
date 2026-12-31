extends Part
## Oxygen left this turn, and which crew have acted. All three set off the finisher.

var _s := {}
var _view := {}
var _dim := false
var _fill: Array[float] = [] # how full each tank looks


func show_state(s: Dictionary, view: Dictionary, busy: bool) -> void:
	_s = s
	_view = view
	_dim = busy
	queue_redraw()


## The outline of the three crew marks on the screen.
func team_shape() -> PackedVector2Array:
	return get_global_transform() * Look.cut(Rect2(size.x - 48, size.y / 2 - 13, 45, 26))


## The outline of the oxygen on the screen.
func tank_shape() -> PackedVector2Array:
	return get_global_transform() * Look.cut(Rect2(-2, size.y / 2 - 18, size.x - 54, 36))


func team_spot() -> Vector2:
	return global_position + Vector2(size.x - 24, size.y / 2)


func _process(delta: float) -> void:
	if _s.is_empty():
		return
	var tanks := maxi(Data.RULES.oxygen, _s.oxygen)
	while _fill.size() < tanks:
		_fill.append(0.0)
	for i in _fill.size(): # they fill one after another, and empty at once
		var want := 1.0 if i < _s.oxygen else 0.0
		if want > _fill[i] and i > 0 and _fill[i - 1] < 0.6 and not Look.still:
			break
		if want > _fill[i] and _fill[i] == 0 and visible:
			Sounds.note("tick", i * 2 - 5, 0.35)
		_fill[i] = want if Look.still else move_toward(_fill[i], want, delta * 8)
	refresh([Look.blink(500, 250), _fill.duplicate()])


func _draw() -> void:
	if _s.is_empty():
		return
	var y := size.y / 2
	var tanks := maxi(Data.RULES.oxygen, _s.oxygen)
	var fade := 0.45 if _dim else 1.0
	for i in tanks:
		var full: float = _fill[i] if i < _fill.size() else 0.0
		var grow := 5.0 * sin(full * PI) # it jumps as it changes
		Look.rounded(self, Rect2(i * 20 + 1, y - 13, 17, 30), Color(Look.INK, fade), Look.NONE, 0, 5)
		var tank := Rect2(i * 20, y - 15, 17, 30).grow(grow)
		Look.rounded(self, tank, Color(Look.RAISE, fade), Color(Look.INK, fade), 3, 5)
		if full > 0:
			var inside := tank.grow(-3)
			inside.position.y += inside.size.y * (1 - full)
			inside.size.y *= full
			Look.rounded(self, inside, Color(Look.AIR_LIGHT.lerp(Color.WHITE, sin(full * PI)), fade), Look.NONE, 0, 3)
			draw_rect(Rect2(tank.position.x + 5, inside.position.y + 2, 2.5, maxf(0, inside.size.y - 7)), Color(1, 1, 1, 0.8 * fade))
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
