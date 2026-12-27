extends Control
## The panic bar, the multiplier and the heartbeat trace.

const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")
const PLAIN := preload("res://fonts/Barlow-SemiBold.ttf")
const BACK := {1: Color("0d1615"), 2: Color("2a2611"), 3: Color("55220c"), 5: Color("a60e1a")}

var panic := 0
var after := 0 # where panic would go if the picked card were played
var breaks := false
var flat := false
var _shown := 0.0
var _back: Color = BACK[1]
var _since_beat := 1.0
var _points: Array[float] = []
var _clock := 0.0


func show_panic(now: int, then: int, will_break: bool) -> void:
	panic = now
	after = then
	breaks = will_break


func beat() -> void:
	_since_beat = 0.0


func _process(delta: float) -> void:
	_since_beat += delta
	_shown = lerpf(_shown, panic, 1 - exp(-delta * 10))
	_back = _back.lerp(BACK[Rules.mult(panic)], 1 - exp(-delta * 7))
	_clock += delta
	while _clock > 0.03:
		_clock -= 0.03
		var t := _since_beat
		var wave := 0.0 if flat else -0.2 if t < 0.04 else 1.0 if t < 0.09 else -0.45 if t < 0.14 else 0.22 if t > 0.24 and t < 0.34 else 0.0
		_points.append(wave * (0.35 + panic / 150.0))
	_points = _points.slice(-ceili(size.x / 3))
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _back)
	if _points.size() > 1:
		var line := PackedVector2Array()
		for i in _points.size():
			line.append(Vector2(size.x - (_points.size() - i) * 3, size.y * 0.55 - _points[i] * size.y * 0.5))
		draw_polyline(line, Color(1, 1, 1, 0.35), 2, true)

	var bump := 1 + (0.02 + panic * 0.0016) * maxf(0, 1 - _since_beat / 0.24)
	draw_set_transform(Vector2(44, size.y / 2), 0, Vector2(bump, bump))
	draw_string(BOLD, Vector2(-32, 20), "×%d" % Rules.mult(panic), HORIZONTAL_ALIGNMENT_CENTER, 64, 58)
	draw_set_transform(Vector2.ZERO)

	var bar := Rect2(92, 24, size.x - 108, 16)
	var text := "Panic %d" % panic
	if breaks:
		text += " → %d" % Rules.LIMIT
	elif after != panic:
		text += " → %d (×%d)" % [after, Rules.mult(after)]
	draw_string(PLAIN, Vector2(bar.position.x, 18), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
	draw_rect(bar, Color(0, 0, 0, 0.63))
	var goal := float(Rules.LIMIT if breaks else after)
	var k := bar.size.x / Rules.LIMIT
	draw_rect(Rect2(bar.position, Vector2(maxf(_shown, goal) * k, bar.size.y)), Color(1, 1, 1, 0.5))
	draw_rect(Rect2(bar.position, Vector2((_shown if after == panic and not breaks else minf(_shown, goal)) * k, bar.size.y)), Color.WHITE)
	for step: Array in Rules.CURVE:
		if step[0] > 0:
			var x: float = bar.position.x + step[0] * k
			draw_rect(Rect2(x - 1, bar.position.y, 2, bar.size.y), Color.BLACK)
			draw_string(PLAIN, Vector2(x - 15, bar.end.y + 15), "×%d" % step[1], HORIZONTAL_ALIGNMENT_CENTER, 30, 13)
