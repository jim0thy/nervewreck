class_name Toggle
extends Button
## A setting that is on or off: its name, what it does, and a switch that slides.

var _title := ""
var _words := ""
var _on := false
var _k := 0.0 # where the knob is


func _init(title: String, words: String, on: bool, change: Callable) -> void:
	_title = title
	_words = words
	_on = on
	_k = 1.0 if on else 0.0
	custom_minimum_size.y = 62
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS
	accessibility_name = title
	button_down.connect(func() -> void: Motion.press(self, true))
	button_up.connect(func() -> void: Motion.press(self, false))
	pressed.connect(func() -> void:
		_on = not _on
		change.call()
		Sounds.note("tick", 7 if _on else 0)
		Sounds.play("tap")
		Sounds.feel("tap"))


func _process(delta: float) -> void:
	var to := 1.0 if _on else 0.0
	if _k != to:
		_k = to if Look.still else move_toward(_k, to, delta * 7)
		queue_redraw()


func _draw() -> void:
	var box := Rect2(2, 2, size.x - 6, size.y - 8)
	Look.draw_shape(self, Look.cut(box, 5), Look.SLATE.darkened(0.25), Look.INK, 3, 3)
	draw_colored_polygon(Look.slab(Rect2(box.position + Vector2(5, 3), Vector2(box.size.x - 10, box.size.y * 0.4)), 0, 1, 1), Color(1, 1, 1, 0.06))
	Look.text(self, Vector2(18, 20 if _words else 30), _title, 25, Look.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	if _words:
		Look.text(self, Vector2(18, 42), _words, mini(16, int(16 * (size.x - 116) / Look.measure(_words, 16))), Look.SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	var slot := Rect2(size.x - 86, 14, 66, 30)
	Look.draw_shape(self, Look.slab(slot, 0, 1, 4), Look.INK.lerp(Look.GREEN, _k), Look.INK, 4)
	var knob := Rect2(slot.position.x + 3 + _k * 32, slot.position.y - 3, 28, 36)
	Look.draw_shape(self, Look.slab(knob, 0, 1, 4), Look.TEXT.lerp(Look.STEEL, 1 - _k), Look.INK, 4)
