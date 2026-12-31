class_name Cut
extends StyleBox
## The box from Look.cut, for buttons: lit from above, hatched in the corner away from the
## light, and standing on a hard shadow that it sinks into when pressed.

var fill := Look.PANEL
var line := Look.INK
var width := 3.6
var shadow := 3.0
var sink := 0.0 ## how far a pressed button moves down
var flat := false ## no light on it


func _draw(to: RID, rect: Rect2) -> void:
	rect = Rect2(rect.position + Vector2(2, 2 + sink), rect.size - Vector2(4 + shadow * 0.6, 4 + shadow))
	var shape := Look.cut(rect, 5)
	if shadow > sink:
		var under := Transform2D(0, Vector2(shadow * 0.6, shadow - sink)) * shape
		RenderingServer.canvas_item_add_polygon(to, under, PackedColorArray([Look.INK]))
		Look.shape_on(to, under, Look.NONE, Look.INK, width)
	Look.shape_on(to, shape, fill)
	if not flat:
		_band(to, shape, 0.0, 0.44, Color(1, 1, 1, 0.17))
		_band(to, shape, 0.86, 1.0, Color(Look.INK, 0.2))
		var tall := rect.size.y
		for i in 5: # hatching, longest at the corner
			var x := rect.end.x - 9 - i * 6.5
			var up := tall * (0.44 - i * 0.075)
			RenderingServer.canvas_item_add_line(to, Vector2(x, rect.end.y - 3), Vector2(x + up * 0.5, rect.end.y - 3 - up), Color(Look.INK, 0.28), 2, true)
	Look.shape_on(to, shape, Look.NONE, line, width)


## The part of the box between two heights, from 0 at the top to 1.
func _band(to: RID, shape: PackedVector2Array, from: float, down: float, colour: Color) -> void:
	RenderingServer.canvas_item_add_polygon(to, PackedVector2Array([shape[0].lerp(shape[3], from), shape[1].lerp(shape[2], from), shape[1].lerp(shape[2], down), shape[0].lerp(shape[3], down)]), PackedColorArray([colour]))
