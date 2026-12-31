extends Control
## From one screen to the next: slanted panels sweep across, the screen changes behind them,
## and they sweep on. It can stop halfway to say where you are.

const IN := 0.19
const OUT := 0.26
const SAY := 0.75 ## how long the words stay
const LEAN := 90.0

var busy := false
var _k := 0.0 # 0 is before, 1 covers the screen, 2 is past it
var _title := ""
var _words := ""
var _since := -1.0
var _safe := Rect2(0, 0, 390, 844)


func fit(safe: Rect2) -> void:
	_safe = safe
	queue_redraw()


## what changes the screen while it is covered.
func cross(what: Callable, title := "", words := "") -> void:
	if busy: # already on the way somewhere
		return
	busy = true
	_title = title
	_words = words
	_since = -1.0
	mouse_filter = MOUSE_FILTER_STOP
	show()
	Sounds.play("whoosh")
	await _go(1.0, IN)
	what.call()
	if title:
		_since = 0.0
		Sounds.play("slam3", 0.8)
		Sounds.feel("thud")
		while _since < SAY:
			await get_tree().process_frame
			_since += minf(get_process_delta_time(), 0.05)
			queue_redraw()
	else: # what is new lays itself out, unseen
		await get_tree().process_frame
		await get_tree().process_frame
	mouse_filter = MOUSE_FILTER_IGNORE
	busy = false
	Sounds.play("whoosh", 0.7, 1.25)
	await _go(2.0, OUT)
	if not busy:
		hide()


func _go(to: float, time: float) -> void:
	var from := to - 1
	var t := 0.0
	while t < 1:
		await get_tree().process_frame
		if to == 2 and busy: # someone is off again already
			return
		t = minf(1, t + minf(get_process_delta_time(), 0.04) / time)
		_k = from + (ease(t, 0.55) if to == 1 else ease(t, 1.7))
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _since > 0.25:
		_since = SAY


func _draw() -> void:
	if Look.still: # it only fades
		draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, 1 - absf(1 - _k)))
	else:
		var far := size.x + LEAN * 2 + 120
		var front := -LEAN - 60 + far * minf(_k, 1)
		var back := -LEAN - 60 + far * maxf(0, _k - 1)
		for part: Array in [[Look.RED, 62.0], [Look.GOLD, 34.0], [Look.INK, 0.0]]:
			var a: float = back - part[1] * (1.0 if _k > 1 else 0.0)
			var b: float = front + part[1] * (1.0 if _k < 1 else 0.0)
			if _k <= 1:
				a = -LEAN * 3
			if _k >= 1:
				b = size.x + LEAN * 3
			if b > a:
				draw_colored_polygon(PackedVector2Array([Vector2(a + LEAN, -10), Vector2(b + LEAN, -10), Vector2(b - LEAN, size.y + 10), Vector2(a - LEAN, size.y + 10)]), part[0])
	if _since < 0 or _k > 1.3:
		return
	var at := Vector2(_safe.get_center().x, _safe.position.y + _safe.size.y * 0.46)
	var wide := size.length()
	draw_texture_rect(Look.picture("rays"), Rect2(at - Vector2(wide, wide) / 2, Vector2(wide, wide)), false, Color(1, 1, 1, 0.5))
	var land := 1.0 if Look.still else clampf(_since / 0.11, 0, 1)
	var big := mini(76, int(76 * (_safe.size.x - 40) / Look.measure(_title, 76, true)))
	var grow := lerpf(2.4, 1, land * land) + 0.05 * _since
	draw_set_transform(at, -0.05, Vector2(grow, grow))
	var bar := big * 0.62
	Look.draw_shape(self, PackedVector2Array([Vector2(-Look.BLEED, -bar), Vector2(Look.BLEED, -bar - 8), Vector2(Look.BLEED, bar), Vector2(-Look.BLEED, bar + 8)]), Color(Look.RED, land), Color(Look.INK, land), 5)
	Look.inked(self, Vector2(0, 2), _title, big, Look.TEXT, 14)
	draw_set_transform(Vector2.ZERO)
	if _words and _since > 0.16:
		var k := 1.0 if Look.still else lerpf(1.5, 1, clampf((_since - 0.16) / 0.1, 0, 1))
		var w := Look.measure(_words, 23, true) + 30
		draw_set_transform(at + Vector2(0, bar + 34), -0.03, Vector2(k, k))
		Look.draw_shape(self, Look.cut(Rect2(-w / 2, -18, w, 36)), Look.GOLD, Look.INK, 3, 3)
		Look.text(self, Vector2.ZERO, _words, 23, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
		draw_set_transform(Vector2.ZERO)
