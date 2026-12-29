class_name Report
extends Part
## The run as three comic panels: what ended it, the biggest hit, and what became of the crew.

const GAP := 7.0

var _s := {}


func _init(s: Dictionary) -> void:
	_s = s
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	accessibility_name = "%s. Biggest hit %d." % [Words.cause(s), s.stats.best]
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size.y = 236 if size.x < 640 else 190


func _draw() -> void:
	var wide := size.x >= 640
	var tall := size.y - 4
	var first := size.x * (0.32 if wide else 0.52)
	_ending(Rect2(0, 0, first, tall if wide else tall * 0.58))
	if wide:
		var rest := size.x - first - GAP
		_hit(Rect2(first + GAP, 0, rest * 0.3, tall))
		_crew(Rect2(first + GAP * 2 + rest * 0.3, 0, rest * 0.7 - GAP, tall))
	else:
		_hit(Rect2(first + GAP, 0, size.x - first - GAP, tall * 0.58))
		_crew(Rect2(0, tall * 0.58 + GAP, size.x, tall * 0.42 - GAP))


## A panel with a coloured ground. Returns its outline, for what goes in it.
func _panel(box: Rect2, colour: Color) -> PackedVector2Array:
	var shape := Look.cut(box.grow(-2), 9)
	Look.draw_shape(self, shape, colour, Look.INK, 4)
	var side := maxf(box.size.x, box.size.y) * 1.6
	Page.through(self, shape, Look.picture("rays"), Rect2(box.get_center() - Vector2(side, side) / 2, Vector2(side, side)))
	return shape


func _edge(shape: PackedVector2Array) -> void:
	Look.draw_shape(self, shape, Look.NONE, Look.TEXT, 2.6)


func _caption(at: Vector2, words: String, most: float, big := 19) -> void:
	big = mini(big, int(big * (most - 16) / Look.measure(words, big, true)))
	var w := Look.measure(words, big, true) + 16
	Look.draw_shape(self, Look.cut(Rect2(at, Vector2(w, 25)), 4), Look.GOLD, Look.INK, 2.6, 2)
	Look.text(self, at + Vector2(w / 2, 12.5), words, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)


## Whoever ended it looks out of the first one.
func _ending(box: Rect2) -> void:
	var won: bool = _s.status == "won"
	var shape := _panel(box, Look.GREEN.darkened(0.35) if won else Look.RED.darkened(0.15))
	var left := Rules.living(_s)
	var who: String = _s.stats.get("killer", "")
	if not who and left:
		who = left[0].id
	if won or not who:
		_people(shape, box, _s.crew if won else _s.started)
	else:
		var foe := left.filter(func(t: Dictionary) -> bool: return t.id == who)
		var k := maxf(box.size.y / 190, box.size.x / 240)
		var picture := Look.picture(who + "2" if foe and foe[0].phase == 2 else who)
		Page.through(self, shape, picture, Rect2(box.get_center() + Vector2(-140, -112) * k, Vector2(280, 390) * k))
	_edge(shape)
	_caption(box.position + Vector2(5, box.size.y - 32), Words.cause(_s), box.size.x - 10)


func _people(shape: PackedVector2Array, box: Rect2, who: Array) -> void:
	var step := box.size.x / (who.size() + 0.5)
	var big := Vector2(128, 120) * minf(box.size.y / 110, step / 74)
	for i in who.size():
		Page.through(self, shape, Look.face(who[i], 0, who[i] in _s.stats.breaks), Rect2(Vector2(box.position.x + step * (i + 0.75) - big.x / 2, box.end.y - big.y * 0.86 - 24), big))


func _hit(box: Rect2) -> void:
	var shape := _panel(box, Look.ORANGE.darkened(0.12))
	_edge(shape)
	var best: int = _s.stats.best
	var middle := box.get_center()
	Look.inked(self, middle + Vector2(0, 2), str(best), mini(76, int(box.size.x * 0.5)), Look.TEXT, 14)
	_caption(box.position + Vector2(5, 5), "Biggest hit", box.size.x - 10)
	if best:
		var words: String = _s.stats.bestName
		Look.inked(self, Vector2(middle.x, box.end.y - 20), words, mini(22, int(22 * (box.size.x - 20) / Look.measure(words, 22, true))), Look.GOLD, 6)


## The three of them. A red cross says who broke, and the words under it where.
func _crew(box: Rect2) -> void:
	var each := (box.size.x - GAP * 2) / 3
	for i in _s.started.size():
		var who: String = _s.started[i]
		var part := Rect2(box.position + Vector2(i * (each + GAP), 0), Vector2(each, box.size.y))
		var where := Words.broke(_s, who)
		var shape := _panel(part, Look.INK if where else Look.CREW[who][0].darkened(0.25))
		var k := minf(part.size.y / 74, part.size.x / 90)
		Page.through(self, shape, Look.face(who, 0, where != ""), Rect2(Vector2(part.get_center().x - 64 * k, part.end.y - 100 * k), Vector2(128, 120) * k), Color(0.6, 0.55, 0.65) if where else Color.WHITE)
		if where:
			for d: Array in [[0.2, 0.12, 0.8, 0.7], [0.8, 0.12, 0.2, 0.7]]:
				draw_line(part.position + part.size * Vector2(d[0], d[1]), part.position + part.size * Vector2(d[2], d[3]), Color(Look.RED, 0.75), 5, true)
		_edge(shape)
		var words := where if where else "Still standing"
		var big := mini(17, int(17 * (part.size.x - 12) / Look.measure(words, 17)))
		Look.draw_shape(self, Look.cut(Rect2(part.position.x + 3, part.end.y - 22, part.size.x - 6, 19), 2), Look.INK)
		Look.text(self, Vector2(part.get_center().x, part.end.y - 13), words, big, Look.WARN if where else Look.MINT)
