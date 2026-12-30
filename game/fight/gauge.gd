extends Part
## The multiplier, the panic bar, running devices and the heartbeat trace.

var state := {}
var view := {} # the state the picked card would lead to
var breaks := false
var flat := false
var _next := 0 # where ending the turn would leave it
var _doom := false # and that would break someone
var _ahead := false
var bleed := Vector2.ZERO ## how far the panel runs on to the left and right
var _shown := 0.0
var _since_beat := 1.0
var _points: Array[float] = []
var _clock := 0.0
var _burst := 0.0
var _acted := 0.0
var _back := layer(_draw_back, true) # the panel and the heartbeat, which moves all the time


func show_state(now: Dictionary, then: Dictionary, will_break: bool, cast := {}) -> void:
	if state.is_empty():
		_shown = now.panic
	state = now
	view = then
	breaks = will_break
	_doom = not cast.get("breaks", []).is_empty()
	_next = Rules.limit(now) if _doom else cast.get("panic", then.panic)
	_ahead = not cast.is_empty()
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
	return global_position + Vector2(50, 36)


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
	refresh([_shown, _burst, _acted, minf(_since_beat, 0.24), _doom and _lit()])


func _lit() -> bool:
	return not Look.still and Look.blink(500, 250)


func _draw_back() -> void:
	if state.is_empty():
		return
	var lit := 0.0 if Look.still else _burst
	_back.draw_rect(Rect2(-bleed.x, 0, size.x + bleed.x + bleed.y, size.y), Look.INK.lerp(Look.MOOD[Rules.curve(state.panic)][0], lit * 0.6))
	if _points.size() > 1:
		var line := PackedVector2Array()
		for i in _points.size():
			line.append(Vector2(size.x - (_points.size() - i) * 6, size.y * 0.55 - _points[i] * size.y * 0.5))
		_back.draw_polyline(line, Color(Look.MOOD[Rules.curve(state.panic)][0], 0.5), 2, true)


func _draw() -> void:
	if state.is_empty():
		return
	var mood := Rules.curve(state.panic)
	var hot: Color = Look.MOOD[mood][0]
	var lit := 0.0 if Look.still else _burst
	var bump: float = 1.0 if Look.still else 1 + (0.02 + state.panic * 0.0016) * maxf(0, 1 - _since_beat / 0.24) + 0.7 * sin(minf(1, _burst * 1.3) * PI)
	draw_set_transform(Vector2(50, 36), -0.12 * lit, Vector2(bump, bump))
	Look.draw_shape(self, Look.cut(Rect2(-38, -26, 76, 52), 7), hot, Look.INK, 2)
	Look.text(self, Vector2(0, 1), "×%d" % Rules.mult(state), 44, Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 2.5)
	draw_set_transform(Vector2.ZERO)

	var top := Rules.limit(state)
	var then: int = top if breaks else view.panic
	var words := "Panic %d" % state.panic
	if breaks:
		words += " to %d" % top
	elif then != state.panic:
		words += " to %d (×%d)" % [then, Rules.mult(view)]
	elif _ahead and _next != state.panic:
		words += ", %d next" % _next
	Look.text(self, Vector2(100, 18), words, 23, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT, 0, true)
	_draw_devices(108 + Look.measure(words, 23, true))

	var bar := Rect2(104, 31, size.x - 122, 21)
	var shown := _shown / top
	var parts := []
	if _ahead and not breaks and _next > maxf(then, _shown): # what the threats are about to add
		parts.append([minf(1, float(_next) / top), (Look.TEXT if _lit() else Look.RED) if _doom else hot.lerp(Look.RAISE, 0.55)])
	if then > _shown:
		parts.append([float(then) / top, hot.lerp(Look.TEXT, 0.6)])
	parts.append([shown, hot.lerp(Look.TEXT, 0.75) if then < _shown else hot])
	if then < _shown:
		parts.append([float(then) / top, hot])
	Look.meter(self, bar, parts, Look.RAISE)
	if not Look.still and shown > 0.02: # the edge glows with the heartbeat
		var glow := maxf(0, 1 - _since_beat / 0.24)
		draw_colored_polygon(Look.slab(bar, maxf(0, minf(shown, float(then) / top) - 0.035), minf(shown, float(then) / top)), Color(1, 1, 1, 0.3 + 0.6 * glow))
	for step: Array in Data.RULES.curve:
		if step[0] > 0:
			var part: float = float(step[0]) / top
			var on_: bool = state.panic >= step[0]
			var now_: bool = on_ and mood == step[1]
			draw_colored_polygon(Look.slab(bar, part - 0.006, part + 0.006), Look.INK)
			var at := Vector2(bar.position.x + part * bar.size.x - 4, 62)
			if now_:
				Look.draw_shape(self, Look.cut(Rect2(at.x - 15, 54, 30, 17), 3), hot)
			Look.text(self, at, "×%d" % Rules.mult_at(state, step[0]), 18, Look.INK if now_ else Look.TEXT if on_ else Look.STEEL, HORIZONTAL_ALIGNMENT_CENTER, 0, true)


func _draw_devices(from: float) -> void:
	var x := size.x - 14
	for i in range(state.devices.size() - 1, -1, -1):
		var id: String = state.devices[i]
		var d := Rules.device_worth(view, id, view.panic)
		var words := str(d.damage) if d.damage else Words.signed(d.panic if d.panic else d.block)
		var w := 36 + Look.measure(words, 20, true) + 6
		if x - w < from + (30 if i else 0): # no room for more
			Look.text(self, Vector2(x, 17), "+%d" % (i + 1), 20, Look.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, 0, true)
			return
		Look.draw_shape(self, Look.cut(Rect2(x - w, 5, w, 24)), Look.CREW.Engineer[0].lerp(Color.WHITE, _acted))
		draw_texture_rect(Look.card_picture(id), Rect2(x - w - 1, 4, 32.5, 26), false)
		Look.text(self, Vector2(x - w + 34, 17), words, 20, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0, true)
		x -= w + 4
