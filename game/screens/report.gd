class_name Report
extends Part
## The run as three comic panels: what ended it, the biggest hit, and what became of the crew.

const GAP := 7.0
const EACH := 0.17 ## between one panel landing and the next

var _s := {}
var _t := -0.35 # it waits for the page to slide in
var _landed := 0


func _init(s: Dictionary) -> void:
	_s = s
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	accessibility_name = "%s. Biggest hit %d." % [Words.cause(s), s.stats.best]
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size.y = 236 if size.x < 640 else 190


func _process(delta: float) -> void:
	if Look.still:
		_t = 9.0
	if _t > 5:
		return
	_t += minf(delta, 0.04)
	while _landed < 5 and _t > _landed * EACH + 0.12:
		_landed += 1
		Sounds.play("stamp", 1.0, 1.0 - _landed * 0.04)
		if _landed == 2 and _s.stats.best:
			Sounds.play("slam3", 0.7)
			Sounds.feel("knock")
	queue_redraw()


## Panels are thrown onto the page one after another. Gives how far this one has landed.
func _throw(nth: int, box: Rect2) -> bool:
	var into := clampf((_t - nth * EACH) / 0.12, 0, 1)
	if into <= 0:
		return false
	var grow := lerpf(1.7, 1, into * into)
	var turn := (1 - into) * (0.12 if nth % 2 else -0.12)
	draw_set_transform_matrix(Transform2D(turn, Vector2(grow, grow), 0, box.get_center()) * Transform2D(0, -box.get_center()))
	return true


func _draw() -> void:
	var wide := size.x >= 640
	var tall := size.y - 4
	var first := size.x * (0.32 if wide else 0.52)
	var rest := size.x - first - GAP
	var a := Rect2(0, 0, first, tall if wide else tall * 0.58)
	var b := Rect2(first + GAP, 0, rest * 0.3, tall) if wide else Rect2(first + GAP, 0, rest, tall * 0.58)
	var c := Rect2(first + GAP * 2 + rest * 0.3, 0, rest * 0.7 - GAP, tall) if wide else Rect2(0, tall * 0.58 + GAP, size.x, tall * 0.42 - GAP)
	if _throw(0, a):
		_ending(a)
	if _throw(1, b):
		_hit(b)
	_crew(c)
	draw_set_transform(Vector2.ZERO)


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
	var best: int = roundi(_s.stats.best * clampf((_t - EACH - 0.12) / 0.6, 0, 1)) if _t < 5 else _s.stats.best
	var middle := box.get_center()
	Look.inked(self, middle + Vector2(0, 2), str(best), mini(76, int(box.size.x * 0.5)), Look.TEXT, 14)
	_caption(box.position + Vector2(5, 5), "Biggest hit", box.size.x - 10)
	if _s.stats.best:
		var words: String = _s.stats.bestName
		Look.inked(self, Vector2(middle.x, box.end.y - 20), words, mini(22, int(22 * (box.size.x - 20) / Look.measure(words, 22, true))), Look.GOLD, 6)


## The three of them. A red cross says who broke, and the words under it where.
func _crew(box: Rect2) -> void:
	var each := (box.size.x - GAP * 2) / 3
	for i in _s.started.size():
		var who: String = _s.started[i]
		var part := Rect2(box.position + Vector2(i * (each + GAP), 0), Vector2(each, box.size.y))
		if not _throw(2 + i, part):
			continue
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
