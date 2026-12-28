extends Part
## The page the panels are printed on.

var setting := "corridor"


func _process(_delta: float) -> void:
	refresh([setting, size])


func _draw() -> void:
	draw_rect(Rect2(Vector2(-Look.BLEED, -Look.BLEED), size + Vector2(Look.BLEED * 2, Look.BLEED + 2)), Page.PAPER[setting])
