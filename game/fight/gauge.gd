extends Part
## The multiplier, the panic bar, running devices and the heartbeat trace.

var state := {}
var view := {} # the state the picked card would lead to
var breaks := false
var flat := false
var bleed := Vector2.ZERO ## how far the panel runs on to the left and right
var _shown := 0.0
var _since_beat := 1.0
var _points: Array[float] = []
var _clock := 0.0
var _burst := 0.0
var _acted := 0.0
var _back := layer(_draw_back, true) # the panel and the heartbeat, which moves all the time


func show_state(now: Dictionary, then: Dictionary, will_break: bool) -> void:
	if state.is_empty():
		_shown = now.panic
	state = now
	view = then
	breaks = will_break
	queue_redraw()
	_back.queue_redraw()


func beat() -> void:
	_since_beat = 0.0


## The multiplier has stepped up.
func burst() -> void:
	_burst = 1.0


## The devices have just done their work.
func work() -> void:
	_acted = 1.0


## Where the multiplier is on the screen.
func middle() -> Vector2:
	return global_position + Vector2(52, 36)


func _process(delta: float) -> void:
	if state.is_empty():
		return
	var burst_before := _burst
	_since_beat += delta
	_burst = move_toward(_burst, 0, delta * 2.2)
	_acted = move_toward(_acted, 0, delta * 2.2)
	_shown = lerpf(_shown, state.panic, 1 - exp(-delta * 12))
	_clock += delta
	while _clock > 0.03:
		_clock -= 0.03
		var t := _since_beat
		var wave := 0.0 if flat else -0.2 if t < 0.04 else 1.0 if t < 0.09 else -0.45 if t < 0.14 else 0.22 if t > 0.24 and t < 0.34 else 0.0
		_points.append(wave * (0.35 + state.panic / 150.0))
		_back.queue_redraw()
	_points = _points.slice(-ceili(size.x / 6))
	if _burst != burst_before:
		_back.queue_redraw()
	refresh([_shown, _burst, _acted, minf(_since_beat, 0.24)])


func _draw_back() -> void:
	if state.is_empty():
		return
	var lit := 0.0 if Look.still else _burst
	_back.draw_rect(Rect2(-bleed.x, 0, size.x + bleed.x + bleed.y, size.y), Look.PANEL.lerp(Look.MOOD[Rules.curve(state.panic)][0], lit * 0.6))
	if _points.size() > 1:
		var line := PackedVector2Array()
		for i in _points.size():
			line.append(Vector2(size.x - (_points.size() - i) * 6, size.y * 0.55 - _points[i] * size.y * 0.5).snapped(Vector2(2, 2)))
		_back.draw_polyline(line, Color(1, 1, 1, 0.28), 2)


func _draw() -> void:
	if state.is_empty():
		return
	var mood := Rules.curve(state.panic)
	var hot: Color = Look.MOOD[mood][0]
	var lit := 0.0 if Look.still else _burst
	draw_rect(Rect2(-bleed.x, 0, bleed.x + size.x * 2 + Look.BLEED, 4), hot)
	draw_rect(Rect2(-bleed.x, size.y - 4, size.x + bleed.x + bleed.y, 4), Look.INK)

	var bump: float = 1.0 if Look.still else 1 + (0.02 + state.panic * 0.0016) * maxf(0, 1 - _since_beat / 0.24) + 0.7 * sin(minf(1, _burst * 1.3) * PI)
	draw_set_transform(Vector2(52, 36), -0.12 * lit, Vector2(bump, bump))
	Look.box(self, Rect2(-38, -28, 76, 56), Look.RED if mood == 5 else Look.MOOD[mood][1], hot, Color(Look.INK, 0.4), 4, 5)
	Look.text(self, Vector2.ZERO, "×%d" % Rules.mult(state), 58, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 3)
	draw_set_transform(Vector2.ZERO)

	var top := Rules.limit(state)
	var then: int = top if breaks else view.panic
	var words := "Panic %d" % state.panic
	if breaks:
		words += " → %d" % top
	elif then != state.panic:
		words += " → %d (×%d)" % [then, Rules.mult(view)]
	Look.text(self, Vector2(102, 20), words, 22, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_devices()

	var bar := Rect2(102, 33, size.x - 116, 18)
	var k := bar.size.x / top
	Look.box(self, bar, Look.INK)
	var solid := _shown if then == state.panic else minf(_shown, then)
	if then != state.panic:
		draw_rect(Rect2(bar.position.x + 2, bar.position.y + 2, maxf(0, maxf(_shown, then) * k - 4), 14), Color(1, 1, 1, 0.38))
	var fill := Rect2(bar.position.x + 2, bar.position.y + 2, maxf(0, solid * k - 4), 14)
	draw_rect(fill, hot)
	draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4)), hot.lightened(0.45))
	draw_rect(Rect2(fill.position + Vector2(0, 10), Vector2(fill.size.x, 4)), hot.darkened(0.25))
	for step: Array in Data.RULES.curve:
		if step[0] > 0:
			var x: float = bar.position.x + step[0] * k
			draw_rect(Rect2(x, bar.position.y, 4, bar.size.y), Look.INK)
			Look.text(self, Vector2(x, 60), "×%d" % Rules.mult_at(state, step[0]), 19)


func _draw_devices() -> void:
	var x := size.x - 14
	for i in range(state.devices.size() - 1, -1, -1):
		var id: String = state.devices[i]
		var d := Rules.device_worth(view, id, view.panic)
		var words := str(d.damage) if d.damage else Words.signed(d.panic if d.panic else d.block)
		var w := 30 + Look.measure(words, 20) + 6
		if x - w < 200: # no room for more
			Look.text(self, Vector2(x, 20), "+%d" % (i + 1), 20, Look.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
			return
		Look.box(self, Rect2(x - w, 7, w, 25), Look.BROWN.lerp(Color.WHITE, _acted))
		draw_texture_rect(Look.card_picture(id), Rect2(x - w - 5, 4, 40, 32), false)
		Look.text(self, Vector2(x - w + 30, 20), words, 20, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		x -= w + 3
