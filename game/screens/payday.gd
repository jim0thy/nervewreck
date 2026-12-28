class_name Payday
extends Part
## What a fight paid: each part is stamped down in turn, and its scrap flies to the total.
## Any tap finishes it at once.

signal finished

const STAMP := 0.12 ## seconds for one stamp to land
const FLY := 0.24 ## and for its scrap to reach the total
const ROW := 31.0
const SIDE := 92.0 ## the room the total takes, on the right
const NOTES := [0, 3, 5, 7, 10, 12, 15]

var done := false
var _lines: Array = [] # [words, scrap]
var _have := 0 # before any of it
var _spots: Array[Rect2] = []
var _clock := 0.0
var _landed := 0
var _paid := 0
var _bump := 0.0


func _init(s: Dictionary) -> void:
	_lines = Words.payslip(s)
	_have = s.scrap
	for line: Array in _lines:
		_have -= line[1]
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	accessibility_name = "+%d scrap, you have %d" % [s.scrap - _have, s.scrap]
	resized.connect(_place)
	_place()


func _place() -> void:
	var wide := maxf(size.x, 200) - SIDE
	var at := Vector2.ZERO
	_spots.clear()
	for line: Array in _lines:
		var w := minf(wide, Look.measure(line[0], 18) + Look.measure("+%d" % line[1], 22, true) + 26)
		if at.x + w > wide and at.x > 0:
			at = Vector2(0, at.y + ROW)
		_spots.append(Rect2(at, Vector2(w, ROW - 5)))
		at.x += w + 6
	custom_minimum_size.y = maxf(46, at.y + ROW)
	queue_redraw()


## Never more than a second and a half, however much there is.
func _gap() -> float:
	return minf(0.2, 0.9 / maxi(1, _lines.size()))


func _start(i: int) -> float:
	return 0.12 + i * _gap()


func _process(delta: float) -> void:
	if done:
		if _bump > 0:
			_bump = move_toward(_bump, 0, delta * 5)
			queue_redraw()
		return
	_clock += delta
	_bump = move_toward(_bump, 0, delta * 5)
	while _landed < _lines.size() and _clock > _start(_landed) + STAMP:
		Sounds.note("tick", NOTES[mini(_landed, NOTES.size() - 1)])
		Sounds.buzz(18, 0.35)
		_landed += 1
	while _paid < _lines.size() and _clock > _start(_paid) + STAMP + FLY:
		_paid += 1
		_bump = 1.0
	if _paid == _lines.size():
		_finish()
	queue_redraw()


func _finish() -> void:
	if done:
		return
	done = true
	_landed = _lines.size()
	_paid = _lines.size()
	_bump = 1.0
	Sounds.play("scrap")
	Sounds.buzz(50, 0.5)
	queue_redraw()
	finished.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _clock > 0.1:
		_finish()


func _draw() -> void:
	var bolt := Look.picture("mark-haul-scrap")
	var total := Vector2(size.x - SIDE + 26, custom_minimum_size.y / 2)
	for i in _lines.size():
		var into := clampf((_clock - _start(i)) / STAMP, 0, 1)
		if done:
			into = 1.0
		if into <= 0:
			continue
		var spot := _spots[i]
		var grow := 1.0 if Look.still else lerpf(1.8, 1, into * into)
		draw_set_transform(spot.get_center(), 0.0 if Look.still else lerpf(-0.14, -0.02 if i % 2 else 0.02, into), Vector2(grow, grow))
		var box := Rect2(-spot.size / 2, spot.size)
		Look.draw_shape(self, Look.cut(box), Color(Look.TEXT, into), Color(Look.INK, into), 2.6, 2)
		Look.text(self, Vector2(box.position.x + 9, 0), _lines[i][0], 18, Color(Look.INK, into), HORIZONTAL_ALIGNMENT_LEFT, 0)
		Look.text(self, Vector2(box.end.x - 8, 0), "+%d" % _lines[i][1], 22, Color(Look.RED, into), HORIZONTAL_ALIGNMENT_RIGHT, 0, true)
	draw_set_transform(Vector2.ZERO)
	var sum := _have
	for i in _paid:
		sum += _lines[i][1]
	var k := 1.0 if Look.still else 1 + 0.35 * _bump
	draw_set_transform(total, 0, Vector2(k, k))
	draw_texture_rect(bolt, Rect2(-19, -19, 38, 38), false)
	draw_set_transform(total + Vector2(22, 0), 0, Vector2(k, k))
	Look.text(self, Vector2.ZERO, str(sum), 38, Look.GOLD, HORIZONTAL_ALIGNMENT_LEFT, 2.5)
	draw_set_transform(Vector2.ZERO)
	if done or Look.still:
		return
	for i in _lines.size():
		var gone := (_clock - _start(i) - STAMP) / FLY
		if gone <= 0 or gone >= 1:
			continue
		for n in mini(5, _lines[i][1]):
			var t := clampf(gone * 1.4 - n * 0.09, 0, 1)
			var at := _spots[i].get_center().lerp(total, t * t) - Vector2(0, sin(t * PI) * (16 + n * 7))
			draw_texture_rect(bolt, Rect2(at - Vector2(9, 9), Vector2(18, 18)), false)
