extends Control
## Flames behind the cards, from ×3 up.

const SHADES := [Color("570f10"), Color("8f1a14"), Color("cc2f1a"), Color("f2562b"), Color("ff8f52"), Color("ffde7a")]
const CELL := 4.0

var want := 0.0 ## how strongly it burns
var heat := 0.0
var spans: Array = [] ## where each card starts and ends
var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	if _clock < 0.08:
		return
	_clock = 0
	var was := heat
	heat += (want - heat) * 0.15
	if was > 0.05 or heat > 0.05:
		queue_redraw()


func _draw() -> void:
	if heat < 0.05 or Look.still:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for span: Vector2 in spans:
		for x in range(ceili(span.x / CELL) + 1, floori(span.y / CELL) - 1):
			var tall := roundf(heat * 10 * maxf(0.12, 0.5 + 0.3 * sin(x * 1.1 + t * 6) + 0.3 * sin(x * 0.53 - t * 9) + (randf() - 0.5) * 0.25))
			for i in 4:
				var from := roundf(tall * i / 4)
				var to := roundf(tall * (i + 1) / 4)
				if to > from:
					draw_rect(Rect2(x * CELL, size.y - (tall - from) * CELL, CELL, (to - from) * CELL), SHADES[i + 1])
			draw_rect(Rect2(x * CELL, size.y, CELL, 24), SHADES[5])
