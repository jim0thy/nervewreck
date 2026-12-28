class_name Tap
extends Control
## Anything that is only pressed: a button, a door, a relic. `paint` draws it.

signal tapped

var paint: Callable ## (tap) draws it
var down := false


static func make(draws: Callable, does: Callable) -> Tap:
	var t := Tap.new()
	t.paint = draws
	t.tapped.connect(does)
	return t


static func button(words: String, shades: Array, does: Callable, size := 28) -> Tap:
	return make(func(t: Tap) -> void:
		Look.box(t, Rect2(Vector2.ZERO, t.size), shades[0], shades[1], shades[2])
		Look.text(t, t.size / 2 - Vector2(0, 1), words, size), does)


func _draw() -> void:
	draw_set_transform(Vector2(0, 3 if down else 0))
	paint.call(self)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var was := down
		down = event.pressed
		queue_redraw()
		if was and not down and Rect2(Vector2.ZERO, size).grow(12).has_point(event.position):
			tapped.emit()
