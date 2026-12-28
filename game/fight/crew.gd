extends Part
## The three crew, seen from behind. The brightest one breaks if panic reaches the limit.

const SIZE := Vector2(112, 104)

var zoom := 1.0
var alarm := 0.0
var _who: Array = []
var _now := {} # for each member: how bright, how far up, and a lunge
var _want := {}


func show_state(s: Dictionary, risk: String) -> void:
	_who = s.started
	queue_redraw()
	for who: String in _who:
		var here: bool = who in s.crew
		var acted: bool = who in s.acted
		_want[who] = {"light": 1.25 if who == risk else 1.0 if acted else 0.6, "up": -SIZE.y - 20 if not here else 8.0 if who == risk else 6.0 if acted else 0.0, "edge": here and who == risk}
		if not _now.has(who):
			_now[who] = {"light": 0.6, "up": 0.0, "lunge": 0.0}


## All of them move as one.
func lunge() -> void:
	for i in _who.size():
		var who: String = _who[i]
		var t := create_tween()
		t.tween_interval(i * 0.04)
		t.tween_method(func(k: float) -> void: _now[who].lunge = 46 * sin(PI * maxf(0, k - 0.3) / 0.7) - 14 * sin(PI * minf(1, k / 0.35)), 0.0, 1.0, 0.48)


func _process(delta: float) -> void:
	var shown := [zoom, alarm, _shaking()]
	for who: String in _who:
		var n: Dictionary = _now[who]
		n.light = lerpf(n.light, _want[who].light, 1 - exp(-delta * 12))
		n.up = lerpf(n.up, _want[who].up, 1 - exp(-delta * 12))
		shown.append_array([who, n.light, n.up, n.lunge])
	refresh(shown)


## At the top step of panic, whoever is on edge can't keep still.
func _shaking() -> bool:
	return alarm >= 1 and not Look.still and Look.blink(160, 80)


func _draw() -> void:
	var big := SIZE * zoom
	for i in _who.size():
		var who: String = _who[i]
		var n: Dictionary = _now[who]
		var x := lerpf(-14, size.x - big.x + 14, i / maxf(1, _who.size() - 1))
		var at := Vector2(x, size.y - big.y + (12 - n.up - n.lunge) * zoom).round()
		if _want[who].edge and _shaking():
			at += Vector2(2, -2)
		var light := Color(n.light, n.light, n.light)
		draw_texture_rect(Look.picture(who + "-cold"), Rect2(at, big), false, light)
		if alarm > 0:
			draw_texture_rect(Look.picture(who + "-alarm"), Rect2(at, big), false, Color(light, alarm))
