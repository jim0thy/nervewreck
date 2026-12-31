class_name Shine
extends Control
## A band of light that crosses a button every few seconds, while it can be pressed.

const EVERY := 3.4
const TAKES := 0.55

var _at := -1.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var button: Button = get_parent()
	var t := fmod(Time.get_ticks_msec() / 1000.0, EVERY) / TAKES
	var now := t if t < 1 and not button.disabled and not Look.still else -1.0
	if now != _at:
		_at = now
		queue_redraw()


func _draw() -> void:
	if _at < 0:
		return
	var box := Rect2(Vector2(4, 4), size - Vector2(10, 12))
	var x := lerpf(-70, size.x + 30, _at)
	for part: Array in [[0.0, 26.0], [34.0, 42.0]]:
		var beam := PackedVector2Array([Vector2(x + part[0] + 22, 0), Vector2(x + part[1] + 22, 0), Vector2(x + part[1], size.y), Vector2(x + part[0], size.y)])
		for piece in Geometry2D.intersect_polygons(Look.cut(box, 5), beam):
			draw_colored_polygon(piece, Color(1, 1, 1, 0.38))
