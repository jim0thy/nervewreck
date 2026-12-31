extends Part
## Health. Always green, so it never reads as panic. The stripes are what the
## threats are about to take, or what a healing card would give back.

var bleed := Vector2.ZERO ## how far the panel runs on to the left and right
var _now := 40
var _max := 40
var _solid := 40.0
var _striped := 40.0
var _solid_to := 40.0
var _striped_to := 40.0
var _notes: Array[String] = []
var _dying := false
var _word := "left"
var _hurt := 0.0
var _ghost := 40.0 # what has just been lost, for a moment
var _count := 40.0 # the number, on its way


## cast is what ending the turn would do, or empty when nothing is being looked ahead at.
func show_state(s: Dictionary, view: Dictionary, looking: bool, cast: Dictionary) -> void:
	var loss: int = cast.get("damage", 0)
	var healed: int = maxi(0, view.health - s.health) if looking else 0
	var safe: int = maxi(0, view.health - loss)
	queue_redraw()
	_now = s.health
	_max = s.max
	_striped_to = maxi(view.health, s.health) if looking else s.health
	_solid_to = mini(safe, s.health) if looking else s.health
	var last: bool = cast.get("last", false)
	_dying = cast.get("dead", false) or last
	_notes.clear()
	if healed: _notes.append("+%d now" % healed)
	if _dying: _notes.append("Leaves 1" if last else "Kills you")
	elif loss: _notes.append("−%d next" % loss)
	if not healed and s.block: _notes.append("Block %d" % s.block)
	# Keep the word off the stripes.
	_word = "left" if safe >= _max * 0.35 else "right" if s.health <= _max * 0.64 else "none"


func hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_solid = lerpf(_solid, _solid_to, 1 - exp(-delta * 14))
	_striped = lerpf(_striped, _striped_to, 1 - exp(-delta * 14))
	_hurt = move_toward(_hurt, 0, delta * 2)
	_count = float(_now) if Look.still else move_toward(_count, _now, delta * maxf(18, absf(_count - _now) * 5))
	if _hurt < 0.3:
		_ghost = lerpf(_ghost, _now, 1 - exp(-delta * 7))
	_ghost = maxf(_ghost, _now)
	refresh([_solid, _striped, snappedf(_ghost, 0.1), roundi(_count), snappedf(_hurt, 0.2), _pulsing(), 0 if Look.still or _striped - _solid < 0.1 else Time.get_ticks_msec() / 66])


func _pulsing() -> bool:
	return (_dying or _now <= _max * 0.3) and not Look.still and Look.blink(800, 400)


func _draw() -> void:
	draw_rect(Rect2(-bleed.x, 0, size.x + bleed.x + bleed.y, size.y + 1), (Look.INK.lerp(Look.RED, 0.75 if _pulsing() else 0.4) if _dying else Look.INK).lerp(Look.TEXT, snappedf(_hurt, 0.2)))
	var y := size.y / 2 - 2
	var up := 2.0 if _pulsing() else 0.0
	for part: Rect2 in [Rect2(23, y - 16 - up, 11, 32), Rect2(12.5, y - 5.5 - up, 32, 11)]:
		draw_rect(part, Look.GREEN)
	draw_rect(Rect2(25, y - 14 - up, 3, 8), Color(1, 1, 1, 0.5))
	Look.text(self, Vector2(51, y - up), str(roundi(_count)), 40, Color.WHITE if up else Look.MINT, HORIZONTAL_ALIGNMENT_LEFT, 0)

	var bar := Rect2(108, y - 16, size.x - 206, 32)
	Look.meter(self, bar, [[_ghost / _max, Look.TEXT], [_striped / _max, Look.TEAL], [_solid / _max, Look.GREEN]])
	var from := _solid / _max * bar.size.x
	var to := _striped / _max * bar.size.x
	if to - from > 1:
		var shape := Look.slab(bar, _solid / _max, _striped / _max)
		var drift := 0.0 if Look.still else fmod(Time.get_ticks_msec() / 1000.0 * 9, 13)
		for n in range(int(from / 13) - 2, int(to / 13) + 2):
			var x := n * 13 + drift
			var stripe := PackedVector2Array([Vector2(x + 10, 0), Vector2(x + 17, 0), Vector2(x + 7, bar.size.y), Vector2(x, bar.size.y)])
			for piece in Geometry2D.intersect_polygons(Transform2D(0, bar.position) * stripe, shape):
				if Rect2(piece[0], Vector2.ZERO).expand(piece[1]).expand(piece[-1]).size.x > 0.6 and Geometry2D.triangulate_polygon(piece):
					draw_colored_polygon(piece, Look.GREEN)
		Look.draw_shape(self, Look.slab(bar, 0, 1), Look.NONE, Look.INK, 3)
	if _word == "left":
		Look.text(self, Vector2(bar.position.x + 10, y), "Health", 23, Look.INK, HORIZONTAL_ALIGNMENT_LEFT, 0, true)
	elif _word == "right":
		Look.text(self, Vector2(bar.end.x - 10, y), "Health", 23, Look.STEEL, HORIZONTAL_ALIGNMENT_RIGHT, 0, true)

	var tall := 34.0 if _notes.size() == 1 else 19.0
	for i in _notes.size():
		var kills := _notes[i] in ["Kills you", "Leaves 1"]
		var note := Rect2(bar.end.x + 8, y + (i - _notes.size() / 2.0) * (tall if i == 0 else tall + 1), 80, tall - 1)
		Look.draw_shape(self, Look.cut(note), Look.TEXT if kills else Look.RAISE)
		Look.text(self, note.get_center(), _notes[i], 21 if _notes.size() == 1 else 17, Look.RED if kills else Look.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
