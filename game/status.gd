extends Control
## Health and block, at the top of the room.

const BOLD := preload("res://fonts/BarlowCondensed-Bold.ttf")
const PLAIN := preload("res://fonts/Barlow-SemiBold.ttf")

var health := 0:
	set(value):
		health = value
		create_tween().tween_property(self, "shown", float(value), 0.3)
var block := 0:
	set(value):
		block = value
		queue_redraw()
var shown := 0.0:
	set(value):
		shown = value
		queue_redraw()


func _draw() -> void:
	var bar := Rect2(16, 11, 132, 24)
	draw_rect(bar, Color(0, 0, 0, 0.56))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * shown / Rules.HEALTH, bar.size.y)), Color("4d8579"))
	draw_rect(bar, Color(1, 1, 1, 0.44), false, 1)
	draw_string(BOLD, bar.position + Vector2(8, 18), "Health %d" % health, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	if block > 0:
		draw_string(PLAIN, Vector2(bar.end.x + 12, 29), "Block %d" % block, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
