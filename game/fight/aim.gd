extends Part
## What the picked card will hit: brackets close around each target, and an arrow of ink runs
## to it from a card that is held up ready to play.

var fight: Control
var _on: Array = [] # the targets
var _since := 0.0
var _card: Card


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## targets are places in the fight's list of threats.
func show_targets(targets: Array) -> void:
	if targets != _on:
		_on = targets
		_since = 0.0


func _process(delta: float) -> void:
	if _on.is_empty() and _drawn.is_empty():
		return
	_since += delta
	_card = fight.hand.armed()
	if _on.is_empty():
		_drawn = []
		queue_redraw()
	else:
		refresh([_on, 0 if Look.still else Time.get_ticks_msec()])


func _draw() -> void:
	if _on.is_empty():
		return
	var land := 1.0 if Look.still else ease(clampf(_since / 0.16, 0, 1), 0.4)
	var hop := 0.0 if Look.still else sin(Time.get_ticks_msec() / 130.0) * 2.5
	for i: int in _on:
		if i >= fight.threats.size() or not fight.threats[i].alive():
			continue
		var t: Threat = fight.threats[i]
		var at: Vector2 = t.heart() - global_position
		var half := Vector2(minf(t.size.x * 0.36, 84), minf(t.size.y * 0.27, 92)) * lerpf(1.7, 1, land) + Vector2(hop, hop)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var c := at + half * corner
			var arm := PackedVector2Array([c - Vector2(corner.x * 24, 0), c, c - Vector2(0, corner.y * 24)])
			draw_polyline(arm, Color(Look.INK, land), 11, true)
			draw_polyline(arm, Color(Look.GOLD if _card else Look.TEXT, land), 5, true)
		if _card and i == _on[0] or _card and _on.size() > 1:
			_arrow(_card.global_position + _card.size * _card.scale.x * Vector2(0.5, 0.1) - global_position, at + Vector2(0, half.y * 0.5), Look.CREW[Data.CARDS[_card.id].crew][0])


## Chevrons that run along a bent line, larger towards the point.
func _arrow(a: Vector2, b: Vector2, colour: Color) -> void:
	var bend := Vector2((a.x + b.x) / 2 + (a.x - b.x) * 0.25, minf(a.y, b.y) - 10)
	var n := clampi(int(a.distance_to(b) / 26), 3, 12)
	var run := 0.0 if Look.still else fmod(Time.get_ticks_msec() / 380.0, 1)
	for i in n:
		var t := (i + run) / n
		var at := a.lerp(bend, t).lerp(bend.lerp(b, t), t)
		var way := (bend - a).lerp(b - bend, t).normalized()
		var side := way.orthogonal()
		var s := lerpf(6, 13, t)
		var chevron := PackedVector2Array([at + way * s, at - way * s * 0.4 + side * s, at - way * s * 1.1 + side * s, at - way * s * 0.1, at - way * s * 1.1 - side * s, at - way * s * 0.4 - side * s])
		draw_polyline(PackedVector2Array(Array(chevron) + [chevron[0]]), Look.INK, 5, true)
		draw_colored_polygon(chevron, colour.lerp(Look.TEXT, t * 0.6))
