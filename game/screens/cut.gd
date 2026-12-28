class_name Cut
extends StyleBox
## The box from Look.cut, for buttons.

var fill := Look.PANEL
var line := Look.INK
var width := 3.6
var shadow := 3.0
var sink := 0.0 ## how far a pressed button moves down


func _draw(to: RID, rect: Rect2) -> void:
	rect = Rect2(rect.position + Vector2(2, 2 + sink), rect.size - Vector2(4 + shadow, 4 + shadow))
	Look.shape_on(to, Look.cut(rect, 5), fill, line, width, maxf(0, shadow - sink))
