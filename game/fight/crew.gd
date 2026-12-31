extends Part
## The crew's heads, in the corner of the room. One turns red only when they really are about to break.

const BACK := {"Marine": Color("2a3a4a"), "Medic": Color("24424a"), "Engineer": Color("33364e"), "Android": Color("3a2e48")}

var alarm := 0.0
var _panels: Array[PackedVector2Array] = []
var _who: Array = []
var _now := {} # for each member: how lit and how red
var _want := {}
var _panic := 0
var _doomed: Array = [] # about to break


func lay(area: Rect2) -> void:
	_panels.clear()
	var wide := (area.size.x - Page.GAP * 2) / 3
	for i in 3:
		_panels.append(Look.cut(Rect2(area.position.x + i * (wide + Page.GAP), area.position.y, wide, area.size.y), 5))
	queue_redraw()


func show_state(s: Dictionary, doomed := []) -> void:
	_who = s.started
	_doomed = doomed
	_panic = 100 if s.last else s.panic
	queue_redraw()
	for who: String in _who:
		var here: bool = who in s.crew
		_want[who] = {"here": here, "lit": 1.0 if who in s.acted else 0.0, "red": 1.0 if here and who in doomed else 0.0}
		if not _now.has(who):
			_now[who] = {"lit": 0.0, "red": 0.0}


## Someone's panel on the screen. Empty if there is no room for the crew.
func outline(who: String) -> PackedVector2Array:
	var i := _who.find(who)
	return get_global_transform() * _panels[i] if visible and i >= 0 and i < _panels.size() else PackedVector2Array()


func _process(delta: float) -> void:
	var shown := [alarm, _shaking()]
	for who: String in _who:
		var n: Dictionary = _now[who]
		n.lit = move_toward(n.lit, _want[who].lit, delta * 6)
		n.red = move_toward(n.red, _want[who].red, delta * 6)
		shown.append_array([who, n.lit, n.red])
	refresh(shown + [_doomed, not Look.still and Look.blink(500, 250)])


## At the top step of panic, whoever is about to break can't keep still.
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
			_draw_face(panel, box, Look.face(who, 0, true), Vector2.ZERO, Color(0.45, 0.42, 0.5))
			for d: Array in [[box.position, box.end], [Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y)]]:
				draw_line(d[0].lerp(d[1], 0.12), d[0].lerp(d[1], 0.88), Color(Look.RED, 0.8), 4, true)
			continue
		var back: Color = BACK[who].lerp(Look.CREW[who][0].darkened(0.35), n.lit).lerp(Look.RED.darkened(0.2), n.red * lerpf(0.6, 1, alarm))
		draw_colored_polygon(panel, back)
		var square := maxf(box.size.x, box.size.y) * 1.5
		Page.through(self, panel, Look.picture("rays"), Rect2(box.get_center() - Vector2(square, square) / 2, Vector2(square, square)), Color(1, 1, 1, maxf(n.lit, n.red)))
		_draw_face(panel, box, Look.face(who, _panic), Vector2(2, -2) if n.red > 0.5 and _shaking() else Vector2.ZERO)
		Look.draw_shape(self, panel, Look.NONE, Look.INK, 4)
		if n.red > 0.5 and alarm > 0:
			Look.draw_shape(self, panel, Look.NONE, Color(Look.GOLD, alarm), 2)
		if who in _doomed:
			var words := "Breaking"
			var tag := Rect2(box.position.x + 3, box.end.y - 22, box.size.x - 6, 20)
			var lit: bool = not Look.still and Look.blink(500, 250)
			Look.draw_shape(self, Look.cut(tag, 3), Look.TEXT if lit else Look.RED, Look.INK, 2.6)
			Look.text(self, tag.get_center(), words, mini(18, int(18 * (tag.size.x - 8) / Look.measure(words, 18, true))), Look.RED if lit else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 0, true)


func _draw_face(panel: PackedVector2Array, box: Rect2, picture: Texture2D, nudge: Vector2, tint := Color.WHITE) -> void:
	var k := minf(box.size.y / 66, box.size.x / 74)
	var big := Vector2(128, 120) * k
	Page.through(self, panel, picture, Rect2(Vector2(box.get_center().x - big.x / 2, box.end.y - 78 * k) + nudge, big), tint)
