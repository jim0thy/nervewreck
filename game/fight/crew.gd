extends Part
## The crew's heads, in the corner of the room. The one on edge turns red: they break if panic reaches the limit.

const BACK := {"Marine": Color("2a3a4a"), "Medic": Color("24424a"), "Engineer": Color("33364e"), "Android": Color("3a2e48")}

var alarm := 0.0
var _panels: Array[PackedVector2Array] = []
var _who: Array = []
var _now := {} # for each member: how lit and how red
var _want := {}


func lay(area: Rect2) -> void:
	_panels.clear()
	var wide := (area.size.x - Page.GAP * 2) / 3
	for i in 3:
		_panels.append(Look.cut(Rect2(area.position.x + i * (wide + Page.GAP), area.position.y, wide, area.size.y), 5))
	queue_redraw()


func show_state(s: Dictionary, risk: String) -> void:
	_who = s.started
	queue_redraw()
	for who: String in _who:
		var here: bool = who in s.crew
		_want[who] = {"here": here, "lit": 1.0 if who in s.acted else 0.0, "red": 1.0 if here and who == risk else 0.0}
		if not _now.has(who):
			_now[who] = {"lit": 0.0, "red": 0.0}


func _process(delta: float) -> void:
	var shown := [alarm, _shaking()]
	for who: String in _who:
		var n: Dictionary = _now[who]
		n.lit = move_toward(n.lit, _want[who].lit, delta * 6)
		n.red = move_toward(n.red, _want[who].red, delta * 6)
		shown.append_array([who, n.lit, n.red])
	refresh(shown)


## At the top step of panic, whoever is on edge can't keep still.
func _shaking() -> bool:
	return alarm >= 1 and not Look.still and Look.blink(160, 80)


func _draw() -> void:
	for i in mini(_who.size(), _panels.size()):
		var who: String = _who[i]
		var n: Dictionary = _now[who]
		var panel := _panels[i]
		var box := Rect2(panel[0], Vector2.ZERO)
		for p in panel:
			box = box.expand(p)
		if not _want[who].here:
			Look.draw_shape(self, panel, Look.INK, Look.INK, 4)
			for d: Array in [[box.position, box.end], [Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]]:
				draw_line(d[0].lerp(d[1], 0.2), d[0].lerp(d[1], 0.8), Look.BLOOD, 5, true)
			continue
		var back: Color = BACK[who].lerp(Look.CREW[who][0].darkened(0.35), n.lit).lerp(Look.RED.darkened(0.2), n.red * lerpf(0.6, 1, alarm))
		draw_colored_polygon(panel, back)
		var square := maxf(box.size.x, box.size.y) * 1.5
		Page.through(self, panel, Look.picture("rays"), Rect2(box.get_center() - Vector2(square, square) / 2, Vector2(square, square)), Color(1, 1, 1, maxf(n.lit, n.red)))
		var k := minf(box.size.y / 74, box.size.x / 80)
		var big := Vector2(128, 120) * k
		var at := Vector2(box.get_center().x - big.x / 2, box.end.y - 84 * k)
		if n.red > 0.5 and _shaking():
			at += Vector2(2, -2)
		Page.through(self, panel, Look.picture(who), Rect2(at, big))
		Look.draw_shape(self, panel, Look.NONE, Look.INK, 4)
		if n.red > 0.5 and alarm > 0:
			Look.draw_shape(self, panel, Look.NONE, Color(Look.GOLD, alarm), 2)
