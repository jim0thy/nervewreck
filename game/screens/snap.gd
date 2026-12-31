extends ColorRect
## Someone breaks: a black screen, and then one full page of them snapping.

const HOLD := 4.2 ## there is something to read, and a tap moves on

var _who := ""
var _words := PackedStringArray()
var _clock := 0.0
var _safe := Rect2(0, 0, 390, 844)


func _ready() -> void:
	set_process(false)


func fit(safe: Rect2) -> void:
	_safe = safe
	queue_redraw()


func black() -> void:
	_who = ""
	queue_redraw()
	show()


## Ends by itself, or on a tap once it has been seen.
func page(who: String, words: Array) -> void:
	_who = who
	_words.clear()
	for line: String in words:
		_words.append_array(Look.wrap(line, 20, minf(_safe.size.x - 40, 460)))
	_clock = 0.0
	Sounds.play("last")
	Sounds.play("slam5")
	Sounds.feel("crush")
	set_process(true)
	while _clock < HOLD:
		await get_tree().process_frame
	set_process(false)
	hide()


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _who and _clock > 0.6:
		_clock = HOLD


func _draw() -> void:
	if not _who:
		return
	var picture := Look.picture("snap-" + _who + ("-b" if _who in Look.worn else ""))
	var full := picture.get_size()
	var land := 1.0 if Look.still else clampf(_clock / 0.1, 0, 1)
	var k := maxf(size.x / full.x, size.y / full.y) * (1.0 if Look.still else lerpf(1.5, 1.04, land) + _clock * 0.015)
	var shake := Vector2.ZERO
	if not Look.still and _clock < 0.5:
		shake = Vector2(sin(_clock * 97), cos(_clock * 83)) * 16 * (1 - _clock / 0.5)
	# The face sits above the middle of the picture, and stays in sight on a wide screen.
	var at := Vector2(size.x / 2, size.y * 0.46) - full * Vector2(0.5, 0.42) * k
	at.y = clampf(at.y, size.y - full.y * k, 0)
	draw_texture_rect(picture, Rect2(at + shake, full * k), false)
	var y := _safe.end.y - 44 - _words.size() * 24
	draw_polygon(PackedVector2Array([Vector2(0, y - 90), Vector2(size.x, y - 90), size, Vector2(0, size.y)]), PackedColorArray([Color(Look.INK, 0), Color(Look.INK, 0), Look.INK, Look.INK]))
	var middle := _safe.get_center().x
	if _clock > 0.25 or Look.still:
		var line: String = Words.SNAP[_who]
		var big := mini(34, int(34 * (_safe.size.x - 60) / Look.measure(line, 34, true)))
		var w := Look.measure(line, big, true) + 34
		var grow := 1.0 if Look.still else lerpf(1.5, 1, clampf((_clock - 0.25) / 0.1, 0, 1))
		draw_set_transform(Vector2(middle, y - 26), -0.025, Vector2(grow, grow))
		Look.draw_shape(self, Look.cut(Rect2(-w / 2, -24, w, 48), 6), Look.GOLD, Look.INK, 3.6, 4)
		Look.text(self, Vector2.ZERO, line, big, Look.INK, HORIZONTAL_ALIGNMENT_CENTER, 0, true)
		draw_set_transform(Vector2.ZERO)
	for i in _words.size():
		Look.text(self, Vector2(middle, y + 22 + i * 24), _words[i], 20, Look.GOLD if i == 0 else Look.TEXT)
	if not Look.still and _clock < 0.1:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.9 * (1 - _clock / 0.1)))
