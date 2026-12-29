extends Part
## This turn so far, on a tag that slides in from the side: the damage done, adding up with
## every card, and the chain. It goes when the turn ends.

const TALL := 62.0

var _total := 0
var _hits := 0
var _chain := 0
var _shown := 0.0
var _bump := 0.0
var _in := 0.0 # how far it has slid in


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func add(damage: int, chain: int) -> void:
	_chain = chain
	if damage:
		_total += damage
		_hits += 1
	_bump = 1.0


func clear() -> void:
	_hits = 0
	_chain = 0


func total() -> int:
	return _total if _hits else 0


func _process(delta: float) -> void:
	var here := _hits > 1 or _chain > 1
	_in = move_toward(_in, 1.0 if here else 0.0, delta * (8 if here else 5))
	if not here and _in == 0:
		_total = 0 if not _hits else _total
		_shown = 0
	_shown = float(_total) if Look.still else move_toward(_shown, _total, delta * maxf(40, (_total - _shown) * 9))
	_bump = move_toward(_bump, 0, delta * 4)
	visible = _in > 0
	refresh([_in, roundi(_shown), _bump, _chain])


func _draw() -> void:
	var heat := clampf(_total / 120.0, 0, 1)
	var colour := Look.ORANGE.lerp(Look.HOT, heat)
	var number := str(roundi(_shown))
	var big := 38 + int(14 * heat)
	var wide := maxf(92, Look.measure(number, big, true) + 34)
	var slide := (1 - ease(_in, 0.35)) * (wide + 30)
	var k := 1.0 if Look.still else 1 + 0.16 * _bump
	draw_set_transform(Vector2(size.x + slide, TALL / 2), -0.04, Vector2(k, k))
	if _total:
		Look.draw_shape(self, PackedVector2Array([Vector2(-wide + 8, -28), Vector2(60, -32), Vector2(60, 26), Vector2(-wide - 6, 24)]), colour, Look.INK, 4, 3)
		Look.inked(self, Vector2(-wide / 2 + 2, -9), number, big, Look.TEXT, 9)
		Look.text(self, Vector2(-wide / 2, 14.5), "this turn", 16, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0)
	if _chain > 1:
		var words := "Chain %d" % _chain
		var w := Look.measure(words, 21, true) + 22
		Look.draw_shape(self, Look.cut(Rect2(-w - 6, 29 if _total else -14, w + 40, 27), 5), Look.INK, Look.GOLD, 2.6)
		Look.text(self, Vector2(-w / 2 - 4, 42.5 if _total else -0.5), words, 21, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
