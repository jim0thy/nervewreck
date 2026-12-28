extends Part
## The page the panels are printed on.

var setting := "corridor"
var drained := false ## the last breath: the page itself turns red


func _process(_delta: float) -> void:
	refresh([setting, size, drained])


func _draw() -> void:
	draw_rect(Rect2(Vector2(-Look.BLEED, -Look.BLEED), size + Vector2(Look.BLEED * 2, Look.BLEED + 2)), Look.BLOOD if drained else Page.PAPER[setting])
